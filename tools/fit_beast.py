# binds a standing animal to the game's own joints: name -> glb + jpg + json
import sys,json,struct,os
from ras import *
import scipy.sparse as sp, scipy.sparse.linalg as sl
n=sys.argv[1]; out="/home/user/vikingr-godot-game/assets/animals/"+n
D={
"horse":dict(s=1.22,off=-.08,fh=(.36,.80),fk=(.345,.42),ff=(.38,0),hh=(-.52,.90),hk=(-.43,.70),ho=(-.60,.46),hf=(-.54,0),na=(.28,.98),nb=(.47,1.22),hd=(.66,1.40),nose=(.90,1.10),tail=[(-.70,1.08),(-.80,1.0),(-.84,.1)],ear=(.72,1.47),eart=(.75,1.57),body=[(-.6,.98),(.35,.92)],low=[(-.25,.78),(.3,.74)]),
"wolf":dict(s=.66,off=0,fh=(.30,.78),fk=(.30,.38),ff=(.38,0),hh=(-.55,.95),hk=(-.42,.66),ho=(-.68,.36),hf=(-.60,0),na=(.22,1.02),nb=(.42,1.16),hd=(.58,1.30),nose=(.90,1.17),tail=[(-.72,1.08),(-.84,.9),(-.84,.3)],ear=(.64,1.48),eart=(.68,1.63),body=[(-.55,1.02),(.2,.98)],low=[(-.2,.8),(.3,.85)],hinge=(.69,1.185),lip=[(.755,1.172),(.90,1.118)]),
"dog":dict(s=.62,off=-.06,fh=(.27,.74),fk=(.28,.36),ff=(.35,0),hh=(-.70,.92),hk=(-.56,.64),ho=(-.85,.37),hf=(-.78,0),na=(.20,1.05),nb=(.36,1.22),hd=(.48,1.38),nose=(.90,1.30),tail=[(-.85,1.10),(-.90,1.22),(-.78,1.34),(-.6,1.36),(-.5,1.28)],ear=(.52,1.58),eart=(.57,1.76),body=[(-.7,1.02),(.2,1.0)],low=[(-.4,.82),(.3,.85)],hinge=(.65,1.29),lip=[(.72,1.272),(.91,1.262)]),
"deer":dict(s=1.05,off=-.17,fh=(.17,.74),fk=(.155,.36),ff=(.19,0),hh=(-.56,.88),hk=(-.50,.62),ho=(-.745,.44),hf=(-.68,0),na=(.22,.92),nb=(.40,1.12),hd=(.50,1.30),nose=(.80,1.22),tail=[(-.77,1.02),(-.81,.93),(-.80,.82)],ear=(.47,1.36),eart=(.42,1.43),body=[(-.58,.90),(.15,.90)],low=[(-.4,.72),(.15,.72)]),
"doe":dict(s=1.05,off=-.17,fh=(.17,.74),fk=(.155,.36),ff=(.19,0),hh=(-.56,.88),hk=(-.50,.62),ho=(-.745,.44),hf=(-.68,0),na=(.22,.92),nb=(.40,1.12),hd=(.50,1.30),nose=(.80,1.22),tail=[(-.77,1.02),(-.81,.93),(-.80,.82)],ear=(.47,1.36),eart=(.42,1.43),body=[(-.58,.90),(.15,.90)],low=[(-.4,.72),(.15,.72)]),
"hare":dict(s=.25,off=.02,fh=(.24,.82),fk=(.27,.44),ff=(.44,.03),hh=(-.42,.92),hk=(-.36,.60),ho=(-.68,.33),hf=(-.33,.04),na=(.36,1.08),nb=(.46,1.20),hd=(.56,1.28),nose=(.90,1.25),tail=[(-.77,.88),(-.84,.91),(-.92,.93)],ear=(.53,1.47),eart=(.50,1.88),body=[(-.5,1.05),(.25,1.05)],low=[(-.35,.90),(.25,.85)]),
"bear":dict(s=1.0,off=-.15,fh=(.27,.72),fk=(.22,.36),ff=(.36,0),hh=(-.66,.74),hk=(-.60,.42),ho=(-.72,.14),hf=(-.55,.02),na=(.32,.92),nb=(.46,.92),hd=(.60,.93),nose=(.90,.82),tail=[(-.93,.76),(-.95,.72)],ear=(.62,1.07),eart=(.63,1.15),body=[(-.6,.82),(.25,.88)],low=[(-.5,.62),(.3,.66)],hinge=(.67,.80),lip=[(.74,.782),(.92,.770)]),
"sheep":dict(s=.66,off=.0,fh=(.25,.78),fk=(.245,.30),ff=(.30,0),hh=(-.62,.88),hk=(-.55,.58),ho=(-.75,.38),hf=(-.66,0),na=(.36,1.0),nb=(.48,1.14),hd=(.60,1.33),nose=(.92,1.20),tail=[(-.86,1.05),(-.92,.9),(-.91,.75)],ear=(.55,1.4),eart=(.55,1.5),noear=1,body=[(-.65,.92),(.3,.95)],low=[(-.45,.62),(.35,.68)]),
"goat":dict(s=.68,off=.0,fh=(.26,.76),fk=(.28,.33),ff=(.33,0),hh=(-.58,.84),hk=(-.50,.56),ho=(-.72,.37),hf=(-.60,0),na=(.34,.96),nb=(.48,1.10),hd=(.64,1.30),nose=(.92,1.10),tail=[(-.80,.93),(-.90,.85),(-.92,.75)],ear=(.55,1.4),eart=(.55,1.55),noear=1,body=[(-.6,.88),(.3,.90)],low=[(-.4,.60),(.3,.62)])}[n]
P,N,UV,I,T=load('deer' if n=='doe' else n)
def xat(z,y,front):   # middle of the leg at a height
    m=(abs(P[:,1]-y)<.05)&(abs(P[:,2]-z)<.13); x=abs(P[m,0]); return float((x.min()+x.max())/2 if y<.5 else 0) 
