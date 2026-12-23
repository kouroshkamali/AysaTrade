"""Checks a release and writes its title and notes (used by .github/workflows/release.yml).
release/VERSION = version to publish; the notes are that version's section of CHANGELOG.md."""
import os, re, sys

INSTALL = ("**Install / update:** download `AysaTrade.ex5`, copy it to `MQL5\\Experts` over the old file (File › Open Data Folder) "
           "and restart MT5. Your settings are kept. Free forever. Official sources: https://aysatrade.ir and this repository.\n")

def main(out):
    ver = open("release/VERSION", encoding="utf-8").read().strip()
    if not re.fullmatch(r"v\d+\.\d+\.\d+", ver): sys.exit("release/VERSION must look like v1.2.3")
    m = re.search(r'#define TA_VER "([^"]+)"', open("src/AysaTrade.mq5", encoding="utf-8-sig").read())
    if not m or m.group(1) != ver: sys.exit(f"src/AysaTrade.mq5 is {m and m.group(1)}, release/VERSION is {ver}")
    log = open("CHANGELOG.md", encoding="utf-8").read().replace("\r\n", "\n")
    s = re.search(rf"^## {re.escape(ver)}(?![\d.])([^\n]*)\n(.*?)(?=^## |\Z)", log, re.M | re.S)
    if not s or not s.group(2).strip(): sys.exit(f"CHANGELOG.md has no text for {ver}")
    for f, head in (("release/AysaTrade.ex5", b""), ("docs/AysaTrade-Guide-FA.pdf", b"%PDF"), ("docs/AysaTrade-Guide-EN.pdf", b"%PDF")):
        b = open(f, "rb").read()
        if len(b) < 100_000 or not b.startswith(head): sys.exit(f"{f} looks wrong ({len(b)} bytes)")
    title = "Aysa Trade " + ver + re.sub(r"\s*\(\d{4}-\d\d-\d\d\)\s*$", "", s.group(1))
    os.makedirs(out, exist_ok=True)
    open(f"{out}/title.txt", "w", encoding="utf-8").write(title)
    open(f"{out}/notes.md", "w", encoding="utf-8").write(s.group(2).strip() + "\n\n" + INSTALL)
    open(f"{out}/version.txt", "w", encoding="utf-8").write(ver)
    print(title)

main(sys.argv[1])
