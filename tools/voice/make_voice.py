"""Keeps assets/voice/ in step with i18n/texts.csv (FR-019 AC-4: every text has an Estonian voice file) and makes
the real Estonian voice lines with the TartuNLP public text-to-speech service (Neurokõne, https://api.tartunlp.ai).

Usage (from the project folder; Python 3 standard library only):
  python tools/voice/make_voice.py --generate   # speak every text that is still a silent placeholder (needs internet)
  python tools/voice/make_voice.py             # add a silent placeholder for every key without a voice file
  python tools/voice/make_voice.py --prune     # also remove voice files whose key is gone
  python tools/voice/make_voice.py --report    # count the keys that still use the silent placeholder
  python tools/voice/make_voice.py --check     # like --report, but exit 1 while any placeholder is left (CI)

--generate options: --speaker NAME (default mari), --speed X (default 0.9, a little slower for children),
--limit N (stop after N new lines), --delay S (pause between requests, default 0.5 s).

What leaves the PC: only the game's own texts from i18n/texts.csv, one per request. Profile and horse names never
do; they are not in texts.csv, and a {placeholder} in a text is replaced by a generic word before sending.
Resumable: only files that are missing or still equal to the silent placeholder (assets/audio/vaikus.ogg) are
replaced, each one atomically, so stopping and starting again continues where it stopped.
The service returns WAV. When VLC is installed in its default folder (as for tools/audio/cut_recordings.mjs) the line
is saved as Ogg Vorbis (<key>.ogg, the placeholder's own name); otherwise it is saved as <key>.wav and the
placeholder <key>.ogg is removed. The game loads either. Afterwards run `godot --headless --path . --import`.
Licence of the generated lines: CC-BY-NC-SA-4.0 (the TartuNLP model's licence; no commercial use), see LITSENTSID.txt.
"""
import csv
import filecmp
import io
import json
import os
import pathlib
import ssl
import subprocess
import sys
import http.client
import time
import wave

ROOT = pathlib.Path(__file__).resolve().parents[2]
VOICE = ROOT / "assets" / "voice"
TEMPLATE = ROOT / "assets" / "audio" / "vaikus.ogg"
EXTS = (".ogg", ".wav", ".mp3")
HOST, PATH = "api.tartunlp.ai", "/text-to-speech/v2"   # fixed HTTPS address; the command line cannot change it
API = f"https://{HOST}{PATH}"
RETRY = (408, 429, 500, 502, 503, 504)                 # busy or temporary answers; anything else is not retried
VLC = r"C:\Program Files\VideoLAN\VLC\vlc.exe"       # fixed tool path, as in tools/audio/cut_recordings.mjs
GENERIC = {"horse": "Sinu hobune"}                 # spoken instead of a name the player typed
EXPLAIN_MAX = 15.0                                  # FR-018 AC-3: explanations last at most 15 s
ATTEMPTS = 5


def texts() -> dict:
    rows = list(csv.reader(io.StringIO((ROOT / "i18n" / "texts.csv").read_text(encoding="utf-8"))))
    out = {}
    for r in rows[1:]:
        if r and r[0]:
            if len(r) != 2:
                print(f"warning: {r[0]} has {len(r)} columns in texts.csv (quote texts that contain a comma)")
            out[r[0]] = r[1] if len(r) > 1 else ""
    return out


def existing(key: str):
    for ext in EXTS:
        p = VOICE / f"{key}{ext}"
        if p.exists():
            return p
    return None


def is_placeholder(path) -> bool:
    return path is None or filecmp.cmp(path, TEMPLATE, shallow=False)


def spoken_text(text: str):
    """The text as sent to the service, or None when it holds a placeholder without a generic word."""
    for name, word in GENERIC.items():
        text = text.replace("{" + name + "}", word)
    return None if "{" in text or not text.strip() else text


class ServiceError(Exception):
    def __init__(self, status: int, detail: str):
        super().__init__(f"HTTP {status}: {detail[:200]}")
        self.status = status


def post(body: bytes):
    """One HTTPS request to the fixed service address; returns (status, Retry-After, body)."""
    tls = ssl.create_default_context()   # verifies the certificate chain and the host name
    conn = http.client.HTTPSConnection(HOST, timeout=60, context=tls)  # nosemgrep: python.lang.security.audit.httpsconnection-detected.httpsconnection-detected -- Python 3.4.3+ with an explicit default SSL context verifies the certificate and host; the host is a fixed constant
    try:
        conn.request("POST", PATH, body=body, headers={
            "Content-Type": "application/json", "Accept": "audio/wav", "User-Agent": "mustangimaa-voice-tool/1"})
        resp = conn.getresponse()
        return resp.status, resp.getheader("Retry-After", ""), resp.read()
    finally:
        conn.close()


def request_wav(text: str, speaker: str, speed: float) -> bytes:
    body = json.dumps({"text": text, "speaker": speaker, "speed": speed}).encode("utf-8")
    wait = 2.0
    for attempt in range(1, ATTEMPTS + 1):
        try:
            status, retry_after, data = post(body)
            if status == 200 and data[:4] == b"RIFF" and data[8:12] == b"WAVE":
                return data
            if status == 200:
                raise ValueError("the answer was not a WAV file")
            if status not in RETRY or attempt == ATTEMPTS:
                raise ServiceError(status, data.decode("utf-8", "replace"))
            wait = max(wait, float(retry_after)) if retry_after.isdigit() else wait
        except (OSError, http.client.HTTPException, ValueError):
            if attempt == ATTEMPTS:
                raise
        print(f"    retry {attempt}/{ATTEMPTS - 1} in {wait:.0f} s")
        time.sleep(wait)
        wait = min(wait * 2, 60.0)
    raise RuntimeError("unreachable")


