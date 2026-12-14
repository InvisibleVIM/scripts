# Assembles BloxFruits from the Potent shell (menu kit + Universal core, cut from the built
# Scary Sushi on 13 Dec 2026: shell_pre.lua / shell_post.lua) and the game layer here.
import sys, re, json
D='/home/claude/scripts/bf-src/'
pre=open(D+'shell_pre.lua').read(); post=open(D+'shell_post.lua').read()
game=open(D+'bf_game.lua').read(); pages=open(D+'bf_pages.lua').read()
version=re.search(r'B\.VERSION = "([^"]+)"',game).group(1)
# Defaults: the user's CokeBoys configuration of 13 Dec 2026 (baseline/bf_CokeboysConfig_v1.json).
DEFAULTS={
 'BfAutoBuso':True,'BfAutoKen':True,'BfAutoV3':False,'BfSmartV3':True,'BfEnergy':False,'BfWaterWalk':True,
 'BfDash':True,'BfDashLength':20,'BfSpeed':False,'BfSpeedValue':2,'BfJump':False,'BfJumpValue':50,
 'BfAim':True,'BfAimMode':'Players','BfAimPriority':'Closest','BfAimDistance':900,'BfAimSwitchDelay':1,'BfAimSafeZone':True,'BfIgnoreLowLevel':False,
 'BfAim360':False,'BfAimFov':350,'BfAimFovCursor':False,'BfAimShowFov':False,'BfPrediction':550,'BfAutoPrediction':True,
 'BfCamLockOn':False,'BfSoruAim':False,'BfIndicator':'Line','BfIndicatorColor':'Gold','BfIndicatorThickness':3,
 'BfBlacklist':'{"Fruit|F":true}','BfExclude':'{}',
 'BfFastAttack':True,'BfFastDelay':0.02,'BfFastReach':18,'BfFastAura':False,
 'BfEsp':True,'BfEspName':True,'BfEspLevel':True,'BfEspBounty':True,'BfEspBountyColors':True,'BfEspHealthBar':True,'BfEspHealthText':True,
 'BfEspRace':True,'BfEspKen':True,'BfEspDistance':True,'BfEspPvp':True,'BfEspTextSize':12,'BfEspOffset':4,'BfEspBarWidth':120,'BfEspLimit':False,'BfEspMax':2500,
 'BfSky':True,'BfSkyPreset':'Flaming Sunset',
 'BfKeyAim':'G','BfKeyLock':'L','BfKeySwap':'K','BfKeyCamLock':'N','BfKeyFast':'H','BfKeySoru':'P','BfKeyRagdoll':'B','BfKeySangZ':'J','BfKeyMacro':'F6',
 'UNoFog':True,'UFpsCapOn':True,'UFpsCap':240,
}
def lua(v):
    if isinstance(v,bool): return 'true' if v else 'false'
    if isinstance(v,(int,float)): return repr(v)
    return '[==['+v+']==]' if '"' in v else '"'+v+'"'
row=', '.join(f'{k} = {lua(v)}' for k,v in DEFAULTS.items())
merge='-- Blox Fruits settings (first values: the CokeBoys configuration of 13 Dec 2026).\nfor key, value in pairs({ '+row+' }) do\n\tConfig[key] = value\nend\n'
assert pre.count('--@BF_DEFAULTS@\n')==1
pre=pre.replace('--@BF_DEFAULTS@\n',merge)
assert pre.count('VERSION = "ss-11"')==1
pre=pre.replace('VERSION = "ss-11"','VERSION = "'+version+'"')
out=pre+game+pages+post
open('/home/claude/scripts/BloxFruits','w').write(out)
tail=''']====]
local fn, err = loadstring(source, '=BloxFruits')
getgenv().BloxFruitsCompile = fn and 'ok-%s' or tostring(err)
if not fn then return end
if not isfolder('Potent') then makefolder('Potent') end
if not isfolder('Potent/scripts') then makefolder('Potent/scripts') end
writefile('Potent/scripts/BloxFruits.lua', source)
-- the earlier script stays whole beside the new one, and the old command now starts the new one
if isfile('Potent/bloxfruits.lua') and not isfile('Potent/bloxfruits_legacy.lua') and #readfile('Potent/bloxfruits.lua') > 5000 then
	writefile('Potent/bloxfruits_legacy.lua', readfile('Potent/bloxfruits.lua'))
end
if isfile('Potent/bloxfruits_legacy.lua') then
	writefile('Potent/bloxfruits.lua', '-- Potent Blox Fruits: this file now starts the hub version. The earlier script is Potent/bloxfruits_legacy.lua.\\nloadstring(readfile("Potent/scripts/BloxFruits.lua"), "=BloxFruits")()\\n')
end
if getgenv().BloxFruitsWriteOnly then getgenv().BloxFruitsWriteOnly = nil return end
task.spawn(fn)
''' % version
open('/mnt/user-data/outputs/BloxFruits_deploy_%s.lua'%version.replace('-',''),'w').write('local source = [====[\n'+out+tail)
print(version, len(out.split('\n')),'lines', len(out))
