"""Optional source refresh. From the package root run python data-raw/coalPower.py
[path/to/f923_2023.zip] with openpyxl installed, then Rscript data-raw/coalPower.R.
"""
import csv
import hashlib
import io
import sys
import urllib.request
import zipfile
from collections import defaultdict
from pathlib import Path

import openpyxl

url = "https://www.eia.gov/electricity/data/eia923/archive/xls/f923_2023.zip"
raw = Path(sys.argv[1]).read_bytes() if len(sys.argv) > 1 else urllib.request.urlopen(url).read()
if hashlib.sha256(raw).hexdigest() != "f96326c003bcdc0534144718c96fa8c31f803190e92b936b97d210db27acc557":
    raise ValueError("Review the EIA revision before refreshing these data")
with zipfile.ZipFile(io.BytesIO(raw)) as archive:
    book = openpyxl.load_workbook(io.BytesIO(archive.read(
        "EIA923_Schedules_2_3_4_5_M_12_2023_Final_Revision.xlsx")), read_only=True, data_only=True)

plants = {3407: "Kingston", 1379: "Shawnee"}
generation = defaultdict(float)
totals = defaultdict(lambda: [0., 0.])
for row in book["Page 1 Generation and Fuel Data"].iter_rows(min_row=7, values_only=True):
    if row[0] in plants and row[15] == "COL":
        assert row[5] == 18642 and row[-1] == 2023 and row[14] in ("BIT", "SUB")
        generation[row[0]] += row[-2]
for row in book["Page 5 Fuel Receipts and Costs"].iter_rows(min_row=6, values_only=True):
    if row[2] in plants and row[8] == "Coal":
        assert row[23] == 18642 and row[0] == 2023 and row[20] > 0
        heat = row[15] * row[16]
        bill = totals[row[2], row[14]]
        bill[0] += heat
        bill[1] += heat * row[20] / 100  # cents per MMBtu
assert len(totals) == 9 and set(generation) == set(plants)
with open("data-raw/coalPower.csv", "w", newline="") as out:
    writer = csv.writer(out, lineterminator="\n")
    writer.writerow(["plantID", "plant", "supplier", "heat", "dollars", "plantMWh"])
    for (pid, seller), (heat, cost) in sorted(totals.items(), key=lambda x: (plants[x[0][0]], x[0][1])):
        writer.writerow([pid, plants[pid], seller, round(heat, 6), round(cost, 6), round(generation[pid], 6)])
