import re,sys
V=sys.argv[1]
s=open('/home/claude/scripts/ViolenceDistrict').read().split('\n')
def idx(pat,start=0):
    for i in range(start,len(s)):
        if s[i].startswith(pat): return i
    raise Exception(pat)
g=idx('-- ── Violence District: ESP and skill checks'); p=idx('-- Violence District pages.'); e=idx('do',p)
# Keep the standard Music / Themes / Settings pages that every Potent hub ends with (they sit
# in a "do do ... end end" block right after the game's own pages; n99-1..87 cut them out).
while not s[e+2].startswith('\tUI.musicSection'): e=idx('do',e+1)
game=open('n99_game.lua').read()+open('n99_legit.lua').read()+open('n99_auto.lua').read()+open('n99_blatant.lua').read()+open('n99_xmas.lua').read()
out=s[:g]+[game,open('n99_pages.lua').read()]+s[e:]
c=idx('for key, value in pairs({ VD')
cfg='''for key, value in pairs({ N99Auto = false, N99AutoStart = true, N99CampAtNight = false, N99Fight = true, N99Hunt = true, N99Upgrades = true, N99Fish = true, N99Trader = true, N99FightRange = 18, N99RetreatHp = 40, N99FuelMinutes = 5, N99LevelFire = true, N99Food = true, N99EatAt = 110, N99Chests = true, N99Kids = true, N99Stronghold = true, N99AntiIdle = true, N99King = true, N99Jungle = true, N99Meteor = true, N99Bees = true, N99LobbyClaims = true, N99Tame = true, N99DefendCamp = true, N99Shops = true, N99Recover = true, N99HudScale = 100, N99HudX = -1, N99HudY = -1, N99HudAlpha = 8, N99HudFolded = false, N99Anvil = true, N99Tidy = true, N99BigGame = true, N99Corpses = true, N99ClassRush = true, N99Caves = true, N99CaveLoot = true, N99FrogCave = true, N99Stew = true, N99AnvilHunt = true, N99AlienRaid = true, N99Ice = true, N99Guns = true, N99MotherTree = true, N99TreeFarm = true, N99FarmTrees = 80, N99Diamonds = true, N99Loot = true, N99Scrap = true, N99CraftMap = true, N99CraftBench = true, N99CraftBeds = true, N99WoodStock = 60, N99Diet = "Any", N99Homemaking = false, N99KingAfterDay = 0, N99HardMode = false, N99Hardcore = false, N99Biome = "Random", N99MiniBiome = "Random", N99ScrapStock = 400, N99CraftMachines = true, N99CraftFarm = true, N99FarmPlots = 3, N99FarmBumped = false, N99Sprint = true, N99Teleport = true, N99Esp = true, N99EspFuel = false, N99EspScrap = false, N99EspFood = true, N99EspChests = true, N99EspTools = true, N99EspArmour = true, N99EspAmmo = false, N99EspHeal = true, N99EspGems = true, N99EspCoins = false, N99EspKids = true, N99EspEnemies = true, N99EspAnimals = false, N99EspNpcs = true, N99EspPlaces = false, N99EspCamp = true, N99EspTrees = false, N99EspGlow = true, N99EspDistance = true, N99EspRange = 350, N99EspPer = 10, N99Panel = true, N99Alerts = true, N99Guide = "Off", N99AutoSprint = false, N99ReachChests = false, N99ReachCoins = true, N99AssistEat = false, N99AssistFeed = false, N99AssistCook = false, N99AssistFight = false, N99AssistChop = false, N99LegitFish = false, N99AssistGraze = false, N99GrazeSnackAt = 95, N99GrazeMealAt = 75, N99EspPlayers = true, N99EspBetter = true, N99EspTop = true, N99DailyRoll = true, N99Maze = true, N99MazePrize = "Auto", N99Bell = true, N99ToyCage = false, N99Rifts = true, N99BKillAura = false, N99BAuraOnSwing = true, N99BAuraRange = 30, N99BAuraTargets = 3, N99BAuraWeapon = "Held", N99BAuraAnimals = false, N99BTreeAura = false, N99BTreeRange = 25, N99BEscape = false, N99BEscapeRange = 60, N99BReach = 50, N99BChests = false, N99BCoins = false, N99BEat = false, N99BBurn = false, N99BBurnAlways = false, N99BCook = false, N99BGrind = false, N99BFish = false, N99BBringWhat = "Fuel", N99BBringMax = 25, N99Xmas = true, N99XLights = true, N99XMail = true, N99XSnow = true, N99XInjured = true, N99XChubby = true, N99XRace = true, N99XScales = true, N99XLava = true, N99XClear = true, N99XClassRush = true, N99XOrder = "Free first", N99XBuy = true, N99XCoinKeep = 0, N99XPresents = true, N99XNight = false, N99XEmptyTank = true, N99XLobbyPresent = true, N99XWishList = "", N99XLegitCanes = false, N99XLegitCaneRange = 14, N99XLegitPresents = false, N99XLegitLights = false, N99EspXmas = true, N99EspXmasPrints = false, N99XPick = "Nearest" }) do'''
assert out[c].startswith('for key, value in pairs({ VD'); out[c]=cfg
t='\n'.join(out)
t=t.replace('Violence District','99 Nights').replace('ViolenceDistrict','NinetyNineNights')
t=re.sub(r'VERSION = "vd-\d+"','VERSION = "'+V+'"',t)
open('/home/claude/scripts/NinetyNineNights','w').write(t)
tail=open('/home/claude/n99/tail.lua').read()
open('/home/claude/n99/deploy.lua','w').write('local source = [====[\n'+t+tail.replace('@V@',V))
print(len(t.split('\n')), ']====]' in t)
