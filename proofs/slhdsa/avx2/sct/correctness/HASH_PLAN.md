# Plan: the functional correctness of HashT.ec

`common/HashT.ec` states 7 hash functions × 3 families × `_terminates` / `_correct` /
`_complete` = 63 lemmas (42 admits). The `_complete` lemmas are already the one-line
`conseq`. This note lists what has to be proved first, and in what order.

**Decision (2026-12-04): SHA2 is deferred.** The SHA2 lemmas of HashT (`HashSha2sT`,
`HashSha2lT`) stay admitted until the SHA2 code is integrated into libjade. Sections 3,
4 and the SHA2 rows of section 6 are kept for that later work. Work now covers only
the SHAKE family.

## 1. Scope: what we prove, what we take as given

The hash functions are glue around a primitive:

| Family | Primitive | Where its correctness comes from |
| --- | --- | --- |
| SHAKE | Keccak sponge (`src/fips202`, the same code ML-DSA uses) | **proved**: `proofs/fips202` (no admits) |
| SHA2 | SHA-256 / SHA-512 compression (`src/slhdsa/.../hash/sha256`, `.../sha512`) | **not proved anywhere yet**: nirapod-sha2 (later) |

What `HashT.ec` itself proves:

- **Serialization:** ADRS → 32 bytes (`__adrs_to_bytes`) and ADRS → 22 bytes
  (`__adrs_compress`). Already done in `AdrsT.ec` (`adrs_toBytes_correct`,
  `compress_correct`).
- **Layout:** pieces at the right offsets / buffer positions, so that the
  implementation hashes exactly the concatenation the spec hashes.
- **Mode glue:** incremental absorbs compose to one sponge call. For SHA2, a
  cached midstate plus the remaining blocks equals `sha256`/`sha512` of the whole
  message. HMAC (PRF_msg) and MGF1 (H_msg) are built from those.
- **Memory reading:** PRF_msg and H_msg read `ctx` and `M` from memory, byte by byte.

## 2. What the SHAKE side can reuse (proofs/fips202)

The SLH-DSA SHAKE code calls fips202 procedures directly:

```
f/h/pRF/t_len/t_k:  __state_init_avx2; a_N__absorb_avx2 (pk_seed, tb 0);
                    __adrs_to_bytes; a_32__absorb_avx2 (adrs, tb 0);
                    a_{N,LENN,KN}__absorb_avx2 (... , tb 31); a_N__squeeze_avx2
pRF_msg/h_msg:      __state_init; hand-written byte-wise absorb into W64.t Array25.t;
                    _keccakf1600; read the first n/m bytes of the state
```

The contracts available:

- `KeccakArrayAvx2` (abstract theory over `_ASIZE`, `avx2/common/Keccak1600_fixedsizes_avx2.ec`):
  - `absorb_avx2_h`: requires `pabsorb_spec_avx2 r8 l st` and `aT = size l %% r8`. It
    ends in `pabsorb_spec_avx2 r8 (l ++ buf) st'` if `tb = 0`, else in
    `absorb_spec_avx2 r8 tb (l ++ buf) st'`. **The incremental absorb is already
    covered**; we only discharge `aT = size l %% 136` (every prefix is < 136 bytes).
  - `squeeze_avx2_h`: the output is `SQUEEZE1600 r8 _ASIZE (stavx2_to_st25 st)`.
  - `absorb_avx2_ll`, `squeeze_avx2_ll`.
- `state_init_avx2_h` (`Keccak1600_avx2.ec`), `state_init_h` and `keccakf1600_h`
  (ref), all with `_ll`.
- `pabsorb_spec`, `PABSORB1600`, `addstate_at`, `set128/set256_addstate_at`,
  `pabsorb_fill`, `pabsorb_last` (`common/Keccak1600_statebytes.ec`).
- `FIPS202_Bytes.shake256E`: `shake256 m (8 * l) = SHAKE256 m l`, and
  `SHAKE256 m l = SQUEEZE1600 136 l (ABSORB1600 (W8.of_int 31) 136 m)` by definition.

To link our model to these theories, follow ML-DSA's `HashingT.ec`. Clone the array
theory once per size, prove `equiv M.p ~ Clone.MM.p : ={arg} ==> ={res}` **by sim**
for each primitive, and transfer `_h`/`_ll` through `conseq`.

## 3. What the SHA2 side has

- `proofs/fips180/spec/FIPS180_SHA2.ec`: `hash h0 m = foldl compress h0 (parse (pad m))`,
  `sha256`, `sha512`. Plus `FIPS198_HMAC.ec` and `RFC8017_MGF1.ec` (slhdsa/spec).
