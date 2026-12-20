import json,re,ast,collections,sys
mods=json.load(open('/home/claude/cvwork/mods.json'))
R=json.load(open('/mnt/user-data/uploads/TwentyOne/cv/registry.json'))
pages=open('/home/claude/scripts/bw-src/bw_pages.lua').read()
build=open('/home/claude/scripts/bw-src/build_bw.py').read()
i=build.index('DEFAULTS={'); j=build.index('\nrow=',i)
DEF=ast.literal_eval(build[i+9:j].strip())
step={}
for m in re.finditer(r'UI\.slider\(page, "[^"]*", "(Bw\w+)", (-?[\d.]+), (-?[\d.]+), (-?[\d.]+)',pages): step[m.group(1)]=float(m.group(4))
def norm(x): return re.sub(r'[^a-z0-9]','',(x or '').lower().replace('colour','color'))
mine={m['name']:m for m in R}
def num(x):
    try: return float(x)
    except: return None
out=collections.defaultdict(list); fixes=[]
seen=set(); stats=collections.Counter()
for mod in mods:
    name=mod['name']
    if name in seen: continue
    seen.add(name)
    me=mine.get(name)
    if not me:
        if '/AutoKit/' in mod['path']: continue
        out[name].append('MODULE MISSING in Potent menu ('+mod['path']+')'); stats['module']+=1; continue
    idx={}
    for r in me['rows']: idx.setdefault(norm(r['label']),r)
    for o in mod['opts']:
        n=o.get('name'); k=o['kind']
        if not n or k in('Targets','Button','Font','ColorSlider','TextList','TextBox'): continue
        stats['checked']+=1
        if k=='TwoSlider':
            a=idx.get(norm(n+' from')) or idx.get(norm(n+' min')); b=idx.get(norm(n+' to')) or idx.get(norm(n+' max'))
            if not a or not b: out[name].append('missing range pair: '+n); stats['missing']+=1; continue
            for r,dk in ((a,'DefaultMin'),(b,'DefaultMax')):
                if num(o.get('Min'))!=r.get('min') or num(o.get('Max'))!=r.get('max'):
                    out[name].append("range '%s' ref %s..%s mine %s..%s (%s)"%(r['label'],o.get('Min'),o.get('Max'),r.get('min'),r.get('max'),r['key'])); stats['range']+=1; fixes.append(('range',r['key'],num(o['Min']),num(o['Max'])))
                d=num(o.get(dk)); my=DEF.get(r['key'])
                if d is not None and my!=d: out[name].append("default '%s' ref %s mine %s (%s)"%(r['label'],d,my,r['key'])); stats['default']+=1; fixes.append(('default',r['key'],d))
                st=1/float(o['Decimal']) if o.get('Decimal') and num(o['Decimal']) else 1
                if r['key'] in step and abs(step[r['key']]-st)>1e-9: out[name].append("step '%s' ref %g mine %g (%s)"%(r['label'],st,step[r['key']],r['key'])); stats['step']+=1; fixes.append(('step',r['key'],st))
            continue
        r=idx.get(norm(n))
        if not r: out[name].append('missing %s: %s'%(k,n)); stats['missing']+=1; continue
        my=DEF.get(r['key'])
        if k=='Slider':
            if r['kind']!='slider': out[name].append("kind '%s' ref slider mine %s"%(n,r['kind'])); stats['kind']+=1; continue
            if num(o.get('Min'))!=r.get('min') or num(o.get('Max'))!=r.get('max'):
                out[name].append("range '%s' ref %s..%s mine %s..%s (%s)"%(n,o.get('Min'),o.get('Max'),r.get('min'),r.get('max'),r['key'])); stats['range']+=1
                if num(o.get('Min')) is not None and num(o.get('Max')) is not None: fixes.append(('range',r['key'],num(o['Min']),num(o['Max'])))
            d=o.get('Default'); dn=num(d)
            if d is None: dn=num(o.get('Min'))  # reference sliders start at Min when no Default
            if dn is not None and my!=dn: out[name].append("default '%s' ref %s%s mine %s (%s)"%(n,dn,'' if d is not None else ' (no Default: Min)',my,r['key'])); stats['default']+=1; fixes.append(('default',r['key'],dn))
            elif d is not None and dn is None: out[name].append("default '%s' ref expr %s mine %s (%s)"%(n,d[:40],my,r['key'])); stats['expr']+=1
            st=1/float(o['Decimal']) if o.get('Decimal') and num(o['Decimal']) else 1
            if r['key'] in step and abs(step[r['key']]-st)>1e-9: out[name].append("step '%s' ref %g mine %g (%s)"%(n,st,step[r['key']],r['key'])); stats['step']+=1; fixes.append(('step',r['key'],st))
        elif k=='Toggle':
            if r['kind']!='toggle': out[name].append("kind '%s' ref toggle mine %s"%(n,r['kind'])); stats['kind']+=1; continue
            want=o.get('Default')=='true'
            if o.get('Default') not in(None,'true','false'): out[name].append("default '%s' ref expr %s mine %s"%(n,o['Default'][:40],my)); stats['expr']+=1
            elif my is not None and my!=want: out[name].append("default '%s' ref %s mine %s (%s)"%(n,want,my,r['key'])); stats['default']+=1; fixes.append(('default',r['key'],want))
            elif my is None: out[name].append("default '%s' not in DEFAULTS (%s), ref %s"%(n,r['key'],want)); stats['nodef']+=1
        elif k=='Dropdown':
            L=o.get('List') or ''
            cat=[x.strip().strip('\'"') for x in L.strip('{}').split(',')] if L.startswith('{') else None
            ml=r.get('list')
            if cat and ml and [norm(x) for x in cat]!=[norm(x) for x in ml]: out[name].append("list '%s' ref %s mine %s (%s)"%(n,'/'.join(cat),'/'.join(ml),r['key'])); stats['list']+=1
            d=o.get('Default'); want=d if d else (cat[0] if cat else None)
            if want and isinstance(my,str) and norm(want)!=norm(my) and (not cat or want in cat): out[name].append("default '%s' ref %s mine %s (%s)"%(n,want,my,r['key'])); stats['default']+=1; fixes.append(('default',r['key'],want))
            elif not cat: stats['listexpr']+=1
print(dict(stats))
json.dump(fixes,open('/home/claude/cmp/fixes.json','w'))
with open('/home/claude/cmp/report.md','w') as f:
    for n in sorted(out): f.write('## '+n+'\n'+''.join('- '+l+'\n' for l in out[n]))
print(sum(len(v) for v in out.values()),'lines in',len(out),'modules')