def leg(h,k,o,f):
    xk=xat(*k,0) if k[1]<.5 else xat(*(o or k),0); xf=abs(P[(P[:,1]<.06)&(abs(P[:,2]-f[0])<.15)][:,0]); xf=float((xf.min()+xf.max())/2)
    r=[]
    for sg in(1,-1):  # game -x first
        p=[np.array([sg*xk*.95,h[1],h[0]]),np.array([sg*xk,k[1],k[0]])]
        if o: p.append(np.array([sg*(xk+xf)/2,o[1],o[0]]))
        r.append(p+[np.array([sg*xf,f[1],f[0]])])
    return r
pt=lambda q,x=0.:np.array([x,q[1],q[0]])
top=P[P[:,1]>D["eart"][1]-.05]; ex=float(np.median(abs(top[abs(top[:,2]-D["eart"][0])<.08][:,0]))); eb=abs(ex)*.85
if n in("deer","doe"): ex,eb=.25,.10
if n=="hare": ex,eb=.20,.085
F=leg(D["fh"],D["fk"],None,D["ff"]); H=leg(D["hh"],D["hk"],D["ho"],D["hf"])
# name, parent, joint, segments
B=[["body",-1,np.zeros(3),[(pt(D["body"][0]),pt(D["body"][1])),(pt(D["low"][0]),pt(D["low"][1]))]],
["neck_a",0,pt(D["na"]),[(pt(D["na"]),pt(D["nb"]))]],["neck_b",1,pt(D["nb"]),[(pt(D["nb"]),pt(D["hd"]))]],["head",2,pt(D["hd"]),[(pt(D["hd"]),pt(D["nose"]))]],
["jaw",3,pt(D.get("hinge",D["nose"])),[]],["ear_0",3,pt(D["ear"],eb),[(pt(D["ear"],eb),pt(D["eart"],ex))]],["ear_1",3,pt(D["ear"],-eb),[(pt(D["ear"],-eb),pt(D["eart"],-ex))]],
["tail",0,pt(D["tail"][0]),[(pt(p),pt(q)) for p,q in zip(D["tail"],D["tail"][1:])]]]
for i,(h,k,f) in enumerate(F): b=len(B); B+=[[f"hip_{i}",0,h,[(h,k)]],[f"knee_{i}",b,k,[(k,f)]]]
for i,(h,k,o,f) in enumerate(H): b=len(B); B+=[[f"hip_{i+2}",0,h,[(h,k)]],[f"knee_{i+2}",b,k,[(k,o)]],[f"hock_{i+2}",b+1,o,[(o,f)]]]
# --- bone heat on the welded skin
key=np.round(P,4); W0,inv=np.unique(key,axis=0,return_inverse=True); inv=inv.ravel(); t=inv[I]; t=t[(t[:,0]!=t[:,1])&(t[:,1]!=t[:,2])&(t[:,0]!=t[:,2])]
m=len(W0); r=[];c=[];v=[]; A=np.zeros(m)
for a,b,o in((0,1,2),(1,2,0),(2,0,1)):
    e1=W0[t[:,a]]-W0[t[:,o]]; e2=W0[t[:,b]]-W0[t[:,o]]; cr=np.linalg.norm(np.cross(e1,e2),axis=1)+1e-9; w=np.clip((e1*e2).sum(1)/cr,.05,5)*.5
    r+=[t[:,a],t[:,b]];c+=[t[:,b],t[:,a]];v+=[w,w]; np.add.at(A,t[:,o],cr/6)
