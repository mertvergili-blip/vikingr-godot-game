import struct,json,numpy as np
class G:
    def __init__(s,f):
        b=open(f,"rb").read(); L=struct.unpack("<I",b[12:16])[0]; s.j=json.loads(b[20:20+L]); s.b=b[28+L:]
    def acc(s,i):
        a=s.j["accessors"][i]; v=s.j["bufferViews"][a["bufferView"]]
        t={5120:"i1",5121:"u1",5122:"i2",5123:"u2",5125:"u4",5126:"f4"}[a["componentType"]]; n={"SCALAR":1,"VEC2":2,"VEC3":3,"VEC4":4,"MAT4":16}[a["type"]]
        o=v.get("byteOffset",0)+a.get("byteOffset",0); st=v.get("byteStride",0); sz=np.dtype(t).itemsize*n
        if st and st!=sz: r=np.stack([np.frombuffer(s.b,t,n,o+k*st) for k in range(a["count"])])
        else: r=np.frombuffer(s.b,t,a["count"]*n,o).reshape(-1,n)
        if a.get("normalized"): r=r/np.iinfo(t).max
        return r
    def loc(s,n):
        n=s.j["nodes"][n]
        if "matrix" in n: return np.array(n["matrix"],float).reshape(4,4).T
        m=np.eye(4); x,y,z,w=n.get("rotation",[0,0,0,1]); 
        m[:3,:3]=np.array([[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]])@np.diag(n.get("scale",[1,1,1])); m[:3,3]=n.get("translation",[0,0,0]); return m
    def world(s):
        W={}
        def go(n,p):
            W[n]=p@s.loc(n)
            for c in s.j["nodes"][n].get("children",[]): go(c,W[n])
        for r in s.j["scenes"][s.j.get("scene",0)]["nodes"]: go(r,np.eye(4))
        return W
    def bones(s,k=0):
        sk=s.j["skins"][k]; ib=s.acc(sk["inverseBindMatrices"]).reshape(-1,4,4).transpose(0,2,1); par={c:i for i,n in enumerate(s.j["nodes"]) for c in n.get("children",[])}
        return [s.j["nodes"][i]["name"] for i in sk["joints"]],np.linalg.inv(ib.astype(float)),[s.j["nodes"][par[i]].get("name") if i in par else None for i in sk["joints"]]
