# Compares CatVape's option list (cvwork/mods.json) with the rows on our pages. Writes bw-src/PARITY_GAPS.md.
import json, re, sys
mods = json.load(open('/home/claude/cvwork/mods.json'))
src = open('bw-src/bw_modules.lua').read()
pages = open('bw-src/bw_pages.lua').read().split('\n')
features = re.findall(r'feature\("(Bw\w+)",\s*"([^"]+)"', src)
keyOf = {name: key for key, name in features}
featureKeys = set(keyOf.values())
def norm(t): return re.sub(r'[^a-z0-9]', '', (t or '').lower())
# rows per feature: from its toggle row to the next row that toggles another feature
rows, current = {}, None
for line in pages:
    m = re.search(r'(?:toggle|UI\.toggle)\(page, "([^"]*)", "(Bw\w+)"', line)
    if m and m.group(2) in featureKeys:
        current = m.group(2); rows.setdefault(current, [])
        continue
    if re.search(r'makePage\(', line): current = None
    if current:
        lab = re.search(r'\(page, "([^"]+)"', line)
        if lab: rows[current].append(lab.group(1))
ALIAS = {'cps':'clicks', 'fov':'fieldofview'}
def matches(opt, labels):
    o = norm(opt)
    if not o: return True
    for lab in labels:
        l = norm(lab)
        if o in l or l in o: return True
        ow, lw = set(re.findall(r'[a-z0-9]+', opt.lower())), set(re.findall(r'[a-z0-9]+', lab.lower()))
        if ow and len(ow & lw) >= max(1, len(ow) - (1 if len(ow) > 2 else 0)): return True
    return False
out, total, missingTotal, perFeature = [], 0, 0, []
seen = set()
for mod in mods:
    name = mod['name']
    if name not in keyOf or '/lobby/' in mod['path'] and name in seen: continue
    if '/AutoKit/' in mod['path']: continue
    seen.add(name)
    key = keyOf[name]
    labels = rows.get(key)
    opts = [o for o in mod['opts'] if o.get('name')]
    if name == 'AutoMatchDodge' and '/lobby/' in mod['path']: continue
    missing = []
    for o in opts:
        total += 1
        if labels is None or not matches(o['name'], labels):
            missing.append(o)
    targets = [o for o in mod['opts'] if o.get('kind') == 'Targets']
    if labels is None:
        out.append(f'## {name} (`{key}`): NOT ON ANY PAGE ({len(opts)} options)')
    if missing:
        missingTotal += len(missing)
        perFeature.append((len(missing), name))
        out.append(f'## {name} (`{key}`): {len(missing)} of {len(opts)} options not found')
        for o in missing:
            extra = ', '.join(f'{k}={v}' for k, v in o.items() if k in ('Default','DefaultMin','DefaultMax','Min','Max','List') )
            tip = (o.get('Tooltip') or '').replace('\n', ' ')[:110]
            out.append(f'- [{o["kind"]}] **{o["name"]}** {extra}' + (f' — {tip}' if tip else ''))
        if targets: out.append(f'- (has a Targets picker: {", ".join(k+"="+v for k,v in targets[0].items() if k not in ("kind","name"))})')
        out.append('')
perFeature.sort(reverse=True)
head = [f'# Parity gaps: CatVape options not found on our pages', '', f'Automatic, name-based (a renamed row can show up here wrongly). {missingTotal} of {total} options not found, in {len(perFeature)} features.', '', 'Most missing first: ' + ', '.join(f'{n} ({c})' for c, n in perFeature), '']
open('bw-src/PARITY_GAPS.md', 'w').write('\n'.join(head + out))
print(head[2]); print(head[4][:1500])
