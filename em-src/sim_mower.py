import math
rows=[i*4.0 for i in range(31)]; xs=[i*4.0 for i in range(31)]
grass={(r,x) for r in range(31) for x in xs}
pos=[60.0,123.0]; ang=math.radians(-90)  # facing -z
width=2; spacing=4.0; lowZ=0
current=None; direction=1; entered=False; lanes=0
t=0; dt=1/60; ctrl=0; md=(0,0)
def stretch(first,way,nose):
    c=0; lo=1e9; hi=-1e9; ah=0
    for r in range(first,first+width):
        for (rr,x) in grass:
            if rr==r:
                c+=1; lo=min(lo,x); hi=max(hi,x)
                if way and (x-nose[0])*way>-0.8: ah+=1
    return c,lo,hi,ah
path=[]
while t<64:
    look=(math.cos(ang),math.sin(ang)); nose=(pos[0]+look[0]*3.4,pos[1]+look[1]*3.4)
    # mow
    for (r,x) in list(grass):
        dx=x-nose[0]; dz=rows[r]-nose[1]
        al=dx*look[0]+dz*look[1]; la=-dx*look[1]+dz*look[0]
        if abs(al)<0.9 and abs(la)<3.6: grass.discard((r,x))
    if ctrl<=0:
        ctrl=0.03
        if current is not None:
            c,lo,hi,ah=stretch(current,direction,nose)
            if c==0: lanes+=entered; current=None
            elif entered and ah==0: lanes+=1; current=None
        if current is None:
            best=None
            for first in range(0,31-width+1):
                c,lo,hi,_=stretch(first,None,nose)
                if c>0:
                    z=lowZ+(first+(width-1)/2)*spacing
                    for way in (1,-1):
                        start=lo if way==1 else hi
                        travel=abs(nose[0]-start)+abs(pos[1]-z)*1.15
                        if look[0]*way<-0.3 and abs(pos[1]-z)<3: travel+=9
                        rate=c/(travel+(hi-lo)+4)
                        if best is None or rate>best: best=rate; current=first; direction=way; curz=z
            entered=False
        if current is not None:
            c,lo,hi,_=stretch(current,None,nose); z=curz
            frm=lo if direction==1 else hi; to=hi if direction==1 else lo
            soon=(pos[0]+look[0]*1.7,pos[1]+look[1]*1.7); off=z-soon[1]
            h=None
            if not entered:
                aligned=look[0]*direction>0.55
                if abs(z-pos[1])<2.2 and aligned and (frm-nose[0])*direction>-6: entered=True
                elif abs(z-pos[1])<1.2 and aligned: entered=True
                elif abs(off)>3.2:
                    wantX=frm-direction*5.5; lean=max(-1.3,min(1.3,(wantX-pos[0])/5)); h=(lean,1 if off>0 else -1)
                else: h=(direction*3.2,z-soon[1])
            if entered:
                reach=max(2.5,min(6,abs(to+direction-nose[0]))); h=(direction*reach,z-soon[1])
            n=math.hypot(*h); h=(h[0]/n,h[1]/n)
            if h[0]*look[0]+h[1]*look[1]<-0.8:
                s=(-h[1],h[0])
                if s[0]*look[0]+s[1]*look[1]<0: s=(-s[0],-s[1])
                v=(h[0]*0.4+s[0],h[1]*0.4+s[1]); n=math.hypot(*v); h=(v[0]/n,v[1]/n)
            md=h
        else: md=(0,0)
    ctrl-=dt
    if md!=(0,0):
        tx=md[0]+look[0]; tz=md[1]+look[1]
        if math.hypot(tx,tz)>1e-6:
            ta=math.atan2(tz,tx); d=(ta-ang+math.pi)%(2*math.pi)-math.pi; ang+=0.1*d
    pos[0]+=math.cos(ang)*7.5*dt; pos[1]+=math.sin(ang)*7.5*dt
    pos[1]=min(pos[1],124); t+=dt
    if int(t*60)%30==0: path.append((round(t,1),round(pos[0],1),round(pos[1],1),current,direction,entered,31*31-len(grass)))
for p in path[::4]: print(p)
print('mown',31*31-len(grass),'lanes',lanes)
