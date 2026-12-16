#!/usr/bin/env python3
"""Fill in the safety lemmas of the procedures without symbolic loops.

Usage:  simple.py <set> [<lemma>...]

For a procedure of the safety model whose loops all have constant bounds and
whose calls are not under a conditional, the contract follows by unrolling
every loop and discharging every call by the lemma of the callee, from the
last call to the first:

  hint +safety.
  rewrite /<f>_spec.
  proc.
  do <K>!(unroll for ^while).
  wp.
  ecall (<g>_proof <the arguments of the call>).
  ...
  by auto.

The ByteArrayInit hints then close the goal: the witnesses are closed
terms. K, the number of unrollings, counts every loop as many times as it
is copied by the unrolling of the loops around it.

Only lemmas whose body is still `admit.` are replaced, and only those named
(all the admitted ones if none are named); the others, and the procedures the
script does not handle, are listed. A generated proof can still fail (e.g.
when a callee's precondition needs a fact about values): check the file."""

import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent

LEMMA = re.compile(r"^lemma (\w+)_proof\b(?:(?!\nproof\.\n).)*\nproof\.\nadmit\.\nqed\.\n", re.M | re.S)


def proc_body(model, name):
    m = re.search(r"^  proc " + re.escape(name) + r" \(.*?\{\n(.*?)^  \}\n", model, re.M | re.S)
    return m.group(1) if m else None


def statements(body):
    """the body as a tree: ('while', cond, init, [stmts]), ('if', [stmts],
    [stmts]), ('call', callee, args) or ('stmt', text)"""
    stack = [[]]
    kinds = []
    assigned = {}
    for m in re.finditer(r"while \((?:[^{}])*?\) \{|if \((?:[^{}])*?\) \{|\} else \{|\}|"
                         r"<@\s+(\w+)\s*\(((?:[^()]|\((?:[^()]|\([^()]*\))*\))*)\);|(\w+) <- (-?\d+);",
                         body, re.S):
        t = m.group(0)
        if t.startswith("while"):
            c = re.fullmatch(r"while \(\((\w+) < (-?\d+)\)\) \{", " ".join(t.split()))
            var, bound = (c.group(1), c.group(2)) if c else ("?", "?")
            start = assigned.get(var)
            kinds.append(("while", var, start, bound))
            stack.append([])
        elif t.startswith("if"):
            kinds.append(("if",))
            stack.append([])
        elif t.startswith("} else"):
            kinds[-1] = kinds[-1] + (stack.pop(),)
            stack.append([])
        elif t == "}":
            inner = stack.pop()
            k = kinds.pop()
            if k[0] == "while":
                stack[-1].append(("while", k[1], k[2], k[3], inner))
            else:
                then = k[1] if len(k) > 1 else inner
                els = inner if len(k) > 1 else []
                stack[-1].append(("if", then, els))
        elif t.startswith("<@"):
            stack[-1].append(("call", m.group(1), call_args(m.group(2))))
        else:
            assigned[m.group(3)] = int(m.group(4))
    return stack[0]


def call_args(text):
    """the arguments of a call, as the arguments of its lemma: separated by
    spaces, a compound one in parentheses"""
    args, depth, cur = [], 0, ""
    for c in " ".join(text.split()):
        if c == "," and depth == 0:
            args.append(cur.strip())
            cur = ""
            continue
        depth += (c == "(") - (c == ")")
        cur += c
    args.append(cur.strip())
    args = [a for a in args if a]
    return " ".join(a if re.fullmatch(r"[\w.`]+", a) or wrapped(a) else f"({a})" for a in args)


def wrapped(a):
    """a is one parenthesised expression"""
    if not a.startswith("("):
        return False
    depth = 0
    for i, c in enumerate(a):
        depth += (c == "(") - (c == ")")
        if depth == 0:
            return i == len(a) - 1
    return False


class Unsupported(Exception):
    pass


def plan(stmts):
    """(number of unrollings, calls in order after unrolling)"""
    k, calls = 0, []
    for s in stmts:
        if s[0] == "call":
            calls.append((s[1], s[2]))
        elif s[0] == "if":
            if plan(s[1])[1] or plan(s[2])[1]:
                raise Unsupported("call under a conditional")
            k += plan(s[1])[0] + plan(s[2])[0]
        elif s[0] == "while":
            _, var, start, bound, inner = s
            if start is None or bound == "?":
                raise Unsupported(f"loop on {var} without constant bounds")
            n = max(0, int(bound) - start)
            ik, icalls = plan(inner)
            k += 1 + n * ik
            calls += icalls * n
    return k, calls


def proof(name, body):
    k, calls = plan(statements(body))
    out = ["hint +safety.", f"rewrite /{name}_spec.", "proc."]
    if k == 1:
        out.append("unroll for ^while.")
    elif k > 1:
        out.append(f"do {k}!(unroll for ^while).")
    for callee, args in reversed(calls):
        out.append("wp.")
        out.append(f"ecall ({callee}_proof {args})." if args else f"ecall ({callee}_proof).")
    out.append("by auto.")
    return "\n".join(out) + "\n"


def main(argv):
    if not argv:
        sys.exit(__doc__)
    s, only = argv[0], set(argv[1:])
    model = (HERE / s / f"Jslhdsa{s}_safety.ec").read_text()
    target = HERE / s / f"safety{s}.ec"
    text = target.read_text()
    done, skipped = [], []

    def repl(m):
        name = m.group(1)
        if only and name not in only:
            return m.group(0)
        body = proc_body(model, name)
        try:
            if body is None:
                raise Unsupported("no procedure")
            p = proof(name, body)
        except Unsupported as e:
            skipped.append(f"{name}: {e}")
            return m.group(0)
        done.append(name)
        head = m.group(0)[: m.group(0).index("proof.\n") + len("proof.\n")]
        return head + p + "qed.\n"

    target.write_text(LEMMA.sub(repl, text))
    print(f"{target.relative_to(HERE)}: {len(done)} filled in")
    for n in done:
        print("  +", n)
    for n in skipped:
        print("  -", n)


if __name__ == "__main__":
    main(sys.argv[1:])
