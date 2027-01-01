# fits a rigged model (ue5 names) onto the game's skeleton by giving every bone its own bind matrix
import sys,json,struct,io,numpy as np
from PIL import Image
from glb import G
np.set_printoptions(precision=3,suppress=True)
src,out,name,tex=sys.argv[1],sys.argv[2],sys.argv[3],int(sys.argv[4])
R="/home/user/vikingr-godot-game/"
a=G(src); u=G(R+"assets/characters/UAL1_Standard.glb")
an,ab,_=a.bones()
un,ub,_=u.bones()
A={n:m[:3,3].copy() for n,m in zip(an,ab)}; U={n:m[:3,3].copy() for n,m in zip(un,ub)}
A["Head"]=A["head"]
R_={}
if name=="heroine":    # its rig came back without names: read them off the places
    for s_,w,c in(("l","047",(72,76,80,84,88)),("r","043",(52,56,60,64,68))):
        R_["Bone_"+w]="hand_"+s_
        for f,k in zip(("thumb","pinky","ring","index","middle"),c):
            for i in range(4): R_[f"Bone_{k-i:03d}"]=f"{f}_0{min(i+1,3)}_{s_}"+("_end" if i==3 else "")
    R_.update({"Bone_046":"lowerarm_l","Bone_045":"lowerarm_l","Bone_042":"lowerarm_r","Bone_041":"lowerarm_r","Bone_040":"clavicle_l","Bone_039":"clavicle_l","Bone_036":"clavicle_r","Bone_035":"clavicle_r"})
    for k,v in R_.items():
        if v[:5]!="hand_" and "arm" not in v and "clav" not in v: A[v]=A[k]
lost=[s_ for s_ in "lr" if f"middle_01_{s_}" not in A]
for s_ in lost:         # a hand without fingers takes the other hand's, mirrored
    o="lr"["rl".index(s_)]
    for k in list(A):
        if k.endswith("_"+o) and k.split("_")[0] in("thumb","index","middle","ring","pinky"): A[k[:-1]+s_]=A["hand_"+s_]+(A[k]-A["hand_"+o])*[-1,1,1]
unit=lambda v:v/np.linalg.norm(v)
def rot(p,q):
    p,q=unit(p),unit(q); v=np.cross(p,q); c=p@q; k=np.array([[0,-v[2],v[1]],[v[2],0,-v[0]],[-v[1],v[0],0]]); return np.eye(3)+k+k@k/(1+c)
def about(x,t):
    x=unit(x); k=np.array([[0,-x[2],x[1]],[x[2],0,-x[0]],[-x[1],x[0],0]]); return np.eye(3)+np.sin(t)*k+(1-np.cos(t))*k@k
def put(f,t,r=np.eye(3),s=1.0,d=None):
    S=np.eye(3)
    if d is not None: d=unit(d); S+= (s-1)*np.outer(d,d)
    m=np.eye(4); m[:3,:3]=r@S; m[:3,3]=t-m[:3,:3]@f; return m
T={}
hipA=(A["thigh_l"]+A["thigh_r"])/2; hipU=(U["thigh_l"]+U["thigh_r"])/2; shA=(A["upperarm_l"]+A["upperarm_r"])/2; shU=(U["upperarm_l"]+U["upperarm_r"])/2
def lift(y):
    k=np.clip((y-hipA[1])/(shA[1]-hipA[1]),0,1); d=(1-k)*(hipU-hipA)+k*(shU-shA); d[2]*=.6; return d
