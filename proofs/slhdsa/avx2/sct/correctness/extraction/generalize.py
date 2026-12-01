#!/usr/bin/env python3
"""Turn the jasmin2ec models Slhdsa<set>.ec of one family of parameter sets
into one generic abstract theory, plus one instance file per parameter set
that realizes the generic module M by that set's extracted module, as
proofs/mldsa/avx2/sct/correctness/extraction/generalize.py does for ML-DSA.

A family is a group of parameter sets whose models have the same shape:
they differ only at integer leaves and at Array<N>/WArray<N> theory names.
The SHAKE sets are one family; the SHA2 sets are two: Sha2s (n = 16) and
Sha2l (n = 24 or 32, which also use SHA-512). For a family F this script
  1. tokenises the module bodies and collects the differing positions (the
     token counts must agree),
  2. maps every differing leaf to a role: a named quantity whose tuple of
     values over the sets matches the leaf's tuple,
  3. writes ../common/Layout<F>T.ec: over p, a parameter set of FIPS 205
     Table 2 (FIPS205_Params) that is one of the family's, the roles as
     operators, and one symbolic PolyArray/WArray clone per array role,
  4. writes ../common/Slhdsa<F>Constants.ec, the constant tables (the same
     in every model of the family), and ../common/Slhdsa<F>T.ec: the module
     body with the leaves replaced by the role names,
  5. writes ../common/Slhdsa<set>I.ec: a clone of Slhdsa<F>T that realizes
     p by the set's row of Table 2, the array theories by Array<N>/WArray<N>,
     and the module M by Slhdsa<set>.M.
EasyCrypt accepts `module M <= Slhdsa<set>.M` only if the generic body, with
the parameters of the set substituted, is convertible to the extracted body:
each instance file compiling is the statement that Slhdsa<F>T is that model.
"""

import os, re, sys

HERE = os.path.dirname(os.path.abspath(__file__))
SRC  = os.path.abspath(os.path.join(HERE, "..", "..", "..", "..", "..", "..", "src", "slhdsa", "avx2", "sct"))
OUT  = os.path.abspath(os.path.join(HERE, "..", "common"))

# family name -> (parameter sets, names of their rows in FIPS205_Params)
FAMILIES = {
    "Sha2s": ["sha2128s", "sha2128f"],
    "Sha2l": ["sha2192s", "sha2192f", "sha2256s", "sha2256f"],
    "Shake": ["shake128s", "shake128f", "shake192s", "shake192f", "shake256s", "shake256f"],
}

TOKRE = re.compile(r"[A-Za-z_][A-Za-z_0-9']*|\d+|\S")
ARRRE = re.compile(r"^(W?Array)(\d+)$")

def row(s):
    """the name of the Table 2 row of a set: shake128f -> slh_dsa_shake_128f"""
    mo = re.fullmatch(r"(sha2|shake)(\d+)([sf])", s)
    return "slh_dsa_%s_%s%s" % mo.groups()

# ---------------------------------------------------------------------------
# parameter values, per set, evaluated from the Jasmin parameter files
# ---------------------------------------------------------------------------
def jasmin_params(s):
    env = {}
    txt = re.sub(r"//.*", "", open(os.path.join(SRC, s, "parameters.jinc")).read())
    for name, expr in re.findall(r"param\s+int\s+(\w+)\s*=\s*([^;]+);", txt, re.S):
        env[name] = eval("(" + re.sub(r"/", "//", expr.strip()) + ")", {}, dict(env))
    return env

def cdiv(x, y): return (x + y - 1) // y

