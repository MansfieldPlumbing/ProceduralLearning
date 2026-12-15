"""Diagnostic only: frozen bank round-trip; no acquisition, renderer, or new speech."""
import sys
# Reuse definitions without executing the independent fitting experiment.
from pathlib import Path
exec((Path(__file__).parent/'audit.py').read_text().split("bank=readbank(root/'Operations.bin');")[0])
bank=readbank(root/'Operations.bin')
exam=[load(root/'phonicsControl'/f'{i}-Fused') for i in range(1,7)]
rows=[]
for bits in (8,16):
    limit=(1<<(bits-1))-1; quant={}; scales={}; codes={}
    for k,v in bank.items():
        s=np.float32(np.max(np.abs(v))/limit);scales[k]=s
        q=np.rint(v/s).clip(-limit,limit).astype(np.int8 if bits==8 else np.int16) if s else np.zeros(512,np.int8 if bits==8 else np.int16)
        codes[k]=q;quant[k]=q.astype(np.float32)*s
    for i,(j,keys,target) in enumerate(exam,1):
        y,ok=predict(keys,quant,range(10)); original,_=predict(keys,bank,range(10));
        rows.append(dict(bits=bits,id=i,frames=len(y),max_abs=float(np.max(np.abs(y-original))),roundtrip_rmse=float(np.sqrt(np.mean((y-original)**2))),teacher_rmse=float(np.sqrt(np.mean((y-target)**2))),baseline_rmse=float(np.sqrt(np.mean((original-target)**2))),payload_bytes=len(bank)*(512*(bits//8)+4)))
    # Preserve an experimental binary bank with original BinaryWriter keys, per-vector fp32 scale, signed codes.
    p=out/f'Operations-q{bits}.bin'
    with p.open('wb') as f:
        for k in bank:
            b=k.encode(); n=len(b)
            while n>=128:f.write(bytes([(n&127)|128]));n>>=7
            f.write(bytes([n]));f.write(b);f.write(scales[k].astype('<f4').tobytes());f.write(codes[k].astype('<i1' if bits==8 else '<i2').tobytes())
write('quantization.csv',rows)
for bits in (8,16):
    a=[r for r in rows if r['bits']==bits]; print(bits, 'file bytes', (out/f'Operations-q{bits}.bin').stat().st_size, 'weighted field roundtrip RMSE', np.sqrt(sum(r['frames']*r['roundtrip_rmse']**2 for r in a)/sum(r['frames'] for r in a)), 'max', max(r['max_abs'] for r in a))
