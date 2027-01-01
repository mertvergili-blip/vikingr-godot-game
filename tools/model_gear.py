# turns the pictures of thin things into light models: outline from the front view, thickness from the side view
import glob,json,struct,sys,numpy as np
from PIL import Image
from scipy import ndimage as nd
exec(open("split.py").read().split("cards=[]")[0]); OUT="/home/user/vikingr-godot-game/assets/props/"
B=dict(sword=((327,67,577,1453),(1618,67,1696,1452)),spear=((220,81,398,1975),(629,87,693,1974)),seax=((186,116,365,1836),(715,132,835,1836)),toy=((70,85,454,1973),(1221,86,1340,1970)),bow=((628,80,915,1969),(290,79,370,1969)))
def view(n,b,bow=False):
    im=Image.open(glob.glob(T+S[n]+"*")[0]).convert("RGB"); a=np.asarray(im).astype(float)
    bg=np.median(np.r_[a[:8].reshape(-1,3),a[-8:].reshape(-1,3)],0); a=a[b[1]:b[3],b[0]-6:b[2]+6]; m=np.abs(a-bg).max(2)>30
    if not bow: m=nd.binary_closing(m,np.ones((9,9)))
    l,c=nd.label(m); 
    if c>1 and not bow: z=nd.sum(m,l,range(1,c+1)); m=l==1+z.argmax()
    return a,m
def runs(m,first=False):
    H=len(m); lo=np.full(H,np.nan); hi=lo.copy()
    for y in range(H):
        x=np.where(m[y])[0]
        if len(x):
            if first: k=np.where(np.diff(x)>3)[0]; x=x[:k[0]+1] if len(k) else x
            lo[y],hi[y]=x[0],x[-1]+1
    ok=~np.isnan(lo); i=np.arange(H); return np.interp(i,i[ok],lo[ok]),np.interp(i,i[ok],hi[ok])
def bleed(a,m,w,h):
    m=nd.binary_erosion(m,iterations=1); i=nd.distance_transform_edt(~m,return_indices=True)[1]; return Image.fromarray(a[i[0],i[1]].clip(0,255).astype("u1")).resize((w,h),3)
def write(name,parts):   # parts: name -> (P,N,UV,I)
    buf=b"";v=[];ac=[];nodes=[];ms=[]
    for k,(P,N,U,I) in parts.items():
        b0=len(ac)
        for x,ct,ty in((P.astype("f4"),5126,"VEC3"),(N.astype("f4"),5126,"VEC3"),(U.astype("f4"),5126,"VEC2"),(I.astype("u4").ravel(),5125,"SCALAR")):
            v.append({"buffer":0,"byteOffset":len(buf),"byteLength":x.nbytes}); buf+=x.tobytes(); ac.append({"bufferView":len(v)-1,"componentType":ct,"count":len(x),"type":ty})
        ac[b0]["min"],ac[b0]["max"]=P.min(0).tolist(),P.max(0).tolist(); nodes.append({"mesh":len(ms),"name":k}); ms.append({"primitives":[{"attributes":{"POSITION":b0,"NORMAL":b0+1,"TEXCOORD_0":b0+2},"indices":b0+3}]}); print(name,k,len(P),len(I),P.min(0).round(3),P.max(0).round(3))
    j={"asset":{"version":"2.0"},"scene":0,"scenes":[{"nodes":list(range(len(nodes)))}],"nodes":nodes,"meshes":ms,"buffers":[{"byteLength":len(buf)}],"bufferViews":v,"accessors":ac}
    js=json.dumps(j).encode(); js+=b" "*(-len(js)%4); open(OUT+name+".glb","wb").write(struct.pack("<III",0x46546C67,2,28+len(js)+len(buf))+struct.pack("<II",len(js),0x4E4F534A)+js+struct.pack("<II",len(buf),0x4E4942)+buf)