# ---------------------------------------------------------------------------
# the role table: (name, EasyCrypt definition over p and earlier roles,
# Jasmin name, value). The instance files need every definition to reduce
# to the literal of the model by conversion: arithmetic on integer literals
# and fields of a concrete record does, but 2 ^ e does not (it unfolds to
# iteri, which is axiomatised). Powers of two are written pow2 e, a lookup
# in a literal list, which reduces; Layout<F>T proves pow2 e = 2 ^ e.
# ---------------------------------------------------------------------------
ROLES = [
 # the fields of the Table 2 row
 ("spx_n",        "p.`n",   "SPX_N",       lambda q: q["SPX_N"]),
 ("spx_h",        "p.`h",   "SPX_H",       lambda q: q["SPX_H"]),
 ("spx_d",        "p.`d",   "SPX_D",       lambda q: q["SPX_D"]),
 ("spx_hp",       "p.`hp",  "SPX_H_PRIME", lambda q: q["SPX_H_PRIME"]),
 ("spx_a",        "p.`a",   "SPX_A",       lambda q: q["SPX_A"]),
 ("spx_k",        "p.`k",   "SPX_K",       lambda q: q["SPX_K"]),
 ("spx_m",        "p.`m",   "SPX_M",       lambda q: q["SPX_M"]),
 # WOTS+ (lg_w = 4 and len_2 = 3 for every set: Validate_Params)
 ("spx_len1",     "(8 * spx_n + 3) %/ 4", "SPX_LEN_1", lambda q: q["SPX_LEN_1"]),
 ("spx_len",      "spx_len1 + 3",         "SPX_LEN",   lambda q: q["SPX_LEN"]),
 ("wots_lanes",   "4 * ((spx_len + 3) %/ 4)", "WOTS_X4_LANES (len rounded up to 4 lanes)",
                                          lambda q: 4 * cdiv(q["SPX_LEN"], 4)),
 # the message digest
 ("md_len",       "(spx_k * spx_a + 7) %/ 8",         "SPX_MD_LEN",       lambda q: q["SPX_MD_LEN"]),
 ("idx_tree_len", "(spx_h - spx_hp + 7) %/ 8",        "SPX_IDX_TREE_LEN", lambda q: q["SPX_IDX_TREE_LEN"]),
 ("idx_leaf_len", "(spx_hp + 7) %/ 8",                "SPX_IDX_LEAF_LEN", lambda q: q["SPX_IDX_LEAF_LEN"]),
 # sizes in bytes
 ("pk_bytes",     "2 * spx_n",   "SPX_PKBYTES", lambda q: q["SPX_PKBYTES"]),
 ("seeds_bytes",  "3 * spx_n",   "3*SPX_N (SK.seed || SK.prf || PK.seed)", lambda q: 3 * q["SPX_N"]),
 ("sk_bytes",     "4 * spx_n",   "SPX_SKBYTES", lambda q: q["SPX_SKBYTES"]),
 ("lanes2_bytes", "8 * spx_n",   "8*SPX_N (four lanes of 2n bytes)", lambda q: 8 * q["SPX_N"]),
 ("wots_sig",     "spx_len * spx_n",            "WOTS_SIG", lambda q: q["WOTS_SIG"]),
 ("wots_lanes_bytes", "wots_lanes * spx_n",     "WOTS_X4_LANES*SPX_N", lambda q: 4 * cdiv(q["SPX_LEN"], 4) * q["SPX_N"]),
 ("wots_sig4",    "4 * wots_sig",               "4*SPX_LEN*SPX_N", lambda q: 4 * q["WOTS_SIG"]),
 ("xmss_sig",     "wots_sig + spx_hp * spx_n",  "XMSS_SIG", lambda q: q["XMSS_SIG"]),
 ("ht_sig",       "spx_d * xmss_sig",           "HT_SIG",   lambda q: q["HT_SIG"]),
 ("fors_sig",     "spx_k * (1 + spx_a) * spx_n", "FORS_SIG", lambda q: q["FORS_SIG"]),
 ("spx_sig",      "spx_n + fors_sig + ht_sig",  "SPX_SIG",  lambda q: q["SPX_SIG"]),
 ("fors_roots",   "spx_k * spx_n",              "SPX_K*SPX_N", lambda q: q["SPX_K"] * q["SPX_N"]),
 ("fors_kpad_bytes", "4 * ((spx_k + 3) %/ 4) * spx_n", "FORS_KPAD*SPX_N (k rounded up to 4 lanes)",
                                                lambda q: 4 * cdiv(q["SPX_K"], 4) * q["SPX_N"]),
 # powers of two (pow2: see emit_layout)
 ("spx_t",        "pow2 spx_a",                         "SPX_T", lambda q: q["SPX_T"]),
 ("xmss_tree_bytes", "(pow2 (spx_hp + 1) - 1) * spx_n", "XMSS_TREE_SIZE*SPX_N",
                                                lambda q: q["XMSS_TREE_SIZE"] * q["SPX_N"]),
 ("fors_tree_bytes", "(pow2 (spx_a + 1) - 1) * spx_n",  "FORS_TREE_SIZE*SPX_N",
                                                lambda q: q["FORS_TREE_SIZE"] * q["SPX_N"]),
 # the SHA2 sets only (these come after the roles above, so that the SHAKE
 # family keeps the roles it had)
 ("xmss_tree_size", "pow2 (spx_hp + 1) - 1", "XMSS_TREE_SIZE", lambda q: q["XMSS_TREE_SIZE"]),
 ("xmss_stack_bytes", "(spx_hp + 1) * spx_n", "(SPX_H_PRIME+1)*SPX_N (one node per level)",
                                                lambda q: (q["SPX_H_PRIME"] + 1) * q["SPX_N"]),
 ("adrsc_n",      "22 + spx_n",     "22+SPX_N (compressed ADRS || n bytes)",  lambda q: 22 + q["SPX_N"]),
 ("adrsc_2n",     "22 + 2 * spx_n", "22+2*SPX_N (compressed ADRS || 2n bytes)", lambda q: 22 + 2 * q["SPX_N"]),
 ("adrsc_wots",   "22 + wots_sig",  "22+SPX_LEN*SPX_N (compressed ADRS || WOTS+ pk)",
                                                lambda q: 22 + q["WOTS_SIG"]),
 ("adrsc_fors",   "22 + fors_roots", "22+SPX_K*SPX_N (compressed ADRS || FORS roots)",
                                                lambda q: 22 + q["SPX_K"] * q["SPX_N"]),
 ("wots_lanes8_bytes", "8 * ((spx_len + 7) %/ 8) * spx_n", "WOTS_X8_LANES*SPX_N (len rounded up to 8 lanes)",
                                                lambda q: 8 * cdiv(q["SPX_LEN"], 8) * q["SPX_N"]),
 ("fors_kpad8_bytes", "8 * ((spx_k + 7) %/ 8) * spx_n", "FORS_KPAD8*SPX_N (k rounded up to 8 lanes)",
                                                lambda q: 8 * cdiv(q["SPX_K"], 8) * q["SPX_N"]),
 ("wots_sig8",    "8 * wots_sig",   "8*SPX_LEN*SPX_N", lambda q: 8 * q["WOTS_SIG"]),
 ("hmac512_bytes", "128 + spx_n",   "SHA512_IN+SPX_N (HMAC-SHA-512 inner block || n bytes)",
                                                lambda q: 128 + q["SPX_N"]),
 ("mgf1_seed512", "2 * spx_n + 68", "2*SPX_N+SHA512_OUT+4 (MGF1 seed and counter)",
                                                lambda q: 2 * q["SPX_N"] + 68),
 ("mgf1_out256",  "32 * ((spx_m + 31) %/ 32)", "SPX_M rounded up to SHA256_OUT (MGF1 output)",
                                                lambda q: 32 * cdiv(q["SPX_M"], 32)),
]
ROLE = {r[0]: r for r in ROLES}