S=sp.coo_matrix((np.concatenate(v),(np.concatenate(r),np.concatenate(c))),(m,m)).tocsr(); L=sp.diags(np.asarray(S.sum(1)).ravel())-S
def seg(p,a,b): d=b-a; k=np.clip(((p-a)@d)/(d@d+1e-12),0,1); return np.linalg.norm(p-a-k[:,None]*d,axis=1)
d=np.stack([np.min([seg(W0,a,b) for a,b in x[3]],0) if x[3] else np.full(m,9.) for x in B],1)
d[:,0]*=.62          # the barrel is thick, its axis far from the skin
d[:,1:3]*={"horse":.8,"wolf":.55,"dog":.55,"bear":.5,"sheep":.6,"goat":.6,"deer":.62,"doe":.62,"hare":.6}[n]; d[:,3]*=.8
if n in("sheep","goat"): d[:,3]*=.5
if n=="bear": d[:,0]*=.9; d[:,7]=9
if n=="wolf": bk=(W0[:,2]<-.72)&(W0[:,1]>.2)&~((W0[:,2]>-.78)&(W0[:,1]<.5)); d[bk,8:]=9; d[bk,7]=.01
near=d.argmin(1); A=np.maximum(A,1e-7); h=1.0/np.maximum(d.min(1),.01)**2; K=(L+sp.diags(A*h)).tocsc(); lu=sl.splu(K)
Wt=np.stack([lu.solve(A*h*(near==i)) for i in range(len(B))],1)[inv]; Wt=np.clip(Wt,0,1); Wt/=Wt.sum(1,keepdims=True)
k=np.clip((P[:,1]-D["ear"][1]+.03)/.07,0,1)[:,None]*(0 if "noear" in D else 1); Wt[:,3]+=(Wt[:,5:7]*(1-k)).sum(1); Wt[:,5:7]*=k
if n=="hare":            # soles the pictures never showed
    from PIL import ImageFilter
    fn=np.cross(P[I[:,1]]-P[I[:,0]],P[I[:,2]]-P[I[:,0]]); fn/=np.linalg.norm(fn,axis=1,keepdims=True)+1e-12; so=(fn[:,1]<-.45)&(P[I][:,:,1].max(1)<.16)
    im=Image.new("L",(T.shape[1],T.shape[0])); dd=ImageDraw.Draw(im)
    for t_ in I[so]: dd.polygon([(UV[i,0]%1*T.shape[1],UV[i,1]%1*T.shape[0]) for i in t_],fill=255)
    mk=np.asarray(im.filter(ImageFilter.MaxFilter(7)))/255.; lum=T.mean(2); mk=(mk*np.clip((95-lum)/35,0,1))[...,None]; gr=np.random.default_rng(3).normal(0,9,lum.shape)[...,None]
    T=np.clip(T*(1-mk)+(np.array([138,120,98])+gr)*mk,0,255).astype(np.uint8); print("soles",so.sum())