def wav_seconds(data: bytes) -> float:
    with wave.open(io.BytesIO(data), "rb") as w:
        return w.getnframes() / float(w.getframerate())


def save(key: str, data: bytes) -> pathlib.Path:
    """Writes the line next to its placeholder and only then replaces it, so an interrupted run leaves no half file."""
    tmp_wav = VOICE / f".{key}.part.wav"
    tmp_wav.write_bytes(data)
    if os.path.exists(VLC):
        tmp_ogg = VOICE / f".{key}.part.ogg"
        sout = "#transcode{acodec=vorb,ab=64,channels=1}:std{access=file,mux=ogg,dst='%s'}" % tmp_ogg
        subprocess.run([VLC, "-I", "dummy", str(tmp_wav), "--sout", sout, "vlc://quit"], check=True)
        if not tmp_ogg.exists() or tmp_ogg.stat().st_size == 0:
            raise RuntimeError("VLC did not write the Ogg file")
        dst = VOICE / f"{key}.ogg"
        os.replace(tmp_ogg, dst)
        tmp_wav.unlink()
    else:
        dst = VOICE / f"{key}.wav"
        os.replace(tmp_wav, dst)
        for old in (VOICE / f"{key}.ogg", VOICE / f"{key}.ogg.import"):
            if old.exists():
                old.unlink()
    return dst


def option(argv: list, name: str, default: str) -> str:
    return argv[argv.index(name) + 1] if name in argv and argv.index(name) + 1 < len(argv) else default


def generate(all_texts: dict, argv: list) -> int:
    speaker = option(argv, "--speaker", "mari")
    speed = float(option(argv, "--speed", "0.9"))
    limit = int(option(argv, "--limit", "0"))
    delay = float(option(argv, "--delay", "0.5"))
    for part in VOICE.glob(".*.part.*"):   # left over by an interrupted run
        part.unlink()
    todo = [k for k in all_texts if is_placeholder(existing(k))]
    print(f"{len(all_texts)} texts, {len(todo)} still silent; voice '{speaker}', speed {speed}, service {API}")
    made, failed, skipped, too_long, client_errors = 0, [], [], [], 0
    for i, key in enumerate(todo, 1):
        if limit and made >= limit:
            break
        text = spoken_text(all_texts[key])
        if text is None:
            skipped.append(key)
            print(f"[{i}/{len(todo)}] {key}: skipped (placeholder without a generic word, or empty)")
            continue
        try:
            data = request_wav(text, speaker, speed)
            secs = wav_seconds(data)
            save(key, data)
            made += 1
            client_errors = 0
            if key.startswith("explain.") and secs > EXPLAIN_MAX:
                too_long.append(f"{key} ({secs:.1f} s)")
            print(f"[{i}/{len(todo)}] {key}: {secs:.1f} s")
        except Exception as e:  # report and go on with the next line; a re-run retries the failed ones
            failed.append(key)
            print(f"[{i}/{len(todo)}] {key}: FAILED ({e})")
            if isinstance(e, ServiceError) and 400 <= e.status < 500:
                client_errors += 1
                if client_errors >= 3:
                    print("Stopping: the service refused 3 requests in a row (check --speaker and the API docs).")
                    break
        time.sleep(delay)
    left = sum(1 for k in all_texts if is_placeholder(existing(k)))
    print(f"\nSummary: {made} voice lines made, {len(failed)} failed, {len(skipped)} skipped, "
          f"{left} still silent placeholders")
    for label, items in (("failed (run again to retry)", failed), ("skipped", skipped),
                         (f"explanations longer than {EXPLAIN_MAX:.0f} s (shorten the text)", too_long)):
        if items:
            print(f"  {label}: {', '.join(items[:30])}{' ...' if len(items) > 30 else ''}")
    if made:
        print("Next: godot --headless --path . --import   (imports the new files), then run the tests.")
    return 0 if left == 0 and not too_long else 1


def main(argv: list) -> int:
    VOICE.mkdir(parents=True, exist_ok=True)
    all_texts = texts()
    if "--generate" in argv:
        return generate(all_texts, argv)
    added = removed = 0
    if "--check" not in argv and "--report" not in argv:
        for k in all_texts:
            if existing(k) is None:
                (VOICE / f"{k}.ogg").write_bytes(TEMPLATE.read_bytes())
                added += 1
    if "--prune" in argv:
        for p in VOICE.iterdir():
            if p.suffix in EXTS and p.stem not in all_texts:
                p.unlink()
                removed += 1
    silent = [k for k in all_texts if is_placeholder(existing(k))]
    silent_files = [p.name for p in sorted(VOICE.iterdir()) if p.suffix in EXTS and is_placeholder(p)]
    print(f"{len(all_texts)} texts, {added} placeholders added, {removed} removed, "
          f"{len(silent)} still silent placeholders")
    if "--check" in argv and (silent or silent_files):
        print(f"FAIL: {len(silent_files)} files in assets/voice/ equal the silent placeholder assets/audio/vaikus.ogg "
              f"(e.g. {', '.join(silent_files[:10])}); run: python tools/voice/make_voice.py --generate")
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
