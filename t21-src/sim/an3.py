import re, json
from collections import defaultdict
R=[r for r in json.load(open('rounds.json')) if 'result' in r]
def grp(v):
    n=int(v.split('-')[1]); return 't21-6' if n==6 else ('t21-7+' if n>=7 else 'old')
cal=defaultdict(list)
for r in R:
    g=grp(r['version_end'])
    last=None
    for i,t in r['decisions']:
        m=re.search(r'▶ You (pass|draw)\. Win (\d+)%, tie (\d+)%, lose (\d+)%',t)
        if m: last=(m.group(1),int(m.group(2)),int(m.group(3)),int(m.group(4)))
    if last and last[0]=='pass':
        cal[g].append((last[1]+last[2]/2, r['result'], r))
for g in ('old','t21-6','t21-7+'):
    c=cal[g]
    if not c: continue
    print("==",g,"final passes:",len(c))
    for lo,hi in ((0,20),(20,50),(50,70),(70,90),(90,101)):
        b=[x for x in c if lo<=x[0]<hi]
        if b:
            act=sum(1 if x[1]==1 else 0.5 if x[1]==0 else 0 for x in b)/len(b)
            print("  said %2d-%3d%%: n=%2d, avg said %.0f%%, actual %.0f%%"%(lo,hi,len(b),sum(x[0] for x in b)/len(b),100*act))
# list the t21-7+ lost rounds compactly
print()
for r in R:
    if grp(r['version_end'])=='t21-7+' and r['result']==-1:
        bets=r.get('bets',r.get('bets0'))
        print(f"--- {r['version_end']} lost {bets[0]}: me {r['mineCards']}={r['mine']} vs {r['theirCards']}={r['theirs']} target {r['target']}")
        for i,t in r['events']:
            if t.startswith('▶') or 'opponent used' in t or 'draws' in t or 'passes' in t or 'You draw' in t or 'lost a card' in t or 'target is now' in t or 'found nothing' in t or 'gives it away' in t:
                t=t.replace('Your opponent used a','G:').replace(' trump card.','').replace('(Otherwise: ','(else ').replace('gr76sj','G')
                print("   ",t[:150])