def deps(ecdef):
    """the roles a definition mentions"""
    return [d for d in re.findall(r"(?<![.\w`])[A-Za-z_]\w*", ecdef) if d in ROLE]

# ---------------------------------------------------------------------------
def header_abbrevs(head):
    """The global constants of a model: its text from the first `abbrev'."""
    i = head.find("abbrev ")
    return "" if i < 0 else head[i:]

def read_model(s):
    txt = open(os.path.join(HERE, "Slhdsa%s.ec" % s)).read()
    blank = re.sub(r"\(\*.*?\*\)", lambda mo: " " * len(mo.group(0)), txt, flags=re.S)
    i = blank.index("module M = {")
    toks = [(mo.group(0), mo.start() - i, mo.end() - i) for mo in TOKRE.finditer(blank, i)]
    return txt[:i], txt[i:], toks

def context(toks, i):
    for j in range(i, -1, -1):
        if toks[j][0] == "proc": return toks[j + 1][0]
    return "<module header>"

def arrkey(nm):
    mo = ARRRE.match(nm); return (mo.group(1), int(mo.group(2)))

def wrap_require(names, verb="require import"):
    line, lines = verb, []
    for nm in names:
        if len(line) + 1 + len(nm) > 78:
            lines.append(line); line = " " + nm
        else:
            line += " " + nm
    lines.append(line + ".")
    return "\n".join(lines) + "\n"