if n in("deer","doe"):   # the ears stand out sideways, the antlers are part of the skull
    ax=abs(P[:,0]); horn=(P[:,1]>np.where(ax<.09,1.425,1.402+.26*(ax-.09)))&(P[:,1]>1.40); k=np.clip((ax-.095)/.05,0,1)*((P[:,1]>1.27)&(P[:,2]>.3)&~horn); up=((P[:,1]>1.27)&(P[:,2]>.36))|horn
    Wt[up]=0; Wt[up,3]=1; Wt[:,3]-=k; Wt[:,5]+=k*(P[:,0]>0); Wt[:,6]+=k*(P[:,0]<0)
if n=="doe":             # no antlers, no mane
    gone=horn[I].all(1)|(horn[I].any(1)&(P[I][:,:,1].max(1)>1.445)); E={}; I=I[~gone]; w_=lambda i:tuple(np.round(P[i],4))
    for t_ in I:
        for a,b in((0,1),(1,2),(2,0)):
            e=(w_(t_[a]),w_(t_[b])); E[e]=(t_[a],t_[b])
    rim=[v for k_,v in E.items() if (k_[1],k_[0]) not in E and P[v[0],1]>1.38 and P[v[0],2]>.35]; print("antlers off",gone.sum(),"rim",len(rim))
    low_=horn&np.isin(np.arange(len(P)),I); P[low_,1]=np.minimum(P[low_,1],1.432)
    for sg in(1,-1):
        side=[v for v in rim if P[v[0],0]*sg>0]; c=np.mean([P[v[0]] for v in side],0)+[0,.006,0]; at=len(P); near_=min(side,key=lambda v:P[v[0],2])[0]
        P=np.r_[P,[c]]; N=np.r_[N,[[0,1,0]]]; UV=np.r_[UV,[UV[near_]]]; Wt=np.r_[Wt,[np.eye(len(B))[3]]]; I=np.r_[I,[[v[1],v[0],at] for v in side]]
        for v in side: UV[v[0]]=UV[near_]*.8+UV[v[0]]*.2
    a_,b_=pt(D["na"]),pt(D["hd"]); u=np.clip(((P-a_)@(b_-a_))/((b_-a_)@(b_-a_)),0,1); ax_=a_+u[:,None]*(b_-a_); k=(Wt[:,1]+Wt[:,2])*np.clip(u/.25,0,1)*np.clip((1-u)/.2,0,1)
    P=P+(ax_-P)*(k*.30)[:,None]; horn=np.zeros(len(P),bool)
