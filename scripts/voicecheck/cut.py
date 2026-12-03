"""Cuts the stretch between two times (seconds) out of an mp3, whole frames at a time:
    cut.py in.mp3 out.mp3 START END     (END past the end cuts to the end)
Put cuts in silence; the Info frame is dropped, as the files are constant bitrate."""
import sys
src, dst, a, b = sys.argv[1], sys.argv[2], float(sys.argv[3]), float(sys.argv[4])
d = open(src,'rb').read()
p = 10 + ((d[6]<<21)|(d[7]<<14)|(d[8]<<7)|d[9])
head = d[:p]
br = [0,32,40,48,56,64,80,96,112,128,160,192,224,256,320]
frames=[]
while p+4 <= len(d) and d[p]==0xFF and (d[p+1]&0xE0)==0xE0:
    b2=d[p+2]; L=144000*br[b2>>4]//44100 + ((b2>>1)&1)
    frames.append(d[p:p+L]); p+=L
print(len(frames),'frames; trailing',len(d)-p, 'first frame tag', b'Xing' in frames[0] or b'Info' in frames[0])
dur=1152/44100
info = frames[0] if (b'Xing' in frames[0] or b'Info' in frames[0]) else None
audio = frames[1:] if info else frames
keep=[f for i,f in enumerate(audio) if not (a <= i*dur < b)]
out = head + b''.join(keep) + d[p:]
open(dst,'wb').write(out)
print('kept',len(keep),'of',len(audio))
