import json,re,collections,sys
L=json.load(open('/mnt/user-data/uploads/TwentyOne/cv/live_options.json'))
R=json.load(open('/mnt/user-data/uploads/TwentyOne/cv/registry.json'))
def norm(x): return re.sub(r'[^a-z0-9]','',(x or '').lower().replace('colour','color'))
mine={m['name']:m for m in R}
KIND={'toggle':'toggle','slider':'slider','dropdown':'dropdown','button':'button','textbox':'text','list':'text'}
missing=[]; nomod=[]; total=0; ok=0; order_bad=0
for m in L:
    me=mine.get(m['name'])
    if not me: nomod.append(m['name']); 
    rows=me['rows'] if me else []
    if m['name']=='AutoDavey' and 'DaveyAim' in mine: rows=rows+mine['DaveyAim']['rows']
    idx={}
    for r in rows: idx.setdefault(norm(r['label']),r)
    prevcolor=None
    for r in m['rows']:
        k=r['kind']; n=r.get('name')
        total+=1
        if k=='targets':
            if 'players' in idx and 'npcs' in idx: ok+=1
            else: missing.append((m['name'],'Targets','targets',r))
            continue
        if k=='color':
            if n in('Saturation','Vibrance','Opacity') and prevcolor:
                key=norm(prevcolor+n)
                alt={'Saturation':norm(prevcolor+' strength')}
                if key in idx or alt.get(n) in idx: ok+=1
                else: missing.append((m['name'],prevcolor+' / '+n,'color-part',r))
                continue
            prevcolor=n
            if norm(n) in idx or norm(n+' hue') in idx or norm(n+': hue') in idx: ok+=1
            else: missing.append((m['name'],n,'color',r))
            continue
        if k=='range':
            if norm(n+' from') in idx and norm(n+' to') in idx: ok+=1
            else: missing.append((m['name'],n,'range',r))
            continue
        if norm(n) in idx:
            mk=idx[norm(n)]['kind']
            if KIND.get(k)==mk or (k=='list' and mk in('text','dropdown')) or (k=='textbox' and mk=='text'): ok+=1
            else: missing.append((m['name'],n,k+' (mine is '+mk+')',r))
        else: missing.append((m['name'],n,k,r))
print('modules',len(L),'options',total,'present',ok,'missing',len(missing),'modules missing entirely:',nomod)
c=collections.Counter(x[2].split(' ')[0] for x in missing); print(c)
bym=collections.Counter(x[0] for x in missing); print(bym.most_common(25))
json.dump(missing,open('/tmp/truth_missing.json','w'))
if len(sys.argv)>1:
    for mod in sys.argv[1:]:
        print('##',mod,[(x[1],x[2],x[3].get('value',x[3].get('on'))) for x in missing if x[0]==mod])
