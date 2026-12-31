import struct, zlib, sys
def decode(p):
    b = open(p,'rb').read(); i = 8; idat = b''; w=h=ct=None
    while i < len(b):
        ln = struct.unpack('>I', b[i:i+4])[0]; typ = b[i+4:i+8]; d = b[i+8:i+8+ln]
        if typ == b'IHDR': w,h,bd,ct = struct.unpack('>IIBB', d[:10])
        elif typ == b'IDAT': idat += d
        i += 12+ln
    raw = zlib.decompress(idat); bpp = {0:1,2:3,4:2,6:4}[ct]; stride = w*bpp
    out = bytearray(h*stride); prev = bytearray(stride); pos = 0
    for y in range(h):
        f = raw[pos]; pos += 1; line = bytearray(raw[pos:pos+stride]); pos += stride
        if f==1:
            for x in range(bpp,stride): line[x]=(line[x]+line[x-bpp])&255
        elif f==2:
            for x in range(stride): line[x]=(line[x]+prev[x])&255
        elif f==3:
            for x in range(stride): line[x]=(line[x]+((line[x-bpp] if x>=bpp else 0)+prev[x])//2)&255
        elif f==4:
            for x in range(stride):
                a=line[x-bpp] if x>=bpp else 0; bb=prev[x]; c=prev[x-bpp] if x>=bpp else 0
                pp=a+bb-c; pa,pb,pcc=abs(pp-a),abs(pp-bb),abs(pp-c)
                pr=a if (pa<=pb and pa<=pcc) else (bb if pb<=pcc else c)
                line[x]=(line[x]+pr)&255
        out[y*stride:(y+1)*stride]=line; prev=line
    return w,h,bpp,out
a, b = sys.argv[1], sys.argv[2]
w1,h1,b1,p1 = decode(a); w2,h2,b2,p2 = decode(b)
if (w1,h1) != (w2,h2):
    print('size mismatch', (w1,h1), (w2,h2)); sys.exit(1)
n = exact = close = 0; ha = {}; hb = {}
for y in range(h1):
    for x in range(w1):
        i1 = (y*w1+x)*b1; i2 = (y*w2+x)*b2
        pa = p1[i1:i1+3]; pb = p2[i2:i2+3]
        ha[tuple(pa)] = ha.get(tuple(pa),0)+1; hb[tuple(pb)] = hb.get(tuple(pb),0)+1
        d = max(abs(pa[k]-pb[k]) for k in range(3))
        n += 1; close += d <= 16; exact += d == 0
print(f'{a} vs {b}: {n} px, exact {100*exact/n:.1f}%, within 16 {100*close/n:.1f}%, colours {len(ha)} vs {len(hb)}')
