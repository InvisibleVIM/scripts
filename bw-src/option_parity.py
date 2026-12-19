# Non-kit features: CatVape option ranges / defaults / lists (cvwork/mods.json) against our pages and DEFAULTS.
# Writes bw-src/OPTION_PARITY.md and /tmp/option_fixes.json. Run from the repo root.
import json, re, ast, os
mods = json.load(open('/home/claude/cvwork/mods.json'))
src = open('bw-src/bw_modules.lua').read()
pages = open('bw-src/bw_pages.lua').read().split('\n')
build = open('bw-src/build_bw.py').read()
i = build.index('DEFAULTS={'); j = build.index('\nrow=', i)
DEFAULTS = ast.literal_eval(build[i + 9:j].strip())
features = re.findall(r'feature\("(Bw\w+)",\s*"([^"]+)"', src)
keyOf = {name: key for key, name in features}
featureKeys = set(keyOf.values())
def norm(t): return re.sub(r'[^a-z0-9]', '', (t or '').lower())
rows, current = {}, None
for n, line in enumerate(pages):
    m = re.search(r'(?:toggle|UI\.toggle)\(page, "([^"]*)", "(Bw\w+)"', line)
    if m and m.group(2) in featureKeys:
        current = m.group(2); rows.setdefault(current, []); continue
    if re.search(r'makePage\(', line): current = None
    if not current: continue
    m = re.search(r'(toggle|UI\.slider|UI\.segmented|textField|UI\.cycler|targetRows)\(page, "([^"]*)"(?:, "(Bw\w+)")?(.*)', line)
    if not m: continue
    kind, label, key, rest = m.groups()
    nums = re.match(r',\s*(-?[\d.]+),\s*(-?[\d.]+)', rest or '') if kind == 'UI.slider' else None
    lst = re.search(r'\{([^}]*)\}', rest or '') if kind == 'UI.segmented' else None
    rows[current].append({'kind': kind, 'label': label, 'key': key, 'line': n, 'min': nums.group(1) if nums else None, 'max': nums.group(2) if nums else None,
                          'list': [x.strip().strip('"') for x in lst.group(1).split(',')] if lst else None})
def same(a, b):
    try: return abs(float(a) - float(b)) < 1e-9
    except Exception: return str(a) == str(b)
def find(opt, rs):
    o = norm(opt)
    for r in rs:
        if norm(r['label']) == o: return r
    for r in rs:
        l = norm(r['label'])
        if len(o) > 4 and (l.endswith(o) or l.startswith(o)): return r
    ow = set(re.findall(r'[a-z0-9]+', opt.lower()))
    best, score = None, 0
    for r in rs:
        lw = set(re.findall(r'[a-z0-9]+', r['label'].lower()))
        common = len(ow & lw)
        if ow and common >= max(1, len(ow) - (1 if len(ow) > 2 else 0)) and common / max(len(lw), 1) > score:
            best, score = r, common / max(len(lw), 1)
    return best
unmatched = []
report, fixes, counts, seen, targets = [], [], {'range': 0, 'default': 0, 'list': 0, 'unmatched': 0}, set(), []
for mod in mods:
    name = mod['name']
    if name not in keyOf or '/AutoKit/' in mod['path'] or name in seen: continue
    seen.add(name)
    key = keyOf[name]; rs = rows.get(key, [])
    lines = []
    chunk = '/home/claude/cvwork/chunks/' + mod['path'].replace('/', '__') + '.lua'
    if os.path.exists(chunk):
        t = re.search(r'CreateTargets\s*\{([^}]*)\}', open(chunk).read())
        if t:
            has = any(r['kind'] == 'targetRows' for r in rs)
            targets.append((name, key, t.group(1).replace('\n', ' ').strip(), has))
            if not has: lines.append('targets: CreateTargets{%s} - no Targets block on our page' % t.group(1).replace('\n', ' ').strip())
    for o in mod['opts']:
        if not o.get('name'): continue
        r = find(o['name'], rs)
        if not r:
            counts['unmatched'] += 1; unmatched.append(name + ': ' + o['kind'] + ' ' + o['name']); continue
        mine = DEFAULTS.get(r['key']) if r['key'] else None
        d = o.get('Default')
        if o['kind'] == 'Slider':
            if o.get('Min') is not None and r['min'] is not None and not (same(o.get('Min'), r['min']) and same(o.get('Max'), r['max'])):
                lines.append("range: '%s' cat %s..%s mine %s..%s (%s) L%d" % (o['name'], o.get('Min'), o.get('Max'), r['min'], r['max'], r['key'], r['line'] + 1)); counts['range'] += 1
                fixes.append(('range', r['key'], r['line'], o.get('Min'), o.get('Max')))
            if d is not None and re.match(r'^-?[\d.]+(e-?\d+)?$', d) and isinstance(mine, (int, float)) and not isinstance(mine, bool) and not same(d, mine):
                lines.append("default: '%s' cat %s mine %s (%s)" % (o['name'], d, mine, r['key'])); counts['default'] += 1
                fixes.append(('default', r['key'], mine, float(d)))
        elif o['kind'] == 'Toggle' and isinstance(mine, bool):
            want = d == 'true'
            if mine != want:
                lines.append("default: '%s' cat %s mine %s (%s)" % (o['name'], want, mine, r['key'])); counts['default'] += 1
                fixes.append(('default', r['key'], mine, want))
        elif o['kind'] == 'Dropdown':
            cat = [x.strip().strip('\'"') for x in (o.get('List') or '').strip('{}').split(',')] if (o.get('List') or '').startswith('{') else None
            if cat and r['list'] and [norm(x) for x in cat] != [norm(x) for x in r['list']]:
                lines.append("list: '%s' cat %s mine %s (%s) L%d" % (o['name'], '/'.join(cat), '/'.join(r['list']), r['key'], r['line'] + 1)); counts['list'] += 1
            if d and isinstance(mine, str) and re.match(r"^[A-Za-z][\w -]*$", d) and len(d) > 2 and norm(d) != norm(mine) and cat and d in cat:
                lines.append("default: '%s' cat %s mine %s (%s)" % (o['name'], d, mine, r['key'])); counts['default'] += 1
                fixes.append(('default', r['key'], mine, d))
    if lines: report.append((name + ' (' + key + ')', lines))
with open('bw-src/OPTION_PARITY.md', 'w') as out:
    out.write('# Option parity for the non-kit features\n\n%s\n\nModules with CreateTargets: %d, of which %d have our Targets block.\n' % (json.dumps(counts), len(targets), sum(1 for t in targets if t[3])))
    for name, lines in report:
        out.write('\n## ' + name + '\n' + ''.join('- ' + l + '\n' for l in lines))
json.dump(fixes, open('/tmp/option_fixes.json', 'w'))
json.dump(targets, open('/tmp/option_targets.json', 'w'))
open('/tmp/unmatched.txt','w').write('\n'.join(unmatched))
print(counts, 'modules', len(seen), 'with targets', len(targets))
