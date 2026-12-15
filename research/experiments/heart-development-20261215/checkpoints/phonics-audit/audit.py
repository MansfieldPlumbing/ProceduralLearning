"""Independent captured-field audit. No waveform renderer or production runtime.
Run: OPENBLAS_NUM_THREADS=2 python audit.py /path/to/extracted/Phonics-Direct
"""
import sys, json, pathlib, collections, csv, hashlib
import numpy as np
root=pathlib.Path(sys.argv[1]); out=pathlib.Path(__file__).parent
pen=[0,3,5,5,8,8,8,8,12,12]
def binstr(x):
    v=round(x)
    return "-0" if v==0 and np.signbit(x) else str(v)

def load(stem):
    j=json.loads(stem.with_suffix('.json').read_text(encoding='utf-8-sig')); s='^'+j['Phones']+'$'; d=j['Durations']; f=j['F0']; n=j['N']; M=len(f)
    assert len(s)==len(d) and 2*sum(d)==M==len(n)
    labels=''.join(p*(2*k) for p,k in zip(s,d)); rows=[]; t=0
    for i,(p,k) in enumerate(zip(s,d)):
        k*=2; l=s[i-1] if i else '#'; r=s[i+1] if i+1<len(s) else '#'
        for z in range(k):
            h=t%2; a=labels[t-4] if t>=4 else '#'; b=labels[t+4] if t+4<M else '#'
            rows.append((f'P{h}{p}',f'T{h}{p}{int(3*(z+.5)/k)}',f'L{h}{a}',f'R{h}{b}',f'N{h}{binstr(n[t]/2)}',f'F{h}{binstr(f[t]/40)}',f'A{h}{l}{min(3,z//2)}',f'B{h}{r}{min(3,(k-1-z)//2)}',f'C{h}{l}{p}',f'D{h}{p}{r}')); t+=1
    return j,np.array(rows),np.fromfile(stem.with_suffix('.bin'),dtype='<f4').reshape(512,M).T.copy() if stem.with_suffix('.bin').exists() else None

def readbank(path):
    data=path.read_bytes(); i=0; bank={}
    while i<len(data):
        count=0; shift=0
        while True:
            b=data[i]; i+=1; count|=(b&127)<<shift; shift+=7
            if b<128: break
        key=data[i:i+count].decode(); i+=count; bank[key]=np.frombuffer(data[i:i+2048],dtype='<f4'); i+=2048
    return bank

def predict(keys,bank,views):
    y=np.zeros((len(keys),512),np.float32); known=np.array([k in bank for k in keys[:,0]])
    for k in views:
        for i,key in enumerate(keys[:,k]):
            if key in bank: y[i]+=bank[key]
    return y,known

def fit(cases,views):
    keys=np.concatenate([c[1] for c in cases]); residual=np.concatenate([c[2] for c in cases]); bank={}
    for k in views:
        groups=collections.defaultdict(list)
        for i,key in enumerate(keys[:,k]): groups[key].append(i)
        for key,idx in groups.items():
            # Preserve sequential float32 sum and subtract, like Operations.ps1.
            v=np.add.accumulate(residual[idx],axis=0,dtype=np.float32)[-1]/np.float32(len(idx)+pen[k]); bank[key]=v; residual[idx]-=v
    return bank

def write(name,rows):
    with (out/name).open('w') as f:
        w=csv.DictWriter(f,fieldnames=list(rows[0]));w.writeheader();w.writerows(rows)

def score(cases,bank,views,split,model):
    rows=[]
    for i,(j,keys,target) in cases:
        pred,ok=predict(keys,bank,views); e=(target[ok]-pred[ok]).astype(np.float64); t=target[ok].astype(np.float64)
        rows.append(dict(split=split,model=model,id=i,frames=len(ok),known=int(ok.sum()),sse=float(np.sum(e*e)),target_energy=float(np.sum(t*t)),rmse=float(np.sqrt(np.mean(e*e))) if ok.any() else '',vectors=len(bank)))
    return rows

bank=readbank(root/'Operations.bin'); cases=[load(root/'classroom'/f'{i}-Fused') for i in range(1,49)]
exam=[load(root/'phonicsControl'/f'{i}-Fused') for i in range(1,7)]
replay=[]
for i,(j,keys,target) in enumerate(exam,1):
    d=json.loads((root/'direct'/f'{i}.json').read_text(encoding='utf-8-sig')); assert all(d[k]==j[k] for k in ['Phones','Durations','F0','N'])
    for dep in [1,6,10]:
        y,ok=predict(keys,bank,range(dep)); assert ok.all(); ref=np.fromfile(root/'direct'/f'{i}-{dep}.bin',dtype='<f4').reshape(512,-1).T
        replay.append(dict(id=i,depth=dep,exact=bool(np.array_equal(y,ref)),different_values=int(np.sum(y!=ref)),max_abs=float(np.max(np.abs(y-ref))),hash=hashlib.sha256(y.T.copy().tobytes()).hexdigest()))
