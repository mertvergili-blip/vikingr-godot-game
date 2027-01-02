"""Last touches to an exported web build: python3 tools/finish_web.py <folder>

Godot 4.3 copies a whole sound every time it is played, music too, and phones
run out of memory. Later versions play from the one buffer; so does this."""
import pathlib
import shutil
import sys

OLD = "getAudioBuffer(){return this._duplicateAudioBuffer()}"
NEW = "getAudioBuffer(){return this._audioBuffer}"

# Long pieces are kept at half the rate: they hold nothing worth hearing above
# 11 kHz and would fill most of the memory sound takes.
LONG_OLD = "const audioBuffer=GodotAudio.ctx.createBuffer(numberOfChannels,framesTotal,sampleRate);audioBuffer.copyToChannel(new Float32Array(subLeft),0,0);audioBuffer.copyToChannel(new Float32Array(subRight),1,0);"
LONG_NEW = ("const half=framesTotal>sampleRate*8;const thin=(a)=>{if(!half)return new Float32Array(a);"
	"const n=framesTotal>>1,b=new Float32Array(n);for(let i=0;i<n;i++)b[i]=(a[i?2*i-1:0]+2*a[2*i]+a[2*i+1])/4;return b};"
	"const audioBuffer=GodotAudio.ctx.createBuffer(numberOfChannels,half?framesTotal>>1:framesTotal,half?sampleRate/2:sampleRate);"
	"audioBuffer.copyToChannel(thin(subLeft),0,0);audioBuffer.copyToChannel(thin(subRight),1,0);")

out = pathlib.Path(sys.argv[1])
js = out / "index.js"
code = js.read_text()
for old, new in ((OLD, NEW), (LONG_OLD, LONG_NEW)):
    if code.count(old) != 1:
        sys.exit("index.js is not the one this patch was written for")
    code = code.replace(old, new)
js.write_text(code)
shutil.copy(pathlib.Path(__file__).parent.parent / "web" / "manifest.json", out)
