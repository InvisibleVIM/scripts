# Assembles BedWars from the Potent shell (bf-src/shell_pre.lua, shell_post.lua) and the game layer here.
import re
S='/home/claude/scripts/bf-src/'; D='/home/claude/scripts/bw-src/'
pre=open(S+'shell_pre.lua').read(); post=open(S+'shell_post.lua').read()
game=open(D+'bw_game.lua').read()+open(D+'bw_modules.lua').read(); pages=open(D+'bw_pages.lua').read()
version=re.search(r'B\.VERSION = "([^"]+)"',game).group(1)
def lua(v):
    if isinstance(v,bool): return 'true' if v else 'false'
    if isinstance(v,(int,float)): return repr(v)
    return '"'+str(v)+'"'
DEFAULTS={'BwFishPlay':True,'BwFishCatch':True,'BwFishAim':40,'BwLaserJump':True,'BwLaserEarly':0,'BwColorEsp':True,'BwJumpMiddle':0,'BwRescueColor':True,'BwRescueFading':True,'BwSnowFinish':True,'BwSnowDelay':0,'BwKeySnowFinish':'None','BwLaserFloat':True,'BwFloatHeight':4,'BwFloatBefore':0.6,'BwThirdPerson':True,'BwZoom':40,
 'BwSprint':False,'BwVelocity':False,'BwVelocityHorizontal':0,'BwVelocityVertical':0,'BwVelocityChanceMin':100,'BwVelocityChanceMax':100,'BwVelocityTargeting':False,'BwVelocityAfk':False,'BwVelocityAfkTime':10,
 'BwReach':False,'BwReachSword':True,'BwReachAttack':18,'BwReachAirMin':100,'BwReachAirMax':100,'BwReachBreak':True,'BwReachBreakRange':18,'BwReachPlace':True,'BwReachPlaceRange':24,
 'BwNoSlow':False,'BwKeepSprint':False,'BwClicker':False,'BwClickerSword':True,'BwClickerSwingMin':20,'BwClickerSwingMax':20,'BwClickerShop':False,'BwClickerBlacklist':'','BwClickerShopDelay':0.05,'BwClickerBuyMin':20,'BwClickerBuyMax':40,'BwClickerPlace':True,'BwClickerWool':False,'BwClickerPlaceMin':20,'BwClickerPlaceMax':20,
 'BwTrigger':False,'BwTriggerNpcs':True,'BwTriggerRange':18,'BwTriggerAngle':0,'BwTriggerCpsMin':7,'BwTriggerCpsMax':7,'BwTriggerItems':True,'BwTriggerContinue':False,'BwTriggerContinueTime':0.4,'BwTriggerMouse':False,'BwTriggerFirstHit':False,'BwTriggerAfk':False,'BwTriggerShow':False,
 'BwAim':False,'BwAimClick':True,'BwAimMouse':False,'BwAimStrafe':False,'BwAimSpeedMin':6,'BwAimSpeedMax':6,'BwAimSmooth':1,'BwAimDistance':30,'BwAimShake':0,'BwAimAngle':70,'BwAimTarget':'Angle','BwAimArea':'Center',
 'BwAura':False,'BwAuraNpcs':True,'BwAuraSwing':0.42,'BwAuraExtra':3,'BwAuraAngle':180,'BwAuraAirMin':100,'BwAuraAirMax':100,'BwAuraTarget':'Health','BwAuraMouse':False,'BwAuraSwingOnly':False,'BwAuraShow':True,'BwAuraItems':False,
 'BwSpeed':False,'BwSpeedMode':'Blatant','BwSpeedValue':23,'BwSpeedWall':True,'BwSpeedJump':False,'BwSpeedAlwaysJump':False,
 'BwFly':False,'BwFlySpeed':23,'BwFlyVertical':50,'BwFlyWall':True,'BwFlyTpDown':True,
 'BwFastBreak':False,'BwFastBreakSpeed':0.25,'BwFastBreakBed':False,'BwFastBreakHive':False,'BwCannon':False,'BwCannonSpeed':200,'BwAntiVoidFlag':False,
 'BwHighJump':False,'BwHighJumpMode':'Impulse','BwHighJumpVelocity':50,'BwHighJumpOnce':True,'BwInfJump':False,'BwInfJumpMode':'Jump','BwInfJumpTpDown':False,'BwHitBoxes':False,'BwHitBoxesMode':'Sword','BwHitBoxesExpand':14.4,'BwHitBoxesShow':False,
 'BwSpider':False,'BwSpiderMode':'Velocity','BwSpiderSpeed':30,'BwSpiderClimb':False,'BwNoFall':False,
 'BwScaffold':False,'BwScaffoldExpand':1,'BwScaffoldTower':True,'BwScaffoldDown':True,'BwScaffoldDiagonal':True,'BwScaffoldItems':False,'BwScaffoldMouse':False,
 'BwAntiFall':False,'BwAntiFallMode':'Teleport',
 'BwProjAura':False,'BwProjAuraRange':50,'BwProjAuraPart':'Root','BwProjAuraWalls':True,'BwProjAuraAfk':False,'BwProjAuraDelayMin':0.1,'BwProjAuraDelayMax':0.2,
 'BwProjAim':False,'BwProjAimFov':1000,'BwProjAimRange':1000,'BwProjAimPart':'Root','BwProjAimShowFov':False,'BwProjAimFovHue':0,'BwProjAimFovSat':0,'BwProjAimFovThickness':1,'BwProjAimFovFilled':False,'BwProjAimLeadH':1,'BwProjAimLeadV':1,'BwProjAimCharge':True,'BwProjAimKit':True,'BwProjAimOther':True,'BwProjAimPots':True,'BwProjAimBlacklist':'telepearl','BwProjAimMilo':True,
 'BwKillaura':False,'BwKillauraNpcs':True,'BwKillauraSwing':40,'BwKillauraAttack':19,'BwKillauraAngle':360,'BwKillauraAirMin':100,'BwKillauraAirMax':100,'BwKillauraSwingMin':0.11,'BwKillauraSwingMax':0.11,'BwKillauraSpeed':0,'BwKillauraTarget':'Distance','BwKillauraMouse':False,'BwKillauraAfk':False,'BwKillauraNoSwing':False,'BwKillauraFace':False,'BwKillauraItems':False,'BwKillauraSwingOnly':False,'BwKillauraShow':True,
 'BwAntiSuffocate':False,'BwVoidDrop':False,'BwVoidDropOwl':True,'BwVoidDropReset':False,'BwVoidDropPearl':False,'BwPickUp':False,'BwPickUpRange':10,'BwPickUpFeet':False,'BwAntiAfk':False,'BwKrystal':False,'BwKrystalKit':True,
 'BwCustomNext':'','BwCustomMap':'',
 'BwFastPrompt':False,'BwFastPromptMode':'Signal','BwFastPromptModifier':50,'BwPromptReach':False,'BwPromptReachExtra':5,'BwPhasePlace':False,'BwPhaseMine':False,'BwFastConsume':False,'BwFastConsumeTicks':20,
 'BwChestSteal':False,'BwChestStealRange':18,'BwChestStealTeam':True,'BwChestStealSkywars':True,'BwChestSplit':False,'BwChestSplitItems':'diamond,emerald','BwChestSplitRange':18,'BwChestSplitMinimum':1,'BwChestSplitEnemy':True,'BwChestSplitDelay':0.5,
 'BwAutoSteal':False,'BwAutoStealRange':18,'BwAutoStealDelay':0,'BwAutoStealGui':False,
 'BwAutoConsume':False,'BwAutoConsumeHealth':70,'BwAutoConsumeSpeed':True,'BwAutoConsumeApple':True,'BwAutoConsumeShield':True,'BwAutoConsumeMushrooms':False,'BwAutoConsumeMushroomSpeed':True,'BwAutoConsumeMushroomHeal':True,'BwAutoConsumeMushroomShield':True,'BwAutoConsumeMushroomDizzy':False,'BwAutoConsumeMushroomRange':10,'BwAutoConsumeMushroomDelay':0.1,
 'BwAutoBuy':False,'BwAutoBuySword':False,'BwAutoBuyArmor':True,'BwAutoBuyAxe':False,'BwAutoBuyPickaxe':False,'BwAutoBuyUpgrades':True,'BwAutoBuyUpgradeList':'ARMOR,DAMAGE','BwAutoBuyOnlyBedwars':True,'BwAutoBuyGui':False,'BwAutoBuySmart':True,'BwAutoBuyItems':'',
 'BwArmorSwitch':False,'BwArmorSwitchMode':'Toggle','BwArmorSwitchRange':30,'BwArmorSwitchNpcs':True,
 'BwAutoTool':False,'BwAutoToolMode':'Break','BwAutoToolBack':False,
 'BwAutoBank':False,'BwAutoBankItems':'emerald,diamond,iron','BwAutoBankRange':19,'BwAutoBankDisplay':True,'BwAutoBankWithdraw':False,
 'BwAutoHotbar':False,'BwAutoHotbarMode':'Toggle','BwAutoHotbarClear':False,'BwAutoHotbarLayout':'',
 'BwNuker':False,'BwNukerBeds':True,'BwNukerTesla':True,'BwNukerBeehive':True,'BwNukerOre':True,'BwNukerBlocks':'','BwNukerRange':30,'BwNukerDelay':0.25,'BwNukerCrosshair':False,'BwNukerOwn':False,'BwNukerLegit':True,'BwNukerAngle':60,'BwNukerTools':False,
 'BwBedProtector':False,'BwBedProtectorTrigger':'Toggle','BwBedProtectorRange':15,'BwBedProtectorWool':False,'BwBedProtectorStrongest':False,'BwBedProtectorBlacklist':'siege_tnt,tnt','BwBedProtectorLayers':2,
 'BwBlockIn':False,'BwBlockInMode':'On bind','BwBlockInBedCheck':False,'BwBlockInPatch':False,'BwBlockInPlacement':'Legit','BwBlockInCenter':True,'BwBlockInPriority':'Lowest cost','BwBlockInWool':False,'BwBlockInBlacklist':'cannon,siege_tnt,tnt',
 'BwCrosshairPlace':False,'BwCrosshairPlacePreview':True,'BwCrosshairPlaceFallback':False,
 'BwBedAssist':False,'BwBedAssistMode':'Camera','BwBedAssistSpeed':7,'BwBedAssistRange':18,'BwBedAssistAngle':60,'BwBedAssistMine':True,'BwBedAssistBed':True,'BwBedAssistTools':True,'BwBedAssistPath':True,
 'BwDeviceSpoofer':False,'BwDeviceSpooferDevice':'Mobile','BwFreecam':False,'BwFreecamSpeed':50,'BwKitSpy':False,'BwKitSpyDetector':True,'BwKitSpyBees':True,'BwKitSpyFisher':True,
 'BwAutoPearl':False,'BwAutoPearlCheck':True,'BwAutoPearlHeld':False,'BwAutoPearlDelayLow':0,'BwAutoPearlDelayHigh':0,'BwAutoPearlBack':True,'BwAutoPearlBackLow':0.1,'BwAutoPearlBackHigh':0.2,
 'BwClutch':False,'BwClutchLethal':True,'BwClutchFar':False,'BwClutchBlocks':5,'BwClutchLimit':False,'BwClutchMax':4,'BwClutchHeld':False,'BwClutchFail':100,
 'BwStunDisabler':False,'BwStunLasso':True,'BwStunLassoChance':100,'BwStunLassoTargeting':False,'BwStunEffects':True,'BwStunDizzy':True,'BwStunFear':True,'BwStunVignettes':True,'BwStunTraps':True,'BwStunLandmines':True,'BwStunTeleport':False,'BwStunPortals':False,
 'BwFakeLag':False,'BwFakeLagLow':250,'BwFakeLagHigh':400,'BwFakeLagGhost':True,
 'BwNickHider':False,'BwNickHiderName':'hidden','BwNickHiderOthers':False,'BwNickHiderTags':False,'BwNickHiderLevel':False,
 'BwAutoShoot':False,'BwAutoShootProjectiles':'arrow,snowball','BwAutoShootRateLow':0,'BwAutoShootRateHigh':0,'BwAutoShootChargeLow':0.25,'BwAutoShootChargeHigh':0.75,'BwAutoShootSwitchLow':0,'BwAutoShootSwitchHigh':0,'BwAutoShootFov':360,
 'BwCheatDetector':False,'BwCheatStrictness':'Lenient','BwCheatSpeed':True,'BwCheatFly':True,'BwCheatAntiFall':True,'BwCheatDevice':True,'BwMatchHistory':False,'BwSetEmote':False,'BwSetEmoteName':'nightmare',
 'BwStaffDetector':False,'BwStaffMode':'Notify','BwStaffViewer':False,'BwStaffUsers':True,'BwStaffGroup':True,'BwStaffClan':True,'BwStaffChat':True,
 'BwEsp':False,'BwEspSelf':False,'BwEspTeam':True,'BwEspDistanceCheck':False,'BwEspMaxDistance':250,'BwEspName':True,'BwEspDisplayName':True,'BwEspHealth':True,'BwEspDistance':True,'BwEspHeld':False,'BwEspScale':1,
 'BwChams':False,'BwChamsFill':True,'BwChamsFillAlpha':50,'BwChamsOutline':True,'BwChamsOutlineAlpha':0,'BwChamsWalls':True,'BwChamsTeam':True,
 'BwBedEsp':False,'BwBedEspBox':True,'BwBedEspThickness':1,'BwBedEspTeamColor':True,'BwBedEspName':True,'BwBedEspHealth':True,'BwBedEspDistance':True,'BwBedEspHideOwn':True,'BwBedEspDistanceCheck':False,'BwBedEspMaxDistance':250,
 'BwItemEsp':False,'BwItemEspName':True,'BwItemEspAmount':True,'BwItemEspDistance':False,'BwItemEspScale':1,'BwItemEspAllowed':'','BwStorageEsp':False,'BwStorageEspItems':'','BwStorageEspBackground':True,
 'BwBedPlates':False,'BwBedPlatesBackground':True,'BwBedPlatesLayers':True,'BwBedPlatesScale':1,'BwBedPlatesHideOwn':False,'BwCropEsp':False,'BwCropEspAlpha':0.5,'BwCropEspScale':1,
 'BwHeadBlock':False,'BwHeadBlockRange':5,'BwHeadBlockHeight':4,'BwHeadBlockMargin':True,'BwHeadBlockCeiling':True,
 'BwFpsBooster':False,'BwFpsAccessories':False,'BwFpsClouds':True,'BwFpsQuality':True,'BwFpsShadows':True,'BwFpsLights':True,'BwFpsPost':True,'BwFpsWater':True,'BwFpsGrass':True,'BwFpsReflections':True,'BwFpsParticles':True,'BwFpsExplosions':True,
 'BwClock':False,'BwClockDate':True,'BwCompass':False,'BwCoords':False,'BwCoordsType':'Horizontal','BwFps':False,'BwPing':False,'BwMemory':False,'BwSpeedmeter':False,'BwKeystrokes':False,'BwKeystrokesStyle':'Keyboard','BwKeystrokesSpace':True,'BwKeystrokesCpsOnly':False,
 'BwFpsUnlocker':False,'BwFov':False,'BwFovValue':90,'BwShaders':False,'BwShadersTime':'Day','BwShadersWeather':'Clear','BwTimeChanger':False,'BwTimeChangerTime':12,'BwCrossHair':False,'BwCrossHairMouse':False,'BwCrossHairLength':8,'BwCrossHairGap':4,'BwCrossHairRotation':0,'BwCrossHairDot':0,'BwCrossHairT':False,'BwCrossHairOutline':True,'BwNoClickDelay':False,'BwNoClickDelayCps':20,'BwNoClickDelayLock':False,'BwNoClickDelayDrill':True,
 'BwHitColor':False,'BwHitColorHue':0,'BwHitColorOpacity':0.6,'BwReachDisplay':False,'BwDamageIndicator':False,'BwDamageIndicatorSize':28,'BwDamageIndicatorHue':0.01,'BwDamageIndicatorHold':0.4,'BwDamageIndicatorOutline':True,'BwHitFix':False,'BwBlockOverlay':False,'BwBlockOverlayThickness':0.04,
 'BwBedAlarm':False,'BwBedAlarmHighlight':True,'BwBedAlarmRange':70,'BwBedAlarmVolume':1.4,'BwPotionStatus':False,'BwPotionStatusPositive':True,
 'BwViewModel':False,'BwViewModelDepth':0.8,'BwViewModelHorizontal':0.8,'BwViewModelVertical':-0.2,'BwViewModelSize':1,'BwViewModelRotX':0,'BwViewModelRotY':0,'BwViewModelRotZ':0,'BwViewModelNoBob':True,
 'BwMotionBlur':False,'BwMotionBlurStrength':3,'BwMotionBlurMove':0,'BwMotionBlurMax':14,'BwMotionBlurSmooth':100,'BwBedBreakEffect':False,'BwBedBreakEffectName':'','BwWinEffect':False,'BwWinEffectName':'','BwFFlagEditor':False,'BwFFlags':'',
 'BwSilentAim':False,'BwSilentAimMode':'Distance','BwSilentAimPart':'Root','BwSilentAimFov':1000,'BwSilentAimRange':1000,'BwSilentAimHitLow':100,'BwSilentAimHitHigh':100,'BwSilentAimHeadLow':0,'BwSilentAimHeadHigh':0,'BwSilentAimLeadH':1,'BwSilentAimLeadV':1,'BwSilentAimBlacklist':'telepearl',
 'BwPearlAggro':False,'BwPearlAggroBack':True,'BwPearlAggroBackLow':0.1,'BwPearlAggroBackHigh':0.2,'BwPearlAggroLimit':150,'BwPearlAggroHealth':0,'BwPearlAggroCooldown':1,'BwPearlAggroFast':True,'BwPearlAggroHeld':False,
 'BwLongJump':False,'BwLongJumpSpeed':37,'BwLongJumpCamera':False,'BwAutoDavey':False,'BwAutoDaveyBreak':True,'BwAutoDaveyJump':False,'BwAutoDaveyItems':False,'BwAutoDaveyLegit':False,'BwDaveyAimMode':'Blatant','BwDaveyAimSwitch':True,'BwDaveyAimSafe':True,'BwDaveyAimShow':True,'BwDaveyAimKit':False,'BwFastBreakUseList':False,'BwFastBreakList':'','BwDaveyAim':False,'BwDaveyAimFrom':'Mouse','BwDaveyAimRange':10,'BwDaveyAimPlace':True,'BwDaveyAimLaunch':True,'BwDaveyAimAssist':True,'BwAutoFish':False,'BwAutoFishCast':True,'BwAutoFishMinigame':True,'BwAutoFishDelayLow':3,'BwAutoFishDelayHigh':3.5,'BwAutoFishCastLow':0.3,'BwAutoFishCastHigh':1.2,'BwAutoFishShow':True,'BwAutoFishBlacklist':'iron','BwHitreg':False,'BwHitregRate':35,'BwKitExtender':False,'BwKitExtenderJade':False,'BwKitExtenderJadeX':2,'BwKitExtenderRegent':False,'BwKitExtenderRegentX':2,'BwKitExtenderPounce':False,'BwKitExtenderPounceX':2,'BwKitExtenderWallKick':False,'BwKitExtenderWallKickX':2,'BwKitExtenderYuzi':False,'BwKitExtenderYuziX':2,'BwKitExtenderXurot':False,'BwKitExtenderXurotX':2,'BwKitExtenderSummon':False,'BwKitExtenderSummonRange':75,'BwKitExtenderCheck':True,'BwKitEsp':False,'BwKitEspDistance':False,'BwKitEspDistanceScale':1,'BwKitEspDistanceHue':0,'BwKitEspDistanceSat':0,'BwKitEspShadow':True,'BwKitEspScale':1,'BwKitEspIconScale':1,'BwKitEspBoxes':False,'BwKitEspBoxStyle':'Corners','BwKitEspBoxHue':0,'BwKitEspBoxSat':0,'BwKitEspBoxThickness':1,'BwKitEspGargoyle':False,'BwKitEspTaliyah':False,'BwKitEspGrove':False,'BwKitDisplay':False,'BwKitDisplayPrevious':True,'BwKitDisplayParties':True,'BwMatchDodge':False,'BwMatchDodgeMode':'Auto','BwMatchDodgeTimeout':45,'BwMatchDodgeSkill':True,'BwMatchDodgeRank':True,'BwMatchDodgePlayers':False,'BwMatchDodgeList':'','BwInfFly':False,'BwInfFlySpeed':50,'BwInfFlyDistance':True,'BwProjAuraProjectiles':'arrow,snowball','BwProjAuraKit':False,'BwAutoShootKit':False,'BwAutoPearlLegit':True,'BwAutoPearlWait':False,'BwPearlAggroLegit':True,'BwPearlAggroWait':False,'BwPearlAggroCheck':True,'BwSilentAimKit':True,'BwSilentAimOther':True,'BwSilentAimPots':True,'BwSilentAimMilo':True,'BwAimMilo':True,'BwNoFallMode':'Blatant','BwNoFallDamage':0,'BwNoFallTrigger':10,'BwNoFallFireball':True,'BwNoFallPearl':True,'BwNoFallLegitSwitch':True,'BwNoFallBack':True,'BwNoFallBackLow':0.1,'BwNoFallBackHigh':0.2,'BwAntiFallMaterial':'Hidden','BwAntiFallHue':0.55,'BwAntiFallSat':0.8,'BwAntiFallShow':True,'BwAntiFallShowHue':0,'BwAntiFallShowSat':0.8,'BwNukerRate':60,'BwNukerSort':'Health','BwNukerPlayerCheck':False,'BwNukerLegitSwitch':False,'BwNukerSwitchLow':0.15,'BwNukerSwitchHigh':0.3,'BwNukerEffects':True,'BwNukerCustomBar':True,'BwNukerBox':True,'BwNukerAnimation':'No Animation','BwScaffoldVisual':False,'BwScaffoldHue':0.55,'BwScaffoldSat':0.8,'BwScaffoldCount':False,'BwScaffoldHud':'0,60','BwClutchSilent':True,'BwClutchSpeed':15,'BwClutchReset':True,'BwClutchResetDelay':3,'BwClutchReturn':True,'BwClutchReturnDelay':3,'BwClutchMove':0,'BwClutchStairs':True,'BwClutchCount':False,'BwKillauraBoxStyle':'Bounce','BwKillauraBoxStart':0.9,'BwKillauraBoxEnd':1.4,'BwKillauraTargetColorHue':0.6,'BwKillauraAttackColorHue':0,'BwKillauraAttackColorSat':0,'BwKillauraParticles':False,'BwKillauraTexture':'rbxassetid://14736249347','BwKillauraBeginHue':0,'BwKillauraEndHue':0.6,'BwKillauraShowAim':False,'BwKillauraAimColorHue':0.44,'BwKillauraFast':False,'BwKillauraProjectiles':'arrow,snowball','BwKillauraSophia':False,'BwKillauraWhim':False,'BwKillauraNazar':False,'BwKillauraUmeko':False,'BwKillauraLasso':False,'BwKillauraLegitSwitch':False,'BwKillauraFireRate':0.05,'BwKillauraContinueLow':0,'BwKillauraContinueHigh':0,'BwKillauraAttackable':False,'BwKillauraGui':False,'BwKillauraAnim':False,'BwKillauraAnimMode':'Normal','BwKillauraAnimSpeed':1,'BwKillauraNoTween':False,'BwAutoGamble':False,'BwAutoQueue':False,'BwAutoQueueMode':'bedwars_to1','BwAutoQueueDelay':3}
