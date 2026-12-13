import re,sys
V=sys.argv[1]
s=open('/home/claude/scripts/ViolenceDistrict').read().split('\n')
def idx(pat,start=0):
    for i in range(start,len(s)):
        if s[i].startswith(pat): return i
    raise Exception(pat)
g=idx('-- ── Violence District: ESP and skill checks'); p=idx('-- Violence District pages.'); e=idx('do',p)
while not s[e+2].startswith('\tUI.musicSection'): e=idx('do',e+1)
cfg='for key, value in pairs({ TohAuto = false, TohSkip = true, TohAloneOnly = true, TohDoor = true, TohLength = 18, TohHop = 1, TohHold = 0, TohSettle = 6, TohKeys = true, TohAnchor = false, TohAntiAfk = true }) do'
out=s[:g]+[open('toh_game.lua').read(),open('toh_pages.lua').read()]+s[e:]
c=idx('for key, value in pairs({ VD')
assert out[c].startswith('for key, value in pairs({ VD'); out[c]=cfg
t='\n'.join(out)
t=t.replace('Violence District','Tower of Hell').replace('ViolenceDistrict','TowerOfHell')
t=re.sub(r'VERSION = "vd-\d+"','VERSION = "'+V+'"',t)
assert ']====]' not in t
open('/home/claude/scripts/TowerOfHell','w').write(t)
tail=open('/home/claude/n99/tail.lua').read().replace('NinetyNineNights','TowerOfHell').replace('99 Nights','Tower of Hell').replace('7326934954','703124385').replace('N99Compile','TohCompile')
open('deploy.lua','w').write('local source = [====[\n'+t+tail.replace('@V@',V))
print(len(t.split('\n')))