def align_proof_comments(text):
    """The comment layout of our proofs: in each proof (from `proof.` to
    `qed.`), every command keeps its comment on its own line, as one line,
    and all comments start one column after the longest command."""
    lines, out, i = text.split("\n"), [], 0
    while i < len(lines):
        out.append(lines[i])
        if lines[i].strip() != "proof.":
            i += 1; continue
        i += 1
        entries = []                      # [code, comment words or None]
        while i < len(lines) and lines[i].strip() != "qed.":
            line = lines[i]; i += 1
            k = line.find("(*")
            code, com = (line, None) if k < 0 else (line[:k].rstrip(), line[k:])
            while com is not None and "*)" not in com:   # a comment over several lines
                com += " " + lines[i].strip(); i += 1
            words = None if com is None else com.strip()[2:-2].split()
            if code.strip() == "" and words is not None and entries:
                prev = entries[-1]            # a comment alone under a command: join it
                prev[1] = (prev[1] or []) + words
            else:
                entries.append([code, words])
        width = max([len(c) for c, _ in entries if c.strip()] or [0])
        for code, words in entries:
            out.append(code if words is None else
                       code.ljust(width) + " (* " + " ".join(words) + " *)")
        if i < len(lines):
            out.append(lines[i]); i += 1
    return "\n".join(out)

def write(name, s):
    path = os.path.join(OUT, name)
    s = align_proof_comments(s)
    open(path, "w").write(s)
    print("wrote %s (%d bytes)" % (path, len(s)))

GEN = "(* GENERATED by proofs/slhdsa/avx2/sct/correctness/extraction/generalize.py -- do not edit. *)\n"

def generalize(fam, sets):
    par = {s: jasmin_params(s) for s in sets}
    role_tuple = lambda name: tuple(ROLE[name][3](par[s]) for s in sets)
    role_of_tuple, aliases = {}, {}
    for r in ROLES:
        t = role_tuple(r[0])
        aliases.setdefault(t, []).append(r[0])
        role_of_tuple.setdefault(t, r[0])
    aliases = {t: ns for t, ns in aliases.items() if len(ns) > 1}

    models = {s: read_model(s) for s in sets}
    head, body, toks = models[sets[0]]
    n = len(toks)
    for s in sets:
        if len(models[s][2]) != n:
            sys.exit("token count mismatch: %s has %d tokens, %s has %d"
                     % (s, len(models[s][2]), sets[0], n))

    abbrevs = header_abbrevs(head)
    for s in sets:
        if header_abbrevs(models[s][0]) != abbrevs:
            sys.exit("the global constants of Slhdsa%s differ from Slhdsa%s's" % (s, sets[0]))
    const_hdr = set(re.findall(r"\bW?Array\d+\b", abbrevs))

    pvars = set(re.findall(r"\b([a-zA-Z_][A-Za-z_0-9']*)\s*:", body))
    clash = sorted(r for r in ROLE if r in pvars)
    if clash:
        sys.exit("role names used as program variables: %s" % clash)

    subst, const_arr, sym_arr, used, errors = [], set(), {}, set(), []
    for i in range(n):
        vals = tuple(models[s][2][i][0] for s in sets)
        tok, b, e = toks[i]
        if len(set(vals)) == 1:
            if ARRRE.match(tok): const_arr.add(tok)
            continue
        if all(v.isdigit() for v in vals):
            kind, key = "int", tuple(int(v) for v in vals)
        else:
            mos = [ARRRE.match(v) for v in vals]
            if not all(mos) or len(set(mo.group(1) for mo in mos)) != 1:
                errors.append("unexplained difference in %s: %s" % (context(toks, i), vals))
                continue
            kind, key = mos[0].group(1), tuple(int(mo.group(2)) for mo in mos)
        role = role_of_tuple.get(key)
        if role is None:
            errors.append("no role for %s %s in %s" % (kind, key, context(toks, i)))
            continue
        used.add(role)
        if kind == "int":
            subst.append((b, e, role))
        else:
            sym_arr[(kind, role)] = {s: vals[j] for j, s in enumerate(sets)}
            subst.append((b, e, "%s_%s" % (kind, role)))
    if errors:
        for m in sorted(set(errors)): print("ERROR:", m, file=sys.stderr)
        sys.exit("%d unexplained leaves" % len(errors))

    needed = set(used)
    changed = True
    while changed:
        changed = False
        for name, ecdef, _, _ in ROLES:
            if name in needed:
                for dep in deps(ecdef):
                    if dep not in needed:
                        needed.add(dep); changed = True

    out, prev = [], 0
    for b, e, rep in subst:
        out.append(body[prev:b]); out.append(rep); prev = e
    out.append(body[prev:])
    generic_body = "".join(out)

    os.makedirs(OUT, exist_ok=True)
    arrays = sorted(sym_arr, key=lambda x: (x[1], x[0]))
    emit_layout(fam, sets, needed, arrays, role_tuple)
    emit_constants(fam, sets, abbrevs, const_hdr)
    emit_generic(fam, sets, generic_body, const_arr | const_hdr, arrays)
    for s in sets:
        emit_instance(fam, s, sym_arr, arrays)

    print("%s: roles (%d):" % (fam, len(needed)))
    for name, ecdef, jas, _ in ROLES:
        if name in needed:
            print("  %-16s = %-34s %s" % (name, ecdef, role_tuple(name)))
    print("symbolic array theories (%d)" % len(arrays))
    if aliases: print("alias classes:", aliases)

