import json,re,sys,difflib
R=json.load(open('/mnt/user-data/uploads/TwentyOne/cv/registry.json'))
def norm(x): return re.sub(r'[^a-z0-9]','',x.lower().replace('colour','color'))
names={m['name']:m for m in R}
ALLROWS={m['name']:m['rows'] for m in R}
ALIAS={'targets/players':'players','targets/npcs':'npcs','targets/ignoreinvisible':'ignoreinvisible','targets/ignorebehindwalls':'ignorebehindwalls','targets/priority':'priority'}
EXTRA=json.load(open('/tmp/alias.json')) if len(sys.argv)>1 else {}
# Old-format option names (the SS profile was saved by an older version) -> the live option each became.
# Checked by hand against the live menu; the ones with no live option are listed in bw-src/SS_VALUES.md.
OLD={
 'ESP/Player Distance':'Max distance','ESP/Player Color':'Box color',
 'Chams/Mode':'Style','Chams/Transparency':'Fill transparency','Chams/Render Walls':'Through walls','Chams/Color':'Fill color',
 'BedESP/Show Background':'Text background',
 'AutoCrocowolf/Targets':'Enemy count','AutoYeti/Targets':'Enemies','AutoArachne/Targets':'Enemy count','AutoShielderUlt/Targets':'Enemy count','AutoWarrior/Targets':'Enemy count','AutoDragonSword/Targets':'Enemy count',
 'Compass/Background Color':'Compass Background Color','Compass/Render background':'Compass background',
 'Clock/Background Color':'Clock Background Color','Clock/Render background':'Clock background',
 'Coords/Background Color':'Coords Background Color','Coords/Render background':'Coords background',
 'PotionStatus/Background Color':'PotionStatus Background Color','PotionStatus/Render background':'PotionStatus background',
 'KitSpy/Beekeeper Beatrix':'Beekeeper',
 'AutoTrap/Target':'Bed','AutoTrap/Traps':'List','AutoTrap/Notify':'Trap notify','AutoTrap/Trap type':'Type','AutoTrap/Range':'Place range',
 'Clutch/On fall damage':'On lethal fall',
 'AutoWhisper/Thickness':'Circle thickness','AutoWhisper/Transparency':'Circle transparency',
 'MotionBlur/Smoothing':'Smoothness',
 'AutoZeno/Use Lightning Storm':'Zeno use lightning storm',
 'ProjectileAura/Use whim':'Use Kit Items','ProjectileAura/Use umeko':'Use Kit Items','ProjectileAura/Use sophia':'Use Kit Items','ProjectileAura/Use nazar':'Use Kit Items','ProjectileAimbot/Use umeko':'Use Kit Items',
 'StaffDetector/Viewer':'Player viewer','StaffDetector/Blacklist clans':'Clan',
 'CrossHair/Preset':'Mode','AntiFall/Move Mode':'Mode','AutoPearlAggro/Only after landed':'Wait for landing','HitColor/Color':'Hit',
 'BedProtector/Mode':'Trigger','BedAssist/Aim mode':'Mode','BedAssist/Limit to item':'Limit to tools',
 'SilentAim/Prediction':'Horizontal prediction',
 'AutoPyro/Buy Range':'Pyro buy range','AutoPyro/Buy Power':'Pyro buy power','AutoPyro/Buy Heat':'Pyro buy heat',
 'AutoAdetunde/Buy speed':'Adetunde buy speed','AutoAdetunde/Buy shield':'Adetunde buy shield','AutoAdetunde/Buy strength':'Adetunde buy strength',
 'AutoBuilder/Blacklists':'Blacklist','FFlagEditor/Flags':'FFlags','FOV/FOV':'FOV value',
}
ALSO={'SilentAim/Prediction':'Vertical prediction'}
# only for the SS profile: Legit is checked value by value against the live menu and must not take stale ones
def convert(prof,report=False):
    d=json.load(open(f'/mnt/user-data/uploads/TwentyOne/cv/{prof}.json'))
    mods={}
    for k,v in d.items():
        if not k.startswith('Modules/') or '#' in k: continue
        parts=k.split('/')[1:]
        if parts[0]=='Legit' and len(parts)>1: parts=parts[1:]
        mods.setdefault(parts[0],{})['/'.join(parts[1:])]=v
    out={}; un={}
    def put(r,v,where):
        k=r['kind']
        if k=='toggle' and isinstance(v,bool): out[r['key']]=v; return True
        if k=='slider' and isinstance(v,(int,float)) and not isinstance(v,bool):
            out[r['key']]=max(r['min'],min(r['max'],v)) if r.get('min') is not None else v; return True
        if k=='dropdown' and isinstance(v,str) and not r.get('list'):
            out[r['key']]='' if v=='None' else v; return True
        if k=='dropdown' and isinstance(v,str):
            lst=r.get('list') or []
            hit=[x for x in lst if isinstance(x,str) and norm(x)==norm(v)]
            if not hit:
                # another row of the same name in this module may be the one meant (a kit's own "Priority" next to the targets' one)
                for r2 in ALLROWS.get(where[0],[]):
                    if r2 is not r and r2.get('key') and r2['kind']=='dropdown' and norm(r2['label'])==norm(r['label']):
                        h2=[x for x in (r2.get('list') or []) if isinstance(x,str) and norm(x)==norm(v)]
                        if h2: out[r2['key']]=h2[0]; return True
            if hit: out[r['key']]=hit[0]; return True
            un.setdefault(where[0],[]).append(f'{where[1]}="{v}" NOT IN {lst}'); return None
        if k=='text' and isinstance(v,str): out[r['key']]=v; return True
        if k=='text' and isinstance(v,dict) and 'Enabled' in v: out[r['key']]=', '.join(map(str,v['Enabled'])); return True
        return False
    for mname,opts in mods.items():
        m=names.get(mname)
        if not m: continue
        if '' in opts and isinstance(opts[''],bool): out[m['key']]=opts['']
        rowsrc=list(m['rows'])
        if mname=='AutoDavey' and 'DaveyAim' in names: rowsrc+=names['DaveyAim']['rows']
        rows={}
        for r in rowsrc:
            if r.get('key'): rows.setdefault(norm(r['label']),r)
        # options under their live names first; an old name only fills a live option that got no value of its own
        for o,v in sorted(opts.items(), key=lambda kv: prof=='SS' and (mname+'/'+kv[0]) in OLD):
            if o=='': continue
            n=norm(o) if '/' not in o else ALIAS.get(o.lower().replace(' ',''),norm(o))
            n=EXTRA.get(mname+'/'+o, EXTRA.get('*/'+o, n))
            if prof=='SS': n=OLD.get(mname+'/'+o, n)
            n=norm(n) if n not in rows else n
            if prof=='SS' and (mname+'/'+o) in OLD:
                tgt=rows.get(n) or rows.get(n+'from')
                if tgt and tgt['key'] in out: continue
            ok=False
            if isinstance(v,dict) and 'Min' in v:
                a,b=rows.get(n+'from'),rows.get(n+'to')
                if a and b: put(a,v['Min'],(mname,o)); put(b,v['Max'],(mname,o)); ok=True
                elif rows.get(n): put(rows[n],v['Max'],(mname,o)); ok=True
            elif isinstance(v,dict) and 'Hue' in v:
                a=rows.get(n)
                if a and a['kind']=='slider':
                    out[a['key']]=round(v['Hue'],3); ok=True
                    for part,field in(('saturation','Sat'),('vibrance','Value'),('opacity','Opacity')):
                        r2=rows.get(n+part)
                        if r2 and field in v: out[r2['key']]=round(v[field],3)
            elif isinstance(v,dict) and ('Keys' in v or 'X' in v or 'Hotbars' in v): ok='skip'
            else:
                r=rows.get(n)
                if r:
                    res=put(r,v,(mname,o)); ok = True if res is None else res
                    r3=rows.get(norm(ALSO.get(mname+'/'+o,''))) if prof=='SS' else None
                    if r3: put(r3,v,(mname,o))
            if ok is False or (ok=='skip' and False):
                un.setdefault(mname,[]).append(f'{o}={json.dumps(v)[:30]}')
    return out,un,mods
if __name__=='__main__':
    tot=0
    for p in('legit','SS'):
        out,un,mods=convert(p); n=sum(len(v) for v in un.values()); print(p,'mapped',len(out),'unmatched',n)
    out,un,mods=convert('legit')
    for mname in sorted(un):
        m=names[mname]; mine=[r['label'] for r in m['rows'] if r.get('key')]
        used=set()
        line=[]
        for u in un[mname]:
            o=u.split('=')[0]
            c=difflib.get_close_matches(o.lower(),[x.lower() for x in mine],1,0.55)
            line.append(u+(' ~ '+c[0] if c else ''))
        print('#',mname,':',' | '.join(line)[:420])
