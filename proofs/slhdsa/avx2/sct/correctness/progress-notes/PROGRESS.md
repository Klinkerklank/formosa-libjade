# SLH-DSA correctness proofs: progress notes (temporary)

Working notes for the manual proofs on branch `proofs-manual`. Delete this
folder (`progress-notes/`) once the proofs are done. It is not part of the
proof build (runtest only checks `.ec` files).

Last updated: 2026-12-16.

## Done

- **All termination lemmas** (`*_terminates`) in `common/`: Adrs, Misc,
  Hash, Encoding, Wots, Xmss, Ht, Fors, Internal, for SHAKE, SHA2-128 and
  SHA2-192/256. No `admit` left outside `_correct`/`_complete`.
  The full build (`make -C proofs slhdsa JOBS=2`) passed 90/90 after them
  (commit b76332df).
- **AdrsT `_correct`**: all 33 (11 per family), commits 5e9862ad
  (new `common/AdrsProps.ec` helper file, ported and restyled from
  `proofs-automated`) and 24ba3092. Pinned single-file check passed. The
  full build was NOT rerun after this (AdrsT now also requires
  `FIPS205_Address_Props` and `AdrsProps`).

## Still admitted (`_correct` lemmas; `_complete` follow by conseq)

All SHAKE `_correct` lemmas are proved. Only SHA2 ones remain:

| file         | admits | notes |
|--------------|--------|-------|
| HashT.ec     | 14     | SHA2 hashes: need SHA-256/512 internals (nirapod merge). Skipped on purpose. |
| WotsT.ec     | 6      | SHA2 wots_pkGen/sign/pkFromSig (x8 code) |
| XmssT.ec     | 6      | SHA2 xmss_node/sign/pkFromSig (x8 code) |
| HtT.ec       | 4      | SHA2 ht_sign/ht_verify |
| ForsT.ec     | 8      | SHA2 fors_skgen/node/sign/pkFromSig (x8 code) |
| InternalT.ec | 8      | SHA2 slh_*_internal, slh_keygen/sign/verify |

The SHA2 layer lemmas (Wots .. Internal) are not SHA-2 internals: they
only call the SHA2 hash lemmas of HashT. But `proofs-automated` has no
proofs for them either (its SHA2 theories are `admit` too), and the SHA2
code uses the 8-lane (x8) procedures, so they need new proofs, modelled on
the SHAKE ones.

## Hash layer (current task)

- `origin/proofs-automated` proves the **7 SHAKE** `_correct` lemmas
  (`HashShakeT`). The statements are identical to ours. Its SHA2 ones are
  all `admit` there too, so SHA2-128 and SHA2-192/256 need NEW proofs
  (SHA-256/SHA-512 implementation correctness, much larger work).
- The automated SHAKE proofs need infrastructure we do not have yet:
  - `common/HashProps.ec` (automated branch): sponge lemmas `labsorb*`,
    `qprefix*`, `absorb_short_bytes`, `shake256_sponge`, AVX2 lemmas
    (`VPERMQ_bcast*`, `u256_insert4`, `pad1F_bits8`, `pad80_bits8`, ...).
  - inside `HashShakeT` of the automated `HashT.ec`: `spx_n_u64`,
    `wots_sig_u64`, `fors_roots_u64` (also used for the KeccakArrayAvx2
    clone proofs), `p_shake`, `spx_n_bounds`, `spx_n_cases`, `spx_m_bounds`,
    `nth_spx_n`, `get128_spx_n`, `get256_spx_n`, `shake_n` (the bridge from
    the absorb/squeeze code to `SHAKE256`), and for the x4 hashes the ops
    `lane`, `lane_adrs`, `x4_in`, `x4_ok` with lemmas `x4_*`,
    `thash_x4_correct`.
  - Get them with
    `git show origin/proofs-automated:proofs/slhdsa/avx2/sct/correctness/common/HashProps.ec`
    and the same for `HashT.ec` (SHAKE part: `abstract theory HashShakeT`).
- Plan: port HashProps.ec (restyled) first, then the SHAKE preamble
  lemmas, then the short proofs (PRF, F, H, T_len, T_k, about 45 lines each),
  then the long ones (PRF_msg about 340 lines, H_msg about 365 lines).
- Status: see the "Log" section at the end of this file.

## Style rules (from the user; follow exactly)

- No `;` tactic combinator: every command must be steppable. Several
  related commands may share one line, separated by `.`; keep lines short.
- Every proof and every proof branch ends in `by ...`, `done`, `exact`,
  `smt` or `reflexivity` (`admit` exempt).
- Tactics indented 2 spaces inside `proof. ... qed.`; branches with `- `.
- `if.` and `while ... .` alone on their line, blank lines around them,
  and a comment per branch: `(* if: <cond> *)`,
  `(* while: code in the X loop *)`, `(* while: code before the X loop *)`.
