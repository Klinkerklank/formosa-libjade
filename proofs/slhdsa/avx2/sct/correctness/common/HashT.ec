(* HashT.ec: the functional correctness of the hash functions PRF_msg,
   H_msg, PRF, F, H and T_l (FIPS 205 sections 10 and 11).

   For SHA2, PK.seed enters the hash functions as a precomputed state:
   the 96-byte cache holds the SHA-256 state after the block PK.seed ||
   toByte(0, 64 - n), then (n = 24, 32) the SHA-512 state after PK.seed ||
   toByte(0, 128 - n). cache_ok PK.seed cache states that it does.

   Every specification function f gets three lemmas about the Jasmin
   procedure that implements it:
     f_terminates : the procedure is lossless (it always terminates);
     f_correct    : a hoare judgment: if it terminates, the result is f's;
     f_complete   : a phoare judgment = 1: it terminates with f's result.
   f_complete follows from the other two (conseq f_terminates f_correct).

   The specification is FIPS 205 as FIPS205_Hash.ec.
   The implementation is src/slhdsa/avx2/sct/common/hash/hash_shake256.jinc (SHAKE), hash_sha256.jinc
   (SHA2, n = 16) and hash_sha512.jinc (SHA2, n = 24 and 32).
   Each family of parameter sets has its own generic model (Base<F>T), so
   the lemmas are stated once per family: <Layer>ShakeT, <Layer>Sha2sT and
   <Layer>Sha2lT. The Sha2s and Sha2l code is the same Jasmin source; their
   models differ only where SHA-512 replaces SHA-256 (H, T_l, H_msg and
   PRF_msg for n = 24 and 32).

   The SHA2 lemmas (HashSha2sT, HashSha2lT) stay admitted until the SHA2
   code is integrated into libjade. *)

require import AllCore List IntDiv.
from Jasmin require import JModel_x86.
require import Array1 Array2 Array3 Array4 Array5 Array6 Array7 Array8 Array12
 Array16 Array22 Array24 Array25 Array32 Array35 Array36 Array38 Array40
 Array48 Array54 Array64 Array68 Array80 Array88 Array96 Array128 Array176
 Array192 Array256 Array560 Array576 Array582 Array640 Array4480 WArray16
 WArray22 WArray32 WArray38 WArray48 WArray54 WArray64 WArray80 WArray88
 WArray96 WArray128 WArray176 WArray192 WArray200 WArray256 WArray512
 WArray560 WArray576 WArray582 WArray640 WArray800 WArray1280 WArray2048
 WArray2560 WArray4480.
require import Bytes FIPS205_Params FIPS205_Encoding FIPS205_Address FIPS205_Hash.
require import FIPS205_External.
require import SlhdsaRepr.
from JazzEC require import Keccak1600_Jazz.
from Keccak require import Keccak1600_fixedsizes_avx2.
from Keccak require Keccakf1600 Keccak1600_ref Keccakf1600_avx2x4.
require BaseShakeT BaseSha2sT BaseSha2lT AdrsT.
require import HashProps.

(* The parallel variants (thash_x4 and t_len_x4 for SHAKE; __F_x8,
   __T_len_x8, __H_lanes and the other x8 procedures for SHA2) compute
   several of these hashes at once. They are not specification functions:
   their lemmas (they terminate; every lane is F, H or T_l) are supporting
   lemmas of WotsT, XmssT and ForsT, stated at the end of each theory. *)

(* ==================================================================== *)
(* Hash, for the SHAKE parameter sets (SLH-DSA-SHAKE-128s/f, -192s/f,
   -256s/f). *)
abstract theory HashShakeT.

clone import BaseShakeT.BaseShakeT as B.
import R.
import Array_fors_kpad_bytes WArray_fors_kpad_bytes Array_fors_roots
 WArray_fors_roots Array_fors_sig WArray_fors_sig Array_fors_tree_bytes
 Array_ht_sig Array_idx_leaf_len Array_idx_tree_len Array_lanes2_bytes
 WArray_lanes2_bytes Array_md_len Array_seeds_bytes Array_sk_bytes
 WArray_sk_bytes Array_spx_k Array_spx_len Array_spx_len1 Array_spx_m
 Array_spx_n WArray_spx_n Array_spx_sig Array_wots_lanes
 Array_wots_lanes_bytes WArray_wots_lanes_bytes Array_wots_sig WArray_wots_sig
 Array_wots_sig4 WArray_wots_sig4 Array_xmss_sig Array_xmss_tree_bytes.