red=np.zeros(len(P))
if "lip" in D:
    (z0,y0),(z1,y1)=D["lip"]; line=lambda q:y0+(q[:,2]-z0)*(y1-y0)/(z1-z0)-q[:,1]   # >0 below the lips
    PP,NN,UU,WW,TT=[list(x) for x in(P,N,UV,Wt,I)]
    def cut(fn,cond):
        global PP,NN,UU,WW,TT
        new=[]; memo={}
        q=np.array(PP); f=fn(q)
        def mid(i,j):
            k=(min(i,j),max(i,j))
            if k not in memo:
                g=f[k[0]]/(f[k[0]]-f[k[1]])
                for X in(PP,NN,UU,WW): X.append(X[k[0]]*(1-g)+X[k[1]]*g)
                memo[k]=len(PP)-1
            return memo[k]
        for a,b,c in TT:
            sg=[f[a]>1e-6,f[b]>1e-6,f[c]>1e-6]
            if sum(sg) in(0,3) or min(abs(f[a]),abs(f[b]),abs(f[c]))<1e-6 or not cond(q[[a,b,c]]): new.append((a,b,c)); continue
            while not(sg[0]!=sg[1] and sg[0]!=sg[2]): a,b,c=b,c,a; sg=sg[1:]+sg[:1]
            x,y=mid(a,b),mid(a,c); new+=[(a,x,y),(x,b,c),(x,c,y)]
        TT=new
    cut(lambda q:q[:,2]-z0,lambda q:q[:,1].max()<y0+.12); cut(line,lambda q:q[:,2].mean()>z0)
    q=np.array(PP); below=line(q); I2=np.array(TT); cen=q[I2].mean(1); jawt=(cen[:,2]>z0)&(line(cen)>0); 
    dup={}; out_t=[]; 
    for tri,jw in zip(I2,jawt):
        if jw:
            tri=[dup.setdefault(i,len(PP)+len(dup)) if below[i]<1e-5 and q[i,2]>z0-1e-5 else i for i in tri]
        out_t.append(tri)
    for i in dup:
        for X in(PP,NN,UU,WW): X.append(X[i])
    P,N,UV,Wt,I=[np.array(x) for x in(PP,NN,UU,WW,out_t)]; mine=set(dup.values())
    ss=lambda a,b,x:(lambda k:k*k*(3-2*k))(np.clip((x-a)/(b-a),0,1))
    below=line(P); tt=ss(z0,z0+.04,P[:,2]); w=ss(D["hinge"][0]-.02,z0,P[:,2])*((1-tt)*ss(0,.05,below)+tt*(below>1e-5)); w[list(mine)]=np.maximum(w[list(mine)],tt[list(mine)])
    w*=(below>1e-5)|np.isin(np.arange(len(P)),list(mine)); Wt*=(1-w)[:,None]; Wt[:,4]+=w
    red=ss(D["hinge"][0]-.12,D["hinge"][0]-.02,P[:,2])*(1-ss(y0+.10,y0+.16,P[:,1])); print("jaw tris",jawt.sum())
ix=np.argsort(-Wt,1)[:,:4]; w4=np.take_along_axis(Wt,ix,1); w4/=w4.sum(1,keepdims=True); ix[w4==0]=0
# --- into the game's frame: facing -z, its own size
s,off=D["s"],D["off"]; G_=lambda q:np.asarray(q)*[-s,s,-s]+[0,0,off]
Q=G_(P); J=[np.zeros(3) if i==0 else G_(b[2]) for i,b in enumerate(B)]
def ray(o,dr):       # farthest skin along a ray, in model units
    a,b,c=(P[I[:,k]] for k in range(3)); e1,e2=b-a,c-a; h=np.cross(dr,e2); q=(e1*h).sum(1); ok=abs(q)>1e-12; f=1/np.where(ok,q,1); so=o-a; u=f*(so*h).sum(1); g=np.cross(so,e1); v=f*(g@dr); tt=f*(e2*g).sum(1); k=ok&(u>=0)&(v>=0)&(u+v<=1)&(tt>0); return tt[k].max() if k.any() else 0.
js={"joints":{b[0]:[round(float(x),4) for x in j] for b,j in zip(B,J)},"hock":{"horse":.9,"wolf":1.1,"dog":1.25,"bear":.5,"sheep":1.0,"goat":1.0,"deer":1.0,"doe":1.0,"hare":1.0}[n],"leg":round(D["fh"][1]*s,3)}
if "lip" in D:
    y=y0+(z1-.035-z0)*(y1-y0)/(z1-z0); z=z1-.035; m=(abs(P[:,2]-z)<.03)&(abs(P[:,1]-y)<.03); hw=float(abs(P[m,0]).max())*.62; g=G_([0,y,z]); js["mouth"]=[round(float(x),4) for x in g]+[round(hw*s,4)]
if n=="horse":
    def ring(o,nor,k=18,arc=(0,1)):  # skin outline round o in the plane across nor
        nor=np.array(nor,float); nor/=np.linalg.norm(nor); u=np.array([1.,0,0]); w=np.cross(nor,u); w=w if w[1]>0 else -w; r=[]
        for i in range(k+1):
            a=2*np.pi*(arc[0]+(arc[1]-arc[0])*i/k); dr=u*np.cos(a)+w*np.sin(a); r.append([round(float(x),4) for x in G_(o+dr*ray(o,dr))]+[round(float(x),3) for x in dr*[-1,1,-1]])
        return r
    js["cloth"]=[ring(np.array([0,.9,z]),(0,0,1),16,(-.03,.53)) for z in np.linspace(-.44,.0,7)]; js["girth"]=ring(np.array([0,.88,.10]),(0,0,1))
    js["noseband"]=ring(np.array([0,1.15,.84]),(0,-.55,1)); js["crown"]=ring(np.array([0,1.33,.68]),(0,.35,1))