- Trailing comments on (nearly) every line, aligned per block: run
  `python3 progress-notes/align.py <files>` before committing.
- Strip trailing whitespace: `sed -i 's/[ \t]*$//' <files>`.
- Lemma headers: `(* (SHAKE|SHA2-128|SHA2-192/256) Termination: X always
  terminates. *)`, likewise Correctness/Completeness as already in the files.
- Call comments use prefixes `ADRS:`, `HASH:`, `MISC:`, `WOTS:`, `XMSS:`,
  `ENCODING:`, `SHA-256:`.
- Termination: explicit `call X_terminates.` only; never `call (: true)`
  or the `islossless` tactic; to keep facts in phoare use `seq` with the
  `>= 1` bound (`conseq (: _ ==> _ : >= 1%r). seq n : (...) 1%r 1%r 0%r 0%r => //.`).
- Prefer helper lemmas/`exact` over `smt` (W64 smt calls are slow);
  integer `smt` is fine.
- Port proofs from `origin/proofs-automated` where possible, restyled.
- Commit after every small logical step, never on the default branch,
  only the user as author (no Co-Authored-By, no "Generated with" lines).

## Workflow

- Develop with the `easycrypt` MCP tools (llm-interactive build), one
  session at a time (~14 GB RAM), close it before pinned/full builds.
- Before each commit, check each edited file with the pinned EasyCrypt,
  from the repo root:

  ```
  nix develop --impure -c bash -c 'cd proofs && FL=$(make -s -n slhdsa 2>/dev/null | grep -o "\-I [^ ]*\|-R [^ ]*" | sort -u | tr "\n" " "); C=slhdsa/avx2/sct/correctness/common; for F in HashT; do easycrypt compile -R $C $FL $C/$F.ec >/dev/null 2>/tmp/err_$F.txt; echo "$F EXIT=$?"; done'
  ```

- Full build only when the user asks:
  `nix develop --impure -c make -C proofs slhdsa JOBS=2`.
- `progress-notes/missing.py <SlhdsaXT.ec> <procs>` lists the procedures
  reachable from `<procs>` that still lack termination lemmas.

## Log

- 2026-12-15: note written; Hash layer SHAKE port starting.
- 2026-12-15: `common/HashProps.ec` ported (all of it, restyled), pinned
  check EXIT=0. HashT does not require it yet.
  NEXT: in HashT `HashShakeT`, add `require import HashProps` (top of the
  file) and port the SHAKE preamble lemmas listed above (`spx_n_u64` ...
  `shake_n`, automated HashT SHAKE part lines ~26-390), then PRF_correct,
  F_correct, H_correct, T_len_correct, T_k_correct, then PRF_msg/H_msg.
  Note: our HashShakeT already has the KeccakArrayAvx2 clones and the
  `*_eq` equivs; compare before copying.
- 2026-12-15: HashT SHAKE: added `require import HashProps` and
  `from Keccak require import Keccak1600_avx2` at the top, the preamble
  (`p_shake`, `spx_n_bounds`, hoare contracts `state_init_avx2_h`,
  `absorb_N_h`, `absorb_32_h`, `absorb_LENN_h`, `absorb_KN_h`,
  `squeeze_N_h`, after `consider_permute_ll`) and proved PRF_correct,
  F_correct, H_correct, T_len_correct, T_k_correct (SHAKE only).
  `shake256_sponge x spx_n` of HashProps replaces the automated `shake_n`
  (same statement). Names differ from the automated branch:
  `init_eq` (= their `state_init_avx2_eq`), `Adrs.adrs_to_bytes_correct`
  (= their `adrs_toBytes_correct`).
  NEXT (SHAKE): PRF_msg_correct and H_msg_correct (automated HashT SHAKE
  part, ~340 and ~365 lines; they use `labsorb*`/`qprefix*` of HashProps
  and need `spx_n_cases`, `spx_m_bounds`, `nth_spx_n`, `get128_spx_n`,
  `get256_spx_n` from the automated preamble, not ported yet).
  Then SHA2-128 and SHA2-192/256: no automated proofs exist; to be
  designed from scratch.
- Gap noticed: our KeccakArrayAvx2 clones (`AN`, `A32`, `ALENN`, `AKN` in
  HashShakeT) leave the clone axioms `_ASIZE_ge0`/`_ASIZE_u64` unproved;
  the automated branch proves them with `ge0_*` and `spx_n_u64`,
  `wots_sig_u64`, `fors_roots_u64`. Worth fixing at some point.
- 2026-12-15: HashT SHAKE PRF_msg_correct and H_msg_correct proved
  (commits 94adb43e, c1970dc9), with `to_uint_succ` in the preamble.
  SHA2 hash `_correct` lemmas (14) stay admitted ON PURPOSE: they need
  SHA-256/512 internals, which come with the nirapod merge.
- 2026-12-15: MiscT: `copy_nbytes_correct`, `memcmp_correct` for all
  families (a7753798); MiscT has no admits.
