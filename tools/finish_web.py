"""Last touches to an exported web build: python3 tools/finish_web.py <folder>

Godot 4.3 copies a whole sound every time it is played, music too, and phones
run out of memory. Later versions play from the one buffer; so does this."""
import pathlib
import shutil
import sys

OLD = "getAudioBuffer(){return this._duplicateAudioBuffer()}"
NEW = "getAudioBuffer(){return this._audioBuffer}"

out = pathlib.Path(sys.argv[1])
js = out / "index.js"
code = js.read_text()
if code.count(OLD) != 1:
    sys.exit("index.js is not the one this patch was written for")
js.write_text(code.replace(OLD, NEW))
shutil.copy(pathlib.Path(__file__).parent.parent / "web" / "manifest.json", out)