def role_comment(sets, needed, role_tuple):
    L = ["(* Vocabulary: every leaf of the models that varies with the\n",
         "   parameter set is one of these. Values for %s,\n" % ", ".join(sets),
         "   and the Jasmin parameter each one stands for:\n"]
    for name, ecdef, jas, _ in ROLES:
        if name in needed:
            L.append("     %-16s %s\n       %s\n" % (name, role_tuple(name), jas))
    L.append("*)\n")
    return "".join(L)

def emit_layout(fam, sets, needed, arrays, role_tuple):
    rows = [row(s) for s in sets]
    L = [GEN, "require import AllCore IntDiv List.\n",
         "require MinMaxSimplify.\n",
         "from Jasmin require import JUtils JArray JWord_array.\n",
         "require import FIPS205_Params.\n\n",
         role_comment(sets, needed, role_tuple), "\nabstract theory Layout%sT.\n\n" % fam,
         "(* the parameter set: a row of FIPS 205 Table 2 *)\n",
         "op p : params.\n\n",
         "axiom p_family :\n  " + " \\/\n  ".join("p = %s" % r for r in rows) + ".\n\n",
         "(* 2 ^ e for 0 <= e <= 16, as a lookup that reduces by conversion *)\n",
         "op pow2 (e : int) : int =\n  nth 0 [%s] e.\n\n" % "; ".join(str(1 << i) for i in range(17)),
         "(* pow2 is 2 ^ e on the range of its table. *)\n",
         "lemma pow2E (e : int) : 0 <= e <= 16 => pow2 e = 2 ^ e.\n",
         "proof.\n",
         "move=> he.                                        (* assume 0 <= e <= 16 *)\n",
         "have : e \\in iota_ 0 17 by rewrite mem_iota /#.  (* so e is one of 0 .. 16 *)\n",
         "by rewrite -iotaredE /= => [#|] ->.               (* for each value: look up and compute *)\n",
         "qed.\n\n",
         "(* the roles *)\n"]
    for name, ecdef, _, _ in ROLES:
        if name in needed:
            L.append("op %s : int = %s.\n" % (name, ecdef))
    L.append("\n")
    cases = "[" + "|[" * (len(rows) - 2) + "|" + "]" * (len(rows) - 1)
    for name, ecdef, _, _ in ROLES:
        if name not in needed: continue
        unfold = list(closure(name))
        if any("pow2" in ROLE[d][1] for d in unfold): unfold.append("pow2")
        L.append("(* %s is nonnegative, for every parameter set of the family. *)\n" % name)
        L.append("lemma ge0_%s : 0 <= %s.\nproof.\n" % (name, name))
        for d in unfold:
            what = "the table lookup" if d == "pow2" else (
                   "a field of p" if ROLE[d][1].startswith("p.`") else "its definition")
            L.append("rewrite /%s.  (* unfold %s to %s *)\n" % (d, d, what))
        L.append("case: p_family => %s ->.  (* one goal per parameter set *)\n" % cases)
        for s, r in zip(sets, rows):
            L.append("- by rewrite /%s /=; smt().  (* %s: compute *)\n" % (r, s))
        L.append("qed.\n")
    sized = {role for _, role in arrays}
    names = ["ge0_" + name for name, _, _, _ in ROLES if name in sized]
    lines, cur = [], "hint simplify"
    for i, nm in enumerate(names):
        item = " " + nm + ("," if i < len(names) - 1 else ".")
        if len(cur) + len(item) > 78:
            lines.append(cur); cur = " " * 13
        cur += item
    lines.append(cur)
    L.append("\n(* the array sizes are nonnegative: `max 0 size` simplifies\n"
             "   (MinMaxSimplify) *)\n")
    L.append("\n".join(lines) + "\n")
    L.append("\n(* the array theories whose size varies with the parameter set *)\n")
    for kind, role in arrays:
        base = "PolyArray" if kind == "Array" else "WArray"
        L.append("clone %s as %s_%s with op size <- %s.\n" % (base, kind, role, role))
    L.append("\nend Layout%sT.\n" % fam)
    write("Layout%sT.ec" % fam, "".join(L))