def rows(f,tol,step):    # keep the rows where the outline really turns
    H=len(f[0]); keep=[0,H-1]
    def go(a,b):
        if b-a<2: return
        i=np.arange(a,b+1); e=max(np.abs(np.interp(i,[a,b],[g[a],g[b]])-g[a:b+1]).max() for g in f); k=max(range(len(f)),key=lambda q:np.abs(np.interp(i,[a,b],[f[q][a],f[q][b]])-f[q][a:b+1]).max())
        if e>tol or b-a>step: c=a+int(np.abs(np.interp(i,[a,b],[f[k][a],f[k][b]])-f[k][a:b+1]).argmax()) if e>tol else (a+b)//2; c=min(max(c,a+1),b-1); keep.append(c); go(a,c); go(c,b)
    go(0,H-1); return sorted(set(keep))
def skin(C,ring):        # C: rows of (centre, half width vec, half thick vec, uv centre, uv half), ring: angles; closed ends
    P=[];U=[]
    for c,hw,ht,uc,uh in C:
        for a in ring: P.append(c+hw*np.cos(a)+ht*np.sin(a)); U.append(uc+uh*np.cos(a))
    n=len(ring); I=[]
    for r in range(len(C)-1):
        for k in range(n): a,b=r*n+k,r*n+(k+1)%n; I+=[(a,b,a+n),(b,b+n,a+n)]
    for r in(0,len(C)-1):
        o=r*n; f=[(o,o+k+1,o+k) for k in range(1,n-1)]; I+=f if r==0 else [t[::-1] for t in f]
    return np.array(P),np.array(U),np.array(I)
def flat(P,U,I,sharp=50): # normals: smooth below the angle, split above it
    vol=(P[I[:,0]]*np.cross(P[I[:,1]],P[I[:,2]])).sum(); I=I if vol<0 else I[:,::-1]   # clockwise is the front in the engine, glTF is counter-clockwise
    I=I[:,::-1]; fn=np.cross(P[I[:,1]]-P[I[:,0]],P[I[:,2]]-P[I[:,0]]); ar=np.linalg.norm(fn,axis=1); ok=ar>1e-10; I,fn,ar=I[ok],fn[ok],ar[ok]; un=fn/ar[:,None]
    inc={}; 
    for t,f in enumerate(I):
        for q in f: inc.setdefault(tuple(P[q].round(5)),[]).append(t)
    V={};PP=[];NN=[];UU=[];II=[]; cs=np.cos(np.radians(sharp))
    for t,f in enumerate(I):
        g=[]
        for q in f:
            nb=inc[tuple(P[q].round(5))]; nr=sum(fn[s] for s in nb if un[s]@un[t]>cs); nr=nr/np.linalg.norm(nr); k=(int(q),tuple(nr.round(2)))
            if k not in V: V[k]=len(PP); PP.append(P[q]);NN.append(nr);UU.append(U[q])
            g.append(V[k])
        II.append(g)
    return np.array(PP),np.array(NN),np.array(UU),np.array(II)
RINGS={"flat":np.radians([0,90,180,270]),"round":np.radians(np.arange(0,360,36))}
def straight(n,length,y_of_px,tip_up,xk,zk,cut,tex,step,thin=1,tol=1.6):
    (a,m),(a2,m2)=view(n,B[n][0]),view(n,B[n][1]); lo,hi=runs(m); l2,h2=runs(m2); H=len(lo); i=np.linspace(0,len(l2)-1,H); th=np.interp(i,np.arange(len(l2)),nd.median_filter(h2-l2,5)); lo,hi=nd.median_filter(lo,3),nd.median_filter(hi,3); W=a.shape[1]; s=length/H; mid=np.median((lo+hi)/2)
    parts=[]
    for y0,y1,kind in cut:
        y0,y1=int(y0*H),min(int(y1*H),H)
        q=rows([lo[y0:y1],hi[y0:y1],th[y0:y1]],tol,step if kind=="round" else 400); C=[]
        for r in q:
            r+=y0; y=(y_of_px(r/H)); hw=(hi[r]-lo[r])/2*s*xk; ht=max(th[r]/2*s*zk*(thin if kind=="flat" else 1),.0008); cx=((hi[r]+lo[r])/2-mid)*s*xk
            C.append((np.array([cx,y,0.]),np.array([hw,0,0]),np.array([0,0,ht]),np.array([((hi[r]+lo[r])/2)/W,r/H]),np.array([(hi[r]-lo[r])/2/W*.97,0])))
        parts.append(flat(*skin(C,RINGS[kind]),sharp=30 if kind=="flat" else 50))
    o=0;Z=[[],[],[],[]]
    for p in parts:
        for k in range(3): Z[k].append(p[k])
        Z[3].append(p[3]+o); o+=len(p[0])
    write(n,{n:tuple(np.concatenate(z) for z in Z)}); bleed(a,m,*tex).save(OUT+n+".jpg",quality=92)