for b,y in(("pelvis",hipA[1]),("spine_01",1.10),("spine_02",1.24),("spine_03",1.38),("neck_01",1.5),("Head",1.6)): T[b]=put(np.zeros(3),lift(y))
for s in "lr":
    T["clavicle_"+s]=put(A["upperarm_"+s],A["upperarm_"+s]+lift(1.433)*[0,1,1])
    for p,c in(("upperarm_","lowerarm_"),("lowerarm_","hand_")):
        da,du=A[c+s]-A[p+s],U[c+s]-U[p+s]; T[p+s]=put(A[p+s],U[p+s],rot(da,du),np.linalg.norm(du)/np.linalg.norm(da),da)
    for f,g in(("index","middle"),("ring","pinky")):  # mitten hands
        if f"{f}_01_{s}" not in A:
            for i in(1,2,3): A[f"{f}_0{i}_{s}"]=A[f"{g}_0{i}_{s}"]+[0,0,.01 if f=="index" else .012]
    # the palm: turn about the arm until the knuckles line up
    da,du=A["middle_01_"+s]-A["hand_"+s],U["middle_01_"+s]-U["hand_"+s]; r=rot(da,du); x=unit(du)
    ka=r@(A["index_01_"+s]-A["pinky_01_"+s]); ku=U["index_01_"+s]-U["pinky_01_"+s]; ka-=x*(ka@x); ku=ku-x*(ku@x)
    t=np.arctan2(np.cross(ka,ku)@x,ka@ku); print("palm turn",s,np.degrees(t)); rh=about(x,t)@r
    g=np.linalg.norm(du)/np.linalg.norm(da); print("hand scale",g); g=min(g,1.12)
    T["hand_"+s]=put(A["hand_"+s],U["hand_"+s],rh*g)
    m=T["lowerarm_"+s]; ax=unit(U["hand_"+s]-U["lowerarm_"+s]); q=about(ax,t*.5); n=np.eye(4); n[:3,:3]=q; n[:3,3]=U["lowerarm_"+s]-q@U["lowerarm_"+s]; T["lowerarm_"+s]=n@m
    for f in("index","middle","ring","pinky","thumb"):
        for i in(1,2,3):
            b=f"{f}_0{i}_{s}"; nx=f"{f}_0{i+1}_{s}" if i<3 else f"{f}_04_leaf_{s}"
            e=A[nx] if i<3 else A[b]+(A[b]-A[f"{f}_02_{s}"]); da,du=e-A[b],U[nx]-U[b]
            # the finger sits where the hand carries it
            T[b]=T["hand_"+s]@put(A[b],A[b],np.linalg.inv(rh)@rot(rh@da,du)@rh)
            if f!="thumb": T[b][:3,3]+= 0
    # legs: the ankle of the source sits higher; take the point on the shin at the game's ankle height
    fa=A["foot_"+s].copy(); fa[1]=U["foot_"+s][1]
    for p,ea,eu in(("thigh_",A["calf_"+s],U["calf_"+s]),("calf_",fa,U["foot_"+s])):
        da,du=ea-A[p+s],eu-U[p+s]; T[p+s]=put(A[p+s],U[p+s],rot(da,du),np.linalg.norm(du)/np.linalg.norm(da),da)
    da,du=(A["ball_"+s]-A["foot_"+s])*[1,0,1],(U["ball_"+s]-U["foot_"+s])*[1,0,1]
    T["foot_"+s]=put(fa,U["foot_"+s],rot(da,du)); T["ball_"+s]=T["foot_"+s].copy()
# mesh
pr=a.j["meshes"][0]["primitives"][0]; at=pr["attributes"]
P,N,UV,J,W=[a.acc(at[k]) for k in("POSITION","NORMAL","TEXCOORD_0","JOINTS_0","WEIGHTS_0")]; I=a.acc(pr["indices"]).astype(np.uint32).ravel()
def target(n):
    if n in U: return n
    if n in R_: return target(R_[n])
    if n.startswith("head"): return "Head"
    return n.replace("_end","") 
M=np.zeros((len(an),len(un)))
for i,q in enumerate(an):
    if q.startswith("Bone_") and q not in R_:   # skirt: hangs from the belt, pushed by the thighs
        x,y=ab[i][0,3],ab[i][1,3]
        if y>1.25: M[i,un.index("Head")]=1; continue   # loose locks of hair
        k=np.clip((1.06-y)/.30,0,1)*.6; l=.5+np.clip(x/.2,-.5,.5); M[i,un.index("pelvis")]=1-k; M[i,un.index("thigh_l")]=k*l; M[i,un.index("thigh_r")]=k*(1-l)
    else: M[i,un.index(target(q))]=1
W=W.astype(float); full=np.einsum("vk,vkb->vb",W,M[J]); 
for s_ in lost:
    from scipy.spatial import cKDTree
    o="lr"["rl".index(s_)]; hi=[i for i,n in enumerate(un) if n.endswith("_"+s_) and n.split("_")[0]=="hand"][0]; ho=un.index("hand_"+o)
    mine=np.where(full[:,hi]>.5)[0]; src=np.where(full[:,[i for i,n in enumerate(un) if n.endswith("_"+o) and n.split("_")[0] in("hand","thumb","index","middle","ring","pinky")]].sum(1)>.5)[0]
    q=cKDTree(P[src]).query((P[mine]-A["hand_"+s_])*[-1,1,1]+A["hand_"+o])[1]; ot=full[src[q]].copy(); sw=[un.index(n[:-1]+(s_ if n[-1]==o else o)) if n[-2:] in("_l","_r") and n[:-1]+(s_ if n[-1]==o else o) in un else i for i,n in enumerate(un)]; full[mine]=ot[:,sw]
