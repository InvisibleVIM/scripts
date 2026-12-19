# Adds a settings row for every option the reference menu has and the hub lacks (list from option_truth.py).
# The rows carry the reference's name, type, range and default. Keys made here are listed in bw-src/UNWIRED.md
# until a module reads them. Run after exporting a fresh registry; safe to re-run (skips keys that exist).
import json,re,ast,collections,sys
miss=json.load(open('/tmp/truth_missing.json'))
defs=json.load(open('/tmp/cvdefs.json'))
src=open('/mnt/user-data/uploads/TwentyOne/cv/bedwars.luau',errors='ignore').read()
cvopts=json.load(open('/tmp/cvopts.json'))['opts']
prof={}
for pname in('default','legit','SS'):
    try: d=json.load(open(f'/mnt/user-data/uploads/TwentyOne/cv/{pname}.json'))
    except Exception: continue
    for k,v in d.items():
        if k.startswith('Modules/') and '#' not in k:
            parts=k.split('/')[1:]
            if parts[0]=='Legit' and len(parts)>1: parts=parts[1:]
            prof.setdefault((parts[0],'/'.join(parts[1:])),{})[pname]=v
def norm(x): return re.sub(r'[^a-z0-9]','',(x or '').lower())
def meta(mod,name):
    for d in defs.get(norm(mod),[]):
        if d.get('Name') and norm(d['Name'])==norm(name): return d
    return None
def listof(d,mod,name):
    L=d.get('List') if d else None
    if L and L.startswith('{'):
        return re.findall(r'''['"]([^'"]+)['"]''',L)
    if L and re.fullmatch(r'\w+',L) and d.get('pos'):
        ms=list(re.finditer(r'(?<![\w.])'+re.escape(L)+r'\s*=\s*\{([^{}]*)\}',src[:d['pos']]))
        if ms:
            items=re.findall(r'''['"]([^'"]+)['"]''',ms[-1].group(1))
            if items: return items
    vals=[]
    for v in prof.get((mod,name),{}).values():
        if isinstance(v,str) and v not in vals: vals.append(v)
    return vals
p='bw-src/bw_pages.lua'; lines=open(p).read().split('\n')
b=open('bw-src/build_bw.py').read()
i=b.index('DEFAULTS'); i=b.index('{',i); d0=0; j=i
while True:
    if b[j]=='{': d0+=1
    elif b[j]=='}':
        d0-=1
        if d0==0: break
    j+=1