(* The fips202 predicates of the absorbing and absorbed states (imported
   first, so that the lemmas below shadow fips202's of the same name). *)
import Keccak1600_avx2 Keccak1600_Spec.

(* ------------------------------------------------------------------ *)
(* The Keccak code. The SHAKE hash functions call the Keccak procedures
   of src/fips202, whose correctness proofs/fips202 proves. M has its own
   copy of each procedure; the equivalences below (by sim: the code is the
   same) identify it with the procedure proved there, so the fips202
   lemmas carry over to M. *)

(* The sizes of the absorbed arrays fit in a 64-bit word: n ... *)
lemma spx_n_u64 : spx_n < W64.modulus.
proof.
rewrite /spx_n.                             (* unfold spx_n to a field of p *)
case: p_family => [|[|[|[|[|]]]]] ->.       (* one goal per parameter set *)
- by rewrite /slh_dsa_shake_128s /=; smt(). (* shake128s: compute *)
- by rewrite /slh_dsa_shake_128f /=; smt(). (* shake128f: compute *)
- by rewrite /slh_dsa_shake_192s /=; smt(). (* shake192s: compute *)
- by rewrite /slh_dsa_shake_192f /=; smt(). (* shake192f: compute *)
- by rewrite /slh_dsa_shake_256s /=; smt(). (* shake256s: compute *)
- by rewrite /slh_dsa_shake_256f /=; smt(). (* shake256f: compute *)
qed.

(* ... len * n ... *)
lemma wots_sig_u64 : wots_sig < W64.modulus.
proof.
rewrite /wots_sig /spx_len /spx_len1 /spx_n. (* unfold wots_sig to fields of p *)
case: p_family => [|[|[|[|[|]]]]] ->.        (* one goal per parameter set *)
- by rewrite /slh_dsa_shake_128s /=; smt().  (* shake128s: compute *)
- by rewrite /slh_dsa_shake_128f /=; smt().  (* shake128f: compute *)
- by rewrite /slh_dsa_shake_192s /=; smt().  (* shake192s: compute *)
- by rewrite /slh_dsa_shake_192f /=; smt().  (* shake192f: compute *)
- by rewrite /slh_dsa_shake_256s /=; smt().  (* shake256s: compute *)
- by rewrite /slh_dsa_shake_256f /=; smt().  (* shake256f: compute *)
qed.

(* ... and k * n. *)
lemma fors_roots_u64 : fors_roots < W64.modulus.
proof.
rewrite /fors_roots /spx_k /spx_n.          (* unfold fors_roots to fields of p *)
case: p_family => [|[|[|[|[|]]]]] ->.       (* one goal per parameter set *)
- by rewrite /slh_dsa_shake_128s /=; smt(). (* shake128s: compute *)
- by rewrite /slh_dsa_shake_128f /=; smt(). (* shake128f: compute *)
- by rewrite /slh_dsa_shake_192s /=; smt(). (* shake192s: compute *)
- by rewrite /slh_dsa_shake_192f /=; smt(). (* shake192f: compute *)
- by rewrite /slh_dsa_shake_256s /=; smt(). (* shake256s: compute *)
- by rewrite /slh_dsa_shake_256f /=; smt(). (* shake256f: compute *)
qed.

(* The fixed-size AVX2 absorb and squeeze of fips202, once per array
   size: n bytes (PK.seed, SK.seed, M_1, the output), 32 bytes (ADRS),
   len * n bytes (T_len) and k * n bytes (T_k). *)
clone KeccakArrayAvx2 as AN
 with op _ASIZE <- spx_n,
      theory A  <- Array_spx_n,
      theory WA <- WArray_spx_n
      proof _ASIZE_ge0 by exact ge0_spx_n
      proof _ASIZE_u64 by exact spx_n_u64.

clone KeccakArrayAvx2 as A32
 with op _ASIZE <- 32,
      theory A  <- Array32,
      theory WA <- WArray32
      proof _ASIZE_ge0 by done
      proof _ASIZE_u64 by done.

clone KeccakArrayAvx2 as ALENN
 with op _ASIZE <- wots_sig,
      theory A  <- Array_wots_sig,
      theory WA <- WArray_wots_sig
      proof _ASIZE_ge0 by exact ge0_wots_sig
      proof _ASIZE_u64 by exact wots_sig_u64.

clone KeccakArrayAvx2 as AKN
 with op _ASIZE <- fors_roots,
      theory A  <- Array_fors_roots,
      theory WA <- WArray_fors_roots
      proof _ASIZE_ge0 by exact ge0_fors_roots
      proof _ASIZE_u64 by exact fors_roots_u64.

(* M's Keccak procedures are those of fips202: __state_init ... *)
equiv state_init_eq :
  M.__state_init ~ Keccak1600_Jazz.M.__state_init : ={arg} ==> ={res}.
proof.
by sim. (* the two bodies are the same code *)
qed.

(* ... Keccak-f[1600] ... *)
equiv keccakf1600_eq :
  M._keccakf1600 ~ Keccak1600_Jazz.M._keccakf1600 : ={arg} ==> ={res}.
proof.
by sim. (* the two bodies are the same code *)
qed.

(* ... the zero AVX2 state ... *)
equiv state_init_avx2_eq :
  M.__state_init_avx2 ~ Keccak1600_Jazz.M.__state_init_avx2 : ={arg} ==> ={res}.
proof.
by sim. (* the two bodies are the same code *)
qed.

(* ... the absorb of n bytes ... *)
equiv absorb_N_eq :
  M.a_N____absorb_avx2 ~ AN.MM.__absorb_avx2 : ={arg} ==> ={res}.
proof.
by sim. (* the two bodies are the same code *)
qed.

(* ... of 32 bytes ... *)
equiv absorb_32_eq :
  M.a_32____absorb_avx2 ~ A32.MM.__absorb_avx2 : ={arg} ==> ={res}.
proof.
by sim. (* the two bodies are the same code *)
qed.

(* ... of len * n bytes ... *)
equiv absorb_LENN_eq :
  M.a_LENN____absorb_avx2 ~ ALENN.MM.__absorb_avx2 : ={arg} ==> ={res}.
proof.
by sim. (* the two bodies are the same code *)
qed.

(* ... of k * n bytes ... *)
equiv absorb_KN_eq :
  M.a_KN____absorb_avx2 ~ AKN.MM.__absorb_avx2 : ={arg} ==> ={res}.
proof.
by sim. (* the two bodies are the same code *)
qed.

(* ... and the squeeze of n bytes. *)
equiv squeeze_N_eq :
  M.a_N____squeeze_avx2 ~ AN.MM.__squeeze_avx2 : ={arg} ==> ={res}.
proof.
by sim. (* the two bodies are the same code *)
qed.

(* M's Keccak procedures always terminate, as their fips202 counterparts
   do: each fips202 losslessness lemma carries over through the
   equivalence (conseq: for every argument of M's procedure, the fips202
   one runs on the same argument). The zero state: *)
lemma state_init_ll : islossless M.__state_init.
proof.
conseq state_init_eq Keccak1600_ref.state_init_ll => //. (* lossless as fips202's __state_init *)
by move=> &1 _; exists arg{1}.                           (* run it on the same argument *)
qed.

(* Keccak-f[1600] always terminates *)
lemma keccakf1600_ll : islossless M._keccakf1600.
proof.
conseq keccakf1600_eq Top.Keccakf1600.keccakf1600_ll => //. (* lossless as fips202's _keccakf1600 *)
by move=> &1 _; exists arg{1}.                              (* run it on the same argument *)
qed.

(* the zero AVX2 state always terminates *)
lemma state_init_avx2_ll : islossless M.__state_init_avx2.
proof.
by conseq state_init_avx2_eq Keccak1600_avx2.state_init_avx2_ll. (* lossless as fips202's __state_init_avx2 (it has no argument) *)
qed.

(* the absorb of n bytes always terminates *)
lemma absorb_N_ll : islossless M.a_N____absorb_avx2.
proof.
conseq absorb_N_eq AN.absorb_avx2_ll => //. (* lossless as fips202's __absorb_avx2 (n bytes) *)
by move=> &1 _; exists arg{1}.              (* run it on the same argument *)
qed.

(* the absorb of 32 bytes always terminates *)
lemma absorb_32_ll : islossless M.a_32____absorb_avx2.
proof.
conseq absorb_32_eq A32.absorb_avx2_ll => //. (* lossless as fips202's __absorb_avx2 (32 bytes) *)
by move=> &1 _; exists arg{1}.                (* run it on the same argument *)
qed.

(* the absorb of len * n bytes always terminates *)
lemma absorb_LENN_ll : islossless M.a_LENN____absorb_avx2.
proof.
conseq absorb_LENN_eq ALENN.absorb_avx2_ll => //. (* lossless as fips202's __absorb_avx2 (len * n bytes) *)
by move=> &1 _; exists arg{1}.                    (* run it on the same argument *)
qed.

(* the absorb of k * n bytes always terminates *)
lemma absorb_KN_ll : islossless M.a_KN____absorb_avx2.
proof.
conseq absorb_KN_eq AKN.absorb_avx2_ll => //. (* lossless as fips202's __absorb_avx2 (k * n bytes) *)
by move=> &1 _; exists arg{1}.                (* run it on the same argument *)
qed.

(* the squeeze of n bytes always terminates *)
lemma squeeze_N_ll : islossless M.a_N____squeeze_avx2.
proof.
conseq squeeze_N_eq AN.squeeze_avx2_ll => //. (* lossless as fips202's __squeeze_avx2 (n bytes) *)
by move=> &1 _; exists arg{1}.                (* run it on the same argument *)
qed.


(* Every parameter set of the family is a SHAKE one ... *)
lemma p_shake : p.`family = SHAKE.
proof.
case: p_family => [|[|[|[|[|]]]]] ->. (* one goal per parameter set *)
- by rewrite /slh_dsa_shake_128s.     (* shake128s: its family field *)
- by rewrite /slh_dsa_shake_128f.     (* shake128f: its family field *)
- by rewrite /slh_dsa_shake_192s.     (* shake192s: its family field *)
- by rewrite /slh_dsa_shake_192f.     (* shake192f: its family field *)
- by rewrite /slh_dsa_shake_256s.     (* shake256s: its family field *)
- by rewrite /slh_dsa_shake_256f.     (* shake256f: its family field *)
qed.

(* ... with n between 16 and 32 bytes, so that the prefixes the hash
   functions absorb (PK.seed, PK.seed || ADRS) fit in one 136-byte block. *)
lemma spx_n_bounds : 16 <= spx_n <= 32.
proof.
rewrite /spx_n.                       (* unfold spx_n to a field of p *)
case: p_family => [|[|[|[|[|]]]]] ->. (* one goal per parameter set *)
- by rewrite /slh_dsa_shake_128s.     (* shake128s: compute *)
- by rewrite /slh_dsa_shake_128f.     (* shake128f: compute *)
- by rewrite /slh_dsa_shake_192s.     (* shake192s: compute *)
- by rewrite /slh_dsa_shake_192f.     (* shake192f: compute *)
- by rewrite /slh_dsa_shake_256s.     (* shake256s: compute *)
- by rewrite /slh_dsa_shake_256f.     (* shake256f: compute *)
qed.

(* ... n is one of 16, 24 and 32 (H_msg and PRF_msg branch on it) ... *)
lemma spx_n_cases : spx_n = 16 \/ spx_n = 24 \/ spx_n = 32.
proof.
rewrite /spx_n.                       (* unfold spx_n to a field of p *)
case: p_family => [|[|[|[|[|]]]]] ->. (* one goal per parameter set *)
- by rewrite /slh_dsa_shake_128s.     (* shake128s: compute *)
- by rewrite /slh_dsa_shake_128f.     (* shake128f: compute *)
- by rewrite /slh_dsa_shake_192s.     (* shake192s: compute *)
- by rewrite /slh_dsa_shake_192f.     (* shake192f: compute *)
- by rewrite /slh_dsa_shake_256s.     (* shake256s: compute *)
- by rewrite /slh_dsa_shake_256f.     (* shake256f: compute *)
qed.

(* ... and the m-byte digest of H_msg fits in one 136-byte block. *)
lemma spx_m_bounds : 0 < spx_m <= 136.
proof.
rewrite /spx_m.                       (* unfold spx_m to a field of p *)
case: p_family => [|[|[|[|[|]]]]] ->. (* one goal per parameter set *)
- by rewrite /slh_dsa_shake_128s.     (* shake128s: compute *)
- by rewrite /slh_dsa_shake_128f.     (* shake128f: compute *)
- by rewrite /slh_dsa_shake_192s.     (* shake192s: compute *)
- by rewrite /slh_dsa_shake_192f.     (* shake192f: compute *)
- by rewrite /slh_dsa_shake_256s.     (* shake256s: compute *)
- by rewrite /slh_dsa_shake_256f.     (* shake256f: compute *)
qed.

(* Bytes of the n-byte arrays: byte t of the list of x ... *)
lemma nth_spx_n (x : W8.t Array_spx_n.t) t :
  0 <= t < spx_n => nth W8.zero (to_list x) t = x.[t].
proof.
move=> ht.                                                                                   (* t is an index of x *)
by rewrite (nth_change_dfl witness) 1:Array_spx_n.size_to_list 1:// Array_spx_n.get_to_list. (* the list of x, at t *)
qed.

(* ... byte t of the 16-byte word loaded from x (n = 16) ... *)
lemma get128_spx_n (x : W8.t Array_spx_n.t) t :
  spx_n = 16 => 0 <= t < 16 =>
  WArray_spx_n.get128_direct (WArray_spx_n.init8 ("_.[_]" x)) 0 \bits8 t = x.[t].
proof.
move=> hn ht.                                                         (* n = 16; t is a byte of the word *)
rewrite /get128_direct W16u8.pack16bE 1:// W16u8.Pack.initiE 1:// /=. (* byte t of the byte view ... *)
by rewrite WArray_spx_n.initiE 1:/#.                                  (* ... which is x.[t] *)
qed.

(* ... and of the 32-byte word loaded from x (n = 32). *)
lemma get256_spx_n (x : W8.t Array_spx_n.t) t :
  spx_n = 32 => 0 <= t < 32 =>
  WArray_spx_n.get256_direct (WArray_spx_n.init8 ("_.[_]" x)) 0 \bits8 t = x.[t].
proof.
move=> hn ht.                                                         (* n = 32; t is a byte of the word *)
rewrite /get256_direct W32u8.pack32bE 1:// W32u8.Pack.initiE 1:// /=. (* byte t of the byte view ... *)
by rewrite WArray_spx_n.initiE 1:/#.                                  (* ... which is x.[t] *)
qed.

(* SHAKE256 with an n-byte output is the sponge of fips202: absorb the
   input with the trail byte 0x1F and rate 136, squeeze n bytes. *)
lemma shake_n (m : bytes) :
  FIPS202_Bytes.shake256 m (8 * spx_n)
  = SQUEEZE1600 136 spx_n (ABSORB1600 (W8.of_int 31) 136 m).
proof.
rewrite FIPS202_Bytes.shake256E.                          (* the byte form of SHAKE256 of fips202 ... *)
by rewrite /SHAKE256 /KECCAK1600 /c512_r8 /SHAKE_DS_BYTE. (* ... is the sponge with rate 136 and trail byte 0x1F *)
qed.

(* The fips202 contracts of the Keccak procedures, carried over to M
   through the equivalences as the losslessness lemmas above. The zero
   state has absorbed nothing ... *)
hoare state_init_avx2_h _r8 :
  M.__state_init_avx2 : 0 < _r8 <= 200 ==> pabsorb_spec_avx2 _r8 [] res.
proof.
conseq state_init_avx2_eq (Keccak1600_avx2.state_init_avx2_h _r8). (* fips202's contract, through the equivalence *)
- by move=> &1 /> *.                                               (* run it with the same (empty) argument *)
- by move=> &1 &2 ->.                                              (* the same result *)
qed.

(* ... absorbing n bytes at the current offset aT of the block extends the
   absorbed list: a partial absorb with trail byte 0, the full absorb
   (padding and last permutation) otherwise ... *)
hoare absorb_N_h _l _buf _tb _r8 :
  M.a_N____absorb_avx2 :
       aT = size _l %% _r8 /\ buf = _buf /\ _RATE8 = _r8 /\ _TRAILB = _tb
    /\ pabsorb_spec_avx2 _r8 _l st /\ 0 <= _tb < 256
    ==>
       if _tb <> 0
       then absorb_spec_avx2 _r8 _tb (_l ++ to_list _buf) res.`1
       else pabsorb_spec_avx2 _r8 (_l ++ to_list _buf) res.`1
            /\ res.`2 = (size _l + spx_n) %% _r8.
proof.
conseq absorb_N_eq (AN.absorb_avx2_h _l _buf _tb _r8). (* fips202's contract, through the equivalence *)
- by move=> &1 /> *; exists arg{1}.                    (* run it on the same argument *)
- by move=> &1 &2 ->.                                  (* the same result *)
qed.

(* ... the same for 32 bytes ... *)
hoare absorb_32_h _l _buf _tb _r8 :
  M.a_32____absorb_avx2 :
       aT = size _l %% _r8 /\ buf = _buf /\ _RATE8 = _r8 /\ _TRAILB = _tb
    /\ pabsorb_spec_avx2 _r8 _l st /\ 0 <= _tb < 256
    ==>
       if _tb <> 0
       then absorb_spec_avx2 _r8 _tb (_l ++ to_list _buf) res.`1
       else pabsorb_spec_avx2 _r8 (_l ++ to_list _buf) res.`1
            /\ res.`2 = (size _l + 32) %% _r8.
proof.
conseq absorb_32_eq (A32.absorb_avx2_h _l _buf _tb _r8). (* fips202's contract, through the equivalence *)
- by move=> &1 /> *; exists arg{1}.                      (* run it on the same argument *)
- by move=> &1 &2 ->.                                    (* the same result *)
qed.

(* ... the same for len * n bytes (the WOTS+ chain ends of T_len) ... *)
hoare absorb_LENN_h _l _buf _tb _r8 :
  M.a_LENN____absorb_avx2 :
       aT = size _l %% _r8 /\ buf = _buf /\ _RATE8 = _r8 /\ _TRAILB = _tb
    /\ pabsorb_spec_avx2 _r8 _l st /\ 0 <= _tb < 256
    ==>
       if _tb <> 0
       then absorb_spec_avx2 _r8 _tb (_l ++ to_list _buf) res.`1
       else pabsorb_spec_avx2 _r8 (_l ++ to_list _buf) res.`1
            /\ res.`2 = (size _l + wots_sig) %% _r8.
proof.
conseq absorb_LENN_eq (ALENN.absorb_avx2_h _l _buf _tb _r8). (* fips202's contract, through the equivalence *)
- by move=> &1 /> *; exists arg{1}.                          (* run it on the same argument *)
- by move=> &1 &2 ->.                                        (* the same result *)
qed.

(* ... and for k * n bytes (the FORS roots of T_k) ... *)
hoare absorb_KN_h _l _buf _tb _r8 :
  M.a_KN____absorb_avx2 :
       aT = size _l %% _r8 /\ buf = _buf /\ _RATE8 = _r8 /\ _TRAILB = _tb
    /\ pabsorb_spec_avx2 _r8 _l st /\ 0 <= _tb < 256
    ==>
       if _tb <> 0
       then absorb_spec_avx2 _r8 _tb (_l ++ to_list _buf) res.`1
       else pabsorb_spec_avx2 _r8 (_l ++ to_list _buf) res.`1
            /\ res.`2 = (size _l + fors_roots) %% _r8.
proof.
conseq absorb_KN_eq (AKN.absorb_avx2_h _l _buf _tb _r8). (* fips202's contract, through the equivalence *)
- by move=> &1 /> *; exists arg{1}.                      (* run it on the same argument *)
- by move=> &1 &2 ->.                                    (* the same result *)
qed.

(* ... and squeezing n bytes from an absorbed state gives the first n
   bytes of the sponge output. *)
hoare squeeze_N_h _buf _st _r8 :
  M.a_N____squeeze_avx2 :
       buf = _buf /\ st = _st /\ _RATE8 = _r8 /\ 0 < _r8 <= 200 /\ stavx2INV _st
    ==>
       res.`2 = Array_spx_n.of_list W8.zero (SQUEEZE1600 _r8 spx_n (stavx2_to_st25 _st)).
proof.
conseq squeeze_N_eq (AN.squeeze_avx2_h _buf _st _r8). (* fips202's contract, through the equivalence *)
- by move=> &1 /> *; exists arg{1}.                   (* run it on the same argument *)
- by move=> &1 &2 -> /> *.                            (* the same output *)
qed.

(* The ADRS lemmas of AdrsT, about this same model M. *)
clone AdrsT.AdrsShakeT as Adrs with theory B <- B.

(* __shake256_consider_permute (permute when the block is full) always
   terminates. *)
lemma consider_permute_ll : islossless M.__shake256_consider_permute.
proof.
proc.                  (* replace the procedure by its body *)
if.                    (* the block is full, or not *)
- wp.                  (* full: reset the offset ... *)
  call keccakf1600_ll. (* ... after Keccak-f, which terminates *)
  skip.                (* nothing before it *)
  done.                (* true implies true *)
- skip.                (* not full: nothing to do *)
  done.                (* true implies true *)
qed.

(* A byte loop `while (off \ult len) { ...; off <- off + 1; ... }`
   brings its variant len - off (as integers) down at every step. *)
lemma ult_incr (x y : W64.t) :
  x \ult y => to_uint y - to_uint (x + W64.one) < to_uint y - to_uint x.
proof.
rewrite W64.ultE.                  (* x < y as integers *)
move=> hlt.                        (* call it hlt *)
rewrite W64.to_uintD_small /=.     (* x + 1 does not wrap around ... *)
- move: (W64.to_uint_cmp y) => /=. (* ... as x < y < 2^64 *)
  smt().                           (* so x + 1 < 2^64 *)
smt().                             (* and then y - (x + 1) < y - x *)
qed.

(* The contracts H_msg and PRF_msg use: the zero state ... *)
hoare state_init_h :
  M.__state_init : true ==> res = st0.
proof.
conseq state_init_eq (Keccak1600_ref.state_init_h 136) => //.                (* fips202's contract, through the equivalence *)
- by move=> &1 _; exists arg{1}.                                             (* run it on the same argument *)
move=> &1 &2 -> [_ ->].                                                      (* the same result, which has absorbed nothing ... *)
by rewrite chunk0 1:// chunkremains_small 1:// bytes2state0 /= addstate_st0. (* ... so it is st0 *)
qed.

(* ... Keccak-f[1600] ... *)
hoare keccakf1600_h _a :
  M._keccakf1600 : a = _a ==> res = keccak_f1600_op _a.
proof.
conseq keccakf1600_eq (Top.Keccakf1600.keccakf1600_h _a). (* fips202's contract, through the equivalence *)
- by move=> &1 /> *; exists arg{1}.                       (* run it on the same argument *)
by move=> &1 &2 ->.                                       (* the same result *)
qed.

(* ... and the permutation of a full block: Keccak-f and offset 0 when
   the offset has reached 136, nothing otherwise. *)
hoare consider_permute_h _st (_o : W64.t) :
  M.__shake256_consider_permute :
    state = _st /\ offset = _o /\ to_uint _o <= 136
    ==>
       res.`1 = (if 136 <= to_uint _o then keccak_f1600_op _st else _st)
    /\ to_uint res.`2 = (if 136 <= to_uint _o then 0 else to_uint _o).
proof.
proc.                          (* replace the procedure by its body *)
if.                            (* the block is full, or not *)
- wp.                          (* full: offset 0 ... *)
  ecall (keccakf1600_h state). (* ... after Keccak-f *)
  skip.                        (* nothing before it *)
  move=> &hr /= [#] -> -> _.   (* the arguments *)
  rewrite W64.uleE /= => h.    (* 136 <= offset as integers *)
  by rewrite h.                (* the full case *)
skip.                          (* not full: nothing to do *)
move=> &hr /= [#] -> -> _.     (* the arguments *)
rewrite W64.uleE /= => h.      (* offset < 136 as integers *)
by rewrite h.                  (* the other case *)
qed.

(* ------------------------------------------------------------------ *)
(* Section 10 / 11.2: PRF_msg(SK.prf, opt_rand, M') with M' = toByte(0, 1)
   || toByte(|ctx|, 1) || ctx || M read from memory: the randomizer R of
   Algorithm 19 line 3. SHAKE256 for SHAKE, HMAC-SHA-256 (n = 16) or HMAC-
   SHA-512 (n = 24, 32) for SHA2.

   formosa-xmss: none (XMSS derives r with its PRF,
   Correctness_Hash.prf_correctness, and has no HMAC); the memory reading is
   the one of hash_message_correct. *)

(* Termination: __PRF_msg always terminates. *)
lemma PRF_msg_terminates : islossless M.__PRF_msg.
proof.
proc.                                                   (* replace the procedure by its body *)
inline M.pRF_msg.                                       (* inline the hash function it wraps *)
wp.                                                     (* the copy of the result terminates *)
seq 28 : true 1%r 1%r 0%r _ => //.                      (* split off the code up to the last permutation *)
- call keccakf1600_ll.                                  (* the final permutation terminates (fips202) *)
  wp.                                                   (* XOR 0x80 into byte 135 *)
  call consider_permute_ll.                             (* permute if the block is full: terminates *)
  wp.                                                   (* XOR the trail byte 0x1F *)
  call consider_permute_ll.                             (* permute if the block is full: terminates *)
  while (true) (to_uint msg_len0 - to_uint msg_offset). (* the message loop: variant msg_len0 - msg_offset, as integers *)
  + move=> z.                                           (* the body; z is the variant before it *)
    wp.                                                 (* the byte XOR and the counter steps *)
    if.                                                 (* a full block first: permute, or not *)
    * wp.                                               (* permute ... *)
      call keccakf1600_ll.                              (* ... with Keccak-f, which terminates (fips202) *)
      auto.                                             (* the rest of the body *)
      smt(ult_incr).                                    (* msg_offset < msg_len0, so msg_offset + 1 shrinks the variant *)
    * auto.                                             (* no permutation: the rest of the body *)
      smt(ult_incr).                                    (* msg_offset < msg_len0, so msg_offset + 1 shrinks the variant *)
  wp.                                                   (* msg_offset <- 0 *)
  while (true) (to_uint ctx_len0 - to_uint ctx_offset). (* the context loop: variant ctx_len0 - ctx_offset, as integers *)
  + move=> z.                                           (* the body; z is the variant before it *)
    wp.                                                 (* the byte XOR and the counter steps *)
    if.                                                 (* a full block first: permute, or not *)
    * wp.                                               (* permute ... *)
      call keccakf1600_ll.                              (* ... with Keccak-f, which terminates (fips202) *)
      auto.                                             (* the rest of the body *)
      smt(ult_incr).                                    (* ctx_offset < ctx_len0, so ctx_offset + 1 shrinks the variant *)
    * auto.                                             (* no permutation: the rest of the body *)
      smt(ult_incr).                                    (* ctx_offset < ctx_len0, so ctx_offset + 1 shrinks the variant *)
  wp.                                                   (* ctx_offset <- 0 *)
  conseq (_ : true ==> true).                           (* forget the loop exit conditions ... *)
  + smt(W64.ultE).                                      (* ... which hold once the variants are <= 0 *)
  seq 16 : true 1%r 1%r 0%r _ => //.                    (* split off the code up to __state_init *)
  + call state_init_ll.                                 (* the zero state: terminates (fips202) *)
    auto.                                               (* the argument copies before it terminate *)
  if.                                                   (* write the prefix SK.prf || opt_rand || 0 || |ctx|: n = 16 ... *)
  + auto.                                               (* ... with two 16-byte writes *)
  if.                                                   (* n = 24 ... *)
  + wp.                                                 (* ... with the two byte writes and the offset after the loops *)
    while (true) (24 - i).                              (* copy opt_rand byte by byte: variant 24 - i *)
    * move=> z.                                         (* the body; z is the variant before it *)
      auto.                                             (* one byte; i grows by 1 *)
      smt().                                            (* so 24 - i shrinks *)
    wp.                                                 (* i <- 0 *)
    while (true) (24 - i).                              (* copy SK.prf byte by byte: variant 24 - i *)
    * move=> z.                                         (* the body; z is the variant before it *)
      auto.                                             (* one byte; i grows by 1 *)
      smt().                                            (* so 24 - i shrinks *)
    auto.                                               (* i <- 0 *)
    smt().                                              (* the variant is <= 0 once i >= 24 *)
  auto.                                                 (* n = 32: two 32-byte writes *)
if.                                                     (* read the n output bytes: n = 16 ... *)
- auto.                                                 (* ... as one 16-byte read *)
if.                                                     (* n = 24 ... *)
- wp.                                                   (* ... byte by byte *)
  while (true) (24 - i).                                (* copy the output byte by byte: variant 24 - i *)
  + move=> z.                                           (* the body; z is the variant before it *)
    auto.                                               (* one byte; i grows by 1 *)
    smt().                                              (* so 24 - i shrinks *)
  auto.                                                 (* i <- 0 *)
  smt().                                                (* the variant is <= 0 once i >= 24 *)
auto.                                                   (* n = 32: one 32-byte read *)
qed.

(* Correctness: if __PRF_msg terminates, its result is the one of the
   specification (partial correctness). *)
lemma PRF_msg_correct (_sk_prf _opt_rand _msg : bytes) :
  hoare [ M.__PRF_msg :
       to_list skprf = _sk_prf
    /\ to_list optrand = _opt_rand
    /\ ctx_msg Glob.mem ctx_ptr ctx_len msg_ptr msg_len = _msg
    /\ to_uint ctx_len <= 255
    /\ to_uint ctx_ptr + to_uint ctx_len < W64.modulus
    /\ to_uint msg_ptr + to_uint msg_len < W64.modulus
    ==>
       to_list res = PRF_msg R.p _sk_prf _opt_rand _msg ].
proof.
proc.                                                                                                      (* replace the procedure by its body *)
inline M.pRF_msg.                                                                                          (* inline the hash function it wraps *)
sp.                                                                                                        (* the argument copies *)
seq 1 : (to_list skprf0 = _sk_prf /\ to_list optrand0 = _opt_rand                                          (* first the zero state *)
      /\ ctx_msg Glob.mem ctx_ptr0 ctx_len0 msg_ptr0 msg_len0 = _msg
      /\ to_uint ctx_len0 <= 255
      /\ to_uint ctx_ptr0 + to_uint ctx_len0 < W64.modulus
      /\ to_uint msg_ptr0 + to_uint msg_len0 < W64.modulus
      /\ state = st0).
- call state_init_h.                                                                                       (* __state_init gives st0 *)
  by auto.                                                                                                 (* the rest is kept *)
seq 1 : (to_list skprf0 = _sk_prf /\ to_list optrand0 = _opt_rand                                          (* then the prefix SK.prf || opt_rand || 0 || |ctx| *)
      /\ ctx_msg Glob.mem ctx_ptr0 ctx_len0 msg_ptr0 msg_len0 = _msg
      /\ to_uint ctx_len0 <= 255
      /\ to_uint ctx_ptr0 + to_uint ctx_len0 < W64.modulus
      /\ to_uint msg_ptr0 + to_uint msg_len0 < W64.modulus
      /\ qprefix (_sk_prf ++ _opt_rand ++ [W8.zero; truncateu8 ctx_len0]) (2 * spx_n + 2) state
      /\ to_uint state_offset = 2 * spx_n + 2).
- if.                                                                                                      (* n = 16: 16-byte stores *)
  + auto.                                                                                                  (* the stores, as a state term *)
    move=> &hr [#] hr hs hm hc hcp hmp -> hn /=.                                                           (* the zero state; n = 16 *)
    have hsr : size _sk_prf = 16 by rewrite -hr Array_spx_n.size_to_list.                                  (* SK.prf has 16 bytes *)
    have hss : size _opt_rand = 16 by rewrite -hs Array_spx_n.size_to_list.                                (* opt_rand has 16 bytes *)
    rewrite hn /=.                                                                                         (* 2 * 16 + 2 = 34 *)
    do 6! (split; 1: done).                                                                                (* the kept facts *)
    apply (qprefix_set8 _ 33) => //.                                                                       (* byte 33 is |ctx| ... *)
    - by rewrite !nth_cat !size_cat hsr hss.                                                               (* byte 33 of the prefix *)
    apply (qprefix_set8 _ 32) => //.                                                                       (* ... byte 32 is 0 ... *)
    - by rewrite !nth_cat !size_cat hsr hss.                                                               (* byte 32 of the prefix *)
    apply (qprefix_set128 _ 16) => //.                                                                     (* ... then opt_rand ... *)
    - move=> t ht.                                                                                         (* byte t of the word *)
      rewrite get128_spx_n 1,2:/# !nth_cat !size_cat hsr hss /=.                                           (* is opt_rand.[t] ... *)
      rewrite (_ : 16 + t < 32) 1:/# (_ : !(16 + t < 16)) 1:/# /=.                                         (* ... and byte 16 + t of the prefix *)
      by rewrite -hs nth_spx_n 1:/#.                                                                       (* the same *)
    apply (qprefix_set128 _ 0) => //.                                                                      (* ... and SK.prf *)
    - move=> t ht.                                                                                         (* byte t of the word *)
      rewrite get128_spx_n 1,2:/# !nth_cat !size_cat hsr hss /=.                                           (* is SK.prf.[t] ... *)
      rewrite (_ : t < 32) 1:/# (_ : t < 16) 1:/# /=.                                                      (* ... and byte t of the prefix *)
      by rewrite -hr nth_spx_n 1:/#.                                                                       (* the same *)
    exact qprefix0.                                                                                        (* into the zero state *)
  if.                                                                                                      (* n = 24: byte loops *)
  + seq 2 : (to_list skprf0 = _sk_prf /\ to_list optrand0 = _opt_rand                                      (* first SK.prf ... *)
          /\ ctx_msg Glob.mem ctx_ptr0 ctx_len0 msg_ptr0 msg_len0 = _msg
          /\ to_uint ctx_len0 <= 255
          /\ to_uint ctx_ptr0 + to_uint ctx_len0 < W64.modulus
          /\ to_uint msg_ptr0 + to_uint msg_len0 < W64.modulus
          /\ spx_n = 24
          /\ qprefix (_sk_prf ++ _opt_rand ++ [W8.zero; truncateu8 ctx_len0]) 24 state).
    * while (to_list skprf0 = _sk_prf /\ to_list optrand0 = _opt_rand                                      (* bytes 0 .. i - 1 are written *)
          /\ ctx_msg Glob.mem ctx_ptr0 ctx_len0 msg_ptr0 msg_len0 = _msg
          /\ to_uint ctx_len0 <= 255
          /\ to_uint ctx_ptr0 + to_uint ctx_len0 < W64.modulus
          /\ to_uint msg_ptr0 + to_uint msg_len0 < W64.modulus
          /\ spx_n = 24 /\ 0 <= i <= 24
          /\ qprefix (_sk_prf ++ _opt_rand ++ [W8.zero; truncateu8 ctx_len0]) i state).
      - auto.                                                                                              (* one byte *)
        move=> &hr [#] hr hs hm hc hcp hmp hn hi0 hi1 hq hlt /=.                                           (* the invariant, i < 24 *)
        do 7! (split; 1: done).                                                                            (* the kept facts *)
        split; 1: smt().                                                                                   (* i + 1 <= 24 *)
        apply (qprefix_set8 _ (i{hr} + 0)) => //.                                                          (* byte i is SK.prf.[i] ... *)
        + smt().                                                                                           (* inside the state *)
        rewrite /= !nth_cat !size_cat -hr -hs !Array_spx_n.size_to_list hn /=.                             (* ... byte i of the prefix ... *)
        rewrite (_ : i{hr} < 48) 1:/# hlt /=.                                                              (* ... which is in SK.prf *)
        by rewrite nth_spx_n 1:/#.                                                                         (* the same *)
      - auto.                                                                                              (* i <- 0, and the exit *)
        move=> &hr [#] hr hs hm hc hcp hmp -> _ hn /=.                                                     (* the zero state *)
        rewrite hr hs hm hc hcp hmp hn /= qprefix0 /=.                                                     (* holds no byte yet *)
        move=> i st hi [#] hi0 hi1 hq.                                                                     (* at the exit ... *)
        by rewrite (_ : 24 = i) 1:/#.                                                                      (* ... i = 24 *)
    wp.                                                                                                    (* the last two bytes, after ... *)
    while (to_list skprf0 = _sk_prf /\ to_list optrand0 = _opt_rand                                        (* ... opt_rand: bytes 0 .. 24 + i - 1 *)
        /\ ctx_msg Glob.mem ctx_ptr0 ctx_len0 msg_ptr0 msg_len0 = _msg
        /\ to_uint ctx_len0 <= 255
        /\ to_uint ctx_ptr0 + to_uint ctx_len0 < W64.modulus
        /\ to_uint msg_ptr0 + to_uint msg_len0 < W64.modulus
        /\ spx_n = 24 /\ 0 <= i <= 24
        /\ qprefix (_sk_prf ++ _opt_rand ++ [W8.zero; truncateu8 ctx_len0]) (24 + i) state).
    * auto.                                                                                                (* one byte *)
      move=> &hr [#] hr hs hm hc hcp hmp hn hi0 hi1 hq hlt /=.                                             (* the invariant, i < 24 *)
      do 7! (split; 1: done).                                                                              (* the kept facts *)
      split; 1: smt().                                                                                     (* i + 1 <= 24 *)
      apply (qprefix_set8 _ (i{hr} + 24)) => //.                                                           (* byte 24 + i is opt_rand.[i] ... *)
      - smt().                                                                                             (* inside the state *)
      - rewrite /= !nth_cat !size_cat -hr -hs !Array_spx_n.size_to_list hn /=.                             (* ... byte 24 + i of the prefix ... *)
        rewrite (_ : i{hr} + 24 < 48) 1:/# (_ : !(i{hr} + 24 < 24)) 1:/# /=.                               (* ... which is in opt_rand *)
        by rewrite nth_spx_n 1:/#.                                                                         (* the same *)
      by rewrite addzC.                                                                                    (* 24 + i = i + 24 *)
    auto.                                                                                                  (* i <- 0, the exit, the last two bytes *)
    move=> &hr [#] hr hs hm hc hcp hmp hn hq /=.                                                           (* SK.prf is written *)
    rewrite hr hs hm hc hcp hmp hn /= hq /=.                                                               (* the invariant at i = 0 *)
    move=> i st hi [#] hi0 hi1 hq'.                                                                        (* at the exit, i = 24 *)
    have hsz : size (_sk_prf ++ _opt_rand) = 48.                                                           (* SK.prf || opt_rand has 48 bytes *)
    * by rewrite !size_cat -hr -hs !Array_spx_n.size_to_list hn.                                           (* 2 * 24 *)
    apply (qprefix_set8 _ 49) => //.                                                                       (* byte 49 is |ctx| ... *)
    * by rewrite nth_cat hsz.                                                                              (* byte 49 of the prefix *)
    apply (qprefix_set8 _ 48) => //.                                                                       (* ... byte 48 is 0 ... *)
    * by rewrite nth_cat hsz.                                                                              (* byte 48 of the prefix *)
    by rewrite (_ : 48 = 24 + i) 1:/#.                                                                     (* ... after the 48 bytes of the loops *)
  if.                                                                                                      (* n = 32: 32-byte stores *)
  + auto.                                                                                                  (* the stores, as a state term *)
    move=> &hr [#] hr hs hm hc hcp hmp -> _ _ hn /=.                                                       (* the zero state; n = 32 *)
    have hsr : size _sk_prf = 32 by rewrite -hr Array_spx_n.size_to_list.                                  (* SK.prf has 32 bytes *)
    have hss : size _opt_rand = 32 by rewrite -hs Array_spx_n.size_to_list.                                (* opt_rand has 32 bytes *)
    rewrite hn /=.                                                                                         (* 2 * 32 + 2 = 66 *)
    do 6! (split; 1: done).                                                                                (* the kept facts *)
    apply (qprefix_set8 _ 65) => //.                                                                       (* byte 65 is |ctx| ... *)
    - by rewrite !nth_cat !size_cat hsr hss.                                                               (* byte 65 of the prefix *)
    apply (qprefix_set8 _ 64) => //.                                                                       (* ... byte 64 is 0 ... *)
    - by rewrite !nth_cat !size_cat hsr hss.                                                               (* byte 64 of the prefix *)
    apply (qprefix_set256 _ 32) => //.                                                                     (* ... then opt_rand ... *)
    - move=> t ht.                                                                                         (* byte t of the word *)
      rewrite get256_spx_n 1,2:/# !nth_cat !size_cat hsr hss /=.                                           (* is opt_rand.[t] ... *)
      rewrite (_ : 32 + t < 64) 1:/# (_ : !(32 + t < 32)) 1:/# /=.                                         (* ... and byte 32 + t of the prefix *)
      by rewrite -hs nth_spx_n 1:/#.                                                                       (* the same *)
    apply (qprefix_set256 _ 0) => //.                                                                      (* ... and SK.prf *)
    - move=> t ht.                                                                                         (* byte t of the word *)
      rewrite get256_spx_n 1,2:/# !nth_cat !size_cat hsr hss /=.                                           (* is SK.prf.[t] ... *)
      rewrite (_ : t < 64) 1:/# (_ : t < 32) 1:/# /=.                                                      (* ... and byte t of the prefix *)
      by rewrite -hr nth_spx_n 1:/#.                                                                       (* the same *)
    exact qprefix0.                                                                                        (* into the zero state *)
  skip.                                                                                                    (* no other n *)
  smt(spx_n_cases).                                                                                        (* n is 16, 24 or 32 *)
seq 3 : (ctx_msg Glob.mem ctx_ptr0 ctx_len0 msg_ptr0 msg_len0 = _msg                                       (* then ctx: the prefix and ctx are absorbed *)
      /\ to_uint ctx_len0 <= 255
      /\ to_uint ctx_ptr0 + to_uint ctx_len0 < W64.modulus
      /\ to_uint msg_ptr0 + to_uint msg_len0 < W64.modulus
      /\ labsorb (_sk_prf ++ _opt_rand ++ [W8.zero; truncateu8 ctx_len0]
                  ++ memread Glob.mem (to_uint ctx_ptr0) (to_uint ctx_len0)) state (to_uint state_offset)).
- while (ctx_msg Glob.mem ctx_ptr0 ctx_len0 msg_ptr0 msg_len0 = _msg                                       (* the first ctx_offset bytes of ctx are absorbed *)
      /\ to_uint ctx_len0 <= 255
      /\ to_uint ctx_ptr0 + to_uint ctx_len0 < W64.modulus
      /\ to_uint msg_ptr0 + to_uint msg_len0 < W64.modulus
      /\ to_uint ctx_offset <= to_uint ctx_len0
      /\ labsorb (_sk_prf ++ _opt_rand ++ [W8.zero; truncateu8 ctx_len0]
                  ++ memread Glob.mem (to_uint ctx_ptr0) (to_uint ctx_offset)) state (to_uint state_offset)).
  + wp.                                                                                                    (* absorb one byte, after ... *)
    if.                                                                                                    (* ... permuting a full block *)
    * wp.                                                                                                  (* full: offset 0 ... *)
      ecall (keccakf1600_h state).                                                                         (* ... after Keccak-f *)
      auto.                                                                                                (* and the byte *)
      move=> &hr [#] hm hc hcp hmp hco hl hlt hfull st -> /=.                                              (* the invariant; the block is full *)
      move: hlt hfull; rewrite W64.ultE W64.uleE /= => hlt hfull.                                          (* the tests as integers *)
      have ho : to_uint (ctx_offset{hr} + W64.one) = to_uint ctx_offset{hr} + 1.                           (* the offset grows by 1 *)
      - by rewrite W64.to_uintD_small /= /#.                                                               (* no wrap around (|ctx| <= 255) *)
      have hp : to_uint (ctx_ptr0{hr} + ctx_offset{hr}) = to_uint ctx_ptr0{hr} + to_uint ctx_offset{hr}.   (* the address of the byte *)
      - by rewrite W64.to_uintD_small 1:/#.                                                                (* no wrap around *)
      do 4! (split; 1: done).                                                                              (* the kept facts *)
      split; 1: smt().                                                                                     (* the offset stays in ctx *)
      have hc0 := W64.to_uint_cmp ctx_offset{hr}.                                                          (* the offset is nonnegative *)
      rewrite ho memreadS 1:/# -cats1 !catA hp.                                                            (* ctx so far, then the new byte *)
      rewrite set8_addstate_at 1://.                                                                       (* the store XORs the byte in at 0 *)
      have := labsorb_step _ _ _ (loadW8 Glob.mem{hr} (to_uint ctx_ptr0{hr} + to_uint ctx_offset{hr})) hl. (* one lazy absorb step *)
      by rewrite hfull.                                                                                    (* with a full block *)
    * auto.                                                                                                (* not full: the byte *)
      move=> &hr [#] hm hc hcp hmp hco hl hlt hfull /=.                                                    (* the invariant; the block is not full *)
      move: hlt hfull; rewrite W64.ultE W64.uleE /= => hlt hfull.                                          (* the tests as integers *)
      have hc0 := W64.to_uint_cmp ctx_offset{hr}.                                                          (* the offset is nonnegative *)
      have [_ [hoff _]] := hl.                                                                             (* the state offset is at most 136 *)
      have ho : to_uint (ctx_offset{hr} + W64.one) = to_uint ctx_offset{hr} + 1.                           (* the offset grows by 1 *)
      - by rewrite W64.to_uintD_small /= /#.                                                               (* no wrap around (|ctx| <= 255) *)
      have hp : to_uint (ctx_ptr0{hr} + ctx_offset{hr}) = to_uint ctx_ptr0{hr} + to_uint ctx_offset{hr}.   (* the address of the byte *)
      - by rewrite W64.to_uintD_small 1:/#.                                                                (* no wrap around *)
      have hso : to_uint (state_offset{hr} + W64.one) = to_uint state_offset{hr} + 1.                      (* the state offset grows by 1 *)
      - by rewrite W64.to_uintD_small /= /#.                                                               (* below 136 *)
      do 4! (split; 1: done).                                                                              (* the kept facts *)
      split; 1: smt().                                                                                     (* the offset stays in ctx *)
      rewrite ho memreadS 1:/# -cats1 !catA hp hso.                                                        (* ctx so far, then the new byte *)
      rewrite set8_addstate_at 1:/#.                                                                       (* the store XORs the byte in at the offset *)
      have := labsorb_step _ _ _ (loadW8 Glob.mem{hr} (to_uint ctx_ptr0{hr} + to_uint ctx_offset{hr})) hl. (* one lazy absorb step *)
      by rewrite hfull.                                                                                    (* with a block that is not full *)
  + auto.                                                                                                  (* ctx_offset <- 0, and the exit *)
    move=> &hr [#] hr hs hm hc hcp hmp hq hso /=.                                                          (* the prefix is written *)
    have hn := spx_n_bounds.                                                                               (* 16 <= n <= 32 *)
    have hsz : size (_sk_prf ++ _opt_rand ++ [W8.zero; truncateu8 ctx_len0{hr}]) = 2 * spx_n + 2.          (* the size of the prefix *)
    - by rewrite !size_cat -hr -hs !Array_spx_n.size_to_list /= /#.                                        (* 2 n + 2 *)
    rewrite hm hc hcp hmp /=.                                                                              (* the kept facts *)
    split.                                                                                                 (* the invariant at 0, and the exit *)
    - split; 1: smt(W64.to_uint_cmp).                                                                      (* 0 <= |ctx| *)
      rewrite cats0 hso -hsz.                                                                              (* no byte of ctx yet *)
      apply qprefix_labsorb; 1: smt().                                                                     (* the written prefix is absorbed *)
      by rewrite hsz.                                                                                      (* all of it *)
    move=> co st so.                                                                                       (* at the exit ... *)
    rewrite W64.ultE /= => hge [hle hl].                                                                   (* ... ctx_offset = |ctx| ... *)
    by rewrite (_ : to_uint ctx_len0{hr} = to_uint co) 1:/#.                                               (* ... so all of ctx is absorbed *)
seq 3 : (ctx_msg Glob.mem ctx_ptr0 ctx_len0 msg_ptr0 msg_len0 = _msg                                       (* then M: prefix, ctx and M are absorbed *)
      /\ to_uint ctx_len0 <= 255
      /\ labsorb (_sk_prf ++ _opt_rand ++ [W8.zero; truncateu8 ctx_len0]
                  ++ memread Glob.mem (to_uint ctx_ptr0) (to_uint ctx_len0)
                  ++ memread Glob.mem (to_uint msg_ptr0) (to_uint msg_len0)) state (to_uint state_offset)).
- while (ctx_msg Glob.mem ctx_ptr0 ctx_len0 msg_ptr0 msg_len0 = _msg                                       (* the first msg_offset bytes of M are absorbed *)
      /\ to_uint ctx_len0 <= 255
      /\ to_uint msg_ptr0 + to_uint msg_len0 < W64.modulus
      /\ to_uint msg_offset <= to_uint msg_len0
      /\ labsorb (_sk_prf ++ _opt_rand ++ [W8.zero; truncateu8 ctx_len0]
                  ++ memread Glob.mem (to_uint ctx_ptr0) (to_uint ctx_len0)
                  ++ memread Glob.mem (to_uint msg_ptr0) (to_uint msg_offset)) state (to_uint state_offset)).
  + wp.                                                                                                    (* absorb one byte, after ... *)
    if.                                                                                                    (* ... permuting a full block *)
    * wp.                                                                                                  (* full: offset 0 ... *)
      ecall (keccakf1600_h state).                                                                         (* ... after Keccak-f *)
      auto.                                                                                                (* and the byte *)
      move=> &hr [#] hm hc hmp hmo hl hlt hfull st -> /=.                                                  (* the invariant; the block is full *)
      move: hlt hfull; rewrite W64.ultE W64.uleE /= => hlt hfull.                                          (* the tests as integers *)
      have hc0 := W64.to_uint_cmp msg_offset{hr}.                                                          (* the offset is nonnegative *)
      have ho : to_uint (msg_offset{hr} + W64.one) = to_uint msg_offset{hr} + 1.                           (* the offset grows by 1 *)
      - by rewrite W64.to_uintD_small /=; smt(W64.to_uint_cmp).                                            (* no wrap around (offset < |M|) *)
      have hp : to_uint (msg_ptr0{hr} + msg_offset{hr}) = to_uint msg_ptr0{hr} + to_uint msg_offset{hr}.   (* the address of the byte *)
      - by rewrite W64.to_uintD_small 1:/#.                                                                (* no wrap around *)
      do 3! (split; 1: done).                                                                              (* the kept facts *)
      split; 1: smt().                                                                                     (* the offset stays in M *)
      rewrite ho memreadS 1:/# -cats1 !catA hp.                                                            (* M so far, then the new byte *)
      rewrite set8_addstate_at 1://.                                                                       (* the store XORs the byte in at 0 *)
      have := labsorb_step _ _ _ (loadW8 Glob.mem{hr} (to_uint msg_ptr0{hr} + to_uint msg_offset{hr})) hl. (* one lazy absorb step *)
      by rewrite hfull.                                                                                    (* with a full block *)
    * auto.                                                                                                (* not full: the byte *)
      move=> &hr [#] hm hc hmp hmo hl hlt hfull /=.                                                        (* the invariant; the block is not full *)
      move: hlt hfull; rewrite W64.ultE W64.uleE /= => hlt hfull.                                          (* the tests as integers *)
      have hc0 := W64.to_uint_cmp msg_offset{hr}.                                                          (* the offset is nonnegative *)
      have [_ [hoff _]] := hl.                                                                             (* the state offset is at most 136 *)
      have ho : to_uint (msg_offset{hr} + W64.one) = to_uint msg_offset{hr} + 1.                           (* the offset grows by 1 *)
      - by rewrite W64.to_uintD_small /=; smt(W64.to_uint_cmp).                                            (* no wrap around (offset < |M|) *)
      have hp : to_uint (msg_ptr0{hr} + msg_offset{hr}) = to_uint msg_ptr0{hr} + to_uint msg_offset{hr}.   (* the address of the byte *)
      - by rewrite W64.to_uintD_small 1:/#.                                                                (* no wrap around *)
      have hso : to_uint (state_offset{hr} + W64.one) = to_uint state_offset{hr} + 1.                      (* the state offset grows by 1 *)
      - by rewrite W64.to_uintD_small /= /#.                                                               (* below 136 *)
      do 3! (split; 1: done).                                                                              (* the kept facts *)
      split; 1: smt().                                                                                     (* the offset stays in M *)
      rewrite ho memreadS 1:/# -cats1 !catA hp hso.                                                        (* M so far, then the new byte *)
      rewrite set8_addstate_at 1:/#.                                                                       (* the store XORs the byte in at the offset *)
      have := labsorb_step _ _ _ (loadW8 Glob.mem{hr} (to_uint msg_ptr0{hr} + to_uint msg_offset{hr})) hl. (* one lazy absorb step *)
      by rewrite hfull.                                                                                    (* with a block that is not full *)
  + auto.                                                                                                  (* msg_offset <- 0, and the exit *)
    move=> &hr [#] hm hc hcp hmp hl /=.                                                                    (* prefix and ctx are absorbed *)
    split.                                                                                                 (* the invariant at 0, and the exit *)
    - rewrite cats0 hm hc hmp hl /=.                                                                       (* no byte of M yet *)
      smt(W64.to_uint_cmp).                                                                                (* 0 <= |M| *)
    move=> mo st so.                                                                                       (* at the exit ... *)
    rewrite W64.ultE /= => hge [#] _ _ _ hle hl'.                                                          (* ... msg_offset = |M| ... *)
    by rewrite hm hc /= (_ : to_uint msg_len0{hr} = to_uint mo) 1:/#.                                      (* ... so all of M is absorbed *)
seq 5 : (ctx_msg Glob.mem ctx_ptr0 ctx_len0 msg_ptr0 msg_len0 = _msg                                       (* then the padding and the permutation *)
      /\ to_uint ctx_len0 <= 255
      /\ state = keccak_f1600_op (ABSORB1600 (W8.of_int 31) 136
                  (_sk_prf ++ _opt_rand ++ [W8.zero; truncateu8 ctx_len0]
                   ++ memread Glob.mem (to_uint ctx_ptr0) (to_uint ctx_len0)
                   ++ memread Glob.mem (to_uint msg_ptr0) (to_uint msg_len0)))).
- ecall (keccakf1600_h state).                                                                             (* Keccak-f ... *)
  wp.                                                                                                      (* ... after the rate bit 0x80 ... *)
  ecall (consider_permute_h state state_offset).                                                           (* ... after the second permute check ... *)
  wp.                                                                                                      (* ... after the trail byte 0x1F ... *)
  ecall (consider_permute_h state state_offset).                                                           (* ... after the first permute check *)
  skip.                                                                                                    (* nothing before *)
  move=> &hr [#] hm hc hl /=.                                                                              (* everything is absorbed *)
  have [_ [hoff _]] := hl.                                                                                 (* the state offset ... *)
  have hm136 : 0 <= (size (_sk_prf ++ _opt_rand ++ [W8.zero; truncateu8 ctx_len0{hr}] ++                   (* ... is between 1 and 136 *)
         memread Glob.mem{hr} (to_uint ctx_ptr0{hr}) (to_uint ctx_len0{hr}) ++
         memread Glob.mem{hr} (to_uint msg_ptr0{hr}) (to_uint msg_len0{hr})) - 1) %% 136 < 136.
  - smt(modz_ge0 ltz_pmod).                                                                                (* a residue mod 136 *)
  split; 1: smt().                                                                                         (* so at most 136 *)
  move=> _ [st1 o1] [/= h1 h2].                                                                            (* after the first check, below 136 ... *)
  split; 1: smt().                                                                                         (* ... so at most 136 *)
  move=> _ [st2 o2] [/= h3 _] st3 ->.                                                                      (* the second check, the rate bit, Keccak-f *)
  rewrite hm hc /=.                                                                                        (* the kept facts *)
  rewrite (_ : !(136 <= to_uint o1)) 1:/# /= in h3.                                                        (* the second check does nothing *)
  rewrite addratebit_set8 h3 set8_addstate_at 1:/# h1 h2.                                                  (* the trail byte and the rate bit, as XORs *)
  by rewrite (labsorb_finish _ _ _ hl).                                                                    (* the absorb of the sponge *)
seq 1 : (ctx_msg Glob.mem ctx_ptr0 ctx_len0 msg_ptr0 msg_len0 = _msg                                       (* then the copy of the n output bytes *)
      /\ to_uint ctx_len0 <= 255
      /\ forall k, 0 <= k < spx_n => out0.[k] = (stbytes (keccak_f1600_op (ABSORB1600 (W8.of_int 31) 136
                  (_sk_prf ++ _opt_rand ++ [W8.zero; truncateu8 ctx_len0]
                   ++ memread Glob.mem (to_uint ctx_ptr0) (to_uint ctx_len0)
                   ++ memread Glob.mem (to_uint msg_ptr0) (to_uint msg_len0))))).[k]).
- if.                                                                                                      (* n = 16: one 16-byte word *)
  + auto.                                                                                                  (* the copy, as an array term *)
    move=> &hr [#] hm hc -> hn /=.                                                                         (* the permuted state; n = 16 *)
    rewrite hm hc /=.                                                                                      (* the kept facts *)
    move=> k hk.                                                                                           (* byte k of the result ... *)
    rewrite Array_spx_n.initiE 1:// /= WArray_spx_n.get8_set128_directE 1,2:/# /=.                         (* ... is byte k of the word ... *)
    by rewrite (_ : 0 <= k < 16) 1:/# /= get128_bits8 1:/#.                                                (* ... which is byte k of the state *)
  if.                                                                                                      (* n = 24: a byte loop *)
  + while (ctx_msg Glob.mem ctx_ptr0 ctx_len0 msg_ptr0 msg_len0 = _msg                                     (* bytes 0 .. i - 1 are copied *)
        /\ to_uint ctx_len0 <= 255
        /\ state = keccak_f1600_op (ABSORB1600 (W8.of_int 31) 136
                    (_sk_prf ++ _opt_rand ++ [W8.zero; truncateu8 ctx_len0]
                     ++ memread Glob.mem (to_uint ctx_ptr0) (to_uint ctx_len0)
                     ++ memread Glob.mem (to_uint msg_ptr0) (to_uint msg_len0)))
        /\ spx_n = 24 /\ 0 <= i <= 24
        /\ forall k, 0 <= k < i => out0.[k] = (stbytes state).[k]).
    * auto.                                                                                                (* one byte *)
      move=> &hr [#] hm hc hst hn hi0 hi1 hk hlt /=.                                                       (* the invariant, i < 24 *)
      do 4! (split; 1: done).                                                                              (* the kept facts *)
      split; 1: smt().                                                                                     (* i + 1 <= 24 *)
      move=> k hk'.                                                                                        (* byte k ... *)
      rewrite Array_spx_n.get_setE 1:/#.                                                                   (* ... is the new one or an old one *)
      case: (k = i{hr}) => hki.                                                                            (* which? *)
      - by rewrite hki /get8.                                                                              (* the new one: byte i of the state *)
      by rewrite hk 1:/#.                                                                                  (* an old one: as before *)
    auto.                                                                                                  (* i <- 0, and the exit *)
    move=> &hr [#] hm hc hst _ hn /=.                                                                      (* the permuted state; n = 24 *)
    rewrite hm hc hst hn /=.                                                                               (* the kept facts *)
    split; 1: smt().                                                                                       (* the invariant at 0 *)
    move=> i o hi [#] hi0 hi1 hk.                                                                          (* at the exit, i = 24 ... *)
    move=> k hk'.                                                                                          (* ... so every byte k < n ... *)
    by rewrite hk 1:/#.                                                                                    (* ... is copied *)
  if.                                                                                                      (* n = 32: one 32-byte word *)
  + auto.                                                                                                  (* the copy, as an array term *)
    move=> &hr [#] hm hc -> _ _ hn /=.                                                                     (* the permuted state; n = 32 *)
    rewrite hm hc /=.                                                                                      (* the kept facts *)
    move=> k hk.                                                                                           (* byte k of the result ... *)
    rewrite Array_spx_n.initiE 1:// /= WArray_spx_n.get8_set256_directE 1,2:/# /=.                         (* ... is byte k of the word ... *)
    by rewrite (_ : 0 <= k < 32) 1:/# /= get256_bits8 1:/#.                                                (* ... which is byte k of the state *)
  skip.                                                                                                    (* no other n *)
  smt(spx_n_cases).                                                                                        (* n is 16, 24 or 32 *)
auto.                                                                                                      (* the result copies *)
move=> &hr [#] hm hc hk /=.                                                                                (* the copied bytes *)
have hn := spx_n_bounds.                                                                                   (* 16 <= n <= 32 *)
rewrite /PRF_msg p_shake /= -/spx_n shake256_sponge.                                                       (* the specification is the sponge *)
have hcl := W64.to_uint_cmp ctx_len0{hr}.                                                                  (* |ctx| is nonnegative *)
rewrite -hm /ctx_msg /pure_message !toByte1 size_memread 1:/#.                                             (* M' = 0 || |ctx| || ctx || M *)
rewrite /truncateu8 in hk.                                                                                 (* the byte |ctx| *)
rewrite /=.                                                                                                (* as a list *)
apply (eq_from_nth W8.zero).                                                                               (* compare bytewise *)
- by rewrite Array_spx_n.size_to_list size_SQUEEZE1600 /#.                                                 (* n bytes each *)
move=> k.                                                                                                  (* byte k ... *)
rewrite Array_spx_n.size_to_list => hkr.                                                                   (* ... below n *)
rewrite squeeze_one_block 1,2:/#.                                                                          (* of the output: byte k of the permuted state *)
rewrite nth_spx_n 1:/#.                                                                                    (* of the result: out.[k] *)
rewrite hk 1:/#.                                                                                           (* out.[k] is byte k of the permuted state *)
by rewrite -!catA.                                                                                         (* of the same list *)
qed.

(* Completeness: __PRF_msg always terminates, with the result of the
   specification (total correctness: PRF_msg_terminates and
   PRF_msg_correct together). *)
lemma PRF_msg_complete (_sk_prf _opt_rand _msg : bytes) :
  phoare [ M.__PRF_msg :
       to_list skprf = _sk_prf
    /\ to_list optrand = _opt_rand
    /\ ctx_msg Glob.mem ctx_ptr ctx_len msg_ptr msg_len = _msg
    /\ to_uint ctx_len <= 255
    /\ to_uint ctx_ptr + to_uint ctx_len < W64.modulus
    /\ to_uint msg_ptr + to_uint msg_len < W64.modulus
    ==>
       to_list res = PRF_msg R.p _sk_prf _opt_rand _msg ] = 1%r.
proof. by conseq PRF_msg_terminates (PRF_msg_correct _sk_prf _opt_rand _msg). qed.

(* ------------------------------------------------------------------ *)
(* Section 10 / 11.2: H_msg(R, PK.seed, PK.root, M'), the m-byte digest of
   Algorithms 19 and 20 (line 5 resp. 8): SHAKE256 for SHAKE, MGF1-SHA-256
   (n = 16) or MGF1-SHA-512 (n = 24, 32) of a SHA-2 digest for SHA2.

   formosa-xmss: Correctness_Hash.hash_message_correct (__hash_message ~
   M_Hash.hash): the reading of the message from memory carries over; the
   hash differs (and SHA-256 itself is axiomatised there). *)

(* Termination: __H_msg always terminates. *)
lemma H_msg_terminates : islossless M.__H_msg.
proof.
proc.                                                 (* replace the procedure by its body *)
inline M.h_msg.                                       (* inline the hash function it wraps *)
wp.                                                   (* the copy of the result terminates *)
while (true) (spx_m - i).                             (* read the m output bytes: variant m - i *)
- move=> z.                                           (* the body; z is the variant before it *)
  auto.                                               (* one byte; i grows by 1 *)
  smt().                                              (* so m - i shrinks *)
wp.                                                   (* i <- 0 *)
call keccakf1600_ll.                                  (* the final permutation terminates (fips202) *)
wp.                                                   (* XOR 0x80 into byte 135 *)
call consider_permute_ll.                             (* permute if the block is full: terminates *)
wp.                                                   (* XOR the trail byte 0x1F *)
call consider_permute_ll.                             (* permute if the block is full: terminates *)
while (true) (to_uint msg_len0 - to_uint msg_offset). (* the message loop: variant msg_len0 - msg_offset, as integers *)
- move=> z.                                           (* the body; z is the variant before it *)
  wp.                                                 (* the byte XOR and the counter steps *)
  if.                                                 (* a full block first: permute, or not *)
  + wp.                                               (* permute ... *)
    call keccakf1600_ll.                              (* ... with Keccak-f, which terminates (fips202) *)
    auto.                                             (* the rest of the body *)
    smt(ult_incr).                                    (* msg_offset < msg_len0, so msg_offset + 1 shrinks the variant *)
  + auto.                                             (* no permutation: the rest of the body *)
    smt(ult_incr).                                    (* msg_offset < msg_len0, so msg_offset + 1 shrinks the variant *)
wp.                                                   (* msg_offset <- 0 *)
while (true) (to_uint ctx_len0 - to_uint ctx_offset). (* the context loop: variant ctx_len0 - ctx_offset, as integers *)
- move=> z.                                           (* the body; z is the variant before it *)
  wp.                                                 (* the byte XOR and the counter steps *)
  if.                                                 (* a full block first: permute, or not *)
  + wp.                                               (* permute ... *)
    call keccakf1600_ll.                              (* ... with Keccak-f, which terminates (fips202) *)
    auto.                                             (* the rest of the body *)
    smt(ult_incr).                                    (* ctx_offset < ctx_len0, so ctx_offset + 1 shrinks the variant *)
  + auto.                                             (* no permutation: the rest of the body *)
    smt(ult_incr).                                    (* ctx_offset < ctx_len0, so ctx_offset + 1 shrinks the variant *)
wp.                                                   (* ctx_offset <- 0 *)
conseq (_ : true ==> true).                           (* forget the loop exit conditions ... *)
- smt(W64.ultE).                                      (* ... which hold once the variants are <= 0 *)
seq 18 : true 1%r 1%r 0%r _ => //.                    (* split off the code up to __state_init *)
- call state_init_ll.                                 (* the zero state: terminates (fips202) *)
  auto.                                               (* the argument copies before it terminate *)
if.                                                   (* write the prefix R || PK.seed || PK.root || 0 || |ctx|: n = 16 ... *)
- auto.                                               (* ... with three 16-byte writes *)
if.                                                   (* n = 24 ... *)
- wp.                                                 (* ... with the two byte writes and the offset after the loops *)
  while (true) (24 - i).                              (* copy PK.root byte by byte: variant 24 - i *)
  + move=> z.                                         (* the body; z is the variant before it *)
    auto.                                             (* one byte; i grows by 1 *)
    smt().                                            (* so 24 - i shrinks *)
  wp.                                                 (* i <- 0 *)
  while (true) (24 - i).                              (* copy PK.seed byte by byte: variant 24 - i *)
  + move=> z.                                         (* the body; z is the variant before it *)
    auto.                                             (* one byte; i grows by 1 *)
    smt().                                            (* so 24 - i shrinks *)
  wp.                                                 (* i <- 0 *)
  while (true) (24 - i).                              (* copy R byte by byte: variant 24 - i *)
  + move=> z.                                         (* the body; z is the variant before it *)
    auto.                                             (* one byte; i grows by 1 *)
    smt().                                            (* so 24 - i shrinks *)
  auto.                                               (* i <- 0 *)
  smt().                                              (* the variant is <= 0 once i >= 24 *)
- auto.                                               (* n = 32: three 32-byte writes *)
qed.

(* Correctness: if __H_msg terminates, its result is the one of the
   specification (partial correctness). *)
lemma H_msg_correct (_r _pk_seed _pk_root _msg : bytes) :
  hoare [ M.__H_msg :
       to_list r = _r
    /\ to_list pkseed = _pk_seed
    /\ to_list pkroot = _pk_root
    /\ ctx_msg Glob.mem ctx_ptr ctx_len msg_ptr msg_len = _msg
    /\ to_uint ctx_len <= 255
    /\ to_uint ctx_ptr + to_uint ctx_len < W64.modulus
    /\ to_uint msg_ptr + to_uint msg_len < W64.modulus
    ==>
       to_list res = H_msg R.p _r _pk_seed _pk_root _msg ].
proof.
proc.                                                                                                      (* replace the procedure by its body *)
inline M.h_msg.                                                                                            (* inline the hash function it wraps *)
sp.                                                                                                        (* the argument copies *)
seq 1 : (to_list r0 = _r /\ to_list pkseed0 = _pk_seed /\ to_list pkroot0 = _pk_root                       (* first the zero state *)
      /\ ctx_msg Glob.mem ctx_ptr0 ctx_len0 msg_ptr0 msg_len0 = _msg
      /\ to_uint ctx_len0 <= 255
      /\ to_uint ctx_ptr0 + to_uint ctx_len0 < W64.modulus
      /\ to_uint msg_ptr0 + to_uint msg_len0 < W64.modulus
      /\ state = st0).
- call state_init_h.                                                                                       (* __state_init gives st0 *)
  by auto.                                                                                                 (* the rest is kept *)
seq 1 : (to_list r0 = _r /\ to_list pkseed0 = _pk_seed /\ to_list pkroot0 = _pk_root                       (* then the prefix R || PK.seed || PK.root || 0 || |ctx| *)
      /\ ctx_msg Glob.mem ctx_ptr0 ctx_len0 msg_ptr0 msg_len0 = _msg
      /\ to_uint ctx_len0 <= 255
      /\ to_uint ctx_ptr0 + to_uint ctx_len0 < W64.modulus
      /\ to_uint msg_ptr0 + to_uint msg_len0 < W64.modulus
      /\ qprefix (_r ++ _pk_seed ++ _pk_root ++ [W8.zero; truncateu8 ctx_len0]) (3 * spx_n + 2) state
      /\ to_uint state_offset = 3 * spx_n + 2).
- if.                                                                                                      (* n = 16: 16-byte stores *)
  + auto.                                                                                                  (* the stores, as a state term *)
    move=> &hr [#] hr hs hk hm hc hcp hmp -> hn /=.                                                        (* the zero state; n = 16 *)
    have hsr : size _r = 16 by rewrite -hr Array_spx_n.size_to_list.                                       (* R has 16 bytes *)
    have hss : size _pk_seed = 16 by rewrite -hs Array_spx_n.size_to_list.                                 (* PK.seed has 16 bytes *)
    have hsk : size _pk_root = 16 by rewrite -hk Array_spx_n.size_to_list.                                 (* PK.root has 16 bytes *)
    rewrite hn /=.                                                                                         (* 3 * 16 + 2 = 50 *)
    do 7! (split; 1: done).                                                                                (* the kept facts *)
    apply (qprefix_set8 _ 49).                                                                             (* byte 49 is |ctx| ... *)
    - done.                                                                                                (* 49 + 1 = 50 *)
    - done.                                                                                                (* inside the state *)
    - by rewrite !nth_cat !size_cat hsr hss hsk.                                                           (* byte 49 of the prefix *)
    apply (qprefix_set8 _ 48).                                                                             (* ... byte 48 is 0 ... *)
    - done.                                                                                                (* 48 + 1 = 49 *)
    - done.                                                                                                (* inside the state *)
    - by rewrite !nth_cat !size_cat hsr hss hsk.                                                           (* byte 48 of the prefix *)
    apply (qprefix_set128 _ 32).                                                                           (* ... then PK.root ... *)
    - done.                                                                                                (* 32 + 16 = 48 *)
    - done.                                                                                                (* 0 <= 32 *)
    - done.                                                                                                (* inside the state *)
    - move=> t ht.                                                                                         (* byte t of the word *)
      rewrite get128_spx_n 1,2:/# !nth_cat !size_cat hsr hss hsk /=.                                       (* is PK.root.[t] ... *)
      rewrite (_ : 32 + t < 48) 1:/# (_ : !(32 + t < 32)) 1:/# /=.                                         (* ... and byte 32 + t of the prefix *)
      by rewrite -hk nth_spx_n 1:/#.                                                                       (* the same *)
    apply (qprefix_set128 _ 16).                                                                           (* ... PK.seed ... *)
    - done.                                                                                                (* 16 + 16 = 32 *)
    - done.                                                                                                (* 0 <= 16 *)
    - done.                                                                                                (* inside the state *)
    - move=> t ht.                                                                                         (* byte t of the word *)
      rewrite get128_spx_n 1,2:/# !nth_cat !size_cat hsr hss hsk /=.                                       (* is PK.seed.[t] ... *)
      rewrite (_ : 16 + t < 48) 1:/# (_ : 16 + t < 32) 1:/# (_ : !(16 + t < 16)) 1:/# /=.                  (* ... and byte 16 + t of the prefix *)
      by rewrite -hs nth_spx_n 1:/#.                                                                       (* the same *)
    apply (qprefix_set128 _ 0).                                                                            (* ... and R *)
    - done.                                                                                                (* 0 + 16 = 16 *)
    - done.                                                                                                (* 0 <= 0 *)
    - done.                                                                                                (* inside the state *)
    - move=> t ht.                                                                                         (* byte t of the word *)
      rewrite get128_spx_n 1,2:/# !nth_cat !size_cat hsr hss hsk /=.                                       (* is R.[t] ... *)
      rewrite (_ : t < 48) 1:/# (_ : t < 32) 1:/# (_ : t < 16) 1:/# /=.                                    (* ... and byte t of the prefix *)
      by rewrite -hr nth_spx_n 1:/#.                                                                       (* the same *)
    exact qprefix0.                                                                                        (* into the zero state *)
  if.                                                                                                      (* n = 24: byte loops *)
  + seq 2 : (to_list r0 = _r /\ to_list pkseed0 = _pk_seed /\ to_list pkroot0 = _pk_root                   (* first R ... *)
          /\ ctx_msg Glob.mem ctx_ptr0 ctx_len0 msg_ptr0 msg_len0 = _msg
          /\ to_uint ctx_len0 <= 255
          /\ to_uint ctx_ptr0 + to_uint ctx_len0 < W64.modulus
          /\ to_uint msg_ptr0 + to_uint msg_len0 < W64.modulus
          /\ spx_n = 24
          /\ qprefix (_r ++ _pk_seed ++ _pk_root ++ [W8.zero; truncateu8 ctx_len0]) 24 state).
    * while (to_list r0 = _r /\ to_list pkseed0 = _pk_seed /\ to_list pkroot0 = _pk_root                   (* bytes 0 .. i - 1 are written *)
          /\ ctx_msg Glob.mem ctx_ptr0 ctx_len0 msg_ptr0 msg_len0 = _msg
          /\ to_uint ctx_len0 <= 255
          /\ to_uint ctx_ptr0 + to_uint ctx_len0 < W64.modulus
          /\ to_uint msg_ptr0 + to_uint msg_len0 < W64.modulus
          /\ spx_n = 24 /\ 0 <= i <= 24
          /\ qprefix (_r ++ _pk_seed ++ _pk_root ++ [W8.zero; truncateu8 ctx_len0]) i state).
      - auto.                                                                                              (* one byte *)
        move=> &hr [#] hr hs hk hm hc hcp hmp hn hi0 hi1 hq hlt /=.                                        (* the invariant, i < 24 *)
        do 8! (split; 1: done).                                                                            (* the kept facts *)
        split; 1: smt().                                                                                   (* i + 1 <= 24 *)
        apply (qprefix_set8 _ (i{hr} + 0)) => //.                                                          (* byte i is R.[i] ... *)
        + smt().                                                                                           (* inside the state *)
        rewrite /= !nth_cat !size_cat -hr -hs -hk !Array_spx_n.size_to_list hn /=.                         (* ... byte i of the prefix ... *)
        rewrite (_ : i{hr} < 72) 1:/# (_ : i{hr} < 48) 1:/# hlt /=.                                        (* ... which is in R *)
        by rewrite nth_spx_n 1:/#.                                                                         (* the same *)
      - auto.                                                                                              (* i <- 0, and the exit *)
        move=> &hr [#] hr hs hk hm hc hcp hmp -> _ hn /=.                                                  (* the zero state *)
        rewrite hr hs hk hm hc hcp hmp hn /= qprefix0 /=.                                                  (* holds no byte yet *)
        move=> i st hi [#] hi0 hi1 hq.                                                                     (* at the exit ... *)
        by rewrite (_ : 24 = i) 1:/#.                                                                      (* ... i = 24 *)
    seq 2 : (to_list r0 = _r /\ to_list pkseed0 = _pk_seed /\ to_list pkroot0 = _pk_root                   (* ... then PK.seed ... *)
          /\ ctx_msg Glob.mem ctx_ptr0 ctx_len0 msg_ptr0 msg_len0 = _msg
          /\ to_uint ctx_len0 <= 255
          /\ to_uint ctx_ptr0 + to_uint ctx_len0 < W64.modulus
          /\ to_uint msg_ptr0 + to_uint msg_len0 < W64.modulus
          /\ spx_n = 24
          /\ qprefix (_r ++ _pk_seed ++ _pk_root ++ [W8.zero; truncateu8 ctx_len0]) 48 state).
    * while (to_list r0 = _r /\ to_list pkseed0 = _pk_seed /\ to_list pkroot0 = _pk_root                   (* bytes 0 .. 24 + i - 1 are written *)
          /\ ctx_msg Glob.mem ctx_ptr0 ctx_len0 msg_ptr0 msg_len0 = _msg
          /\ to_uint ctx_len0 <= 255
          /\ to_uint ctx_ptr0 + to_uint ctx_len0 < W64.modulus
          /\ to_uint msg_ptr0 + to_uint msg_len0 < W64.modulus
          /\ spx_n = 24 /\ 0 <= i <= 24
          /\ qprefix (_r ++ _pk_seed ++ _pk_root ++ [W8.zero; truncateu8 ctx_len0]) (24 + i) state).
      - auto.                                                                                              (* one byte *)
        move=> &hr [#] hr hs hk hm hc hcp hmp hn hi0 hi1 hq hlt /=.                                        (* the invariant, i < 24 *)
        do 8! (split; 1: done).                                                                            (* the kept facts *)
        split; 1: smt().                                                                                   (* i + 1 <= 24 *)
        apply (qprefix_set8 _ (i{hr} + 24)) => //.                                                         (* byte 24 + i is PK.seed.[i] ... *)
        + smt().                                                                                           (* inside the state *)
        + rewrite /= !nth_cat !size_cat -hr -hs -hk !Array_spx_n.size_to_list hn /=.                       (* ... byte 24 + i of the prefix ... *)
          rewrite (_ : i{hr} + 24 < 72) 1:/# (_ : i{hr} + 24 < 48) 1:/# (_ : !(i{hr} + 24 < 24)) 1:/# /=.  (* ... which is in PK.seed *)
          by rewrite nth_spx_n 1:/#.                                                                       (* the same *)
        by rewrite addzC.                                                                                  (* 24 + i = i + 24 *)
      - auto.                                                                                              (* i <- 0, and the exit *)
        move=> &hr [#] hr hs hk hm hc hcp hmp hn hq /=.                                                    (* R is written *)
        rewrite hr hs hk hm hc hcp hmp hn /= hq /=.                                                        (* the invariant at i = 0 *)
        move=> i st hi [#] hi0 hi1 hq'.                                                                    (* at the exit ... *)
        by rewrite (_ : 48 = 24 + i) 1:/#.                                                                 (* ... i = 24 *)
    wp.                                                                                                    (* the last two bytes, after ... *)
    while (to_list r0 = _r /\ to_list pkseed0 = _pk_seed /\ to_list pkroot0 = _pk_root                     (* ... PK.root: bytes 0 .. 48 + i - 1 *)
        /\ ctx_msg Glob.mem ctx_ptr0 ctx_len0 msg_ptr0 msg_len0 = _msg
        /\ to_uint ctx_len0 <= 255
        /\ to_uint ctx_ptr0 + to_uint ctx_len0 < W64.modulus
        /\ to_uint msg_ptr0 + to_uint msg_len0 < W64.modulus
        /\ spx_n = 24 /\ 0 <= i <= 24
        /\ qprefix (_r ++ _pk_seed ++ _pk_root ++ [W8.zero; truncateu8 ctx_len0]) (48 + i) state).
    * auto.                                                                                                (* one byte *)
      move=> &hr [#] hr hs hk hm hc hcp hmp hn hi0 hi1 hq hlt /=.                                          (* the invariant, i < 24 *)
      do 8! (split; 1: done).                                                                              (* the kept facts *)
      split; 1: smt().                                                                                     (* i + 1 <= 24 *)
      apply (qprefix_set8 _ (i{hr} + 48)) => //.                                                           (* byte 48 + i is PK.root.[i] ... *)
      - smt().                                                                                             (* inside the state *)
      - rewrite /= !nth_cat !size_cat -hr -hs -hk !Array_spx_n.size_to_list hn /=.                         (* ... byte 48 + i of the prefix ... *)
        rewrite (_ : i{hr} + 48 < 72) 1:/# (_ : !(i{hr} + 48 < 48)) 1:/# /=.                               (* ... which is in PK.root *)
        by rewrite nth_spx_n 1:/#.                                                                         (* the same *)
      by rewrite addzC.                                                                                    (* 48 + i = i + 48 *)
    auto.                                                                                                  (* i <- 0, the exit, the last two bytes *)
    move=> &hr [#] hr hs hk hm hc hcp hmp hn hq /=.                                                        (* R and PK.seed are written *)
    rewrite hr hs hk hm hc hcp hmp hn /= hq /=.                                                            (* the invariant at i = 0 *)
    move=> i st hi [#] hi0 hi1 hq'.                                                                        (* at the exit, i = 24 *)
    have hsz : size (_r ++ _pk_seed ++ _pk_root) = 72.                                                     (* R || PK.seed || PK.root has 72 bytes *)
    * by rewrite !size_cat -hr -hs -hk !Array_spx_n.size_to_list hn.                                       (* 3 * 24 *)
    apply (qprefix_set8 _ 73) => //.                                                                       (* byte 73 is |ctx| ... *)
    * by rewrite nth_cat hsz.                                                                              (* byte 73 of the prefix *)
    apply (qprefix_set8 _ 72) => //.                                                                       (* ... byte 72 is 0 ... *)
    * by rewrite nth_cat hsz.                                                                              (* byte 72 of the prefix *)
    by rewrite (_ : 72 = 48 + i) 1:/#.                                                                     (* ... after the 72 bytes of the loops *)
  if.                                                                                                      (* n = 32: 32-byte stores *)
  + auto.                                                                                                  (* the stores, as a state term *)
    move=> &hr [#] hr hs hk hm hc hcp hmp -> _ _ hn /=.                                                    (* the zero state; n = 32 *)
    have hsr : size _r = 32 by rewrite -hr Array_spx_n.size_to_list.                                       (* R has 32 bytes *)
    have hss : size _pk_seed = 32 by rewrite -hs Array_spx_n.size_to_list.                                 (* PK.seed has 32 bytes *)
    have hsk : size _pk_root = 32 by rewrite -hk Array_spx_n.size_to_list.                                 (* PK.root has 32 bytes *)
    rewrite hn /=.                                                                                         (* 3 * 32 + 2 = 98 *)
    do 7! (split; 1: done).                                                                                (* the kept facts *)
    apply (qprefix_set8 _ 97) => //.                                                                       (* byte 97 is |ctx| ... *)
    - by rewrite !nth_cat !size_cat hsr hss hsk.                                                           (* byte 97 of the prefix *)
    apply (qprefix_set8 _ 96) => //.                                                                       (* ... byte 96 is 0 ... *)
    - by rewrite !nth_cat !size_cat hsr hss hsk.                                                           (* byte 96 of the prefix *)
    apply (qprefix_set256 _ 64) => //.                                                                     (* ... then PK.root ... *)
    - move=> t ht.                                                                                         (* byte t of the word *)
      rewrite get256_spx_n 1,2:/# !nth_cat !size_cat hsr hss hsk /=.                                       (* is PK.root.[t] ... *)
      rewrite (_ : 64 + t < 96) 1:/# (_ : !(64 + t < 64)) 1:/# /=.                                         (* ... and byte 64 + t of the prefix *)
      by rewrite -hk nth_spx_n 1:/#.                                                                       (* the same *)
    apply (qprefix_set256 _ 32) => //.                                                                     (* ... PK.seed ... *)
    - move=> t ht.                                                                                         (* byte t of the word *)
      rewrite get256_spx_n 1,2:/# !nth_cat !size_cat hsr hss hsk /=.                                       (* is PK.seed.[t] ... *)
      rewrite (_ : 32 + t < 96) 1:/# (_ : 32 + t < 64) 1:/# (_ : !(32 + t < 32)) 1:/# /=.                  (* ... and byte 32 + t of the prefix *)
      by rewrite -hs nth_spx_n 1:/#.                                                                       (* the same *)
    apply (qprefix_set256 _ 0) => //.                                                                      (* ... and R *)
    - move=> t ht.                                                                                         (* byte t of the word *)
      rewrite get256_spx_n 1,2:/# !nth_cat !size_cat hsr hss hsk /=.                                       (* is R.[t] ... *)
      rewrite (_ : t < 96) 1:/# (_ : t < 64) 1:/# (_ : t < 32) 1:/# /=.                                    (* ... and byte t of the prefix *)
      by rewrite -hr nth_spx_n 1:/#.                                                                       (* the same *)
    exact qprefix0.                                                                                        (* into the zero state *)
  skip.                                                                                                    (* no other n *)
  smt(spx_n_cases).                                                                                        (* n is 16, 24 or 32 *)
seq 3 : (ctx_msg Glob.mem ctx_ptr0 ctx_len0 msg_ptr0 msg_len0 = _msg                                       (* then ctx: the prefix and ctx are absorbed *)
      /\ to_uint ctx_len0 <= 255
      /\ to_uint ctx_ptr0 + to_uint ctx_len0 < W64.modulus
      /\ to_uint msg_ptr0 + to_uint msg_len0 < W64.modulus
      /\ labsorb (_r ++ _pk_seed ++ _pk_root ++ [W8.zero; truncateu8 ctx_len0]
                  ++ memread Glob.mem (to_uint ctx_ptr0) (to_uint ctx_len0)) state (to_uint state_offset)).
- while (ctx_msg Glob.mem ctx_ptr0 ctx_len0 msg_ptr0 msg_len0 = _msg                                       (* the first ctx_offset bytes of ctx are absorbed *)
      /\ to_uint ctx_len0 <= 255
      /\ to_uint ctx_ptr0 + to_uint ctx_len0 < W64.modulus
      /\ to_uint msg_ptr0 + to_uint msg_len0 < W64.modulus
      /\ to_uint ctx_offset <= to_uint ctx_len0
      /\ labsorb (_r ++ _pk_seed ++ _pk_root ++ [W8.zero; truncateu8 ctx_len0]
                  ++ memread Glob.mem (to_uint ctx_ptr0) (to_uint ctx_offset)) state (to_uint state_offset)).
  + wp.                                                                                                    (* absorb one byte, after ... *)
    if.                                                                                                    (* ... permuting a full block *)
    * wp.                                                                                                  (* full: offset 0 ... *)
      ecall (keccakf1600_h state).                                                                         (* ... after Keccak-f *)
      auto.                                                                                                (* and the byte *)
      move=> &hr [#] hm hc hcp hmp hco hl hlt hfull st -> /=.                                              (* the invariant; the block is full *)
      move: hlt hfull; rewrite W64.ultE W64.uleE /= => hlt hfull.                                          (* the tests as integers *)
      have ho : to_uint (ctx_offset{hr} + W64.one) = to_uint ctx_offset{hr} + 1.                           (* the offset grows by 1 *)
      - by rewrite W64.to_uintD_small /= /#.                                                               (* no wrap around (|ctx| <= 255) *)
      have hp : to_uint (ctx_ptr0{hr} + ctx_offset{hr}) = to_uint ctx_ptr0{hr} + to_uint ctx_offset{hr}.   (* the address of the byte *)
      - by rewrite W64.to_uintD_small 1:/#.                                                                (* no wrap around *)
      do 4! (split; 1: done).                                                                              (* the kept facts *)
      split; 1: smt().                                                                                     (* the offset stays in ctx *)
      have hc0 := W64.to_uint_cmp ctx_offset{hr}.                                                          (* the offset is nonnegative *)
      rewrite ho memreadS 1:/# -cats1 !catA hp.                                                            (* ctx so far, then the new byte *)
      rewrite set8_addstate_at 1://.                                                                       (* the store XORs the byte in at 0 *)
      have := labsorb_step _ _ _ (loadW8 Glob.mem{hr} (to_uint ctx_ptr0{hr} + to_uint ctx_offset{hr})) hl. (* one lazy absorb step *)
      by rewrite hfull.                                                                                    (* with a full block *)
    * auto.                                                                                                (* not full: the byte *)
      move=> &hr [#] hm hc hcp hmp hco hl hlt hfull /=.                                                    (* the invariant; the block is not full *)
      move: hlt hfull; rewrite W64.ultE W64.uleE /= => hlt hfull.                                          (* the tests as integers *)
      have hc0 := W64.to_uint_cmp ctx_offset{hr}.                                                          (* the offset is nonnegative *)
      have [_ [hoff _]] := hl.                                                                             (* the state offset is at most 136 *)
      have ho : to_uint (ctx_offset{hr} + W64.one) = to_uint ctx_offset{hr} + 1.                           (* the offset grows by 1 *)
      - by rewrite W64.to_uintD_small /= /#.                                                               (* no wrap around (|ctx| <= 255) *)
      have hp : to_uint (ctx_ptr0{hr} + ctx_offset{hr}) = to_uint ctx_ptr0{hr} + to_uint ctx_offset{hr}.   (* the address of the byte *)
      - by rewrite W64.to_uintD_small 1:/#.                                                                (* no wrap around *)
      have hso : to_uint (state_offset{hr} + W64.one) = to_uint state_offset{hr} + 1.                      (* the state offset grows by 1 *)
      - by rewrite W64.to_uintD_small /= /#.                                                               (* below 136 *)
      do 4! (split; 1: done).                                                                              (* the kept facts *)
      split; 1: smt().                                                                                     (* the offset stays in ctx *)
      rewrite ho memreadS 1:/# -cats1 !catA hp hso.                                                        (* ctx so far, then the new byte *)
      rewrite set8_addstate_at 1:/#.                                                                       (* the store XORs the byte in at the offset *)
      have := labsorb_step _ _ _ (loadW8 Glob.mem{hr} (to_uint ctx_ptr0{hr} + to_uint ctx_offset{hr})) hl. (* one lazy absorb step *)
      by rewrite hfull.                                                                                    (* with a block that is not full *)
  + auto.                                                                                                  (* ctx_offset <- 0, and the exit *)
    move=> &hr [#] hr hs hk hm hc hcp hmp hq hso /=.                                                       (* the prefix is written *)
    have hn := spx_n_bounds.                                                                               (* 16 <= n <= 32 *)
    have hsz : size (_r ++ _pk_seed ++ _pk_root ++ [W8.zero; truncateu8 ctx_len0{hr}]) = 3 * spx_n + 2.    (* the size of the prefix *)
    - by rewrite !size_cat -hr -hs -hk !Array_spx_n.size_to_list /= /#.                                    (* 3 n + 2 *)
    rewrite hm hc hcp hmp /=.                                                                              (* the kept facts *)
    split.                                                                                                 (* the invariant at 0, and the exit *)
    - split; 1: smt(W64.to_uint_cmp).                                                                      (* 0 <= |ctx| *)
      rewrite cats0 hso -hsz.                                                                              (* no byte of ctx yet *)
      apply qprefix_labsorb; 1: smt().                                                                     (* the written prefix is absorbed *)
      by rewrite hsz.                                                                                      (* all of it *)
    move=> co st so.                                                                                       (* at the exit ... *)
    rewrite W64.ultE /= => hge [hle hl].                                                                   (* ... ctx_offset = |ctx| ... *)
    by rewrite (_ : to_uint ctx_len0{hr} = to_uint co) 1:/#.                                               (* ... so all of ctx is absorbed *)
seq 3 : (ctx_msg Glob.mem ctx_ptr0 ctx_len0 msg_ptr0 msg_len0 = _msg                                       (* then M: prefix, ctx and M are absorbed *)
      /\ to_uint ctx_len0 <= 255
      /\ labsorb (_r ++ _pk_seed ++ _pk_root ++ [W8.zero; truncateu8 ctx_len0]
                  ++ memread Glob.mem (to_uint ctx_ptr0) (to_uint ctx_len0)
                  ++ memread Glob.mem (to_uint msg_ptr0) (to_uint msg_len0)) state (to_uint state_offset)).
- while (ctx_msg Glob.mem ctx_ptr0 ctx_len0 msg_ptr0 msg_len0 = _msg                                       (* the first msg_offset bytes of M are absorbed *)
      /\ to_uint ctx_len0 <= 255
      /\ to_uint msg_ptr0 + to_uint msg_len0 < W64.modulus
      /\ to_uint msg_offset <= to_uint msg_len0
      /\ labsorb (_r ++ _pk_seed ++ _pk_root ++ [W8.zero; truncateu8 ctx_len0]
                  ++ memread Glob.mem (to_uint ctx_ptr0) (to_uint ctx_len0)
                  ++ memread Glob.mem (to_uint msg_ptr0) (to_uint msg_offset)) state (to_uint state_offset)).
  + wp.                                                                                                    (* absorb one byte, after ... *)
    if.                                                                                                    (* ... permuting a full block *)
    * wp.                                                                                                  (* full: offset 0 ... *)
      ecall (keccakf1600_h state).                                                                         (* ... after Keccak-f *)
      auto.                                                                                                (* and the byte *)
      move=> &hr [#] hm hc hmp hmo hl hlt hfull st -> /=.                                                  (* the invariant; the block is full *)
      move: hlt hfull; rewrite W64.ultE W64.uleE /= => hlt hfull.                                          (* the tests as integers *)
      have hc0 := W64.to_uint_cmp msg_offset{hr}.                                                          (* the offset is nonnegative *)
      have ho : to_uint (msg_offset{hr} + W64.one) = to_uint msg_offset{hr} + 1.                           (* the offset grows by 1 *)
      - by rewrite W64.to_uintD_small /=; smt(W64.to_uint_cmp).                                            (* no wrap around (offset < |M|) *)
      have hp : to_uint (msg_ptr0{hr} + msg_offset{hr}) = to_uint msg_ptr0{hr} + to_uint msg_offset{hr}.   (* the address of the byte *)
      - by rewrite W64.to_uintD_small 1:/#.                                                                (* no wrap around *)
      do 3! (split; 1: done).                                                                              (* the kept facts *)
      split; 1: smt().                                                                                     (* the offset stays in M *)
      rewrite ho memreadS 1:/# -cats1 !catA hp.                                                            (* M so far, then the new byte *)
      rewrite set8_addstate_at 1://.                                                                       (* the store XORs the byte in at 0 *)
      have := labsorb_step _ _ _ (loadW8 Glob.mem{hr} (to_uint msg_ptr0{hr} + to_uint msg_offset{hr})) hl. (* one lazy absorb step *)
      by rewrite hfull.                                                                                    (* with a full block *)
    * auto.                                                                                                (* not full: the byte *)
      move=> &hr [#] hm hc hmp hmo hl hlt hfull /=.                                                        (* the invariant; the block is not full *)
      move: hlt hfull; rewrite W64.ultE W64.uleE /= => hlt hfull.                                          (* the tests as integers *)
      have hc0 := W64.to_uint_cmp msg_offset{hr}.                                                          (* the offset is nonnegative *)
      have [_ [hoff _]] := hl.                                                                             (* the state offset is at most 136 *)
      have ho : to_uint (msg_offset{hr} + W64.one) = to_uint msg_offset{hr} + 1.                           (* the offset grows by 1 *)
      - by rewrite W64.to_uintD_small /=; smt(W64.to_uint_cmp).                                            (* no wrap around (offset < |M|) *)
      have hp : to_uint (msg_ptr0{hr} + msg_offset{hr}) = to_uint msg_ptr0{hr} + to_uint msg_offset{hr}.   (* the address of the byte *)
      - by rewrite W64.to_uintD_small 1:/#.                                                                (* no wrap around *)
      have hso : to_uint (state_offset{hr} + W64.one) = to_uint state_offset{hr} + 1.                      (* the state offset grows by 1 *)
      - by rewrite W64.to_uintD_small /= /#.                                                               (* below 136 *)
      do 3! (split; 1: done).                                                                              (* the kept facts *)
      split; 1: smt().                                                                                     (* the offset stays in M *)
      rewrite ho memreadS 1:/# -cats1 !catA hp hso.                                                        (* M so far, then the new byte *)
      rewrite set8_addstate_at 1:/#.                                                                       (* the store XORs the byte in at the offset *)
      have := labsorb_step _ _ _ (loadW8 Glob.mem{hr} (to_uint msg_ptr0{hr} + to_uint msg_offset{hr})) hl. (* one lazy absorb step *)
      by rewrite hfull.                                                                                    (* with a block that is not full *)
  + auto.                                                                                                  (* msg_offset <- 0, and the exit *)
    move=> &hr [#] hm hc hcp hmp hl /=.                                                                    (* prefix and ctx are absorbed *)
    split.                                                                                                 (* the invariant at 0, and the exit *)
    - rewrite cats0 hm hc hmp hl /=.                                                                       (* no byte of M yet *)
      smt(W64.to_uint_cmp).                                                                                (* 0 <= |M| *)
    move=> mo st so.                                                                                       (* at the exit ... *)
    rewrite W64.ultE /= => hge [#] _ _ _ hle hl'.                                                          (* ... msg_offset = |M| ... *)
    by rewrite hm hc /= (_ : to_uint msg_len0{hr} = to_uint mo) 1:/#.                                      (* ... so all of M is absorbed *)
seq 5 : (ctx_msg Glob.mem ctx_ptr0 ctx_len0 msg_ptr0 msg_len0 = _msg                                       (* then the padding and the permutation *)
      /\ to_uint ctx_len0 <= 255
      /\ state = keccak_f1600_op (ABSORB1600 (W8.of_int 31) 136
                  (_r ++ _pk_seed ++ _pk_root ++ [W8.zero; truncateu8 ctx_len0]
                   ++ memread Glob.mem (to_uint ctx_ptr0) (to_uint ctx_len0)
                   ++ memread Glob.mem (to_uint msg_ptr0) (to_uint msg_len0)))).
- ecall (keccakf1600_h state).                                                                             (* Keccak-f ... *)
  wp.                                                                                                      (* ... after the rate bit 0x80 ... *)
  ecall (consider_permute_h state state_offset).                                                           (* ... after the second permute check ... *)
  wp.                                                                                                      (* ... after the trail byte 0x1F ... *)
  ecall (consider_permute_h state state_offset).                                                           (* ... after the first permute check *)
  skip.                                                                                                    (* nothing before *)
  move=> &hr [#] hm hc hl /=.                                                                              (* everything is absorbed *)
  have [_ [hoff _]] := hl.                                                                                 (* the state offset ... *)
  have hm136 : 0 <= (size (_r ++ _pk_seed ++ _pk_root ++ [W8.zero; truncateu8 ctx_len0{hr}] ++             (* ... is between 1 and 136 *)
         memread Glob.mem{hr} (to_uint ctx_ptr0{hr}) (to_uint ctx_len0{hr}) ++
         memread Glob.mem{hr} (to_uint msg_ptr0{hr}) (to_uint msg_len0{hr})) - 1) %% 136 < 136.
  - smt(modz_ge0 ltz_pmod).                                                                                (* a residue mod 136 *)
  split; 1: smt().                                                                                         (* so at most 136 *)
  move=> _ [st1 o1] [/= h1 h2].                                                                            (* after the first check, below 136 ... *)
  split; 1: smt().                                                                                         (* ... so at most 136 *)
  move=> _ [st2 o2] [/= h3 _] st3 ->.                                                                      (* the second check, the rate bit, Keccak-f *)
  rewrite hm hc /=.                                                                                        (* the kept facts *)
  rewrite (_ : !(136 <= to_uint o1)) 1:/# /= in h3.                                                        (* the second check does nothing *)
  rewrite addratebit_set8 h3 set8_addstate_at 1:/# h1 h2.                                                  (* the trail byte and the rate bit, as XORs *)
  by rewrite (labsorb_finish _ _ _ hl).                                                                    (* the absorb of the sponge *)
wp.                                                                                                        (* the result copies, after ... *)
while (0 <= i <= spx_m                                                                                     (* ... the output loop: bytes 0 .. i - 1 are out *)
    /\ (forall k, 0 <= k < i => out0.[k] = (stbytes state).[k])).
- auto.                                                                                                    (* one byte *)
  move=> &hr [#] hi0 hi1 hk hlt /=.                                                                        (* the invariant, i < m *)
  split; 1: smt().                                                                                         (* i + 1 <= m *)
  move=> k hk'.                                                                                            (* byte k ... *)
  rewrite Array_spx_m.get_setE 1:/#.                                                                       (* ... is the new one or an old one *)
  case: (k = i{hr}) => hki.                                                                                (* which? *)
  + by rewrite hki /get8.                                                                                  (* the new one: byte i of the state *)
  by rewrite hk 1:/#.                                                                                      (* an old one: as before *)
auto.                                                                                                      (* i <- 0, and the exit *)
move=> &hr [#] hm hc -> /=.                                                                                (* the permuted state *)
have hmb := spx_m_bounds.                                                                                  (* 0 < m <= 136 *)
split.                                                                                                     (* the invariant at 0, and the exit *)
- smt().                                                                                                   (* 0 <= m *)
move=> i o hi [#] hi0 hi1 hk.                                                                              (* at the exit, i = m *)
rewrite /H_msg p_shake /= (_ : p.`m = spx_m) 1:// shake256_sponge.                                         (* the specification is the sponge *)
have hcl := W64.to_uint_cmp ctx_len0{hr}.                                                                  (* |ctx| is nonnegative *)
rewrite -hm /ctx_msg /pure_message !toByte1 size_memread 1:/#.                                             (* M' = 0 || |ctx| || ctx || M *)
rewrite /truncateu8 in hk.                                                                                 (* the byte |ctx| *)
rewrite /=.                                                                                                (* as a list *)
apply (eq_from_nth W8.zero).                                                                               (* compare bytewise *)
- by rewrite Array_spx_m.size_to_list size_SQUEEZE1600 /#.                                                 (* m bytes each *)
move=> k.                                                                                                  (* byte k ... *)
rewrite Array_spx_m.size_to_list => hkr.                                                                   (* ... below m *)
rewrite squeeze_one_block 1,2:/#.                                                                          (* of the output: byte k of the permuted state *)
rewrite (nth_change_dfl witness) 1:Array_spx_m.size_to_list 1:/# Array_spx_m.get_to_list.                  (* of the result: out.[k] *)
rewrite hk 1:/#.                                                                                           (* out.[k] is byte k of the permuted state *)
by rewrite -!catA.                                                                                         (* of the same list *)
qed.

(* Completeness: __H_msg always terminates, with the result of the
   specification (total correctness: H_msg_terminates and
   H_msg_correct together). *)
lemma H_msg_complete (_r _pk_seed _pk_root _msg : bytes) :
  phoare [ M.__H_msg :
       to_list r = _r
    /\ to_list pkseed = _pk_seed
    /\ to_list pkroot = _pk_root
    /\ ctx_msg Glob.mem ctx_ptr ctx_len msg_ptr msg_len = _msg
    /\ to_uint ctx_len <= 255
    /\ to_uint ctx_ptr + to_uint ctx_len < W64.modulus
    /\ to_uint msg_ptr + to_uint msg_len < W64.modulus
    ==>
       to_list res = H_msg R.p _r _pk_seed _pk_root _msg ] = 1%r.
proof. by conseq H_msg_terminates (H_msg_correct _r _pk_seed _pk_root _msg). qed.

(* ------------------------------------------------------------------ *)
(* Section 10 / 11.2: PRF(PK.seed, SK.seed, ADRS): the n-byte secret values
   of WOTS+ (Algorithms 6 and 7) and FORS (Algorithm 14).

   formosa-xmss: Correctness_Hash.prf_keygen_correctness (__prf_keygen ~
   Hash.prf_keygen, PRF(SK.seed, PK.seed || ADRS) of the RFC 8391 errata):
   the closest one. *)

(* Termination: __PRF always terminates. *)
lemma PRF_terminates : islossless M.__PRF.
proof.
proc.                              (* replace the procedure by its body *)
inline M.pRF.                      (* inline the hash function it wraps *)
wp.                                (* the copies after the last call terminate *)
call squeeze_N_ll.                 (* squeeze the n output bytes: terminates (fips202) *)
call absorb_N_ll.                  (* absorb SK.seed and the trail byte: terminates (fips202) *)
call absorb_32_ll.                 (* absorb ADRS: terminates (fips202) *)
call Adrs.adrs_toBytes_terminates. (* ADRS to 32 bytes: terminates (AdrsT) *)
call absorb_N_ll.                  (* absorb PK.seed: terminates (fips202) *)
call state_init_avx2_ll.           (* the zero state: terminates (fips202) *)
auto.                              (* the argument copies before it terminate *)
qed.

(* Correctness: if __PRF terminates, its result is the one of the
   specification (partial correctness). *)
lemma PRF_correct (_pk_seed _sk_seed : bytes) (_a : adrs) :
  hoare [ M.__PRF :
       to_list pkseed = _pk_seed
    /\ to_list skseed = _sk_seed
    /\ adrs_of adrs = _a
    ==>
       to_list res = PRF R.p _pk_seed _sk_seed _a ].
proof.
proc.                                                                       (* replace the procedure by its body *)
inline M.pRF.                                                               (* inline the hash function it wraps *)
wp.                                                                         (* the copies of the result *)
ecall (squeeze_N_h out0 st 136).                                            (* squeeze n bytes from the final state *)
ecall (absorb_N_h (_pk_seed ++ _a) skseed0 31 136).                         (* absorb SK.seed with the trail byte: the full absorb *)
ecall (absorb_32_h _pk_seed adrs_bytes 0 136).                              (* absorb the ADRS bytes after PK.seed *)
ecall (Adrs.adrs_toBytes_correct _a).                                       (* the ADRS bytes are the address ADRS *)
ecall (absorb_N_h [] pkseed0 0 136).                                        (* absorb PK.seed into the zero state *)
ecall (state_init_avx2_h 136).                                              (* the zero state: nothing absorbed *)
auto.                                                                       (* the argument copies before it *)
have hn := spx_n_bounds.                                                    (* 16 <= n <= 32 *)
move=> &hr [#] hpk hsk ha st0 hst0.                                         (* the inputs, and the zero state st0 *)
split.                                                                      (* absorb PK.seed: its precondition ... *)
- done.                                                                     (* ... the zero state has absorbed [] *)
move=> _ st1 [hst1 _].                                                      (* st1: PK.seed absorbed *)
split.                                                                      (* ADRS to bytes: its precondition ... *)
- done.                                                                     (* ... the input address *)
move=> _ ab hab.                                                            (* ab: the 32 bytes of ADRS *)
have hsza : size _a = 32 by rewrite -hab Array32.size_to_list.              (* ADRS has 32 bytes *)
have hszp : size _pk_seed = spx_n by rewrite -hpk Array_spx_n.size_to_list. (* PK.seed has n bytes *)
split.                                                                      (* absorb ADRS: the offset is |PK.seed| mod 136 ... *)
- by rewrite hszp modz_small 1:/# -hpk.                                     (* ... = n, as n < 136 *)
move=> _ st2 [hst2 _].                                                      (* st2: PK.seed || ADRS absorbed *)
split.                                                                      (* absorb SK.seed: the offset is |PK.seed || ADRS| mod 136 ... *)
- by rewrite size_cat hszp hsza modz_small 1:/# -hab.                       (* ... = n + 32, as n + 32 < 136 *)
move=> _ st3 hst3.                                                          (* st3: PK.seed || ADRS || SK.seed absorbed, padded, permuted *)
split.                                                                      (* squeeze: its precondition ... *)
- by rewrite hst3 stavx2INV_from_st25.                                      (* ... st3 is a well-formed AVX2 state *)
move=> _ sq ->.                                                             (* the squeezed output *)
rewrite hst3 stavx2_from_st25K hsk Array_spx_n.of_listK.                    (* the output is SQUEEZE1600 of ABSORB1600 of the input ... *)
- by rewrite size_SQUEEZE1600 /#.                                           (* ... a list of exactly n bytes *)
by rewrite /PRF p_shake /= -/spx_n shake_n.                                 (* which is PRF: SHAKE256 of the input, n bytes *)
qed.

(* Completeness: __PRF always terminates, with the result of the
   specification (total correctness: PRF_terminates and
   PRF_correct together). *)
lemma PRF_complete (_pk_seed _sk_seed : bytes) (_a : adrs) :
  phoare [ M.__PRF :
       to_list pkseed = _pk_seed
    /\ to_list skseed = _sk_seed
    /\ adrs_of adrs = _a
    ==>
       to_list res = PRF R.p _pk_seed _sk_seed _a ] = 1%r.
proof. by conseq PRF_terminates (PRF_correct _pk_seed _sk_seed _a). qed.

(* ------------------------------------------------------------------ *)
(* Section 10 / 11.2: F(PK.seed, ADRS, M_1), the n-byte chaining function of
   WOTS+ (Algorithm 5) and the FORS leaves (Algorithms 15 and 17). The input
   M_1 is the initial content of out (the function hashes in place).

   formosa-xmss: GenChainProof.thash_f_equiv (__thash_f ~ ThashF.thash_f):
   same shape, but RFC 8391 F derives a key and a bitmask with the PRF
   first; SLH-DSA has neither, so the proof gets simpler. *)

(* Termination: __F always terminates. *)
lemma F_terminates : islossless M.__F.
proof.
proc.                              (* replace the procedure by its body *)
inline M.f.                        (* inline the hash function it wraps *)
wp.                                (* the copies after the last call terminate *)
call squeeze_N_ll.                 (* squeeze the n output bytes: terminates (fips202) *)
call absorb_N_ll.                  (* absorb M_1 and the trail byte: terminates (fips202) *)
call absorb_32_ll.                 (* absorb ADRS: terminates (fips202) *)
call Adrs.adrs_toBytes_terminates. (* ADRS to 32 bytes: terminates (AdrsT) *)
call absorb_N_ll.                  (* absorb PK.seed: terminates (fips202) *)
call state_init_avx2_ll.           (* the zero state: terminates (fips202) *)
auto.                              (* the argument copies before it terminate *)
qed.

(* Correctness: if __F terminates, its result is the one of the
   specification (partial correctness). *)
lemma F_correct (_pk_seed : bytes) (_a : adrs) (_m1 : bytes) :
  hoare [ M.__F :
       to_list pkseed = _pk_seed
    /\ adrs_of adrs = _a
    /\ to_list out = _m1
    ==>
       to_list res = F R.p _pk_seed _a _m1 ].
proof.
proc.                                                                       (* replace the procedure by its body *)
inline M.f.                                                                 (* inline the hash function it wraps *)
wp.                                                                         (* the copies of the result *)
ecall (squeeze_N_h out0 st 136).                                            (* squeeze n bytes from the final state *)
ecall (absorb_N_h (_pk_seed ++ _a) out0 31 136).                            (* absorb M_1 with the trail byte: the full absorb *)
ecall (absorb_32_h _pk_seed adrs_bytes 0 136).                              (* absorb the ADRS bytes after PK.seed *)
ecall (Adrs.adrs_toBytes_correct _a).                                       (* the ADRS bytes are the address ADRS *)
ecall (absorb_N_h [] pkseed0 0 136).                                        (* absorb PK.seed into the zero state *)
ecall (state_init_avx2_h 136).                                              (* the zero state: nothing absorbed *)
auto.                                                                       (* the argument copies before it *)
have hn := spx_n_bounds.                                                    (* 16 <= n <= 32 *)
move=> &hr [#] hpk ha hm st0 hst0.                                          (* the inputs, and the zero state st0 *)
split.                                                                      (* absorb PK.seed: its precondition ... *)
- done.                                                                     (* ... the zero state has absorbed [] *)
move=> _ st1 [hst1 _].                                                      (* st1: PK.seed absorbed *)
split.                                                                      (* ADRS to bytes: its precondition ... *)
- done.                                                                     (* ... the input address *)
move=> _ ab hab.                                                            (* ab: the 32 bytes of ADRS *)
have hsza : size _a = 32 by rewrite -hab Array32.size_to_list.              (* ADRS has 32 bytes *)
have hszp : size _pk_seed = spx_n by rewrite -hpk Array_spx_n.size_to_list. (* PK.seed has n bytes *)
split.                                                                      (* absorb ADRS: the offset is |PK.seed| mod 136 ... *)
- by rewrite hszp modz_small 1:/# -hpk.                                     (* ... = n, as n < 136 *)
move=> _ st2 [hst2 _].                                                      (* st2: PK.seed || ADRS absorbed *)
split.                                                                      (* absorb M_1: the offset is |PK.seed || ADRS| mod 136 ... *)
- by rewrite size_cat hszp hsza modz_small 1:/# -hab.                       (* ... = n + 32, as n + 32 < 136 *)
move=> _ st3 hst3.                                                          (* st3: PK.seed || ADRS || M_1 absorbed, padded, permuted *)
split.                                                                      (* squeeze: its precondition ... *)
- by rewrite hst3 stavx2INV_from_st25.                                      (* ... st3 is a well-formed AVX2 state *)
move=> _ sq ->.                                                             (* the squeezed output *)
rewrite hst3 stavx2_from_st25K hm Array_spx_n.of_listK.                     (* the output is SQUEEZE1600 of ABSORB1600 of the input ... *)
- by rewrite size_SQUEEZE1600 /#.                                           (* ... a list of exactly n bytes *)
by rewrite /F p_shake /= -/spx_n shake_n.                                   (* which is F: SHAKE256 of the input, n bytes *)
qed.

(* Completeness: __F always terminates, with the result of the
   specification (total correctness: F_terminates and
   F_correct together). *)
lemma F_complete (_pk_seed : bytes) (_a : adrs) (_m1 : bytes) :
  phoare [ M.__F :
       to_list pkseed = _pk_seed
    /\ adrs_of adrs = _a
    /\ to_list out = _m1
    ==>
       to_list res = F R.p _pk_seed _a _m1 ] = 1%r.
proof. by conseq F_terminates (F_correct _pk_seed _a _m1). qed.

(* ------------------------------------------------------------------ *)
(* Section 10 / 11.2: H(PK.seed, ADRS, M_2), the 2n-to-n tree hash of XMSS
   (Algorithms 9 and 11) and FORS (Algorithms 15 and 17): M_2 = in1 || in2.

   formosa-xmss: Correctness_Hash.rand_hash_results (__thash_h ~
   Hash.rand_hash): same inputs, minus the two bitmasks and the key of RFC
   8391. *)

(* Termination: __H always terminates. *)
lemma H_terminates : islossless M.__H.
proof.
proc.                              (* replace the procedure by its body *)
inline M.h.                        (* inline the hash function it wraps *)
wp.                                (* the copies after the last call terminate *)
call squeeze_N_ll.                 (* squeeze the n output bytes: terminates (fips202) *)
call absorb_N_ll.                  (* absorb its second half and the trail byte: terminates (fips202) *)
call absorb_N_ll.                  (* absorb M_2's first half: terminates (fips202) *)
call absorb_32_ll.                 (* absorb ADRS: terminates (fips202) *)
call Adrs.adrs_toBytes_terminates. (* ADRS to 32 bytes: terminates (AdrsT) *)
call absorb_N_ll.                  (* absorb PK.seed: terminates (fips202) *)
call state_init_avx2_ll.           (* the zero state: terminates (fips202) *)
auto.                              (* the argument copies before it terminate *)
qed.

(* Correctness: if __H terminates, its result is the one of the
   specification (partial correctness). *)
lemma H_correct (_pk_seed : bytes) (_a : adrs) (_m1 _m2 : bytes) :
  hoare [ M.__H :
       to_list pkseed = _pk_seed
    /\ adrs_of adrs = _a
    /\ to_list in1 = _m1
    /\ to_list in2 = _m2
    ==>
       to_list res = H R.p _pk_seed _a (_m1 ++ _m2) ].
proof.
proc.                                                                       (* replace the procedure by its body *)
inline M.h.                                                                 (* inline the hash function it wraps *)
wp.                                                                         (* the copies of the result *)
ecall (squeeze_N_h out0 st 136).                                            (* squeeze n bytes from the final state *)
ecall (absorb_N_h (_pk_seed ++ _a ++ _m1) in20 31 136).                     (* absorb M_2's second half with the trail byte: the full absorb *)
ecall (absorb_N_h (_pk_seed ++ _a) in10 0 136).                             (* absorb its first half after PK.seed || ADRS *)
ecall (absorb_32_h _pk_seed adrs_bytes 0 136).                              (* absorb the ADRS bytes after PK.seed *)
ecall (Adrs.adrs_toBytes_correct _a).                                       (* the ADRS bytes are the address ADRS *)
ecall (absorb_N_h [] pkseed0 0 136).                                        (* absorb PK.seed into the zero state *)
ecall (state_init_avx2_h 136).                                              (* the zero state: nothing absorbed *)
auto.                                                                       (* the argument copies before it *)
have hn := spx_n_bounds.                                                    (* 16 <= n <= 32 *)
move=> &hr [#] hpk ha hm1 hm2 st0 hst0.                                     (* the inputs, and the zero state st0 *)
split.                                                                      (* absorb PK.seed: its precondition ... *)
- done.                                                                     (* ... the zero state has absorbed [] *)
move=> _ st1 [hst1 _].                                                      (* st1: PK.seed absorbed *)
split.                                                                      (* ADRS to bytes: its precondition ... *)
- done.                                                                     (* ... the input address *)
move=> _ ab hab.                                                            (* ab: the 32 bytes of ADRS *)
have hsza : size _a = 32 by rewrite -hab Array32.size_to_list.              (* ADRS has 32 bytes *)
have hszp : size _pk_seed = spx_n by rewrite -hpk Array_spx_n.size_to_list. (* PK.seed has n bytes *)
have hsz1 : size _m1 = spx_n by rewrite -hm1 Array_spx_n.size_to_list.      (* the first half has n bytes *)
split.                                                                      (* absorb ADRS: the offset is |PK.seed| mod 136 ... *)
- by rewrite hszp modz_small 1:/# -hpk.                                     (* ... = n, as n < 136 *)
move=> _ st2 [hst2 _].                                                      (* st2: PK.seed || ADRS absorbed *)
split.                                                                      (* absorb the first half: the offset is |PK.seed || ADRS| mod 136 ... *)
- by rewrite size_cat hszp hsza modz_small 1:/# -hab.                       (* ... = n + 32, as n + 32 < 136 *)
move=> _ st3 [hst3 _].                                                      (* st3: PK.seed || ADRS || first half absorbed *)
have hoff : size (_pk_seed ++ _a ++ _m1) %% 136 = 2 * spx_n + 32.           (* that length mod 136 is 2n + 32 ... *)
- by rewrite !size_cat hszp hsza hsz1 modz_small /#.                        (* ... as 2n + 32 < 136 *)
split.                                                                      (* absorb the second half: the offset is that length mod 136 ... *)
- by rewrite hoff -hm1.                                                     (* ... = 2n + 32, and st3 is that absorb *)
move=> _ st4 hst4.                                                          (* st4: the whole input absorbed, padded, permuted *)
split.                                                                      (* squeeze: its precondition ... *)
- by rewrite hst4 stavx2INV_from_st25.                                      (* ... st4 is a well-formed AVX2 state *)
move=> _ sq ->.                                                             (* the squeezed output *)
rewrite hst4 stavx2_from_st25K hm2 Array_spx_n.of_listK.                    (* the output is SQUEEZE1600 of ABSORB1600 of the input ... *)
- by rewrite size_SQUEEZE1600 /#.                                           (* ... a list of exactly n bytes *)
by rewrite /H p_shake /= -/spx_n shake_n !catA.                             (* which is H: SHAKE256 of PK.seed || ADRS || M_2, n bytes *)
qed.

(* Completeness: __H always terminates, with the result of the
   specification (total correctness: H_terminates and
   H_correct together). *)
lemma H_complete (_pk_seed : bytes) (_a : adrs) (_m1 _m2 : bytes) :
  phoare [ M.__H :
       to_list pkseed = _pk_seed
    /\ adrs_of adrs = _a
    /\ to_list in1 = _m1
    /\ to_list in2 = _m2
    ==>
       to_list res = H R.p _pk_seed _a (_m1 ++ _m2) ] = 1%r.
proof. by conseq H_terminates (H_correct _pk_seed _a _m1 _m2). qed.

(* ------------------------------------------------------------------ *)
(* Section 10 / 11.2: T_l(PK.seed, ADRS, M_l) for l = len: the compression
   of the len WOTS+ chain ends into the WOTS+ public key (Algorithms 6 and
   8).

   formosa-xmss: none: XMSS compresses the WOTS+ public key with an L-tree
   of H calls (LTReeProof.ltree_correct), SLH-DSA with one call of T_len. *)

(* Termination: __T_len always terminates. *)
lemma T_len_terminates : islossless M.__T_len.
proof.
proc.                              (* replace the procedure by its body *)
inline M.t_len.                    (* inline the hash function it wraps *)
wp.                                (* the copies after the last call terminate *)
call squeeze_N_ll.                 (* squeeze the n output bytes: terminates (fips202) *)
call absorb_LENN_ll.               (* absorb the len chain values and the trail byte: terminates (fips202) *)
call absorb_32_ll.                 (* absorb ADRS: terminates (fips202) *)
call Adrs.adrs_toBytes_terminates. (* ADRS to 32 bytes: terminates (AdrsT) *)
call absorb_N_ll.                  (* absorb PK.seed: terminates (fips202) *)
call state_init_avx2_ll.           (* the zero state: terminates (fips202) *)
auto.                              (* the argument copies before it terminate *)
qed.

(* Correctness: if __T_len terminates, its result is the one of the
   specification (partial correctness). *)
lemma T_len_correct (_pk_seed : bytes) (_a : adrs) (_ml : bytes) :
  hoare [ M.__T_len :
       to_list pkseed = _pk_seed
    /\ adrs_of adrs = _a
    /\ to_list chains = _ml
    ==>
       to_list res = T_l R.p _pk_seed _a _ml ].
proof.
proc.                                                                       (* replace the procedure by its body *)
inline M.t_len.                                                             (* inline the hash function it wraps *)
wp.                                                                         (* the copies of the result *)
ecall (squeeze_N_h out0 st 136).                                            (* squeeze n bytes from the final state *)
ecall (absorb_LENN_h (_pk_seed ++ _a) chains0 31 136).                      (* absorb the len chain ends with the trail byte: the full absorb *)
ecall (absorb_32_h _pk_seed adrs_bytes 0 136).                              (* absorb the ADRS bytes after PK.seed *)
ecall (Adrs.adrs_toBytes_correct _a).                                       (* the ADRS bytes are the address ADRS *)
ecall (absorb_N_h [] pkseed0 0 136).                                        (* absorb PK.seed into the zero state *)
ecall (state_init_avx2_h 136).                                              (* the zero state: nothing absorbed *)
auto.                                                                       (* the argument copies before it *)
have hn := spx_n_bounds.                                                    (* 16 <= n <= 32 *)
move=> &hr [#] hpk ha hm st0 hst0.                                          (* the inputs, and the zero state st0 *)
split.                                                                      (* absorb PK.seed: its precondition ... *)
- done.                                                                     (* ... the zero state has absorbed [] *)
move=> _ st1 [hst1 _].                                                      (* st1: PK.seed absorbed *)
split.                                                                      (* ADRS to bytes: its precondition ... *)
- done.                                                                     (* ... the input address *)
move=> _ ab hab.                                                            (* ab: the 32 bytes of ADRS *)
have hsza : size _a = 32 by rewrite -hab Array32.size_to_list.              (* ADRS has 32 bytes *)
have hszp : size _pk_seed = spx_n by rewrite -hpk Array_spx_n.size_to_list. (* PK.seed has n bytes *)
split.                                                                      (* absorb ADRS: the offset is |PK.seed| mod 136 ... *)
- by rewrite hszp modz_small 1:/# -hpk.                                     (* ... = n, as n < 136 *)
move=> _ st2 [hst2 _].                                                      (* st2: PK.seed || ADRS absorbed *)
split.                                                                      (* absorb the len chain ends: the offset is |PK.seed || ADRS| mod 136 ... *)
- by rewrite size_cat hszp hsza modz_small 1:/# -hab.                       (* ... = n + 32, as n + 32 < 136 *)
move=> _ st3 hst3.                                                          (* st3: PK.seed || ADRS || the len chain ends absorbed, padded, permuted *)
split.                                                                      (* squeeze: its precondition ... *)
- by rewrite hst3 stavx2INV_from_st25.                                      (* ... st3 is a well-formed AVX2 state *)
move=> _ sq ->.                                                             (* the squeezed output *)
rewrite hst3 stavx2_from_st25K hm Array_spx_n.of_listK.                     (* the output is SQUEEZE1600 of ABSORB1600 of the input ... *)
- by rewrite size_SQUEEZE1600 /#.                                           (* ... a list of exactly n bytes *)
by rewrite /T_l p_shake /= -/spx_n shake_n.                                 (* which is T_l: SHAKE256 of the input, n bytes *)
qed.

(* Completeness: __T_len always terminates, with the result of the
   specification (total correctness: T_len_terminates and
   T_len_correct together). *)
lemma T_len_complete (_pk_seed : bytes) (_a : adrs) (_ml : bytes) :
  phoare [ M.__T_len :
       to_list pkseed = _pk_seed
    /\ adrs_of adrs = _a
    /\ to_list chains = _ml
    ==>
       to_list res = T_l R.p _pk_seed _a _ml ] = 1%r.
proof. by conseq T_len_terminates (T_len_correct _pk_seed _a _ml). qed.

(* ------------------------------------------------------------------ *)
(* Section 10 / 11.2: T_l(PK.seed, ADRS, M_l) for l = k: the compression of
   the k FORS roots into the FORS public key (Algorithm 17, line 24).

   formosa-xmss: none (XMSS has no FORS). *)

(* Termination: __T_k always terminates. *)
lemma T_k_terminates : islossless M.__T_k.
proof.
proc.                              (* replace the procedure by its body *)
inline M.t_k.                      (* inline the hash function it wraps *)
wp.                                (* the copies after the last call terminate *)
call squeeze_N_ll.                 (* squeeze the n output bytes: terminates (fips202) *)
call absorb_KN_ll.                 (* absorb the k roots and the trail byte: terminates (fips202) *)
call absorb_32_ll.                 (* absorb ADRS: terminates (fips202) *)
call Adrs.adrs_toBytes_terminates. (* ADRS to 32 bytes: terminates (AdrsT) *)
call absorb_N_ll.                  (* absorb PK.seed: terminates (fips202) *)
call state_init_avx2_ll.           (* the zero state: terminates (fips202) *)
auto.                              (* the argument copies before it terminate *)
qed.

(* Correctness: if __T_k terminates, its result is the one of the
   specification (partial correctness). *)
lemma T_k_correct (_pk_seed : bytes) (_a : adrs) (_ml : bytes) :
  hoare [ M.__T_k :
       to_list pkseed = _pk_seed
    /\ adrs_of adrs = _a
    /\ to_list roots = _ml
    ==>
       to_list res = T_l R.p _pk_seed _a _ml ].
proof.
proc.                                                                       (* replace the procedure by its body *)
inline M.t_k.                                                               (* inline the hash function it wraps *)
wp.                                                                         (* the copies of the result *)
ecall (squeeze_N_h out0 st 136).                                            (* squeeze n bytes from the final state *)
ecall (absorb_KN_h (_pk_seed ++ _a) roots0 31 136).                         (* absorb the k roots with the trail byte: the full absorb *)
ecall (absorb_32_h _pk_seed adrs_bytes 0 136).                              (* absorb the ADRS bytes after PK.seed *)
ecall (Adrs.adrs_toBytes_correct _a).                                       (* the ADRS bytes are the address ADRS *)
ecall (absorb_N_h [] pkseed0 0 136).                                        (* absorb PK.seed into the zero state *)
ecall (state_init_avx2_h 136).                                              (* the zero state: nothing absorbed *)
auto.                                                                       (* the argument copies before it *)
have hn := spx_n_bounds.                                                    (* 16 <= n <= 32 *)
move=> &hr [#] hpk ha hm st0 hst0.                                          (* the inputs, and the zero state st0 *)
split.                                                                      (* absorb PK.seed: its precondition ... *)
- done.                                                                     (* ... the zero state has absorbed [] *)
move=> _ st1 [hst1 _].                                                      (* st1: PK.seed absorbed *)
split.                                                                      (* ADRS to bytes: its precondition ... *)
- done.                                                                     (* ... the input address *)
move=> _ ab hab.                                                            (* ab: the 32 bytes of ADRS *)
have hsza : size _a = 32 by rewrite -hab Array32.size_to_list.              (* ADRS has 32 bytes *)
have hszp : size _pk_seed = spx_n by rewrite -hpk Array_spx_n.size_to_list. (* PK.seed has n bytes *)
split.                                                                      (* absorb ADRS: the offset is |PK.seed| mod 136 ... *)
- by rewrite hszp modz_small 1:/# -hpk.                                     (* ... = n, as n < 136 *)
move=> _ st2 [hst2 _].                                                      (* st2: PK.seed || ADRS absorbed *)
split.                                                                      (* absorb the k roots: the offset is |PK.seed || ADRS| mod 136 ... *)
- by rewrite size_cat hszp hsza modz_small 1:/# -hab.                       (* ... = n + 32, as n + 32 < 136 *)
move=> _ st3 hst3.                                                          (* st3: PK.seed || ADRS || the k roots absorbed, padded, permuted *)
split.                                                                      (* squeeze: its precondition ... *)
- by rewrite hst3 stavx2INV_from_st25.                                      (* ... st3 is a well-formed AVX2 state *)
move=> _ sq ->.                                                             (* the squeezed output *)
rewrite hst3 stavx2_from_st25K hm Array_spx_n.of_listK.                     (* the output is SQUEEZE1600 of ABSORB1600 of the input ... *)
- by rewrite size_SQUEEZE1600 /#.                                           (* ... a list of exactly n bytes *)
by rewrite /T_l p_shake /= -/spx_n shake_n.                                 (* which is T_l: SHAKE256 of the input, n bytes *)
qed.

(* Completeness: __T_k always terminates, with the result of the
   specification (total correctness: T_k_terminates and
   T_k_correct together). *)
lemma T_k_complete (_pk_seed : bytes) (_a : adrs) (_ml : bytes) :
  phoare [ M.__T_k :
       to_list pkseed = _pk_seed
    /\ adrs_of adrs = _a
    /\ to_list roots = _ml
    ==>
       to_list res = T_l R.p _pk_seed _a _ml ] = 1%r.
proof. by conseq T_k_terminates (T_k_correct _pk_seed _a _ml). qed.

(* ------------------------------------------------------------------ *)
(* The parallel hashes: thash_x4 computes F (or PRF) on four lanes at
   once, in a 4-way Keccak state. Their termination is a supporting
   lemma of WotsT, XmssT and ForsT. *)

(* M's 4-way Keccak-f[1600] is that of fips202 ... *)
equiv keccakf1600_avx2x4_eq :
  M._keccakf1600_avx2x4 ~ Keccak1600_Jazz.M._keccakf1600_avx2x4 : ={arg} ==> ={res}.
proof.
by sim. (* the two bodies are the same code *)
qed.

(* ... so it always terminates. *)
lemma keccakf1600_avx2x4_ll : islossless M._keccakf1600_avx2x4.
proof.
conseq keccakf1600_avx2x4_eq Keccakf1600_avx2x4.keccakf1600_avx2x4_ll => //. (* lossless as fips202's _keccakf1600_avx2x4 *)
by move=> &1 _; exists arg{1}.                                               (* run it on the same argument *)
qed.

(* thash_x4 always terminates: it fills the 4-way state, permutes it once
   and copies out the four lanes, all in loops of fixed length. *)
lemma thash_x4_ll : islossless M.thash_x4_n____thash_x4.
proof.
proc.                         (* replace the procedure by its body *)
while (true) (4 - l).         (* the copy of the four lanes: variant 4 - l *)
- move=> z.                   (* one lane; z is the variant before it *)
  wp.                         (* the lane counter *)
  while (true) (inc - k).     (* its n/8 words: variant inc - k *)
  + by move=> z'; auto => /#. (* one word: the variant decreases *)
  by auto => /#.              (* the lane: the variant decreases *)
wp.                           (* the lane counter starts at 0 *)
call keccakf1600_avx2x4_ll.   (* the permutation terminates (fips202) *)
while (true) (25 - k).        (* the zero words up to 25: variant 25 - k *)
- by move=> z; auto => /#.    (* one word: the variant decreases *)
wp.                           (* the padding *)
while (true) (inc - k).       (* the four inputs, word by word: variant inc - k *)
- by move=> z; auto => /#.    (* one word: the variant decreases *)
wp.                           (* ADRS and the chain and hash addresses *)
while (true) (inc - k).       (* PK.seed, word by word: variant inc - k *)
- by move=> z; auto => /#.    (* one word: the variant decreases *)
by auto => /#.                (* the loops end *)
qed.

(* Its two wrappers: out-of-place ... *)
lemma thash_x4_wrap_ll : islossless M.thash_x4_n__thash_x4.
proof.
proc.                (* replace the procedure by its body *)
by call thash_x4_ll. (* the one call terminates *)
qed.

(* ... and in place. *)
lemma thash_x4_io_ll : islossless M.thash_x4_n__thash_x4_io.
proof.
proc.                (* replace the procedure by its body *)
wp.                  (* the copy back into io *)
by call thash_x4_ll. (* the one call terminates *)
qed.

(* The copy of n bytes always terminates: n/8 words. *)
lemma copy_nbytes_ll : islossless M.__copy_nbytes.
proof.
proc.                      (* replace the procedure by its body *)
while (true) (inc - i).    (* the words: variant inc - i *)
- by move=> z; auto => /#. (* one word: the variant decreases *)
by auto => /#.             (* the loop ends *)
qed.

(* The copy of n bytes is those bytes. *)
lemma copy_nbytes_correct (_x : W8.t Array_spx_n.t) :
  hoare [ M.__copy_nbytes : in_0 = _x ==> res = _x ].
proof.
proc.                                                                                                   (* replace the procedure by its body *)
have hn := spx_n_cases.                                                                                 (* n is 16, 24 or 32 *)
while (in_0 = _x /\ inc = spx_n %/ 8 /\ 0 <= i <= inc /\ forall j, 0 <= j < 8 * i => out.[j] = _x.[j]). (* bytes below 8i are copied *)
- auto => &hr [#] -> -> hi0 _ hprev hi /=.                                                              (* one 64-bit word *)
  split; 1: smt().                                                                                      (* the counter stays in range *)
  move=> j hj.                                                                                          (* byte j below 8(i + 1) *)
  rewrite Array_spx_n.initiE 1:/# /=.                                                                   (* byte j of the result *)
  rewrite WArray_spx_n.get8_set64E 1,2:/#.                                                              (* as an if on the written word *)
  case: (8 * i{hr} <= j < 8 * (i{hr} + 1)) => hj8 /=.                                                   (* inside the written word or not *)
  - rewrite WArray_spx_n.get64E W8u8.pack8bE 1:/# W8u8.Pack.initiE 1:/# /=.                             (* inside: byte j - 8i of the read word *)
    by rewrite /init8 WArray_spx_n.initiE 1:/# /= /#.                                                   (* which is byte j of the source *)
  by rewrite /init8 /get8 WArray_spx_n.initiE 1:/# /= hprev 1:/#.                                       (* outside: by the invariant *)
auto => &hr -> /=.                                                                                      (* the loop entry and exit *)
split; 1: smt().                                                                                        (* the invariant holds at entry *)
move=> i out hi [#] _ hi1 h.                                                                            (* at exit, i = n/8 *)
apply Array_spx_n.tP => j hj.                                                                           (* compare byte by byte *)
smt().                                                                                                  (* all n bytes are copied *)
qed.

(* ------------------------------------------------------------------ *)
(* thash_x4: four SHAKE hashes F(PK.seed, ADRS_l, M_l) side by side, one
   per 64-bit lane l of the 256-bit Keccak words (the x4 F and PRF of WOTS+
   chains and keys). Lane l uses ADRS with words 6 and 7 (chain and hash
   address) replaced by words 2 l and 2 l + 1 of w67, and the n input bytes
   at l * n.

   The proof: the state the code builds by hand is, in lane l, the absorb of
   PK.seed || ADRS_l || M_l (with the trail byte and the rate bit); after the
   4-way permutation lane l is its permutation, whose first n bytes are the
   SHAKE256 output. *)

(* The fips202 contract of the 4-way permutation, carried over to M. *)
hoare keccakf1600_avx2x4_h _a :
  M._keccakf1600_avx2x4 : a = _a ==> res = Keccak1600_avx2x4.st4x_map keccak_f1600_op _a.
proof.
conseq keccakf1600_avx2x4_eq (Keccakf1600_avx2x4.keccakf1600_avx2x4_h _a) => //. (* the same code as fips202's *)
by move=> &1 ->; exists _a.                                                      (* run on the same argument *)
qed.

(* Lane l of a 4-lane buffer: its n bytes at l * n. *)
op lane (x : W8.t Array_sk_bytes.t) (l : int) : bytes = mkseq (fun i => x.[l * spx_n + i]) spx_n.

(* The address of lane l: words 6 and 7 from w67. *)
op lane_adrs (a w67 : W32.t Array8.t) (l : int) : W32.t Array8.t =
  a.[6 <- w67.[2 * l]].[7 <- w67.[2 * l + 1]].

(* The SHAKE input of lane l: PK.seed || ADRS_l || M_l. *)
op x4_in (ps : bytes) (a w67 : W32.t Array8.t) (x : W8.t Array_sk_bytes.t) (l : int) : bytes =
  ps ++ adrs_of (lane_adrs a w67 l) ++ lane x l.

(* The input has 2 n + 32 bytes ... *)
lemma size_x4_in ps a w67 x l : size ps = spx_n => size (x4_in ps a w67 x l) = 2 * spx_n + 32.
proof.
move=> hps.                                                           (* PK.seed has n bytes *)
rewrite /x4_in !size_cat hps AdrsProps.size_adrs_of /lane size_mkseq. (* n + 32 + n *)
smt(spx_n_bounds).                                                    (* n is positive *)
qed.

(* ... and byte j is a byte of PK.seed, of ADRS_l or of M_l. *)
lemma nth_x4_in ps a w67 x l j :
  size ps = spx_n => 0 <= l < 4 => 0 <= j < 2 * spx_n + 32 =>
  nth W8.zero (x4_in ps a w67 x l) j
  = if j < spx_n then nth W8.zero ps j
    else if j < spx_n + 32 then (lane_adrs a w67 l).[(j - spx_n) %/ 4] \bits8 (3 - (j - spx_n) %% 4)
    else x.[l * spx_n + (j - spx_n - 32)].
proof.
move=> hps hl hj.                                           (* PK.seed has n bytes; a lane; a byte *)
rewrite /x4_in nth_cat size_cat hps AdrsProps.size_adrs_of. (* in PK.seed || ADRS_l or in M_l? *)
case: (j < spx_n + 32) => hj1.                              (* in PK.seed || ADRS_l ... *)
- rewrite nth_cat hps.                                      (* ... in PK.seed or in ADRS_l? *)
  case: (j < spx_n) => hj2 //.                              (* PK.seed: as it is *)
  by rewrite AdrsProps.nth_adrs_of 1:/#.                    (* ADRS_l: big-endian words *)
rewrite /lane nth_mkseq 1:/#.                               (* M_l: byte j - n - 32 of lane l *)
rewrite (_ : !(j < spx_n)) 1:/# /=.                         (* not in PK.seed *)
by congr; ring.                                             (* the same index *)
qed.

(* The words of the state the code builds, lane by lane, against the words
   of the absorb (absorb_word). Words 0 .. n/8 - 1: PK.seed, broadcast ... *)
lemma x4_pkseed (pk : W8.t Array_spx_n.t) a w67 x i l :
  0 <= i < spx_n %/ 8 => 0 <= l < 4 =>
  VPBROADCAST_4u64 (WArray_spx_n.get64_direct (WArray_spx_n.init8 (fun j => pk.[j])) (8 * i)) \bits64 l
  = (ABSORB1600 (W8.of_int 31) 136 (x4_in (to_list pk) a w67 x l)).[i].
proof.
move=> hi hl.                                                             (* a PK.seed word; a lane *)
have hn := spx_n_cases.                                                   (* n is 16, 24 or 32 *)
have hps : size (to_list pk) = spx_n by rewrite Array_spx_n.size_to_list. (* PK.seed has n bytes *)
rewrite Keccak1600_avx2x4.VPBROADCAST_4u64_bits64 1://.                   (* every lane holds the loaded word *)
apply eq_sym.                                                             (* the absorb word ... *)
apply absorb_word.                                                        (* ... bytewise *)
- by rewrite size_x4_in //; smt().                                        (* the input is short *)
- smt().                                                                  (* a state word *)
move=> b hb.                                                              (* byte b *)
rewrite size_x4_in // (_ : 8 * i + b < 2 * spx_n + 32) 1:/# /=.           (* an input byte *)
rewrite nth_x4_in // 1:/# (_ : 8 * i + b < spx_n) 1:/# /=.                (* of PK.seed *)
rewrite nth_spx_n 1:/#.                                                   (* byte 8 i + b of pk *)
rewrite /get64_direct W8u8.pack8bE 1:// W8u8.Pack.initiE 1:// /=.         (* byte b of the load *)
by rewrite WArray_spx_n.initiE 1:/#.                                      (* is byte 8 i + b of pk *)
qed.

(* ... words n/8 .. n/8 + 2: ADRS words 0 .. 5, byte-swapped and broadcast ... *)
lemma x4_adrs ps (a w67 : W32.t Array8.t) x j l :
  size ps = spx_n => 0 <= j < 3 => 0 <= l < 4 =>
  VPBROADCAST_4u64 (VPSHUFB_256 (WArray32.get256_direct (WArray32.init32 (fun i => a.[i])) 0)
    (W256.of_int 5450820224535587589046646557282624883716316803370763927244989279700374323715) \bits64 j) \bits64 l
  = (ABSORB1600 (W8.of_int 31) 136 (x4_in ps a w67 x l)).[spx_n %/ 8 + j].
proof.
move=> hps hj hl.                                                                            (* PK.seed has n bytes; an ADRS qword; a lane *)
have hn := spx_n_cases.                                                                      (* n is 16, 24 or 32 *)
rewrite Keccak1600_avx2x4.VPBROADCAST_4u64_bits64 1://.                                      (* every lane holds qword j *)
apply eq_sym.                                                                                (* the absorb word ... *)
apply absorb_word.                                                                           (* ... bytewise *)
- by rewrite size_x4_in //; smt().                                                           (* the input is short *)
- smt().                                                                                     (* a state word *)
move=> b hb.                                                                                 (* byte b *)
rewrite size_x4_in // (_ : 8 * (spx_n %/ 8 + j) + b < 2 * spx_n + 32) 1:/# /=.               (* an input byte *)
rewrite nth_x4_in // 1:/# (_ : !(8 * (spx_n %/ 8 + j) + b < spx_n)) 1:/#
        (_ : 8 * (spx_n %/ 8 + j) + b < spx_n + 32) 1:/# /=.                                 (* of ADRS_l *)
rewrite bits64_bits8_256 1,2:/# vpshufb_bswap32_bits8 1:/# AdrsProps.get256_adrs_bits8 1:/#. (* the swapped byte of the load *)
have -> : (8 * (spx_n %/ 8 + j) + b - spx_n) = 8 * j + b by smt().                           (* ADRS byte 8 j + b *)
rewrite /lane_adrs !Array8.get_setE 1,2:/# (_ : (8 * j + b) %/ 4 <> 7) 1:/#
        (_ : (8 * j + b) %/ 4 <> 6) 1:/# /=.                                                 (* words 0 .. 5 are those of ADRS *)
by congr; smt().                                                                             (* the same byte *)
qed.

(* ... word n/8 + 3: ADRS words 6 and 7 of lane l, from w67 ... *)
lemma x4_w67 ps (a w67 : W32.t Array8.t) x l :
  size ps = spx_n => 0 <= l < 4 =>
  VPSHUFB_256 (WArray32.get256_direct (WArray32.init32 (fun i => w67.[i])) 0)
    (W256.of_int 5450820224535587589046646557282624883716316803370763927244989279700374323715) \bits64 l
  = (ABSORB1600 (W8.of_int 31) 136 (x4_in ps a w67 x l)).[spx_n %/ 8 + 3].
proof.
move=> hps hl.                                                                               (* PK.seed has n bytes; a lane *)
have hn := spx_n_cases.                                                                      (* n is 16, 24 or 32 *)
apply eq_sym.                                                                                (* the absorb word ... *)
apply absorb_word.                                                                           (* ... bytewise *)
- by rewrite size_x4_in //; smt().                                                           (* the input is short *)
- smt().                                                                                     (* a state word *)
move=> b hb.                                                                                 (* byte b *)
rewrite size_x4_in // (_ : 8 * (spx_n %/ 8 + 3) + b < 2 * spx_n + 32) 1:/# /=.               (* an input byte *)
rewrite nth_x4_in // 1:/# (_ : !(8 * (spx_n %/ 8 + 3) + b < spx_n)) 1:/#
        (_ : 8 * (spx_n %/ 8 + 3) + b < spx_n + 32) 1:/# /=.                                 (* of ADRS_l *)
rewrite bits64_bits8_256 1,2:/# vpshufb_bswap32_bits8 1:/# AdrsProps.get256_adrs_bits8 1:/#. (* the swapped byte of the load *)
have -> : (8 * (spx_n %/ 8 + 3) + b - spx_n) = 24 + b by smt().                              (* ADRS byte 24 + b *)
rewrite /lane_adrs !Array8.get_setE 1,2:/#.                                                  (* words 6 and 7 of ADRS_l *)
case: (b < 4) => hb4.                                                                        (* word 6 or word 7 *)
- rewrite (_ : (24 + b) %/ 4 = 6) 1:/# /=.                                                   (* word 6: w67.[2 l] *)
  by congr; smt().                                                                           (* the same byte *)
rewrite (_ : (24 + b) %/ 4 = 7) 1:/# /=.                                                     (* word 7: w67.[2 l + 1] *)
by congr; smt().                                                                             (* the same byte *)
qed.

(* ... words n/8 + 4 + k: word k of each lane's input ... *)
lemma x4_msg ps (a w67 : W32.t Array8.t) (x : W8.t Array_sk_bytes.t) k l :
  size ps = spx_n => 0 <= k < spx_n %/ 8 => 0 <= l < 4 =>
  WArray_sk_bytes.get64_direct (WArray_sk_bytes.init8 (fun i => x.[i])) (l * spx_n + 8 * k)
  = (ABSORB1600 (W8.of_int 31) 136 (x4_in ps a w67 x l)).[spx_n %/ 8 + 4 + k].
proof.
move=> hps hk hl.                                                                  (* PK.seed has n bytes; a message word; a lane *)
have hn := spx_n_cases.                                                            (* n is 16, 24 or 32 *)
apply eq_sym.                                                                      (* the absorb word ... *)
apply absorb_word.                                                                 (* ... bytewise *)
- by rewrite size_x4_in //; smt().                                                 (* the input is short *)
- smt().                                                                           (* a state word *)
move=> b hb.                                                                       (* byte b *)
rewrite size_x4_in // (_ : 8 * (spx_n %/ 8 + 4 + k) + b < 2 * spx_n + 32) 1:/# /=. (* an input byte *)
rewrite nth_x4_in // 1:/# (_ : !(8 * (spx_n %/ 8 + 4 + k) + b < spx_n)) 1:/#
        (_ : !(8 * (spx_n %/ 8 + 4 + k) + b < spx_n + 32)) 1:/# /=.                (* of M_l *)
rewrite /get64_direct W8u8.pack8bE 1:// W8u8.Pack.initiE 1:// /=.                  (* byte b of the load *)
rewrite WArray_sk_bytes.initiE 1:/# /=.                                            (* a byte of x *)
by congr; smt().                                                                   (* the same byte *)
qed.

(* ... word (2 n + 32)/8: THASH_X4_PAD_1F, the trail byte right after the
   input ... *)
lemma x4_pad1F ps (a w67 : W32.t Array8.t) x l :
  size ps = spx_n => 0 <= l < 4 =>
  W256.of_int 194590153796987103689458225493986751267109480675054880555039 \bits64 l
  = (ABSORB1600 (W8.of_int 31) 136 (x4_in ps a w67 x l)).[(spx_n + 32 + spx_n) %/ 8].
proof.
move=> hps hl.                                                                 (* PK.seed has n bytes; a lane *)
have hn := spx_n_cases.                                                        (* n is 16, 24 or 32 *)
apply eq_sym.                                                                  (* the absorb word ... *)
apply absorb_word.                                                             (* ... bytewise *)
- by rewrite size_x4_in //; smt().                                             (* the input is short *)
- smt().                                                                       (* a state word *)
move=> b hb.                                                                   (* byte b *)
rewrite size_x4_in // bits64_bits8_256 1,2:// pad1F_bits8 1:/#.                (* the byte of the constant *)
rewrite (_ : !(8 * ((spx_n + 32 + spx_n) %/ 8) + b < 2 * spx_n + 32)) 1:/# /=. (* past the input *)
rewrite (_ : (8 * l + b) %% 8 = b) 1:/#.                                       (* byte b of the lane *)
case: (b = 0) => [-> /=|hb0].                                                  (* the trail byte or not *)
- smt().                                                                       (* 0x1F right after the input *)
rewrite (_ : 8 * ((spx_n + 32 + spx_n) %/ 8) + b <> 2 * spx_n + 32) 1:/# /=.   (* not the trail byte *)
rewrite (_ : 8 * ((spx_n + 32 + spx_n) %/ 8) + b <> 135) 1:/# /=.              (* nor the rate byte: zero *)
by [].                                                                         (* both are zero *)
qed.

(* ... word 16: THASH_X4_PAD_80, the rate bit in byte 135 ... *)
lemma x4_pad80 ps (a w67 : W32.t Array8.t) x l :
  size ps = spx_n => 0 <= l < 4 =>
  W256.of_int (-57896044618658097708646941636650613544546956437755979579936703605971808681984) \bits64 l
  = (ABSORB1600 (W8.of_int 31) 136 (x4_in ps a w67 x l)).[136 %/ 8 - 1].
proof.
move=> hps hl.                                                                          (* PK.seed has n bytes; a lane *)
have hn := spx_n_cases.                                                                 (* n is 16, 24 or 32 *)
apply eq_sym.                                                                           (* the absorb word ... *)
apply absorb_word.                                                                      (* ... bytewise *)
- by rewrite size_x4_in //; smt().                                                      (* the input is short *)
- smt().                                                                                (* a state word *)
move=> b hb.                                                                            (* byte b *)
rewrite size_x4_in // bits64_bits8_256 1,2:// pad80_bits8 1:/# /=.                      (* the byte of the constant *)
rewrite (_ : !(128 + b < 2 * spx_n + 32)) 1:/# (_ : 128 + b <> 2 * spx_n + 32) 1:/# /=. (* past the input and the trail byte *)
rewrite (_ : (8 * l + b) %% 8 = b) 1:/#.                                                (* byte b of the lane *)
smt().                                                                                  (* 0x80 in byte 135, else zero *)
qed.

(* ... and the other words are zero. *)
lemma x4_zero ps (a w67 : W32.t Array8.t) x i l :
  size ps = spx_n => (spx_n + 32 + spx_n) %/ 8 < i < 25 => i <> 16 => 0 <= l < 4 =>
  W64.zero = (ABSORB1600 (W8.of_int 31) 136 (x4_in ps a w67 x l)).[i].
proof.
move=> hps hi h16 hl.                (* PK.seed has n bytes; a word past the trail byte, not 16; a lane *)
have hn := spx_n_cases.              (* n is 16, 24 or 32 *)
apply eq_sym.                        (* the absorb word ... *)
apply absorb_word.                   (* ... bytewise *)
- by rewrite size_x4_in //; smt().   (* the input is short *)
- smt().                             (* a state word *)
move=> b hb.                         (* byte b *)
rewrite size_x4_in // W8u8.get_zero. (* a zero byte *)
smt().                               (* past the input, neither trail nor rate byte *)
qed.

(* x4_ok st i: word i of st is, in each lane l, word i of the absorb of
   lane l's input. *)
op x4_ok (ps : bytes) (a w : W32.t Array8.t) (x : W8.t Array_sk_bytes.t) (st : W256.t Array25.t) (i : int) =
  forall l, 0 <= l < 4 => st.[i] \bits64 l = (ABSORB1600 (W8.of_int 31) 136 (x4_in ps a w x l)).[i].

(* Writing another word keeps it ... *)
lemma x4_ok_set ps a w x (st : W256.t Array25.t) i j v :
  i <> j => x4_ok ps a w x st i => x4_ok ps a w x st.[j <- v] i.
proof.
move=> hij hok l hl.                                              (* another word; lane l *)
rewrite Array25.get_set_if (_ : !(0 <= j < 25 /\ i = j)) 1:/# /=. (* word i is unchanged *)
by rewrite hok.                                                   (* and was right *)
qed.

(* ... and writing the right word makes it. *)
lemma x4_ok_setE ps a w x (st : W256.t Array25.t) i v :
  0 <= i < 25 =>
  (forall l, 0 <= l < 4 => v \bits64 l = (ABSORB1600 (W8.of_int 31) 136 (x4_in ps a w x l)).[i]) =>
  x4_ok ps a w x st.[i <- v] i.
proof.
move=> hi hv l hl.                      (* a state word; lane l *)
by rewrite Array25.get_setE 1:// /= hv. (* the written word is right *)
qed.

(* Correctness: lane l of the output is F(PK.seed, ADRS_l, M_l). *)
lemma thash_x4_correct (_ps : bytes) (_a _w : W32.t Array8.t) (_x : W8.t Array_sk_bytes.t) :
  hoare [ M.thash_x4_n____thash_x4 :
    to_list pkseed = _ps /\ adrs = _a /\ w67 = _w /\ in_0 = _x ==>
    forall l, 0 <= l < 4 => lane res l = F R.p _ps (adrs_of (lane_adrs _a _w l)) (lane _x l) ].
proof.
proc.                                                                                                                                (* replace the procedure by its body *)
seq 23 : (forall l, 0 <= l < 4 =>
           Keccak1600_avx2x4.st4x_get st l = ABSORB1600 (W8.of_int 31) 136 (x4_in _ps _a _w _x l)).                                  (* lane l of the built state is the absorb of its input *)
- conseq (_ : _ ==> forall i, 0 <= i < 25 => x4_ok _ps _a _w _x st i).                                                               (* word by word *)
  + move=> &hr _ st' hst l hl.                                                                                                       (* lane l *)
    apply Array25.tP => i hi.                                                                                                        (* word i *)
    by rewrite Keccak1600_avx2x4.st4x_getiE 1,2:// hst.                                                                              (* is right *)
  while (size _ps = spx_n /\ (spx_n + 32 + spx_n) %/ 8 + 1 <= k <= 25
         /\ v = W256.of_int 0
         /\ forall i, 0 <= i < k \/ i = 16 => x4_ok _ps _a _w _x st i).                                                              (* the zero words: words below k and 16 are right *)
  + wp.                                                                                                                              (* one word, written unless it is word 16 *)
    skip.                                                                                                                            (* nothing before it *)
    move=> &hr [#] hps hk0 hk1 hv hok hk.                                                                                            (* the invariant, k < 25 *)
    have hn := spx_n_cases.                                                                                                          (* n is 16, 24 or 32 *)
    case: (k{hr} <> 136 %/ 8 - 1) => hk16 /=.                                                                                        (* not word 16: written *)
    * rewrite hv /=.                                                                                                                 (* with zero *)
      split; 1: smt().                                                                                                               (* the bounds ... *)
      split; 1: smt().                                                                                                               (* ... of k *)
      move=> i hi.                                                                                                                   (* a word below k + 1 *)
      case: (i = k{hr}) => [->|hik].                                                                                                 (* the new word ... *)
      - apply x4_ok_setE; 1: smt().                                                                                                  (* ... is written ... *)
        move=> l hl.                                                                                                                 (* ... in lane l ... *)
        rewrite -(x4_zero _ps _a _w _x k{hr} l) 1..4:/#.                                                                             (* ... with the zero word of the absorb *)
        by rewrite zero256_bits64.                                                                                                   (* zero *)
      by apply x4_ok_set; smt().                                                                                                     (* an old word: kept *)
    rewrite hv /=.                                                                                                                   (* word 16: skipped *)
    do 2! (split; 1: smt()).                                                                                                         (* the bounds of k *)
    move=> i hi.                                                                                                                     (* a word below k + 1 *)
    case: (i = k{hr}) => [->|hik].                                                                                                   (* word 16 ... *)
    - smt().                                                                                                                         (* ... was right *)
    by apply hok; smt().                                                                                                             (* an old word *)
  wp.                                                                                                                                (* the padding *)
  while (size _ps = spx_n /\ in_0 = _x /\ inc = spx_n %/ 8 /\ 0 <= k <= inc
         /\ forall i, 0 <= i < spx_n %/ 8 + 4 + k => x4_ok _ps _a _w _x st i).                                                       (* the message words: words below n/8 + 4 + k are right *)
  + auto.                                                                                                                            (* one word *)
    move=> &hr [#] hps -> -> hk0 hk1 hok hk /=.                                                                                      (* the invariant, k < n/8 *)
    have hn := spx_n_cases.                                                                                                          (* n is 16, 24 or 32 *)
    split; 1: smt().                                                                                                                 (* the bounds ... *)
    split; 1: smt().                                                                                                                 (* ... of k *)
    move=> i hi.                                                                                                                     (* a word below n/8 + 4 + k + 1 *)
    case: (i = spx_n %/ 8 + 4 + k{hr}) => [->|hik].                                                                                  (* the new word ... *)
    * apply x4_ok_setE; 1: smt().                                                                                                    (* ... is written ... *)
      move=> l hl.                                                                                                                   (* ... in lane l ... *)
      have [h0 [h1 [h2 h3]]] := u256_insert4
        (WArray_sk_bytes.get64_direct (WArray_sk_bytes.init8 ("_.[_]" _x)) (8 * k{hr}))
        (WArray_sk_bytes.get64_direct (WArray_sk_bytes.init8 ("_.[_]" _x)) (spx_n + 8 * k{hr}))
        (WArray_sk_bytes.get64_direct (WArray_sk_bytes.init8 ("_.[_]" _x)) (2 * spx_n + 8 * k{hr}))
        (WArray_sk_bytes.get64_direct (WArray_sk_bytes.init8 ("_.[_]" _x)) (3 * spx_n + 8 * k{hr})).                                 (* ... with word k of lane l's input *)
      have : l = 0 \/ l = 1 \/ l = 2 \/ l = 3 by smt().                                                                              (* lane by lane *)
      move=> [|[|[|]]] ->.                                                                                                           (* one goal per lane *)
      - rewrite h0.                                                                                                                  (* lane 0 *)
        have := x4_msg _ps _a _w _x k{hr} 0 _ _ _; 1..3: smt().                                                                      (* word k of M_0 *)
        move=> <-.                                                                                                                   (* is the loaded word *)
        by rewrite (_ : 0 * spx_n + 8 * k{hr} = 8 * k{hr}) 1:/#.                                                                     (* at 8 k *)
      - rewrite h1.                                                                                                                  (* lane 1 *)
        have := x4_msg _ps _a _w _x k{hr} 1 _ _ _; 1..3: smt().                                                                      (* word k of M_1 *)
        by move=> <-.                                                                                                                (* is the loaded word *)
      - rewrite h2.                                                                                                                  (* lane 2 *)
        have := x4_msg _ps _a _w _x k{hr} 2 _ _ _; 1..3: smt().                                                                      (* word k of M_2 *)
        by move=> <-.                                                                                                                (* is the loaded word *)
      rewrite h3.                                                                                                                    (* lane 3 *)
      have := x4_msg _ps _a _w _x k{hr} 3 _ _ _; 1..3: smt().                                                                        (* word k of M_3 *)
      by move=> <-.                                                                                                                  (* is the loaded word *)
    by apply x4_ok_set; smt().                                                                                                       (* an old word: kept *)
  wp.                                                                                                                                (* the ADRS words *)
  while (to_list pkseed = _ps /\ adrs = _a /\ w67 = _w /\ in_0 = _x /\ inc = spx_n %/ 8 /\ 0 <= k <= inc
         /\ forall i, 0 <= i < k => x4_ok _ps _a _w _x st i).                                                                        (* the PK.seed words: words below k are right *)
  + auto.                                                                                                                            (* one word *)
    move=> &hr [#] hps -> -> -> -> hk0 hk1 hok hk /=.                                                                                (* the invariant, k < n/8 *)
    have hn := spx_n_cases.                                                                                                          (* n is 16, 24 or 32 *)
    split; 1: smt().                                                                                                                 (* the bounds ... *)
    split; 1: smt().                                                                                                                 (* ... of k *)
    move=> i hi.                                                                                                                     (* a word below k + 1 *)
    case: (i = k{hr}) => [->|hik].                                                                                                   (* the new word ... *)
    * apply x4_ok_setE; 1: smt().                                                                                                    (* ... is written ... *)
      move=> l hl.                                                                                                                   (* ... in lane l ... *)
      have := x4_pkseed pkseed{hr} _a _w _x k{hr} l _ _; 1,2: smt().                                                                 (* ... with word k of PK.seed *)
      by rewrite hps => <-.                                                                                                          (* the broadcast word *)
    by apply x4_ok_set; smt().                                                                                                       (* an old word: kept *)
  auto.                                                                                                                              (* the start, and the straight-line code between the loops *)
  move=> &hr [#] hps -> -> -> /=.                                                                                                    (* the inputs *)
  have hn := spx_n_cases.                                                                                                            (* n is 16, 24 or 32 *)
  have hsz : size _ps = spx_n by rewrite -hps Array_spx_n.size_to_list.                                                              (* PK.seed has n bytes *)
  split; 1: smt().                                                                                                                   (* the PK.seed loop starts *)
  move=> k0 st0 hk [#] _ hk0 hk1 hok.                                                                                                (* it ends: PK.seed words right *)
  rewrite (_ : (spx_n + 32 + spx_n) %/ 8 <> 136 %/ 8 - 1) 1:/# /=.                                                                   (* the input never ends at word 16 *)
  rewrite hsz /=.                                                                                                                    (* PK.seed has n bytes *)
  split.                                                                                                                             (* the message loop starts ... *)
  + split; 1: smt().                                                                                                                 (* ... at k = 0 ... *)
    move=> i hi.                                                                                                                     (* ... with the words below n/8 + 4 right *)
    case: (i = spx_n %/ 8 + 3) => [->|h3].                                                                                           (* word n/8 + 3 ... *)
    * apply x4_ok_setE; 1: smt().                                                                                                    (* ... is written ... *)
      move=> l hl.                                                                                                                   (* ... in lane l ... *)
      have := x4_w67 _ps _a _w _x l hsz hl.                                                                                          (* ... with ADRS_l words 6, 7 *)
      by move=> <-.                                                                                                                  (* the swapped w67 qword l *)
    apply x4_ok_set; 1: smt().                                                                                                       (* other words: kept *)
    case: (i = spx_n %/ 8 + 2) => [->|h2].                                                                                           (* word n/8 + 2 ... *)
    * apply x4_ok_setE; 1: smt().                                                                                                    (* ... is written ... *)
      move=> l hl.                                                                                                                   (* ... in lane l ... *)
      rewrite VPERMQ_bcast2.                                                                                                         (* ... with ADRS qword 2, broadcast *)
      have := x4_adrs _ps _a _w _x 2 l hsz _ hl; 1: smt().                                                                           (* ADRS words 4, 5 *)
      by move=> <-.                                                                                                                  (* the same word *)
    apply x4_ok_set; 1: smt().                                                                                                       (* other words: kept *)
    case: (i = spx_n %/ 8 + 1) => [->|h1].                                                                                           (* word n/8 + 1 ... *)
    * apply x4_ok_setE; 1: smt().                                                                                                    (* ... is written ... *)
      move=> l hl.                                                                                                                   (* ... in lane l ... *)
      rewrite VPERMQ_bcast1.                                                                                                         (* ... with ADRS qword 1, broadcast *)
      have := x4_adrs _ps _a _w _x 1 l hsz _ hl; 1: smt().                                                                           (* ADRS words 2, 3 *)
      by move=> <-.                                                                                                                  (* the same word *)
    apply x4_ok_set; 1: smt().                                                                                                       (* other words: kept *)
    case: (i = spx_n %/ 8) => [->|h0].                                                                                               (* word n/8 ... *)
    * apply x4_ok_setE; 1: smt().                                                                                                    (* ... is written ... *)
      move=> l hl.                                                                                                                   (* ... in lane l ... *)
      rewrite (_ : W8.zero = W8.of_int 0) 1:// VPERMQ_bcast0.                                                                        (* ... with ADRS qword 0, broadcast *)
      have := x4_adrs _ps _a _w _x 0 l hsz _ hl; 1: smt().                                                                           (* ADRS words 0, 1 *)
      by [].                                                                                                                         (* the same word *)
    apply x4_ok_set; 1: smt().                                                                                                       (* other words: kept *)
    by apply hok; smt().                                                                                                             (* a PK.seed word: right *)
  have h80 : W256.of_int 57896044618658097714924043372037294308723028227884584459520880401941320957952
           = W256.of_int (-57896044618658097708646941636650613544546956437755979579936703605971808681984).                           (* PAD_80, as simplified *)
  + by rewrite -(W256.of_int_mod (-57896044618658097708646941636650613544546956437755979579936703605971808681984)).                  (* modulo 2^256 *)
  move=> k1 st1 hk' [hk0' hok'].                                                                                                     (* the message loop ends: words below 2 n/8 + 4 right *)
  rewrite h80.                                                                                                                       (* PAD_80 *)
  split.                                                                                                                             (* the zero loop starts ... *)
  + split; 1: smt().                                                                                                                 (* ... after the trail word ... *)
    move=> i hi.                                                                                                                     (* ... with the words up to it and word 16 right *)
    case: (i = 16) => [->|h16].                                                                                                      (* word 16 ... *)
    * apply x4_ok_setE; 1: smt().                                                                                                    (* ... is written ... *)
      move=> l hl.                                                                                                                   (* ... in lane l ... *)
      have := x4_pad80 _ps _a _w _x l hsz hl.                                                                                        (* ... with the rate bit *)
      by [].                                                                                                                         (* the same word *)
    apply x4_ok_set; 1: smt().                                                                                                       (* other words: kept *)
    case: (i = (spx_n + 32 + spx_n) %/ 8) => [->|hp].                                                                                (* the trail word ... *)
    * apply x4_ok_setE; 1: smt().                                                                                                    (* ... is written ... *)
      move=> l hl.                                                                                                                   (* ... in lane l ... *)
      have := x4_pad1F _ps _a _w _x l hsz hl.                                                                                        (* ... with the trail byte *)
      by move=> <-.                                                                                                                  (* the same word *)
    apply x4_ok_set; 1: smt().                                                                                                       (* other words: kept *)
    by apply hok'; smt().                                                                                                            (* a word below: right *)
  move=> k2 st2 hk2 [hk20 hok2] i hi.                                                                                                (* the zero loop ends at k = 25 *)
  by apply hok2; smt().                                                                                                              (* all 25 words are right *)
seq 1 : (forall l, 0 <= l < 4 =>
           Keccak1600_avx2x4.st4x_get st l = keccak_f1600_op (ABSORB1600 (W8.of_int 31) 136 (x4_in _ps _a _w _x l))).
- ecall (keccakf1600_avx2x4_h st).                                                                                                   (* the 4-way permutation (fips202) *)
  skip.                                                                                                                              (* nothing before it *)
  move=> &hr hst st' -> l hl.                                                                                                        (* the permuted state, lane l *)
  by rewrite Keccak1600_avx2x4.st4x_get_map 1:// hst.                                                                                (* is the permuted absorb of lane l *)
while (0 <= l <= 4
  /\ (forall l, 0 <= l < 4 =>
        Keccak1600_avx2x4.st4x_get st l = keccak_f1600_op (ABSORB1600 (W8.of_int 31) 136 (x4_in _ps _a _w _x l)))
  /\ (forall l' i, 0 <= l' < l => 0 <= i < spx_n =>
        out.[l' * spx_n + i] = (keccak_f1600_op (ABSORB1600 (W8.of_int 31) 136 (x4_in _ps _a _w _x l'))).[i %/ 8] \bits8 (i %% 8))). (* lanes l' < l are copied out *)
- wp.                                                                                                                                (* the lane counter *)
  while (0 <= l < 4 /\ inc = spx_n %/ 8 /\ 0 <= k <= inc
    /\ (forall l, 0 <= l < 4 =>
          Keccak1600_avx2x4.st4x_get st l = keccak_f1600_op (ABSORB1600 (W8.of_int 31) 136 (x4_in _ps _a _w _x l)))
    /\ (forall l' i, 0 <= l' < l => 0 <= i < spx_n =>
          out.[l' * spx_n + i] = (keccak_f1600_op (ABSORB1600 (W8.of_int 31) 136 (x4_in _ps _a _w _x l'))).[i %/ 8] \bits8 (i %% 8))
    /\ (forall i, 0 <= i < 8 * k =>
          out.[l * spx_n + i] = (keccak_f1600_op (ABSORB1600 (W8.of_int 31) 136 (x4_in _ps _a _w _x l))).[i %/ 8] \bits8 (i %% 8))). (* and words k' < k of lane l *)
  + auto.                                                                                                                            (* one word *)
    move=> &hr [#] hl0 hl1 -> hk0 hk1 hst hprev hcur hk.                                                                             (* the invariant, k < n/8 *)
    have hn := spx_n_cases.                                                                                                          (* n is 16, 24 or 32 *)
    have ht : WArray800.get64_direct (WArray800.init256 (fun i => st{hr}.[i])) (8 * (4 * k{hr} + l{hr}))
              = (keccak_f1600_op (ABSORB1600 (W8.of_int 31) 136 (x4_in _ps _a _w _x l{hr}))).[k{hr}].                                (* the word read *)
    * rewrite (Keccak1600_avx2x4.get64_init256 st{hr} (4 * k{hr} + l{hr})) 1:/#.                                                     (* is lane l of word k *)
      rewrite (_ : (4 * k{hr} + l{hr}) %/ 4 = k{hr}) 1:/# (_ : (4 * k{hr} + l{hr}) %% 4 = l{hr}) 1:/#.                               (* of the state *)
      by rewrite -Keccak1600_avx2x4.st4x_getiE 1,2:/# hst.                                                                           (* word k of the permuted lane l *)
    rewrite ht /=.                                                                                                                   (* the stored word *)
    have hout : forall j, 0 <= j < 4 * spx_n =>
      (Array_sk_bytes.init (WArray_sk_bytes.get8 (WArray_sk_bytes.set64_direct (WArray_sk_bytes.init8 (fun i => out{hr}.[i])) (l{hr} * spx_n + 8 * k{hr})
         (keccak_f1600_op (ABSORB1600 (W8.of_int 31) 136 (x4_in _ps _a _w _x l{hr}))).[k{hr}]))).[j]
      = if l{hr} * spx_n + 8 * k{hr} <= j < l{hr} * spx_n + 8 * k{hr} + 8
        then (keccak_f1600_op (ABSORB1600 (W8.of_int 31) 136 (x4_in _ps _a _w _x l{hr}))).[k{hr}] \bits8 (j - (l{hr} * spx_n + 8 * k{hr}))
        else out{hr}.[j].                                                                                                            (* the store, bytewise *)
    * move=> j hj.                                                                                                                   (* byte j *)
      rewrite Array_sk_bytes.initiE 1:/# /= WArray_sk_bytes.get8_set64_directE 1:/#.                                                 (* of the store *)
      - rewrite /sk_bytes.                                                                                                           (* it fits in the buffer ... *)
        have : l{hr} = 0 \/ l{hr} = 1 \/ l{hr} = 2 \/ l{hr} = 3 by smt().                                                            (* ... for each lane *)
        by move=> [|[|[|]]] -> /=; smt().                                                                                            (* lane by lane *)
      case: (l{hr} * spx_n + 8 * k{hr} <= j < l{hr} * spx_n + 8 * k{hr} + 8) => // _.                                                (* outside the word ... *)
      by rewrite /get8 WArray_sk_bytes.initiE 1:/#.                                                                                  (* ... the old byte *)
    split; 1: smt().                                                                                                                 (* the lane bound *)
    split; 1: smt().                                                                                                                 (* the word counter *)
    split; 1: by [].                                                                                                                 (* the permuted state *)
    split.                                                                                                                           (* the lanes before ... *)
    - move=> l' i hl' hi.                                                                                                            (* byte i of lane l' < l *)
      have hle : (l' + 1) * spx_n <= l{hr} * spx_n by apply StdOrder.IntOrder.ler_wpmul2r; smt().                                    (* lies before lane l *)
      have hl4 : (l{hr} + 1) * spx_n <= 4 * spx_n by apply StdOrder.IntOrder.ler_wpmul2r; smt().                                     (* lane l fits *)
      have h0 : 0 <= l' * spx_n by apply StdOrder.IntOrder.mulr_ge0; smt().                                                          (* lane l' starts at 0 or later *)
      rewrite hout 1:/#.                                                                                                             (* the store ... *)
      rewrite (_ : !(l{hr} * spx_n + 8 * k{hr} <= l' * spx_n + i < l{hr} * spx_n + 8 * k{hr} + 8)) 1:/# /=.                          (* ... misses it *)
      by rewrite hprev.                                                                                                              (* as before *)
    move=> i hi.                                                                                                                     (* byte i of lane l *)
    have hl4 : (l{hr} + 1) * spx_n <= 4 * spx_n by apply StdOrder.IntOrder.ler_wpmul2r; smt().                                       (* lane l fits *)
    have h0 : 0 <= l{hr} * spx_n by apply StdOrder.IntOrder.mulr_ge0; smt().                                                         (* lane l starts at 0 or later *)
    rewrite hout 1:/#.                                                                                                               (* the store *)
    case: (8 * k{hr} <= i) => hik.                                                                                                   (* the new word or an old one *)
    - rewrite (_ : l{hr} * spx_n + 8 * k{hr} <= l{hr} * spx_n + i < l{hr} * spx_n + 8 * k{hr} + 8) 1:/# /=.                          (* new: inside the store *)
      by rewrite (_ : i %/ 8 = k{hr}) 1:/# (_ : i %% 8 = l{hr} * spx_n + i - (l{hr} * spx_n + 8 * k{hr})) 1:/#.                      (* byte i mod 8 of word k *)
    rewrite (_ : !(l{hr} * spx_n + 8 * k{hr} <= l{hr} * spx_n + i < l{hr} * spx_n + 8 * k{hr} + 8)) 1:/# /=.                         (* old: outside the store *)
    by rewrite hcur 1:/#.                                                                                                            (* as before *)
  auto.                                                                                                                              (* the word counter starts at 0 *)
  move=> &hr [#] hl0 hl1 hst hprev hl4 /=.                                                                                           (* the invariant, l < 4 *)
  have hn := spx_n_cases.                                                                                                            (* n is 16, 24 or 32 *)
  split; 1: smt().                                                                                                                   (* the inner invariant holds at k = 0 *)
  move=> k0 out0 hk [#] _ _ _ hk1 _ hprev' hcur'.                                                                                    (* the inner loop ends *)
  split; 1: smt().                                                                                                                   (* the lane bound *)
  split; 1: by [].                                                                                                                   (* the permuted state *)
  move=> l' i hl' hi.                                                                                                                (* byte i of lane l' <= l *)
  case: (l' < l{hr}) => hll.                                                                                                         (* an earlier lane ... *)
  - by rewrite hprev' 1:/#.                                                                                                          (* ... as before *)
  rewrite (_ : l' = l{hr}) 1:/#.                                                                                                     (* ... or lane l *)
  by rewrite hcur' 1:/#.                                                                                                             (* all its n bytes *)
auto.                                                                                                                                (* the lane counter starts at 0 *)
move=> &hr hst /=.                                                                                                                   (* the permuted state *)
have hn := spx_n_cases.                                                                                                              (* n is 16, 24 or 32 *)
split; 1: smt().                                                                                                                     (* the invariant holds at l = 0 *)
move=> l0 out0 hl0 [#] _ hl4 _ hout l1 hl1.                                                                                          (* the loop ends; lane l1 *)
rewrite /F p_shake /= -/spx_n shake_n.                                                                                               (* F is the sponge *)
rewrite -/(x4_in _ps _a _w _x l1).                                                                                                   (* of the lane input *)
apply (eq_from_nth W8.zero).                                                                                                         (* compare bytewise *)
- by rewrite /lane size_mkseq size_SQUEEZE1600 /#.                                                                                   (* both have n bytes *)
move=> i.                                                                                                                            (* byte i *)
rewrite /lane size_mkseq => hi.                                                                                                      (* of the n bytes *)
rewrite nth_mkseq 1:/# /= hout 1,2:/#.                                                                                               (* the copied byte *)
rewrite squeeze_one_block 1,2:/#.                                                                                                    (* the squeezed byte *)
by rewrite Keccak1600_updstate.stbytes_get 1:/#.                                                                                     (* the same state byte *)
qed.

(* Its two wrappers: out-of-place ... *)
lemma thash_x4_wrap_correct (_ps : bytes) (_a _w : W32.t Array8.t) (_x : W8.t Array_sk_bytes.t) :
  hoare [ M.thash_x4_n__thash_x4 :
    to_list pkseed = _ps /\ adrs = _a /\ w67 = _w /\ in_0 = _x ==>
    forall l, 0 <= l < 4 => lane res l = F R.p _ps (adrs_of (lane_adrs _a _w l)) (lane _x l) ].
proof.
proc.                                    (* replace the procedure by its body *)
by call (thash_x4_correct _ps _a _w _x). (* the one call *)
qed.

(* ... and in place: the four lanes of io are hashed. *)
lemma thash_x4_io_correct (_ps : bytes) (_a _w : W32.t Array8.t) (_x : W8.t Array_sk_bytes.t) :
  hoare [ M.thash_x4_n__thash_x4_io :
    to_list pkseed = _ps /\ adrs = _a /\ w67 = _w /\ io = _x ==>
    forall l, 0 <= l < 4 => lane res l = F R.p _ps (adrs_of (lane_adrs _a _w l)) (lane _x l) ].
proof.
proc.                                        (* replace the procedure by its body *)
wp.                                          (* the copy back into io *)
call (thash_x4_correct _ps _a _w _x).        (* the hash of the lanes of io *)
auto.                                        (* the argument copies *)
move=> &hr [#] -> -> -> -> /= r hr l hl.     (* the hashed lanes r; lane l *)
rewrite -hr 1://.                            (* lane l of r *)
congr.                                       (* the same buffer: *)
apply Array_sk_bytes.tP => i hi.             (* byte i *)
by rewrite Array_sk_bytes.initiE 1:// /= hi. (* is copied from r *)
qed.

end HashShakeT.

(* ==================================================================== *)
(* Hash, for the SHA2 parameter sets with n = 16 (SLH-DSA-SHA2-128s/f). *)
abstract theory HashSha2sT.

clone import BaseSha2sT.BaseSha2sT as B.
import R.
import Array_adrsc_fors WArray_adrsc_fors Array_fors_kpad8_bytes
 WArray_fors_kpad8_bytes Array_fors_roots Array_fors_sig WArray_fors_sig
 Array_fors_tree_bytes Array_ht_sig Array_idx_leaf_len Array_idx_tree_len
 Array_md_len Array_mgf1_out256 Array_spx_k Array_spx_m Array_spx_sig
 Array_xmss_sig WArray_xmss_sig Array_xmss_stack_bytes WArray_xmss_stack_bytes
 Array_xmss_tree_bytes WArray_xmss_tree_bytes.

(* ------------------------------------------------------------------ *)
(* Section 10 / 11.2: PRF_msg(SK.prf, opt_rand, M') with M' = toByte(0, 1)
   || toByte(|ctx|, 1) || ctx || M read from memory: the randomizer R of
   Algorithm 19 line 3. SHAKE256 for SHAKE, HMAC-SHA-256 (n = 16) or HMAC-
   SHA-512 (n = 24, 32) for SHA2.

   formosa-xmss: none (XMSS derives r with its PRF,
   Correctness_Hash.prf_correctness, and has no HMAC); the memory reading is
   the one of hash_message_correct. *)

(* Termination: __PRF_msg always terminates. *)
lemma PRF_msg_terminates : islossless M.__PRF_msg.
proof. admit. qed.

(* Correctness: if __PRF_msg terminates, its result is the one of the
   specification (partial correctness). *)
lemma PRF_msg_correct (_sk_prf _opt_rand _msg : bytes) :
  hoare [ M.__PRF_msg :
       to_list skprf = _sk_prf
    /\ to_list optrand = _opt_rand
    /\ ctx_msg Glob.mem ctx_ptr ctx_len msg_ptr msg_len = _msg
    /\ to_uint ctx_len <= 255
    /\ to_uint ctx_ptr + to_uint ctx_len < W64.modulus
    /\ to_uint msg_ptr + to_uint msg_len < W64.modulus
    ==>
       to_list res = PRF_msg R.p _sk_prf _opt_rand _msg ].
proof. admit. qed.

(* Completeness: __PRF_msg always terminates, with the result of the
   specification (total correctness: PRF_msg_terminates and
   PRF_msg_correct together). *)
lemma PRF_msg_complete (_sk_prf _opt_rand _msg : bytes) :
  phoare [ M.__PRF_msg :
       to_list skprf = _sk_prf
    /\ to_list optrand = _opt_rand
    /\ ctx_msg Glob.mem ctx_ptr ctx_len msg_ptr msg_len = _msg
    /\ to_uint ctx_len <= 255
    /\ to_uint ctx_ptr + to_uint ctx_len < W64.modulus
    /\ to_uint msg_ptr + to_uint msg_len < W64.modulus
    ==>
       to_list res = PRF_msg R.p _sk_prf _opt_rand _msg ] = 1%r.
proof. by conseq PRF_msg_terminates (PRF_msg_correct _sk_prf _opt_rand _msg). qed.

(* ------------------------------------------------------------------ *)
(* Section 10 / 11.2: H_msg(R, PK.seed, PK.root, M'), the m-byte digest of
   Algorithms 19 and 20 (line 5 resp. 8): SHAKE256 for SHAKE, MGF1-SHA-256
   (n = 16) or MGF1-SHA-512 (n = 24, 32) of a SHA-2 digest for SHA2.

   formosa-xmss: Correctness_Hash.hash_message_correct (__hash_message ~
   M_Hash.hash): the reading of the message from memory carries over; the
   hash differs (and SHA-256 itself is axiomatised there). *)

(* Termination: __H_msg always terminates. *)
lemma H_msg_terminates : islossless M.__H_msg.
proof. admit. qed.

(* Correctness: if __H_msg terminates, its result is the one of the
   specification (partial correctness). *)
lemma H_msg_correct (_r _pk_seed _pk_root _msg : bytes) :
  hoare [ M.__H_msg :
       to_list r = _r
    /\ to_list pkseed = _pk_seed
    /\ to_list pkroot = _pk_root
    /\ ctx_msg Glob.mem ctx_ptr ctx_len msg_ptr msg_len = _msg
    /\ to_uint ctx_len <= 255
    /\ to_uint ctx_ptr + to_uint ctx_len < W64.modulus
    /\ to_uint msg_ptr + to_uint msg_len < W64.modulus
    ==>
       to_list res = H_msg R.p _r _pk_seed _pk_root _msg ].
proof. admit. qed.

(* Completeness: __H_msg always terminates, with the result of the
   specification (total correctness: H_msg_terminates and
   H_msg_correct together). *)
lemma H_msg_complete (_r _pk_seed _pk_root _msg : bytes) :
  phoare [ M.__H_msg :
       to_list r = _r
    /\ to_list pkseed = _pk_seed
    /\ to_list pkroot = _pk_root
    /\ ctx_msg Glob.mem ctx_ptr ctx_len msg_ptr msg_len = _msg
    /\ to_uint ctx_len <= 255
    /\ to_uint ctx_ptr + to_uint ctx_len < W64.modulus
    /\ to_uint msg_ptr + to_uint msg_len < W64.modulus
    ==>
       to_list res = H_msg R.p _r _pk_seed _pk_root _msg ] = 1%r.
proof. by conseq H_msg_terminates (H_msg_correct _r _pk_seed _pk_root _msg). qed.

(* ------------------------------------------------------------------ *)
(* Section 10 / 11.2: PRF(PK.seed, SK.seed, ADRS): the n-byte secret values
   of WOTS+ (Algorithms 6 and 7) and FORS (Algorithm 14).

   formosa-xmss: Correctness_Hash.prf_keygen_correctness (__prf_keygen ~
   Hash.prf_keygen, PRF(SK.seed, PK.seed || ADRS) of the RFC 8391 errata):
   the closest one. *)

(* Termination: __PRF always terminates. *)
lemma PRF_terminates : islossless M.__PRF.
proof. admit. qed.

(* Correctness: if __PRF terminates, its result is the one of the
   specification (partial correctness). *)
lemma PRF_correct (_pk_seed _sk_seed : bytes) (_a : adrs) :
  hoare [ M.__PRF :
       cache_ok _pk_seed h_cache
    /\ to_list skseed = _sk_seed
    /\ adrs_of adrs = _a
    ==>
       to_list res = PRF R.p _pk_seed _sk_seed _a ].
proof. admit. qed.

(* Completeness: __PRF always terminates, with the result of the
   specification (total correctness: PRF_terminates and
   PRF_correct together). *)
lemma PRF_complete (_pk_seed _sk_seed : bytes) (_a : adrs) :
  phoare [ M.__PRF :
       cache_ok _pk_seed h_cache
    /\ to_list skseed = _sk_seed
    /\ adrs_of adrs = _a
    ==>
       to_list res = PRF R.p _pk_seed _sk_seed _a ] = 1%r.
proof. by conseq PRF_terminates (PRF_correct _pk_seed _sk_seed _a). qed.

(* ------------------------------------------------------------------ *)
(* Section 10 / 11.2: F(PK.seed, ADRS, M_1), the n-byte chaining function of
   WOTS+ (Algorithm 5) and the FORS leaves (Algorithms 15 and 17). The input
   M_1 is the initial content of out (the function hashes in place).

   formosa-xmss: GenChainProof.thash_f_equiv (__thash_f ~ ThashF.thash_f):
   same shape, but RFC 8391 F derives a key and a bitmask with the PRF
   first; SLH-DSA has neither, so the proof gets simpler. *)

(* Termination: __F always terminates. *)
lemma F_terminates : islossless M.__F.
proof. admit. qed.

(* Correctness: if __F terminates, its result is the one of the
   specification (partial correctness). *)
lemma F_correct (_pk_seed : bytes) (_a : adrs) (_m1 : bytes) :
  hoare [ M.__F :
       cache_ok _pk_seed h_cache
    /\ adrs_of adrs = _a
    /\ to_list out = _m1
    ==>
       to_list res = F R.p _pk_seed _a _m1 ].
proof. admit. qed.

(* Completeness: __F always terminates, with the result of the
   specification (total correctness: F_terminates and
   F_correct together). *)
lemma F_complete (_pk_seed : bytes) (_a : adrs) (_m1 : bytes) :
  phoare [ M.__F :
       cache_ok _pk_seed h_cache
    /\ adrs_of adrs = _a
    /\ to_list out = _m1
    ==>
       to_list res = F R.p _pk_seed _a _m1 ] = 1%r.
proof. by conseq F_terminates (F_correct _pk_seed _a _m1). qed.

(* ------------------------------------------------------------------ *)
(* Section 10 / 11.2: H(PK.seed, ADRS, M_2), the 2n-to-n tree hash of XMSS
   (Algorithms 9 and 11) and FORS (Algorithms 15 and 17): M_2 = in1 || in2.

   formosa-xmss: Correctness_Hash.rand_hash_results (__thash_h ~
   Hash.rand_hash): same inputs, minus the two bitmasks and the key of RFC
   8391. *)

(* Termination: __H always terminates. *)
lemma H_terminates : islossless M.__H.
proof. admit. qed.

(* Correctness: if __H terminates, its result is the one of the
   specification (partial correctness). *)
lemma H_correct (_pk_seed : bytes) (_a : adrs) (_m1 _m2 : bytes) :
  hoare [ M.__H :
       cache_ok _pk_seed h_cache
    /\ adrs_of adrs = _a
    /\ to_list in1 = _m1
    /\ to_list in2 = _m2
    ==>
       to_list res = H R.p _pk_seed _a (_m1 ++ _m2) ].
proof. admit. qed.

(* Completeness: __H always terminates, with the result of the
   specification (total correctness: H_terminates and
   H_correct together). *)
lemma H_complete (_pk_seed : bytes) (_a : adrs) (_m1 _m2 : bytes) :
  phoare [ M.__H :
       cache_ok _pk_seed h_cache
    /\ adrs_of adrs = _a
    /\ to_list in1 = _m1
    /\ to_list in2 = _m2
    ==>
       to_list res = H R.p _pk_seed _a (_m1 ++ _m2) ] = 1%r.
proof. by conseq H_terminates (H_correct _pk_seed _a _m1 _m2). qed.

(* ------------------------------------------------------------------ *)
(* Section 10 / 11.2: T_l(PK.seed, ADRS, M_l) for l = len: the compression
   of the len WOTS+ chain ends into the WOTS+ public key (Algorithms 6 and
   8).

   formosa-xmss: none: XMSS compresses the WOTS+ public key with an L-tree
   of H calls (LTReeProof.ltree_correct), SLH-DSA with one call of T_len. *)

(* Termination: __T_len always terminates. *)
lemma T_len_terminates : islossless M.__T_len.
proof. admit. qed.

(* Correctness: if __T_len terminates, its result is the one of the
   specification (partial correctness). *)
lemma T_len_correct (_pk_seed : bytes) (_a : adrs) (_ml : bytes) :
  hoare [ M.__T_len :
       cache_ok _pk_seed h_cache
    /\ adrs_of adrs = _a
    /\ to_list chains = _ml
    ==>
       to_list res = T_l R.p _pk_seed _a _ml ].
proof. admit. qed.

(* Completeness: __T_len always terminates, with the result of the
   specification (total correctness: T_len_terminates and
   T_len_correct together). *)
lemma T_len_complete (_pk_seed : bytes) (_a : adrs) (_ml : bytes) :
  phoare [ M.__T_len :
       cache_ok _pk_seed h_cache
    /\ adrs_of adrs = _a
    /\ to_list chains = _ml
    ==>
       to_list res = T_l R.p _pk_seed _a _ml ] = 1%r.
proof. by conseq T_len_terminates (T_len_correct _pk_seed _a _ml). qed.

(* ------------------------------------------------------------------ *)
(* Section 10 / 11.2: T_l(PK.seed, ADRS, M_l) for l = k: the compression of
   the k FORS roots into the FORS public key (Algorithm 17, line 24).

   formosa-xmss: none (XMSS has no FORS). *)

(* Termination: __T_k always terminates. *)
lemma T_k_terminates : islossless M.__T_k.
proof. admit. qed.

(* Correctness: if __T_k terminates, its result is the one of the
   specification (partial correctness). *)
lemma T_k_correct (_pk_seed : bytes) (_a : adrs) (_ml : bytes) :
  hoare [ M.__T_k :
       cache_ok _pk_seed h_cache
    /\ adrs_of adrs = _a
    /\ to_list roots = _ml
    ==>
       to_list res = T_l R.p _pk_seed _a _ml ].
proof. admit. qed.

(* Completeness: __T_k always terminates, with the result of the
   specification (total correctness: T_k_terminates and
   T_k_correct together). *)
lemma T_k_complete (_pk_seed : bytes) (_a : adrs) (_ml : bytes) :
  phoare [ M.__T_k :
       cache_ok _pk_seed h_cache
    /\ adrs_of adrs = _a
    /\ to_list roots = _ml
    ==>
       to_list res = T_l R.p _pk_seed _a _ml ] = 1%r.
proof. by conseq T_k_terminates (T_k_correct _pk_seed _a _ml). qed.

(* ------------------------------------------------------------------ *)
(* The parallel hashes: f_x8 computes F (or PRF) on eight lanes at once,
   with SHA-256 on 8-way AVX2 vectors. Their termination is a supporting
   lemma of WotsT, XmssT and ForsT. *)

(* __F_x8 always terminates. Admitted with the other SHA2 lemmas: its
   loops count bytes of the SHA-256 blocks. *)
lemma F_x8_ll : islossless M.__F_x8.
proof.
admit. (* the SHA2 code is not yet integrated *)
qed.

(* Its two wrappers: out-of-place ... *)
lemma f_x8_ll : islossless M.f_x8.
proof.
proc.            (* replace the procedure by its body *)
by call F_x8_ll. (* the one call terminates *)
qed.

(* ... and in place. *)
lemma f_x8_io_ll : islossless M.f_x8_io.
proof.
proc.            (* replace the procedure by its body *)
by call F_x8_ll. (* the one call terminates *)
qed.

(* The 8-way copy of the cached SHA-256 state always terminates: 8
   words. *)
lemma sha256_x8_state_cache_ll : islossless M.__sha256_x8_state_cache.
proof.
proc.                      (* replace the procedure by its body *)
while (true) (inc - i).    (* the words: variant inc - i *)
- by move=> z; auto => /#. (* one word: the variant decreases *)
by auto => /#.             (* the loop ends *)
qed.

(* The copy of n bytes always terminates: n/8 words. *)
lemma copy_nbytes_ll : islossless M.__copy_nbytes.
proof.
proc.                      (* replace the procedure by its body *)
while (true) (inc - i).    (* the words: variant inc - i *)
- by move=> z; auto => /#. (* one word: the variant decreases *)
by auto => /#.             (* the loop ends *)
qed.

end HashSha2sT.

(* ==================================================================== *)
(* Hash, for the SHA2 parameter sets with n = 24 and 32 (SLH-DSA-
   SHA2-192s/f, -256s/f). *)
abstract theory HashSha2lT.

clone import BaseSha2lT.BaseSha2lT as B.
import R.
import Array_adrsc_2n WArray_adrsc_2n Array_adrsc_fors WArray_adrsc_fors
 Array_adrsc_n WArray_adrsc_n Array_adrsc_wots WArray_adrsc_wots
 Array_fors_kpad_bytes WArray_fors_kpad_bytes Array_fors_roots Array_fors_sig
 WArray_fors_sig Array_fors_tree_bytes Array_hmac512_bytes
 WArray_hmac512_bytes Array_ht_sig Array_idx_leaf_len Array_idx_tree_len
 Array_lanes2_bytes WArray_lanes2_bytes Array_md_len Array_mgf1_seed512
 Array_seeds_bytes Array_sk_bytes WArray_sk_bytes Array_spx_k Array_spx_len
 Array_spx_len1 Array_spx_m Array_spx_n WArray_spx_n Array_spx_sig
 Array_wots_lanes Array_wots_lanes8_bytes WArray_wots_lanes8_bytes
 Array_wots_lanes_bytes WArray_wots_lanes_bytes Array_wots_sig WArray_wots_sig
 Array_wots_sig8 WArray_wots_sig8 Array_xmss_sig WArray_xmss_sig
 Array_xmss_stack_bytes WArray_xmss_stack_bytes Array_xmss_tree_bytes
 WArray_xmss_tree_bytes.

(* ------------------------------------------------------------------ *)
(* Section 10 / 11.2: PRF_msg(SK.prf, opt_rand, M') with M' = toByte(0, 1)
   || toByte(|ctx|, 1) || ctx || M read from memory: the randomizer R of
   Algorithm 19 line 3. SHAKE256 for SHAKE, HMAC-SHA-256 (n = 16) or HMAC-
   SHA-512 (n = 24, 32) for SHA2.

   formosa-xmss: none (XMSS derives r with its PRF,
   Correctness_Hash.prf_correctness, and has no HMAC); the memory reading is
   the one of hash_message_correct. *)

(* Termination: __PRF_msg always terminates. *)
lemma PRF_msg_terminates : islossless M.__PRF_msg.
proof. admit. qed.

(* Correctness: if __PRF_msg terminates, its result is the one of the
   specification (partial correctness). *)
lemma PRF_msg_correct (_sk_prf _opt_rand _msg : bytes) :
  hoare [ M.__PRF_msg :
       to_list skprf = _sk_prf
    /\ to_list optrand = _opt_rand
    /\ ctx_msg Glob.mem ctx_ptr ctx_len msg_ptr msg_len = _msg
    /\ to_uint ctx_len <= 255
    /\ to_uint ctx_ptr + to_uint ctx_len < W64.modulus
    /\ to_uint msg_ptr + to_uint msg_len < W64.modulus
    ==>
       to_list res = PRF_msg R.p _sk_prf _opt_rand _msg ].
proof. admit. qed.

(* Completeness: __PRF_msg always terminates, with the result of the
   specification (total correctness: PRF_msg_terminates and
   PRF_msg_correct together). *)
lemma PRF_msg_complete (_sk_prf _opt_rand _msg : bytes) :
  phoare [ M.__PRF_msg :
       to_list skprf = _sk_prf
    /\ to_list optrand = _opt_rand
    /\ ctx_msg Glob.mem ctx_ptr ctx_len msg_ptr msg_len = _msg
    /\ to_uint ctx_len <= 255
    /\ to_uint ctx_ptr + to_uint ctx_len < W64.modulus
    /\ to_uint msg_ptr + to_uint msg_len < W64.modulus
    ==>
       to_list res = PRF_msg R.p _sk_prf _opt_rand _msg ] = 1%r.
proof. by conseq PRF_msg_terminates (PRF_msg_correct _sk_prf _opt_rand _msg). qed.

(* ------------------------------------------------------------------ *)
(* Section 10 / 11.2: H_msg(R, PK.seed, PK.root, M'), the m-byte digest of
   Algorithms 19 and 20 (line 5 resp. 8): SHAKE256 for SHAKE, MGF1-SHA-256
   (n = 16) or MGF1-SHA-512 (n = 24, 32) of a SHA-2 digest for SHA2.

   formosa-xmss: Correctness_Hash.hash_message_correct (__hash_message ~
   M_Hash.hash): the reading of the message from memory carries over; the
   hash differs (and SHA-256 itself is axiomatised there). *)

(* Termination: __H_msg always terminates. *)
lemma H_msg_terminates : islossless M.__H_msg.
proof. admit. qed.

(* Correctness: if __H_msg terminates, its result is the one of the
   specification (partial correctness). *)
lemma H_msg_correct (_r _pk_seed _pk_root _msg : bytes) :
  hoare [ M.__H_msg :
       to_list r = _r
    /\ to_list pkseed = _pk_seed
    /\ to_list pkroot = _pk_root
    /\ ctx_msg Glob.mem ctx_ptr ctx_len msg_ptr msg_len = _msg
    /\ to_uint ctx_len <= 255
    /\ to_uint ctx_ptr + to_uint ctx_len < W64.modulus
    /\ to_uint msg_ptr + to_uint msg_len < W64.modulus
    ==>
       to_list res = H_msg R.p _r _pk_seed _pk_root _msg ].
proof. admit. qed.

(* Completeness: __H_msg always terminates, with the result of the
   specification (total correctness: H_msg_terminates and
   H_msg_correct together). *)
lemma H_msg_complete (_r _pk_seed _pk_root _msg : bytes) :
  phoare [ M.__H_msg :
       to_list r = _r
    /\ to_list pkseed = _pk_seed
    /\ to_list pkroot = _pk_root
    /\ ctx_msg Glob.mem ctx_ptr ctx_len msg_ptr msg_len = _msg
    /\ to_uint ctx_len <= 255
    /\ to_uint ctx_ptr + to_uint ctx_len < W64.modulus
    /\ to_uint msg_ptr + to_uint msg_len < W64.modulus
    ==>
       to_list res = H_msg R.p _r _pk_seed _pk_root _msg ] = 1%r.
proof. by conseq H_msg_terminates (H_msg_correct _r _pk_seed _pk_root _msg). qed.

(* ------------------------------------------------------------------ *)
(* Section 10 / 11.2: PRF(PK.seed, SK.seed, ADRS): the n-byte secret values
   of WOTS+ (Algorithms 6 and 7) and FORS (Algorithm 14).

   formosa-xmss: Correctness_Hash.prf_keygen_correctness (__prf_keygen ~
   Hash.prf_keygen, PRF(SK.seed, PK.seed || ADRS) of the RFC 8391 errata):
   the closest one. *)

(* Termination: __PRF always terminates. *)
lemma PRF_terminates : islossless M.__PRF.
proof. admit. qed.

(* Correctness: if __PRF terminates, its result is the one of the
   specification (partial correctness). *)
lemma PRF_correct (_pk_seed _sk_seed : bytes) (_a : adrs) :
  hoare [ M.__PRF :
       cache_ok _pk_seed h_cache
    /\ to_list skseed = _sk_seed
    /\ adrs_of adrs = _a
    ==>
       to_list res = PRF R.p _pk_seed _sk_seed _a ].
proof. admit. qed.

(* Completeness: __PRF always terminates, with the result of the
   specification (total correctness: PRF_terminates and
   PRF_correct together). *)
lemma PRF_complete (_pk_seed _sk_seed : bytes) (_a : adrs) :
  phoare [ M.__PRF :
       cache_ok _pk_seed h_cache
    /\ to_list skseed = _sk_seed
    /\ adrs_of adrs = _a
    ==>
       to_list res = PRF R.p _pk_seed _sk_seed _a ] = 1%r.
proof. by conseq PRF_terminates (PRF_correct _pk_seed _sk_seed _a). qed.

(* ------------------------------------------------------------------ *)
(* Section 10 / 11.2: F(PK.seed, ADRS, M_1), the n-byte chaining function of
   WOTS+ (Algorithm 5) and the FORS leaves (Algorithms 15 and 17). The input
   M_1 is the initial content of out (the function hashes in place).

   formosa-xmss: GenChainProof.thash_f_equiv (__thash_f ~ ThashF.thash_f):
   same shape, but RFC 8391 F derives a key and a bitmask with the PRF
   first; SLH-DSA has neither, so the proof gets simpler. *)

(* Termination: __F always terminates. *)
lemma F_terminates : islossless M.__F.
proof. admit. qed.

(* Correctness: if __F terminates, its result is the one of the
   specification (partial correctness). *)
lemma F_correct (_pk_seed : bytes) (_a : adrs) (_m1 : bytes) :
  hoare [ M.__F :
       cache_ok _pk_seed h_cache
    /\ adrs_of adrs = _a
    /\ to_list out = _m1
    ==>
       to_list res = F R.p _pk_seed _a _m1 ].
proof. admit. qed.

(* Completeness: __F always terminates, with the result of the
   specification (total correctness: F_terminates and
   F_correct together). *)
lemma F_complete (_pk_seed : bytes) (_a : adrs) (_m1 : bytes) :
  phoare [ M.__F :
       cache_ok _pk_seed h_cache
    /\ adrs_of adrs = _a
    /\ to_list out = _m1
    ==>
       to_list res = F R.p _pk_seed _a _m1 ] = 1%r.
proof. by conseq F_terminates (F_correct _pk_seed _a _m1). qed.

(* ------------------------------------------------------------------ *)
(* Section 10 / 11.2: H(PK.seed, ADRS, M_2), the 2n-to-n tree hash of XMSS
   (Algorithms 9 and 11) and FORS (Algorithms 15 and 17): M_2 = in1 || in2.

   formosa-xmss: Correctness_Hash.rand_hash_results (__thash_h ~
   Hash.rand_hash): same inputs, minus the two bitmasks and the key of RFC
   8391. *)

(* Termination: __H always terminates. *)
lemma H_terminates : islossless M.__H.
proof. admit. qed.

(* Correctness: if __H terminates, its result is the one of the
   specification (partial correctness). *)
lemma H_correct (_pk_seed : bytes) (_a : adrs) (_m1 _m2 : bytes) :
  hoare [ M.__H :
       cache_ok _pk_seed h_cache
    /\ adrs_of adrs = _a
    /\ to_list in1 = _m1
    /\ to_list in2 = _m2
    ==>
       to_list res = H R.p _pk_seed _a (_m1 ++ _m2) ].
proof. admit. qed.

(* Completeness: __H always terminates, with the result of the
   specification (total correctness: H_terminates and
   H_correct together). *)
lemma H_complete (_pk_seed : bytes) (_a : adrs) (_m1 _m2 : bytes) :
  phoare [ M.__H :
       cache_ok _pk_seed h_cache
    /\ adrs_of adrs = _a
    /\ to_list in1 = _m1
    /\ to_list in2 = _m2
    ==>
       to_list res = H R.p _pk_seed _a (_m1 ++ _m2) ] = 1%r.
proof. by conseq H_terminates (H_correct _pk_seed _a _m1 _m2). qed.

(* ------------------------------------------------------------------ *)
(* Section 10 / 11.2: T_l(PK.seed, ADRS, M_l) for l = len: the compression
   of the len WOTS+ chain ends into the WOTS+ public key (Algorithms 6 and
   8).

   formosa-xmss: none: XMSS compresses the WOTS+ public key with an L-tree
   of H calls (LTReeProof.ltree_correct), SLH-DSA with one call of T_len. *)

(* Termination: __T_len always terminates. *)
lemma T_len_terminates : islossless M.__T_len.
proof. admit. qed.

(* Correctness: if __T_len terminates, its result is the one of the
   specification (partial correctness). *)
lemma T_len_correct (_pk_seed : bytes) (_a : adrs) (_ml : bytes) :
  hoare [ M.__T_len :
       cache_ok _pk_seed h_cache
    /\ adrs_of adrs = _a
    /\ to_list chains = _ml
    ==>
       to_list res = T_l R.p _pk_seed _a _ml ].
proof. admit. qed.

(* Completeness: __T_len always terminates, with the result of the
   specification (total correctness: T_len_terminates and
   T_len_correct together). *)
lemma T_len_complete (_pk_seed : bytes) (_a : adrs) (_ml : bytes) :
  phoare [ M.__T_len :
       cache_ok _pk_seed h_cache
    /\ adrs_of adrs = _a
    /\ to_list chains = _ml
    ==>
       to_list res = T_l R.p _pk_seed _a _ml ] = 1%r.
proof. by conseq T_len_terminates (T_len_correct _pk_seed _a _ml). qed.

(* ------------------------------------------------------------------ *)
(* Section 10 / 11.2: T_l(PK.seed, ADRS, M_l) for l = k: the compression of
   the k FORS roots into the FORS public key (Algorithm 17, line 24).

   formosa-xmss: none (XMSS has no FORS). *)

(* Termination: __T_k always terminates. *)
lemma T_k_terminates : islossless M.__T_k.
proof. admit. qed.

(* Correctness: if __T_k terminates, its result is the one of the
   specification (partial correctness). *)
lemma T_k_correct (_pk_seed : bytes) (_a : adrs) (_ml : bytes) :
  hoare [ M.__T_k :
       cache_ok _pk_seed h_cache
    /\ adrs_of adrs = _a
    /\ to_list roots = _ml
    ==>
       to_list res = T_l R.p _pk_seed _a _ml ].
proof. admit. qed.

(* Completeness: __T_k always terminates, with the result of the
   specification (total correctness: T_k_terminates and
   T_k_correct together). *)
lemma T_k_complete (_pk_seed : bytes) (_a : adrs) (_ml : bytes) :
  phoare [ M.__T_k :
       cache_ok _pk_seed h_cache
    /\ adrs_of adrs = _a
    /\ to_list roots = _ml
    ==>
       to_list res = T_l R.p _pk_seed _a _ml ] = 1%r.
proof. by conseq T_k_terminates (T_k_correct _pk_seed _a _ml). qed.

(* ------------------------------------------------------------------ *)
(* The parallel hashes: f_x8 computes F (or PRF) on eight lanes at once,
   with SHA-256 on 8-way AVX2 vectors. Their termination is a supporting
   lemma of WotsT, XmssT and ForsT. *)

(* __F_x8 always terminates. Admitted with the other SHA2 lemmas: its
   loops count bytes of the SHA-256 blocks. *)
lemma F_x8_ll : islossless M.__F_x8.
proof.
admit. (* the SHA2 code is not yet integrated *)
qed.

(* Its two wrappers: out-of-place ... *)
lemma f_x8_ll : islossless M.f_x8.
proof.
proc.            (* replace the procedure by its body *)
by call F_x8_ll. (* the one call terminates *)
qed.

(* ... and in place. *)
lemma f_x8_io_ll : islossless M.f_x8_io.
proof.
proc.            (* replace the procedure by its body *)
by call F_x8_ll. (* the one call terminates *)
qed.

(* The 8-way copy of the cached SHA-256 state always terminates: 8
   words. *)
lemma sha256_x8_state_cache_ll : islossless M.__sha256_x8_state_cache.
proof.
proc.                      (* replace the procedure by its body *)
while (true) (inc - i).    (* the words: variant inc - i *)
- by move=> z; auto => /#. (* one word: the variant decreases *)
by auto => /#.             (* the loop ends *)
qed.

(* The copy of n bytes always terminates: n/8 words. *)
lemma copy_nbytes_ll : islossless M.__copy_nbytes.
proof.
proc.                      (* replace the procedure by its body *)
while (true) (inc - i).    (* the words: variant inc - i *)
- by move=> z; auto => /#. (* one word: the variant decreases *)
by auto => /#.             (* the loop ends *)
qed.

end HashSha2lT.
