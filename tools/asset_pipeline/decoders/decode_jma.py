"""Extract indexed sprites from the observed JA/JM format variant."""
import argparse, json, struct
from pathlib import Path
from PIL import Image

def u32(b,o): return struct.unpack_from('<I',b,o)[0]
def header(b,magic,record):
    if len(b)<14 or b[:2]!=magic: raise ValueError('Invalid signature')
    size,start,count=struct.unpack_from('<III',b,2)
    if (size + (start if magic==b'jm' else 0))!=len(b) or not 14+count*record<=start<=len(b): raise ValueError('Invalid header')
    return start,count

def decode(b,out,progress=None):
    start,count=header(b,b'ja',28); manifest=[]
    for i in range(count):
        r=14+i*28; size,offset=struct.unpack_from('<II',b,r+20)
        if offset<start or offset+size>len(b): raise ValueError('Invalid package bounds')
        j=b[offset:offset+size]
        if j[:2]!=b'jm': raise ValueError(f'Unsupported package signature {i}: {j[:8].hex()}')
        data,n=header(j,b'jm',40)
        palstart=14+n*40
        if data-palstart!=1024: raise ValueError('Unsupported palette layout')
        palette=j[palstart:data]; rgb=bytes(v for k in range(0,1024,4) for v in (palette[k+2],palette[k+1],palette[k]))
        for k in range(n):
            r=14+k*40; name=j[r+1:r+1+min(j[r],11)].decode('ascii','replace')
            cw,ch,x,y=struct.unpack_from('<4H',j,r+12)
            length,pos,w,h,flag=struct.unpack_from('<5I',j,r+20)
            if length==w==h==0:
                manifest.append(dict(file=None,source_name=name,package=i,frame=k,width=0,height=0,canvas_width=cw,canvas_height=ch,x=x,y=y,flag=flag,empty=True))
                continue
            stride=(w+3)&~3
            if not 0<w<=8192 or not 0<h<=8192 or length!=stride*h or pos<data or pos+length>len(j):
                raise ValueError(f'Unsupported sprite layout {i}:{k}')
            pixels=b''.join(j[pos+t*stride:pos+t*stride+w] for t in range(h))
            im=Image.frombytes('P',(w,h),pixels); im.putpalette(rgb)
            filename=f'{i:04d}_{k:04d}.png'; im.save(out/filename,transparency=0)
            manifest.append(dict(file=filename,source_name=name,package=i,frame=k,width=w,height=h,canvas_width=cw,canvas_height=ch,x=x,y=y,flag=flag))
        if progress: progress(i+1,count,len(manifest))
    return manifest

def main():
    p=argparse.ArgumentParser();p.add_argument('source',type=Path);p.add_argument('output',type=Path);a=p.parse_args()
    a.output.mkdir(parents=True,exist_ok=True)
    m=decode(a.source.read_bytes(),a.output);(a.output/'manifest.json').write_text(json.dumps(m,indent=2),encoding='utf-8');print(sum(x['file'] is not None for x in m), 'sprites')
if __name__=='__main__': main()