D=ast.literal_eval(b[i:j+1])
def camel(x): return ''.join(w[:1].upper()+w[1:] for w in re.split(r'[^A-Za-z0-9]+',x) if w)
add=collections.OrderedDict(); newdef={}; unw=[]; skipped=[]
for mod,name,kind,r in miss:
    kind=kind.split(' ')[0]
    if mod in('SkinChanger','KitSkinChanger') or kind in('color-part','other'): skipped.append((mod,name,kind)); continue
    md=meta(mod,name); pv=prof.get((mod,name),{})
    base='Bw'+camel(mod)+camel(name)
    NOTE='"Saved and loaded with profiles; the module does not use it yet."'
    rows=[]
    if kind=='toggle':
        dv=(md or {}).get('Default'); dv = (dv=='true') if dv in('true','false') else pv.get('default', False if not md else False)
        if not isinstance(dv,bool): dv=False
        key=base
        if key in D: skipped.append((mod,name,'key exists')); continue
        rows.append(f'toggle(page, {json.dumps(name)}, "{key}", {NOTE})'); newdef[key]=dv
    elif kind=='slider':
        if not md or 'Min' not in md or 'Max' not in md: skipped.append((mod,name,'slider without range')); continue
        try: lo,hi=float(md['Min']),float(md['Max'])
        except Exception: skipped.append((mod,name,'slider range not a number')); continue
        dec=float(md.get('Decimal','1')) if re.fullmatch(r'[\d.]+',md.get('Decimal','1')) else 1
        step=1/dec if dec else 1
        try: dv=float(md.get('Default',lo))
        except Exception: dv=lo
        key=base
        if key in D: skipped.append((mod,name,'key exists')); continue
        rows.append(f'UI.slider(page, {json.dumps(name)}, "{key}", {lo:g}, {hi:g}, {step:g}, tostring, {NOTE})'); newdef[key]=int(dv) if dv==int(dv) else dv
    elif kind=='range':
        if not md or 'Min' not in md: skipped.append((mod,name,'range without range')); continue
        try: lo,hi=float(md['Min']),float(md['Max'])
        except Exception: skipped.append((mod,name,'range not a number')); continue
        dec=float(md.get('Decimal','1')) if re.fullmatch(r'[\d.]+',md.get('Decimal','1')) else 1
        step=1/dec
        def num(x,fb):
            try: return float(x)
            except Exception: return fb
        a,c=num(md.get('DefaultMin'),lo),num(md.get('DefaultMax'),hi)
        ka,kc=base+'Min',base+'Max'
        if ka in D: skipped.append((mod,name,'key exists')); continue
        rows.append(f'UI.slider(page, {json.dumps(name+" from")}, "{ka}", {lo:g}, {hi:g}, {step:g}, tostring, {NOTE})')
        rows.append(f'UI.slider(page, {json.dumps(name+" to")}, "{kc}", {lo:g}, {hi:g}, {step:g}, tostring)')
        newdef[ka]=a; newdef[kc]=c
    elif kind=='dropdown':
        L=listof(md,mod,name)
        cur=r.get('value')
        if cur and cur not in L: L.append(cur)
        if not L: skipped.append((mod,name,'dropdown without list')); continue
        dv=(md or {}).get('Default') or L[0]
        if dv not in L: dv=L[0]
        key=base
        if key in D: skipped.append((mod,name,'key exists')); continue
        rows.append(f'choice(page, {json.dumps(name)}, "{key}", {{ {", ".join(json.dumps(x) for x in L)} }}, {NOTE})'); newdef[key]=dv
    elif kind in('list','textbox'):
        key=base
        if key in D: skipped.append((mod,name,'key exists')); continue
        rows.append(f'textField(page, {json.dumps(name)}, "{key}", {NOTE})'); newdef[key]=''
    elif kind=='color':
        K=base
        if K+'Hue' in D: skipped.append((mod,name,'key exists')); continue
        for suffix,lab in(('Hue',''),('Sat',' Saturation'),('Val',' Vibrance'),('Alpha',' Opacity')):
            rows.append(f'UI.slider(page, {json.dumps(name+lab)}, "{K}{suffix}", 0, 1, 0.01, percent'+(f', {NOTE})' if suffix=='Hue' else ')'))
        pvv=pv.get('default') or pv.get('legit') or {}
        newdef[K+'Hue']=round(pvv.get('Hue',0.44),3) if isinstance(pvv,dict) else 0.44
        newdef[K+'Sat']=round(pvv.get('Sat',1),3) if isinstance(pvv,dict) else 1
        newdef[K+'Val']=round(pvv.get('Value',1),3) if isinstance(pvv,dict) else 1
        newdef[K+'Alpha']=round(pvv.get('Opacity',1),3) if isinstance(pvv,dict) else 1
    elif kind=='targets':
        K=base.replace('Targets','')
        if K+'Players' in D: skipped.append((mod,name,'key exists')); continue
        rows.append(f'targetRows(page, "{K}", nil)')
        g=lambda o,fb: prof.get((mod,'Targets/'+o),{}).get('default',fb)
        newdef[K+'Players']=bool(g('Players',True)); newdef[K+'Npcs']=bool(g('NPCs',False)); newdef[K+'Invisible']=bool(g('Ignore invisible',False)); newdef[K+'Walls']=bool(g('Ignore behind walls',False)); newdef[K+'TargetPriority']=g('Priority','Players')
    else:
        skipped.append((mod,name,kind)); continue
    add.setdefault(mod,[]).extend(rows); unw.append((mod,name,kind))
# insert rows at the end of each module's card
text=lines; done=0
for mod,rows in add.items():
    target=mod
    h=None
    for idx,l in enumerate(text):
        if re.match(r'\t\theading\(page, "'+re.escape(target)+r'"',l): h=idx; break
    if h is None: skipped.extend((mod,'(module card not found)','') for _ in rows); continue
    k=h+1
    while k<len(text) and not re.match(r'\t\theading\(page,|\tend$|\t\tlocal page = ',text[k]): k+=1
    text[k:k]=['\t\t'+x for x in rows]; done+=len(rows)
open(p,'w').write('\n'.join(text))
ins=''.join("'%s':%s,"%(k,repr(v)) for k,v in newdef.items())
open('bw-src/build_bw.py','w').write(b.replace("'GameThemeApplied':'',","'GameThemeApplied':'',"+ins,1))
u=open('bw-src/UNWIRED.md','w')
u.write('# Settings that exist but are not read by their module yet\n\nMade by `bw-src/add_missing_rows.py` from the live option list of the reference menu. Each has the reference\'s name, type, range and default, is saved and loaded with profiles, and shows a note in the menu. Remove a line here when the module uses the setting.\n\n')
bym=collections.OrderedDict()
for mod,name,kind in unw: bym.setdefault(mod,[]).append(f'{name} ({kind})')
for mod,l in bym.items(): u.write(f'- **{mod}**: '+'; '.join(l)+'\n')
u.write('\n## Could not be added by the script\n\n')
for mod,name,kind in skipped: u.write(f'- {mod}: {name} ({kind})\n')
u.close()
print('rows added',done,'options',len(unw),'skipped',len(skipped)); print(collections.Counter(k for _,_,k in skipped))