- 2026-12-15: EncodingT: all base_2b (wots msg/csum, fors) and
  wots_digits `_correct` proved for all families (a24b86db). New file
  `common/EncodingProps.ec` (closed form `base_2bE`, word lemmas). Per
  family: `p_lgw`, `len1E`, `len2E`, `small_inputs`, `gt0_spx_a`,
  `csum_spec`/`csum_specS`/`csum_correct` (a __csum contract).
  EncodingT now requires FIPS205_Address_Props (for `toByteE`).
  NEXT: WotsT (9 admits), then XmssT, HtT, ForsT, InternalT.
- 2026-12-16: WotsT, XmssT, HtT, ForsT, InternalT SHAKE: all `_correct`
  ported from `proofs-automated` and restyled (commits fb1ad29c, 2bc98fa3,
  3823512d, 021511c4, 04bf078f). Pinned check EXIT=0 for each file.
  Also SHA2 `ht_update_idx_correct` and `forest_label_correct` (pure
  index arithmetic, 7de0e4a0, 3ee7f6d0).
  Notes:
  - The x4 hash lemmas (`thash_x4_2n`, `thash_x4_kp`, `t_len_x4`) live in
    `XmssShakeT`, as in the automated branch; they could move to HashT.
  - Ported proofs still contain the unbounded idiom
    `do !(split; 1: smt())` (about 60 times, mostly XmssT); it uses `;`
    and should be replaced by explicit `split.` steps in a cleanup.
  - FORS/Internal clone their own `Xmss`, so `Xmss.Hash.lane` (not
    `Hash.lane`) is the lane op of the XMSS lemmas they reuse.
  - The pinned EasyCrypt and the llm build differ in when `auto => ...`
    closes goals (InternalT slh_keygen_correct): always confirm with the
    pinned compile.
  - The full build was NOT rerun after these commits.
  NEXT: SHA2 layer proofs (new work), or wait for the nirapod SHA-2 merge.
- 2026-12-16: SHA2 layers (Wots .. Internal) left admitted ON PURPOSE (user:
  wait for nirapod). They need correctness lemmas for the 8-lane SHA-256
  procedures (f_x8, f_x8_io, t_len_x8, h_adrs/h_children/h_digests/h_lanes,
  sha256_x8_state_cache, init_cache), which HashT does not state yet.
- 2026-12-16: efficiency pass (commits 7b5939de, 18b58b01, b40eb680):
  - proved once, outside the family theories: shl1 (XmssT), tree_ofE and
    shr_or (HtT), csum_spec/csum_specS (EncodingProps); pow2S dropped
    (= exprS); le9_spx_hp merged into spx_hp_bounds; WotsShakeT uses
    Encoding.p_lgw/len1E/len2E instead of its own copies.
  - WotsT: one generic round_step (n <= 8 lanes); round_step4/8 are
    two-line instances.
  - HashT: squeeze_word, the store step of the 4-lane squeeze loop, now
    used by thash_x4_n, thash_x4_2n, thash_x4_kp and t_len_x4 (4 copies
    of ~50 lines each before).
  Left as is, on purpose:
  - wots_chains_refill_x4_correct repeats ~180 lines of lane-step proof:
    the Jasmin code itself has two copies of that loop (first round and
    later rounds), and EasyCrypt cannot reuse a program-logic proof across
    two code fragments that are not a procedure.
  - Short repeats (10-20 lines) in wots_leaves_x4_correct,
    xmss_node_body_correct, xmss_pkFromSig_correct, ht_sign/ht_verify,
    slh_sign/slh_verify, and the termination proofs: also follow repeated
    code; a helper lemma would be about as long as what it saves.
  - Layout*T.ec (generated by extraction/generalize.py) has 12 unused
    ge0_* lemmas (spx_h, spx_d, spx_t, xmss_tree_size, wots_sig in some
    families): the generator emits ge0_ for every role. Fix in the
    generator if wanted.
  - No unused lemmas elsewhere; no unused `have`s found (scan of `have`s
    not referenced and not followed by smt in their scope).
- 2026-12-16: smt speed pass. Profiled with `easycrypt compile -tstats`
  (per-sentence times; match sentences by end line:column).
  `by smt()` -> `by try done; smt()` variants showed 580 goals `done`
  closes (now `done`), and ` /#` -> ` //; smt()` variants 60 goals
  trivial closes (now `//`). The nine common/ files went from 1318 s to
  about 1180 s of checking (ForsT -17%, XmssT about -14%).
  Tried and reverted: `do !(split; 1: smt())` -> `do !(split => //)` plus
  smt bullets. On these big frame goals `//` is 3-4x SLOWER than smt
  (10-15 s per site). Leave those sites as they are.
  Pitfall: `ec_load ... noproof` at a `qed` line admits that lemma too;
  load at the line before `qed` to replay a proof.