ss=lambda a,b,x:(lambda k:k*k*(3-2*k))(np.clip((x-a)/(b-a),0,1))
if len(sys.argv)>5:   # a long dress: its cloth follows the thighs only, soft across the middle
    hem=float(sys.argv[5]); y=P[:,1]; on=ss(hem-.012,hem+.012,y)*(1-ss(.92,1.04,y)); arm=full[:,[i for i,n in enumerate(un) if any(t in n for t in("arm","hand","index","middle","ring","pinky","thumb"))]].sum(1)>.05; on[arm]=0
    k=(1-ss(.62,1.0,y))*.88; l=ss(-.16,.16,P[:,0]); D=np.zeros_like(full); D[:,un.index("pelvis")]=1-k; D[:,un.index("thigh_l")]=k*l; D[:,un.index("thigh_r")]=k*(1-l); full=full*(1-on)[:,None]+D*on[:,None]
J2=np.argsort(-full,1)[:,:4]; W=np.take_along_axis(full,J2,1); W/=W.sum(1,keepdims=True); J2[W==0]=0
IB=np.stack([np.linalg.inv(ub[i])@T.get(n,np.eye(4)) for i,n in enumerate(un)]).transpose(0,2,1).astype("f4")
print("used",sorted({un[i] for i in np.unique(J2[W>0])}))
import pickle; pickle.dump((P,N,UV,J2,W,I,T,un,ub,IB),open("meshy/"+name+".pkl","wb"))
buf=b"";views=[];accs=[]
def add(x,ct,ty,mm=False,tg=None):
    global buf
    buf+=b"\0"*(-len(buf)%4); v={"buffer":0,"byteOffset":len(buf),"byteLength":x.nbytes}
    if tg: v["target"]=tg
    views.append(v); buf+=x.tobytes(); d={"bufferView":len(views)-1,"componentType":ct,"count":len(x) if x.ndim>1 else x.size,"type":ty}
    if mm: d["min"],d["max"]=x.min(0).tolist(),x.max(0).tolist()
    accs.append(d); return len(accs)-1
at={"POSITION":add(P.astype("f4"),5126,"VEC3",True,34962),"NORMAL":add(N.astype("f4"),5126,"VEC3",False,34962),"TEXCOORD_0":add(UV.astype("f4"),5126,"VEC2",False,34962),"JOINTS_0":add(J2.astype("u1"),5121,"VEC4",False,34962),"WEIGHTS_0":add(W.astype("f4"),5126,"VEC4",False,34962)}
ix=add(I.astype("u4"),5125,"SCALAR",False,34963); ib=add(IB.reshape(-1,16),5126,"MAT4")
nodes=json.loads(json.dumps(u.j["nodes"])); mi=[i for i,n in enumerate(nodes) if "mesh" in n]; 
for i in mi: nodes[i]["mesh"]=0; nodes[i]["skin"]=0
j={"asset":{"version":"2.0"},"scene":0,"scenes":u.j["scenes"],"nodes":nodes,"skins":[{"joints":u.j["skins"][0]["joints"],"inverseBindMatrices":ib}],"meshes":[{"name":name,"primitives":[{"attributes":at,"indices":ix}]}],"buffers":[{"byteLength":len(buf)}],"bufferViews":views,"accessors":accs}
js=json.dumps(j).encode(); js+=b" "*(-len(js)%4); buf+=b"\0"*(-len(buf)%4)
open(out+".glb","wb").write(struct.pack("<III",0x46546C67,2,28+len(js)+len(buf))+struct.pack("<II",len(js),0x4E4F534A)+js+struct.pack("<II",len(buf),0x4E4942)+buf)
mat=a.j["materials"][0]; 
def im(t):
    v=a.j["bufferViews"][a.j["images"][a.j["textures"][t["index"]]["source"]]["bufferView"]]; return Image.open(io.BytesIO(a.b[v.get("byteOffset",0):][:v["byteLength"]])).convert("RGB")
pb=mat["pbrMetallicRoughness"]; im(pb["baseColorTexture"]).resize((tex,tex),3).save(out+".jpg",quality=90); im(mat["normalTexture"]).resize((1024,1024),3).save(out+"_n.jpg",quality=90); im(pb["metallicRoughnessTexture"]).resize((512,512),3).save(out+"_orm.jpg",quality=88)
import os; print([(f,os.path.getsize(f)//1024) for f in(out+".glb",out+".jpg",out+"_n.jpg",out+"_orm.jpg")])
# the rest pose the game will show, for a quick look
M=np.stack([T.get(n,np.eye(4)) for n in un]); Q=np.einsum("vk,vkij,vj->vi",W,M[J2],np.c_[P,np.ones(len(P))])[:,:3]
print("rest",Q.min(0),Q.max(0))
im=Image.new("L",(1000,500),255); px=im.load()
for v in Q:
    for k,o in((0,250),(2,750)):
        x=int(o+v[k]*240); y=int(480-v[1]*250)
        if 0<=x<1000 and 0<=y<500: px[x,y]=0
im.save("fit.png")
