"""Project local catalogues into a rectilinear night photograph. Read only."""
import argparse, csv, gzip, json, math, hashlib
from pathlib import Path
import numpy as np
from PIL import Image

ASSETS = Path(__file__).resolve().parents[1] / 'assets'
def features(name):
    with gzip.open(ASSETS/(name+'.json.gz'),'rt',encoding='utf8') as f:
        return json.load(f)['features']

def unit(coords):
    a,d=np.radians(np.asarray(coords)).T
    return np.stack((np.cos(d)*np.cos(a),np.cos(d)*np.sin(a),np.sin(d)),axis=-1)

def sex(s):
    x,y,z=map(float,s.lstrip('+-').split(':'))
    return (-1 if s.startswith('-') else 1)*(x+y/60+z/3600)

def detect(im):
    # Only measure local peaks. Operate on luminance in strips to limit memory.
    gray=np.asarray(im.convert('L'))
    h,w=gray.shape
    out=[]
    radius=max(2,int(round(max(w,h)/2400)))
    for y0 in range(radius,h-radius,400):
        y1=min(y0+400,h-radius)
        p=gray[y0:y1,radius:w-radius]
        mask=p>12
        bg=np.zeros_like(p,dtype=np.float32)
        for dx,dy in [(1,0),(-1,0),(0,1),(0,-1),(1,1),(-1,-1),(-1,1),(1,-1)]:
            q=gray[y0+dy:y1+dy,radius+dx:w-radius+dx]
            mask &= p>=q if (dy,dx)>(0,0) else p>q
            bg+=gray[y0+dy*radius:y1+dy*radius,radius+dx*radius:w-radius+dx*radius]
        diff=p-bg/8
        y,x=np.where(mask & (diff>4))
        idx=np.argsort(-diff[y,x])[:2000]
        out.extend(zip(diff[y[idx],x[idx]],x[idx]+radius,y[idx]+y0))
    out.sort(reverse=True)
    if not out: raise SystemExit('No measurable stellar peaks')
    return np.array(out)[:,1:3]

def nearest(xy,points):
    dist=np.full(len(xy),np.inf)
    indices=np.zeros(len(xy),int)
    for i in range(0,len(xy),64):
        v=xy[i:i+64]
        r=(v[:,0,None]-points[:,0])**2+(v[:,1,None]-points[:,1])**2
        j=r.argmin(axis=1)
        dist[i:i+len(v)]=np.sqrt(r[np.arange(len(v)),j])
        indices[i:i+len(v)]=j
    return dist,indices

def basis(v,order):
    x,y=v.T
    return np.stack([x**i*y**(d-i) for d in range(order+1) for i in range(d+1)],axis=1)

