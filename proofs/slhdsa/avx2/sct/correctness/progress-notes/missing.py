import re, sys, glob
src = open(sys.argv[1]).read()
procs = {m.group(1): m.group(2) for m in re.finditer(r"\n  proc (\w+) \((.*?)\n  }(?=\n)", src, re.S)}
have = set()
for f in glob.glob("*T.ec"):
    t = open(f).read()
    for m in re.finditer(r"lemma \w+[^:]*:\s*(?:islossless M\.(\w+)|phoare\s*\[\s*M\.(\w+))", t):
        have.add(m.group(1) or m.group(2))
    for m in re.finditer(r"lemma \w+ *:\s*islossless\s+(?:\w+\.)*(\w+)\.", t):
        have.add(m.group(1))
calls = lambda b: re.findall(r"<@\s+(\w+)", b)
seen, order = set(), []
def go(p):
    if p in seen: return
    seen.add(p)
    if p in have and p not in sys.argv[2:]: return
    for c in calls(procs[p]): go(c)
    loops = re.findall(r"while \(\((.*?)\)\) \{", procs[p])
    ifs = len(re.findall(r"\n\s*if \(", procs[p]))
    order.append((p, loops, ifs))
for r in sys.argv[2:]: go(r)
for p, l, i in order: print(p, "| LOOPS:", " ; ".join(l), "| IFS:", i)
