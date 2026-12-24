"""Build HUD's offline prefix table from public IEEE registration data."""
import csv
import io
import re
import sys
from pathlib import Path
from urllib.request import urlopen

def registry(source):
    if len(sys.argv) > 1:
        return (Path(sys.argv[1]) / Path(source).name).read_bytes()
    with urlopen("https://standards-oui.ieee.org/" + source, timeout=60) as response:
        return response.read()

vendors = {}
for size, source in [(6, "oui/oui.csv"), (7, "oui28/mam.csv"), (9, "oui36/oui36.csv")]:
    rows = csv.DictReader(io.StringIO(registry(source).decode("utf-8-sig")))
    for row in rows:
        prefix = row["Assignment"].upper()
        if len(prefix) != size or not re.fullmatch("[0-9A-F]+", prefix):
            raise ValueError("Unexpected IEEE prefix")
        name = " ".join(row["Organization Name"].split())
        if name and name not in ("Private", "IEEE Registration Authority"):
            vendors[prefix] = name

output = Path(__file__).resolve().parents[1] / "HUD" / "vendors.tsv"
output.write_text("".join(f"{key}\t{vendors[key]}\n" for key in sorted(vendors)), encoding="utf-8")
