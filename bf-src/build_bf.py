# Assembles BloxFruits from the Potent shell (menu kit + Universal core, cut from the built
# Scary Sushi on 13 Dec 2026: shell_pre.lua / shell_post.lua) and the game layer here.
import sys, re, json
D='/home/claude/scripts/bf-src/'
pre=open(D+'shell_pre.lua').read(); post=open(D+'shell_post.lua').read()
game=open(D+'bf_game.lua').read(); pages=open(D+'bf_pages.lua').read()
# The earlier Potent tools: their logic is lifted whole from the old script (baseline), without its windows.
_old=open(D+'baseline/bf_potent_bloxfruits.lua').read().split('\n')
def _L(a,b): return '\n'.join(_old[a-1:b])
_stubs='''
-- (stand-ins for the old windows: the new pages read L.status)
local L = { status = "", statusAt = 0 }
local THEME = setmetatable({}, { __index = function() return Color3.new(1, 1, 1) end })
local statusToken = 0
local function setStatus(text)
	L.status, L.statusAt = tostring(text), os.clock()
end
'''
legacy='\n'.join(['-- ── Blox Fruits: the earlier Potent tools (logic only, from Potent/bloxfruits.lua) ──',';(function()',_L(8,141),_L(142,292),_L(293,776),_stubs,_L(1877,2674),_L(2756,3053),open(D+'bf_legacy_tail.lua').read()])
# bf-17: every sword, gun and accessory you own is listed (the old script listed only the ones
# starred in the game's inventory, and the user has none starred there: "Gear page displays zero").
_t="""			if not favorited[itemId] then
				continue
			end

			local item = { id = itemId, uid = uids[itemId], name = index.StorageKey, bracket = bracket }"""
assert legacy.count(_t)==1
legacy=legacy.replace(_t,"""			if not favorited[itemId] and not owned[itemId] then
				continue
			end

			local item = { id = itemId, uid = uids[itemId], name = index.StorageKey, bracket = bracket, gameFav = favorited[itemId] == true }""")
_t='elseif table.find(groups, "Wardrobe") then'
assert legacy.count(_t)==1
legacy=legacy.replace(_t,'elseif table.find(groups, "Wardrobe") and (favorited[itemId] or index.IdType == "Accessory") then')
version=re.search(r'B\.VERSION = "([^"]+)"',game).group(1)
# Defaults: the user's CokeBoys configuration of 13 Dec 2026 (baseline/bf_CokeboysConfig_v1.json).
DEFAULTS={
 'BfAutoBuso':True,'BfAutoKen':True,'BfAutoV3':False,'BfSmartV3':True,'BfEnergy':False,'BfWaterWalk':True,
 'BfDash':True,'BfDashLength':20,'BfSpeed':False,'BfSpeedValue':2,'BfJump':False,'BfJumpValue':50,
 'BfAim':True,'BfAimMode':'Players','BfAimPriority':'Closest','BfAimDistance':900,'BfAimSwitchDelay':1,'BfAimSafeZone':True,'BfIgnoreLowLevel':False,
 'BfAim360':False,'BfAimFov':350,'BfAimFovCursor':False,'BfAimShowFov':False,'BfPrediction':550,'BfAutoPrediction':True,
 'BfCamLockOn':False,'BfSoruAim':False,'BfSoruAimNormal':False,'BfSoruChainOn':True,'BfSoruDelay':0.1,'BfSoruChain':'[{"Weapon":"Fruit","Key":"X"}]','BfIndicator':'Line','BfIndicatorColor':'Gold','BfIndicatorThickness':3,
 'BfBlacklist':'{"Fruit|F":true}','BfExclude':'{}',
 'BfHitbox':False,'BfHitboxSize':10,'BfHitboxNpcs':False,'BfHitboxShow':False,
 'BfFastAttack':True,'BfFastDelay':0.02,'BfFastReach':60,'BfFastAura':True,'BfFastRev':0,
 'BfEsp':True,'BfEspName':True,'BfEspLevel':True,'BfEspBounty':True,'BfEspBountyColors':True,'BfEspHealthBar':True,'BfEspHealthText':True,
 'BfEspRace':True,'BfEspKen':True,'BfEspDistance':True,'BfEspPvp':True,'BfEspTextSize':12,'BfEspOffset':4,'BfEspBarWidth':120,'BfEspLimit':False,'BfEspMax':2500,
 'BfSky':True,'BfSkyPreset':'Flaming Sunset',
 'BfKeyAim':'G','BfKeyLock':'L','BfKeySwap':'K','BfKeyCamLock':'N','BfKeyFast':'H','BfKeySoru':'P','BfKeyRagdoll':'B','BfKeySangZ':'J','BfKeyMacro':'F6',
 'UNoFog':True,'UFpsCapOn':True,'UFpsCap':240,
 'BfGunAim':True,'BfEspInfo':False,'BfAutoV4':False,'BfSmartV4':False,'BfSmartV4Range':200,'BfUnbreakable':False,'BfAntiStun':False,'BfAntiCombo':True,'BfEscapeGuitar':True,'BfEscapePortal':True,'BfEscapeReturn':True,'BfEscapeBurst':12,'BfSafeMode':False,'BfSafeHealth':5000,'BfKeyV4':'None','BfKeyEscape':'None','BfMacros':'{}','BfMacroSlot':1,'BfMacroStep':1,'BfMacroNeedTarget':False,'BfMacroStopDead':False,'BfSkillCam':False,'BfSkillCamTime':1.5,'BfSkillCamKeys':'{}','BfSmartKen':True,'BfKenRange':300,'BfKenWindow':1.2,'BfSoruNeedTarget':True,'BfQuick':False,'BfQuickFruits':True,'BfQuickHaki':False,'BfQuickSwords':False,'BfQuickGuns':False,'BfQuickWear':False,'BfQuickTab':'Fruits','BfGearFav':'{}','BfMigrated':0,'BfQuickX':-1,'BfQuickY':-1,'BfKeyQuick':'Delete',
 'BfToolRepair':False,'BfToolBoat':False,'BfToolBoatSpeed':200,'BfToolWeather':False,'BfToolInstant':False,'BfToolFish':'Off',
}
def lua(v):
    if isinstance(v,bool): return 'true' if v else 'false'
    if isinstance(v,(int,float)): return repr(v)
    return '[==['+v+']==]' if '"' in v else '"'+v+'"'
