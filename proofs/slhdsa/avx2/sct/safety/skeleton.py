#!/usr/bin/env python3
"""Write the skeleton of the safety proof of an SLH-DSA parameter set.

Usage:  skeleton.py <set>... [--stdout]

For the extracted safety model <set>/Jslhdsa<set>_safety.ec (make
extract-safety), writes <set>/safety<set>.ec: the requires and clones of
the byte-array theories the model uses, then one lemma `<f>_proof` per
procedure, stating its contract `<f>_spec` (the #[safety] annotation of
the source, or the default contract), in the order of the model (callees
first), each admitted. The lemmas are grouped by the source file of the
procedure.

An existing safety<set>.ec is never overwritten (--stdout prints the
skeleton instead, e.g. to compare the statements after a change of the
contracts)."""

import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
REPO = HERE.parents[4]
SRC = REPO / "src"

FNRE = re.compile(r"^[ \t]*(?:(?:export|inline)[ \t]+)?fn[ \t]+(\w+)\s*\(", re.M)
REQRE = re.compile(r'^\s*(?:from\s+(\w+)\s+)?require\s+((?:"[^"]+"\s*)+)', re.M)
NAMESPACES = {"Common": SRC / "slhdsa/avx2/sct/common", "Keccak": SRC / "fips202"}


TOKRE = re.compile(r'namespace\s+(\w+)\s*\{|(?:from\s+(\w+)\s+)?require\s+((?:"[^"]+"\s*)+)'
                   r'|\bfn\s+(\w+)\s*\(|[{}]')


def functions(path, ns, seen, defs):
    """record in defs, for every function of path and of the files it
    includes, (innermost namespace or None, name) -> path"""
    if (path, ns) in seen:
        return
    seen.add((path, ns))
    text = path.read_text()
    text = re.sub(r"/\*.*?\*/", "", text, flags=re.S)
    text = re.sub(r"//[^\n]*", "", text)
    stack = []       # one entry per open brace: its namespace, or None
    for m in TOKRE.finditer(text):
        inner = next((n for n in reversed(stack) if n), ns)
        if m.group(1):
            stack.append(m.group(1))
        elif m.group(3):
            base = NAMESPACES[m.group(2)] if m.group(2) else path.parent
            for name in re.findall(r'"([^"]+)"', m.group(3)):
                functions((base / name).resolve(), inner, seen, defs)
        elif m.group(4):
            defs.setdefault((inner, m.group(4)), path)
        elif m.group(0) == "{":
            stack.append(None)
        elif stack:
            stack.pop()


def source_files(s):
    """the source file (relative to src/) of every function of the
    parameter set s, by (namespace, name), from its slhdsa.jazz"""
    defs = {}
    functions((SRC / "slhdsa/avx2/sct" / s / "slhdsa.jazz").resolve(), None, set(), defs)
    root = SRC.resolve()
    return {k: v.relative_to(root).as_posix() for k, v in defs.items()}


def source_of(name, files):
    """the source file of a procedure of the model: jasmin2ec lowers the
    first letter, prefixes the namespace (ns__f) and the array size of a
    generic function (aN____f)"""
    spaces = {ns for ns, _ in files if ns}
    cands = []
    for i in [m.start() for m in re.finditer("__", name)]:
        ns, fn = name[:i], name[i + 2:]
        if ns in spaces:
            cands += [(ns, fn)]
    tail = name.rsplit("____", 1)[-1]
    for fn in [name, name[:1].upper() + name[1:], "__" + tail, tail]:
        cands += [(ns, fn) for ns in [None] + sorted(spaces)]
    for c in cands:
        if c in files:
            return files[c] + (f" (namespace {c[0]})" if c[0] else "")
    return "?"


def skeleton(s, files):
    model = (HERE / s / f"Jslhdsa{s}_safety.ec").read_text()
    theories = []
    for m in re.finditer(r"^require import\s+(.*?)\.\s*$", model, re.S | re.M):
        theories += [t for t in m.group(1).split() if re.fullmatch(r"S?BArray[\d_]+", t)]
    barrays = sorted({t for t in theories if t.startswith("BArray")}, key=lambda t: int(t[6:]))
    sbarrays = sorted({t for t in theories if t.startswith("SBArray")},
                      key=lambda t: tuple(int(x) for x in t[7:].split("_")))
    specs = re.findall(r"^op (\w+)_spec\b([^=]*)=", model, re.M)

    out = []
    out.append(f"""(* Safety of the SLH-DSA-{s.upper()} AVX2 implementation: every procedure of
   the safety model meets its contract (`<f>_spec`), i.e. the trace of the
   safety checks of a run from initialised inputs is valid and the outputs
   are initialised. The contracts are the #[safety] annotations of the
   sources (src/slhdsa/avx2/sct), or the default one (every array argument
   and every returned array initialised).

   Skeleton (skeleton.py): the lemmas are stated, in the order of the model
   (callees first) and grouped by source file, and admitted. *)
require import AllCore IntDiv CoreMap List Distr.
from Jasmin require import JModel_x86 Jcheck JSafety.
from JazzEC require import Jslhdsa{s}_safety.
require import ByteArrayInit SlhdsaSafetyLib.
""")
    out.append(wrap("from JazzEC require import", barrays))
    if sbarrays:
        out.append(wrap("from JazzEC require import", sbarrays))
    for b in barrays:
        out.append(f"clone ByteArrayInit as BI{b[6:]} with theory A <- {b}.")
    for b in sbarrays:
        out.append(f"clone SubByteArrayInit as SBI{b[7:]} with theory SB <- {b}.")
    section = None
    for name, args in specs:
        src = source_of(name, files)
        if src != section:
            section = src
            out.append("")
            out.append(f"(* ---- {src} ---- *)")
        args = " ".join(args.split())
        stmt = f"lemma {name}_proof {args} :" if args else f"lemma {name}_proof :"
        out.append("")
        out.append(stmt)
        out.append(f"  {name}_spec{(' ' + args) if args else ''}.")
        out.append("proof.")
        out.append("admit.")
        out.append("qed.")
    return "\n".join(out) + "\n", len(specs)


def wrap(head, words, width=90):
    lines = []
    line = head
    for w in words:
        if len(line) + 1 + len(w) > width:
            lines.append(line)
            line = " "
        line += " " + w
    lines.append(line + ".")
    return "\n".join(lines)


def main(argv):
    stdout = "--stdout" in argv
    sets = [a for a in argv if not a.startswith("--")]
    if not sets:
        sys.exit(__doc__)
    for s in sets:
        text, n = skeleton(s, source_files(s))
        if stdout:
            sys.stdout.write(text)
            continue
        target = HERE / s / f"safety{s}.ec"
        if target.exists():
            sys.exit(f"{target} exists: not overwritten (use --stdout)")
        target.write_text(text)
        print(f"{target.relative_to(REPO)}: {n} lemmas")


if __name__ == "__main__":
    main(sys.argv[1:])
