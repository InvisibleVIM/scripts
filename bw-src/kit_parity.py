# Compares each CatVape kit's own options (cvwork/kits/<Name>.lua) with our Kits page rows and defaults.
# Writes bw-src/KIT_PARITY.md. Run from the repo root.
import re, os, ast, sys, json
KITS = '/home/claude/cvwork/kits'
src = open('bw-src/bw_modules.lua').read()
pages = open('bw-src/bw_pages.lua').read().split('\n')
build = open('bw-src/build_bw.py').read()
i = build.index('DEFAULTS={'); j = build.index('\nrow=', i)
DEFAULTS = ast.literal_eval(build[i + len('DEFAULTS='):j].strip())
features = dict((name, key) for key, name in re.findall(r'(?:feature|abilityKit)\("(Bw\w+)",\s*"([^"]+)"', src))
ALIAS = {'Davey': 'BwAutoDavey', 'Fisherman': 'BwAutoFish'}
def norm(t): return re.sub(r'[^a-z0-9]', '', (t or '').lower())
def balanced(s, start):
    depth = 0
    for k in range(start, len(s)):
        if s[k] == '{': depth += 1
        elif s[k] == '}':
            depth -= 1
            if depth == 0: return s[start:k + 1]
    return s[start:]
def field(body, name):
    m = re.search(r'\b' + name + r'\s*=\s*(-?[\d.]+(?:e-?\d+)?|true|false|\'[^\']*\'|"[^"]*"|\w+)', body)
    return m.group(1).strip('\'"') if m else None
def cat_options(name):
    s = open(os.path.join(KITS, name + '.lua')).read()
    m = re.search(r"local\s+(\w+)\s*=\s*(\w+)\(?\s*'" + name + "'", s)
    if not m: return None
    handle = m.group(1)
    end = s.find('end end)if c', m.end())
    block = s[m.start():end if end > 0 else len(s)]
    out = []
    for o in re.finditer(r'\b' + handle + r'\s*:\s*Create(\w+)\s*\{', block):
        body = balanced(block, o.end() - 1)
        nm = re.search(r"Name\s*=\s*(?:'([^']*)'|\"([^\"]*)\"|\[\[(.*?)\]\]|`([^`]*)`)", body, re.S)
        label = next((g for g in (nm.groups() if nm else []) if g is not None), '?')
        lst = re.search(r'List\s*=\s*\{([^}]*)\}', body)
        out.append({'kind': o.group(1), 'name': label, 'min': field(body, 'Min'), 'max': field(body, 'Max'), 'default': field(body, 'Default'),
                    'list': [x.strip().strip('\'"') for x in lst.group(1).split(',')] if lst else None,
                    'targets': False})
    uses_targets = '.Options.Targets' in block
    return out, uses_targets
def my_rows(key):
    rows = []
    for line in pages:
        m = re.search(r'(toggle|UI\.slider|UI\.segmented|textField|playerPicker|legitButton|UI\.button|UI\.cycler)\(page, "([^"]*)", "?(' + key + r'\w*)"?(.*)', line)
        if m:
            kind, label, k, rest = m.groups()
            nums = re.match(r',\s*(-?[\d.]+),\s*(-?[\d.]+)', rest) if kind == 'UI.slider' else None
            lst = re.search(r'\{([^}]*)\}', rest) if kind == 'UI.segmented' else None
            rows.append({'kind': kind, 'label': label, 'key': k, 'min': nums.group(1) if nums else None, 'max': nums.group(2) if nums else None,
                         'list': [x.strip().strip('"') for x in lst.group(1).split(',')] if lst else None})
    return rows
def same(a, b):
    try: return abs(float(a) - float(b)) < 1e-9
    except Exception: return str(a) == str(b)
report, total, fixes = [], 0, []
for f in sorted(os.listdir(KITS)):
    name = f[:-4]
    key = ALIAS.get(name) or features.get(name) or features.get({'ShielderUlt': 'ShielderUlt'}.get(name, name))
    got = cat_options(name)
    if not key: report.append((name, ['NO FEATURE KEY'])); continue
    if got is None: report.append((name, ['could not find the kit block'])); continue
    opts, uses_targets = got
    rows = my_rows({'BwKitBeekeeper': 'BwKitBee', 'BwKitGingerbread': 'BwKitGinger', 'BwKitNecromancer': 'BwKitNecro'}.get(key, key))
    lines = []
    for o in opts:
        n = norm(o['name'])
        match = None
        for r in rows:
            lab = norm(r['label'].split(': ', 1)[-1])
            if lab == n or norm(r['label']) == n or (r['key'] != key and lab.endswith(n) and len(n) > 3):
                match = r; break
        if not match:
            lines.append("missing: %s '%s'%s" % (o['kind'], o['name'], (' [%s..%s default %s]' % (o['min'], o['max'], o['default'])) if o['kind'] == 'Slider' else (' default ' + str(o['default']) if o['default'] else '') + (' list ' + '/'.join(o['list']) if o['list'] else '')))
            continue
        mine = DEFAULTS.get(match['key'])
        if o['kind'] == 'Slider':
            if not (same(o['min'], match['min']) and same(o['max'], match['max'])):
                lines.append("range: '%s' cat %s..%s mine %s..%s (%s)" % (o['name'], o['min'], o['max'], match['min'], match['max'], match['key']))
            if o['default'] is not None and re.match(r'-?[\d.]', o['default']) and not same(o['default'], mine):
                lines.append("default: '%s' cat %s mine %s (%s)" % (o['name'], o['default'], mine, match['key']))
                fixes.append((match['key'], float(o['default'])))
        elif o['kind'] == 'Toggle':
            want = o['default'] == 'true'
            if isinstance(mine, bool) and mine != want:
                lines.append("default: '%s' cat %s mine %s (%s)" % (o['name'], want, mine, match['key']))
                fixes.append((match['key'], want))
        elif o['kind'] == 'Dropdown' and o['list'] and match['list']:
            if [norm(x) for x in o['list']] != [norm(x) for x in match['list']]:
                lines.append("list: '%s' cat %s mine %s (%s)" % (o['name'], '/'.join(o['list']), '/'.join(match['list']), match['key']))
            if o['default'] and o['default'] not in ('cv', 'cI', 'cG') and isinstance(mine, str) and norm(mine) != norm(o['default']) and len(o['default']) > 2:
                lines.append("default: '%s' cat %s mine %s (%s)" % (o['name'], o['default'], mine, match['key']))
    if uses_targets:
        lines.append('uses Options.Targets (Players / NPCs / Invisible / Walls / Priority)')
    total += len([l for l in lines if not l.startswith('uses')])
    if lines: report.append((name + ' (' + key + ', %d cat options, %d rows)' % (len(opts), len(rows)), lines))
with open('bw-src/KIT_PARITY.md', 'w') as out:
    out.write('# Kit option parity (CatVape kit options vs our Kits page)\n\n%d differences in %d kits.\n' % (total, len([r for r in report if any(not l.startswith("uses") for l in r[1])])))
    for name, lines in report:
        out.write('\n## ' + name + '\n' + ''.join('- ' + l + '\n' for l in lines))
json.dump(fixes, open('/tmp/kit_default_fixes.json', 'w'))
print(total, 'differences;', len(fixes), 'default fixes;', sum(1 for r in report if any(l.startswith('uses') for l in r[1])), 'kits use Options.Targets')