row=', '.join(f'{k} = {lua(v)}' for k,v in DEFAULTS.items())
merge='-- Blox Fruits settings (first values: the CokeBoys configuration of 13 Dec 2026).\nfor key, value in pairs({ '+row+' }) do\n\tConfig[key] = value\nend\n'
assert pre.count('--@BF_DEFAULTS@\n')==1
pre=pre.replace('--@BF_DEFAULTS@\n',merge)
g='for _, group in ipairs({ "Play", "Menu", "Universal" }) do'
assert pre.count(g)==1
pre=pre.replace(g,'for _, group in ipairs({ "Play", "Tools", "Menu", "Universal" }) do')
# The page list scrolls (bf-15): more pages than fit the window were cut off at the bottom.
t='''		tabBar = create("Frame", {
			Position = UDim2.fromOffset(10, HEADER),
			Size = UDim2.new(1, -20, 1, -HEADER - 44),
			BackgroundTransparency = 1,
			Parent = side,
		}, { create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 2) }) })'''
assert pre.count(t)==1
pre=pre.replace(t,'''		tabBar = create("ScrollingFrame", {
			Position = UDim2.fromOffset(10, HEADER),
			Size = UDim2.new(1, -14, 1, -HEADER - 44),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			ScrollingDirection = Enum.ScrollingDirection.Y,
			ScrollBarThickness = 3,
			ScrollBarImageColor3 = UI.roles.Muted,
			VerticalScrollBarInset = Enum.ScrollBarInset.Always,
			Parent = side,
		}, { create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 2) }), create("UIPadding", { PaddingRight = UDim.new(0, 3), PaddingBottom = UDim.new(0, 6) }) })''')
# CokeBoys' nine menu themes, read from its theme picker (background, panel, accent, card, text).
t='		{ "High Contrast", "000000", "0A0A0A", "FFE23D", "FFFFFF", "FFFFFF" },\n'
assert pre.count(t)==1
pre=pre.replace(t,t+'''		{ "CB Gold", "0D0D10", "141318", "EEBE28", "222027", "F5F3EC" },
		{ "CB Ocean", "090F18", "0E1927", "32B1FF", "192B3F", "E7F4FF" },
		{ "CB Rose", "180A12", "27101D", "FF5399", "3D1C2F", "FFEDF6" },
		{ "CB Purple", "110B1C", "1D122F", "AB68FF", "301F4A", "F4EDFF" },
		{ "CB Emerald", "081411", "0D221C", "2CDA91", "18382D", "E8FFF6" },
		{ "CB Crimson", "18090D", "270F16", "FA556E", "3C1922", "FFEFF2" },
		{ "CB Ice Blue", "091018", "0F1B27", "A0DCFF", "1A2C3D", "EDF8FF" },
		{ "CB Teal", "081515", "0D2323", "28CDB9", "173735", "E9FFFC" },
		{ "CB Sakura", "190E16", "281723", "FFAACD", "3C2433", "FFF1F8" },
''')
assert pre.count('VERSION = "ss-11"')==1
pre=pre.replace('VERSION = "ss-11"','VERSION = "'+version+'"')
out=pre+game+legacy+pages+post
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
