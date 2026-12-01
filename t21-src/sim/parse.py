import re, json, sys
lines=[l.rstrip('\n') for l in open('log.txt',encoding='utf-8')]
rounds=[]; cur=None; version='?'; opp='?'; match=0
def new():
    return dict(version=version,opp=opp,match=match,events=[],decisions=[],start=None)
for i,l in enumerate(lines):
    t=l[9:] if len(l)>9 else l
    m=re.search(r'Twenty One (t21-\d+) loaded',t)
    if m: version=m.group(1)
    m=re.search(r'Match against (\S+)\.',t)
    if m: opp=m.group(1); match+=1
    m=re.match(r'Round (\d+)\. Your face-down card is (\d+)\. Bets: you (\d+), \S+ (\d+)\. Lives: you (-?\d+), \S+ (-?\d+)',t)
    if m:
        cur=new(); cur['start']=i; cur['bets0']=(int(m.group(3)),int(m.group(4))); cur['lives0']=(int(m.group(5)),int(m.group(6))); rounds.append(cur); continue
    if cur is None: 
        cur=new(); cur['start']=i; cur['partial']=True; rounds.append(cur)
    cur['events'].append((i,t))
    if t.startswith('▶'):
        cur['decisions'].append((i,t))
    m=re.match(r'Showdown, target (\d+)\. You: (.*?) = (\d+)\. (\S+): (.*?) = (\d+)\.',t)
    if m:
        cur['target']=int(m.group(1)); cur['mine']=int(m.group(3)); cur['theirs']=int(m.group(6)); cur['mineCards']=m.group(2); cur['theirCards']=m.group(5)
        tg=cur['target']; a=cur['mine']; b=cur['theirs']
        ao=a>tg; bo=b>tg
        if ao and bo: r=0 if a==b else (1 if a<b else -1)
        elif ao: r=-1
        elif bo: r=1
        else: r=0 if a==b else (1 if a>b else -1)
        cur['result']=r
        cur['version_end']=version
    m=re.match(r'Bets now: you (\d+), \S+ (\d+)',t)
    if m: cur['bets']=(int(m.group(1)),int(m.group(2)))
    if 'Showdown' in t: 
        # close the round after showdown
        cur2=cur; cur=None
json.dump(rounds,open('rounds.json','w'))
done=[r for r in rounds if 'result' in r]
print(len(rounds),'rounds parsed,',len(done),'with a showdown')
from collections import defaultdict
agg=defaultdict(lambda: dict(w=0,l=0,t=0,bustL=0,underL=0,taken=0,given=0,n=0))
for r in done:
    v=r['version_end']; a=agg[v]; a['n']+=1
    bets=r.get('bets',r.get('bets0',(1,1)))
    if r['result']==1: a['w']+=1; a['taken']+=bets[1]
    elif r['result']==-1:
        a['l']+=1; a['given']+=bets[0]
        if r['mine']>r['target']: a['bustL']+=1
        else: a['underL']+=1
    else: a['t']+=1
for v in sorted(agg,key=lambda x:int(x.split('-')[1])):
    a=agg[v]; print(v,a)