write('replay.csv',replay)
refit=fit(cases,range(10)); print('Full refit exact',sum(np.array_equal(v,bank.get(k)) for k,v in refit.items()),len(bank)); assert set(refit)==set(bank)
# Freeze chronological partition before fitting. Select via tuning only; final is previously exposed corpus, not novel speech.
views={'depth1':[0],'depth6':list(range(6)),'depth8':list(range(8)),'depth10':list(range(10)),'no_shift':[0,1,4,5,6,7,8,9],'no_pitch_energy':[0,1,2,3,6,7,8,9],'no_pairs':list(range(8)),'no_fraction':[0,2,3,4,5,6,7,8,9]}
rows=[]; banks={}
for name,v in views.items():
    if name=='no_pairs':continue
    b=fit(cases[:32],v);banks[name]=b
    rows+=score(list(enumerate(cases[32:40],33)),b,v,'tune',name)
# Independent direction audit: linear projection of depth10 residuals, base uncompressed. Basis fitted only on acquisition bank.
b=banks['depth10']; residual=np.stack([v for k,v in b.items() if not k.startswith('P')]); _,sing,V=np.linalg.svd(residual,full_matrices=False)
np.savetxt(out/'singular_values.csv',sing,delimiter=',',header='singular_value',comments='')
for rank in [8,16,32,64,128,256]:
    basis=V[:rank]; c={k:(v if k.startswith('P') else ((v@basis.T)@basis).astype(np.float32)) for k,v in b.items()};name=f'rank{rank}';banks[name]=c;views[name]=views['depth10'];rows+=score(list(enumerate(cases[32:40],33)),c,views[name],'tune',name)
# choose smallest rank with <= 1% extra tune SSE vs full; otherwise full. All arms reported as prespecified diagnostic.
base=sum(r['sse'] for r in rows if r['model']=='depth10'); eligible=[n for n in banks if n.startswith('rank') and sum(r['sse'] for r in rows if r['model']==n)<=1.01*base]; selected=eligible[0] if eligible else 'depth10'
for name,b in banks.items(): rows+=score(list(enumerate(cases[40:],41)),b,views[name],'held',name)
write('ablation.csv',rows)
summary=[]
for split in ['tune','held']:
    for name,b in banks.items():
        a=[r for r in rows if r['split']==split and r['model']==name];sse=sum(r['sse'] for r in a); frames=sum(r['known'] for r in a); p=sum(k.startswith('P') for k in b); rank=int(name[4:]) if name.startswith('rank') else 512
        size=4*(p*512+(len(b)-p)*rank+(rank*512 if rank<512 else 0))
        summary.append(dict(split=split,model=name,selected=name==selected,frames=sum(r['frames'] for r in a),known=frames,rmse=np.sqrt(sse/(frames*512)),vectors=len(b),coefficient_bytes=size))
write('summary.csv',summary)
# Examine the shipped signed intervention as a local operation; decoder closeness is not an acoustic quality judgement.
control=(root/'control.bin').read_bytes(); step=np.frombuffer(control[:4],dtype='<f4')[0]; delta=(np.frombuffer(control[4:],dtype=np.uint8).astype(np.int16)-128).reshape(512,2).astype(np.float32)*step
repair=[]
for i,(j,keys,target) in enumerate(exam,1):
    original=np.fromfile(root/'direct'/f'{i}-10.bin',dtype='<f4').reshape(512,-1).T.copy(); fixed=root/'direct'/f'{i}-repair.bin'
    if not fixed.exists():continue
    f=np.fromfile(fixed,dtype='<f4').reshape(512,-1).T; mask=np.any(f!=original,axis=1); idx=np.flatnonzero(mask); expected=original.copy(); expected[idx]=(original[idx].astype(np.float64)+(np.frombuffer(control[4:],dtype=np.uint8).astype(np.int16)-128).reshape(512,2)[:,idx%2].T*float(step)).astype(np.float32)
    e0=np.mean((original[mask]-target[mask])**2);e1=np.mean((f[mask]-target[mask])**2)
    repair.append(dict(id=i,phones=j['Phones'],first_tick=int(idx[0]),last_tick=int(idx[-1]),changed_ticks=len(idx),exact=np.array_equal(expected,f),before_rmse=np.sqrt(e0),after_rmse=np.sqrt(e1),mse_ratio=e1/e0))
write('repair.csv',repair)
print('Replay',sum(r['exact'] for r in replay),'/',len(replay),'selected',selected); print('Repair',repair)
for r in summary: print(r)
