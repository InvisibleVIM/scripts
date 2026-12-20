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
# Owner, 2026-12-20 16:30: "use catvapes unless you're absolutely 100% sure yours is better". Every option value
# in Blatant is the reference's own default (= Potent's DEFAULTS, synced to its source the same day); the profile
# only decides which modules are on. KEEP lists the few options still set here, each because the module would do
# nothing at the reference default.
import ast as _ast
_b=open('/home/claude/scripts/bw-src/build_bw.py').read(); _i=_b.index('DEFAULTS={'); _j=_b.index('\nrow=',_i)
_DEF=_ast.literal_eval(_b[_i+9:_j].strip())
for _m in R:
    for _r in _m['rows']:
        if _r.get('key') and _r['key'] in _DEF and _r['key'] not in bl: bl[_r['key']]=_DEF[_r['key']]
KEEP={('KitExtender',x) for x in ('jadehammer','voidregentdash','yaminipounce','yaminiwallkick','yuzidash','xurotwingflap','kaidasummonrange')}
miss=[]
def on(mod,**opts):
    m=names.get(mod)
    if not m: miss.append(mod); return
    bl[m['key']]=True
    rows={norm(r['label']):r for r in m['rows'] if r.get('key')}
    for label,v in opts.items():
        r=rows.get(norm(label))
        if not r: miss.append(mod+'/'+label); continue
        if (mod,label) not in KEEP: continue
        if v=='max': v=r['max']
        if v=='min': v=r['min']
        bl[r['key']]=v
T=dict(players=True,npcs=True,ignoreinvisible=False,ignorebehindwalls=False)
# Blatant = as blatant as it goes (owner, 2026-12-20): every reach and range at its top, no delays, no legit
# switches, no checks that hold a module back, every always-on helper and every kit module on.
# Left off on purpose: modules that are an action you start yourself (Fly, InfiniteFly, HighJump, LongJump,
# Scaffold, Block-In, BedProtector, Freecam, FakeLag), look-only ones, and anything that spends or queues by itself.
on('Killaura',**T,swingrange='max',attackrange='max',maxangle='max',airhitchancefrom=100,airhitchanceto=100,swingtimefrom='min',swingtimeto='min',
   requiremousedown=False,afkcheck=False,limittoitems=False,swingonly=False,fasthits=True,legitswitch=False,firerate='min',guicheck=False,
   usesophia=True,usewhim=True,usenazar=True,useumeko=True,uselasso=True,targetmode='Health',continueswingfrom=0,continueswingto=0)
on('Reach',swordreach=True,attackrange='max',airreachhitchancefrom=100,airreachhitchanceto=100,breakreach=True,breakrange='max',placementreach=True,placerange='max')
on('HitBoxes',mode='Sword',expand='max'); on('Sprint'); on('HitregAdjuster',hitreg='max')
on('SilentAim',**T,fov='max',range='max',hitchancefrom=100,hitchanceto=100,headshotchancefrom=100,headshotchanceto=100,usekititems=True,otherprojectiles=True,shootpots=True,targetmode='Distance')
on('ProjectileAimbot',**T,fov='max',range='max',autocharge=True,usekititems=True,otherprojectiles=True,shootpots=True,horizontalprediction=1,verticalprediction=1,targetmode='Distance')
on('ProjectileAura',**T,range='max',usekititems=True,fireratefrom='min',firerateto='min',afkcheck=False)
on('AutoShoot',**T,fov='max',usekititems=True,fireratefrom='min',firerateto='min',chargedelayfrom='min',chargedelayto='min',switchdelayfrom='min',switchdelayto='min')
on('Velocity',horizontal=0,vertical=0,chancefrom=100,chanceto=100,onlywhentargeting=False,afkcheck=False)
on('Speed',mode='Blatant',speed='max',wallcheck=True,damageboost=True,autocalculate=True)
on('NoFall',mode='Blatant',falldamage=0)
on('Nuker',beds=True,teslatraps=True,beehives=True,ironore=True,luckyblocks=True,range='max',breakdelay='min',legitmode=False,viewangle='max',limittotools=False,
   updaterate='max',sortby='Health',playercheck=False,legitswitch=False,switchdelayfrom=0,switchdelayto=0,animation='No Animation',ownblocks=False)
on('FastBreak',breakspeed='min')
on('ChestSteal',range='max',teamcheck=True,onlyskywars=False,legitmode=False,animate=False,guicheck=False)
on('AutoSteal',range='max',guicheck=False,delay='min')
on('AutoConsume',healthpercent=80,speedpotions=True,apple=True,shieldpotions=True,mushrooms=True,range='max',delay='min')
on('FastConsume',multiplier='min')
on('Clutch',onlethalfall=True,onmorethanxblocks=True,blocks=3,onvoid=True,silentaim=True,speed='max',faildelay=0,clutchmovedelay=0)
on('AutoPearl',pearlcheck=True,limittoitem=False,legitswitch=False,waitforlanding=False,throwdelayfrom=0,throwdelayto=0)
# AntiFall and AntiVoidFlag are OFF in Blatant (owner, 2026-12-20): they put him back on the ledge he walked off while he is trying to fly to the next island.
on('PickUpRange',range='max',feetcheck=False)
on('AutoBuy',buysword=True,buyarmor=True,buyaxe=True,buypickaxe=True,buyupgrades=True,guicheck=False,smartcheck=True,buydamage=True,buyteamgen=True,buybreakspeed=True,buydiamondgen=True,buyprotection=True)
on('AutoBank',range='max',withdrawatshop=True)
on('ArmorSwitch',mode='Toggle',range='max',**T)
on('BedAssist',mode='Silent',range='max',viewangle='max',automine=True,minebed=True,limittotools=False)
on('KitExtender',jadehammer=True,jadehammermultiplier='max',voidregentdash=True,voidregentdashmultiplier='max',yaminipounce=True,yaminipouncemultiplier='max',
   yaminiwallkick=True,yaminiwallkickmultiplier='max',yuzidash=True,yuzidashmultiplier='max',xurotwingflap=True,xurotwingflapmultiplier='max',kaidasummonrange=True,summonrange='max')
on('PromptExtender',extraactivationrange='max'); on('CannonSpeed',speed='max')
on('AutoTool',mode='Break')
on('StunDisabler',antilasso=True,chance=100,onlywhentargeting=False,antieffect=True,dizzy=True,werewolffear=True,vignettes=True,trapdisabler=True,landmines=True)
on('StaffDetector',users=True,group=True,clan=True,chat=True)
on('CheatDetector',strictness='Strict')
for m in ['InfiniteJump','KeepSprint','NoSlow','Spider','AntiSuffocate','Anti-AFK','FastProxPrompt','PhaseMine','PhasePlace','InfiniteKrystal',
          'BedESP','ESP','ItemESP','KitESP','StorageESP','Chams','CropESP','HeadBlockESP','BedPlates','KitDisplay','KitSpy','BedAlarm','NoClickDelay','HitFix','FPS','Ping','DaveyAim']:
    on(m)
# every kit module: each only does anything while you have its kit
for m in R:
    if m.get('category')=='Kits' and m.get('key') and not bl.get(m['key']): on(m['name'])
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
