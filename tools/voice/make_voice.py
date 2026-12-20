"""Keeps assets/voice/ in step with i18n/texts.csv (FR-019 AC-4: every text has an Estonian voice file).

Usage (from the project folder):
  python tools/voice/make_voice.py            # add a placeholder for every key without a voice file
  python tools/voice/make_voice.py --prune    # also remove voice files whose key is gone
  python tools/voice/make_voice.py --report   # count the keys that still use the silent placeholder

Real voice lines (speech synthesis, for example TartuNLP Neurokõne, or a recorded voice) are saved as
assets/voice/<key>.ogg and replace the placeholder; this tool never overwrites an existing file.
The placeholder is assets/audio/vaikus.ogg (silence), so a missing line never breaks the build.
"""
import csv
import filecmp
import io
import pathlib
import shutil
import sys

ROOT = pathlib.Path(__file__).resolve().parents[2]
VOICE = ROOT / "assets" / "voice"
TEMPLATE = ROOT / "assets" / "audio" / "vaikus.ogg"
EXTS = (".ogg", ".wav", ".mp3")


def keys() -> list:
    rows = list(csv.reader(io.StringIO((ROOT / "i18n" / "texts.csv").read_text(encoding="utf-8"))))
    return [r[0] for r in rows[1:] if r and r[0]]


def existing(key: str):
    for ext in EXTS:
        p = VOICE / f"{key}{ext}"
        if p.exists():
            return p
    return None


def main(argv: list) -> int:
    VOICE.mkdir(parents=True, exist_ok=True)
    all_keys = keys()
    added = 0
    for k in all_keys:
        if existing(k) is None:
            shutil.copyfile(TEMPLATE, VOICE / f"{k}.ogg")
            added += 1
    removed = 0
    if "--prune" in argv:
        wanted = set(all_keys)
        for p in VOICE.iterdir():
            if p.suffix in EXTS and p.stem not in wanted:
                p.unlink()
                removed += 1
    placeholders = sum(1 for k in all_keys if filecmp.cmp(existing(k), TEMPLATE, shallow=False))
    print(f"{len(all_keys)} texts, {added} placeholders added, {removed} removed, "
          f"{placeholders} still silent placeholders")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