if __name__=="__main__":
    # fractions along the picture where round handle turns into flat blade, looked up on the sheets
    straight("sword",.96,lambda f:-.115+f*.96,False,1,1,[(0,.262,"round"),(.262,1,"flat")],(256,1024),60)
    straight("spear",2.25,lambda f:1.33-f*2.25,True,.85,.85,[(0,.235,"flat"),(.235,1,"round")],(256,2048),400)
    straight("seax",.43,lambda f:.345-f*.43,True,1,1,[(0,.625,"flat"),(.625,1,"round")],(256,1024),80)
    straight("toy",.64,lambda f:.50-f*.64,True,1,1,[(0,.765,"flat"),(.765,1,"round")],(128,512),300,tol=3)
    # the bow: its curve from the side view, string left out; the limbs turn by themselves
    (a,m),(a2,m2)=view("bow",B["bow"][0],True),view("bow",B["bow"][1]); lo,hi=runs(m,True); l2,h2=runs(m2); H=len(lo); f=np.linspace(0,1,H); w=np.interp(np.linspace(0,len(l2)-1,H),np.arange(len(l2)),nd.median_filter(h2-l2,9))
    lo=nd.gaussian_filter1d(nd.median_filter(lo,15),4); hi=nd.gaussian_filter1d(nd.median_filter(hi,15),4); hi=np.minimum(hi,lo+45)
    y=.64-f*1.28; mid=(lo+hi)/2; z0=np.interp(0,y[::-1],mid[::-1]); zt=(np.interp(.625,y[::-1],mid[::-1])+np.interp(-.625,y[::-1],mid[::-1]))/2; zs=.168/(zt-z0); print("bow scale",zs,1.28/H); parts={}
    for nm,y0,y1 in(("grip",.085,-.085),("up",.64,.07),("down",-.07,-.64)):
        r=[int(round(v)) for v in np.linspace((.64-y0)/1.28*(H-1),(.64-y1)/1.28*(H-1),5 if nm=="grip" else 13)]; C=[]
        o=np.array([0,0 if nm=="grip" else .06 if nm=="up" else -.06,0])
        for q in r: hz=max((hi[q]-lo[q])/2*1.28/H*.85,.0035); C.append((np.array([0,y[q],-(mid[q]-z0)*zs])-o,np.array([0,0,-hz]),np.array([max(w[q]/2*1.28/H*.55,.004),0,0]),np.array([mid[q]/a.shape[1],q/H]),np.array([(hi[q]-lo[q])/2/a.shape[1]*.9,0])))
        parts[nm]=flat(*skin(C,np.radians(np.arange(0,360,45))),sharp=60)
    write("bow",parts); k=np.zeros_like(m)
    for q in range(H): k[q,int(lo[q]):int(hi[q])+1]=m[q,int(lo[q]):int(hi[q])+1]
    bleed(a,k,256,1024).save(OUT+"bow.jpg",quality=92)
    for o,n,b in(("shield_red","red",(77,386,826,1134)),("shield_red_back","red",(877,385,1626,1133)),("shield_iron","iron",(79,81,980,987)),("shield_iron_back","iron",(1067,81,1969,986))):
        im=Image.open(glob.glob(T+S[n]+"*")[0]).convert("RGB").crop((b[0]+3,b[1]+3,b[2]-3,b[3]-3)).resize((512,512),3); im.save(OUT+o+".jpg",quality=90)
