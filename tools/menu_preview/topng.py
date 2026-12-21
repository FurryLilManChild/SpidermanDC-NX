"""PPM to PNG without any library (zlib and struct only): every .ppm in the folder given."""
import sys, zlib, struct, glob, os
for fn in glob.glob(os.path.join(sys.argv[1] if len(sys.argv) > 1 else '.', '*.ppm')):
    d=open(fn,'rb').read()
    parts=d.split(b'\n',3); w,h=map(int,parts[1].split()); px=parts[3]
    raw=b''.join(b'\0'+px[y*w*3:(y+1)*w*3] for y in range(h))
    def chunk(t,b): return struct.pack('>I',len(b))+t+b+struct.pack('>I',zlib.crc32(t+b)&0xffffffff)
    png=b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>IIBBBBB',w,h,8,2,0,0,0))+chunk(b'IDAT',zlib.compress(raw,9))+chunk(b'IEND',b'')
    open(fn[:-4]+'.png','wb').write(png)
