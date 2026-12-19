# One-off (bw-113): every color in the pages becomes four rows - <name> (hue), <name> Saturation,
# <name> Vibrance, <name> Opacity - on keys <K>Hue / <K>Sat / <K>Val / <K>Alpha, like the reference's colors.
import re,ast
p='bw-src/bw_pages.lua'; lines=open(p).read().split('\n')
mods=open('bw-src/bw_modules.lua').read()
b=open('bw-src/build_bw.py').read()
i=b.index('DEFAULTS'); i=b.index('{',i)
# find the dict end by matching braces
d=0; j=i
while True:
    if b[j]=='{': d+=1
    elif b[j]=='}':
        d-=1
        if d==0: break
    j+=1
D=ast.literal_eval(b[i:j+1])
out=[]; added={}; n=0
satline={}
for idx,l in enumerate(lines):
    m=re.search(r'"(\w+)Sat"',l)
    if m and 'UI.slider(page,' in l: satline[m.group(1)]=idx
skip=set(satline.values())
for idx,l in enumerate(lines):
    if idx in skip: continue
    m=re.match(r'(\s*)UI\.slider\(page, "([^"]*)", "(\w+)Hue", 0, 1, 0\.01, (\w+)(.*)\)\s*$',l)
    if not m: out.append(l); continue
    ind,labelText,K,fmt,rest=m.groups()
    L=re.sub(r'(:)?\s*hue$','',labelText).strip()
    out.append(f'{ind}UI.slider(page, "{L}", "{K}Hue", 0, 1, 0.01, percent{rest})')
    out.append(f'{ind}UI.slider(page, "{L} Saturation", "{K}Sat", 0, 1, 0.01, percent)')
    out.append(f'{ind}UI.slider(page, "{L} Vibrance", "{K}Val", 0, 1, 0.01, percent)')
    out.append(f'{ind}UI.slider(page, "{L} Opacity", "{K}Alpha", 0, 1, 0.01, percent)')
    n+=1
    if K+'Sat' not in D:
        f=re.search(r'Config\.'+K+r'Sat\) or ([\d.]+)',mods)
        added[K+'Sat']=float(f.group(1)) if f else 1
    if K+'Val' not in D: added[K+'Val']=1
    if K+'Alpha' not in D: added[K+'Alpha']=1
open(p,'w').write('\n'.join(out))
ins=''.join("'%s':%s,"%(k,repr(v)) for k,v in added.items())
assert b.count("'GameThemeApplied':'',")==1
open('bw-src/build_bw.py','w').write(b.replace("'GameThemeApplied':'',","'GameThemeApplied':'',"+ins))
# modules: brightness from the new key wherever a color is built from this hue with a fixed 1
cnt=0
def fix(m):
    global cnt
    cnt+=1
    return m.group(1)+'tonumber(Config.'+m.group(2)+'Val) or 1)'
mods2=re.sub(r'(Color3\.fromHSV\(tonumber\(Config\.(\w+)Hue\) or [\d.]+, (?:tonumber\(Config\.\w+Sat\) or [\d.]+|[\d.]+), )1\)',fix,mods)
open('bw-src/bw_modules.lua','w').write(mods2)
print('colors',n,'new defaults',len(added),'brightness wired',cnt,'of',len(re.findall(r'Config\.\w+Hue\)',mods)))
