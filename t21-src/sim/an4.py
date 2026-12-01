import re, json
from collections import defaultdict
R=[r for r in json.load(open('rounds.json')) if 'result' in r]
recs=[]
for r in R:
    hid=re.match(r'\[(\d+)\]',r['theirCards'])
    if not hid: continue
    # skip rounds where he refreshed or hushed (hidden card identity changes / two hidden)
    txt=' '.join(t for _,t in r['events'])
    if '"Refresh"' in txt and 'opponent used a "Refresh"' in txt: continue
    hushed='opponent used a "Hush"' in txt
    h=int(hid.group(1))
    myhid=re.match(r'\[(\d+)\]',r['mineCards']); 
    if not myhid: continue
    myh=int(myhid.group(1))
    tgt=21; hisvis=None; mytot=None; iPassed=False; trumpDraw=False; lastHis=None; myTrumpSince=False
    for i,t in r['events']:
        m=re.match(r'The target is now (\d+)',t)
        if m: tgt=int(m.group(1))
        m=re.search(r'^You (?:are dealt|draw|lost a card).*\((\d+)\)$',t) or re.search(r'^Your last card.*\((\d+)\)$',t)
        if m: mytot=int(m.group(1))
        if t.startswith('▶ You pass'): iPassed=True
        if t.startswith('▶ You draw'): iPassed=False
        if 'opponent used a' in t:
            n=re.search(r'"(.*?)"',t).group(1)
            trumpDraw = n.endswith('-Card') or n in ('Perfect Draw','Hush')
            if n=='Hush': hushed_now=True
        m=re.match(r'^(\S+) (?:is dealt|draws) (\d+|a face-down card).*\((\d+) \+ \?\)$',t)
        if m and not t.startswith('You'):
            before=hisvis
            newvis=int(m.group(3))
            if 'draws' in t and not trumpDraw and before is not None and m.group(2)!='a face-down card' and mytot is not None and not hushed:
                recs.append(dict(act='draw',his=before+h,tgt=tgt,mine=mytot,myshown=mytot-myh,iPassed=iPassed,ver=r['version_end']))
            trumpDraw=False
            hisvis=newvis
        m=re.match(r'^(\S+) lost a card.*\((\d+) \+ \?\)$',t)
        if m and not t.startswith('You'): hisvis=int(m.group(2))
        if re.match(r'^\S+ passes\.$',t) and not t.startswith('You') and hisvis is not None and mytot is not None and not hushed:
            recs.append(dict(act='pass',his=hisvis+h,tgt=tgt,mine=mytot,myshown=mytot-myh,iPassed=iPassed,ver=r['version_end']))
    # implicit final pass
    if hisvis is not None and mytot is not None and not hushed and r['theirs']<200:
        recs.append(dict(act='pass',his=r['theirs'],tgt=r['target'],mine=r['mine'],myshown=r['mine']-myh,iPassed=True,ver=r['version_end'],final=True))
json.dump(recs,open('oppmoves.json','w'))
print(len(recs),'opponent decisions')
def table(rs,key,label):
    d=defaultdict(lambda:[0,0])
    for x in rs:
        k=key(x)
        if k is None: continue
        d[k][0 if x['act']=='draw' else 1]+=1
    print(label)
    for k in sorted(d): print("   %-28s draw %2d  pass %2d   draw rate %.0f%%"%(k,d[k][0],d[k][1],100*d[k][0]/sum(d[k])))
live=[x for x in recs if x['his']<=x['tgt']]
table(live,lambda x: 'room %2d'%min(x['tgt']-x['his'],10),'By room to target (he is not over):')
def rel(x):
    # how his total compares with what he can see of mine: my shown + my hidden unknown to him (1..11)
    lo=x['myshown']+1; hi=x['myshown']+11
    room=x['tgt']-x['his']
    band='room 0-2' if room<=2 else 'room 3-5' if room<=5 else 'room 6-8' if room<=8 else 'room 9+'
    if x['mine']>x['tgt']: s='I am over'
    elif x['his']<x['mine']: s='he is behind me'
    elif x['his']==x['mine']: s='level'
    else: s='he is ahead'
    return band+' | '+s
table(live,rel,'By room and who is really ahead:')
table([x for x in live if x['iPassed']],rel,'Same, only after I had passed:')
over=[x for x in recs if x['his']>x['tgt']]
table(over,lambda x:'he is over','When he is over the target:')
