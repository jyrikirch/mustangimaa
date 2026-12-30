"""Writes the Estonian number words num.0 ... num.1000 into i18n/texts.csv (FR-019 AC-4).

Usage (from the project folder): python tools/i18n/numbers_et.py
Rows whose key starts with "num." are replaced; every other row is kept as it is.
"""
import csv
import io
import pathlib
import sys

ONES = ["null", "üks", "kaks", "kolm", "neli", "viis", "kuus", "seitse", "kaheksa", "üheksa"]


def words(n: int) -> str:
    if n == 1000:
        return "tuhat"
    if n < 10:
        return ONES[n]
    if n == 10:
        return "kümme"
    if n < 20:
        return ONES[n - 10] + "teist"
    if n < 100:
        tens = ONES[n // 10] + "kümmend"
        return tens if n % 10 == 0 else f"{tens} {ONES[n % 10]}"
    hundreds = "sada" if n < 200 else ONES[n // 100] + "sada"
    return hundreds if n % 100 == 0 else f"{hundreds} {words(n % 100)}"


def main() -> int:
    path = pathlib.Path(__file__).resolve().parents[2] / "i18n" / "texts.csv"
    rows = list(csv.reader(io.StringIO(path.read_text(encoding="utf-8"))))
    header, body = rows[0], [r for r in rows[1:] if r and not r[0].startswith("num.")]
    body += [[f"num.{n}", words(n)] for n in range(0, 1001)]
    out = io.StringIO()
    csv.writer(out, lineterminator="\n").writerows([header] + body)
    path.write_text(out.getvalue(), encoding="utf-8")
    print(f"{len(body)} texts written to {path}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