- `SlhdsaRepr.ec`: `sha256_seed_state`, `sha512_seed_state`, `cache256_ok`, `cache512_ok`.
- The vendored nirapod-sha2 spec (`~/Code/slhdsa-spec/vendor/nirapod-sha2/proofs/spec/
  FIPS180_SHA2_Blocks.ec`, **not yet in this repo**) has
  `sha256_two_blocks` / `sha512_two_blocks`: `sha (b1 ++ r)` with `|b1|` = one block and
  `|r| <= 55` (`111`) equals two compressions. That covers F, PRF and H (n = 16),
  but **not** T_len, T_k, HMAC or MGF1, which need more blocks.
- **No implementation proof at all.** Every SHA2 procedure is SLH-DSA-local code:

| Kernel (where the compression happens) | Used by |
| --- | --- |
| `sha256_compress_avx2` (2 blocks), `sha256_compress_avx` (1 block) | `_blocks_0_ref_array`, hmac_outer |
| `_blocks_1_ref` (ref rounds, `nblocks` ≤ 2) | the last (padding) blocks of every array hash |
| `<ns>__compress` of `sha256_absorb.jinc` (ref rounds on the `w` buffer) | the streaming absorb (hmac_inner, mgf1_msg) |
| the SHA-512 counterparts | Sha2l: H, T_len, T_k, PRF_msg, H_msg |

## 4. Proposed trust boundary for SHA2

Assume **only the compression kernels**: each one computes
`foldl SHA256.compress hp (blocks)` (resp. SHA-512). Everything around them
(`_blocks_0_ref_array` loop, `__lastblocks_ref_array` padding, `__store_ref_array`,
`sha256_cached`, the streaming `absorb_fixed` / `absorb_pointer` / `finish`) is SHA-2
*mode* code and gets proved here. The kernel statements are exactly what nirapod-sha2
has to deliver later.

Place them as `axiom`s in the SHA2 family theories of `HashT.ec` (section "SHA-2 kernel
assumptions"). Inside an abstract theory an axiom becomes a clone obligation, so the
trust boundary stays visible in every `correctness<set>.ec`. Prove the kernels'
termination ourselves; they are fixed-bound loops.

## 5. Files and lemmas

### `common/HashProps.ec` (pure, family-independent; may be split into ShakeProps / Sha2Props)

SHAKE:

1. `shake256_sponge`: `shake256 m (8*l) = SQUEEZE1600 136 l (ABSORB1600 (W8.of_int 31) 136 m)`.
2. `squeeze_first_block`: for `l <= 136`, `SQUEEZE1600 136 l st = take l (state2bytes st)`
   (h_msg / prf_msg read the state directly, m ≤ 49).
3. The **lazy absorb** predicate for h_msg / prf_msg, `labsorb r8 l st off`. The code
   permutes only when the *next* byte arrives, so `off` can be `r8` with an unpermuted
   state; `pabsorb_spec` is eager. Lemmas:
   - `labsorb_prefix`: writing the fixed prefix (`R ‖ PK.seed ‖ PK.root ‖ 0 ‖ |ctx|`,
     or `SK.prf ‖ opt_rand ‖ 0 ‖ |ctx|`) into the zero state.
   - `labsorb_byte`: the step of the ctx / msg loop (permute if `off = 136`, then XOR
     one byte).
   - `labsorb_finish`: consider_permute, XOR 0x1F, XOR 0x80 at 135, permute gives
     `ABSORB1600 (W8.of_int 31) 136 l`.

SHA2:

4. Multi-block midstate: `sha256_hash_cat` (and 512). For `size b1 %% 64 = 0`,
   `hash h0 (b1 ++ r) = foldl compress (foldl compress h0 (blocks b1)) (parse (pad_from (size b1) r))`.
   This generalises nirapod's `sha256_hash_two_blocks` (bring that file into
   `proofs/fips180/spec` and extend it).
5. Cache: `cache256_state`, i.e. `cache256_ok s c` makes the 8 `get32` reads of `c` equal
   `sha256_seed_state s`; and `sha256_seed_state s = compress H0 (words256 (s ++ zeros (64 - n)))`.
   Plus `toByte 0 k = zeros k`.
6. Padding: `__lastblocks_ref_array` builds `pad_from off r`'s 1–2 blocks (spec side:
   the blocks of `r ‖ 0x80 ‖ 0* ‖ be64(8·len)`).
