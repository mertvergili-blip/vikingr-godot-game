# binds a standing bird: body, neck in two, head, two legs -> glb + jpg + json
import sys,json,struct
from ras import *
n=sys.argv[1]; out="/home/user/vikingr-godot-game/assets/animals/"+n
D={"hen":dict(s=.205,off=-.02,hip=(.06,.46),knee=(.30,.42),na=(.42,1.12),nb=(.56,1.38),hd=(.64,1.58),tex=512),
"rooster":dict(s=.225,off=-.04,hip=(.20,.42),knee=(.27,.38),na=(.42,1.02),nb=(.52,1.32),hd=(.60,1.52),tex=512),
"falcon":dict(s=.17,off=.05,hip=(.0,.3),knee=(-2,-1),na=(.28,1.30),nb=(.32,1.42),hd=(.36,1.52),tex=512)}[n]
P,N,UV,I,T=load(n); ss=lambda a,b,x:(lambda k:k*k*(3-2*k))(np.clip((x-a)/(b-a),0,1)); pt=lambda q,x=0.:np.array([x,q[1],q[0]])
ax=pt(D["hd"])-pt(D["na"]); L=np.linalg.norm(ax); ax/=L; t=((P-pt(D["na"]))@ax)/L; mb=((pt(D["nb"])-pt(D["na"]))@ax)/L
if n!="falcon": t=np.where(P[:,2]<.12,-1,t)
a,b,c=ss(-.35,.30,t),ss(mb-.25,mb+.25,t),ss(.82,1.12,t); W=np.zeros((len(P),6)); W[:,1]=a-b*a; W[:,2]=a*b*(1-c); W[:,3]=a*b*c; W[:,0]=1-a
foot=P[P[:,1]<.1]; lx=float(np.abs(foot[:,0]).mean()); g=1-ss(D["knee"][0],D["knee"][1],P[:,1])
for k,sg in((4,1),(5,-1)): m=g*(P[:,0]*sg>0); W[:,k]=m; W[:,:4]*=(1-m)[:,None]
B=[("body",-1,np.zeros(3)),("neck_a",0,pt(D["na"])),("neck_b",1,pt(D["nb"])),("head",2,pt(D["hd"])),("leg_0",0,pt(D["hip"],lx)),("leg_1",0,pt(D["hip"],-lx))]
s,off=D["s"],D["off"]; G_=lambda q:np.asarray(q)*[-s,s,-s]+[0,0,off]; Q=G_(P); J=[np.zeros(3) if i==0 else G_(b[2]) for i,b in enumerate(B)]
ix=np.argsort(-W,1)[:,:4]; w4=np.take_along_axis(W,ix,1); w4/=w4.sum(1,keepdims=True); ix[w4==0]=0
bufs=[Q.astype("f4"),(N*[-1,1,-1]/np.linalg.norm(N,axis=1,keepdims=True).clip(1e-6)).astype("f4"),UV.astype("f4"),ix.astype("u1"),w4.astype("f4"),np.zeros((len(Q),4),"f4")+[0,0,0,1],I.astype("u4").ravel(),np.stack([np.block([[np.eye(3),-j[:,None]],[np.zeros((1,3)),1]]).T for j in J]).astype("f4")]; bufs[5]=bufs[5].astype("f4")
ty=["VEC3","VEC3","VEC2","VEC4","VEC4","VEC4","SCALAR","MAT4"]; ct=[5126,5126,5126,5121,5126,5126,5125,5126]; o=0;bv=[];ac=[]
for k,x in enumerate(bufs): bv.append({"buffer":0,"byteOffset":o,"byteLength":x.nbytes}); o+=x.nbytes; ac.append({"bufferView":k,"componentType":ct[k],"count":len(x),"type":ty[k]})
ac[0]["min"],ac[0]["max"]=bufs[0].min(0).tolist(),bufs[0].max(0).tolist(); buf=b"".join(x.tobytes() for x in bufs)
nodes=[{"name":b[0],"translation":(J[i]-(J[b[1]] if b[1]>=0 else 0)).tolist()} for i,b in enumerate(B)]
for i,b in enumerate(B):
    if b[1]>=0: nodes[b[1]].setdefault("children",[]).append(i)
nodes.append({"name":"skin","mesh":0,"skin":0}); nodes.append({"name":n,"children":[0,len(B)]})
g={"asset":{"version":"2.0"},"scene":0,"scenes":[{"nodes":[len(B)+1]}],"nodes":nodes,"skins":[{"joints":list(range(len(B))),"inverseBindMatrices":7}],"meshes":[{"name":n,"primitives":[{"attributes":{"POSITION":0,"NORMAL":1,"TEXCOORD_0":2,"JOINTS_0":3,"WEIGHTS_0":4,"COLOR_0":5},"indices":6}]}],"buffers":[{"byteLength":len(buf)}],"bufferViews":bv,"accessors":ac}
q=json.dumps(g).encode(); q+=b" "*(-len(q)%4)
open(out+".glb","wb").write(struct.pack("<III",0x46546C67,2,28+len(q)+len(buf))+struct.pack("<II",len(q),0x4E4F534A)+q+struct.pack("<II",len(buf),0x4E4942)+buf)
Image.fromarray(T).resize((D["tex"],)*2,3).save(out+".jpg",quality=90); json.dump({"joints":{b[0]:[round(float(x),4) for x in j] for b,j in zip(B,J)}},open(out+".json","w"),indent=1)
print(n,Q.min(0).round(3),Q.max(0).round(3),"legs at",lx)