bufs=[Q.astype("f4"),(N*[-1,1,-1]/np.linalg.norm(N,axis=1,keepdims=True).clip(1e-6)).astype("f4"),UV.astype("f4"),ix.astype("u1"),w4.astype("f4"),np.c_[red,red,red,np.ones(len(red))].astype("f4"),I.astype("u4").ravel(),np.stack([np.block([[np.eye(3),-j[:,None]],[np.zeros((1,3)),1]]).T for j in J]).astype("f4")]
ty=["VEC3","VEC3","VEC2","VEC4","VEC4","VEC4","SCALAR","MAT4"]; ct=[5126,5126,5126,5121,5126,5126,5125,5126]; o=0;bv=[];ac=[]
for k,b in enumerate(bufs): bv.append({"buffer":0,"byteOffset":o,"byteLength":b.nbytes}); o+=b.nbytes; ac.append({"bufferView":k,"componentType":ct[k],"count":len(b),"type":ty[k]})
ac[0]["min"],ac[0]["max"]=bufs[0].min(0).tolist(),bufs[0].max(0).tolist(); buf=b"".join(b.tobytes() for b in bufs)
nodes=[{"name":b[0],"translation":(J[i]-(J[b[1]] if b[1]>=0 else 0)).tolist()} for i,b in enumerate(B)]
for i,b in enumerate(B):
    if b[1]>=0: nodes[b[1]].setdefault("children",[]).append(i)
nodes.append({"name":"skin","mesh":0,"skin":0}); nodes.append({"name":n,"children":[0,len(B)]})
g={"asset":{"version":"2.0"},"scene":0,"scenes":[{"nodes":[len(B)+1]}],"nodes":nodes,"skins":[{"joints":list(range(len(B))),"inverseBindMatrices":7}],"meshes":[{"name":n,"primitives":[{"attributes":{"POSITION":0,"NORMAL":1,"TEXCOORD_0":2,"JOINTS_0":3,"WEIGHTS_0":4,"COLOR_0":5},"indices":6}]}],"buffers":[{"byteLength":len(buf)}],"bufferViews":bv,"accessors":ac}
q=json.dumps(g).encode(); q+=b" "*(-len(q)%4); os.makedirs(os.path.dirname(out),exist_ok=True)
open(out+".glb","wb").write(struct.pack("<III",0x46546C67,2,28+len(q)+len(buf))+struct.pack("<II",len(q),0x4E4F534A)+q+struct.pack("<II",len(buf),0x4E4942)+buf)
json.dump(js,open(out+".json","w"),indent=1 if n!="horse" else None)
if n!="doe": im=Image.fromarray(T); im.resize((1024,1024),3).save(out+".jpg",quality=90); im.resize((512,512),3).save(out+"_s.jpg",quality=90)
print(n,len(Q),len(I),Q.min(0).round(2),Q.max(0).round(2),{b[0]:int((near==i).sum()) for i,b in enumerate(B)},js.get("mouth"))
# weight picture
C=np.array([[200,200,200],[240,200,60],[240,140,30],[220,60,60],[160,0,160],[0,160,160],[0,160,160],[120,80,40],[60,120,240],[20,40,140],[60,120,240],[20,40,140],[60,200,90],[10,110,40],[160,240,60],[60,200,90],[10,110,40],[160,240,60]]); C=C[:len(B)]
im=Image.new("RGB",(880,792),(90,90,90)); dd=ImageDraw.Draw(im)
for t in I[np.argsort(P[I][:,:,0].mean(1))]: dd.polygon([(440+P[i,2]*440,785-P[i,1]*440) for i in t],fill=tuple((Wt[t].mean(0)@C).astype(int)))
im.save(f"wt_{n}.png")
