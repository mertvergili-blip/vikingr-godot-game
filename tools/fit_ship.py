# the longship: game size, bow to -z; and a small picture of the hull's width, so the sea can stay out of it
import struct
from ras import *
OUT="/home/user/vikingr-godot-game/assets/props/"; P,N,UV,I,T=load("longship"); print(P.min(0),P.max(0))
sx,sy,sz=4.35,7.0,7.6; KEEL=-.80
Q=np.stack([-P[:,2]*sx,P[:,1]*sy+KEEL,P[:,0]*sz],1); M=np.stack([-N[:,2]/sx,N[:,1]/sy,N[:,0]/sz],1); M/=np.linalg.norm(M,axis=1,keepdims=True)
print("size",Q.min(0),Q.max(0))
C=Q[I]; loose=((np.abs(C[:,:,0])+.24-1.46*np.clip(1-(C[:,:,2]/7.1)**2,0,1)**.9).max(1)<0)&(C[:,:,1].min(1)>.70)&(C[:,:,1].max(1)<1.25)&(np.abs(C[:,:,2]).max(1)<5.2); print("loose oars",loose.sum(),"of",len(I)); I=I[~loose]
Z=np.linspace(-7.5,7.5,128); Y=np.linspace(-.9,1.5,48); W=np.zeros((48,128)); tri=Q[I]
for a,z in enumerate(Z):
    t=tri[(tri[:,:,2].min(1)<=z)&(tri[:,:,2].max(1)>=z)]; seg=[]
    for q in t:
        p=[]
        for i in range(3):
            u,v=q[i],q[(i+1)%3]
            if (u[2]-z)*(v[2]-z)<0: k=(z-u[2])/(v[2]-u[2]); p.append(u+(v-u)*k)
        if len(p)==2: seg.append(p)
    for b,y in enumerate(Y):
        xs=[abs(u[0]+(v[0]-u[0])*(y-u[1])/(v[1]-u[1])) for u,v in seg if (u[1]-y)*(v[1]-y)<0]
        W[b,a]=max(xs) if xs else 0
b0=np.searchsorted(Y,.02)           # above this the shields hang outside: carry the planks on upwards
for b in range(b0,48): W[b]=np.where(W[b]>0,np.minimum(W[b],W[b0-1]+.10*(Y[b]-Y[b0-1])),W[b-1]*(Y[b]<.9))
print("widths amidships",dict(zip(Y.round(2)[::5],W[::5,64].round(2)))); print("along waterline",W[np.searchsorted(Y,.0)][::8].round(2))
Image.fromarray((np.clip(W/2.0,0,1)*255).astype("u1")).save(OUT+"longship_hull.png")
bufs=[Q.astype("f4"),M.astype("f4"),UV.astype("f4"),I.astype("u4").ravel()]
v=[];o=0
for b in bufs: v.append({"buffer":0,"byteOffset":o,"byteLength":b.nbytes}); o+=b.nbytes
buf=b"".join(b.tobytes() for b in bufs)
ac=[{"bufferView":0,"componentType":5126,"count":len(Q),"type":"VEC3","min":bufs[0].min(0).tolist(),"max":bufs[0].max(0).tolist()},{"bufferView":1,"componentType":5126,"count":len(Q),"type":"VEC3"},{"bufferView":2,"componentType":5126,"count":len(Q),"type":"VEC2"},{"bufferView":3,"componentType":5125,"count":I.size,"type":"SCALAR"}]
j={"asset":{"version":"2.0"},"scene":0,"scenes":[{"nodes":[0]}],"nodes":[{"mesh":0,"name":"longship"}],"meshes":[{"primitives":[{"attributes":{"POSITION":0,"NORMAL":1,"TEXCOORD_0":2},"indices":3}]}],"buffers":[{"byteLength":len(buf)}],"bufferViews":v,"accessors":ac}
js=json.dumps(j).encode() if 0 else __import__("json").dumps(j).encode(); js+=b" "*(-len(js)%4)
open(OUT+"longship.glb","wb").write(struct.pack("<III",0x46546C67,2,28+len(js)+len(buf))+struct.pack("<II",len(js),0x4E4F534A)+js+struct.pack("<II",len(buf),0x4E4942)+buf)
im=Image.fromarray(T); im.resize((1024,)*2,3).save(OUT+"longship.jpg",quality=90); im.resize((512,)*2,3).save(OUT+"longship_s.jpg",quality=90)
# section amidships and along the keel, to see where deck and benches lie
d=Image.new("RGB",(1500,700),"white"); g=ImageDraw.Draw(d)
for q in tri:
    for (ax,c,ox,lim) in((0,2,1250,0),(2,0,620,0)):
        p=[]
        for i in range(3):
            u,w=q[i],q[(i+1)%3]; cc=.35 if c==2 else .2
            if (u[c]-cc)*(w[c]-cc)<0: k=(cc-u[c])/(w[c]-u[c]); p.append(u+(w-u)*k)
        if len(p)==2: g.line([(ox+r[ax]*(80 if ax==2 else 110),600-(r[1]+.8)*110) for r in p],fill=0,width=2)
for h in np.arange(-.8,4.5,.5): g.line([(0,600-(h+.8)*110),(1500,600-(h+.8)*110)],fill=(200,210,255)); g.text((2,600-(h+.8)*110),f"{h:.1f}",fill="blue")
d.save("w5.png")
