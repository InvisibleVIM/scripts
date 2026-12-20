import json,re,ast
mods=json.load(open('/home/claude/cvwork/mods.json'))
R=json.load(open('/mnt/user-data/uploads/TwentyOne/cv/registry.json'))
build=open('/home/claude/scripts/bw-src/build_bw.py').read()
i=build.index('DEFAULTS={'); j=build.index('\nrow=',i)
DEF=ast.literal_eval(build[i+9:j].strip())
def norm(x): return re.sub(r'[^a-z0-9]','',(x or '').lower().replace('colour','color'))
mine={m['name']:m for m in R}
fixes=[];miss=[];seen=set()
def num(x,d):
    try: return float(x)
    except: return d
for mod in mods:
    if mod['name'] in seen or mod['name'] not in mine: continue
    seen.add(mod['name'])
    idx={}
    for r in mine[mod['name']]['rows']: idx.setdefault(norm(r['label']),r)
    for o in mod['opts']:
        n=o.get('name')
        if o['kind']=='ColorSlider' and n:
            parts=[(idx.get(norm(n)) or idx.get(norm(n+' hue')),num(o.get('DefaultHue'),0.44),'hue'),
                   (idx.get(norm(n+' Saturation')) or idx.get(norm(n+' strength')),num(o.get('DefaultSat'),1),'sat'),
                   (idx.get(norm(n+' Vibrance')),num(o.get('DefaultValue'),1),'val'),
                   (idx.get(norm(n+' Opacity')),num(o.get('DefaultOpacity'),1),'alpha')]
            for r,want,what in parts:
                if not r: miss.append((mod['name'],n,what)); continue
                my=DEF.get(r['key'])
                if my is None or abs(my-want)>1e-6: fixes.append(('default',r['key'],want,my,mod['name'],n,what))
        elif o['kind'] in('TextList','TextBox') and n:
            r=idx.get(norm(n)); d=o.get('Default')
            if not r: miss.append((mod['name'],n,o['kind'])); continue
            if d is None: continue
            if d.startswith('{'):
                want=','.join(x.strip().strip('\'"') for x in d.strip('{}').split(',') if x.strip())
            else: want=d.strip('\'"')
            my=DEF.get(r['key'])
            if isinstance(my,str) and norm(my)!=norm(want): fixes.append(('default',r['key'],want,my,mod['name'],n,'text'))
for f in fixes: print(f)
print(len(fixes),'fixes;', len(miss),'missing'); print(miss)
json.dump(fixes,open('/home/claude/cmp/colorfixes.json','w'))
