"""Check OpenLane metrics and plot the actual SKY130 routing polygons."""
import csv
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
import gdstk

run = Path(sys.argv[1])
out = Path("build/report")
out.mkdir(exist_ok=True)
with (run/"reports/metrics.csv").open() as f:
    metrics, = csv.DictReader(f)
assert metrics["flow_status"] == "flow completed"
checks = ["tritonRoute_violations", "Magic_violations", "lvs_total_errors",
          "pin_antenna_violations", "net_antenna_violations"]
for field in checks:
    assert int(metrics[field]) == 0, (field, metrics[field])
fields = ["design_name", "flow_status", "STD_CELL_LIBRARY", "CLOCK_PERIOD",
          "DIEAREA_mm^2", "synth_cell_count", "wire_length", "vias"] + checks
(out/"metrics.txt").write_text("".join(f"{k} = {metrics[k]}\n" for k in fields))
sta, = (run/"reports/signoff").glob("*-sta-rcx_nom/multi_corner_sta.summary.rpt")
(out/"timing.rpt").write_bytes(sta.read_bytes())
print(sta.read_text()[:1500])
log = Path("build/flow.log").read_text()
for test in ("setup", "hold"):
    assert f"no {test} violations" in log, test
gds = gdstk.read_gds("build/export/event_counter.gds")
top, = gds.top_level()
assert top.name == "event_counter"
im = Image.new("RGB", (1160, 1230), "#0a1421")
d = ImageDraw.Draw(im)
font = ImageFont.truetype("DejaVuSansMono.ttf",24)
d.text((30,16), "event_counter   /   SKY130 HD   /   100 x 100 um", "#e5f3ff",font)
for idx, color in enumerate(("#3c688a","#25c4b0","#ffb945","#da7aff")):
    polygons = top.get_polygons(layer=68+idx, datatype=20)
    assert polygons
    for poly in polygons:
        d.polygon([(30+11*x,1160-11*y) for x,y in poly.points], fill=color)
    d.text((30+idx*280,1180),f"Metal {idx+1}",color,font)
d.rectangle((30,60,1130,1160),outline="#abc0cf",width=2)
im.save(out/"layout.png")