def solve(image,field,cat=None):
    with Image.open(image) as im:
        if im.getexif().get(274,1)!=1: raise SystemExit('Normalize EXIF orientation first.')
        width,height=im.size
        if not cat:
            im.draft("L",(int(width*min(1,2100/max(width,height))),int(height*min(1,2100/max(width,height)))))
            peaks=(detect(im)+.5)*[width/im.width,height/im.height]-.5
        else:
            arr=np.loadtxt(cat,ndmin=2)
            if arr.shape[1]>=3: arr=arr[np.argsort(-arr[:,2])]
            peaks=arr[:,:2]
    size=np.array(field.get('size',[width,height]),float)
    W,H=size
    if abs(W/H/(width/height)-1)>.002: raise SystemExit('Reference aspect ratio mismatch.')
    scale=size/[width,height]
    sky=np.array(field.get('horizon',[[0,H],[W,H]]),float)
    if len(sky)<2 or np.any(np.diff(sky[:,0])<=0) or sky[0,0]!=0 or sky[-1,0]!=W or np.any((sky[:,1]<0)|(sky[:,1]>H)):
        raise SystemExit('Invalid horizon, span the width in increasing x order.')
    def above(v):
        x,y=v.T
        return (x>=0)&(x<W)&(y>=0)&(y<np.interp(x,*sky.T))
    peaks=peaks[above(peaks*scale)][:9000]
    if len(peaks)<20: raise SystemExit('Too few stellar peaks.')
    stars=sorted(features('stars.6'),key=lambda v:v['properties']['mag'])
    hips=np.array([s['id'] for s in stars])
    coords=np.array([s['geometry']['coordinates'] for s in stars])
    mag=np.array([s['properties']['mag'] for s in stars])
    u=unit(coords)
    ids={int(k):i for i,k in enumerate(hips)}
    seed=field['anchors']
    if len({a[0] for a in seed})!=len(seed) or len(seed)<6: raise SystemExit('Provide at least 6 distinct HIP anchors.')
    idx=np.array([ids[int(a[0])] for a in seed])
    xy=np.array([a[1:] for a in seed],float)
    if not above(xy).all(): raise SystemExit('Anchors must lie in the visible sky.')
    center=size/2
    norm=max(size)/2
    vec=u[idx]
    x,y=((xy-center)/norm).T
    zero=vec*0
    rows=np.r_[np.c_[vec,zero,-x[:,None]*vec],np.c_[zero,vec,-y[:,None]*vec]]
    _,sig,V=np.linalg.svd(rows,full_matrices=False)
    m=V[-1].reshape(3,3)
    if np.mean(vec@m[2])<0: m=-m
    m/=np.linalg.norm(m[2])
    def tangent(v):
        p=v@m.T
        return p[:,:2]/np.maximum(p[:,2:],.05)
    raw=tangent(u)
    if (vec@m[2]<.15).any() or sig[-2]<1.e-5 or np.max(np.linalg.norm(raw[idx]-np.c_[x,y],axis=1))>.09:
        raise SystemExit('Inconsistent or degenerate anchors. Check HIP IDs, orientation and projection.')
    visible=(u@m[2]>.15)&(np.abs(raw)<1.35).all(axis=1)
    hold=(hips%5==0)&~np.isin(hips,hips[idx])
    coef=np.zeros((3,2))
    def predict(base):
        return (base+basis(base,order)@coef)*norm+center
    order=1
    span=max(width,height)
    def pairs(mask,n,limit):
        idxs=np.flatnonzero(mask&visible)
        v=predict(raw[idxs])
        sel=above(v); v=v[sel]; idxs=idxs[sel]
        d,j=nearest(v/scale,peaks[:n])
        used=set(); keep=[]
        for i in np.argsort(d):
            if d[i]>limit: break
            if j[i] not in used:
                keep.append(i);used.add(j[i])
        keep=np.array(keep,int)
        return idxs[keep],peaks[j[keep]],d[keep],len(v)
    for limit,n,b,degree in [(.009,300,4.4,2),(.007,700,4.9,3),(.0045,1600,5.4,3),(.003,3500,6.1,3),(.002,6000,6.1,4),(.0012,9000,6.1,4),(.00085,9000,6.1,4)]:
        a,obs,d,_=pairs(~hold&(mag<=b),n,max(2.2,span*limit))
        if len(a)<12: continue
        degree=min(degree,4 if len(a)>=105 else 3 if len(a)>=45 else 2)
        X=basis(raw[a],degree)
        if np.linalg.cond(X)>4000: continue
        Y=(obs*scale-center)/norm-raw[a]
        wt=np.ones(len(a))
        for _ in range(6):
            prior=2.0 if limit>.002 else .07
            fit=np.linalg.lstsq(np.r_[X*wt[:,None],prior*basis(raw[idx],degree)],np.r_[Y*wt[:,None],prior*(np.c_[x,y]-raw[idx])],rcond=None)[0]
            err=np.linalg.norm((X@fit-Y)*norm/scale,axis=1)
            wt=np.minimum(1,max(1.3,np.median(err)*1.6)/np.maximum(err,.01))
        order=degree;coef=fit
    tol=max(2.5,span*.00085)
    a,obs,d,total=pairs(~hold,9000,tol)
    va,vo,vd,vt=pairs(hold,9000,tol)
    diff=np.linalg.norm((predict(raw[idx])-xy)/scale,axis=1)
    if len(a)<22 or len(va)<5 or len(va)<.32*vt or np.median(vd)>tol*.55 or diff.max()>span*.015 or (np.ptp(obs,axis=0)<[width*.35,height*.24]).any():
        raise SystemExit(f'Insufficient validation. Fit {len(a)}/{total}, check {len(va)}/{vt}, max anchor offset {diff.max():.1f}px. Recheck anchors or use a local WCS solver.')
    info=dict(matched=len(a),check=len(va),possible=vt,median=round(float(np.median(vd)),2),p90=round(float(np.percentile(vd,90)),2))
    def project(c,limit=1.25):
        v=unit(c)
        base=tangent(v)
        p=predict(base)
        return p,(v@m[2]>.15)&(np.abs(base)<limit).all(axis=1)
    objects={}
    for i in np.flatnonzero(visible & (mag<4.5)):
        pos=predict(raw[i:i+1])
        if above(pos)[0]:
            objects['HIP'+str(hips[i])]=dict(xy=pos[0].round(3).tolist(),mag=float(mag[i]),cat='s')
    with gzip.open(ASSETS/'NGC.csv.gz','rt',encoding='utf8') as f:
        rows=[r for r in csv.DictReader(f,delimiter=';') if r['RA'] and r['Dec'] and r['Type'] not in ('Dup','NonEx','Other','*','**','Nova')]
    pos,ok=project([[sex(r['RA'])*15,sex(r['Dec'])] for r in rows])
    for i in np.flatnonzero(ok&above(pos)):
        r=rows[i]; k=r['Name']; kind=r['Type']
        cat='g' if kind in ('G','GPair','GTrpl','GGroup') else 'c' if kind in ('OCl','GCl','Cl*','*Ass') else 'n'
        objects[k]=dict(xy=pos[i].round(3).tolist(),cat=cat,type=kind,const=r['Const'],M=r['M'],mag=r['V-Mag'],arcmin=r['MajAx'],name=r['Common names'])
    groups={}
    names={f['id']:f['properties'] for f in features('constellations')}
    for f in features('constellations.lines'):
        k=f['id'];segs=[];nodes=[]
        for track in f['geometry']['coordinates']:
            p,front=project(track,1.55)
            nodes.extend(p[front&above(p)].round(3).tolist())
            for i in range(len(p)-1):
                if not front[i:i+2].all(): continue
                q=p[i:i+2]
                if above(np.linspace(*q,51)).any() and np.max(np.abs(q/size))<4:
                    segs.append(q.round(3).tolist())
        if nodes or segs:
            groups[k]=dict(title=names[k].get('zh',k),code=names[k].get('name',k),lines=segs,nodes=nodes)
    # A constellation may intersect the frame without any stick-figure stars.
    for f in features('constellations.bounds'):
        k=f['id']
        if k not in names: continue
        for border in f['geometry']['coordinates']:
            edge,ok=project(border)
            samples=edge[ok&above(edge)].round(2).tolist()
            if samples:
                group=groups.setdefault(k,dict(title=names[k].get('zh',k),code=names[k].get('name',k),lines=[],nodes=[]))
                group.setdefault('boundarySamples',[]).extend(samples)
    return dict(size=size.tolist(),pixels=[width,height],digest=hashlib.sha256(image.read_bytes()).hexdigest(),
                horizon=sky.tolist(),stats=info,objects=objects,groups=groups,
                checks=[dict(hip=int(hips[i]),predicted=p.round(3).tolist(),measured=(o*scale).round(3).tolist()) for i,p,o in zip(va,predict(raw[va]),vo)])

if __name__=='__main__':
    ap=argparse.ArgumentParser(description=__doc__)
    for k in ['image','field','output','--cat']:ap.add_argument(k,type=Path)
    args=ap.parse_args()
    data=solve(args.image,json.loads(args.field.read_text()),args.cat)
    with args.output.open('x',encoding='utf8') as f:json.dump(data,f,ensure_ascii=False,indent=1)
    print(data['stats'],len(data['objects']),'candidates',list(data['groups']))
