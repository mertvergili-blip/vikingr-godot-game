# bakes a prop into the game's own size and grip: src out scale turn_y(deg) ox oy oz tex
import sys,json,struct,io,numpy as np
from PIL import Image
from glb import G
src,out,s,deg,ox,oy,oz,tex=sys.argv[1],sys.argv[2],*map(float,sys.argv[3:9]); a=G(src); pr=a.j["meshes"][0]["primitives"][0]; at=pr["attributes"]
P,N,UV=[a.acc(at[k]).astype(float) for k in("POSITION","NORMAL","TEXCOORD_0")]; I=a.acc(pr["indices"]).astype("u4").ravel()
t=np.radians(deg); r=np.array([[np.cos(t),0,np.sin(t)],[0,1,0],[-np.sin(t),0,np.cos(t)]]); P=(P+[ox,oy,oz])@r.T*s; N=N@r.T
bufs=[P.astype("f4"),N.astype("f4"),UV.astype("f4"),I]; buf=b"".join(b.tobytes() for b in bufs); o=0; v=[]
for b in bufs: v.append({"buffer":0,"byteOffset":o,"byteLength":b.nbytes}); o+=b.nbytes
ac=[{"bufferView":0,"componentType":5126,"count":len(P),"type":"VEC3","min":P.min(0).tolist(),"max":P.max(0).tolist()},{"bufferView":1,"componentType":5126,"count":len(P),"type":"VEC3"},{"bufferView":2,"componentType":5126,"count":len(P),"type":"VEC2"},{"bufferView":3,"componentType":5125,"count":len(I),"type":"SCALAR"}]
j={"asset":{"version":"2.0"},"scene":0,"scenes":[{"nodes":[0]}],"nodes":[{"mesh":0,"name":"prop"}],"meshes":[{"primitives":[{"attributes":{"POSITION":0,"NORMAL":1,"TEXCOORD_0":2},"indices":3}]}],"buffers":[{"byteLength":len(buf)}],"bufferViews":v,"accessors":ac}
js=json.dumps(j).encode(); js+=b" "*(-len(js)%4)
open(out+".glb","wb").write(struct.pack("<III",0x46546C67,2,28+len(js)+len(buf))+struct.pack("<II",len(js),0x4E4F534A)+js+struct.pack("<II",len(buf),0x4E4942)+buf)
b=a.j["materials"][0]["pbrMetallicRoughness"]["baseColorTexture"]["index"]; w=a.j["bufferViews"][a.j["images"][a.j["textures"][b]["source"]]["bufferView"]]
Image.open(io.BytesIO(a.b[w.get("byteOffset",0):][:w["byteLength"]])).convert("RGB").resize((int(tex),)*2,3).save(out+".jpg",quality=90); print(P.min(0),P.max(0))