row=', '.join('%s = %s'%(k,lua(v)) for k,v in DEFAULTS.items())
merge='-- BedWars settings.\nfor key, value in pairs({ '+row+' }) do\n\tConfig[key] = value\nend\n'
assert pre.count('--@BF_DEFAULTS@\n')==1
pre=pre.replace('--@BF_DEFAULTS@\n',merge)
assert pre.count('VERSION = "ss-11"')==1
pre=pre.replace('VERSION = "ss-11"','VERSION = "'+version+'"')
def rename(s): return s.replace('BloxFruits','BedWars').replace('Blox Fruits','BedWars')
pre,post=rename(pre),rename(post)
out=open(D+'bw_hold.lua').read()+pre+game+pages+post
open('/home/claude/scripts/BedWars','w').write(out)
tail=''']====]
local fn, err = loadstring(source, '=BedWars')
getgenv().BedWarsCompile = fn and 'ok-%s' or tostring(err)
if not fn then return end
if not isfolder('Potent') then makefolder('Potent') end
if not isfolder('Potent/scripts') then makefolder('Potent/scripts') end
writefile('Potent/scripts/BedWarsPotent.lua', source)
if getgenv().BedWarsWriteOnly then getgenv().BedWarsWriteOnly = nil return end
task.spawn(fn)
''' % version
open('/mnt/user-data/outputs/BedWars_deploy_%s.lua'%version.replace('-',''),'w').write('local source = [====[\n'+out+tail)
print(version,len(out.split('\n')),'lines')
