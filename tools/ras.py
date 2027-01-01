# textured orthographic side/front raster: numpy z-buffer
from glb import G; import io,numpy as np
from PIL import Image,ImageDraw
def load(n):
    a=G(f"meshy/{n}.glb"); p=a.j["meshes"][0]["primitives"][0]; at=p["attributes"]; P=a.acc(at["POSITION"]).astype(float); UV=a.acc(at["TEXCOORD_0"]).astype(float); N=a.acc(at["NORMAL"]).astype(float); I=a.acc(p["indices"]).ravel().reshape(-1,3).astype(int)
    v=a.j["bufferViews"][a.j["images"][a.j["textures"][a.j["materials"][0]["pbrMetallicRoughness"]["baseColorTexture"]["index"]]["source"]]["bufferView"]]
    T=np.asarray(Image.open(io.BytesIO(a.b[v.get("byteOffset",0):][:v["byteLength"]])).convert("RGB")); P[:,1]-=P[:,1].min(); return P,N,UV,I,T
def draw(P,UV,I,T,u,v,d,box,s):  # axes u,v (sign,idx), depth d
    W,H=int((box[1]-box[0])*s),int((box[3]-box[2])*s); im=np.full((H,W,3),200,np.uint8); z=np.full((H,W),-1e9)
    X=(u[0]*P[:,u[1]]-box[0])*s; Y=(box[3]-P[:,v])*s; D=d[0]*P[:,d[1]]
    for t in I:
        x,y=X[t],Y[t]; x0,x1=int(max(x.min(),0)),int(min(x.max()+1,W-1)); y0,y1=int(max(y.min(),0)),int(min(y.max()+1,H-1))
        if x1<x0 or y1<y0: continue
        g,h=np.meshgrid(np.arange(x0,x1+1)+.5,np.arange(y0,y1+1)+.5); q=(y[1]-y[2])*(x[0]-x[2])+(x[2]-x[1])*(y[0]-y[2])
        if abs(q)<1e-9: continue
        a=((y[1]-y[2])*(g-x[2])+(x[2]-x[1])*(h-y[2]))/q; b=((y[2]-y[0])*(g-x[2])+(x[0]-x[2])*(h-y[2]))/q; c=1-a-b
        m=(a>=0)&(b>=0)&(c>=0); zz=a*D[t[0]]+b*D[t[1]]+c*D[t[2]]; m&=zz>z[y0:y1+1,x0:x1+1]
        uu=(a*UV[t[0],0]+b*UV[t[1],0]+c*UV[t[2],0])%1; vv=(a*UV[t[0],1]+b*UV[t[1],1]+c*UV[t[2],1])%1
        z[y0:y1+1,x0:x1+1][m]=zz[m]; im[y0:y1+1,x0:x1+1][m]=T[(vv[m]*(T.shape[0]-1)).astype(int),(uu[m]*(T.shape[1]-1)).astype(int)]
    return Image.fromarray(im)
