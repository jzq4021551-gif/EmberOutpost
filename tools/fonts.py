"""Build a compact, redistributable UI font containing all in-game text."""
from pathlib import Path
from fontTools import subset
import hashlib
import urllib.request

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / ".local/NotoSansSC.ttf"
SOURCE.parent.mkdir(exist_ok=True)
URL = "https://raw.githubusercontent.com/google/fonts/main/ofl/notosanssc/NotoSansSC%5Bwght%5D.ttf"
if not SOURCE.exists():
    urllib.request.urlretrieve(URL, SOURCE)
digest = hashlib.sha256(SOURCE.read_bytes()).hexdigest()
if digest != "a3041811a78c361b1de50f953c805e0244951c21c5bd412f7232ef0d899af0da":
    raise RuntimeError("Noto Sans SC source changed. Check the upstream font and its OFL before updating the pinned hash.")
print("Noto Sans SC", digest)
text = "".join(chr(i) for i in range(32, 127)) + "　，。／【】·×▲▼◆→—…！？％：－＋"
for file in (ROOT / "game").rglob("*"):
    if file.suffix in {".gd", ".tscn", ".godot", ".tres"} and ".godot" not in file.parts:
        text += file.read_text(encoding="utf-8")
options = subset.Options()
options.name_IDs = ["*"]
options.name_languages = ["*"]
options.layout_features = ["*"]
font = subset.load_font(str(SOURCE), options)
subsetter = subset.Subsetter(options=options)
subsetter.populate(text=text)
subsetter.subset(font)
target = ROOT / "game/ui/fonts/OutpostSC.ttf"
subset.save_font(font, str(target), options)
print(len(font.getBestCmap()), "glyphs mapped,", target.stat().st_size, "bytes")