def closure(name):
    """a role and every role its definition depends on, each before the
    roles it mentions (the order in which to unfold them)"""
    post = []
    def visit(x):
        if x in post: return
        for d in deps(ROLE[x][1]): visit(d)
        post.append(x)
    visit(name)
    return post[::-1]

def emit_constants(fam, sets, abbrevs, const_hdr):
    L = [GEN,
         "(* The constant tables of the models Slhdsa{%s}.ec,\n" % ",".join(sets),
         "   the same for every parameter set of the family. *)\n",
         "require import AllCore IntDiv CoreMap List Distr.\n",
         "from Jasmin require import JModel_x86.\n\n"]
    if const_hdr:
        L.append(wrap_require(sorted(const_hdr, key=arrkey)))
    L.append("\n" + abbrevs)
    write("Slhdsa%sConstants.ec" % fam, "".join(L))

def emit_generic(fam, sets, body, const_arr, arrays):
    L = [GEN,
         "(* The generic form of the models Slhdsa{%s}.ec:\n" % ",".join(sets),
         "   one module M whose varying leaves are the operators of Layout%sT.\n" % fam,
         "   The instance files realize it by each model. *)\n",
         "require import AllCore IntDiv CoreMap List Distr.\n",
         "from Jasmin require import JModel_x86.\n\nimport SLH64.\n\n"]
    if const_arr:
        L.append(wrap_require(sorted(const_arr, key=arrkey)))
    L.append("require import Slhdsa%sConstants.\nrequire Layout%sT.\n\n" % (fam, fam) +
             "abstract theory Slhdsa%sT.\n\nclone include Layout%sT.Layout%sT.\n\n" % (fam, fam, fam))
    for kind, role in arrays:
        L.append("import %s_%s.\n" % (kind, role))
    L.append("\n" + body + "\nend Slhdsa%sT.\n" % fam)
    write("Slhdsa%sT.ec" % fam, "".join(L))

def emit_instance(fam, s, sym_arr, arrays):
    arrs = sorted(set(sym_arr[a][s] for a in arrays), key=arrkey)
    L = [GEN,
         "(* SLH-DSA-%s: the instance of Slhdsa%sT whose module M is the\n" % (s.upper(), fam),
         "   model Slhdsa%s.M. EasyCrypt accepts `module M <= Slhdsa%s.M' only\n" % (s, s),
         "   when the generic body, at these parameters, is convertible to the\n",
         "   extracted body. *)\n",
         "require import AllCore IntDiv CoreMap List Distr.\n",
         "from Jasmin require import JModel_x86.\n",
         "require import FIPS205_Params Slhdsa%s.\n" % s, wrap_require(arrs),
         "require Slhdsa%sT.\n\n" % fam,
         "clone Slhdsa%sT.Slhdsa%sT as Slhdsa%sI with\n" % (fam, fam, s)]
    items = ["  op p <= %s" % row(s)]
    for kind, role in arrays:
        items.append("  theory %s_%s <= %s" % (kind, role, sym_arr[(kind, role)][s]))
    items.append("  module M <= Slhdsa%s.M" % s)
    L.append(",\n".join(items))
    L.append("\nproof p_family by smt().  (* p is this set's row, one of the family's *)\n")
    write("Slhdsa%sI.ec" % s, "".join(L))

def main():
    fams = sys.argv[1:] or sorted(FAMILIES)
    for fam in fams:
        generalize(fam, FAMILIES[fam])

if __name__ == "__main__":
    main()
