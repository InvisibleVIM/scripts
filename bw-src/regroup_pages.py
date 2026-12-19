# One-off: regroups bw_pages.lua into CatVape's categories, one card per module, CatVape's order.
import re, json, collections, os, sys
SRC = 'bw-src/bw_pages.before_regroup.lua'
L = open(SRC).read().split('\n')
mods = open('bw-src/bw_modules.lua').read()
featName = dict(re.findall(r'(?:feature|abilityKit)\("(Bw\w+)",\s*"([^"]+)"', mods))
cat = {}
for m in json.load(open('/home/claude/cvwork/mods.json')):
    if '/AutoKit/' not in m['path'] and m['cat'] != '(none)': cat.setdefault(m['name'], m['cat'])
cat.update({'AutoShoot': 'Utility', 'AutoTool': 'World', 'BedESP': 'Render', 'CropESP': 'Render', 'CannonSpeed': 'Blatant', 'SetEmote': 'Utility',
            'BedBreakEffect': 'Legit', 'BlockOverlay': 'Legit', 'FFlagEditor': 'Legit', 'AutoGamble': 'Utility'})
kits = set(f[:-4] for f in os.listdir('/home/claude/cvwork/kits'))
norm = lambda t: re.sub(r'[^a-z0-9]', '', t.lower())
catN = {norm(k): (k, v) for k, v in cat.items()}
kitN = {norm(k): k for k in kits}
def place(key):
    name = featName[key]
    if key.startswith('BwKit') and norm(name) in kitN and key not in ('BwKitSpy', 'BwKitDisplay', 'BwKitExtender', 'BwKitEsp', 'BwKitESP'):
        return 'Kits', 'Auto' + kitN[norm(name)]
    if key == 'BwAutoDavey': return 'Kits', 'AutoDavey'
    if norm(name) in catN: return catN[norm(name)][1], catN[norm(name)][0]
    return 'Extras', name
start = next(i for i, l in enumerate(L) if l == '\tdo' and 'makePage("Combat"' in L[i + 1])
stop = next(i for i, l in enumerate(L) if 'makePage("Fishing"' in l)
pre, body, tail = L[:start], L[start:stop], L[stop:]
segs = collections.OrderedDict()   # (category, name) -> lines
fails, dropped, cur, pending = [], [], None, []
def seg(c, n): return segs.setdefault((c, n), [])
i = 0
inPage, helpers = False, []
while i < len(body):
    l = body[i]
    if not inPage:
        # between two page blocks: shared helper functions, kept above the pages
        if l == '\tdo' and i + 1 < len(body) and re.match(r'^\t\tlocal page = makePage\(', body[i + 1]):
            inPage = True; cur = None; dropped.append(l)
        else:
            helpers.append(l)
        i += 1; continue
    if l == '\tend':
        inPage = False; cur = None; dropped.append(l); i += 1; continue
    if l == '' or re.match(r'^\t\tlocal page = makePage\(', l):
        dropped.append(l); i += 1; continue
    if l.startswith('\t\tfailures(page'):
        fails.append(l); i += 1; continue
    m = re.match(r'^\t\ttoggle\(page, "[^"]*", "(Bw\w+)"', l)
    if m and m.group(1) in featName:
        cur = place(m.group(1)); seg(*cur).extend(pending); pending = []
        seg(*cur).append(l); i += 1; continue
    if re.match(r'^\t\theading\(page, ', l):
        # a heading right before a module's own toggle is replaced by the module's card heading
        j = i + 1
        while j < len(body) and body[j].strip() == '': j += 1
        nxt = re.match(r'^\t\ttoggle\(page, "[^"]*", "(Bw\w+)"', body[j]) if j < len(body) else None
        grouping = re.search(r'"(Ability kits|Collectors) \(need', l)
        if (nxt and nxt.group(1) in featName) or grouping:
            dropped.append(l); i += 1
            if grouping and body[i].startswith('\t\thint(page'): dropped.append(body[i]); i += 1
            continue
    if cur is None: pending.append(l)
    else: seg(*cur).append(l)
    i += 1
assert not pending, pending[:3]
ORDER = ['Combat', 'Blatant', 'Render', 'Utility', 'World', 'Inventory', 'Kits', 'Legit', 'Extras']
ABOUT = {'Combat': 'Fighting other players.', 'Blatant': 'Movement and the things a spectator would notice.', 'Render': 'Seeing players, beds, items and chests.',
         'Utility': 'Match helpers.', 'World': 'Blocks, beds, chests and prompts.', 'Inventory': 'Buying, eating, armour and chests.',
         'Kits': 'Kit helpers. Each one needs that kit (a few work with just its item).', 'Legit': 'On-screen readouts and small view changes.', 'Extras': 'Things this hub has on top.'}
PAGE = {'World': 'World (match)'}
out = list(pre) + helpers
count = 0
for c in ORDER:
    names = sorted([n for (cc, n) in segs if cc == c], key=lambda n: n.lower())
    if not names: continue
    out.append('\tdo'); out.append('\t\tlocal page = makePage("%s", "%s", "Match")' % (PAGE.get(c, c), ABOUT[c]))
    for k, n in enumerate(names):
        out.append('\t\theading(page, "%s", "%s")' % (n, 'left' if k % 2 == 0 else 'right'))
        out.extend(segs[(c, n)]); count += len(segs[(c, n)])
    if c == 'Extras': out.extend(fails)
    out.append('\tend')
    print(c, len(names), ' '.join(names) if c != 'Kits' else '(84 kits) ' + names[0] + ' .. ' + names[-1])
if not any(c == 'Extras' for (c, n) in segs):
    out.append('\tdo'); out.append('\t\tlocal page = makePage("Extras", "%s", "Match")' % ABOUT['Extras']); out.extend(fails); out.append('\tend')
out.append('\tdo'); out.extend(tail)
kept = collections.Counter(l for v in segs.values() for l in v) + collections.Counter(fails) + collections.Counter(dropped) + collections.Counter(helpers)
assert kept == collections.Counter(body), 'lines lost or duplicated'
open('bw-src/bw_pages.lua', 'w').write('\n'.join(out))
print('segments', len(segs), 'rows moved', count, 'failure lines', len(fails), 'dropped (headings / page shells)', len([d for d in dropped if d.strip()]))
