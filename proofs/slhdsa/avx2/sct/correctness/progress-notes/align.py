import re, sys
MAXCODE = 72
def split(line):
    # return (code, comment) if the line ends in one balanced trailing comment, else None
    if not line.rstrip().endswith("*)"): return None
    i = line.rfind("(*")
    while i > 0:
        code, com = line[:i], line[i:].rstrip()
        if com.count("(*") == com.count("*)") and code.strip() and code.count("(*") == code.count("*)"):
            return code.rstrip(), com
        i = line.rfind("(*", 0, i)
    return None
def align_block(lines):
    parts = [split(l) for l in lines]
    w = max((len(p[0]) for p in parts if p and len(p[0]) <= MAXCODE), default=0)
    out = []
    for l, p in zip(lines, parts):
        if p is None: out.append(l.rstrip())
        elif len(p[0]) > MAXCODE: out.append(p[0] + " " + p[1])
        else: out.append(p[0].ljust(w) + " " + p[1])
    return out
def process(text):
    lines = text.split("\n"); out = []; inproof = False; block = []
    def flush():
        out.extend(align_block(block)); block.clear()
    for l in lines:
        s = l.strip()
        if not inproof:
            out.append(l)
            if s == "proof.": inproof = True
            continue
        if s.startswith("qed."):
            flush(); out.append(l); inproof = False; continue
        if s == "" or s.startswith("(*") or (("(*" in l) and l.count("(*") != l.count("*)")) or (l.count("*)") > l.count("(*")):
            flush(); out.append(l); continue
        block.append(l)
    flush()
    return "\n".join(out)
for f in sys.argv[1:]:
    t = open(f).read(); n = process(t)
    if n != t: open(f, "w").write(n); print("changed", f)
