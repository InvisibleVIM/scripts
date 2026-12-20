# Writes the "when is this option row shown" table into bw_pages.lua from visibility_rules.json
# (module -> option -> list of conditions; {Name} stands for another option of the same module).
import json,re
R=json.load(open('/home/claude/scripts/bw-src/visibility_rules.json'))
def lua(expr):
    e=re.sub(r"\{([^}]+)\}",lambda m:'v(%s)'%json.dumps(m.group(1).lower()),expr)
    return e
lines=[]
for mod in sorted(R):
    rows=[]
    for opt in sorted(R[mod]):
        cond=max(R[mod][opt],key=len)
        rows.append('[%s] = function(v) return %s end'%(json.dumps(opt.lower()),lua(cond)))
    lines.append('\t\t\t[%s] = { %s },\n'%(json.dumps(mod),', '.join(rows)))
p='/home/claude/scripts/bw-src/bw_pages.lua'; s=open(p).read()
i=s.index('--@VIS_BEGIN@'); j=s.index('--@VIS_END@')
s=s[:i]+'--@VIS_BEGIN@\n'+''.join(lines)+'\t\t\t'+s[j:]
open(p,'w').write(s); print(len(lines),'modules')