7. Streaming predicate `sha256_absorbing h w idx l`: `h` is the fold over the whole
   blocks of `l` and `w` holds the rest at `idx`. Lemmas: one byte / one fixed array /
   finish (the analogue of fips202's `absorbing_spec`).
8. HMAC: for `|k| <= 64`,
   `hmac_sha256 k t = sha256 ((k‖0*) xor opad ‖ sha256 ((k‖0*) xor ipad ‖ t))`, where the
   outer message is 96 bytes, i.e. two blocks. SHA-512 analogue.
9. MGF1: `mgf1 sha 32 seed m = take m (flatten [sha (seed ‖ I2OSP(i,4)) | i < ⌈m/32⌉])`
   (the `hash_nr` loop), plus `|seed ‖ ctr|` = 2n+36 bytes.

Memory (shared with H_msg / PRF_msg of both families):

10. `ctx_msg` unfolding: `0x00 ‖ |ctx| ‖ memread ctx ‖ memread msg`, and the
    byte-loop invariant over `memread` prefixes (the idea of formosa-xmss
    `hash_message_correct`).

### `common/HashT.ec`

- **SHAKE theory:**
  - Clones of `KeccakArrayAvx2` for `_ASIZE` = `spx_n`, 32, `spx_len*spx_n`, `spx_k*spx_n`.
  - The `by sim` equivs (`state_init_avx2`, `a_N/a_32/a_LENN/a_KN__absorb_avx2`,
    `a_N__squeeze_avx2`, `__state_init`, `_keccakf1600`) and the transferred `_ll`/`_h`.
- **SHA2 theories:** the kernel axioms (section 4), then the mode lemmas
  (`blocks_0_ref_array`, `lastblocks`, `store`, `sha256_cached`, streaming absorb).
- **New triple, missing today:** `init_cache_terminates/_correct/_complete`
  (`init_cache` produces `cache_ok pk_seed`). It is not a spec function, but every SHA2
  `_correct` lemma assumes `cache_ok`, so `InternalT` needs it.
- The 63 existing lemmas.

## 6. Order

| Step | Work | Lemmas | Difficulty |
| --- | --- | --- | --- |
| 0 | SHAKE setup: Keccak clones + `by sim` equivs + transferred `_ll` | ~10 | low (risk: `sim` must match the extraction) |
| 1 | All 21 `_terminates` (SHAKE from the fips202 `_ll`; SHA2 from kernel termination + fixed loops; PRF_msg/H_msg memory loops with a W64 variant, as in Encoding) | 21 + kernels | low–medium |
| 2 | SHAKE `F/H/PRF/T_len/T_k_correct`: one template (init, 3–4 absorbs, squeeze), Props 1 | 5 | medium; the first is the hard one, the others copy it |
| 3 | SHAKE `PRF_msg/H_msg_correct`: Props 2, 3, 10 | 2 | high (byte-level state, lazy permutation, memory) |
| 4 | SHA2 spec Props 4–9 (pure, no programs) | ~12 | medium |
| 5 | SHA2 kernel axioms + mode lemmas (cached hash, padding, store, streaming) | ~8 per family | medium–high |
| 6 | SHA2 `F/PRF/H/T_len/T_k_correct` (Sha2s, then Sha2l by substitution as before) | 10 | medium |
| 7 | SHA2 `PRF_msg/H_msg_correct` (HMAC, MGF1, memory) | 4 | high |
| 8 | `init_cache` triple | 3 × 2 | medium |
| later | parallel lanes (`thash_x4`, `t_len_x4`, `__F_x8`, …): supporting lemmas, done with WotsT/XmssT/ForsT | | |

**Why this order:**

- Steps 0–2 give the WOTS+/XMSS/FORS layers their F, H, PRF and T_l on SHAKE quickly,
  with no trust assumptions beyond fips202.
- Step 3 is independent of everything after it, so it can move.
- The SHA2 steps (4–8) wait on one decision: the kernel boundary (section 4) and where
  the nirapod `FIPS180_SHA2_Blocks.ec` goes.

## 7. Open decisions

1. **SHA2 trust boundary:** compression kernels only (recommended, section 4), or the
   whole `sha256`/`sha256_cached`/`sha256_absorb` procedures (much less work, but a
   larger trusted base).
2. **Vendoring nirapod's `FIPS180_SHA2_Blocks.ec`:** bring it into `proofs/fips180/spec`
   and generalise it to many blocks, or write the multi-block lemma in `HashProps.ec`.
3. **Adding the `init_cache` triple** to `HashT.ec`, which goes outside the "spec
   functions only" rule.
