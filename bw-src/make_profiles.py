# Builds the three built-in profiles and writes them into bw_pages.lua between the PROFILES markers.
# Legit and SS are converted from the owner's own saved profiles of the script this hub was modelled on
# (files outside the repo); Blatant is defined here. Needs /tmp/prof2.py's converter and the exported registry.
import json,re,sys
sys.path.insert(0,'/tmp'); import prof2  # = bw-src/profile_convert.py copied to /tmp/prof2.py
from prof2 import names,norm
R=prof2.R
def clean(out):
    drop={r['key'] for m in R for r in m['rows'] if r.get('key') and 'player' in r['label'].lower() and r['kind']=='text'}
    return {k:v for k,v in out.items() if k not in drop}
legit,un1,_=prof2.convert('legit'); ss,un2,_=prof2.convert('SS')
# Blatant: every module off, then the list below on, with the strongest values
bl={m['key']:False for m in R if m.get('key')}
miss=[]
def on(mod,**opts):
    m=names.get(mod)
    if not m: miss.append(mod); return
    bl[m['key']]=True
    rows={norm(r['label']):r for r in m['rows'] if r.get('key')}
    for label,v in opts.items():
        r=rows.get(norm(label))
        if not r: miss.append(mod+'/'+label); continue
        if v=='max': v=r['max']
        if v=='min': v=r['min']
        bl[r['key']]=v
T=dict(players=True,npcs=True,ignoreinvisible=False,ignorebehindwalls=False)
on('Killaura',**T,swingrange='max',attackrange='max',maxangle='max',airhitchancefrom=100,airhitchanceto=100,swingtimefrom='min',swingtimeto='min',requiremousedown=False,afkcheck=False,limittoitems=False,swingonly=False,fasthits=True)
on('Reach'); on('Sprint'); on('HitBoxes'); on('SilentAim',**T); on('ProjectileAimbot',**T); on('ProjectileAura',**T)
on('Velocity',horizontal=0,vertical=0,chancefrom=100,chanceto=100,onlywhentargeting=False,afkcheck=False)
for m in ['AntiFall','AntiVoidFlag','FastBreak','InfiniteJump','KeepSprint','NoFall','NoSlow','Speed','Spider','AntiSuffocate','AutoPearl','Clutch','StunDisabler','PickUpRange','StaffDetector','Anti-AFK','AutoTool','ChestSteal','Nuker','FastProxPrompt','AutoConsume','FastConsume','BedESP','ESP','ItemESP','KitESP','StorageESP','Chams','BedAlarm','NoClickDelay','HitFix']:
    on(m)
print('blatant misses',miss)
out={'Legit':clean(legit),'SS':clean(ss),'Blatant':bl}
p='/home/claude/scripts/bw-src/bw_pages.lua'; s=open(p).read()
a='			--@PROFILES_BEGIN@\n'; b='			--@PROFILES_END@\n'
i=s.index(a)+len(a); j=s.index(b)
import hashlib
# Potent's profiles carry no asset of the reference script: its particle picture id becomes "" (= Potent's own)
for _name,_prof in out.items():
    for _k,_v in list(_prof.items()):
        if isinstance(_v,str) and '14736249347' in _v: _prof[_k]=''
    if _prof.get('BwKitSkinChangerKitSkin')=='': _prof['BwKitSkinChangerKitSkin']='None'
stamp=hashlib.md5(json.dumps(out,sort_keys=True).encode()).hexdigest()[:8]
body='			local BUILTIN_STAMP = "'+stamp+'"\n			local BUILTIN = {\n'+''.join('				[%s] = [==[%s]==],\n'%(json.dumps(k),json.dumps(v,separators=(',',':'),sort_keys=True)) for k,v in out.items())+'			}\n'
open(p,'w').write(s[:i]+body+s[j:])
print({k:len(v) for k,v in out.items()}, 'unmatched legit',sum(map(len,un1.values())),'ss',sum(map(len,un2.values())))
json.dump({'legit':un1,'SS':un2},open('/tmp/profile_unmatched.json','w'),indent=0)
