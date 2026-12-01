import re, json
from collections import defaultdict
R=[r for r in json.load(open('rounds.json')) if 'result' in r]
def grp(v): 
    n=int(v.split('-')[1]); return 't21-6' if n==6 else ('t21-7+' if n>=7 else 'old')
st=defaultdict(lambda: defaultdict(list))
for r in R:
    g=grp(r['version_end']); 
    mytot=None; draws=[]; timer=0; opptr=0; mytr=0; forced=0
    tgt=21
    for i,t in r['events']:
        m=re.search(r'^You (?:are dealt|draw|lost a card).*\((\d+)\)$',t)
        if m: mytot=int(m.group(1))
        m=re.search(r'^Your last card.*\((\d+)\)$',t)
        if m: mytot=int(m.group(1))
        m=re.match(r'The target is now (\d+)',t)
        if m: tgt=int(m.group(1))
        if t.startswith('▶ You draw'):
            m=re.search(r'Win (\d+)%, tie (\d+)%, lose (\d+)%\. Passing: (?:win (\d+)%, tie (\d+)%, lose (\d+)%|not possible)',t)
            draws.append(dict(tot=mytot,tgt=tgt,win=int(m.group(1)),lose=int(m.group(3)),pwin=int(m.group(4)) if m.group(4) else None,plose=int(m.group(6)) if m.group(6) else None,forced='(Drawing:' in t))
            if '(Drawing:' in t: forced+=1
        if 'timer ran out' in t: timer+=1
        if 'opponent used' in t: opptr+=1
        if t.startswith('▶ You play'): mytr+=1
    s=st[g]
    s['n'].append(1); s['draws'].append(len(draws)); s['timer'].append(timer); s['opptr'].append(opptr); s['mytr'].append(mytr); s['forced'].append(forced)
    s['mine'].append(r['mine']-r['target']); s['theirs'].append(r['theirs']-r['target']) 
    s['res'].append(r['result'])
    for d in draws:
        s['drawmargin'].append(d['tgt']-d['tot'] if d['tot'] is not None else None)
        s['drawrec'].append(d)
    s['theirOver'].append(1 if r['theirs']>r['target'] else 0)
    s['mineOver'].append(1 if r['mine']>r['target'] else 0)
    s['their999'].append(1 if r['theirs']>200 else 0)
import statistics as S
for g in ('old','t21-6','t21-7+'):
    s=st[g]; n=len(s['n'])
    if not n: continue
    print(f"== {g}: {n} rounds; W {s['res'].count(1)} L {s['res'].count(-1)} T {s['res'].count(0)}")
    print("  my draws/round %.2f | his timer-outs/round %.2f | his trumps/round %.2f | my trumps/round %.2f | forced draws %d"%(S.mean(s['draws']),S.mean(s['timer']),S.mean(s['opptr']),S.mean(s['mytr']),sum(s['forced'])))
    print("  I end over target: %.0f%% | he ends over: %.0f%% (999s: %d)"%(100*S.mean(s['mineOver']),100*S.mean(s['theirOver']),sum(s['their999'])))
    under=[x for x in s['mine'] if x<=0]; hunder=[x for x in s['theirs'] if x<=0]
    print("  when not over: my avg distance to target %.2f (n=%d), his %.2f (n=%d)"%(-S.mean(under),len(under),-S.mean(hunder),len(hunder)))
    dm=[x for x in s['drawmargin'] if x is not None]
    from collections import Counter
    c=Counter(min(max(x,-1),12) for x in dm)
    print("  draws by room left to target:", ' '.join(f"{k}:{c[k]}" for k in sorted(c)))
    # draws with <=5 room
    risky=[d for d in s['drawrec'] if d['tot'] is not None and d['tgt']-d['tot']<=6 and d['tgt']-d['tot']>=0]
    print("  draws with 0-6 room: %d (%.2f/round); of those passing rated win>=30%%: %d"%(len(risky),len(risky)/n,sum(1 for d in risky if d['pwin'] is not None and d['pwin']>=30)))
