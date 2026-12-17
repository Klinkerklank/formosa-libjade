#!/usr/bin/env python3
"""Fill in the safety lemmas of the Keccak procedures of an SLH-DSA set.

Usage:  keccak.py <set>...

The Keccak procedures of the SLH-DSA safety model are those of the fips202
implementation, whose safety proofs are in ../../../../safety/fips202:

- a procedure of a fixed size has a lemma <f>_proof over
  Keccak1600_Jazz_safety.M, in one of the fips202 safety files;
- a procedure generic in the array size (the a_<SIZE>____<f> of the model,
  e.g. a_N____absorb_avx2) has a lemma in the abstract theory
  KeccakArrayAvx2Safety (Keccak1600_avx2_safety.ec), whose read and write
  helpers are in its clone RW of ReadWriteArraySafety: it is cloned once per
  size, as KA_<SIZE>.

Each lemma is transferred, as in the ML-KEM and ML-DSA safety proofs: the
procedure of the model is equivalent (sim) to the fips202 one, and the
fips202 lemma gives the contract (conseq).

In safety<set>.ec, the clones go before the first section, and only the
lemmas of Keccak procedures whose body is still `admit.` are replaced: a
lemma proved otherwise is left alone, so the script can be rerun."""

import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
FIPS202 = HERE.parents[3] / "safety" / "fips202"

FILES = ["common/Keccak1600_common_safety.ec", "ref/Keccakf1600_safety.ec",
         "ref/Keccak1600_safety.ec", "avx2/Keccak1600_avx2_safety.ec",
         "avx2x4/Keccakf1600x4_safety.ec"]
GENERIC = {"KeccakArrayAvx2Safety": "", "ReadWriteArraySafety": ".RW"}

LEMMA = re.compile(r"^lemma (\w+)_proof\b((?:(?!\nproof\.\n).)*?) :\n  (\w+)_spec\b(?:(?!\nproof\.\n).)*\nproof\.\nadmit\.\nqed\.\n",
                   re.M | re.S)


def fips202_lemmas():
    """name -> (theory of a fixed-size lemma, or the clone suffix of a
    generic one)"""
    fixed, generic = {}, {}
    for rel in FILES:
        theory = None
        for line in (FIPS202 / rel).read_text().splitlines():
            m = re.match(r"abstract theory (\w+)\.", line)
            if m:
                theory = m.group(1)
            if re.match(r"end \w+\.", line):
                theory = None
            m = re.match(r"lemma (\w+)_proof\b", line)
            if not m:
                continue
            if theory is None:
                fixed.setdefault(m.group(1), Path(rel).stem)
            elif theory in GENERIC:
                generic.setdefault(m.group(1), GENERIC[theory])
    return fixed, generic


def proof(model, name, args, fixed, generic):
    """the proof of <name>_proof, or None if name is no Keccak procedure"""
    m = re.fullmatch(r"(a_\w+?)____(\w+)", name)
    if m:
        clone, base = "KA" + m.group(1)[1:], "__" + m.group(2)
        if base not in generic:
            return None
        theory = clone + generic[base]
        lemma, other, spec = f"{theory}.{base}_proof", f"{theory}.MM.{base}", f"{theory}.{base}_spec"
    else:
        if name not in fixed:
            return None
        lemma = f"{fixed[name]}.{name}_proof"
        other, spec = f"Keccak1600_Jazz_safety.M.{name}", f"Keccak1600_Jazz_safety.{name}_spec"
    return (f"have h := {lemma}{args}.\n"
            f"have e : equiv [{model}.M.{name} ~ {other} :\n"
            f"  ={{arg, Glob.mem, Glob.mem_v}} ==> ={{res}}] by sim.\n"
            f"rewrite /{name}_spec.\n"
            f"rewrite /{spec} in h.\n"
            f"by conseq e h => /> /#.\n")


def clones(model_text):
    """the clones KA_<SIZE> of KeccakArrayAvx2Safety, one per size prefix"""
    out = []
    for m in re.finditer(r"proc (a_\w+?)____absorb_avx2 \(.*?buf:(BArray\d+)\.t", model_text, re.S):
        prefix, barray = m.group(1), m.group(2)
        out.append(f"clone Keccak1600_avx2_safety.KeccakArrayAvx2Safety as KA{prefix[1:]}\n"
                   f"  with op _ASIZE <- {barray[6:]}, theory A <- {barray}\n"
                   f"  proof _ASIZE_ge0 by done, _ASIZE_u64 by done.")
    return out


def fill(s):
    model = f"Jslhdsa{s}_safety"
    model_text = (HERE / s / f"{model}.ec").read_text()
    target = HERE / s / f"safety{s}.ec"
    text = target.read_text()
    fixed, generic = fips202_lemmas()

    header = "(* ---- the Keccak procedures, from the safety proofs of fips202 ---- *)"
    if header not in text:
        block = "\n".join([header,
                           "from JazzEC require Keccak1600_Jazz_safety.",
                           "require Keccak1600_common_safety Keccakf1600_safety Keccak1600_safety",
                           "  Keccak1600_avx2_safety Keccakf1600x4_safety."] + clones(model_text))
        i = text.index("\n(* ---- ")
        text = text[:i] + "\n\n" + block + text[i:]

    n = 0

    def repl(m):
        nonlocal n
        name, args = m.group(1), m.group(2)
        body = proof(model, name, args, fixed, generic)
        if body is None:
            return m.group(0)
        n += 1
        head = m.group(0)[: m.group(0).index("proof.\n") + len("proof.\n")]
        return head + body + "qed.\n"

    text = LEMMA.sub(repl, text)
    target.write_text(text)
    print(f"{target.relative_to(HERE)}: {n} Keccak lemmas filled in")


def main(argv):
    if not argv:
        sys.exit(__doc__)
    for s in argv:
        fill(s)


if __name__ == "__main__":
    main(sys.argv[1:])
