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
   PRF_msg for n = 24 and 32). *)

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
require import SlhdsaRepr SlhdsaSupport.
require BaseShakeT BaseSha2sT BaseSha2lT AdrsT MiscT.
from Keccak require import Keccakf1600 Keccak1600_ref Keccak1600_fixedsizes_avx2.
from Keccak require Keccakf1600_avx2x4.
from Keccak require import Keccak1600_avx2.
require import HashProps.

(* The parallel variants (thash_x4 and t_len_x4 for SHAKE; __F_x8,
   __T_len_x8, __H_lanes and the other x8 procedures for SHA2) compute
   several of these hashes at once. They are not specification functions:
   their lemmas (every lane is F, H or T_l) are supporting lemmas of
   WotsT, XmssT and ForsT. *)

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

(* The ADRS procedures of this same model M (AdrsT). *)
clone AdrsT.AdrsShakeT as Adrs with theory B <- B.

(* the SHAKE procedures init, absorb, and squeeze, for the different sizes *)
clone KeccakArrayAvx2 as A32   with op _ASIZE <- 32,         theory A <- Array32,          theory WA <- WArray32.
clone KeccakArrayAvx2 as AN    with op _ASIZE <- spx_n,      theory A <- Array_spx_n,      theory WA <- WArray_spx_n.
clone KeccakArrayAvx2 as ALENN with op _ASIZE <- wots_sig,   theory A <- Array_wots_sig,   theory WA <- WArray_wots_sig.
clone KeccakArrayAvx2 as AKN   with op _ASIZE <- fors_roots, theory A <- Array_fors_roots, theory WA <- WArray_fors_roots.

(* M's initialisation is fips202's __state_init. *)
equiv state_init_eq :
  M.__state_init ~ Keccak1600_Jazz.M.__state_init : ={arg} ==> ={res}.
proof.
  proc.   (* replace both procedures by their bodies *)
  by sim. (* the two bodies are the same code *)
qed.

(* M's initialisation always terminates. *)
lemma state_init_ll : islossless M.__state_init.
proof.
  conseq state_init_eq Keccak1600_ref.state_init_ll => //. (* lossless as fips202's __state_init, through the equivalence *)
  move=> &1 _ /=.                                          (* introduce M's memory &1, drop the true precondition *)
  by exists arg{1}.                                        (* run fips202's __state_init on M's argument arg{1} *)
qed.

(* M's initialisation is fips202's __state_init_avx2. *)
equiv init_eq :
  M.__state_init_avx2 ~ Keccak1600_Jazz.M.__state_init_avx2 : ={arg} ==> ={res}.
proof.
  proc.   (* replace both procedures by their bodies *)
  by sim. (* the two bodies are the same code *)
qed.

(*  M's AVX2 initialisation always terminates. *)
lemma init_ll : islossless M.__state_init_avx2.
proof.
  by conseq init_eq Keccak1600_avx2.state_init_avx2_ll => //. (* lossless as fips202's __state_init_avx2, through the equivalence *)
qed.

(* M's absorb of 32 bytes is fips202's __absorb_avx2 at size 32. *)
equiv absorb_32_eq :
  M.a_32____absorb_avx2 ~ A32.MM.__absorb_avx2 : ={arg} ==> ={res}.
proof.
  proc.   (* replace both procedures by their bodies *)
  by sim. (* the two bodies are the same code *)
qed.

(* M's absorb of 32 bytes always terminates. *)
lemma absorb_32_ll : islossless M.a_32____absorb_avx2.
proof.
  conseq absorb_32_eq A32.absorb_avx2_ll => //. (* lossless as fips202's __absorb_avx2, through the equivalence *)
  move=> &1 _ /=.                               (* introduce M's memory &1, drop the true precondition *)
  by exists arg{1}.                             (* run fips202's __absorb_avx2 on M's argument arg{1} *)
qed.

(* M's absorb of n bytes is fips202's __absorb_avx2 at size n. *)
equiv absorb_N_eq :
  M.a_N____absorb_avx2 ~ AN.MM.__absorb_avx2 : ={arg} ==> ={res}.
proof.
  proc.   (* replace both procedures by their bodies *)
  by sim. (* the two bodies are the same code *)
qed.

(* M's absorb of n bytes always terminates. *)
lemma absorb_N_ll : islossless M.a_N____absorb_avx2.
proof.
  conseq absorb_N_eq AN.absorb_avx2_ll => //. (* lossless as fips202's __absorb_avx2, through the equivalence *)
  move=> &1 _ /=.                             (* introduce M's memory &1, drop the true precondition *)
  by exists arg{1}.                           (* run fips202's __absorb_avx2 on M's argument arg{1} *)
qed.

(* M's absorb of len*n bytes is fips202's __absorb_avx2 at size len*n. *)
equiv absorb_LENN_eq :
  M.a_LENN____absorb_avx2 ~ ALENN.MM.__absorb_avx2 : ={arg} ==> ={res}.
proof.
  proc.   (* replace both procedures by their bodies *)
  by sim. (* the two bodies are the same code *)
qed.

(* M's absorb of len*n bytes always terminates. *)
lemma absorb_LENN_ll : islossless M.a_LENN____absorb_avx2.
proof.
  conseq absorb_LENN_eq ALENN.absorb_avx2_ll => //. (* lossless as fips202's __absorb_avx2, through the equivalence *)
  move=> &1 _ /=.                                   (* introduce M's memory &1, drop the true precondition *)
  by exists arg{1}.                                 (* run fips202's __absorb_avx2 on M's argument arg{1} *)
qed.

(* M's absorb of k*n bytes is fips202's __absorb_avx2 at size k*n. *)
equiv absorb_KN_eq :
  M.a_KN____absorb_avx2 ~ AKN.MM.__absorb_avx2 : ={arg} ==> ={res}.
proof.
  proc.   (* replace both procedures by their bodies *)
  by sim. (* the two bodies are the same code *)
qed.

(* M's absorb of len*n bytes always terminates. *)
lemma absorb_KN_ll : islossless M.a_KN____absorb_avx2.
proof.
  conseq absorb_KN_eq AKN.absorb_avx2_ll => //. (* lossless as fips202's __absorb_avx2, through the equivalence *)
  move=> &1 _ /=.                               (* introduce M's memory &1, drop the true precondition *)
  by exists arg{1}.                             (* run fips202's __absorb_avx2 on M's argument arg{1} *)
qed.

(* M's squeeze of n bytes is fips202's __squeeze_avx2 at size n. *)
equiv squeeze_N_eq :
  M.a_N____squeeze_avx2 ~ AN.MM.__squeeze_avx2 : ={arg} ==> ={res}.
proof.
  proc.   (* replace both procedures by their bodies *)
  by sim. (* the two bodies are the same code *)
qed.

(* M's squeeze of n bytes always terminates. *)
lemma squeeze_N_ll : islossless M.a_N____squeeze_avx2.
proof.
  conseq squeeze_N_eq AN.squeeze_avx2_ll => //. (* lossless as fips202's __squeeze_avx2, through the equivalence *)
  move=> &1 _ /=.                               (* introduce M's memory &1, drop the true precondition *)
  by exists arg{1}.                             (* run fips202's __squeeze_avx2 on M's argument arg{1} *)
qed.

(* M's Keccak-f[1600] permutation is fips202's _keccakf1600. *)
equiv keccakf1600_eq :
  M._keccakf1600 ~ Keccak1600_Jazz.M._keccakf1600 : ={arg} ==> ={res}.
proof.
  proc.   (* replace both procedures by their bodies *)
  by sim. (* the two bodies are the same code *)
qed.

(* M's Keccak-f[1600] permutation always terminates. *)
lemma keccakf1600_ll : islossless M._keccakf1600.
proof.
  conseq keccakf1600_eq Top.Keccakf1600.keccakf1600_ll => //. (* lossless as fips202's _keccakf1600, through the equivalence *)
  move=> &1 _ /=.                                             (* introduce M's memory &1, drop the true precondition *)
  by exists arg{1}.                                           (* run fips202's _keccakf1600 on M's argument arg{1} *)
qed.

(* M's "permute if the block is full" step always terminates. *)
lemma consider_permute_ll : islossless M.__shake256_consider_permute.
proof.
  proc. (* replace M.__shake256_consider_permute by its body *)
  if.   (* check whether the block is full *)

  (* the block is full, permute *)
  - wp. call keccakf1600_ll. by auto. (* permuting the state always terminates *)

  (* the block is not full, nothing happens *)
  - by auto. (* the else branch is empty *)
qed.

(* ------------------------------------------------------------------ *)
(* The facts the SHAKE correctness proofs need. *)

(* Every parameter set of the family is a SHAKE one ... *)
lemma p_shake : p.`family = SHAKE.
proof.
  case: p_family => [|[|[|[|[|]]]]] ->. (* one goal per parameter set *)
  - by rewrite /slh_dsa_shake_128s.     (* shake128s: compute *)
  - by rewrite /slh_dsa_shake_128f.     (* shake128f: compute *)
  - by rewrite /slh_dsa_shake_192s.     (* shake192s: compute *)
  - by rewrite /slh_dsa_shake_192f.     (* shake192f: compute *)
  - by rewrite /slh_dsa_shake_256s.     (* shake256s: compute *)
  - by rewrite /slh_dsa_shake_256f.     (* shake256f: compute *)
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

(* The fips202 contracts of the Keccak procedures, carried over to M
   through the equivalences above. The zero state has absorbed nothing ... *)
hoare state_init_avx2_h _r8 :
  M.__state_init_avx2 : 0 < _r8 <= 200 ==> pabsorb_spec_avx2 _r8 [] res.
proof.
  conseq init_eq (Keccak1600_avx2.state_init_avx2_h _r8). (* fips202's contract, through the equivalence *)
  - by move=> &1 /> *.                                    (* run it with the same (empty) argument *)
  - by move=> &1 &2 ->.                                   (* the same result *)
qed.

(* ... absorbing n bytes at the current offset aT of the block extends
   the absorbed list: a partial absorb with trail byte 0, the full absorb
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
  - move=> &1 /> *.
    by exists arg{1}.                                    (* run it on the same argument *)
  - by move=> &1 &2 ->.                                  (* the same result *)
qed.

(* ... absorbing 32 bytes (ADRS) at the current offset aT of the block extends
   the absorbed list: a partial absorb with trail byte 0, the full absorb
   (padding and last permutation) otherwise ... *)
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
  - move=> &1 /> *.
    by exists arg{1}.                                      (* run it on the same argument *)
  - by move=> &1 &2 ->.                                    (* the same result *)
qed.

(* ... absorbing len * n bytes (the WOTS+ chain ends of T_len) at the current offset aT of the block extends
   the absorbed list: a partial absorb with trail byte 0, the full absorb
   (padding and last permutation) otherwise ... *)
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
  - move=> &1 /> *.
    by exists arg{1}.                                          (* run it on the same argument *)
  - by move=> &1 &2 ->.                                        (* the same result *)
qed.

(* ... absorbing k * n bytes (the FORS roots of T_k) at the current offset aT of the block extends
   the absorbed list: a partial absorb with trail byte 0, the full absorb
   (padding and last permutation) otherwise ... *)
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
  - move=> &1 /> *.
    by exists arg{1}.                                      (* run it on the same argument *)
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
  - move=> &1 /> *.
    by exists arg{1}.                                   (* run it on the same argument *)
  - by move=> &1 &2 -> /> *.                            (* the same output *)
qed.

(* The facts PRF_msg and H_msg need: n is one of 16, 24 and 32 (both
   branch on it) ... *)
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

(* ... the m-byte digest of H_msg fits in one 136-byte block ... *)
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

(* ... byte t of the list of an n-byte array x ... *)
lemma nth_spx_n (x : W8.t Array_spx_n.t) t :
  0 <= t < spx_n => nth W8.zero (to_list x) t = x.[t].
proof.
  move=> ht.                                                        (* t is an index of x *)
  rewrite (nth_change_dfl witness) 1:Array_spx_n.size_to_list 1://. (* any default *)
  by rewrite Array_spx_n.get_to_list.                               (* the list of x, at t *)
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

(* The contracts of the byte-wise Keccak code of PRF_msg and H_msg: the
   zero state ... *)
hoare state_init_h :
  M.__state_init : true ==> res = st0.
proof.
  conseq state_init_eq (Keccak1600_ref.state_init_h 136) => //.  (* fips202's contract, through the equivalence *)
  - move=> &1 _.
    by exists arg{1}.                                            (* run it on the same argument *)
  - move=> &1 &2 -> [_ ->].                                      (* the same result, which has absorbed nothing ... *)
    rewrite chunk0 1:// chunkremains_small 1:// bytes2state0 /=. (* ... no block, no rest ... *)
    by rewrite addstate_st0.                                     (* ... so it is st0 *)
qed.

(* ... Keccak-f[1600] ... *)
hoare keccakf1600_h _a :
  M._keccakf1600 : a = _a ==> res = keccak_f1600_op _a.
proof.
  conseq keccakf1600_eq (Top.Keccakf1600.keccakf1600_h _a). (* fips202's contract, through the equivalence *)
  - move=> &1 /> *.
    by exists arg{1}.                                       (* run it on the same argument *)
  - by move=> &1 &2 ->.                                     (* the same result *)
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
  proc. (* replace M.__shake256_consider_permute by its body *)

  if. (* check whether the block is full *)

  (* if: the block is full, permute and restart at offset 0 *)
  - wp.
    ecall (keccakf1600_h state). (* SHAKE: Keccak-f *)
    skip.
    move=> &hr /= [#] -> -> _.   (* the arguments *)
    rewrite W64.uleE /= => h.    (* 136 <= offset as integers *)
    by rewrite h.                (* the full case *)

  (* if: the block is not full, nothing happens *)
  - skip.
    move=> &hr /= [#] -> -> _. (* the arguments *)
    rewrite W64.uleE /= => h.  (* offset < 136 as integers *)
    by rewrite h.              (* the other case *)
qed.

(* A byte loop `while (off \ult len) { ...; off <- off + 1; ... }`:
   off + 1 does not wrap around. *)
lemma to_uint_succ (x y : W64.t) :
  to_uint x < to_uint y => to_uint (x + W64.one) = to_uint x + 1.
proof.
  move=> h.                            (* x < y as integers *)
  have := W64.to_uint_cmp y.
  move=> /= hy.                        (* y < 2^64 *)
  by rewrite W64.to_uintD_small /= /#. (* so x + 1 < 2^64 *)
qed.

(* ------------------------------------------------------------------ *)
(* Section 10 / 11.2: PRF_msg(SK.prf, opt_rand, M') with M' = toByte(0, 1)
   || toByte(|ctx|, 1) || ctx || M read from memory: the randomizer R of
   Algorithm 19 line 3. SHAKE256 for SHAKE, HMAC-SHA-256 (n = 16) or HMAC-
   SHA-512 (n = 24, 32) for SHA2. *)

(* (SHAKE) Termination: M.pRF_msg always terminates. *)
lemma pRF_msg_terminates : islossless M.pRF_msg.
proof.
  proc. (* replace M.pRF_msg by its body *)

  seq 14 : true => //. (* split off the trailing output copy loops *)

  (* code before the output copy loops *)
  - call keccakf1600_ll.          (* SHAKE: permuting the state always terminates *)
    wp. call consider_permute_ll. (* SHAKE: permuting the state always terminates *)
    wp. call consider_permute_ll. (* SHAKE: permuting the state always terminates *)

    while (true) (to_uint msg_len - to_uint msg_offset). (* loop over the message string *)

    (* while: code in the message string loop *)
    - auto.

      if. (* check whether the state needs to be permuted *)

      (* if: the state buffer is full, so a permutation is needed *)
      - wp. call keccakf1600_ll. auto.                 (* SHAKE: permuting the state always terminates *)
        move=> &hr [[h <-] _]. exact (ult_incr _ _ h). (* the offset grows by one, so the variant shrinks *)

      (* if: the state buffer is not full *)
      - auto.                                          (* only simple assignments remain *)
        move=> &hr [[h <-] _]. exact (ult_incr _ _ h). (* the offset grows by one, so the variant shrinks *)

    (* while: code before the message string loop *)
    - wp.

      while (true) (to_uint ctx_len - to_uint ctx_offset). (* loop over the context string *)

      (* while: code in the context string loop *)
      - auto.

        if. (* check whether the state needs to be permuted *)

        (* if: the state buffer is full, so a permutation is needed *)
        - wp. call keccakf1600_ll. auto.                 (* SHAKE: permuting the state always terminates *)
          move=> &hr [[h <-] _]. exact (ult_incr _ _ h). (* the offset grows by one, so the variant shrinks *)

        (* if: the state buffer is not full *)
        - auto.                                          (* only simple assignments remain *)
          move=> &hr [[h <-] _]. exact (ult_incr _ _ h). (* the offset grows by one, so the variant shrinks *)

      (* while: code before the context string loop *)
      - conseq (: true ==> true). (* forget the exit conditions of the context and message loops ... *)

        (* ... which hold once their variants are <= 0 *)
        - move=> &hr _ /= c. split=> [|_ m].
          - exact ult_stop. (* the context string loop stops *)
          - exact ult_stop. (* the message string loop stops *)

        - wp. seq 2 : true => //. (* split off the fixed-size input absorption *)

          (* SHAKE state initialisation *)
          - call state_init_ll. by auto. (* SHAKE: state initialisation always terminates *)

          (* parameter-dependent code of the input copy loops *)
          - if. (* check whether spx_n = 16 *)

            (* if: spx_n = 16 *)
            - by auto. (* only simple statements remain *)

            (* if: spx_n <> 16 *)
            - if. (* check whether spx_n = 24 *)

              (* if: spx_n = 24 *)
              - wp.

                while (true) (24 - i). (* copy optrand one byte at a time *)

                (* while: code in the optrand copy loop *)
                - auto. move=> &hr [_ <-]. exact lt_incr. (* i grows by one, so the variant shrinks *)

                (* while: code before the optrand copy loop *)
                - wp.

                  while (true) (24 - i). (* copy SK.prf one byte at a time *)

                  (* while: code in the SK.prf copy loop *)
                  - auto. move=> &hr [_ <-]. exact lt_incr. (* i grows by one, so the variant shrinks *)

                  (* while: code before the SK.prf copy loop *)
                  - auto. move=> _ _ i0.
                    split=> [|_ i1].
                    - exact lt_stop. (* the SK.prf copy loop stops *)
                    - exact lt_stop. (* the optrand copy loop stops *)

              (* if: spx_n = 32 *)
              - by auto. (* only simple statements remain *)

  (* parameter-dependent code of the output copy loops *)
  - if. (* check whether spx_n = 16 *)

    (* if: spx_n = 16 *)
    - by auto. (* only simple statements remain *)

    (* if: spx_n <> 16 *)
    - if. (* check whether spx_n = 24 *)

      (* if: spx_n = 24 *)
      - while (true) (24 - i). (* copy the output one byte at a time *)

        (* while: code in the output copy loop *)
        - auto. move=> &hr [_ <-]. exact lt_incr. (* i grows by one, so the variant shrinks *)

        (* while: code before the output copy loop *)
        - auto. move=> _ _ i0. exact lt_stop. (* the loop stops once its variant is <= 0 *)

      (* if: spx_n = 32 *)
      - by auto. (* only simple statements remain *)
qed.

(* (SHAKE) Termination: __PRF_msg always terminates. *)
lemma PRF_msg_terminates : islossless M.__PRF_msg.
proof.
  proc.                    (* replace M.__PRF_msg by its body *)
  wp.
  call pRF_msg_terminates. (* the inner PRF_msg always terminates *)
  by auto.
qed.

(* (SHAKE) Correctness: if __PRF_msg terminates, its result is the one of the
   specification (partial correctness).

   Implementation: M.__PRF_msg (Jasmin).
   Specification:  PRF_msg (FIPS205_Hash). *)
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
  proc.             (* replace M.__PRF_msg by its body *)
  inline M.pRF_msg. (* inline the hash function it wraps *)
  sp.               (* the argument copies *)

  (* first the zero state *)
  seq 1 : (to_list skprf0 = _sk_prf /\ to_list optrand0 = _opt_rand
        /\ ctx_msg Glob.mem ctx_ptr0 ctx_len0 msg_ptr0 msg_len0 = _msg
        /\ to_uint ctx_len0 <= 255
        /\ to_uint ctx_ptr0 + to_uint ctx_len0 < W64.modulus
        /\ to_uint msg_ptr0 + to_uint msg_len0 < W64.modulus
        /\ state = st0).
  - call state_init_h. (* HASH: __state_init gives st0 *)
    by auto.           (* the rest is kept *)

  (* then the prefix SK.prf || opt_rand || 0 || |ctx| is written *)
  - seq 1 : (to_list skprf0 = _sk_prf /\ to_list optrand0 = _opt_rand
          /\ ctx_msg Glob.mem ctx_ptr0 ctx_len0 msg_ptr0 msg_len0 = _msg
          /\ to_uint ctx_len0 <= 255
          /\ to_uint ctx_ptr0 + to_uint ctx_len0 < W64.modulus
          /\ to_uint msg_ptr0 + to_uint msg_len0 < W64.modulus
          /\ qprefix (_sk_prf ++ _opt_rand ++ [W8.zero; truncateu8 ctx_len0]) (2 * spx_n + 2) state
          /\ to_uint state_offset = 2 * spx_n + 2).

    - if. (* check whether n = 16 *)

      (* if: n = 16, two 16-byte stores *)
      - auto.                                                            (* the stores, as a state term *)
        move=> &hr [#] hr hs hm hc hcp hmp -> hn /=.                     (* the zero state; n = 16 *)
        have hsr : size _sk_prf = 16.                                    (* SK.prf has 16 bytes *)
        - by rewrite -hr Array_spx_n.size_to_list.
        have hss : size _opt_rand = 16.                                  (* opt_rand has 16 bytes *)
        - by rewrite -hs Array_spx_n.size_to_list.
        rewrite hr hs hm hc hcp hmp hn /=.                               (* the kept facts *)
        apply (qprefix_set8 _ 33) => //.                                 (* byte 33 is |ctx| ... *)
        - by rewrite !nth_cat !size_cat hsr hss.                         (* byte 33 of the prefix *)
        - apply (qprefix_set8 _ 32) => //.                               (* ... byte 32 is 0 ... *)
          - by rewrite !nth_cat !size_cat hsr hss.                       (* byte 32 of the prefix *)
          - apply (qprefix_set128 _ 16) => //.                           (* ... then opt_rand ... *)
            - move=> t ht.                                               (* byte t of the word *)
              rewrite get128_spx_n 1,2:/# !nth_cat !size_cat hsr hss /=. (* is opt_rand.[t] ... *)
              rewrite (_ : 16 + t < 32) 1:/# (_ : !(16 + t < 16)) 1:/# /=. (* ... and byte 16 + t of the prefix *)
              by rewrite -hs nth_spx_n 1:/#.                             (* the same *)
            - apply (qprefix_set128 _ 0) => //.                          (* ... and SK.prf *)
              - move=> t ht.                                             (* byte t of the word *)
                rewrite get128_spx_n 1,2:/# !nth_cat !size_cat hsr hss /=. (* is SK.prf.[t] ... *)
                rewrite (_ : t < 32) 1:/# (_ : t < 16) 1:/# /=.          (* ... and byte t of the prefix *)
                by rewrite -hr nth_spx_n 1:/#.                           (* the same *)
              - exact qprefix0.                                          (* into the zero state *)

      - if. (* check whether n = 24 *)

        (* if: n = 24, two byte loops *)
        - seq 2 : (to_list skprf0 = _sk_prf /\ to_list optrand0 = _opt_rand
                /\ ctx_msg Glob.mem ctx_ptr0 ctx_len0 msg_ptr0 msg_len0 = _msg
                /\ to_uint ctx_len0 <= 255
                /\ to_uint ctx_ptr0 + to_uint ctx_len0 < W64.modulus
                /\ to_uint msg_ptr0 + to_uint msg_len0 < W64.modulus
                /\ spx_n = 24
                /\ qprefix (_sk_prf ++ _opt_rand ++ [W8.zero; truncateu8 ctx_len0]) 24 state).

          (* first SK.prf: bytes 0 .. i - 1 are written *)
          - while (to_list skprf0 = _sk_prf /\ to_list optrand0 = _opt_rand
                /\ ctx_msg Glob.mem ctx_ptr0 ctx_len0 msg_ptr0 msg_len0 = _msg
                /\ to_uint ctx_len0 <= 255
                /\ to_uint ctx_ptr0 + to_uint ctx_len0 < W64.modulus
                /\ to_uint msg_ptr0 + to_uint msg_len0 < W64.modulus
                /\ spx_n = 24 /\ 0 <= i <= 24
                /\ qprefix (_sk_prf ++ _opt_rand ++ [W8.zero; truncateu8 ctx_len0]) i state).

            (* while: code in the SK.prf loop *)
            - auto.                                                    (* one byte *)
              move=> &hr [#] hr hs hm hc hcp hmp hn hi0 hi1 hq hlt /=. (* the invariant, i < 24 *)
              rewrite hr hs hm hc hcp hmp hn /=.                       (* the kept facts *)
              split.
              - by smt().                                              (* i + 1 <= 24 *)
              - apply (qprefix_set8 _ i{hr}) => //.                    (* byte i is SK.prf.[i] ... *)
                - by smt().                                            (* inside the state *)
                - rewrite !nth_cat !size_cat -hr -hs !Array_spx_n.size_to_list hn /=. (* ... byte i of the prefix ... *)
                  rewrite (_ : i{hr} < 48) 1:/# hlt /=.                (* ... which is in SK.prf *)
                  by rewrite nth_spx_n 1:/#.                           (* the same *)

            (* while: code before the SK.prf loop *)
            - auto.                                          (* i <- 0, and the exit *)
              move=> &hr [#] hr hs hm hc hcp hmp -> _ hn /=. (* the zero state *)
              rewrite hr hs hm hc hcp hmp hn /= qprefix0 /=. (* holds no byte yet *)
              move=> i st hi [#] hi0 hi1 hq.                 (* at the exit ... *)
              by rewrite (_ : 24 = i) 1:/#.                  (* ... i = 24 *)

          (* then opt_rand: bytes 24 .. 24 + i - 1 are written *)
          - wp.
            while (to_list skprf0 = _sk_prf /\ to_list optrand0 = _opt_rand
                /\ ctx_msg Glob.mem ctx_ptr0 ctx_len0 msg_ptr0 msg_len0 = _msg
                /\ to_uint ctx_len0 <= 255
                /\ to_uint ctx_ptr0 + to_uint ctx_len0 < W64.modulus
                /\ to_uint msg_ptr0 + to_uint msg_len0 < W64.modulus
                /\ spx_n = 24 /\ 0 <= i <= 24
                /\ qprefix (_sk_prf ++ _opt_rand ++ [W8.zero; truncateu8 ctx_len0]) (24 + i) state).

            (* while: code in the opt_rand loop *)
            - auto.                                                    (* one byte *)
              move=> &hr [#] hr hs hm hc hcp hmp hn hi0 hi1 hq hlt /=. (* the invariant, i < 24 *)
              rewrite hr hs hm hc hcp hmp hn /=.                       (* the kept facts *)
              split.
              - by smt().                                              (* i + 1 <= 24 *)
              - apply (qprefix_set8 _ (i{hr} + 24)) => //.             (* byte 24 + i is opt_rand.[i] ... *)
                - by smt().                                            (* inside the state *)
                - rewrite !nth_cat !size_cat -hr -hs !Array_spx_n.size_to_list hn /=. (* ... byte 24 + i of the prefix ... *)
                  rewrite (_ : i{hr} + 24 < 48) 1:/# (_ : !(i{hr} + 24 < 24)) 1:/# /=. (* ... which is in opt_rand *)
                  by rewrite nth_spx_n 1:/#.                           (* the same *)
                - by rewrite addzC.                                    (* 24 + i = i + 24 *)

            (* while: code before the opt_rand loop, and the last two bytes *)
            - auto.
              move=> &hr [#] hr hs hm hc hcp hmp hn hq /=. (* SK.prf is written *)
              rewrite hr hs hm hc hcp hmp hn /= hq /=.     (* the invariant at i = 0 *)
              move=> i st hi [#] hi0 hi1 hq'.              (* at the exit, i = 24 *)
              have hsz : size (_sk_prf ++ _opt_rand) = 48. (* SK.prf || opt_rand has 48 bytes *)
              - by rewrite !size_cat -hr -hs !Array_spx_n.size_to_list hn.
              apply (qprefix_set8 _ 49) => //.             (* byte 49 is |ctx| ... *)
              - by rewrite nth_cat hsz.                    (* byte 49 of the prefix *)
              - apply (qprefix_set8 _ 48) => //.           (* ... byte 48 is 0 ... *)
                - by rewrite nth_cat hsz.                  (* byte 48 of the prefix *)
                - by rewrite (_ : 48 = 24 + i) 1:/#.       (* ... after the 48 bytes of the loops *)

        - if. (* check whether n = 32 *)

          (* if: n = 32, two 32-byte stores *)
          - auto.                                                   (* the stores, as a state term *)
            move=> &hr [#] hr hs hm hc hcp hmp -> _ _ hn /=.        (* the zero state; n = 32 *)
            have hsr : size _sk_prf = 32.                           (* SK.prf has 32 bytes *)
            - by rewrite -hr Array_spx_n.size_to_list.
            have hss : size _opt_rand = 32.                         (* opt_rand has 32 bytes *)
            - by rewrite -hs Array_spx_n.size_to_list.
            rewrite hr hs hm hc hcp hmp hn /=.                      (* the kept facts *)
            apply (qprefix_set8 _ 65) => //.                        (* byte 65 is |ctx| ... *)
            - by rewrite !nth_cat !size_cat hsr hss.                (* byte 65 of the prefix *)
            - apply (qprefix_set8 _ 64) => //.                      (* ... byte 64 is 0 ... *)
              - by rewrite !nth_cat !size_cat hsr hss.              (* byte 64 of the prefix *)
              - apply (qprefix_set256 _ 32) => //.                  (* ... then opt_rand ... *)
                - move=> t ht.                                      (* byte t of the word *)
                  rewrite get256_spx_n 1,2:/# !nth_cat !size_cat hsr hss /=. (* is opt_rand.[t] ... *)
                  rewrite (_ : 32 + t < 64) 1:/# (_ : !(32 + t < 32)) 1:/# /=. (* ... and byte 32 + t of the prefix *)
                  by rewrite -hs nth_spx_n 1:/#.                    (* the same *)
                - apply (qprefix_set256 _ 0) => //.                 (* ... and SK.prf *)
                  - move=> t ht.                                    (* byte t of the word *)
                    rewrite get256_spx_n 1,2:/# !nth_cat !size_cat hsr hss /=. (* is SK.prf.[t] ... *)
                    rewrite (_ : t < 64) 1:/# (_ : t < 32) 1:/# /=. (* ... and byte t of the prefix *)
                    by rewrite -hr nth_spx_n 1:/#.                  (* the same *)
                  - exact qprefix0.                                 (* into the zero state *)

          (* if: no other n *)
          - skip.
            by smt(spx_n_cases). (* n is 16, 24 or 32 *)

    (* then ctx: the prefix and ctx are absorbed *)
    - seq 3 : (ctx_msg Glob.mem ctx_ptr0 ctx_len0 msg_ptr0 msg_len0 = _msg
            /\ to_uint ctx_len0 <= 255
            /\ to_uint ctx_ptr0 + to_uint ctx_len0 < W64.modulus
            /\ to_uint msg_ptr0 + to_uint msg_len0 < W64.modulus
            /\ labsorb (_sk_prf ++ _opt_rand ++ [W8.zero; truncateu8 ctx_len0]
                        ++ memread Glob.mem (to_uint ctx_ptr0) (to_uint ctx_len0)) state (to_uint state_offset)).

      (* the first ctx_offset bytes of ctx are absorbed *)
      - while (ctx_msg Glob.mem ctx_ptr0 ctx_len0 msg_ptr0 msg_len0 = _msg
            /\ to_uint ctx_len0 <= 255
            /\ to_uint ctx_ptr0 + to_uint ctx_len0 < W64.modulus
            /\ to_uint msg_ptr0 + to_uint msg_len0 < W64.modulus
            /\ to_uint ctx_offset <= to_uint ctx_len0
            /\ labsorb (_sk_prf ++ _opt_rand ++ [W8.zero; truncateu8 ctx_len0]
                        ++ memread Glob.mem (to_uint ctx_ptr0) (to_uint ctx_offset)) state (to_uint state_offset)).

        (* while: code in the ctx loop *)
        - wp.

          if. (* check whether the block is full *)

          (* if: the block is full, permute first *)
          - wp.
            ecall (keccakf1600_h state).                            (* HASH: Keccak-f *)
            auto.
            move=> &hr [#] hm hc hcp hmp hco hl hlt hfull st -> /=. (* the invariant; the block is full *)
            move: hlt hfull.
            rewrite W64.ultE W64.uleE /= => hlt hfull.              (* the tests as integers *)
            have ho := to_uint_succ _ _ hlt.                        (* the offset grows by 1 *)
            have hp : to_uint (ctx_ptr0{hr} + ctx_offset{hr}) = to_uint ctx_ptr0{hr} + to_uint ctx_offset{hr}.
            - by rewrite W64.to_uintD_small 1:/#.                   (* the address of the byte *)
            rewrite hm hc hcp hmp /=.                               (* the kept facts *)
            split.
            - by smt().                                             (* the offset stays in ctx *)
            - have hc0 := W64.to_uint_cmp ctx_offset{hr}.           (* the offset is nonnegative *)
              rewrite ho memreadS 1:/# -cats1 !catA hp.             (* ctx so far, then the new byte *)
              rewrite set8_addstate_at 1://.                        (* the store XORs the byte in at 0 *)
              have := labsorb_step _ _ _ (loadW8 Glob.mem{hr} (to_uint ctx_ptr0{hr} + to_uint ctx_offset{hr})) hl.
              by rewrite hfull.                                     (* one lazy absorb step, full block *)

          (* if: the block is not full *)
          - auto.
            move=> &hr [#] hm hc hcp hmp hco hl hlt hfull /=. (* the invariant; the block is not full *)
            move: hlt hfull.
            rewrite W64.ultE W64.uleE /= => hlt hfull.        (* the tests as integers *)
            have hc0 := W64.to_uint_cmp ctx_offset{hr}.       (* the offset is nonnegative *)
            have [_ [hoff _]] := hl.                          (* the state offset is at most 136 *)
            have ho := to_uint_succ _ _ hlt.                  (* the offset grows by 1 *)
            have hp : to_uint (ctx_ptr0{hr} + ctx_offset{hr}) = to_uint ctx_ptr0{hr} + to_uint ctx_offset{hr}.
            - by rewrite W64.to_uintD_small 1:/#.             (* the address of the byte *)
            have hso : to_uint (state_offset{hr} + W64.one) = to_uint state_offset{hr} + 1.
            - by rewrite W64.to_uintD_small /= /#.            (* the state offset grows by 1 *)
            rewrite hm hc hcp hmp /=.                         (* the kept facts *)
            split.
            - by smt().                                       (* the offset stays in ctx *)
            - rewrite ho memreadS 1:/# -cats1 !catA hp hso.   (* ctx so far, then the new byte *)
              rewrite set8_addstate_at 1:/#.                  (* the store XORs the byte in at the offset *)
              have := labsorb_step _ _ _ (loadW8 Glob.mem{hr} (to_uint ctx_ptr0{hr} + to_uint ctx_offset{hr})) hl.
              by rewrite hfull.                               (* one lazy absorb step, block not full *)

        (* while: code before the ctx loop *)
        - auto.
          move=> &hr [#] hr hs hm hc hcp hmp hq hso /=.              (* the prefix is written *)
          have hn := spx_n_bounds.                                   (* 16 <= n <= 32 *)
          have hsz : size (_sk_prf ++ _opt_rand ++ [W8.zero; truncateu8 ctx_len0{hr}]) = 2 * spx_n + 2.
          - by rewrite !size_cat -hr -hs !Array_spx_n.size_to_list /= /#. (* the size of the prefix *)
          rewrite hm hc hcp hmp /=.                                  (* the kept facts *)
          split.                                                     (* the invariant at 0, and the exit *)
          - split.
            - by smt(W64.to_uint_cmp).                               (* 0 <= |ctx| *)
            - rewrite cats0 hso -hsz.                                (* no byte of ctx yet *)
              apply qprefix_labsorb.                                 (* the written prefix is absorbed ... *)
              - by smt().                                            (* ... as it is short ... *)
              - by rewrite hsz.                                      (* ... all of it *)
          - move=> co st so.                                         (* at the exit ... *)
            rewrite W64.ultE /= => hge [hle hl].                     (* ... ctx_offset = |ctx| ... *)
            by rewrite (_ : to_uint ctx_len0{hr} = to_uint co) 1:/#. (* ... so all of ctx is absorbed *)

      (* then M: the prefix, ctx and M are absorbed *)
      - seq 3 : (ctx_msg Glob.mem ctx_ptr0 ctx_len0 msg_ptr0 msg_len0 = _msg
              /\ to_uint ctx_len0 <= 255
              /\ labsorb (_sk_prf ++ _opt_rand ++ [W8.zero; truncateu8 ctx_len0]
                          ++ memread Glob.mem (to_uint ctx_ptr0) (to_uint ctx_len0)
                          ++ memread Glob.mem (to_uint msg_ptr0) (to_uint msg_len0)) state (to_uint state_offset)).

        (* the first msg_offset bytes of M are absorbed *)
        - while (ctx_msg Glob.mem ctx_ptr0 ctx_len0 msg_ptr0 msg_len0 = _msg
              /\ to_uint ctx_len0 <= 255
              /\ to_uint msg_ptr0 + to_uint msg_len0 < W64.modulus
              /\ to_uint msg_offset <= to_uint msg_len0
              /\ labsorb (_sk_prf ++ _opt_rand ++ [W8.zero; truncateu8 ctx_len0]
                          ++ memread Glob.mem (to_uint ctx_ptr0) (to_uint ctx_len0)
                          ++ memread Glob.mem (to_uint msg_ptr0) (to_uint msg_offset)) state (to_uint state_offset)).

          (* while: code in the message loop *)
          - wp.

            if. (* check whether the block is full *)

            (* if: the block is full, permute first *)
            - wp.
              ecall (keccakf1600_h state).                        (* HASH: Keccak-f *)
              auto.
              move=> &hr [#] hm hc hmp hmo hl hlt hfull st -> /=. (* the invariant; the block is full *)
              move: hlt hfull.
              rewrite W64.ultE W64.uleE /= => hlt hfull.          (* the tests as integers *)
              have ho := to_uint_succ _ _ hlt.                    (* the offset grows by 1 *)
              have hp : to_uint (msg_ptr0{hr} + msg_offset{hr}) = to_uint msg_ptr0{hr} + to_uint msg_offset{hr}.
              - by rewrite W64.to_uintD_small 1:/#.               (* the address of the byte *)
              rewrite hm hc hmp /=.                               (* the kept facts *)
              split.
              - by smt().                                         (* the offset stays in M *)
              - have hc0 := W64.to_uint_cmp msg_offset{hr}.       (* the offset is nonnegative *)
                rewrite ho memreadS 1:/# -cats1 !catA hp.         (* M so far, then the new byte *)
                rewrite set8_addstate_at 1://.                    (* the store XORs the byte in at 0 *)
                have := labsorb_step _ _ _ (loadW8 Glob.mem{hr} (to_uint msg_ptr0{hr} + to_uint msg_offset{hr})) hl.
                by rewrite hfull.                                 (* one lazy absorb step, full block *)

            (* if: the block is not full *)
            - auto.
              move=> &hr [#] hm hc hmp hmo hl hlt hfull /=.   (* the invariant; the block is not full *)
              move: hlt hfull.
              rewrite W64.ultE W64.uleE /= => hlt hfull.      (* the tests as integers *)
              have hc0 := W64.to_uint_cmp msg_offset{hr}.     (* the offset is nonnegative *)
              have [_ [hoff _]] := hl.                        (* the state offset is at most 136 *)
              have ho := to_uint_succ _ _ hlt.                (* the offset grows by 1 *)
              have hp : to_uint (msg_ptr0{hr} + msg_offset{hr}) = to_uint msg_ptr0{hr} + to_uint msg_offset{hr}.
              - by rewrite W64.to_uintD_small 1:/#.           (* the address of the byte *)
              have hso : to_uint (state_offset{hr} + W64.one) = to_uint state_offset{hr} + 1.
              - by rewrite W64.to_uintD_small /= /#.          (* the state offset grows by 1 *)
              rewrite hm hc hmp /=.                           (* the kept facts *)
              split.
              - by smt().                                     (* the offset stays in M *)
              - rewrite ho memreadS 1:/# -cats1 !catA hp hso. (* M so far, then the new byte *)
                rewrite set8_addstate_at 1:/#.                (* the store XORs the byte in at the offset *)
                have := labsorb_step _ _ _ (loadW8 Glob.mem{hr} (to_uint msg_ptr0{hr} + to_uint msg_offset{hr})) hl.
                by rewrite hfull.                             (* one lazy absorb step, block not full *)

          (* while: code before the message loop *)
          - auto.
            move=> &hr [#] hm hc hcp hmp hl /=.                        (* the prefix and ctx are absorbed *)
            rewrite hm hc hmp /=.                                      (* the kept facts *)
            split.                                                     (* the invariant at 0, and the exit *)
            - rewrite cats0 hl /=.                                     (* no byte of M yet *)
              by smt(W64.to_uint_cmp).                                 (* 0 <= |M| *)
            - move=> mo st so.                                         (* at the exit ... *)
              rewrite W64.ultE /= => hge [#] hle hl'.                  (* ... msg_offset = |M| ... *)
              by rewrite (_ : to_uint msg_len0{hr} = to_uint mo) 1:/#. (* ... so all of M is absorbed *)

        (* then the padding and the last permutation *)
        - seq 5 : (ctx_msg Glob.mem ctx_ptr0 ctx_len0 msg_ptr0 msg_len0 = _msg
                /\ to_uint ctx_len0 <= 255
                /\ state = keccak_f1600_op (ABSORB1600 (W8.of_int 31) 136
                            (_sk_prf ++ _opt_rand ++ [W8.zero; truncateu8 ctx_len0]
                             ++ memread Glob.mem (to_uint ctx_ptr0) (to_uint ctx_len0)
                             ++ memread Glob.mem (to_uint msg_ptr0) (to_uint msg_len0)))).
          - ecall (keccakf1600_h state).                                (* HASH: Keccak-f, after ... *)
            wp.                                                         (* ... the rate bit 0x80, after ... *)
            ecall (consider_permute_h state state_offset).              (* HASH: ... the second permute check, after ... *)
            wp.                                                         (* ... the trail byte 0x1F, after ... *)
            ecall (consider_permute_h state state_offset).              (* HASH: ... the first permute check *)
            skip.
            move=> &hr [#] hm hc hl /=.                                 (* everything is absorbed *)
            have [_ [hoff _]] := hl.                                    (* the state offset ... *)
            have hm136 : 0 <= (size (_sk_prf ++ _opt_rand ++ [W8.zero; truncateu8 ctx_len0{hr}] ++
                   memread Glob.mem{hr} (to_uint ctx_ptr0{hr}) (to_uint ctx_len0{hr}) ++
                   memread Glob.mem{hr} (to_uint msg_ptr0{hr}) (to_uint msg_len0{hr})) - 1) %% 136 < 136.
            - by smt(modz_ge0 ltz_pmod).                                (* ... is between 1 and 136 *)
            split.
            - by smt().                                                 (* so at most 136 *)
            - move=> _ [st1 o1] [/= h1 h2].                             (* after the first check, below 136 ... *)
              split.
              - by smt().                                               (* ... so at most 136 *)
              - move=> _ [st2 o2] [/= h3 _] st3 ->.                     (* the second check, the rate bit, Keccak-f *)
                rewrite hm hc /=.                                       (* the kept facts *)
                rewrite (_ : !(136 <= to_uint o1)) 1:/# /= in h3.       (* the second check does nothing *)
                rewrite addratebit_set8 h3 set8_addstate_at 1:/# h1 h2. (* the trail byte and the rate bit, as XORs *)
                by rewrite (labsorb_finish _ _ _ hl).                   (* the absorb of the sponge *)

          (* then the copy of the n output bytes *)
          - seq 1 : (ctx_msg Glob.mem ctx_ptr0 ctx_len0 msg_ptr0 msg_len0 = _msg
                  /\ to_uint ctx_len0 <= 255
                  /\ forall k, 0 <= k < spx_n => out0.[k] = (stbytes (keccak_f1600_op (ABSORB1600 (W8.of_int 31) 136
                              (_sk_prf ++ _opt_rand ++ [W8.zero; truncateu8 ctx_len0]
                               ++ memread Glob.mem (to_uint ctx_ptr0) (to_uint ctx_len0)
                               ++ memread Glob.mem (to_uint msg_ptr0) (to_uint msg_len0))))).[k]).

            - if. (* check whether n = 16 *)

              (* if: n = 16, one 16-byte word *)
              - auto.                                                   (* the copy, as an array term *)
                move=> &hr [#] hm hc -> hn /=.                          (* the permuted state; n = 16 *)
                rewrite hm hc /=.                                       (* the kept facts *)
                move=> k hk.                                            (* byte k of the result ... *)
                rewrite Array_spx_n.initiE 1:// /= WArray_spx_n.get8_set128_directE 1,2:/# /=. (* ... is byte k of the word ... *)
                by rewrite (_ : 0 <= k < 16) 1:/# /= get128_bits8 1:/#. (* ... which is byte k of the state *)

              - if. (* check whether n = 24 *)

                (* if: n = 24, a byte loop: bytes 0 .. i - 1 are copied *)
                - while (ctx_msg Glob.mem ctx_ptr0 ctx_len0 msg_ptr0 msg_len0 = _msg
                      /\ to_uint ctx_len0 <= 255
                      /\ state = keccak_f1600_op (ABSORB1600 (W8.of_int 31) 136
                                  (_sk_prf ++ _opt_rand ++ [W8.zero; truncateu8 ctx_len0]
                                   ++ memread Glob.mem (to_uint ctx_ptr0) (to_uint ctx_len0)
                                   ++ memread Glob.mem (to_uint msg_ptr0) (to_uint msg_len0)))
                      /\ spx_n = 24 /\ 0 <= i <= 24
                      /\ forall k, 0 <= k < i => out0.[k] = (stbytes state).[k]).

                  (* while: code in the output copy loop *)
                  - auto.                                          (* one byte *)
                    move=> &hr [#] hm hc hst hn hi0 hi1 hk hlt /=. (* the invariant, i < 24 *)
                    rewrite hm hc hst hn /=.                       (* the kept facts *)
                    split.
                    - by smt().                                    (* i + 1 <= 24 *)
                    - move=> k hk'.                                (* byte k ... *)
                      rewrite Array_spx_n.get_setE 1:/#.           (* ... is the new one or an old one *)
                      case: (k = i{hr}) => hki.                    (* which? *)
                      - by rewrite hki /get8.                      (* the new one: byte i of the state *)
                      - by rewrite -hst hk 1:/#.                   (* an old one: as before *)

                  (* while: code before the output copy loop *)
                  - auto.
                    move=> &hr [#] hm hc hst _ hn /=. (* the permuted state; n = 24 *)
                    rewrite hm hc hst hn /=.          (* the kept facts *)
                    split.
                    - by smt().                       (* the invariant at 0 *)
                    - move=> i o hi [#] hi0 hi1 hk.   (* at the exit, i = 24 ... *)
                      move=> k hk'.                   (* ... so every byte k < n ... *)
                      by rewrite hk 1:/#.             (* ... is copied *)

                - if. (* check whether n = 32 *)

                  (* if: n = 32, one 32-byte word *)
                  - auto.                              (* the copy, as an array term *)
                    move=> &hr [#] hm hc -> _ _ hn /=. (* the permuted state; n = 32 *)
                    rewrite hm hc /=.                  (* the kept facts *)
                    move=> k hk.                       (* byte k of the result ... *)
                    rewrite Array_spx_n.initiE 1:// /= WArray_spx_n.get8_set256_directE 1,2:/# /=. (* ... is byte k of the word ... *)
                    by rewrite (_ : 0 <= k < 32) 1:/# /= get256_bits8 1:/#. (* ... which is byte k of the state *)

                  (* if: no other n *)
                  - skip.
                    by smt(spx_n_cases). (* n is 16, 24 or 32 *)

            (* the result copies, and the specification *)
            - auto.
              move=> &hr [#] hm hc hk /=.                             (* the copied bytes *)
              have hn := spx_n_bounds.                                (* 16 <= n <= 32 *)
              rewrite /PRF_msg p_shake /= -/spx_n shake256_sponge.    (* the specification is the sponge *)
              have hcl := W64.to_uint_cmp ctx_len0{hr}.               (* |ctx| is nonnegative *)
              rewrite -hm /ctx_msg /pure_message !toByte1 size_memread 1:/#. (* M' = 0 || |ctx| || ctx || M *)
              rewrite /truncateu8 in hk.                              (* the byte |ctx| *)
              rewrite /=.
              apply (eq_from_nth W8.zero).                            (* compare bytewise *)
              - by rewrite Array_spx_n.size_to_list size_SQUEEZE1600. (* n bytes each *)
              - move=> k.
                rewrite Array_spx_n.size_to_list => hkr.              (* byte k, below n ... *)
                rewrite squeeze_one_block 1,2:/#.                     (* ... of the output: of the permuted state *)
                rewrite nth_spx_n 1:/#.                               (* ... of the result: out.[k] *)
                rewrite hk 1:/#.                                      (* out.[k] is byte k of the permuted state *)
                by rewrite -!catA.                                    (* of the same list *)
qed.

(* (SHAKE) Completeness: __PRF_msg always terminates, with the result of the
   specification (total correctness: PRF_msg_terminates and PRF_msg_correct
   together). *)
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
proof.
  by conseq PRF_msg_terminates (PRF_msg_correct _sk_prf _opt_rand _msg).
qed.

(* ------------------------------------------------------------------ *)
(* Section 10 / 11.2: H_msg(R, PK.seed, PK.root, M'), the m-byte digest of
   Algorithms 19 and 20 (line 5 resp. 8): SHAKE256 for SHAKE, MGF1-SHA-256
   (n = 16) or MGF1-SHA-512 (n = 24, 32) of a SHA-2 digest for SHA2. *)

(* (SHAKE) Termination: M.h_msg always terminates. *)
lemma h_msg_terminates : islossless M.h_msg.
proof.
  proc. (* replace M.h_msg by its body *)

  seq 14 : true => //. (* split off the trailing output copy loop *)

  (* code before the output copy loop *)
  - call keccakf1600_ll.          (* SHAKE: permuting the state always terminates *)
    wp. call consider_permute_ll. (* SHAKE: permuting the state always terminates *)
    wp. call consider_permute_ll. (* SHAKE: permuting the state always terminates *)

    while (true) (to_uint msg_len - to_uint msg_offset). (* loop over the message string *)

    (* while: code in the message string loop *)
    - auto.

      if. (* check whether the state needs to be permuted *)

      (* if: the state buffer is full, so a permutation is needed *)
      - wp. call keccakf1600_ll. auto.                 (* SHAKE: permuting the state always terminates *)
        move=> &hr [[h <-] _]. exact (ult_incr _ _ h). (* the offset grows by one, so the variant shrinks *)

      (* if: the state buffer is not full *)
      - auto.                                          (* only simple assignments remain *)
        move=> &hr [[h <-] _]. exact (ult_incr _ _ h). (* the offset grows by one, so the variant shrinks *)

    (* while: code before the message string loop *)
    - wp.

      while (true) (to_uint ctx_len - to_uint ctx_offset). (* loop over the context string *)

      (* while: code in the context string loop *)
      - auto.

        if. (* check whether the state needs to be permuted *)

        (* if: the state buffer is full, so a permutation is needed *)
        - wp. call keccakf1600_ll. auto.                 (* SHAKE: permuting the state always terminates *)
          move=> &hr [[h <-] _]. exact (ult_incr _ _ h). (* the offset grows by one, so the variant shrinks *)

        (* if: the state buffer is not full *)
        - auto.                                          (* only simple assignments remain *)
          move=> &hr [[h <-] _]. exact (ult_incr _ _ h). (* the offset grows by one, so the variant shrinks *)

      (* while: code before the context string loop *)
      - conseq (: true ==> true). (* forget the exit conditions of the context and message loops ... *)

        (* ... which hold once their variants are <= 0 *)
        - move=> &hr _ /= c. split=> [|_ m].
          - exact ult_stop. (* the context string loop stops *)
          - exact ult_stop. (* the message string loop stops *)

        - wp. seq 2 : true => //. (* split off the fixed-size input absorption *)

          (* SHAKE state initialisation *)
          - call state_init_ll. by auto. (* SHAKE: state initialisation always terminates *)

          (* parameter-dependent code of the input copy loops *)
          - if. (* check whether spx_n = 16 *)

            (* if: spx_n = 16 *)
            - by auto. (* only simple statements remain *)

            (* if: spx_n <> 16 *)
            - if. (* check whether spx_n = 24 *)

              (* if: spx_n = 24 *)
              - wp.

                while (true) (24 - i). (* copy PK.root one byte at a time *)

                (* while: code in the PK.root copy loop *)
                - auto. move=> &hr [_ <-]. exact lt_incr. (* i grows by one, so the variant shrinks *)

                (* while: code before the PK.root copy loop *)
                - wp.

                  while (true) (24 - i). (* copy PK.seed one byte at a time *)

                  (* while: code in the PK.seed copy loop *)
                  - auto. move=> &hr [_ <-]. exact lt_incr. (* i grows by one, so the variant shrinks *)

                  (* while: code before the PK.seed copy loop *)
                  - wp.

                    while (true) (24 - i). (* copy R one byte at a time *)

                    (* while: code in the R copy loop *)
                    - auto. move=> &hr [_ <-]. exact lt_incr. (* i grows by one, so the variant shrinks *)

                    (* while: code before the R copy loop *)
                    - auto. move=> _ _ i0.
                      split=> [|_ i1].
                      - exact lt_stop.   (* the R copy loop stops *)
                      - split=> [|_ i2].
                        - exact lt_stop. (* the PK.seed copy loop stops *)
                        - exact lt_stop. (* the PK.root copy loop stops *)

              (* if: spx_n = 32 *)
              - by auto. (* only simple statements remain *)

  (* copy the m-byte digest out of the state *)
  - while (true) (spx_m - i). (* copy the digest one byte at a time *)

    (* while: code in the digest copy loop *)
    - auto. move=> &hr [_ <-]. exact lt_incr. (* i grows by one, so the variant shrinks *)

    (* while: code before the digest copy loop *)
    - auto. move=> _ _ i0. exact lt_stop. (* the loop stops once its variant is <= 0 *)
qed.

(* (SHAKE) Termination: __H_msg always terminates. *)
lemma H_msg_terminates : islossless M.__H_msg.
proof.
  proc.                  (* replace M.__H_msg by its body *)
  wp.
  call h_msg_terminates. (* the inner H_msg always terminates *)
  by auto.
qed.

(* (SHAKE) Correctness: if __H_msg terminates, its result is the one of the
   specification (partial correctness).

   Implementation: M.__H_msg (Jasmin).
   Specification:  H_msg (FIPS205_Hash). *)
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
  proc.           (* replace M.__H_msg by its body *)
  inline M.h_msg. (* inline the hash function it wraps *)
  sp.             (* the argument copies *)

  (* first the zero state *)
  seq 1 : (to_list r0 = _r /\ to_list pkseed0 = _pk_seed /\ to_list pkroot0 = _pk_root
        /\ ctx_msg Glob.mem ctx_ptr0 ctx_len0 msg_ptr0 msg_len0 = _msg
        /\ to_uint ctx_len0 <= 255
        /\ to_uint ctx_ptr0 + to_uint ctx_len0 < W64.modulus
        /\ to_uint msg_ptr0 + to_uint msg_len0 < W64.modulus
        /\ state = st0).
  - call state_init_h. (* HASH: __state_init gives st0 *)
    by auto.           (* the rest is kept *)

  (* then the prefix R || PK.seed || PK.root || 0 || |ctx| is written *)
  - seq 1 : (to_list r0 = _r /\ to_list pkseed0 = _pk_seed /\ to_list pkroot0 = _pk_root
          /\ ctx_msg Glob.mem ctx_ptr0 ctx_len0 msg_ptr0 msg_len0 = _msg
          /\ to_uint ctx_len0 <= 255
          /\ to_uint ctx_ptr0 + to_uint ctx_len0 < W64.modulus
          /\ to_uint msg_ptr0 + to_uint msg_len0 < W64.modulus
          /\ qprefix (_r ++ _pk_seed ++ _pk_root ++ [W8.zero; truncateu8 ctx_len0]) (3 * spx_n + 2) state
          /\ to_uint state_offset = 3 * spx_n + 2).

    - if. (* check whether n = 16 *)

      (* if: n = 16, three 16-byte stores *)
      - auto.                                           (* the stores, as a state term *)
        move=> &hr [#] hr hs hk hm hc hcp hmp -> hn /=. (* the zero state; n = 16 *)
        have hsr : size _r = 16.                        (* R has 16 bytes *)
        - by rewrite -hr Array_spx_n.size_to_list.
        have hss : size _pk_seed = 16.                  (* PK.seed has 16 bytes *)
        - by rewrite -hs Array_spx_n.size_to_list.
        have hsk : size _pk_root = 16.                  (* PK.root has 16 bytes *)
        - by rewrite -hk Array_spx_n.size_to_list.
        rewrite hr hs hk hm hc hcp hmp hn /=.           (* the kept facts *)
        apply (qprefix_set8 _ 49) => //.                (* byte 49 is |ctx| ... *)
        - by rewrite !nth_cat !size_cat hsr hss hsk.    (* byte 49 of the prefix *)
        - apply (qprefix_set8 _ 48) => //.              (* ... byte 48 is 0 ... *)
          - by rewrite !nth_cat !size_cat hsr hss hsk.  (* byte 48 of the prefix *)
          - apply (qprefix_set128 _ 32) => //.          (* ... then PK.root ... *)
            - move=> t ht.                              (* byte t of the word *)
              rewrite get128_spx_n 1,2:/# !nth_cat !size_cat hsr hss hsk /=. (* is PK.root.[t] ... *)
              rewrite (_ : 32 + t < 48) 1:/# (_ : !(32 + t < 32)) 1:/# /=. (* ... and byte 32 + t of the prefix *)
              by rewrite -hk nth_spx_n 1:/#.            (* the same *)
            - apply (qprefix_set128 _ 16) => //.        (* ... PK.seed ... *)
              - move=> t ht.                            (* byte t of the word *)
                rewrite get128_spx_n 1,2:/# !nth_cat !size_cat hsr hss hsk /=. (* is PK.seed.[t] ... *)
                rewrite (_ : 16 + t < 48) 1:/# (_ : 16 + t < 32) 1:/# (_ : !(16 + t < 16)) 1:/# /=. (* ... and byte 16 + t of the prefix *)
                by rewrite -hs nth_spx_n 1:/#.          (* the same *)
              - apply (qprefix_set128 _ 0) => //.       (* ... and R *)
                - move=> t ht.                          (* byte t of the word *)
                  rewrite get128_spx_n 1,2:/# !nth_cat !size_cat hsr hss hsk /=. (* is R.[t] ... *)
                  rewrite (_ : t < 48) 1:/# (_ : t < 32) 1:/# (_ : t < 16) 1:/# /=. (* ... and byte t of the prefix *)
                  by rewrite -hr nth_spx_n 1:/#.        (* the same *)
                - exact qprefix0.                       (* into the zero state *)

      - if. (* check whether n = 24 *)

        (* if: n = 24, three byte loops *)
        - seq 2 : (to_list r0 = _r /\ to_list pkseed0 = _pk_seed /\ to_list pkroot0 = _pk_root
                /\ ctx_msg Glob.mem ctx_ptr0 ctx_len0 msg_ptr0 msg_len0 = _msg
                /\ to_uint ctx_len0 <= 255
                /\ to_uint ctx_ptr0 + to_uint ctx_len0 < W64.modulus
                /\ to_uint msg_ptr0 + to_uint msg_len0 < W64.modulus
                /\ spx_n = 24
                /\ qprefix (_r ++ _pk_seed ++ _pk_root ++ [W8.zero; truncateu8 ctx_len0]) 24 state).

          (* first R: bytes 0 .. i - 1 are written *)
          - while (to_list r0 = _r /\ to_list pkseed0 = _pk_seed /\ to_list pkroot0 = _pk_root
                  /\ ctx_msg Glob.mem ctx_ptr0 ctx_len0 msg_ptr0 msg_len0 = _msg
                  /\ to_uint ctx_len0 <= 255
                  /\ to_uint ctx_ptr0 + to_uint ctx_len0 < W64.modulus
                  /\ to_uint msg_ptr0 + to_uint msg_len0 < W64.modulus
                  /\ spx_n = 24 /\ 0 <= i <= 24
                  /\ qprefix (_r ++ _pk_seed ++ _pk_root ++ [W8.zero; truncateu8 ctx_len0]) i state).

            (* while: code in the R loop *)
            - auto.                                 (* one byte *)
              move=> &hr [#] hr hs hk hm hc hcp hmp hn hi0 hi1 hq hlt /=. (* the invariant, i < 24 *)
              rewrite hr hs hk hm hc hcp hmp hn /=. (* the kept facts *)
              split.
              - by smt().                           (* i + 1 <= 24 *)
              - apply (qprefix_set8 _ i{hr}) => //. (* byte i is R.[i] ... *)
                - by smt().                         (* inside the state *)
                - rewrite !nth_cat !size_cat -hr -hs -hk !Array_spx_n.size_to_list hn /=. (* ... byte i of the prefix ... *)
                  rewrite (_ : i{hr} < 72) 1:/# (_ : i{hr} < 48) 1:/# hlt /=. (* ... which is in R *)
                  by rewrite nth_spx_n 1:/#.        (* the same *)

            (* while: code before the R loop *)
            - auto.                                             (* i <- 0, and the exit *)
              move=> &hr [#] hr hs hk hm hc hcp hmp -> _ hn /=. (* the zero state *)
              rewrite hr hs hk hm hc hcp hmp hn /= qprefix0 /=. (* holds no byte yet *)
              move=> i st hi [#] hi0 hi1 hq.                    (* at the exit ... *)
              by rewrite (_ : 24 = i) 1:/#.                     (* ... i = 24 *)

          (* then PK.seed: bytes 24 .. 24 + i - 1 are written *)
          - seq 2 : (to_list r0 = _r /\ to_list pkseed0 = _pk_seed /\ to_list pkroot0 = _pk_root
                  /\ ctx_msg Glob.mem ctx_ptr0 ctx_len0 msg_ptr0 msg_len0 = _msg
                  /\ to_uint ctx_len0 <= 255
                  /\ to_uint ctx_ptr0 + to_uint ctx_len0 < W64.modulus
                  /\ to_uint msg_ptr0 + to_uint msg_len0 < W64.modulus
                  /\ spx_n = 24
                  /\ qprefix (_r ++ _pk_seed ++ _pk_root ++ [W8.zero; truncateu8 ctx_len0]) 48 state).
            - while (to_list r0 = _r /\ to_list pkseed0 = _pk_seed /\ to_list pkroot0 = _pk_root
                    /\ ctx_msg Glob.mem ctx_ptr0 ctx_len0 msg_ptr0 msg_len0 = _msg
                    /\ to_uint ctx_len0 <= 255
                    /\ to_uint ctx_ptr0 + to_uint ctx_len0 < W64.modulus
                    /\ to_uint msg_ptr0 + to_uint msg_len0 < W64.modulus
                    /\ spx_n = 24 /\ 0 <= i <= 24
                    /\ qprefix (_r ++ _pk_seed ++ _pk_root ++ [W8.zero; truncateu8 ctx_len0]) (24 + i) state).

              (* while: code in the PK.seed loop *)
              - auto.                                        (* one byte *)
                move=> &hr [#] hr hs hk hm hc hcp hmp hn hi0 hi1 hq hlt /=. (* the invariant, i < 24 *)
                rewrite hr hs hk hm hc hcp hmp hn /=.        (* the kept facts *)
                split.
                - by smt().                                  (* i + 1 <= 24 *)
                - apply (qprefix_set8 _ (i{hr} + 24)) => //. (* byte 24 + i is PK.seed.[i] ... *)
                  - by smt().                                (* inside the state *)
                  - rewrite !nth_cat !size_cat -hr -hs -hk !Array_spx_n.size_to_list hn /=. (* ... byte 24 + i of the prefix ... *)
                    rewrite (_ : i{hr} + 24 < 72) 1:/# (_ : i{hr} + 24 < 48) 1:/# (_ : !(i{hr} + 24 < 24)) 1:/# /=. (* ... in PK.seed *)
                    by rewrite nth_spx_n 1:/#.               (* the same *)
                  - by rewrite addzC.                        (* 24 + i = i + 24 *)

              (* while: code before the PK.seed loop *)
              - auto.                                           (* i <- 0, and the exit *)
                move=> &hr [#] hr hs hk hm hc hcp hmp hn hq /=. (* R is written *)
                rewrite hr hs hk hm hc hcp hmp hn /= hq /=.     (* the invariant at i = 0 *)
                move=> i st hi [#] hi0 hi1 hq'.                 (* at the exit ... *)
                by rewrite (_ : 48 = 24 + i) 1:/#.              (* ... i = 24 *)

            (* then PK.root: bytes 48 .. 48 + i - 1 are written *)
            - wp.
              while (to_list r0 = _r /\ to_list pkseed0 = _pk_seed /\ to_list pkroot0 = _pk_root
                    /\ ctx_msg Glob.mem ctx_ptr0 ctx_len0 msg_ptr0 msg_len0 = _msg
                    /\ to_uint ctx_len0 <= 255
                    /\ to_uint ctx_ptr0 + to_uint ctx_len0 < W64.modulus
                    /\ to_uint msg_ptr0 + to_uint msg_len0 < W64.modulus
                    /\ spx_n = 24 /\ 0 <= i <= 24
                    /\ qprefix (_r ++ _pk_seed ++ _pk_root ++ [W8.zero; truncateu8 ctx_len0]) (48 + i) state).

              (* while: code in the PK.root loop *)
              - auto.                                        (* one byte *)
                move=> &hr [#] hr hs hk hm hc hcp hmp hn hi0 hi1 hq hlt /=. (* the invariant, i < 24 *)
                rewrite hr hs hk hm hc hcp hmp hn /=.        (* the kept facts *)
                split.
                - by smt().                                  (* i + 1 <= 24 *)
                - apply (qprefix_set8 _ (i{hr} + 48)) => //. (* byte 48 + i is PK.root.[i] ... *)
                  - by smt().                                (* inside the state *)
                  - rewrite !nth_cat !size_cat -hr -hs -hk !Array_spx_n.size_to_list hn /=. (* ... byte 48 + i of the prefix ... *)
                    rewrite (_ : i{hr} + 48 < 72) 1:/# (_ : !(i{hr} + 48 < 48)) 1:/# /=. (* ... which is in PK.root *)
                    by rewrite nth_spx_n 1:/#.               (* the same *)
                  - by rewrite addzC.                        (* 48 + i = i + 48 *)

              (* while: code before the PK.root loop, and the last two bytes *)
              - auto.
                move=> &hr [#] hr hs hk hm hc hcp hmp hn hq /=.    (* R and PK.seed are written *)
                rewrite hr hs hk hm hc hcp hmp hn /= hq /=.        (* the invariant at i = 0 *)
                move=> i st hi [#] hi0 hi1 hq'.                    (* at the exit, i = 24 *)
                have hsz : size (_r ++ _pk_seed ++ _pk_root) = 72. (* R || PK.seed || PK.root has 72 bytes *)
                - by rewrite !size_cat -hr -hs -hk !Array_spx_n.size_to_list hn.
                apply (qprefix_set8 _ 73) => //.                   (* byte 73 is |ctx| ... *)
                - by rewrite nth_cat hsz.                          (* byte 73 of the prefix *)
                - apply (qprefix_set8 _ 72) => //.                 (* ... byte 72 is 0 ... *)
                  - by rewrite nth_cat hsz.                        (* byte 72 of the prefix *)
                  - by rewrite (_ : 72 = 48 + i) 1:/#.             (* ... after the 72 bytes of the loops *)

        - if. (* check whether n = 32 *)

          (* if: n = 32, three 32-byte stores *)
          - auto.                                               (* the stores, as a state term *)
            move=> &hr [#] hr hs hk hm hc hcp hmp -> _ _ hn /=. (* the zero state; n = 32 *)
            have hsr : size _r = 32.                            (* R has 32 bytes *)
            - by rewrite -hr Array_spx_n.size_to_list.
            have hss : size _pk_seed = 32.                      (* PK.seed has 32 bytes *)
            - by rewrite -hs Array_spx_n.size_to_list.
            have hsk : size _pk_root = 32.                      (* PK.root has 32 bytes *)
            - by rewrite -hk Array_spx_n.size_to_list.
            rewrite hr hs hk hm hc hcp hmp hn /=.               (* the kept facts *)
            apply (qprefix_set8 _ 97) => //.                    (* byte 97 is |ctx| ... *)
            - by rewrite !nth_cat !size_cat hsr hss hsk.        (* byte 97 of the prefix *)
            - apply (qprefix_set8 _ 96) => //.                  (* ... byte 96 is 0 ... *)
              - by rewrite !nth_cat !size_cat hsr hss hsk.      (* byte 96 of the prefix *)
              - apply (qprefix_set256 _ 64) => //.              (* ... then PK.root ... *)
                - move=> t ht.                                  (* byte t of the word *)
                  rewrite get256_spx_n 1,2:/# !nth_cat !size_cat hsr hss hsk /=. (* is PK.root.[t] ... *)
                  rewrite (_ : 64 + t < 96) 1:/# (_ : !(64 + t < 64)) 1:/# /=. (* ... and byte 64 + t of the prefix *)
                  by rewrite -hk nth_spx_n 1:/#.                (* the same *)
                - apply (qprefix_set256 _ 32) => //.            (* ... PK.seed ... *)
                  - move=> t ht.                                (* byte t of the word *)
                    rewrite get256_spx_n 1,2:/# !nth_cat !size_cat hsr hss hsk /=. (* is PK.seed.[t] ... *)
                    rewrite (_ : 32 + t < 96) 1:/# (_ : 32 + t < 64) 1:/# (_ : !(32 + t < 32)) 1:/# /=. (* ... and byte 32 + t of the prefix *)
                    by rewrite -hs nth_spx_n 1:/#.              (* the same *)
                  - apply (qprefix_set256 _ 0) => //.           (* ... and R *)
                    - move=> t ht.                              (* byte t of the word *)
                      rewrite get256_spx_n 1,2:/# !nth_cat !size_cat hsr hss hsk /=. (* is R.[t] ... *)
                      rewrite (_ : t < 96) 1:/# (_ : t < 64) 1:/# (_ : t < 32) 1:/# /=. (* ... and byte t of the prefix *)
                      by rewrite -hr nth_spx_n 1:/#.            (* the same *)
                    - exact qprefix0.                           (* into the zero state *)

          (* if: no other n *)
          - skip.
            by smt(spx_n_cases). (* n is 16, 24 or 32 *)

    (* then ctx: the prefix and ctx are absorbed *)
    - seq 3 : (ctx_msg Glob.mem ctx_ptr0 ctx_len0 msg_ptr0 msg_len0 = _msg
            /\ to_uint ctx_len0 <= 255
            /\ to_uint ctx_ptr0 + to_uint ctx_len0 < W64.modulus
            /\ to_uint msg_ptr0 + to_uint msg_len0 < W64.modulus
            /\ labsorb (_r ++ _pk_seed ++ _pk_root ++ [W8.zero; truncateu8 ctx_len0]
                        ++ memread Glob.mem (to_uint ctx_ptr0) (to_uint ctx_len0)) state (to_uint state_offset)).

      (* the first ctx_offset bytes of ctx are absorbed *)
      - while (ctx_msg Glob.mem ctx_ptr0 ctx_len0 msg_ptr0 msg_len0 = _msg
            /\ to_uint ctx_len0 <= 255
            /\ to_uint ctx_ptr0 + to_uint ctx_len0 < W64.modulus
            /\ to_uint msg_ptr0 + to_uint msg_len0 < W64.modulus
            /\ to_uint ctx_offset <= to_uint ctx_len0
            /\ labsorb (_r ++ _pk_seed ++ _pk_root ++ [W8.zero; truncateu8 ctx_len0]
                        ++ memread Glob.mem (to_uint ctx_ptr0) (to_uint ctx_offset)) state (to_uint state_offset)).

        (* while: code in the ctx loop *)
        - wp.

          if. (* check whether the block is full *)

          (* if: the block is full, permute first *)
          - wp.
            ecall (keccakf1600_h state).                            (* HASH: Keccak-f *)
            auto.
            move=> &hr [#] hm hc hcp hmp hco hl hlt hfull st -> /=. (* the invariant; the block is full *)
            move: hlt hfull.
            rewrite W64.ultE W64.uleE /= => hlt hfull.              (* the tests as integers *)
            have ho := to_uint_succ _ _ hlt.                        (* the offset grows by 1 *)
            have hp : to_uint (ctx_ptr0{hr} + ctx_offset{hr}) = to_uint ctx_ptr0{hr} + to_uint ctx_offset{hr}.
            - by rewrite W64.to_uintD_small 1:/#.                   (* the address of the byte *)
            rewrite hm hc hcp hmp /=.                               (* the kept facts *)
            split.
            - by smt().                                             (* the offset stays in ctx *)
            - have hc0 := W64.to_uint_cmp ctx_offset{hr}.           (* the offset is nonnegative *)
              rewrite ho memreadS 1:/# -cats1 !catA hp.             (* ctx so far, then the new byte *)
              rewrite set8_addstate_at 1://.                        (* the store XORs the byte in at 0 *)
              have := labsorb_step _ _ _ (loadW8 Glob.mem{hr} (to_uint ctx_ptr0{hr} + to_uint ctx_offset{hr})) hl.
              by rewrite hfull.                                     (* one lazy absorb step, full block *)

          (* if: the block is not full *)
          - auto.
            move=> &hr [#] hm hc hcp hmp hco hl hlt hfull /=. (* the invariant; the block is not full *)
            move: hlt hfull.
            rewrite W64.ultE W64.uleE /= => hlt hfull.        (* the tests as integers *)
            have hc0 := W64.to_uint_cmp ctx_offset{hr}.       (* the offset is nonnegative *)
            have [_ [hoff _]] := hl.                          (* the state offset is at most 136 *)
            have ho := to_uint_succ _ _ hlt.                  (* the offset grows by 1 *)
            have hp : to_uint (ctx_ptr0{hr} + ctx_offset{hr}) = to_uint ctx_ptr0{hr} + to_uint ctx_offset{hr}.
            - by rewrite W64.to_uintD_small 1:/#.             (* the address of the byte *)
            have hso : to_uint (state_offset{hr} + W64.one) = to_uint state_offset{hr} + 1.
            - by rewrite W64.to_uintD_small /= /#.            (* the state offset grows by 1 *)
            rewrite hm hc hcp hmp /=.                         (* the kept facts *)
            split.
            - by smt().                                       (* the offset stays in ctx *)
            - rewrite ho memreadS 1:/# -cats1 !catA hp hso.   (* ctx so far, then the new byte *)
              rewrite set8_addstate_at 1:/#.                  (* the store XORs the byte in at the offset *)
              have := labsorb_step _ _ _ (loadW8 Glob.mem{hr} (to_uint ctx_ptr0{hr} + to_uint ctx_offset{hr})) hl.
              by rewrite hfull.                               (* one lazy absorb step, block not full *)

        (* while: code before the ctx loop *)
        - auto.
          move=> &hr [#] hr hs hk hm hc hcp hmp hq hso /=.           (* the prefix is written *)
          have hn := spx_n_bounds.                                   (* 16 <= n <= 32 *)
          have hsz : size (_r ++ _pk_seed ++ _pk_root ++ [W8.zero; truncateu8 ctx_len0{hr}]) = 3 * spx_n + 2.
          - by rewrite !size_cat -hr -hs -hk !Array_spx_n.size_to_list /= /#. (* the size of the prefix *)
          rewrite hm hc hcp hmp /=.                                  (* the kept facts *)
          split.                                                     (* the invariant at 0, and the exit *)
          - split.
            - by smt(W64.to_uint_cmp).                               (* 0 <= |ctx| *)
            - rewrite cats0 hso -hsz.                                (* no byte of ctx yet *)
              apply qprefix_labsorb.                                 (* the written prefix is absorbed ... *)
              - by smt().                                            (* ... as it is short ... *)
              - by rewrite hsz.                                      (* ... all of it *)
          - move=> co st so.                                         (* at the exit ... *)
            rewrite W64.ultE /= => hge [hle hl].                     (* ... ctx_offset = |ctx| ... *)
            by rewrite (_ : to_uint ctx_len0{hr} = to_uint co) 1:/#. (* ... so all of ctx is absorbed *)

      (* then M: the prefix, ctx and M are absorbed *)
      - seq 3 : (ctx_msg Glob.mem ctx_ptr0 ctx_len0 msg_ptr0 msg_len0 = _msg
              /\ to_uint ctx_len0 <= 255
              /\ labsorb (_r ++ _pk_seed ++ _pk_root ++ [W8.zero; truncateu8 ctx_len0]
                          ++ memread Glob.mem (to_uint ctx_ptr0) (to_uint ctx_len0)
                          ++ memread Glob.mem (to_uint msg_ptr0) (to_uint msg_len0)) state (to_uint state_offset)).

        (* the first msg_offset bytes of M are absorbed *)
        - while (ctx_msg Glob.mem ctx_ptr0 ctx_len0 msg_ptr0 msg_len0 = _msg
              /\ to_uint ctx_len0 <= 255
              /\ to_uint msg_ptr0 + to_uint msg_len0 < W64.modulus
              /\ to_uint msg_offset <= to_uint msg_len0
              /\ labsorb (_r ++ _pk_seed ++ _pk_root ++ [W8.zero; truncateu8 ctx_len0]
                          ++ memread Glob.mem (to_uint ctx_ptr0) (to_uint ctx_len0)
                          ++ memread Glob.mem (to_uint msg_ptr0) (to_uint msg_offset)) state (to_uint state_offset)).

          (* while: code in the message loop *)
          - wp.

            if. (* check whether the block is full *)

            (* if: the block is full, permute first *)
            - wp.
              ecall (keccakf1600_h state).                        (* HASH: Keccak-f *)
              auto.
              move=> &hr [#] hm hc hmp hmo hl hlt hfull st -> /=. (* the invariant; the block is full *)
              move: hlt hfull.
              rewrite W64.ultE W64.uleE /= => hlt hfull.          (* the tests as integers *)
              have ho := to_uint_succ _ _ hlt.                    (* the offset grows by 1 *)
              have hp : to_uint (msg_ptr0{hr} + msg_offset{hr}) = to_uint msg_ptr0{hr} + to_uint msg_offset{hr}.
              - by rewrite W64.to_uintD_small 1:/#.               (* the address of the byte *)
              rewrite hm hc hmp /=.                               (* the kept facts *)
              split.
              - by smt().                                         (* the offset stays in M *)
              - have hc0 := W64.to_uint_cmp msg_offset{hr}.       (* the offset is nonnegative *)
                rewrite ho memreadS 1:/# -cats1 !catA hp.         (* M so far, then the new byte *)
                rewrite set8_addstate_at 1://.                    (* the store XORs the byte in at 0 *)
                have := labsorb_step _ _ _ (loadW8 Glob.mem{hr} (to_uint msg_ptr0{hr} + to_uint msg_offset{hr})) hl.
                by rewrite hfull.                                 (* one lazy absorb step, full block *)

            (* if: the block is not full *)
            - auto.
              move=> &hr [#] hm hc hmp hmo hl hlt hfull /=.   (* the invariant; the block is not full *)
              move: hlt hfull.
              rewrite W64.ultE W64.uleE /= => hlt hfull.      (* the tests as integers *)
              have hc0 := W64.to_uint_cmp msg_offset{hr}.     (* the offset is nonnegative *)
              have [_ [hoff _]] := hl.                        (* the state offset is at most 136 *)
              have ho := to_uint_succ _ _ hlt.                (* the offset grows by 1 *)
              have hp : to_uint (msg_ptr0{hr} + msg_offset{hr}) = to_uint msg_ptr0{hr} + to_uint msg_offset{hr}.
              - by rewrite W64.to_uintD_small 1:/#.           (* the address of the byte *)
              have hso : to_uint (state_offset{hr} + W64.one) = to_uint state_offset{hr} + 1.
              - by rewrite W64.to_uintD_small /= /#.          (* the state offset grows by 1 *)
              rewrite hm hc hmp /=.                           (* the kept facts *)
              split.
              - by smt().                                     (* the offset stays in M *)
              - rewrite ho memreadS 1:/# -cats1 !catA hp hso. (* M so far, then the new byte *)
                rewrite set8_addstate_at 1:/#.                (* the store XORs the byte in at the offset *)
                have := labsorb_step _ _ _ (loadW8 Glob.mem{hr} (to_uint msg_ptr0{hr} + to_uint msg_offset{hr})) hl.
                by rewrite hfull.                             (* one lazy absorb step, block not full *)

          (* while: code before the message loop *)
          - auto.
            move=> &hr [#] hm hc hcp hmp hl /=.                        (* the prefix and ctx are absorbed *)
            rewrite hm hc hmp /=.                                      (* the kept facts *)
            split.                                                     (* the invariant at 0, and the exit *)
            - rewrite cats0 hl /=.                                     (* no byte of M yet *)
              by smt(W64.to_uint_cmp).                                 (* 0 <= |M| *)
            - move=> mo st so.                                         (* at the exit ... *)
              rewrite W64.ultE /= => hge [#] hle hl'.                  (* ... msg_offset = |M| ... *)
              by rewrite (_ : to_uint msg_len0{hr} = to_uint mo) 1:/#. (* ... so all of M is absorbed *)

        (* then the padding and the last permutation *)
        - seq 5 : (ctx_msg Glob.mem ctx_ptr0 ctx_len0 msg_ptr0 msg_len0 = _msg
                /\ to_uint ctx_len0 <= 255
                /\ state = keccak_f1600_op (ABSORB1600 (W8.of_int 31) 136
                            (_r ++ _pk_seed ++ _pk_root ++ [W8.zero; truncateu8 ctx_len0]
                             ++ memread Glob.mem (to_uint ctx_ptr0) (to_uint ctx_len0)
                             ++ memread Glob.mem (to_uint msg_ptr0) (to_uint msg_len0)))).
          - ecall (keccakf1600_h state).                                (* HASH: Keccak-f, after ... *)
            wp.                                                         (* ... the rate bit 0x80, after ... *)
            ecall (consider_permute_h state state_offset).              (* HASH: ... the second permute check, after ... *)
            wp.                                                         (* ... the trail byte 0x1F, after ... *)
            ecall (consider_permute_h state state_offset).              (* HASH: ... the first permute check *)
            skip.
            move=> &hr [#] hm hc hl /=.                                 (* everything is absorbed *)
            have [_ [hoff _]] := hl.                                    (* the state offset ... *)
            have hm136 : 0 <= (size (_r ++ _pk_seed ++ _pk_root ++ [W8.zero; truncateu8 ctx_len0{hr}] ++
                   memread Glob.mem{hr} (to_uint ctx_ptr0{hr}) (to_uint ctx_len0{hr}) ++
                   memread Glob.mem{hr} (to_uint msg_ptr0{hr}) (to_uint msg_len0{hr})) - 1) %% 136 < 136.
            - by smt(modz_ge0 ltz_pmod).                                (* ... is between 1 and 136 *)
            split.
            - by smt().                                                 (* so at most 136 *)
            - move=> _ [st1 o1] [/= h1 h2].                             (* after the first check, below 136 ... *)
              split.
              - by smt().                                               (* ... so at most 136 *)
              - move=> _ [st2 o2] [/= h3 _] st3 ->.                     (* the second check, the rate bit, Keccak-f *)
                rewrite hm hc /=.                                       (* the kept facts *)
                rewrite (_ : !(136 <= to_uint o1)) 1:/# /= in h3.       (* the second check does nothing *)
                rewrite addratebit_set8 h3 set8_addstate_at 1:/# h1 h2. (* the trail byte and the rate bit, as XORs *)
                by rewrite (labsorb_finish _ _ _ hl).                   (* the absorb of the sponge *)

          (* then the output loop: bytes 0 .. i - 1 of the m-byte digest are copied *)
          - wp.
            while (0 <= i <= spx_m
                /\ (forall k, 0 <= k < i => out0.[k] = (stbytes state).[k])).

            (* while: code in the output loop *)
            - auto.                                (* one byte *)
              move=> &hr [#] hi0 hi1 hk hlt /=.    (* the invariant, i < m *)
              split.
              - by smt().                          (* i + 1 <= m *)
              - move=> k hk'.                      (* byte k ... *)
                rewrite Array_spx_m.get_setE 1:/#. (* ... is the new one or an old one *)
                case: (k = i{hr}) => hki.          (* which? *)
                - by rewrite hki /get8.            (* the new one: byte i of the state *)
                - by rewrite hk 1:/#.              (* an old one: as before *)

            (* while: code before the output loop, and the specification *)
            - auto.
              move=> &hr [#] hm hc -> /=.                               (* the permuted state *)
              have hmb := spx_m_bounds.                                 (* 0 < m <= 136 *)
              split.
              - by smt().                                               (* the invariant at 0: 0 <= m *)
              - move=> i o hi [#] hi0 hi1 hk.                           (* at the exit, i = m *)
                rewrite /H_msg p_shake /= (_ : p.`m = spx_m) 1:// shake256_sponge. (* the specification is the sponge *)
                have hcl := W64.to_uint_cmp ctx_len0{hr}.               (* |ctx| is nonnegative *)
                rewrite -hm /ctx_msg /pure_message !toByte1 size_memread 1:/#. (* M' = 0 || |ctx| || ctx || M *)
                rewrite /truncateu8 in hk.                              (* the byte |ctx| *)
                rewrite /=.
                apply (eq_from_nth W8.zero).                            (* compare bytewise *)
                - by rewrite Array_spx_m.size_to_list size_SQUEEZE1600. (* m bytes each *)
                - move=> k.
                  rewrite Array_spx_m.size_to_list => hkr.              (* byte k, below m ... *)
                  rewrite squeeze_one_block 1,2:/#.                     (* ... of the output: of the permuted state *)
                  rewrite (nth_change_dfl witness) 1:Array_spx_m.size_to_list 1:/#. (* ... of the result ... *)
                  rewrite Array_spx_m.get_to_list.                      (* ... out.[k] *)
                  rewrite hk 1:/#.                                      (* out.[k] is byte k of the permuted state *)
                  by rewrite -!catA.                                    (* of the same list *)
qed.

(* (SHAKE) Completeness: __H_msg always terminates, with the result of the
   specification (total correctness: H_msg_terminates and H_msg_correct
   together). *)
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
proof.
  by conseq H_msg_terminates (H_msg_correct _r _pk_seed _pk_root _msg).
qed.

(* ------------------------------------------------------------------ *)
(* Section 10 / 11.2: PRF(PK.seed, SK.seed, ADRS): the n-byte secret values
   of WOTS+ (Algorithms 6 and 7) and FORS (Algorithm 14). *)

(* (SHAKE) Termination: M.pRF always terminates. *)
lemma pRF_terminates : islossless M.pRF.
proof.
  proc.                               (* replace M.pRF by its body *)
  call squeeze_N_ll.                  (* SHAKE: squeezing always terminates *)
  call absorb_N_ll.                   (* SHAKE: absorbing N bytes always terminates *)
  call absorb_32_ll.                  (* SHAKE: absorbing 32 bytes always terminates *)
  call Adrs.adrs_to_bytes_terminates. (* ADRS: converting to bytes always terminates *)
  call absorb_N_ll.                   (* SHAKE: absorbing N bytes always terminates *)
  call init_ll.                       (* SHAKE: initialisation always terminates *)
  by auto.                            (* only simple assignments remain *)
qed.

(* (SHAKE) Termination: __PRF always terminates. *)
lemma PRF_terminates : islossless M.__PRF.
proof.
  proc.                (* replace M.__PRF by its body *)
  wp.                  (* remove the trailing simple assignment *)
  call pRF_terminates. (* M.pRF always terminates *)
  by auto.             (* only simple assignments remain *)
qed.

(* (SHAKE) Correctness: if __PRF terminates, its result is the one of the
   specification (partial correctness).

   Implementation: M.__PRF (Jasmin).
   Specification:  PRF (FIPS205_Hash). *)
lemma PRF_correct (_pk_seed _sk_seed : bytes) (_a : adrs) :
  hoare [ M.__PRF :
       to_list pkseed = _pk_seed
    /\ to_list skseed = _sk_seed
    /\ adrs_of adrs = _a
    ==>
       to_list res = PRF R.p _pk_seed _sk_seed _a ].
proof.
  proc.                                                              (* replace the procedure by its body *)
  inline M.pRF.                                                      (* inline the hash function it wraps *)
  wp.                                                                (* the copies of the result *)
  ecall (squeeze_N_h out0 st 136).                                   (* HASH: squeeze n bytes from the final state *)
  ecall (absorb_N_h (_pk_seed ++ _a) skseed0 31 136).                (* HASH: absorb SK.seed with the trail byte: the full absorb *)
  ecall (absorb_32_h _pk_seed adrs_bytes 0 136).                     (* HASH: absorb the ADRS bytes after PK.seed *)
  ecall (Adrs.adrs_to_bytes_correct _a).                             (* ADRS: the ADRS bytes are the address ADRS *)
  ecall (absorb_N_h [] pkseed0 0 136).                               (* HASH: absorb PK.seed into the zero state *)
  ecall (state_init_avx2_h 136).                                     (* HASH: the zero state, nothing absorbed *)
  auto.                                                              (* the argument copies before it *)
  have hn := spx_n_bounds.                                           (* 16 <= n <= 32 *)
  move=> &hr [#] hpk hsk ha st0 hst0.                                (* the inputs, and the zero state st0 *)
  split.                                                             (* absorb PK.seed: its precondition ... *)
  - done.                                                            (* ... the zero state has absorbed [] *)
  - move=> _ st1 [hst1 _].                                           (* st1: PK.seed absorbed *)
    split.                                                           (* ADRS to bytes: its precondition ... *)
    - done.                                                          (* ... the input address *)
    - move=> _ ab hab.                                               (* ab: the 32 bytes of ADRS *)
      have hsza : size _a = 32.                                      (* ADRS has 32 bytes *)
      - by rewrite -hab Array32.size_to_list.
      have hszp : size _pk_seed = spx_n.                             (* PK.seed has n bytes *)
      - by rewrite -hpk Array_spx_n.size_to_list.
      split.                                                         (* absorb ADRS: the offset is |PK.seed| mod 136 ... *)
      - by rewrite hszp modz_small 1:/# -hpk.                        (* ... = n, as n < 136 *)
      - move=> _ st2 [hst2 _].                                       (* st2: PK.seed || ADRS absorbed *)
        split.                                                       (* absorb the message: the offset is |PK.seed || ADRS| mod 136 ... *)
        - by rewrite size_cat hszp hsza modz_small 1:/# -hab.        (* ... = n + 32, as n + 32 < 136 *)
        - move=> _ stl hstl.                                         (* the whole input absorbed, padded, permuted *)
          split.                                                     (* squeeze: its precondition ... *)
          - by rewrite hstl stavx2INV_from_st25.                     (* ... the state is a well-formed AVX2 state *)
          - move=> _ sq ->.                                          (* the squeezed output *)
            rewrite hstl stavx2_from_st25K hsk Array_spx_n.of_listK. (* SQUEEZE1600 of ABSORB1600 of the input ... *)
            - by rewrite size_SQUEEZE1600.                           (* ... a list of exactly n bytes *)
            - by rewrite /PRF p_shake /= -/spx_n shake256_sponge.    (* which is PRF: SHAKE256 of the input, n bytes *)
qed.

(* (SHAKE) Completeness: __PRF always terminates, with the result of the
   specification (total correctness: PRF_terminates and PRF_correct
   together). *)
lemma PRF_complete (_pk_seed _sk_seed : bytes) (_a : adrs) :
  phoare [ M.__PRF :
       to_list pkseed = _pk_seed
    /\ to_list skseed = _sk_seed
    /\ adrs_of adrs = _a
    ==>
       to_list res = PRF R.p _pk_seed _sk_seed _a ] = 1%r.
proof.
  by conseq PRF_terminates (PRF_correct _pk_seed _sk_seed _a).
qed.

(* ------------------------------------------------------------------ *)
(* Section 10 / 11.2: F(PK.seed, ADRS, M_1), the n-byte chaining function of
   WOTS+ (Algorithm 5) and the FORS leaves (Algorithms 15 and 17). The input
   M_1 is the initial content of out (the function hashes in place). *)

(* (SHAKE) Termination: M.f always terminates. *)
lemma f_terminates : islossless M.f.
proof.
  proc.                               (* replace M.f by its body *)
  call squeeze_N_ll.                  (* SHAKE: squeezing always terminates *)
  call absorb_N_ll.                   (* SHAKE: absorbing N bytes always terminates *)
  call absorb_32_ll.                  (* SHAKE: absorbing 32 bytes always terminates *)
  call Adrs.adrs_to_bytes_terminates. (* ADRS: converting to bytes always terminates *)
  call absorb_N_ll.                   (* SHAKE: absorbing N bytes always terminates *)
  call init_ll.                       (* SHAKE: initialisation always terminates *)
  by auto.                            (* only simple assignments remain *)
qed.

(* (SHAKE) Termination: __F always terminates. *)
lemma F_terminates : islossless M.__F.
proof.
  proc.              (* replace M.__F by its body *)
  wp.                (* remove the trailing simple assignment *)
  call f_terminates. (* M.f always terminates *)
  by auto.           (* only simple assignments remain *)
qed.

(* (SHAKE) Correctness: if __F terminates, its result is the one of the
   specification (partial correctness).

   Implementation: M.__F (Jasmin).
   Specification:  F (FIPS205_Hash). *)
lemma F_correct (_pk_seed : bytes) (_a : adrs) (_m1 : bytes) :
  hoare [ M.__F :
       to_list pkseed = _pk_seed
    /\ adrs_of adrs = _a
    /\ to_list out = _m1
    ==>
       to_list res = F R.p _pk_seed _a _m1 ].
proof.
  proc.                                                             (* replace the procedure by its body *)
  inline M.f.                                                       (* inline the hash function it wraps *)
  wp.                                                               (* the copies of the result *)
  ecall (squeeze_N_h out0 st 136).                                  (* HASH: squeeze n bytes from the final state *)
  ecall (absorb_N_h (_pk_seed ++ _a) out0 31 136).                  (* HASH: absorb M_1 with the trail byte: the full absorb *)
  ecall (absorb_32_h _pk_seed adrs_bytes 0 136).                    (* HASH: absorb the ADRS bytes after PK.seed *)
  ecall (Adrs.adrs_to_bytes_correct _a).                            (* ADRS: the ADRS bytes are the address ADRS *)
  ecall (absorb_N_h [] pkseed0 0 136).                              (* HASH: absorb PK.seed into the zero state *)
  ecall (state_init_avx2_h 136).                                    (* HASH: the zero state, nothing absorbed *)
  auto.                                                             (* the argument copies before it *)
  have hn := spx_n_bounds.                                          (* 16 <= n <= 32 *)
  move=> &hr [#] hpk ha hm st0 hst0.                                (* the inputs, and the zero state st0 *)
  split.                                                            (* absorb PK.seed: its precondition ... *)
  - done.                                                           (* ... the zero state has absorbed [] *)
  - move=> _ st1 [hst1 _].                                          (* st1: PK.seed absorbed *)
    split.                                                          (* ADRS to bytes: its precondition ... *)
    - done.                                                         (* ... the input address *)
    - move=> _ ab hab.                                              (* ab: the 32 bytes of ADRS *)
      have hsza : size _a = 32.                                     (* ADRS has 32 bytes *)
      - by rewrite -hab Array32.size_to_list.
      have hszp : size _pk_seed = spx_n.                            (* PK.seed has n bytes *)
      - by rewrite -hpk Array_spx_n.size_to_list.
      split.                                                        (* absorb ADRS: the offset is |PK.seed| mod 136 ... *)
      - by rewrite hszp modz_small 1:/# -hpk.                       (* ... = n, as n < 136 *)
      - move=> _ st2 [hst2 _].                                      (* st2: PK.seed || ADRS absorbed *)
        split.                                                      (* absorb the message: the offset is |PK.seed || ADRS| mod 136 ... *)
        - by rewrite size_cat hszp hsza modz_small 1:/# -hab.       (* ... = n + 32, as n + 32 < 136 *)
        - move=> _ stl hstl.                                        (* the whole input absorbed, padded, permuted *)
          split.                                                    (* squeeze: its precondition ... *)
          - by rewrite hstl stavx2INV_from_st25.                    (* ... the state is a well-formed AVX2 state *)
          - move=> _ sq ->.                                         (* the squeezed output *)
            rewrite hstl stavx2_from_st25K hm Array_spx_n.of_listK. (* SQUEEZE1600 of ABSORB1600 of the input ... *)
            - by rewrite size_SQUEEZE1600.                          (* ... a list of exactly n bytes *)
            - by rewrite /F p_shake /= -/spx_n shake256_sponge.     (* which is F: SHAKE256 of the input, n bytes *)
qed.

(* (SHAKE) Completeness: __F always terminates, with the result of the
   specification (total correctness: F_terminates and F_correct together). *)
lemma F_complete (_pk_seed : bytes) (_a : adrs) (_m1 : bytes) :
  phoare [ M.__F :
       to_list pkseed = _pk_seed
    /\ adrs_of adrs = _a
    /\ to_list out = _m1
    ==>
       to_list res = F R.p _pk_seed _a _m1 ] = 1%r.
proof.
  by conseq F_terminates (F_correct _pk_seed _a _m1).
qed.

(* ------------------------------------------------------------------ *)
(* Section 10 / 11.2: H(PK.seed, ADRS, M_2), the 2n-to-n tree hash of XMSS
   (Algorithms 9 and 11) and FORS (Algorithms 15 and 17): M_2 = in1 || in2. *)

(* (SHAKE) Termination: M.h always terminates. *)
lemma h_terminates : islossless M.h.
proof.
  proc.                               (* replace M.h by its body *)
  call squeeze_N_ll.                  (* SHAKE: squeezing always terminates *)
  call absorb_N_ll.                   (* SHAKE: absorbing N bytes always terminates *)
  call absorb_N_ll.                   (* SHAKE: absorbing N bytes always terminates *)
  call absorb_32_ll.                  (* SHAKE: absorbing 32 bytes always terminates *)
  call Adrs.adrs_to_bytes_terminates. (* ADRS: converting to bytes always terminates *)
  call absorb_N_ll.                   (* SHAKE: absorbing N bytes always terminates *)
  call init_ll.                       (* SHAKE: initialisation always terminates *)
  by auto.                            (* only simple assignments remain *)
qed.

(* (SHAKE) Termination: __H always terminates. *)
lemma H_terminates : islossless M.__H.
proof.
  proc.              (* replace M.__H by its body *)
  wp.                (* remove the trailing simple assignment *)
  call h_terminates. (* M.h always terminates *)
  by auto.           (* only simple assignments remain *)
qed.

(* (SHAKE) Correctness: if __H terminates, its result is the one of the
   specification (partial correctness).

   Implementation: M.__H (Jasmin).
   Specification:  H (FIPS205_Hash). *)
lemma H_correct (_pk_seed : bytes) (_a : adrs) (_m1 _m2 : bytes) :
  hoare [ M.__H :
       to_list pkseed = _pk_seed
    /\ adrs_of adrs = _a
    /\ to_list in1 = _m1
    /\ to_list in2 = _m2
    ==>
       to_list res = H R.p _pk_seed _a (_m1 ++ _m2) ].
proof.
  proc.                                                                 (* replace the procedure by its body *)
  inline M.h.                                                           (* inline the hash function it wraps *)
  wp.                                                                   (* the copies of the result *)
  ecall (squeeze_N_h out0 st 136).                                      (* HASH: squeeze n bytes from the final state *)
  ecall (absorb_N_h (_pk_seed ++ _a ++ _m1) in20 31 136).               (* HASH: absorb the second half of M_2 with the trail byte *)
  ecall (absorb_N_h (_pk_seed ++ _a) in10 0 136).                       (* HASH: absorb the first half after PK.seed || ADRS *)
  ecall (absorb_32_h _pk_seed adrs_bytes 0 136).                        (* HASH: absorb the ADRS bytes after PK.seed *)
  ecall (Adrs.adrs_to_bytes_correct _a).                                (* ADRS: the ADRS bytes are the address ADRS *)
  ecall (absorb_N_h [] pkseed0 0 136).                                  (* HASH: absorb PK.seed into the zero state *)
  ecall (state_init_avx2_h 136).                                        (* HASH: the zero state, nothing absorbed *)
  auto.                                                                 (* the argument copies before it *)
  have hn := spx_n_bounds.                                              (* 16 <= n <= 32 *)
  move=> &hr [#] hpk ha hm1 hm2 st0 hst0.                               (* the inputs, and the zero state st0 *)
  split.                                                                (* absorb PK.seed: its precondition ... *)
  - done.                                                               (* ... the zero state has absorbed [] *)
  - move=> _ st1 [hst1 _].                                              (* st1: PK.seed absorbed *)
    split.                                                              (* ADRS to bytes: its precondition ... *)
    - done.                                                             (* ... the input address *)
    - move=> _ ab hab.                                                  (* ab: the 32 bytes of ADRS *)
      have hsza : size _a = 32.                                         (* ADRS has 32 bytes *)
      - by rewrite -hab Array32.size_to_list.
      have hszp : size _pk_seed = spx_n.                                (* PK.seed has n bytes *)
      - by rewrite -hpk Array_spx_n.size_to_list.
      have hsz1 : size _m1 = spx_n.                                     (* the first half has n bytes *)
      - by rewrite -hm1 Array_spx_n.size_to_list.
      split.                                                            (* absorb ADRS: the offset is |PK.seed| mod 136 ... *)
      - by rewrite hszp modz_small 1:/# -hpk.                           (* ... = n, as n < 136 *)
      - move=> _ st2 [hst2 _].                                          (* st2: PK.seed || ADRS absorbed *)
        split.                                                          (* absorb the message: the offset is |PK.seed || ADRS| mod 136 ... *)
        - by rewrite size_cat hszp hsza modz_small 1:/# -hab.           (* ... = n + 32, as n + 32 < 136 *)
        - move=> _ st3 [hst3 _].                                        (* st3: PK.seed || ADRS || first half absorbed *)
          have hoff : size (_pk_seed ++ _a ++ _m1) %% 136 = 2 * spx_n + 32. (* that length mod 136 is 2n + 32 ... *)
          - by rewrite !size_cat hszp hsza hsz1 modz_small /#.          (* ... as 2n + 32 < 136 *)
          split.                                                        (* absorb the second half: the offset is that length mod 136 *)
          - by rewrite hoff -hm1.
          - move=> _ stl hstl.                                          (* the whole input absorbed, padded, permuted *)
            split.                                                      (* squeeze: its precondition ... *)
            - by rewrite hstl stavx2INV_from_st25.                      (* ... the state is a well-formed AVX2 state *)
            - move=> _ sq ->.                                           (* the squeezed output *)
              rewrite hstl stavx2_from_st25K hm2 Array_spx_n.of_listK.  (* SQUEEZE1600 of ABSORB1600 of the input ... *)
              - by rewrite size_SQUEEZE1600.                            (* ... a list of exactly n bytes *)
              - by rewrite /H p_shake /= -/spx_n shake256_sponge !catA. (* which is H: SHAKE256 of the input, n bytes *)
qed.

(* (SHAKE) Completeness: __H always terminates, with the result of the
   specification (total correctness: H_terminates and H_correct together). *)
lemma H_complete (_pk_seed : bytes) (_a : adrs) (_m1 _m2 : bytes) :
  phoare [ M.__H :
       to_list pkseed = _pk_seed
    /\ adrs_of adrs = _a
    /\ to_list in1 = _m1
    /\ to_list in2 = _m2
    ==>
       to_list res = H R.p _pk_seed _a (_m1 ++ _m2) ] = 1%r.
proof.
  by conseq H_terminates (H_correct _pk_seed _a _m1 _m2).
qed.

(* ------------------------------------------------------------------ *)
(* Section 10 / 11.2: T_l(PK.seed, ADRS, M_l) for l = len: the compression
   of the len WOTS+ chain ends into the WOTS+ public key (Algorithms 6 and
   8). *)

(* (SHAKE) Termination: M.t_len always terminates. *)
lemma t_len_terminates : islossless M.t_len.
proof.
  proc.                               (* replace M.t_len by its body *)
  call squeeze_N_ll.                  (* SHAKE: squeezing always terminates *)
  call absorb_LENN_ll.                (* SHAKE: absorbing LEN*N bytes always terminates *)
  call absorb_32_ll.                  (* SHAKE: absorbing 32 bytes always terminates *)
  call Adrs.adrs_to_bytes_terminates. (* ADRS: converting to bytes always terminates *)
  call absorb_N_ll.                   (* SHAKE: absorbing N bytes always terminates *)
  call init_ll.                       (* SHAKE: initialisation always terminates *)
  by auto.                            (* only simple assignments remain *)
qed.

(* (SHAKE) Termination: __T_len always terminates. *)
lemma T_len_terminates : islossless M.__T_len.
proof.
  proc.                  (* replace M.__T_len by its body *)
  wp.                    (* remove the trailing simple assignment *)
  call t_len_terminates. (* M.t_len always terminates *)
  by auto.               (* only simple assignments remain *)
qed.

(* (SHAKE) Correctness: if __T_len terminates, its result is the one of the
   specification (partial correctness).

   Implementation: M.__T_len (Jasmin).
   Specification:  T_l (FIPS205_Hash). *)
lemma T_len_correct (_pk_seed : bytes) (_a : adrs) (_ml : bytes) :
  hoare [ M.__T_len :
       to_list pkseed = _pk_seed
    /\ adrs_of adrs = _a
    /\ to_list chains = _ml
    ==>
       to_list res = T_l R.p _pk_seed _a _ml ].
proof.
  proc.                                                             (* replace the procedure by its body *)
  inline M.t_len.                                                   (* inline the hash function it wraps *)
  wp.                                                               (* the copies of the result *)
  ecall (squeeze_N_h out0 st 136).                                  (* HASH: squeeze n bytes from the final state *)
  ecall (absorb_LENN_h (_pk_seed ++ _a) chains0 31 136).            (* HASH: absorb the len chain ends with the trail byte *)
  ecall (absorb_32_h _pk_seed adrs_bytes 0 136).                    (* HASH: absorb the ADRS bytes after PK.seed *)
  ecall (Adrs.adrs_to_bytes_correct _a).                            (* ADRS: the ADRS bytes are the address ADRS *)
  ecall (absorb_N_h [] pkseed0 0 136).                              (* HASH: absorb PK.seed into the zero state *)
  ecall (state_init_avx2_h 136).                                    (* HASH: the zero state, nothing absorbed *)
  auto.                                                             (* the argument copies before it *)
  have hn := spx_n_bounds.                                          (* 16 <= n <= 32 *)
  move=> &hr [#] hpk ha hm st0 hst0.                                (* the inputs, and the zero state st0 *)
  split.                                                            (* absorb PK.seed: its precondition ... *)
  - done.                                                           (* ... the zero state has absorbed [] *)
  - move=> _ st1 [hst1 _].                                          (* st1: PK.seed absorbed *)
    split.                                                          (* ADRS to bytes: its precondition ... *)
    - done.                                                         (* ... the input address *)
    - move=> _ ab hab.                                              (* ab: the 32 bytes of ADRS *)
      have hsza : size _a = 32.                                     (* ADRS has 32 bytes *)
      - by rewrite -hab Array32.size_to_list.
      have hszp : size _pk_seed = spx_n.                            (* PK.seed has n bytes *)
      - by rewrite -hpk Array_spx_n.size_to_list.
      split.                                                        (* absorb ADRS: the offset is |PK.seed| mod 136 ... *)
      - by rewrite hszp modz_small 1:/# -hpk.                       (* ... = n, as n < 136 *)
      - move=> _ st2 [hst2 _].                                      (* st2: PK.seed || ADRS absorbed *)
        split.                                                      (* absorb the message: the offset is |PK.seed || ADRS| mod 136 ... *)
        - by rewrite size_cat hszp hsza modz_small 1:/# -hab.       (* ... = n + 32, as n + 32 < 136 *)
        - move=> _ stl hstl.                                        (* the whole input absorbed, padded, permuted *)
          split.                                                    (* squeeze: its precondition ... *)
          - by rewrite hstl stavx2INV_from_st25.                    (* ... the state is a well-formed AVX2 state *)
          - move=> _ sq ->.                                         (* the squeezed output *)
            rewrite hstl stavx2_from_st25K hm Array_spx_n.of_listK. (* SQUEEZE1600 of ABSORB1600 of the input ... *)
            - by rewrite size_SQUEEZE1600.                          (* ... a list of exactly n bytes *)
            - by rewrite /T_l p_shake /= -/spx_n shake256_sponge.   (* which is T_l: SHAKE256 of the input, n bytes *)
qed.

(* (SHAKE) Completeness: __T_len always terminates, with the result of the
   specification (total correctness: T_len_terminates and T_len_correct
   together). *)
lemma T_len_complete (_pk_seed : bytes) (_a : adrs) (_ml : bytes) :
  phoare [ M.__T_len :
       to_list pkseed = _pk_seed
    /\ adrs_of adrs = _a
    /\ to_list chains = _ml
    ==>
       to_list res = T_l R.p _pk_seed _a _ml ] = 1%r.
proof.
  by conseq T_len_terminates (T_len_correct _pk_seed _a _ml).
qed.

(* ------------------------------------------------------------------ *)
(* Section 10 / 11.2: T_l(PK.seed, ADRS, M_l) for l = k: the compression of
   the k FORS roots into the FORS public key (Algorithm 17, line 24). *)

(* (SHAKE) Termination: M.t_k always terminates. *)
lemma t_k_terminates : islossless M.t_k.
proof.
  proc.                               (* replace M.t_k by its body *)
  call squeeze_N_ll.                  (* SHAKE: squeezing always terminates *)
  call absorb_KN_ll.                  (* SHAKE: absorbing K*N bytes always terminates *)
  call absorb_32_ll.                  (* SHAKE: absorbing 32 bytes always terminates *)
  call Adrs.adrs_to_bytes_terminates. (* ADRS: converting to bytes always terminates *)
  call absorb_N_ll.                   (* SHAKE: absorbing N bytes always terminates *)
  call init_ll.                       (* SHAKE: initialisation always terminates *)
  by auto.                            (* only simple assignments remain *)
qed.

(* (SHAKE) Termination: __T_k always terminates. *)
lemma T_k_terminates : islossless M.__T_k.
proof.
  proc.                (* replace M.__T_k by its body *)
  wp.                  (* remove the trailing simple assignment *)
  call t_k_terminates. (* M.t_k always terminates *)
  by auto.             (* only simple assignments remain *)
qed.

(* (SHAKE) Correctness: if __T_k terminates, its result is the one of the
   specification (partial correctness).

   Implementation: M.__T_k (Jasmin).
   Specification:  T_l (FIPS205_Hash). *)
lemma T_k_correct (_pk_seed : bytes) (_a : adrs) (_ml : bytes) :
  hoare [ M.__T_k :
       to_list pkseed = _pk_seed
    /\ adrs_of adrs = _a
    /\ to_list roots = _ml
    ==>
       to_list res = T_l R.p _pk_seed _a _ml ].
proof.
  proc.                                                             (* replace the procedure by its body *)
  inline M.t_k.                                                     (* inline the hash function it wraps *)
  wp.                                                               (* the copies of the result *)
  ecall (squeeze_N_h out0 st 136).                                  (* HASH: squeeze n bytes from the final state *)
  ecall (absorb_KN_h (_pk_seed ++ _a) roots0 31 136).               (* HASH: absorb the k roots with the trail byte *)
  ecall (absorb_32_h _pk_seed adrs_bytes 0 136).                    (* HASH: absorb the ADRS bytes after PK.seed *)
  ecall (Adrs.adrs_to_bytes_correct _a).                            (* ADRS: the ADRS bytes are the address ADRS *)
  ecall (absorb_N_h [] pkseed0 0 136).                              (* HASH: absorb PK.seed into the zero state *)
  ecall (state_init_avx2_h 136).                                    (* HASH: the zero state, nothing absorbed *)
  auto.                                                             (* the argument copies before it *)
  have hn := spx_n_bounds.                                          (* 16 <= n <= 32 *)
  move=> &hr [#] hpk ha hm st0 hst0.                                (* the inputs, and the zero state st0 *)
  split.                                                            (* absorb PK.seed: its precondition ... *)
  - done.                                                           (* ... the zero state has absorbed [] *)
  - move=> _ st1 [hst1 _].                                          (* st1: PK.seed absorbed *)
    split.                                                          (* ADRS to bytes: its precondition ... *)
    - done.                                                         (* ... the input address *)
    - move=> _ ab hab.                                              (* ab: the 32 bytes of ADRS *)
      have hsza : size _a = 32.                                     (* ADRS has 32 bytes *)
      - by rewrite -hab Array32.size_to_list.
      have hszp : size _pk_seed = spx_n.                            (* PK.seed has n bytes *)
      - by rewrite -hpk Array_spx_n.size_to_list.
      split.                                                        (* absorb ADRS: the offset is |PK.seed| mod 136 ... *)
      - by rewrite hszp modz_small 1:/# -hpk.                       (* ... = n, as n < 136 *)
      - move=> _ st2 [hst2 _].                                      (* st2: PK.seed || ADRS absorbed *)
        split.                                                      (* absorb the message: the offset is |PK.seed || ADRS| mod 136 ... *)
        - by rewrite size_cat hszp hsza modz_small 1:/# -hab.       (* ... = n + 32, as n + 32 < 136 *)
        - move=> _ stl hstl.                                        (* the whole input absorbed, padded, permuted *)
          split.                                                    (* squeeze: its precondition ... *)
          - by rewrite hstl stavx2INV_from_st25.                    (* ... the state is a well-formed AVX2 state *)
          - move=> _ sq ->.                                         (* the squeezed output *)
            rewrite hstl stavx2_from_st25K hm Array_spx_n.of_listK. (* SQUEEZE1600 of ABSORB1600 of the input ... *)
            - by rewrite size_SQUEEZE1600.                          (* ... a list of exactly n bytes *)
            - by rewrite /T_l p_shake /= -/spx_n shake256_sponge.   (* which is T_l: SHAKE256 of the input, n bytes *)
qed.

(* (SHAKE) Completeness: __T_k always terminates, with the result of the
   specification (total correctness: T_k_terminates and T_k_correct
   together). *)
lemma T_k_complete (_pk_seed : bytes) (_a : adrs) (_ml : bytes) :
  phoare [ M.__T_k :
       to_list pkseed = _pk_seed
    /\ adrs_of adrs = _a
    /\ to_list roots = _ml
    ==>
       to_list res = T_l R.p _pk_seed _a _ml ] = 1%r.
proof.
  by conseq T_k_terminates (T_k_correct _pk_seed _a _ml).
qed.

(* ------------------------------------------------------------------ *)
(* The parallel hashes of FORS: thash_x4 computes F (on n bytes) or H (on
   2n bytes) on four lanes at once, in a 4-way Keccak state. No
   specification function of their own: they are four F's or H's. *)

(* M's 4-way Keccak-f[1600] permutation is fips202's _keccakf1600_avx2x4. *)
equiv keccakf1600_avx2x4_eq :
  M._keccakf1600_avx2x4 ~ Keccak1600_Jazz.M._keccakf1600_avx2x4 : ={arg} ==> ={res}.
proof.
  proc.   (* replace both procedures by their bodies *)
  by sim. (* the two bodies are the same code *)
qed.

(* M's 4-way Keccak-f[1600] permutation always terminates. *)
lemma keccakf1600_avx2x4_ll : islossless M._keccakf1600_avx2x4.
proof.
  conseq keccakf1600_avx2x4_eq Keccakf1600_avx2x4.keccakf1600_avx2x4_ll => //. (* lossless as fips202's _keccakf1600_avx2x4, through the equivalence *)
  move=> &1 _ /=.   (* introduce M's memory &1, drop the true precondition *)
  by exists arg{1}. (* run fips202's _keccakf1600_avx2x4 on M's argument arg{1} *)
qed.

(* (SHAKE) Termination: thash_x4 on n bytes per lane always terminates. *)
lemma thash_x4_n_inner_terminates : islossless M.thash_x4_n____thash_x4.
proof.
  proc. (* replace M.thash_x4_n____thash_x4 by its body *)

  while (true) (4 - l). (* loop over the four output lanes *)

  (* while: code in the lane loop *)
  - move=> z.
    wp.

    while (true) (inc - k). (* loop over the 64-bit words of one lane *)

    (* while: code in the word loop *)
    - move=> z0. auto.
      move=> &hr [_ <-]. exact lt_incr. (* k grows by one, so the variant shrinks *)

    (* while: code before the word loop *)
    - auto. move=> &hr [_ <-] /= k0. split.
      - exact lt_stop.           (* the word loop stops once its variant is <= 0 *)
      - move=> _. exact lt_incr. (* l grows by one, so the lane variant shrinks *)

  (* while: code before the lane loop *)
  - wp. call keccakf1600_avx2x4_ll. (* SHAKE: the 4-way permutation always terminates *)

    while (true) (25 - k). (* loop over the remaining words of the state, up to word 25 *)

    (* while: code in the padding loop *)
    - move=> z. auto.
      move=> &hr [_ <-]. rewrite if_same. (* both branches of the padding check ... *)
      exact lt_incr.                      (* ... add one to k, so the variant shrinks *)

    (* while: code before the padding loop *)
    - wp.

      while (true) (inc - k). (* loop over the 64-bit words of the four n-byte inputs *)

      (* while: code in the input loop *)
      - move=> z. auto.
        move=> &hr [_ <-]. exact lt_incr. (* k grows by one, so the variant shrinks *)

      (* while: code before the input loop *)
      - wp.

        while (true) (inc - k). (* loop over the 64-bit words of PK.seed *)

        (* while: code in the PK.seed loop *)
        - move=> z. auto.
          move=> &hr [_ <-]. exact lt_incr. (* k grows by one, so the variant shrinks *)

        (* while: code before the PK.seed loop *)
        - auto. move=> _ _ /= k0. split.
          - exact lt_stop.                  (* the PK.seed loop stops once its variant is <= 0 *)
          - move=> _ k1. split.
            - exact lt_stop.                (* the input loop stops once its variant is <= 0 *)
            - move=> _ k2. split.
              - exact lt_stop.              (* the padding loop stops once its variant is <= 0 *)
              - move=> _ l0. exact lt_stop. (* the lane loop stops once its variant is <= 0 *)
qed.

(* (SHAKE) Termination: __thash_x4 on n bytes per lane always terminates. *)
lemma thash_x4_n_terminates : islossless M.thash_x4_n__thash_x4.
proof.
  proc.                                (* replace M.thash_x4_n__thash_x4 by its body *)
  by call thash_x4_n_inner_terminates. (* SHAKE: thash_x4 on n bytes always terminates *)
qed.

(* (SHAKE) Termination: __thash_x4 on n bytes per lane, in place, always
   terminates. *)
lemma thash_x4_n_io_terminates : islossless M.thash_x4_n__thash_x4_io.
proof.
  proc.                                (* replace M.thash_x4_n__thash_x4_io by its body *)
  wp.                                  (* remove the trailing copy of the result *)
  by call thash_x4_n_inner_terminates. (* SHAKE: thash_x4 on n bytes always terminates *)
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
  move=> &1 ->. (* run on the same argument *)
  by exists _a.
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
  - rewrite /lane nth_mkseq 1:/#.                             (* M_l: byte j - n - 32 of lane l *)
    rewrite (_ : !(j < spx_n)) 1:/# /=.                       (* not in PK.seed *)
    congr.                                                    (* the same index *)
    by ring.
qed.

(* The words of the state the code builds, lane by lane, against the words
   of the absorb (absorb_word). Words 0 .. n/8 - 1: PK.seed, broadcast ... *)
lemma x4_pkseed (pk : W8.t Array_spx_n.t) a w67 x i l :
  0 <= i < spx_n %/ 8 => 0 <= l < 4 =>
  VPBROADCAST_4u64 (WArray_spx_n.get64_direct (WArray_spx_n.init8 (fun j => pk.[j])) (8 * i)) \bits64 l
  = (ABSORB1600 (W8.of_int 31) 136 (x4_in (to_list pk) a w67 x l)).[i].
proof.
  move=> hi hl.                                                       (* a PK.seed word; a lane *)
  have hn := spx_n_cases.                                             (* n is 16, 24 or 32 *)
  have hps : size (to_list pk) = spx_n.                               (* PK.seed has n bytes *)
  - by rewrite Array_spx_n.size_to_list.
  rewrite Keccak1600_avx2x4.VPBROADCAST_4u64_bits64 1://.             (* every lane holds the loaded word *)
  apply eq_sym.                                                       (* the absorb word ... *)
  apply absorb_word.                                                  (* ... bytewise *)
  - rewrite size_x4_in //.                                            (* the input is short *)
    by smt().
  - smt().                                                            (* a state word *)
  - move=> b hb.                                                      (* byte b *)
    rewrite size_x4_in // (_ : 8 * i + b < 2 * spx_n + 32) 1:/# /=.   (* an input byte *)
    rewrite nth_x4_in // 1:/# (_ : 8 * i + b < spx_n) 1:/# /=.        (* of PK.seed *)
    rewrite nth_spx_n 1:/#.                                           (* byte 8 i + b of pk *)
    rewrite /get64_direct W8u8.pack8bE 1:// W8u8.Pack.initiE 1:// /=. (* byte b of the load *)
    by rewrite WArray_spx_n.initiE 1:/#.                              (* is byte 8 i + b of pk *)
qed.

(* ... words n/8 .. n/8 + 2: ADRS words 0 .. 5, byte-swapped and broadcast ... *)
lemma x4_adrs ps (a w67 : W32.t Array8.t) x j l :
  size ps = spx_n => 0 <= j < 3 => 0 <= l < 4 =>
  VPBROADCAST_4u64 (VPSHUFB_256 (WArray32.get256_direct (WArray32.init32 (fun i => a.[i])) 0)
    (W256.of_int 5450820224535587589046646557282624883716316803370763927244989279700374323715) \bits64 j) \bits64 l
  = (ABSORB1600 (W8.of_int 31) 136 (x4_in ps a w67 x l)).[spx_n %/ 8 + j].
proof.
  move=> hps hj hl.                                              (* PK.seed has n bytes; an ADRS qword; a lane *)
  have hn := spx_n_cases.                                        (* n is 16, 24 or 32 *)
  rewrite Keccak1600_avx2x4.VPBROADCAST_4u64_bits64 1://.        (* every lane holds qword j *)
  apply eq_sym.                                                  (* the absorb word ... *)
  apply absorb_word.                                             (* ... bytewise *)
  - rewrite size_x4_in //.                                       (* the input is short *)
    by smt().
  - smt().                                                       (* a state word *)
  - move=> b hb.                                                 (* byte b *)
    rewrite size_x4_in // (_ : 8 * (spx_n %/ 8 + j) + b < 2 * spx_n + 32) 1:/# /=. (* an input byte *)
    rewrite nth_x4_in // 1:/# (_ : !(8 * (spx_n %/ 8 + j) + b < spx_n)) 1:/#
            (_ : 8 * (spx_n %/ 8 + j) + b < spx_n + 32) 1:/# /=. (* of ADRS_l *)
    rewrite bits64_bits8_256 1,2:/# vpshufb_bswap32_bits8 1:/# AdrsProps.get256_adrs_bits8 1:/#. (* the swapped byte of the load *)
    have -> : (8 * (spx_n %/ 8 + j) + b - spx_n) = 8 * j + b.    (* ADRS byte 8 j + b *)
    - by smt().
    rewrite /lane_adrs !Array8.get_setE 1,2:/# (_ : (8 * j + b) %/ 4 <> 7) 1:/#
            (_ : (8 * j + b) %/ 4 <> 6) 1:/# /=.                 (* words 0 .. 5 are those of ADRS *)
    congr.                                                       (* the same byte *)
    - by smt().                                                  (* the same word *)
    - by smt().                                                  (* the same byte of it *)
qed.

(* ... word n/8 + 3: ADRS words 6 and 7 of lane l, from w67 ... *)
lemma x4_w67 ps (a w67 : W32.t Array8.t) x l :
  size ps = spx_n => 0 <= l < 4 =>
  VPSHUFB_256 (WArray32.get256_direct (WArray32.init32 (fun i => w67.[i])) 0)
    (W256.of_int 5450820224535587589046646557282624883716316803370763927244989279700374323715) \bits64 l
  = (ABSORB1600 (W8.of_int 31) 136 (x4_in ps a w67 x l)).[spx_n %/ 8 + 3].
proof.
  move=> hps hl.                                                 (* PK.seed has n bytes; a lane *)
  have hn := spx_n_cases.                                        (* n is 16, 24 or 32 *)
  apply eq_sym.                                                  (* the absorb word ... *)
  apply absorb_word.                                             (* ... bytewise *)
  - rewrite size_x4_in //.                                       (* the input is short *)
    by smt().
  - smt().                                                       (* a state word *)
  - move=> b hb.                                                 (* byte b *)
    rewrite size_x4_in // (_ : 8 * (spx_n %/ 8 + 3) + b < 2 * spx_n + 32) 1:/# /=. (* an input byte *)
    rewrite nth_x4_in // 1:/# (_ : !(8 * (spx_n %/ 8 + 3) + b < spx_n)) 1:/#
            (_ : 8 * (spx_n %/ 8 + 3) + b < spx_n + 32) 1:/# /=. (* of ADRS_l *)
    rewrite bits64_bits8_256 1,2:/# vpshufb_bswap32_bits8 1:/# AdrsProps.get256_adrs_bits8 1:/#. (* the swapped byte of the load *)
    have -> : (8 * (spx_n %/ 8 + 3) + b - spx_n) = 24 + b.       (* ADRS byte 24 + b *)
    - by smt().
    rewrite /lane_adrs !Array8.get_setE 1,2:/#.                  (* words 6 and 7 of ADRS_l *)
    case: (b < 4) => hb4.                                        (* word 6 or word 7 *)
    - rewrite (_ : (24 + b) %/ 4 = 6) 1:/# /=.                   (* word 6: w67.[2 l] *)
      congr.                                                     (* the same byte *)
      - by smt().                                                (* the same word *)
      - by smt().                                                (* the same byte of it *)
    - rewrite (_ : (24 + b) %/ 4 = 7) 1:/# /=.                   (* word 7: w67.[2 l + 1] *)
      congr.                                                     (* the same byte *)
      - by smt().                                                (* the same word *)
      - by smt().                                                (* the same byte of it *)
qed.

(* ... words n/8 + 4 + k: word k of each lane's input ... *)
lemma x4_msg ps (a w67 : W32.t Array8.t) (x : W8.t Array_sk_bytes.t) k l :
  size ps = spx_n => 0 <= k < spx_n %/ 8 => 0 <= l < 4 =>
  WArray_sk_bytes.get64_direct (WArray_sk_bytes.init8 (fun i => x.[i])) (l * spx_n + 8 * k)
  = (ABSORB1600 (W8.of_int 31) 136 (x4_in ps a w67 x l)).[spx_n %/ 8 + 4 + k].
proof.
  move=> hps hk hl.                                                     (* PK.seed has n bytes; a message word; a lane *)
  have hn := spx_n_cases.                                               (* n is 16, 24 or 32 *)
  apply eq_sym.                                                         (* the absorb word ... *)
  apply absorb_word.                                                    (* ... bytewise *)
  - rewrite size_x4_in //.                                              (* the input is short *)
    by smt().
  - smt().                                                              (* a state word *)
  - move=> b hb.                                                        (* byte b *)
    rewrite size_x4_in // (_ : 8 * (spx_n %/ 8 + 4 + k) + b < 2 * spx_n + 32) 1:/# /=. (* an input byte *)
    rewrite nth_x4_in // 1:/# (_ : !(8 * (spx_n %/ 8 + 4 + k) + b < spx_n)) 1:/#
            (_ : !(8 * (spx_n %/ 8 + 4 + k) + b < spx_n + 32)) 1:/# /=. (* of M_l *)
    rewrite /get64_direct W8u8.pack8bE 1:// W8u8.Pack.initiE 1:// /=.   (* byte b of the load *)
    rewrite WArray_sk_bytes.initiE 1:/# /=.                             (* a byte of x *)
    congr.                                                              (* the same index *)
    by smt().
qed.

(* ... word (2 n + 32)/8: THASH_X4_PAD_1F, the trail byte right after the
   input ... *)
lemma x4_pad1F ps (a w67 : W32.t Array8.t) x l :
  size ps = spx_n => 0 <= l < 4 =>
  W256.of_int 194590153796987103689458225493986751267109480675054880555039 \bits64 l
  = (ABSORB1600 (W8.of_int 31) 136 (x4_in ps a w67 x l)).[(spx_n + 32 + spx_n) %/ 8].
proof.
  move=> hps hl.                                                        (* PK.seed has n bytes; a lane *)
  have hn := spx_n_cases.                                               (* n is 16, 24 or 32 *)
  apply eq_sym.                                                         (* the absorb word ... *)
  apply absorb_word.                                                    (* ... bytewise *)
  - rewrite size_x4_in //.                                              (* the input is short *)
    by smt().
  - smt().                                                              (* a state word *)
  - move=> b hb.                                                        (* byte b *)
    rewrite size_x4_in // bits64_bits8_256 1,2:// pad1F_bits8 1:/#.     (* the byte of the constant *)
    rewrite (_ : !(8 * ((spx_n + 32 + spx_n) %/ 8) + b < 2 * spx_n + 32)) 1:/# /=. (* past the input *)
    rewrite (_ : (8 * l + b) %% 8 = b) 1:/#.                            (* byte b of the lane *)
    case: (b = 0) => [-> /=|hb0].                                       (* the trail byte or not *)
    - smt().                                                            (* 0x1F right after the input *)
    - rewrite (_ : 8 * ((spx_n + 32 + spx_n) %/ 8) + b <> 2 * spx_n + 32) 1:/# /=. (* not the trail byte *)
      rewrite (_ : 8 * ((spx_n + 32 + spx_n) %/ 8) + b <> 135) 1:/# /=. (* nor the rate byte: zero *)
      by [].                                                            (* both are zero *)
qed.

(* ... word 16: THASH_X4_PAD_80, the rate bit in byte 135 ... *)
lemma x4_pad80 ps (a w67 : W32.t Array8.t) x l :
  size ps = spx_n => 0 <= l < 4 =>
  W256.of_int (-57896044618658097708646941636650613544546956437755979579936703605971808681984) \bits64 l
  = (ABSORB1600 (W8.of_int 31) 136 (x4_in ps a w67 x l)).[136 %/ 8 - 1].
proof.
  move=> hps hl.                                                       (* PK.seed has n bytes; a lane *)
  have hn := spx_n_cases.                                              (* n is 16, 24 or 32 *)
  apply eq_sym.                                                        (* the absorb word ... *)
  apply absorb_word.                                                   (* ... bytewise *)
  - rewrite size_x4_in //.                                             (* the input is short *)
    by smt().
  - done.                                                              (* a state word *)
  - move=> b hb.                                                       (* byte b *)
    rewrite size_x4_in // bits64_bits8_256 1,2:// pad80_bits8 1:/# /=. (* the byte of the constant *)
    rewrite (_ : !(128 + b < 2 * spx_n + 32)) 1:/# (_ : 128 + b <> 2 * spx_n + 32) 1:/# /=. (* past the input and the trail byte *)
    rewrite (_ : (8 * l + b) %% 8 = b) 1:/#.                           (* byte b of the lane *)
    smt().                                                             (* 0x80 in byte 135, else zero *)
qed.

(* ... and the other words are zero. *)
lemma x4_zero ps (a w67 : W32.t Array8.t) x i l :
  size ps = spx_n => (spx_n + 32 + spx_n) %/ 8 < i < 25 => i <> 16 => 0 <= l < 4 =>
  W64.zero = (ABSORB1600 (W8.of_int 31) 136 (x4_in ps a w67 x l)).[i].
proof.
  move=> hps hi h16 hl.                  (* PK.seed has n bytes; a word past the trail byte, not 16; a lane *)
  have hn := spx_n_cases.                (* n is 16, 24 or 32 *)
  apply eq_sym.                          (* the absorb word ... *)
  apply absorb_word.                     (* ... bytewise *)
  - rewrite size_x4_in //.               (* the input is short *)
    by smt().
  - smt().                               (* a state word *)
  - move=> b hb.                         (* byte b *)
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

(* One word of the 4-lane squeeze loop of the thash_x4 procedures: word k
   of lane l of the permuted state st (lane l being S l) is stored at byte
   l n + 8 k of out. If the lanes before l and the first k words of lane l
   were already copied out, then so are they and word k after the store. *)
lemma squeeze_word (S : int -> W64.t Array25.t) (st : W256.t Array25.t) (out : W8.t Array_sk_bytes.t) (l k : int) :
  0 <= l < 4 => 0 <= k < spx_n %/ 8 =>
  (forall l, 0 <= l < 4 => Keccak1600_avx2x4.st4x_get st l = S l) =>
  (forall l' i, 0 <= l' < l => 0 <= i < spx_n => out.[l' * spx_n + i] = (S l').[i %/ 8] \bits8 (i %% 8)) =>
  (forall i, 0 <= i < 8 * k => out.[l * spx_n + i] = (S l).[i %/ 8] \bits8 (i %% 8)) =>
  let out' = Array_sk_bytes.init (WArray_sk_bytes.get8 (WArray_sk_bytes.set64_direct (WArray_sk_bytes.init8 (fun i => out.[i]))
               (l * spx_n + 8 * k) (WArray800.get64_direct (WArray800.init256 (fun i => st.[i])) (8 * (4 * k + l))))) in
     (forall l' i, 0 <= l' < l => 0 <= i < spx_n => out'.[l' * spx_n + i] = (S l').[i %/ 8] \bits8 (i %% 8))
  /\ (forall i, 0 <= i < 8 * (k + 1) => out'.[l * spx_n + i] = (S l).[i %/ 8] \bits8 (i %% 8)).
proof.
  move=> hl hk hst hprev hcur /=.                                     (* lane l, word k *)
  have hn := spx_n_cases.                                             (* n is 16, 24 or 32 *)
  have ht : WArray800.get64_direct (WArray800.init256 (fun i => st.[i])) (8 * (4 * k + l)) = (S l).[k]. (* the word read *)
  - rewrite (Keccak1600_avx2x4.get64_init256 st (4 * k + l)) 1:/#.    (* is lane l of word k *)
    rewrite (_ : (4 * k + l) %/ 4 = k) 1:/# (_ : (4 * k + l) %% 4 = l) 1:/#. (* of the state *)
    by rewrite -Keccak1600_avx2x4.st4x_getiE 1,2:/# hst.              (* word k of lane l *)
  rewrite ht.                                                         (* the stored word *)
  have hout : forall j, 0 <= j < 4 * spx_n =>
    (Array_sk_bytes.init (WArray_sk_bytes.get8 (WArray_sk_bytes.set64_direct (WArray_sk_bytes.init8 (fun i => out.[i])) (l * spx_n + 8 * k) (S l).[k]))).[j]
    = if l * spx_n + 8 * k <= j < l * spx_n + 8 * k + 8
      then (S l).[k] \bits8 (j - (l * spx_n + 8 * k))
      else out.[j].                                                   (* the store, bytewise *)
  - move=> j hj.                                                      (* byte j *)
    rewrite Array_sk_bytes.initiE 1:/# /= WArray_sk_bytes.get8_set64_directE 1:/#. (* of the store *)
    - rewrite /sk_bytes.                                              (* it fits in the buffer ... *)
      have : l = 0 \/ l = 1 \/ l = 2 \/ l = 3.                        (* ... for each lane *)
      - by smt().
      move=> [|[|[|]]] -> /= /#.                                      (* lane by lane *)
    - case: (l * spx_n + 8 * k <= j < l * spx_n + 8 * k + 8) => // _. (* outside the word ... *)
      by rewrite /get8 WArray_sk_bytes.initiE 1:/#.                   (* ... the old byte *)
  have hl4 : (l + 1) * spx_n <= 4 * spx_n.                            (* lane l fits *)
  - apply StdOrder.IntOrder.ler_wpmul2r => /#.
  have h0 : 0 <= l * spx_n.                                           (* lane l starts at 0 or later *)
  - apply StdOrder.IntOrder.mulr_ge0 => /#.
  split.                                                              (* the lanes before ... *)
  - move=> l' i hl' hi.                                               (* byte i of lane l' < l *)
    have hle : (l' + 1) * spx_n <= l * spx_n.                         (* lies before lane l *)
    - apply StdOrder.IntOrder.ler_wpmul2r => /#.
    have h0' : 0 <= l' * spx_n.                                       (* lane l' starts at 0 or later *)
    - apply StdOrder.IntOrder.mulr_ge0 => /#.
    rewrite hout 1:/#.                                                (* the store ... *)
    rewrite (_ : !(l * spx_n + 8 * k <= l' * spx_n + i < l * spx_n + 8 * k + 8)) 1:/# /=. (* ... misses it *)
    by rewrite hprev.                                                 (* as before *)
  - move=> i hi.                                                      (* byte i of lane l *)
    rewrite hout 1:/#.                                                (* the store *)
    case: (8 * k <= i) => hik.                                        (* the new word or an old one *)
    - rewrite (_ : l * spx_n + 8 * k <= l * spx_n + i < l * spx_n + 8 * k + 8) 1:/# /=. (* new: inside the store *)
      by rewrite (_ : i %/ 8 = k) 1:/# (_ : i %% 8 = l * spx_n + i - (l * spx_n + 8 * k)) 1:/#. (* byte i mod 8 of word k *)
    - rewrite (_ : !(l * spx_n + 8 * k <= l * spx_n + i < l * spx_n + 8 * k + 8)) 1:/# /=. (* old: outside the store *)
      by rewrite hcur 1:/#.                                           (* as before *)
qed.

(* (SHAKE) Correctness: if thash_x4 on n bytes per lane terminates, lane l
   of its result is F(PK.seed, ADRS_l, M_l), for each of the 4 lanes.

   Implementation: M.thash_x4_n____thash_x4 (Jasmin).
   Specification:  F (FIPS205_Hash). *)
lemma thash_x4_n_inner_correct (_ps : bytes) (_a _w : W32.t Array8.t) (_x : W8.t Array_sk_bytes.t) :
  hoare [ M.thash_x4_n____thash_x4 :
    to_list pkseed = _ps /\ adrs = _a /\ w67 = _w /\ in_0 = _x ==>
    forall l, 0 <= l < 4 => lane res l = F R.p _ps (adrs_of (lane_adrs _a _w l)) (lane _x l) ].
proof.
  proc.                                                                  (* replace the procedure by its body *)
  seq 23 : (forall l, 0 <= l < 4 =>
             Keccak1600_avx2x4.st4x_get st l = ABSORB1600 (W8.of_int 31) 136 (x4_in _ps _a _w _x l)). (* lane l of the built state is the absorb of its input *)
  - conseq (_ : _ ==> forall i, 0 <= i < 25 => x4_ok _ps _a _w _x st i). (* word by word *)
    - move=> &hr _ st' hst l hl.                                         (* lane l *)
      apply Array25.tP => i hi.                                          (* word i *)
      by rewrite Keccak1600_avx2x4.st4x_getiE 1,2:// hst.                (* is right *)

    - while (size _ps = spx_n /\ (spx_n + 32 + spx_n) %/ 8 + 1 <= k <= 25
             /\ v = W256.of_int 0
             /\ forall i, 0 <= i < k \/ i = 16 => x4_ok _ps _a _w _x st i). (* the zero words: words below k and 16 are right *)

      (* while: code in the zero word loop *)
      - wp.                                                        (* one word, written unless it is word 16 *)
        skip.                                                      (* nothing before it *)
        move=> &hr [#] hps hk0 hk1 hv hok hk.                      (* the invariant, k < 25 *)
        have hn := spx_n_cases.                                    (* n is 16, 24 or 32 *)
        case: (k{hr} <> 136 %/ 8 - 1) => hk16 /=.                  (* not word 16: written *)
        - rewrite hv /=.                                           (* with zero *)
          split.                                                   (* the bounds ... *)
          - by done.
          - split.                                                 (* ... of k *)
            - by smt().
            - move=> i hi.                                         (* a word below k + 1 *)
              case: (i = k{hr}) => [->|hik].                       (* the new word ... *)
              - apply x4_ok_setE.                                  (* ... is written ... *)
                - by smt().
                - move=> l hl.                                     (* ... in lane l ... *)
                  rewrite -(x4_zero _ps _a _w _x k{hr} l) 1..4:/#. (* ... with the zero word of the absorb *)
                  by rewrite zero256_bits64.                       (* zero *)
              - apply x4_ok_set.                                   (* an old word: kept *)
                - by done.                                         (* another word *)
                - by smt().                                        (* which was right *)
        - rewrite hv /=.                                           (* word 16: skipped *)
          split.                                                   (* the size of PK.seed *)
          - exact hps.
          - split.                                                 (* the bounds of k + 1 *)
            - by smt().
            - move=> i hi.                                         (* a word below k + 1 *)
              case: (i = k{hr}) => [->|hik].                       (* word 16 ... *)
              - smt().                                             (* ... was right *)
              - apply hok.                                         (* an old word *)
                by smt().

      (* while: code before the zero word loop *)
      - wp. (* the padding *)

        while (size _ps = spx_n /\ in_0 = _x /\ inc = spx_n %/ 8 /\ 0 <= k <= inc
               /\ forall i, 0 <= i < spx_n %/ 8 + 4 + k => x4_ok _ps _a _w _x st i). (* the message words: words below n/8 + 4 + k are right *)

        (* while: code in the message word loop *)
        - auto.                                                (* one word *)
          move=> &hr [#] hps -> -> hk0 hk1 hok hk /=.          (* the invariant, k < n/8 *)
          have hn := spx_n_cases.                              (* n is 16, 24 or 32 *)
          split.                                               (* the bounds ... *)
          - by done.
          - split.                                             (* ... of k *)
            - by smt().
            - move=> i hi.                                     (* a word below n/8 + 4 + k + 1 *)
              case: (i = spx_n %/ 8 + 4 + k{hr}) => [->|hik].  (* the new word ... *)
              - apply x4_ok_setE.                              (* ... is written ... *)
                - by smt().
                - move=> l hl.                                 (* ... in lane l ... *)
                  have [h0 [h1 [h2 h3]]] := u256_insert4
                    (WArray_sk_bytes.get64_direct (WArray_sk_bytes.init8 ("_.[_]" _x)) (8 * k{hr}))
                    (WArray_sk_bytes.get64_direct (WArray_sk_bytes.init8 ("_.[_]" _x)) (spx_n + 8 * k{hr}))
                    (WArray_sk_bytes.get64_direct (WArray_sk_bytes.init8 ("_.[_]" _x)) (2 * spx_n + 8 * k{hr}))
                    (WArray_sk_bytes.get64_direct (WArray_sk_bytes.init8 ("_.[_]" _x)) (3 * spx_n + 8 * k{hr})). (* ... with word k of lane l's input *)
                  have : l = 0 \/ l = 1 \/ l = 2 \/ l = 3.     (* lane by lane *)
                  - by smt().
                  move=> [|[|[|]]] ->.                         (* one goal per lane *)
                  - rewrite h0.                                (* lane 0 *)
                    have := x4_msg _ps _a _w _x k{hr} 0 _ _ _. (* word k of M_0 *)
                    - by done.
                    - by done.
                    - by done.
                    move=> <-.                                 (* is the loaded word *)
                    by rewrite (_ : 0 * spx_n + 8 * k{hr} = 8 * k{hr}) 1:/#. (* at 8 k *)
                  - rewrite h1.                                (* lane 1 *)
                    have := x4_msg _ps _a _w _x k{hr} 1 _ _ _. (* word k of M_1 *)
                    - by done.
                    - by done.
                    - by done.
                    by move=> <-.                              (* is the loaded word *)
                  - rewrite h2.                                (* lane 2 *)
                    have := x4_msg _ps _a _w _x k{hr} 2 _ _ _. (* word k of M_2 *)
                    - by done.
                    - by done.
                    - by done.
                    by move=> <-.                              (* is the loaded word *)
                  - rewrite h3.                                (* lane 3 *)
                    have := x4_msg _ps _a _w _x k{hr} 3 _ _ _. (* word k of M_3 *)
                    - by done.
                    - by done.
                    - by done.
                    by move=> <-.                              (* is the loaded word *)
              - apply x4_ok_set.                               (* an old word: kept *)
                - by done.                                     (* another word *)
                - by smt().                                    (* which was right *)

        (* while: code before the message word loop *)
        - wp. (* the ADRS words *)

          while (to_list pkseed = _ps /\ adrs = _a /\ w67 = _w /\ in_0 = _x /\ inc = spx_n %/ 8 /\ 0 <= k <= inc
                 /\ forall i, 0 <= i < k => x4_ok _ps _a _w _x st i). (* the PK.seed words: words below k are right *)

          (* while: code in the PK.seed word loop *)
          - auto.                                                      (* one word *)
            move=> &hr [#] hps -> -> -> -> hk0 hk1 hok hk /=.          (* the invariant, k < n/8 *)
            have hn := spx_n_cases.                                    (* n is 16, 24 or 32 *)
            split.                                                     (* the bounds ... *)
            - by done.
            - split.                                                   (* ... of k *)
              - by smt().
              - move=> i hi.                                           (* a word below k + 1 *)
                case: (i = k{hr}) => [->|hik].                         (* the new word ... *)
                - apply x4_ok_setE.                                    (* ... is written ... *)
                  - by smt().
                  - move=> l hl.                                       (* ... in lane l ... *)
                    have := x4_pkseed pkseed{hr} _a _w _x k{hr} l _ _. (* ... with word k of PK.seed *)
                    - by done.
                    - by done.
                    by rewrite hps => <-.                              (* the broadcast word *)
                - apply x4_ok_set.                                     (* an old word: kept *)
                  - by done.                                           (* another word *)
                  - by smt().                                          (* which was right *)

          (* while: code before the PK.seed word loop *)
          - auto.                                                        (* the start, and the straight-line code between the loops *)
            move=> &hr [#] hps -> -> -> /=.                              (* the inputs *)
            have hn := spx_n_cases.                                      (* n is 16, 24 or 32 *)
            have hsz : size _ps = spx_n.                                 (* PK.seed has n bytes *)
            - by rewrite -hps Array_spx_n.size_to_list.
            split.                                                       (* the PK.seed loop starts *)
            - by smt().
            - move=> k0 st0 hk [#] _ hk0 hk1 hok.                        (* it ends: PK.seed words right *)
              rewrite (_ : (spx_n + 32 + spx_n) %/ 8 <> 136 %/ 8 - 1) 1:/# /=. (* the input never ends at word 16 *)
              rewrite hsz /=.                                            (* PK.seed has n bytes *)
              split.                                                     (* the message loop starts ... *)
              - split.                                                   (* ... at k = 0 ... *)
                - by smt().
                - move=> i hi.                                           (* ... with the words below n/8 + 4 right *)
                  case: (i = spx_n %/ 8 + 3) => [->|h3].                 (* word n/8 + 3 ... *)
                  - apply x4_ok_setE.                                    (* ... is written ... *)
                    - by smt().
                    - move=> l hl.                                       (* ... in lane l ... *)
                      have := x4_w67 _ps _a _w _x l hsz hl.              (* ... with ADRS_l words 6, 7 *)
                      by move=> <-.                                      (* the swapped w67 qword l *)
                  - apply x4_ok_set.                                     (* other words: kept *)
                    - by done.
                    - case: (i = spx_n %/ 8 + 2) => [->|h2].             (* word n/8 + 2 ... *)
                      - apply x4_ok_setE.                                (* ... is written ... *)
                        - by smt().
                        - move=> l hl.                                   (* ... in lane l ... *)
                          rewrite VPERMQ_bcast2.                         (* ... with ADRS qword 2, broadcast *)
                          have := x4_adrs _ps _a _w _x 2 l hsz _ hl.     (* ADRS words 4, 5 *)
                          - by done.
                          by move=> <-.                                  (* the same word *)
                      - apply x4_ok_set.                                 (* other words: kept *)
                        - by done.
                        - case: (i = spx_n %/ 8 + 1) => [->|h1].         (* word n/8 + 1 ... *)
                          - apply x4_ok_setE.                            (* ... is written ... *)
                            - by smt().
                            - move=> l hl.                               (* ... in lane l ... *)
                              rewrite VPERMQ_bcast1.                     (* ... with ADRS qword 1, broadcast *)
                              have := x4_adrs _ps _a _w _x 1 l hsz _ hl. (* ADRS words 2, 3 *)
                              - by done.
                              by move=> <-.                              (* the same word *)
                          - apply x4_ok_set.                             (* other words: kept *)
                            - by done.
                            - case: (i = spx_n %/ 8) => [->|h0].         (* word n/8 ... *)
                              - apply x4_ok_setE.                        (* ... is written ... *)
                                - by smt().
                                - move=> l hl.                           (* ... in lane l ... *)
                                  rewrite (_ : W8.zero = W8.of_int 0) 1:// VPERMQ_bcast0. (* ... with ADRS qword 0, broadcast *)
                                  have := x4_adrs _ps _a _w _x 0 l hsz _ hl. (* ADRS words 0, 1 *)
                                  - by done.
                                  by [].                                 (* the same word *)
                              - apply x4_ok_set.                         (* other words: kept *)
                                - by done.
                                - apply hok.                             (* a PK.seed word: right *)
                                  by smt().
              - have h80 : W256.of_int 57896044618658097714924043372037294308723028227884584459520880401941320957952
                         = W256.of_int (-57896044618658097708646941636650613544546956437755979579936703605971808681984). (* PAD_80, as simplified *)
                - by rewrite -(W256.of_int_mod (-57896044618658097708646941636650613544546956437755979579936703605971808681984)). (* modulo 2^256 *)
                move=> k1 st1 hk' [hk0' hok'].                           (* the message loop ends: words below 2 n/8 + 4 right *)
                rewrite h80.                                             (* PAD_80 *)
                split.                                                   (* the zero loop starts ... *)
                - split.                                                 (* ... after the trail word ... *)
                  - by smt().
                  - move=> i hi.                                         (* ... with the words up to it and word 16 right *)
                    case: (i = 16) => [->|h16].                          (* word 16 ... *)
                    - apply x4_ok_setE.                                  (* ... is written ... *)
                      - by done.
                      - move=> l hl.                                     (* ... in lane l ... *)
                        have := x4_pad80 _ps _a _w _x l hsz hl.          (* ... with the rate bit *)
                        by [].                                           (* the same word *)
                    - apply x4_ok_set.                                   (* other words: kept *)
                      - by done.
                      - case: (i = (spx_n + 32 + spx_n) %/ 8) => [->|hp]. (* the trail word ... *)
                        - apply x4_ok_setE.                              (* ... is written ... *)
                          - by smt().
                          - move=> l hl.                                 (* ... in lane l ... *)
                            have := x4_pad1F _ps _a _w _x l hsz hl.      (* ... with the trail byte *)
                            by move=> <-.                                (* the same word *)
                        - apply x4_ok_set.                               (* other words: kept *)
                          - by done.
                          - apply hok'.                                  (* a word below: right *)
                            by smt().
                - move=> k2 st2 hk2 [hk20 hok2] i hi.                    (* the zero loop ends at k = 25 *)
                  apply hok2.                                            (* all 25 words are right *)
                  by smt().
  - seq 1 : (forall l, 0 <= l < 4 =>
               Keccak1600_avx2x4.st4x_get st l = keccak_f1600_op (ABSORB1600 (W8.of_int 31) 136 (x4_in _ps _a _w _x l))).
    - ecall (keccakf1600_avx2x4_h st).                                   (* the 4-way permutation (fips202) *)
      skip.                                                              (* nothing before it *)
      move=> &hr hst st' -> l hl.                                        (* the permuted state, lane l *)
      by rewrite Keccak1600_avx2x4.st4x_get_map 1:// hst.                (* is the permuted absorb of lane l *)

    - while (0 <= l <= 4
        /\ (forall l, 0 <= l < 4 =>
              Keccak1600_avx2x4.st4x_get st l = keccak_f1600_op (ABSORB1600 (W8.of_int 31) 136 (x4_in _ps _a _w _x l)))
        /\ (forall l' i, 0 <= l' < l => 0 <= i < spx_n =>
              out.[l' * spx_n + i] = (keccak_f1600_op (ABSORB1600 (W8.of_int 31) 136 (x4_in _ps _a _w _x l'))).[i %/ 8] \bits8 (i %% 8))). (* lanes l' < l are copied out *)

      (* while: code in the lane loop *)
      - wp. (* the lane counter *)

        while (0 <= l < 4 /\ inc = spx_n %/ 8 /\ 0 <= k <= inc
          /\ (forall l, 0 <= l < 4 =>
                Keccak1600_avx2x4.st4x_get st l = keccak_f1600_op (ABSORB1600 (W8.of_int 31) 136 (x4_in _ps _a _w _x l)))
          /\ (forall l' i, 0 <= l' < l => 0 <= i < spx_n =>
                out.[l' * spx_n + i] = (keccak_f1600_op (ABSORB1600 (W8.of_int 31) 136 (x4_in _ps _a _w _x l'))).[i %/ 8] \bits8 (i %% 8))
          /\ (forall i, 0 <= i < 8 * k =>
                out.[l * spx_n + i] = (keccak_f1600_op (ABSORB1600 (W8.of_int 31) 136 (x4_in _ps _a _w _x l))).[i %/ 8] \bits8 (i %% 8))). (* and words k' < k of lane l *)

        (* while: code in the word loop *)
        - auto.                                                (* one word *)
          move=> &hr [#] hl0 hl1 -> hk0 hk1 hst hprev hcur hk. (* the invariant, k < n/8 *)
          have [hp hc] := squeeze_word (fun l => keccak_f1600_op (ABSORB1600 (W8.of_int 31) 136 (x4_in _ps _a _w _x l))) st{hr} out{hr} l{hr} k{hr} _ _ hst hprev hcur. (* the store (squeeze_word) *)
          - by done.
          - by done.
          split.                                               (* 0 <= l *)
          - by done.
          - split.                                             (* l < 4 *)
            - by done.
            - split.                                           (* the word counter *)
              - by smt().
              - split.                                         (* the permuted state *)
                - by [].
                - split.                                       (* the lanes before, and word k *)
                  - exact hp.
                  - exact hc.

        (* while: code before the word loop *)
        - auto.                                             (* the word counter starts at 0 *)
          move=> &hr [#] hl0 hl1 hst hprev hl4 /=.          (* the invariant, l < 4 *)
          have hn := spx_n_cases.                           (* n is 16, 24 or 32 *)
          split.                                            (* the inner invariant holds at k = 0 *)
          - by smt().
          - move=> k0 out0 hk [#] _ _ _ hk1 _ hprev' hcur'. (* the inner loop ends *)
            split.                                          (* the lane bound *)
            - by smt().
            - split.                                        (* the permuted state *)
              - by [].
              - move=> l' i hl' hi.                         (* byte i of lane l' <= l *)
                case: (l' < l{hr}) => hll.                  (* an earlier lane ... *)
                - by rewrite hprev' 1:/#.                   (* ... as before *)
                - rewrite (_ : l' = l{hr}) 1:/#.            (* ... or lane l *)
                  by rewrite hcur' 1:/#.                    (* all its n bytes *)

      (* while: code before the lane loop *)
      - auto.                                                (* the lane counter starts at 0 *)
        move=> &hr hst /=.                                   (* the permuted state *)
        have hn := spx_n_cases.                              (* n is 16, 24 or 32 *)
        split.                                               (* the invariant holds at l = 0 *)
        - by smt().
        - move=> l0 out0 hl0 [#] _ hl4 _ hout l1 hl1.        (* the loop ends; lane l1 *)
          rewrite /F p_shake /= -/spx_n shake256_sponge.     (* F is the sponge *)
          rewrite -/(x4_in _ps _a _w _x l1).                 (* of the lane input *)
          apply (eq_from_nth W8.zero).                       (* compare bytewise *)
          - by rewrite /lane size_mkseq size_SQUEEZE1600.    (* both have n bytes *)
          - move=> i.                                        (* byte i *)
            rewrite /lane size_mkseq => hi.                  (* of the n bytes *)
            rewrite nth_mkseq 1:/# /= hout 1,2:/#.           (* the copied byte *)
            rewrite squeeze_one_block 1,2:/#.                (* the squeezed byte *)
            by rewrite Keccak1600_updstate.stbytes_get 1:/#. (* the same state byte *)
qed.

(* (SHAKE) Correctness: the same for its out-of-place wrapper ...

   Implementation: M.thash_x4_n__thash_x4 (Jasmin).
   Specification:  F (FIPS205_Hash). *)
lemma thash_x4_n_correct (_ps : bytes) (_a _w : W32.t Array8.t) (_x : W8.t Array_sk_bytes.t) :
  hoare [ M.thash_x4_n__thash_x4 :
    to_list pkseed = _ps /\ adrs = _a /\ w67 = _w /\ in_0 = _x ==>
    forall l, 0 <= l < 4 => lane res l = F R.p _ps (adrs_of (lane_adrs _a _w l)) (lane _x l) ].
proof.
  proc.                                            (* replace the procedure by its body *)
  by call (thash_x4_n_inner_correct _ps _a _w _x). (* the one call *)
qed.

(* (SHAKE) Correctness: ... and for its in-place wrapper: the four lanes
   of io are hashed.

   Implementation: M.thash_x4_n__thash_x4_io (Jasmin).
   Specification:  F (FIPS205_Hash). *)
lemma thash_x4_n_io_correct (_ps : bytes) (_a _w : W32.t Array8.t) (_x : W8.t Array_sk_bytes.t) :
  hoare [ M.thash_x4_n__thash_x4_io :
    to_list pkseed = _ps /\ adrs = _a /\ w67 = _w /\ io = _x ==>
    forall l, 0 <= l < 4 => lane res l = F R.p _ps (adrs_of (lane_adrs _a _w l)) (lane _x l) ].
proof.
  proc.                                         (* replace the procedure by its body *)
  wp.                                           (* the copy back into io *)
  call (thash_x4_n_inner_correct _ps _a _w _x). (* the hash of the lanes of io *)
  auto.                                         (* the argument copies *)
  move=> &hr [#] -> -> -> -> /= r hr l hl.      (* the hashed lanes r; lane l *)
  rewrite -hr 1://.                             (* lane l of r *)
  congr.                                        (* the same buffer: *)
  apply Array_sk_bytes.tP => i hi.              (* byte i *)
  by rewrite Array_sk_bytes.initiE 1:// /= hi.  (* is copied from r *)
qed.

(* (SHAKE) Termination: thash_x4 on n bytes per lane, with the key pair
   address in the tweak (the WOTS+ leaves of XMSS), always terminates. *)
lemma thash_x4_n_kp_inner_terminates : islossless M.thash_x4_n_kp____thash_x4.
proof.
  proc. (* replace M.thash_x4_n_kp____thash_x4 by its body *)

  while (true) (4 - l). (* loop over the four output lanes *)

  (* while: code in the lane loop *)
  - move=> z.
    wp.

    while (true) (inc - k). (* loop over the 64-bit words of one lane *)

    (* while: code in the word loop *)
    - move=> z0. auto.
      move=> &hr [_ <-]. exact lt_incr. (* k grows by one, so the variant shrinks *)

    (* while: code before the word loop *)
    - auto. move=> &hr [_ <-] /= k0. split.
      - exact lt_stop.           (* the word loop stops once its variant is <= 0 *)
      - move=> _. exact lt_incr. (* l grows by one, so the lane variant shrinks *)

  (* while: code before the lane loop *)
  - wp. call keccakf1600_avx2x4_ll. (* SHAKE: the 4-way permutation always terminates *)

    while (true) (25 - k). (* loop over the remaining words of the state, up to word 25 *)

    (* while: code in the padding loop *)
    - move=> z. auto.
      move=> &hr [_ <-]. rewrite if_same. (* both branches of the padding check ... *)
      exact lt_incr.                      (* ... add one to k, so the variant shrinks *)

    (* while: code before the padding loop *)
    - wp.

      while (true) (inc - k). (* loop over the 64-bit words of the four n-byte inputs *)

      (* while: code in the input loop *)
      - move=> z. auto.
        move=> &hr [_ <-]. exact lt_incr. (* k grows by one, so the variant shrinks *)

      (* while: code before the input loop *)
      - wp.

        while (true) (inc - k). (* loop over the 64-bit words of PK.seed *)

        (* while: code in the PK.seed loop *)
        - move=> z. auto.
          move=> &hr [_ <-]. exact lt_incr. (* k grows by one, so the variant shrinks *)

        (* while: code before the PK.seed loop *)
        - auto. move=> _ _ /= k0. split.
          - exact lt_stop.                  (* the PK.seed loop stops once its variant is <= 0 *)
          - move=> _ k1. split.
            - exact lt_stop.                (* the input loop stops once its variant is <= 0 *)
            - move=> _ k2. split.
              - exact lt_stop.              (* the padding loop stops once its variant is <= 0 *)
              - move=> _ l0. exact lt_stop. (* the lane loop stops once its variant is <= 0 *)
qed.

(* (SHAKE) Termination: __thash_x4 on n bytes per lane, with the key pair
   address, always terminates. *)
lemma thash_x4_n_kp_terminates : islossless M.thash_x4_n_kp__thash_x4.
proof.
  proc.                                   (* replace M.thash_x4_n_kp__thash_x4 by its body *)
  by call thash_x4_n_kp_inner_terminates. (* SHAKE: thash_x4 on n bytes with the key pair address always terminates *)
qed.

(* (SHAKE) Termination: t_len_x4 (T_len of four WOTS+ public keys at once)
   always terminates. *)
lemma t_len_x4_terminates : islossless M.t_len_x4.
proof.
  proc. (* replace M.t_len_x4 by its body *)

  while (true) (4 - l). (* the output loop over the four lanes *)

  (* while: code in the output loop *)
  - move=> z. wp.

    while (true) (inc - k). (* the squeeze loop over the words of one lane *)

    (* while: code in the squeeze loop *)
    - move=> z0. auto.
      move=> &hr [_ <-]. exact lt_incr. (* k grows by one, so the variant shrinks *)

    (* while: code before the squeeze loop *)
    - auto. move=> &hr [_ <-] /= k0. split.
      - exact lt_stop.           (* the squeeze loop stops once its variant is <= 0 *)
      - move=> _. exact lt_incr. (* l grows by one, so the variant shrinks *)

  (* while: code before the output loop *)
  - wp. call keccakf1600_avx2x4_ll. (* SHAKE: the 4-way permutation always terminates *)

    while (true) (4 - l). (* the padding loop over the four lanes *)

    (* while: code in the padding loop *)
    - move=> z. auto.
      move=> &hr [_ <-] /=. exact lt_incr. (* l grows by one, so the variant shrinks *)

    (* while: code before the padding loop *)
    - wp.

      while (true) (inc - k). (* the tail loop over the last words of the keys *)

      (* while: code in the tail loop *)
      - move=> z. wp.

        while (true) (4 - l). (* the lane loop *)

        (* while: code in the lane loop *)
        - move=> z0. auto.
          move=> &hr [_ <-] /=. exact lt_incr. (* l grows by one, so the variant shrinks *)

        (* while: code before the lane loop *)
        - auto. move=> &hr [_ <-] /= l0. split.
          - exact lt_stop.           (* the lane loop stops once its variant is <= 0 *)
          - move=> _. exact lt_incr. (* k grows by one, so the variant shrinks *)

      (* while: code before the tail loop *)
      - wp.

        while (true) (to_uint (W64.of_int ((spx_len * spx_n - (136 - spx_n - 32)) %/ 136)) - to_uint blk). (* the block loop over the full blocks of the keys *)

        (* while: code in the block loop *)
        - move=> z.
          wp. call keccakf1600_avx2x4_ll. (* SHAKE: the 4-way permutation always terminates *)

          while (true) (inc - k). (* the absorb loop over the words of one block *)

          (* while: code in the absorb loop *)
          - move=> z0. wp.

            while (true) (4 - l). (* the lane loop *)

            (* while: code in the lane loop *)
            - move=> z1. auto.
              move=> &hr [_ <-] /=. exact lt_incr. (* l grows by one, so the variant shrinks *)

            (* while: code before the lane loop *)
            - auto. move=> &hr [_ <-] /= l0. split.
              - exact lt_stop.           (* the lane loop stops once its variant is <= 0 *)
              - move=> _. exact lt_incr. (* k grows by one, so the variant shrinks *)

          (* while: code before the absorb loop *)
          - auto. move=> &hr [h <-] /= k0. split.
            - exact lt_stop.                    (* the absorb loop stops once its variant is <= 0 *)
            - move=> _. exact (ult_incr _ _ h). (* blk grows by one, so the variant shrinks *)

        (* while: code before the block loop *)
        - wp. call keccakf1600_avx2x4_ll. (* SHAKE: the 4-way permutation always terminates *)

          while (true) (inc - k). (* the head loop over the first words of the keys *)

          (* while: code in the head loop *)
          - move=> z. wp.

            while (true) (4 - l). (* the lane loop *)

            (* while: code in the lane loop *)
            - move=> z0. auto.
              move=> &hr [_ <-] /=. exact lt_incr. (* l grows by one, so the variant shrinks *)

            (* while: code before the lane loop *)
            - auto. move=> &hr [_ <-] /= l0. split.
              - exact lt_stop.           (* the lane loop stops once its variant is <= 0 *)
              - move=> _. exact lt_incr. (* k grows by one, so the variant shrinks *)

          (* while: code before the head loop *)
          - wp.

            while (true) (4 - l). (* the key pair loop over the four lanes *)

            (* while: code in the key pair loop *)
            - move=> z. auto.
              move=> &hr [_ <-] /=. exact lt_incr. (* l grows by one, so the variant shrinks *)

            (* while: code before the key pair loop *)
            - wp.

              while (true) (4 - k). (* the address loop over the address words *)

              (* while: code in the address loop *)
              - move=> z. wp.

                while (true) (4 - l). (* the lane loop *)

                (* while: code in the lane loop *)
                - move=> z0. auto.
                  move=> &hr [_ <-] /=. exact lt_incr. (* l grows by one, so the variant shrinks *)

                (* while: code before the lane loop *)
                - auto. move=> &hr [_ <-] /= l0. split.
                  - exact lt_stop.           (* the lane loop stops once its variant is <= 0 *)
                  - move=> _. exact lt_incr. (* k grows by one, so the variant shrinks *)

              (* while: code before the address loop *)
              - wp.

                while (true) (inc - k). (* the PK.seed loop over the words of PK.seed *)

                (* while: code in the PK.seed loop *)
                - move=> z. wp.

                  while (true) (4 - l). (* the lane loop *)

                  (* while: code in the lane loop *)
                  - move=> z0. auto.
                    move=> &hr [_ <-] /=. exact lt_incr. (* l grows by one, so the variant shrinks *)

                  (* while: code before the lane loop *)
                  - auto. move=> &hr [_ <-] /= l0. split.
                    - exact lt_stop.           (* the lane loop stops once its variant is <= 0 *)
                    - move=> _. exact lt_incr. (* k grows by one, so the variant shrinks *)

                (* while: code before the PK.seed loop *)
                - wp.

                  while (true) (25 - k). (* the clear loop over the 25 state words *)

                  (* while: code in the clear loop *)
                  - move=> z. auto.
                    move=> &hr [_ <-] /=. exact lt_incr. (* k grows by one, so the variant shrinks *)

                  (* while: code before the clear loop *)
                  - auto. move=> _ _ k0. split.
                    - exact lt_stop.               (* the clear loop stops once its variant is <= 0 *)
                    - move=> _ k1. split.
                      - exact lt_stop.             (* the PK.seed loop stops once its variant is <= 0 *)
                      - move=> _ k2. split.
                        - exact lt_stop.           (* the address loop stops once its variant is <= 0 *)
                        - move=> _ l0. split.
                          - exact lt_stop.         (* the key pair loop stops once its variant is <= 0 *)
                          - move=> _ k3. split.
                            - exact lt_stop.       (* the head loop stops once its variant is <= 0 *)
                            - move=> _ blk0. split.
                              - exact ult_stop.    (* the block loop stops once its variant is <= 0 *)
                              - move=> _ k4. split.
                                - exact lt_stop.   (* the tail loop stops once its variant is <= 0 *)
                                - move=> _ l1. split.
                                  - exact lt_stop. (* the padding loop stops once its variant is <= 0 *)
                                  - move=> _ l2.
                                    exact lt_stop. (* the output loop stops once its variant is <= 0 *)
qed.

(* (SHAKE) Termination: thash_x4 on 2n bytes per lane always terminates. *)
lemma thash_x4_2n_inner_terminates : islossless M.thash_x4_2n____thash_x4.
proof.
  proc. (* replace M.thash_x4_2n____thash_x4 by its body *)

  while (true) (4 - l). (* loop over the four output lanes *)

  (* while: code in the lane loop *)
  - move=> z.
    wp.

    while (true) (inc - k). (* loop over the 64-bit words of one lane *)

    (* while: code in the word loop *)
    - move=> z0. auto.
      move=> &hr [_ <-]. exact lt_incr. (* k grows by one, so the variant shrinks *)

    (* while: code before the word loop *)
    - auto. move=> &hr [_ <-] /= k0. split.
      - exact lt_stop.           (* the word loop stops once its variant is <= 0 *)
      - move=> _. exact lt_incr. (* l grows by one, so the lane variant shrinks *)

  (* while: code before the lane loop *)
  - wp. call keccakf1600_avx2x4_ll. (* SHAKE: the 4-way permutation always terminates *)

    while (true) (25 - k). (* loop over the remaining words of the state, up to word 25 *)

    (* while: code in the padding loop *)
    - move=> z. auto.
      move=> &hr [_ <-]. rewrite if_same. (* both branches of the padding check ... *)
      exact lt_incr.                      (* ... add one to k, so the variant shrinks *)

    (* while: code before the padding loop *)
    - wp.

      while (true) (inc - k). (* loop over the 64-bit words of the four 2n-byte inputs *)

      (* while: code in the input loop *)
      - move=> z. auto.
        move=> &hr [_ <-]. exact lt_incr. (* k grows by one, so the variant shrinks *)

      (* while: code before the input loop *)
      - wp.

        while (true) (inc - k). (* loop over the 64-bit words of PK.seed *)

        (* while: code in the PK.seed loop *)
        - move=> z. auto.
          move=> &hr [_ <-]. exact lt_incr. (* k grows by one, so the variant shrinks *)

        (* while: code before the PK.seed loop *)
        - auto. move=> _ _ /= k0. split.
          - exact lt_stop.                  (* the PK.seed loop stops once its variant is <= 0 *)
          - move=> _ k1. split.
            - exact lt_stop.                (* the input loop stops once its variant is <= 0 *)
            - move=> _ k2. split.
              - exact lt_stop.              (* the padding loop stops once its variant is <= 0 *)
              - move=> _ l0. exact lt_stop. (* the lane loop stops once its variant is <= 0 *)
qed.

(* (SHAKE) Termination: __thash_x4 on 2n bytes per lane always terminates. *)
lemma thash_x4_2n_terminates : islossless M.thash_x4_2n__thash_x4.
proof.
  proc.                                 (* replace M.thash_x4_2n__thash_x4 by its body *)
  by call thash_x4_2n_inner_terminates. (* SHAKE: thash_x4 on 2n bytes always terminates *)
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

(* The ADRS and miscellaneous procedures of this same model M (AdrsT, MiscT). *)
clone AdrsT.AdrsSha2sT as Adrs with theory B <- B.
clone MiscT.MiscSha2sT as Misc with theory B <- B.

(* ==================================================================== *)
(* The SHA-256 code below the hashes. The tweakable hashes of SHA2 call a
   SHA-256 implementation in several variants: scalar (the HMAC of PRF_msg
   and the MGF1 of H_msg), with AVX and AVX2 (the compression of the other
   hashes), and 8-way parallel on AVX2 vectors (the x8 hashes). Their
   termination lemmas come first, bottom-up, so that the hashes can call
   them. They are supporting lemmas only: no specification function. *)

(* (SHA2-128) Termination: __initH_ref always terminates. *)
lemma initH_ref_terminates : islossless M.__initH_ref.
proof.
  proc.    (* replace M.__initH_ref by its body *)
  by auto. (* only simple assignments remain *)
qed.

(* (SHA2-128) Termination: sha256_avx2__load_data always terminates. *)
lemma sha256_avx2__load_data_terminates : islossless M.sha256_avx2__load_data.
proof.
  proc. (* replace M.sha256_avx2__load_data by its body *)
  wp.

  while (true) (inc - i). (* loop: i counts up to inc *)

  (* while: code in loop *)
  - move=> z. auto.
    move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before loop *)
  - auto. move=> &hr _ /= i1.
    exact lt_stop. (* loop stops once its variant is <= 0 *)
qed.

(* (SHA2-128) Termination: sha256_avx2__copy_state always terminates. *)
lemma sha256_avx2__copy_state_terminates : islossless M.sha256_avx2__copy_state.
proof.
  proc. (* replace M.sha256_avx2__copy_state by its body *)
  wp.

  while (true) (inc - i). (* loop: i counts up to inc *)

  (* while: code in loop *)
  - move=> z. auto.
    move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before loop *)
  - auto. move=> &hr _ /= i1.
    exact lt_stop. (* loop stops once its variant is <= 0 *)
qed.

(* (SHA2-128) Termination: sha256_avx2__rotate always terminates. *)
lemma sha256_avx2__rotate_terminates : islossless M.sha256_avx2__rotate.
proof.
  proc.    (* replace M.sha256_avx2__rotate by its body *)
  by auto. (* only simple assignments remain *)
qed.

(* (SHA2-128) Termination: sha256_avx2__update always terminates. *)
lemma sha256_avx2__update_terminates : islossless M.sha256_avx2__update.
proof.
  proc.                                    (* replace M.sha256_avx2__update by its body *)
  wp. call sha256_avx2__rotate_terminates. (* SHA-256: sha256_avx2__rotate always terminates *)
  by auto.                                 (* only simple assignments remain *)
qed.

(* (SHA2-128) Termination: sha256_avx2__Sigma1 always terminates. *)
lemma sha256_avx2__Sigma1_terminates : islossless M.sha256_avx2__Sigma1.
proof.
  proc.    (* replace M.sha256_avx2__Sigma1 by its body *)
  by auto. (* only simple assignments remain *)
qed.

(* (SHA2-128) Termination: sha256_avx2__Ch always terminates. *)
lemma sha256_avx2__Ch_terminates : islossless M.sha256_avx2__Ch.
proof.
  proc.    (* replace M.sha256_avx2__Ch by its body *)
  by auto. (* only simple assignments remain *)
qed.

(* (SHA2-128) Termination: sha256_avx2__Maj always terminates. *)
lemma sha256_avx2__Maj_terminates : islossless M.sha256_avx2__Maj.
proof.
  proc.    (* replace M.sha256_avx2__Maj by its body *)
  by auto. (* only simple assignments remain *)
qed.

(* (SHA2-128) Termination: sha256_avx2__Sigma0 always terminates. *)
lemma sha256_avx2__Sigma0_terminates : islossless M.sha256_avx2__Sigma0.
proof.
  proc.    (* replace M.sha256_avx2__Sigma0 by its body *)
  by auto. (* only simple assignments remain *)
qed.

(* (SHA2-128) Termination: sha256_avx2__rotate_state always terminates. *)
lemma sha256_avx2__rotate_state_terminates : islossless M.sha256_avx2__rotate_state.
proof.
  proc. (* replace M.sha256_avx2__rotate_state by its body *)
  wp.

  while (true) (i). (* loop: i counts down to 0 *)

  (* while: code in loop *)
  - move=> z. auto.
    move=> &hr [_ <-] /=. exact lt_decr. (* i shrinks by one, so the variant shrinks *)

  (* while: code before loop *)
  - auto. move=> &hr _ /= i1.
    exact gt0_stop. (* loop stops once its variant is <= 0 *)
qed.

(* (SHA2-128) Termination: sha256_avx2__sha_round always terminates. *)
lemma sha256_avx2__sha_round_terminates : islossless M.sha256_avx2__sha_round.
proof.
  proc.                                          (* replace M.sha256_avx2__sha_round by its body *)
  wp. call sha256_avx2__rotate_state_terminates. (* SHA-256: sha256_avx2__rotate_state always terminates *)
  wp. call sha256_avx2__Sigma0_terminates.       (* SHA-256: sha256_avx2__Sigma0 always terminates *)
  wp. call sha256_avx2__Maj_terminates.          (* SHA-256: sha256_avx2__Maj always terminates *)
  wp. call sha256_avx2__Ch_terminates.           (* SHA-256: sha256_avx2__Ch always terminates *)
  wp. call sha256_avx2__Sigma1_terminates.       (* SHA-256: sha256_avx2__Sigma1 always terminates *)
  by auto.                                       (* only simple assignments remain *)
qed.

(* (SHA2-128) Termination: sha256_avx2__round_0_47 always terminates. *)
lemma sha256_avx2__round_0_47_terminates : islossless M.sha256_avx2__round_0_47.
proof.
  proc. (* replace M.sha256_avx2__round_0_47 by its body *)

  while (true) (3 - i). (* the block loop: i counts up to 3 *)

  (* while: code in the block loop *)
  - move=> z. wp.

    while (true) (64 - to_uint j). (* the round loop: j counts up to 64 in steps of 16 *)

    (* while: code in the round loop *)
    - move=> z0.
      wp. call sha256_avx2__sha_round_terminates. (* SHA-256: sha_round always terminates *)
      wp. call sha256_avx2__sha_round_terminates. (* SHA-256: sha_round always terminates *)
      wp. call sha256_avx2__sha_round_terminates. (* SHA-256: sha_round always terminates *)
      wp. call sha256_avx2__sha_round_terminates. (* SHA-256: sha_round always terminates *)
      wp. call sha256_avx2__update_terminates.    (* SHA-256: update always terminates *)
      auto. move=> &hr [h <-].
      apply (ult_incrc _ 64 16 _ _ _ h) => //.    (* j grows by 16, so the variant shrinks *)

    (* while: code before the round loop *)
    - auto. move=> &hr [_ <-] j0. split.
      - by apply ult_stopc. (* the round loop stops once its variant is <= 0 *)
      - move=> _.
        exact lt_incr.      (* i grows by one, so the variant shrinks *)

  (* while: code before the block loop *)
  - auto. move=> &hr _ i0.
    exact lt_stop. (* the block loop stops once its variant is <= 0 *)
qed.

(* (SHA2-128) Termination: sha256_avx2__round_48_63_b1 always terminates. *)
lemma sha256_avx2__round_48_63_b1_terminates : islossless M.sha256_avx2__round_48_63_b1.
proof.
  proc. (* replace M.sha256_avx2__round_48_63_b1 by its body *)
  wp.

  while (true) (64 - i). (* loop: i counts up to 64 *)

  (* while: code in loop *)
  - move=> z.
    wp. call sha256_avx2__sha_round_terminates. (* SHA-256: sha256_avx2__sha_round always terminates *)
    auto. move=> &hr [_ <-] /=. exact lt_incr.  (* i grows by one, so the variant shrinks *)

  (* while: code before loop *)
  - auto. move=> &hr _ /= i1.
    exact lt_stop. (* loop stops once its variant is <= 0 *)
qed.

(* (SHA2-128) Termination: sha256_avx2__accumulate_state always terminates. *)
lemma sha256_avx2__accumulate_state_terminates : islossless M.sha256_avx2__accumulate_state.
proof.
  proc. (* replace M.sha256_avx2__accumulate_state by its body *)
  wp.

  while (true) (inc - i). (* loop: i counts up to inc *)

  (* while: code in loop *)
  - move=> z. auto.
    move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before loop *)
  - auto. move=> &hr _ /= i1.
    exact lt_stop. (* loop stops once its variant is <= 0 *)
qed.

(* (SHA2-128) Termination: sha256_avx2__round_0_63_b2 always terminates. *)
lemma sha256_avx2__round_0_63_b2_terminates : islossless M.sha256_avx2__round_0_63_b2.
proof.
  proc. (* replace M.sha256_avx2__round_0_63_b2 by its body *)
  wp.

  while (true) (64 - i). (* loop: i counts up to 64 *)

  (* while: code in loop *)
  - move=> z.
    wp. call sha256_avx2__sha_round_terminates. (* SHA-256: sha256_avx2__sha_round always terminates *)
    auto. move=> &hr [_ <-] /=. exact lt_incr.  (* i grows by one, so the variant shrinks *)

  (* while: code before loop *)
  - auto. move=> &hr _ /= i1.
    exact lt_stop. (* loop stops once its variant is <= 0 *)
qed.

(* (SHA2-128) Termination: sha256_avx2__sha256_compress_avx2 always terminates. *)
lemma sha256_avx2__sha256_compress_avx2_terminates : islossless M.sha256_avx2__sha256_compress_avx2.
proof.
  proc.                                              (* replace M.sha256_avx2__sha256_compress_avx2 by its body *)
  wp. call sha256_avx2__accumulate_state_terminates. (* SHA-256: sha256_avx2__accumulate_state always terminates *)
  wp. call sha256_avx2__round_0_63_b2_terminates.    (* SHA-256: sha256_avx2__round_0_63_b2 always terminates *)
  wp. call sha256_avx2__copy_state_terminates.       (* SHA-256: sha256_avx2__copy_state always terminates *)
  wp. call sha256_avx2__accumulate_state_terminates. (* SHA-256: sha256_avx2__accumulate_state always terminates *)
  wp. call sha256_avx2__round_48_63_b1_terminates.   (* SHA-256: sha256_avx2__round_48_63_b1 always terminates *)
  wp. call sha256_avx2__round_0_47_terminates.       (* SHA-256: sha256_avx2__round_0_47 always terminates *)
  wp. call sha256_avx2__copy_state_terminates.       (* SHA-256: sha256_avx2__copy_state always terminates *)
  wp. call sha256_avx2__load_data_terminates.        (* SHA-256: sha256_avx2__load_data always terminates *)
  by auto.                                           (* only simple assignments remain *)
qed.

(* (SHA2-128) Termination: sha256_avx__copy_state always terminates. *)
lemma sha256_avx__copy_state_terminates : islossless M.sha256_avx__copy_state.
proof.
  proc. (* replace M.sha256_avx__copy_state by its body *)
  wp.

  while (true) (inc - i). (* loop: i counts up to inc *)

  (* while: code in loop *)
  - move=> z. auto.
    move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before loop *)
  - auto. move=> &hr _ /= i1.
    exact lt_stop. (* loop stops once its variant is <= 0 *)
qed.

(* (SHA2-128) Termination: sha256_avx__load_data always terminates. *)
lemma sha256_avx__load_data_terminates : islossless M.sha256_avx__load_data.
proof.
  proc. (* replace M.sha256_avx__load_data by its body *)
  wp.

  while (true) (inc - i). (* loop: i counts up to inc *)

  (* while: code in loop *)
  - move=> z. auto.
    move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before loop *)
  - auto. move=> &hr _ /= i1.
    exact lt_stop. (* loop stops once its variant is <= 0 *)
qed.

(* (SHA2-128) Termination: sha256_avx__rotate always terminates. *)
lemma sha256_avx__rotate_terminates : islossless M.sha256_avx__rotate.
proof.
  proc.    (* replace M.sha256_avx__rotate by its body *)
  by auto. (* only simple assignments remain *)
qed.

(* (SHA2-128) Termination: sha256_avx__update always terminates. *)
lemma sha256_avx__update_terminates : islossless M.sha256_avx__update.
proof.
  proc.                                   (* replace M.sha256_avx__update by its body *)
  wp. call sha256_avx__rotate_terminates. (* SHA-256: sha256_avx__rotate always terminates *)
  by auto.                                (* only simple assignments remain *)
qed.

(* (SHA2-128) Termination: sha256_avx__Sigma1 always terminates. *)
lemma sha256_avx__Sigma1_terminates : islossless M.sha256_avx__Sigma1.
proof.
  proc.    (* replace M.sha256_avx__Sigma1 by its body *)
  by auto. (* only simple assignments remain *)
qed.

(* (SHA2-128) Termination: sha256_avx__Ch always terminates. *)
lemma sha256_avx__Ch_terminates : islossless M.sha256_avx__Ch.
proof.
  proc.    (* replace M.sha256_avx__Ch by its body *)
  by auto. (* only simple assignments remain *)
qed.

(* (SHA2-128) Termination: sha256_avx__Maj always terminates. *)
lemma sha256_avx__Maj_terminates : islossless M.sha256_avx__Maj.
proof.
  proc.    (* replace M.sha256_avx__Maj by its body *)
  by auto. (* only simple assignments remain *)
qed.

(* (SHA2-128) Termination: sha256_avx__Sigma0 always terminates. *)
lemma sha256_avx__Sigma0_terminates : islossless M.sha256_avx__Sigma0.
proof.
  proc.    (* replace M.sha256_avx__Sigma0 by its body *)
  by auto. (* only simple assignments remain *)
qed.

(* (SHA2-128) Termination: sha256_avx__rotate_state always terminates. *)
lemma sha256_avx__rotate_state_terminates : islossless M.sha256_avx__rotate_state.
proof.
  proc. (* replace M.sha256_avx__rotate_state by its body *)
  wp.

  while (true) (i). (* loop: i counts down to 0 *)

  (* while: code in loop *)
  - move=> z. auto.
    move=> &hr [_ <-] /=. exact lt_decr. (* i shrinks by one, so the variant shrinks *)

  (* while: code before loop *)
  - auto. move=> &hr _ /= i1.
    exact gt0_stop. (* loop stops once its variant is <= 0 *)
qed.

(* (SHA2-128) Termination: sha256_avx__sha_round always terminates. *)
lemma sha256_avx__sha_round_terminates : islossless M.sha256_avx__sha_round.
proof.
  proc.                                         (* replace M.sha256_avx__sha_round by its body *)
  wp. call sha256_avx__rotate_state_terminates. (* SHA-256: sha256_avx__rotate_state always terminates *)
  wp. call sha256_avx__Sigma0_terminates.       (* SHA-256: sha256_avx__Sigma0 always terminates *)
  wp. call sha256_avx__Maj_terminates.          (* SHA-256: sha256_avx__Maj always terminates *)
  wp. call sha256_avx__Ch_terminates.           (* SHA-256: sha256_avx__Ch always terminates *)
  wp. call sha256_avx__Sigma1_terminates.       (* SHA-256: sha256_avx__Sigma1 always terminates *)
  by auto.                                      (* only simple assignments remain *)
qed.

(* (SHA2-128) Termination: sha256_avx__round_0_47 always terminates. *)
lemma sha256_avx__round_0_47_terminates : islossless M.sha256_avx__round_0_47.
proof.
  proc. (* replace M.sha256_avx__round_0_47 by its body *)

  while (true) (3 - i). (* the block loop: i counts up to 3 *)

  (* while: code in the block loop *)
  - move=> z. wp.

    while (true) (64 - to_uint j). (* the round loop: j counts up to 64 in steps of 16 *)

    (* while: code in the round loop *)
    - move=> z0.
      wp. call sha256_avx__sha_round_terminates. (* SHA-256: sha_round always terminates *)
      wp. call sha256_avx__sha_round_terminates. (* SHA-256: sha_round always terminates *)
      wp. call sha256_avx__sha_round_terminates. (* SHA-256: sha_round always terminates *)
      wp. call sha256_avx__sha_round_terminates. (* SHA-256: sha_round always terminates *)
      wp. call sha256_avx__update_terminates.    (* SHA-256: update always terminates *)
      auto. move=> &hr [h <-].
      apply (ult_incrc _ 64 16 _ _ _ h) => //.   (* j grows by 16, so the variant shrinks *)

    (* while: code before the round loop *)
    - auto. move=> &hr [_ <-] j0. split.
      - by apply ult_stopc. (* the round loop stops once its variant is <= 0 *)
      - move=> _.
        exact lt_incr.      (* i grows by one, so the variant shrinks *)

  (* while: code before the block loop *)
  - auto. move=> &hr _ i0.
    exact lt_stop. (* the block loop stops once its variant is <= 0 *)
qed.

(* (SHA2-128) Termination: sha256_avx__round_48_63 always terminates. *)
lemma sha256_avx__round_48_63_terminates : islossless M.sha256_avx__round_48_63.
proof.
  proc. (* replace M.sha256_avx__round_48_63 by its body *)
  wp.

  while (true) (64 - i). (* loop: i counts up to 64 *)

  (* while: code in loop *)
  - move=> z.
    wp. call sha256_avx__sha_round_terminates. (* SHA-256: sha256_avx__sha_round always terminates *)
    auto. move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before loop *)
  - auto. move=> &hr _ /= i1.
    exact lt_stop. (* loop stops once its variant is <= 0 *)
qed.

(* (SHA2-128) Termination: sha256_avx__accumulate_state always terminates. *)
lemma sha256_avx__accumulate_state_terminates : islossless M.sha256_avx__accumulate_state.
proof.
  proc. (* replace M.sha256_avx__accumulate_state by its body *)
  wp.

  while (true) (inc - i). (* loop: i counts up to inc *)

  (* while: code in loop *)
  - move=> z. auto.
    move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before loop *)
  - auto. move=> &hr _ /= i1.
    exact lt_stop. (* loop stops once its variant is <= 0 *)
qed.

(* (SHA2-128) Termination: sha256_avx__sha256_compress_avx always terminates. *)
lemma sha256_avx__sha256_compress_avx_terminates : islossless M.sha256_avx__sha256_compress_avx.
proof.
  proc.                                             (* replace M.sha256_avx__sha256_compress_avx by its body *)
  wp. call sha256_avx__accumulate_state_terminates. (* SHA-256: sha256_avx__accumulate_state always terminates *)
  wp. call sha256_avx__round_48_63_terminates.      (* SHA-256: sha256_avx__round_48_63 always terminates *)
  wp. call sha256_avx__round_0_47_terminates.       (* SHA-256: sha256_avx__round_0_47 always terminates *)
  wp. call sha256_avx__load_data_terminates.        (* SHA-256: sha256_avx__load_data always terminates *)
  wp. call sha256_avx__copy_state_terminates.       (* SHA-256: sha256_avx__copy_state always terminates *)
  by auto.                                          (* only simple assignments remain *)
qed.

(* (SHA2-128) Termination: sha256_firstblock___blocks_0_ref_array always terminates. *)
lemma sha256_firstblock___blocks_0_ref_array_terminates : islossless M.sha256_firstblock___blocks_0_ref_array.
proof.
  proc.                (* replace M.sha256_firstblock___blocks_0_ref_array by its body *)
  wp.
  seq 11 : true => //. (* split after the loop over the 128-byte blocks *)

  (* seq: code up to the loop over the 128-byte blocks *)
  - sp.

    if. (* the message holds at least 128 bytes *)

    (* if: 128 <= inlen *)
    - conseq (: true ==> true) => //. (* drop the facts about inlen *)

      while (true) (to_uint inlen). (* the block loop: inlen counts down by 128 *)

      (* while: code in the block loop *)
      - move=> z.
        wp. call sha256_avx2__sha256_compress_avx2_terminates. (* SHA-256: sha256_compress_avx2 always terminates *)

        while (true) (16 - t). (* the word loop: t counts up to 16 *)

        (* while: code in the word loop *)
        - move=> z0. auto.
          move=> &hr [_ <-]. exact lt_incr. (* t grows by one, so the variant shrinks *)

        (* while: code before the word loop *)
        - auto. move=> &hr [h <-] t0. split.
          - exact lt_stop.                      (* the word loop stops once its variant is <= 0 *)
          - move=> _.
            apply (ule_decr _ _ 128 _ h) => //. (* inlen shrinks by 128, so the variant shrinks *)

      (* while: code before the block loop *)
      - auto. move=> &hr _ n0.
        by apply ule_stop. (* the block loop stops once its variant is <= 0 *)

    (* if: inlen < 128 *)
    - by auto. (* only simple assignments remain *)

  (* seq: code after the loop over the 128-byte blocks *)
  - if. (* a 64-byte block remains *)

    (* if: 64 <= inlen %% 128 *)
    - conseq (: true ==> true) => //.                      (* drop the facts about inlen *)
      wp. call sha256_avx__sha256_compress_avx_terminates. (* SHA-256: sha256_compress_avx always terminates *)

      while (true) (8 - t). (* the word loop: t counts up to 8 *)

      (* while: code in the word loop *)
      - move=> z. auto.
        move=> &hr [_ <-]. exact lt_incr. (* t grows by one, so the variant shrinks *)

      (* while: code before the word loop *)
      - auto. move=> &hr _ t0.
        exact lt_stop. (* the word loop stops once its variant is <= 0 *)

    (* if: inlen %% 128 < 64 *)
    - by auto. (* only simple assignments remain *)
qed.

(* (SHA2-128) Termination: sha256_firstblock__sha256_initH_cache always terminates. *)
lemma sha256_firstblock__sha256_initH_cache_terminates : islossless M.sha256_firstblock__sha256_initH_cache.
proof.
  proc. (* replace M.sha256_firstblock__sha256_initH_cache by its body *)
  wp.

  while (true) (8 - i). (* loop 3: i counts up to 8 *)

  (* while: code in loop 3 *)
  - move=> z. auto.
    move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before loop 3 *)
  - wp. call sha256_firstblock___blocks_0_ref_array_terminates. (* SHA-256: sha256_firstblock___blocks_0_ref_array always terminates *)
    wp. call initH_ref_terminates.                              (* SHA-256: initH_ref always terminates *)
    wp.

    while (true) (16 - i). (* loop 2: i counts up to 16 *)

    (* while: code in loop 2 *)
    - move=> z. auto.
      move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

    (* while: code before loop 2 *)
    - wp.

      while (true) (inc - i). (* loop 1: i counts up to inc *)

      (* while: code in loop 1 *)
      - move=> z. auto.
        move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

      (* while: code before loop 1 *)
      - auto. move=> &hr _ /= i1. split.
        - exact lt_stop.   (* loop 1 stops once its variant is <= 0 *)
        - move=> _ /= i2. split.
          - exact lt_stop. (* loop 2 stops once its variant is <= 0 *)
          - move=> _ /= i3.
            exact lt_stop. (* loop 3 stops once its variant is <= 0 *)
qed.

(* (SHA2-128) Termination: __ROTR_ref always terminates. *)
lemma ROTR_ref_terminates : islossless M.__ROTR_ref.
proof.
  proc.    (* replace M.__ROTR_ref by its body *)
  by auto. (* only simple assignments remain *)
qed.

(* (SHA2-128) Termination: __SHR_ref always terminates. *)
lemma SHR_ref_terminates : islossless M.__SHR_ref.
proof.
  proc.    (* replace M.__SHR_ref by its body *)
  by auto. (* only simple assignments remain *)
qed.

(* (SHA2-128) Termination: __SSIG1_ref always terminates. *)
lemma SSIG1_ref_terminates : islossless M.__SSIG1_ref.
proof.
  proc.                         (* replace M.__SSIG1_ref by its body *)
  wp. call SHR_ref_terminates.  (* SHA-256: SHR_ref always terminates *)
  wp. call ROTR_ref_terminates. (* SHA-256: ROTR_ref always terminates *)
  wp. call ROTR_ref_terminates. (* SHA-256: ROTR_ref always terminates *)
  by auto.                      (* only simple assignments remain *)
qed.

(* (SHA2-128) Termination: __SSIG0_ref always terminates. *)
lemma SSIG0_ref_terminates : islossless M.__SSIG0_ref.
proof.
  proc.                         (* replace M.__SSIG0_ref by its body *)
  wp. call SHR_ref_terminates.  (* SHA-256: SHR_ref always terminates *)
  wp. call ROTR_ref_terminates. (* SHA-256: ROTR_ref always terminates *)
  wp. call ROTR_ref_terminates. (* SHA-256: ROTR_ref always terminates *)
  by auto.                      (* only simple assignments remain *)
qed.

(* (SHA2-128) Termination: __Wt_ptr_ref always terminates. *)
lemma Wt_ptr_ref_terminates : islossless M.__Wt_ptr_ref.
proof.
  proc.                          (* replace M.__Wt_ptr_ref by its body *)
  wp. call SSIG0_ref_terminates. (* SHA-256: SSIG0_ref always terminates *)
  wp. call SSIG1_ref_terminates. (* SHA-256: SSIG1_ref always terminates *)
  by auto.                       (* only simple assignments remain *)
qed.

(* (SHA2-128) Termination: __load_H_ref always terminates. *)
lemma load_H_ref_terminates : islossless M.__load_H_ref.
proof.
  proc.    (* replace M.__load_H_ref by its body *)
  by auto. (* only simple assignments remain *)
qed.

(* (SHA2-128) Termination: __BSIG1_ref always terminates. *)
lemma BSIG1_ref_terminates : islossless M.__BSIG1_ref.
proof.
  proc.                         (* replace M.__BSIG1_ref by its body *)
  wp. call ROTR_ref_terminates. (* SHA-256: ROTR_ref always terminates *)
  wp. call ROTR_ref_terminates. (* SHA-256: ROTR_ref always terminates *)
  wp. call ROTR_ref_terminates. (* SHA-256: ROTR_ref always terminates *)
  by auto.                      (* only simple assignments remain *)
qed.

(* (SHA2-128) Termination: __CH_ref always terminates. *)
lemma CH_ref_terminates : islossless M.__CH_ref.
proof.
  proc.    (* replace M.__CH_ref by its body *)
  by auto. (* only simple assignments remain *)
qed.

(* (SHA2-128) Termination: __BSIG0_ref always terminates. *)
lemma BSIG0_ref_terminates : islossless M.__BSIG0_ref.
proof.
  proc.                         (* replace M.__BSIG0_ref by its body *)
  wp. call ROTR_ref_terminates. (* SHA-256: ROTR_ref always terminates *)
  wp. call ROTR_ref_terminates. (* SHA-256: ROTR_ref always terminates *)
  wp. call ROTR_ref_terminates. (* SHA-256: ROTR_ref always terminates *)
  by auto.                      (* only simple assignments remain *)
qed.

(* (SHA2-128) Termination: __MAJ_ref always terminates. *)
lemma MAJ_ref_terminates : islossless M.__MAJ_ref.
proof.
  proc.    (* replace M.__MAJ_ref by its body *)
  by auto. (* only simple assignments remain *)
qed.

(* (SHA2-128) Termination: __store_H_ref always terminates. *)
lemma store_H_ref_terminates : islossless M.__store_H_ref.
proof.
  proc.    (* replace M.__store_H_ref by its body *)
  by auto. (* only simple assignments remain *)
qed.

(* (SHA2-128) Termination: sha256_hmac_inner__compress always terminates. *)
lemma sha256_hmac_inner__compress_terminates : islossless M.sha256_hmac_inner__compress.
proof.
  proc.                            (* replace M.sha256_hmac_inner__compress by its body *)
  wp. call store_H_ref_terminates. (* SHA-256: store_H_ref always terminates *)
  wp.

  while (true) (64 - to_uint tr). (* loop 3: tr counts up to 64 *)

  (* while: code in loop 3 *)
  - move=> z.
    wp. call MAJ_ref_terminates.            (* SHA-256: MAJ_ref always terminates *)
    wp. call BSIG0_ref_terminates.          (* SHA-256: BSIG0_ref always terminates *)
    wp. call CH_ref_terminates.             (* SHA-256: CH_ref always terminates *)
    wp. call BSIG1_ref_terminates.          (* SHA-256: BSIG1_ref always terminates *)
    auto. move=> &hr [h <-] /=.
    apply (ult_incrc _ 64 1 _ _ _ h) => //. (* tr grows by one, so the variant shrinks *)

  (* while: code before loop 3 *)
  - wp. call load_H_ref_terminates. (* SHA-256: load_H_ref always terminates *)
    wp.

    while (true) (64 - t). (* loop 2: t counts up to 64 *)

    (* while: code in loop 2 *)
    - move=> z.
      wp. call Wt_ptr_ref_terminates.            (* SHA-256: Wt_ptr_ref always terminates *)
      auto. move=> &hr [_ <-] /=. exact lt_incr. (* t grows by one, so the variant shrinks *)

    (* while: code before loop 2 *)
    - wp.

      while (true) (16 - t). (* loop 1: t counts up to 16 *)

      (* while: code in loop 1 *)
      - move=> z. auto.
        move=> &hr [_ <-] /=. exact lt_incr. (* t grows by one, so the variant shrinks *)

      (* while: code before loop 1 *)
      - auto. move=> &hr _ /= t1. split.
        - exact lt_stop.        (* loop 1 stops once its variant is <= 0 *)
        - move=> _ /= t2. split.
          - exact lt_stop.      (* loop 2 stops once its variant is <= 0 *)
          - move=> _ /= tr3.
            by apply ult_stopc. (* loop 3 stops once its variant is <= 0 *)
qed.

(* (SHA2-128) Termination: sha256_hmac_inner__absorb_fixed always terminates. *)
lemma sha256_hmac_inner__absorb_fixed_terminates : islossless M.sha256_hmac_inner__absorb_fixed.
proof.
  proc. (* replace M.sha256_hmac_inner__absorb_fixed by its body *)

  while (true) (to_uint target - to_uint idx_W). (* the tail loop: idx_W counts up to target *)

  (* while: code in the tail loop *)
  - move=> z. auto.
    move=> &hr [h <-]. exact (ult_incr _ _ h). (* idx_W grows by one, so the variant shrinks *)

  (* while: code before the tail loop *)
  - wp.

    while (true) (to_uint in_len). (* the block loop: in_len counts down by 64 *)

    (* while: code in the block loop *)
    - move=> z.
      wp. call sha256_hmac_inner__compress_terminates. (* SHA-256: compress always terminates *)

      while (true) (64 - to_uint idx_W). (* the byte loop: idx_W counts up to 64 *)

      (* while: code in the byte loop *)
      - move=> z0. auto.
        move=> &hr [h <-].
        apply (ult_incrc _ 64 1 _ _ _ h) => //. (* idx_W grows by one, so the variant shrinks *)

      (* while: code before the byte loop *)
      - auto. move=> &hr [h <-] idx0. split.
        - by apply ult_stopc.                (* the byte loop stops once its variant is <= 0 *)
        - move=> _.
          apply (ule_decr _ _ 64 _ h) => //. (* in_len shrinks by 64, so the variant shrinks *)

    (* while: code before the block loop *)
    - wp. sp.

      if. (* the prefix fills the current block *)

      (* if: avail <= in_len *)
      - wp. call sha256_hmac_inner__compress_terminates. (* SHA-256: compress always terminates *)

        while (true) (64 - to_uint idx_W). (* the byte loop: idx_W counts up to 64 *)

        (* while: code in the byte loop *)
        - move=> z. auto.
          move=> &hr [h <-].
          apply (ult_incrc _ 64 1 _ _ _ h) => //. (* idx_W grows by one, so the variant shrinks *)

        (* while: code before the byte loop *)
        - auto. move=> &hr _ idx0. split.
          - by apply ult_stopc.  (* the byte loop stops once its variant is <= 0 *)
          - move=> _ idx1 len1. split.
            - by apply ule_stop. (* the block loop stops once its variant is <= 0 *)
            - move=> _ /= idx2.
              exact ult_stop.    (* the tail loop stops once its variant is <= 0 *)

      (* if: in_len < avail *)
      - auto. move=> &hr _ idx1 len1. split.
        - by apply ule_stop. (* the block loop stops once its variant is <= 0 *)
        - move=> _ /= idx2.
          exact ult_stop.    (* the tail loop stops once its variant is <= 0 *)
qed.

(* (SHA2-128) Termination: sha256_hmac_inner__absorb_pointer always terminates. *)
lemma sha256_hmac_inner__absorb_pointer_terminates : islossless M.sha256_hmac_inner__absorb_pointer.
proof.
  proc. (* replace M.sha256_hmac_inner__absorb_pointer by its body *)

  while (true) (to_uint target - to_uint idx_W). (* the tail loop: idx_W counts up to target *)

  (* while: code in the tail loop *)
  - move=> z. auto.
    move=> &hr [h <-]. exact (ult_incr _ _ h). (* idx_W grows by one, so the variant shrinks *)

  (* while: code before the tail loop *)
  - wp.

    while (true) (to_uint in_len). (* the block loop: in_len counts down by 64 *)

    (* while: code in the block loop *)
    - move=> z.
      wp. call sha256_hmac_inner__compress_terminates. (* SHA-256: compress always terminates *)

      while (true) (64 - to_uint idx_W). (* the byte loop: idx_W counts up to 64 *)

      (* while: code in the byte loop *)
      - move=> z0. auto.
        move=> &hr [h <-].
        apply (ult_incrc _ 64 1 _ _ _ h) => //. (* idx_W grows by one, so the variant shrinks *)

      (* while: code before the byte loop *)
      - auto. move=> &hr [h <-] idx0. split.
        - by apply ult_stopc.                (* the byte loop stops once its variant is <= 0 *)
        - move=> _.
          apply (ule_decr _ _ 64 _ h) => //. (* in_len shrinks by 64, so the variant shrinks *)

    (* while: code before the block loop *)
    - wp.
      conseq (: _ ==> true). (* the stop conditions do not depend on the code *)
      - move=> &hr _ /= idx0 len0. split.
        - by apply ule_stop. (* the block loop stops once its variant is <= 0 *)
        - move=> _ idx1.
          exact ult_stop.    (* the tail loop stops once its variant is <= 0 *)
      - sp.

        if. (* the message fills the current block *)

        (* if: avail <= in_len *)
        - conseq (: true ==> true) => //.                  (* drop the facts about in_len *)
          wp. call sha256_hmac_inner__compress_terminates. (* SHA-256: compress always terminates *)

          while (true) (64 - to_uint idx_W). (* the byte loop: idx_W counts up to 64 *)

          (* while: code in the byte loop *)
          - move=> z. auto.
            move=> &hr [h <-].
            apply (ult_incrc _ 64 1 _ _ _ h) => //. (* idx_W grows by one, so the variant shrinks *)

          (* while: code before the byte loop *)
          - auto. move=> &hr _ idx0.
            by apply ult_stopc. (* the byte loop stops once its variant is <= 0 *)

        (* if: in_len < avail *)
        - by auto. (* only simple assignments remain *)
qed.

(* (SHA2-128) Termination: sha256_hmac_inner__finish always terminates. *)
lemma sha256_hmac_inner__finish_terminates : islossless M.sha256_hmac_inner__finish.
proof.
  proc.                                        (* replace M.sha256_hmac_inner__finish by its body *)
  call sha256_hmac_inner__compress_terminates. (* SHA-256: compress always terminates *)

  while (true) (to_uint idx_W). (* the length loop: idx_W counts down to 56 *)

  (* while: code in the length loop *)
  - move=> z. auto.
    move=> &hr [h <-].
    apply (ule_decr _ _ 1 _ h) => //. (* idx_W shrinks by one, so the variant shrinks *)

  (* while: code before the length loop *)
  - wp.
    conseq (: _ ==> true). (* the stop condition does not depend on the code *)
    - move=> &hr _ idx0. split.
      - by apply ule_stop. (* the length loop stops once its variant is <= 0 *)
      - done.
    - seq 3 : true => //.  (* split after the separator byte *)

      (* seq: code up to the separator byte *)
      - sp.

        if. (* the separator byte fills the block *)

        (* if: idx_W = 64 *)
        - wp. call sha256_hmac_inner__compress_terminates. (* SHA-256: compress always terminates *)
          by auto.

        (* if: idx_W <> 64 *)
        - by auto. (* only simple assignments remain *)

      (* seq: code after the separator byte *)
      - if. (* room for the length field *)

        (* if: idx_W < 56 *)
        - while (true) (56 - to_uint idx_W). (* the zero loop: idx_W counts up to 56 *)

          (* while: code in the zero loop *)
          - move=> z. auto.
            move=> &hr [h <-].
            apply (ult_incrc _ 56 1 _ _ _ h) => //. (* idx_W grows by one, so the variant shrinks *)

          (* while: code before the zero loop *)
          - auto. move=> &hr _ idx0.
            by apply ult_stopc. (* the zero loop stops once its variant is <= 0 *)

        (* if: 56 <= idx_W *)
        - while (true) (56 - to_uint idx_W). (* the zero loop of the next block: idx_W counts up to 56 *)

          (* while: code in the zero loop of the next block *)
          - move=> z. auto.
            move=> &hr [h <-].
            apply (ult_incrc _ 56 1 _ _ _ h) => //. (* idx_W grows by one, so the variant shrinks *)

          (* while: code before the zero loop of the next block *)
          - wp. call sha256_hmac_inner__compress_terminates. (* SHA-256: compress always terminates *)

            while (true) (64 - to_uint idx_W). (* the zero loop: idx_W counts up to 64 *)

            (* while: code in the zero loop *)
            - move=> z. auto.
              move=> &hr [h <-].
              apply (ult_incrc _ 64 1 _ _ _ h) => //. (* idx_W grows by one, so the variant shrinks *)

            (* while: code before the zero loop *)
            - auto. move=> &hr _ idx0. split.
              - by apply ult_stopc. (* the zero loop stops once its variant is <= 0 *)
              - move=> _ idx1.
                by apply ult_stopc. (* the zero loop of the next block stops once its variant is <= 0 *)
qed.

(* (SHA2-128) Termination: __store_ref_array always terminates. *)
lemma store_ref_array_terminates : islossless M.__store_ref_array.
proof.
  proc. (* replace M.__store_ref_array by its body *)
  wp.

  while (true) (8 - i). (* loop: i counts up to 8 *)

  (* while: code in loop *)
  - move=> z. auto.
    move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before loop *)
  - auto. move=> &hr _ /= i1.
    exact lt_stop. (* loop stops once its variant is <= 0 *)
qed.

(* (SHA2-128) Termination: sha256_hmac_inner__sha256_absorb always terminates. *)
lemma sha256_hmac_inner__sha256_absorb_terminates : islossless M.sha256_hmac_inner__sha256_absorb.
proof.
  proc.                                                  (* replace M.sha256_hmac_inner__sha256_absorb by its body *)
  wp. call store_ref_array_terminates.                   (* SHA-256: store_ref_array always terminates *)
  wp. call sha256_hmac_inner__finish_terminates.         (* SHA-256: finish always terminates *)
  wp. call sha256_hmac_inner__absorb_pointer_terminates. (* SHA-256: absorb_pointer always terminates *)
  wp. call sha256_hmac_inner__absorb_pointer_terminates. (* SHA-256: absorb_pointer always terminates *)
  wp.
  seq 15 : true => //.                                   (* split after the first length byte *)

  (* seq: code up to the first length byte *)
  - seq 14 : true => //. (* split before the first length byte *)

    (* seq: code before the first length byte *)
    - wp. call sha256_hmac_inner__absorb_fixed_terminates. (* SHA-256: absorb_fixed always terminates *)
      wp. call initH_ref_terminates.                       (* SHA-256: initH_ref always terminates *)
      by auto.

    (* seq: the first length byte *)
    - if. (* the byte fills the block *)

      (* if: idx_W = 64 *)
      - wp. call sha256_hmac_inner__compress_terminates. (* SHA-256: compress always terminates *)
        by auto.

      (* if: idx_W <> 64 *)
      - by auto. (* only simple assignments remain *)

  (* seq: code after the first length byte *)
  - sp.

    if. (* the second length byte fills the block *)

    (* if: idx_W = 64 *)
    - wp. call sha256_hmac_inner__compress_terminates. (* SHA-256: compress always terminates *)
      by auto.

    (* if: idx_W <> 64 *)
    - by auto. (* only simple assignments remain *)
qed.

(* (SHA2-128) Termination: sha256_hmac_outer____lastblocks_ref_array always terminates. *)
lemma sha256_hmac_outer____lastblocks_ref_array_terminates : islossless M.sha256_hmac_outer____lastblocks_ref_array.
proof.
  proc. (* replace M.sha256_hmac_outer____lastblocks_ref_array by its body *)

  while (0 < to_uint j) (to_uint i). (* the padding loop: i counts down to j *)

  (* while: code in the padding loop *)
  - move=> z. auto.
    move=> &hr [[hj h] <-]. split.
    - exact hj.                   (* j stays positive *)
    - apply (ule_decr _ _ 1 _ h). (* i shrinks by one, so the variant shrinks *)
      split.
      - done.
      - move=> _. move: hj.
        by smt().                 (* 1 <= j *)

  (* while: code before the padding loop *)
  - wp.

    while (true) (to_uint inlen - to_uint i). (* the byte loop: i counts up to inlen *)

    (* while: code in the byte loop *)
    - move=> z. auto.
      move=> &hr [h <-]. exact (ult_incr _ _ h). (* i grows by one, so the variant shrinks *)

    (* while: code before the byte loop *)
    - wp.

      while (true) (32 - k). (* the clearing loop: k counts up to 32 *)

      (* while: code in the clearing loop *)
      - move=> z. auto.
        move=> &hr [_ <-]. exact lt_incr. (* k grows by one, so the variant shrinks *)

      (* while: code before the clearing loop *)
      - auto. move=> &hr _ k0. split.
        - exact lt_stop.         (* the clearing loop stops once its variant is <= 0 *)
        - move=> _ i0. split.
          - exact ult_stop.      (* the byte loop stops once its variant is <= 0 *)
          - move=> _.
            case: (inlen{hr} \ult W64.of_int 56) => _ /= i1.
            - by apply ule_stop. (* the padding loop stops once its variant is <= 0 *)
            - by apply ule_stop. (* the padding loop stops once its variant is <= 0 *)
qed.

(* (SHA2-128) Termination: _blocks_1_ref always terminates. *)
lemma blocks_1_ref_terminates : islossless M._blocks_1_ref.
proof.
  proc. (* replace M._blocks_1_ref by its body *)
  sp.   (* move the leading assignments into the precondition *)

  if. (* one block or two *)

  (* if: nblocks = 1 *)
  - wp. call sha256_avx__sha256_compress_avx_terminates. (* SHA-256: sha256_compress_avx always terminates *)
    wp.

    while (true) (8 - t). (* the word loop: t counts up to 8 *)

    (* while: code in the word loop *)
    - move=> z. auto.
      move=> &hr [_ <-]. exact lt_incr. (* t grows by one, so the variant shrinks *)

    (* while: code before the word loop *)
    - auto. move=> &hr _ t0.
      exact lt_stop. (* the word loop stops once its variant is <= 0 *)

  (* if: nblocks <> 1 *)
  - wp. call sha256_avx2__sha256_compress_avx2_terminates. (* SHA-256: sha256_compress_avx2 always terminates *)
    wp.

    while (true) (16 - t). (* the word loop: t counts up to 16 *)

    (* while: code in the word loop *)
    - move=> z. auto.
      move=> &hr [_ <-]. exact lt_incr. (* t grows by one, so the variant shrinks *)

    (* while: code before the word loop *)
    - auto. move=> &hr _ t0.
      exact lt_stop. (* the word loop stops once its variant is <= 0 *)
qed.

(* (SHA2-128) Termination: sha256_hmac_outer__sha256 always terminates. *)
lemma sha256_hmac_outer__sha256_terminates : islossless M.sha256_hmac_outer__sha256.
proof.
  proc.                                                          (* replace M.sha256_hmac_outer__sha256 by its body *)
  wp. call store_ref_array_terminates.                           (* SHA-256: store_ref_array always terminates *)
  wp. call blocks_1_ref_terminates.                              (* SHA-256: blocks_1_ref always terminates *)
  wp. call sha256_hmac_outer____lastblocks_ref_array_terminates. (* SHA-256: sha256_hmac_outer____lastblocks_ref_array always terminates *)
  wp.

  while (true) (inc - i). (* loop 2: i counts up to inc *)

  (* while: code in loop 2 *)
  - move=> z.
    wp. call sha256_avx__sha256_compress_avx_terminates. (* SHA-256: sha256_avx__sha256_compress_avx always terminates *)
    auto. move=> &hr [_ <-] /=. exact lt_incr.           (* i grows by one, so the variant shrinks *)

  (* while: code before loop 2 *)
  - wp.

    while (true) (inc - i). (* loop 1: i counts up to inc *)

    (* while: code in loop 1 *)
    - move=> z.
      wp. call sha256_avx2__sha256_compress_avx2_terminates. (* SHA-256: sha256_avx2__sha256_compress_avx2 always terminates *)
      auto. move=> &hr [_ <-] /=. exact lt_incr.             (* i grows by one, so the variant shrinks *)

    (* while: code before loop 1 *)
    - wp. call initH_ref_terminates. (* SHA-256: initH_ref always terminates *)
      auto. move=> &hr _ /= i1. split.
      - exact lt_stop0.              (* loop 1 stops once its variant is <= 0 *)
      - move=> _ /= i2.
        exact lt_stop.               (* loop 2 stops once its variant is <= 0 *)
qed.

(* (SHA2-128) Termination: sha256_mgf1_msg__compress always terminates. *)
lemma sha256_mgf1_msg__compress_terminates : islossless M.sha256_mgf1_msg__compress.
proof.
  proc.                            (* replace M.sha256_mgf1_msg__compress by its body *)
  wp. call store_H_ref_terminates. (* SHA-256: store_H_ref always terminates *)
  wp.

  while (true) (64 - to_uint tr). (* loop 3: tr counts up to 64 *)

  (* while: code in loop 3 *)
  - move=> z.
    wp. call MAJ_ref_terminates.            (* SHA-256: MAJ_ref always terminates *)
    wp. call BSIG0_ref_terminates.          (* SHA-256: BSIG0_ref always terminates *)
    wp. call CH_ref_terminates.             (* SHA-256: CH_ref always terminates *)
    wp. call BSIG1_ref_terminates.          (* SHA-256: BSIG1_ref always terminates *)
    auto. move=> &hr [h <-] /=.
    apply (ult_incrc _ 64 1 _ _ _ h) => //. (* tr grows by one, so the variant shrinks *)

  (* while: code before loop 3 *)
  - wp. call load_H_ref_terminates. (* SHA-256: load_H_ref always terminates *)
    wp.

    while (true) (64 - t). (* loop 2: t counts up to 64 *)

    (* while: code in loop 2 *)
    - move=> z.
      wp. call Wt_ptr_ref_terminates.            (* SHA-256: Wt_ptr_ref always terminates *)
      auto. move=> &hr [_ <-] /=. exact lt_incr. (* t grows by one, so the variant shrinks *)

    (* while: code before loop 2 *)
    - wp.

      while (true) (16 - t). (* loop 1: t counts up to 16 *)

      (* while: code in loop 1 *)
      - move=> z. auto.
        move=> &hr [_ <-] /=. exact lt_incr. (* t grows by one, so the variant shrinks *)

      (* while: code before loop 1 *)
      - auto. move=> &hr _ /= t1. split.
        - exact lt_stop.        (* loop 1 stops once its variant is <= 0 *)
        - move=> _ /= t2. split.
          - exact lt_stop.      (* loop 2 stops once its variant is <= 0 *)
          - move=> _ /= tr3.
            by apply ult_stopc. (* loop 3 stops once its variant is <= 0 *)
qed.

(* (SHA2-128) Termination: sha256_mgf1_msg__absorb_fixed always terminates. *)
lemma sha256_mgf1_msg__absorb_fixed_terminates : islossless M.sha256_mgf1_msg__absorb_fixed.
proof.
  proc. (* replace M.sha256_mgf1_msg__absorb_fixed by its body *)

  while (true) (to_uint target - to_uint idx_W). (* the tail loop: idx_W counts up to target *)

  (* while: code in the tail loop *)
  - move=> z. auto.
    move=> &hr [h <-]. exact (ult_incr _ _ h). (* idx_W grows by one, so the variant shrinks *)

  (* while: code before the tail loop *)
  - wp.

    while (true) (to_uint in_len). (* the block loop: in_len counts down by 64 *)

    (* while: code in the block loop *)
    - move=> z.
      wp. call sha256_mgf1_msg__compress_terminates. (* SHA-256: compress always terminates *)

      while (true) (64 - to_uint idx_W). (* the byte loop: idx_W counts up to 64 *)

      (* while: code in the byte loop *)
      - move=> z0. auto.
        move=> &hr [h <-].
        apply (ult_incrc _ 64 1 _ _ _ h) => //. (* idx_W grows by one, so the variant shrinks *)

      (* while: code before the byte loop *)
      - auto. move=> &hr [h <-] idx0. split.
        - by apply ult_stopc.                (* the byte loop stops once its variant is <= 0 *)
        - move=> _.
          apply (ule_decr _ _ 64 _ h) => //. (* in_len shrinks by 64, so the variant shrinks *)

    (* while: code before the block loop *)
    - wp. sp.

      if. (* the prefix fills the current block *)

      (* if: avail <= in_len *)
      - wp. call sha256_mgf1_msg__compress_terminates. (* SHA-256: compress always terminates *)

        while (true) (64 - to_uint idx_W). (* the byte loop: idx_W counts up to 64 *)

        (* while: code in the byte loop *)
        - move=> z. auto.
          move=> &hr [h <-].
          apply (ult_incrc _ 64 1 _ _ _ h) => //. (* idx_W grows by one, so the variant shrinks *)

        (* while: code before the byte loop *)
        - auto. move=> &hr _ idx0. split.
          - by apply ult_stopc.  (* the byte loop stops once its variant is <= 0 *)
          - move=> _ idx1 len1. split.
            - by apply ule_stop. (* the block loop stops once its variant is <= 0 *)
            - move=> _ /= idx2.
              exact ult_stop.    (* the tail loop stops once its variant is <= 0 *)

      (* if: in_len < avail *)
      - auto. move=> &hr _ idx1 len1. split.
        - by apply ule_stop. (* the block loop stops once its variant is <= 0 *)
        - move=> _ /= idx2.
          exact ult_stop.    (* the tail loop stops once its variant is <= 0 *)
qed.

(* (SHA2-128) Termination: sha256_mgf1_msg__absorb_pointer always terminates. *)
lemma sha256_mgf1_msg__absorb_pointer_terminates : islossless M.sha256_mgf1_msg__absorb_pointer.
proof.
  proc. (* replace M.sha256_mgf1_msg__absorb_pointer by its body *)

  while (true) (to_uint target - to_uint idx_W). (* the tail loop: idx_W counts up to target *)

  (* while: code in the tail loop *)
  - move=> z. auto.
    move=> &hr [h <-]. exact (ult_incr _ _ h). (* idx_W grows by one, so the variant shrinks *)

  (* while: code before the tail loop *)
  - wp.

    while (true) (to_uint in_len). (* the block loop: in_len counts down by 64 *)

    (* while: code in the block loop *)
    - move=> z.
      wp. call sha256_mgf1_msg__compress_terminates. (* SHA-256: compress always terminates *)

      while (true) (64 - to_uint idx_W). (* the byte loop: idx_W counts up to 64 *)

      (* while: code in the byte loop *)
      - move=> z0. auto.
        move=> &hr [h <-].
        apply (ult_incrc _ 64 1 _ _ _ h) => //. (* idx_W grows by one, so the variant shrinks *)

      (* while: code before the byte loop *)
      - auto. move=> &hr [h <-] idx0. split.
        - by apply ult_stopc.                (* the byte loop stops once its variant is <= 0 *)
        - move=> _.
          apply (ule_decr _ _ 64 _ h) => //. (* in_len shrinks by 64, so the variant shrinks *)

    (* while: code before the block loop *)
    - wp.
      conseq (: _ ==> true). (* the stop conditions do not depend on the code *)
      - move=> &hr _ /= idx0 len0. split.
        - by apply ule_stop. (* the block loop stops once its variant is <= 0 *)
        - move=> _ idx1.
          exact ult_stop.    (* the tail loop stops once its variant is <= 0 *)
      - sp.

        if. (* the message fills the current block *)

        (* if: avail <= in_len *)
        - conseq (: true ==> true) => //.                (* drop the facts about in_len *)
          wp. call sha256_mgf1_msg__compress_terminates. (* SHA-256: compress always terminates *)

          while (true) (64 - to_uint idx_W). (* the byte loop: idx_W counts up to 64 *)

          (* while: code in the byte loop *)
          - move=> z. auto.
            move=> &hr [h <-].
            apply (ult_incrc _ 64 1 _ _ _ h) => //. (* idx_W grows by one, so the variant shrinks *)

          (* while: code before the byte loop *)
          - auto. move=> &hr _ idx0.
            by apply ult_stopc. (* the byte loop stops once its variant is <= 0 *)

        (* if: in_len < avail *)
        - by auto. (* only simple assignments remain *)
qed.

(* (SHA2-128) Termination: sha256_mgf1_msg__finish always terminates. *)
lemma sha256_mgf1_msg__finish_terminates : islossless M.sha256_mgf1_msg__finish.
proof.
  proc.                                      (* replace M.sha256_mgf1_msg__finish by its body *)
  call sha256_mgf1_msg__compress_terminates. (* SHA-256: compress always terminates *)

  while (true) (to_uint idx_W). (* the length loop: idx_W counts down to 56 *)

  (* while: code in the length loop *)
  - move=> z. auto.
    move=> &hr [h <-].
    apply (ule_decr _ _ 1 _ h) => //. (* idx_W shrinks by one, so the variant shrinks *)

  (* while: code before the length loop *)
  - wp.
    conseq (: _ ==> true). (* the stop condition does not depend on the code *)
    - move=> &hr _ idx0. split.
      - by apply ule_stop. (* the length loop stops once its variant is <= 0 *)
      - done.
    - seq 3 : true => //.  (* split after the separator byte *)

      (* seq: code up to the separator byte *)
      - sp.

        if. (* the separator byte fills the block *)

        (* if: idx_W = 64 *)
        - wp. call sha256_mgf1_msg__compress_terminates. (* SHA-256: compress always terminates *)
          by auto.

        (* if: idx_W <> 64 *)
        - by auto. (* only simple assignments remain *)

      (* seq: code after the separator byte *)
      - if. (* room for the length field *)

        (* if: idx_W < 56 *)
        - while (true) (56 - to_uint idx_W). (* the zero loop: idx_W counts up to 56 *)

          (* while: code in the zero loop *)
          - move=> z. auto.
            move=> &hr [h <-].
            apply (ult_incrc _ 56 1 _ _ _ h) => //. (* idx_W grows by one, so the variant shrinks *)

          (* while: code before the zero loop *)
          - auto. move=> &hr _ idx0.
            by apply ult_stopc. (* the zero loop stops once its variant is <= 0 *)

        (* if: 56 <= idx_W *)
        - while (true) (56 - to_uint idx_W). (* the zero loop of the next block: idx_W counts up to 56 *)

          (* while: code in the zero loop of the next block *)
          - move=> z. auto.
            move=> &hr [h <-].
            apply (ult_incrc _ 56 1 _ _ _ h) => //. (* idx_W grows by one, so the variant shrinks *)

          (* while: code before the zero loop of the next block *)
          - wp. call sha256_mgf1_msg__compress_terminates. (* SHA-256: compress always terminates *)

            while (true) (64 - to_uint idx_W). (* the zero loop: idx_W counts up to 64 *)

            (* while: code in the zero loop *)
            - move=> z. auto.
              move=> &hr [h <-].
              apply (ult_incrc _ 64 1 _ _ _ h) => //. (* idx_W grows by one, so the variant shrinks *)

            (* while: code before the zero loop *)
            - auto. move=> &hr _ idx0. split.
              - by apply ult_stopc. (* the zero loop stops once its variant is <= 0 *)
              - move=> _ idx1.
                by apply ult_stopc. (* the zero loop of the next block stops once its variant is <= 0 *)
qed.

(* (SHA2-128) Termination: sha256_mgf1_msg__sha256_absorb always terminates. *)
lemma sha256_mgf1_msg__sha256_absorb_terminates : islossless M.sha256_mgf1_msg__sha256_absorb.
proof.
  proc.                                                (* replace M.sha256_mgf1_msg__sha256_absorb by its body *)
  wp. call store_ref_array_terminates.                 (* SHA-256: store_ref_array always terminates *)
  wp. call sha256_mgf1_msg__finish_terminates.         (* SHA-256: finish always terminates *)
  wp. call sha256_mgf1_msg__absorb_pointer_terminates. (* SHA-256: absorb_pointer always terminates *)
  wp. call sha256_mgf1_msg__absorb_pointer_terminates. (* SHA-256: absorb_pointer always terminates *)
  wp.
  seq 15 : true => //.                                 (* split after the first length byte *)

  (* seq: code up to the first length byte *)
  - seq 14 : true => //. (* split before the first length byte *)

    (* seq: code before the first length byte *)
    - wp. call sha256_mgf1_msg__absorb_fixed_terminates. (* SHA-256: absorb_fixed always terminates *)
      wp. call initH_ref_terminates.                     (* SHA-256: initH_ref always terminates *)
      by auto.

    (* seq: the first length byte *)
    - if. (* the byte fills the block *)

      (* if: idx_W = 64 *)
      - wp. call sha256_mgf1_msg__compress_terminates. (* SHA-256: compress always terminates *)
        by auto.

      (* if: idx_W <> 64 *)
      - by auto. (* only simple assignments remain *)

  (* seq: code after the first length byte *)
  - sp.

    if. (* the second length byte fills the block *)

    (* if: idx_W = 64 *)
    - wp. call sha256_mgf1_msg__compress_terminates. (* SHA-256: compress always terminates *)
      by auto.

    (* if: idx_W <> 64 *)
    - by auto. (* only simple assignments remain *)
qed.

(* (SHA2-128) Termination: sha256_mgf1_seed____lastblocks_ref_array always terminates. *)
lemma sha256_mgf1_seed____lastblocks_ref_array_terminates : islossless M.sha256_mgf1_seed____lastblocks_ref_array.
proof.
  proc. (* replace M.sha256_mgf1_seed____lastblocks_ref_array by its body *)

  while (0 < to_uint j) (to_uint i). (* the padding loop: i counts down to j *)

  (* while: code in the padding loop *)
  - move=> z. auto.
    move=> &hr [[hj h] <-]. split.
    - exact hj.                   (* j stays positive *)
    - apply (ule_decr _ _ 1 _ h). (* i shrinks by one, so the variant shrinks *)
      split.
      - done.
      - move=> _. move: hj.
        by smt().                 (* 1 <= j *)

  (* while: code before the padding loop *)
  - wp.

    while (true) (to_uint inlen - to_uint i). (* the byte loop: i counts up to inlen *)

    (* while: code in the byte loop *)
    - move=> z. auto.
      move=> &hr [h <-]. exact (ult_incr _ _ h). (* i grows by one, so the variant shrinks *)

    (* while: code before the byte loop *)
    - wp.

      while (true) (32 - k). (* the clearing loop: k counts up to 32 *)

      (* while: code in the clearing loop *)
      - move=> z. auto.
        move=> &hr [_ <-]. exact lt_incr. (* k grows by one, so the variant shrinks *)

      (* while: code before the clearing loop *)
      - auto. move=> &hr _ k0. split.
        - exact lt_stop.         (* the clearing loop stops once its variant is <= 0 *)
        - move=> _ i0. split.
          - exact ult_stop.      (* the byte loop stops once its variant is <= 0 *)
          - move=> _.
            case: (inlen{hr} \ult W64.of_int 56) => _ /= i1.
            - by apply ule_stop. (* the padding loop stops once its variant is <= 0 *)
            - by apply ule_stop. (* the padding loop stops once its variant is <= 0 *)
qed.

(* (SHA2-128) Termination: sha256_mgf1_seed__sha256 always terminates. *)
lemma sha256_mgf1_seed__sha256_terminates : islossless M.sha256_mgf1_seed__sha256.
proof.
  proc.                                                         (* replace M.sha256_mgf1_seed__sha256 by its body *)
  wp. call store_ref_array_terminates.                          (* SHA-256: store_ref_array always terminates *)
  wp. call blocks_1_ref_terminates.                             (* SHA-256: blocks_1_ref always terminates *)
  wp. call sha256_mgf1_seed____lastblocks_ref_array_terminates. (* SHA-256: sha256_mgf1_seed____lastblocks_ref_array always terminates *)
  wp.

  while (true) (inc - i). (* loop 2: i counts up to inc *)

  (* while: code in loop 2 *)
  - move=> z.
    wp. call sha256_avx__sha256_compress_avx_terminates. (* SHA-256: sha256_avx__sha256_compress_avx always terminates *)
    auto. move=> &hr [_ <-] /=. exact lt_incr.           (* i grows by one, so the variant shrinks *)

  (* while: code before loop 2 *)
  - wp.

    while (true) (inc - i). (* loop 1: i counts up to inc *)

    (* while: code in loop 1 *)
    - move=> z.
      wp. call sha256_avx2__sha256_compress_avx2_terminates. (* SHA-256: sha256_avx2__sha256_compress_avx2 always terminates *)
      auto. move=> &hr [_ <-] /=. exact lt_incr.             (* i grows by one, so the variant shrinks *)

    (* while: code before loop 1 *)
    - wp. call initH_ref_terminates. (* SHA-256: initH_ref always terminates *)
      auto. move=> &hr _ /= i1. split.
      - exact lt_stop0.              (* loop 1 stops once its variant is <= 0 *)
      - move=> _ /= i2.
        exact lt_stop.               (* loop 2 stops once its variant is <= 0 *)
qed.

(* (SHA2-128) Termination: sha256_tl_1n___blocks_0_ref_array always terminates. *)
lemma sha256_tl_1n___blocks_0_ref_array_terminates : islossless M.sha256_tl_1n___blocks_0_ref_array.
proof.
  proc.                (* replace M.sha256_tl_1n___blocks_0_ref_array by its body *)
  wp.
  seq 11 : true => //. (* split after the loop over the 128-byte blocks *)

  (* seq: code up to the loop over the 128-byte blocks *)
  - sp.

    if. (* the message holds at least 128 bytes *)

    (* if: 128 <= inlen *)
    - conseq (: true ==> true) => //. (* drop the facts about inlen *)

      while (true) (to_uint inlen). (* the block loop: inlen counts down by 128 *)

      (* while: code in the block loop *)
      - move=> z.
        wp. call sha256_avx2__sha256_compress_avx2_terminates. (* SHA-256: sha256_compress_avx2 always terminates *)

        while (true) (16 - t). (* the word loop: t counts up to 16 *)

        (* while: code in the word loop *)
        - move=> z0. auto.
          move=> &hr [_ <-]. exact lt_incr. (* t grows by one, so the variant shrinks *)

        (* while: code before the word loop *)
        - auto. move=> &hr [h <-] t0. split.
          - exact lt_stop.                      (* the word loop stops once its variant is <= 0 *)
          - move=> _.
            apply (ule_decr _ _ 128 _ h) => //. (* inlen shrinks by 128, so the variant shrinks *)

      (* while: code before the block loop *)
      - auto. move=> &hr _ n0.
        by apply ule_stop. (* the block loop stops once its variant is <= 0 *)

    (* if: inlen < 128 *)
    - by auto. (* only simple assignments remain *)

  (* seq: code after the loop over the 128-byte blocks *)
  - if. (* a 64-byte block remains *)

    (* if: 64 <= inlen %% 128 *)
    - conseq (: true ==> true) => //.                      (* drop the facts about inlen *)
      wp. call sha256_avx__sha256_compress_avx_terminates. (* SHA-256: sha256_compress_avx always terminates *)

      while (true) (8 - t). (* the word loop: t counts up to 8 *)

      (* while: code in the word loop *)
      - move=> z. auto.
        move=> &hr [_ <-]. exact lt_incr. (* t grows by one, so the variant shrinks *)

      (* while: code before the word loop *)
      - auto. move=> &hr _ t0.
        exact lt_stop. (* the word loop stops once its variant is <= 0 *)

    (* if: inlen %% 128 < 64 *)
    - by auto. (* only simple assignments remain *)
qed.

(* (SHA2-128) Termination: sha256_tl_1n____lastblocks_ref_array always terminates. *)
lemma sha256_tl_1n____lastblocks_ref_array_terminates : islossless M.sha256_tl_1n____lastblocks_ref_array.
proof.
  proc. (* replace M.sha256_tl_1n____lastblocks_ref_array by its body *)

  while (0 < to_uint j) (to_uint i). (* the padding loop: i counts down to j *)

  (* while: code in the padding loop *)
  - move=> z. auto.
    move=> &hr [[hj h] <-]. split.
    - exact hj.                   (* j stays positive *)
    - apply (ule_decr _ _ 1 _ h). (* i shrinks by one, so the variant shrinks *)
      split.
      - done.
      - move=> _. move: hj.
        by smt().                 (* 1 <= j *)

  (* while: code before the padding loop *)
  - wp.

    while (true) (to_uint inlen - to_uint i). (* the byte loop: i counts up to inlen *)

    (* while: code in the byte loop *)
    - move=> z. auto.
      move=> &hr [h <-]. exact (ult_incr _ _ h). (* i grows by one, so the variant shrinks *)

    (* while: code before the byte loop *)
    - wp.

      while (true) (32 - k). (* the clearing loop: k counts up to 32 *)

      (* while: code in the clearing loop *)
      - move=> z. auto.
        move=> &hr [_ <-]. exact lt_incr. (* k grows by one, so the variant shrinks *)

      (* while: code before the clearing loop *)
      - auto. move=> &hr _ k0. split.
        - exact lt_stop.         (* the clearing loop stops once its variant is <= 0 *)
        - move=> _ i0. split.
          - exact ult_stop.      (* the byte loop stops once its variant is <= 0 *)
          - move=> _.
            case: (inlen{hr} \ult W64.of_int 56) => _ /= i1.
            - by apply ule_stop. (* the padding loop stops once its variant is <= 0 *)
            - by apply ule_stop. (* the padding loop stops once its variant is <= 0 *)
qed.

(* (SHA2-128) Termination: sha256_tl_1n__sha256_cached always terminates. *)
lemma sha256_tl_1n__sha256_cached_terminates : islossless M.sha256_tl_1n__sha256_cached.
proof.
  proc.                                                     (* replace M.sha256_tl_1n__sha256_cached by its body *)
  wp. call store_ref_array_terminates.                      (* SHA-256: store_ref_array always terminates *)
  wp. call blocks_1_ref_terminates.                         (* SHA-256: blocks_1_ref always terminates *)
  wp. call sha256_tl_1n____lastblocks_ref_array_terminates. (* SHA-256: sha256_tl_1n____lastblocks_ref_array always terminates *)
  wp. call sha256_tl_1n___blocks_0_ref_array_terminates.    (* SHA-256: sha256_tl_1n___blocks_0_ref_array always terminates *)
  wp.

  while (true) (8 - i). (* loop: i counts up to 8 *)

  (* while: code in loop *)
  - move=> z. auto.
    move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before loop *)
  - auto. move=> &hr _ /= i1.
    exact lt_stop. (* loop stops once its variant is <= 0 *)
qed.

(* (SHA2-128) Termination: sha256_tl_2n___blocks_0_ref_array always terminates. *)
lemma sha256_tl_2n___blocks_0_ref_array_terminates : islossless M.sha256_tl_2n___blocks_0_ref_array.
proof.
  proc.                (* replace M.sha256_tl_2n___blocks_0_ref_array by its body *)
  wp.
  seq 11 : true => //. (* split after the loop over the 128-byte blocks *)

  (* seq: code up to the loop over the 128-byte blocks *)
  - sp.

    if. (* the message holds at least 128 bytes *)

    (* if: 128 <= inlen *)
    - conseq (: true ==> true) => //. (* drop the facts about inlen *)

      while (true) (to_uint inlen). (* the block loop: inlen counts down by 128 *)

      (* while: code in the block loop *)
      - move=> z.
        wp. call sha256_avx2__sha256_compress_avx2_terminates. (* SHA-256: sha256_compress_avx2 always terminates *)

        while (true) (16 - t). (* the word loop: t counts up to 16 *)

        (* while: code in the word loop *)
        - move=> z0. auto.
          move=> &hr [_ <-]. exact lt_incr. (* t grows by one, so the variant shrinks *)

        (* while: code before the word loop *)
        - auto. move=> &hr [h <-] t0. split.
          - exact lt_stop.                      (* the word loop stops once its variant is <= 0 *)
          - move=> _.
            apply (ule_decr _ _ 128 _ h) => //. (* inlen shrinks by 128, so the variant shrinks *)

      (* while: code before the block loop *)
      - auto. move=> &hr _ n0.
        by apply ule_stop. (* the block loop stops once its variant is <= 0 *)

    (* if: inlen < 128 *)
    - by auto. (* only simple assignments remain *)

  (* seq: code after the loop over the 128-byte blocks *)
  - if. (* a 64-byte block remains *)

    (* if: 64 <= inlen %% 128 *)
    - conseq (: true ==> true) => //.                      (* drop the facts about inlen *)
      wp. call sha256_avx__sha256_compress_avx_terminates. (* SHA-256: sha256_compress_avx always terminates *)

      while (true) (8 - t). (* the word loop: t counts up to 8 *)

      (* while: code in the word loop *)
      - move=> z. auto.
        move=> &hr [_ <-]. exact lt_incr. (* t grows by one, so the variant shrinks *)

      (* while: code before the word loop *)
      - auto. move=> &hr _ t0.
        exact lt_stop. (* the word loop stops once its variant is <= 0 *)

    (* if: inlen %% 128 < 64 *)
    - by auto. (* only simple assignments remain *)
qed.

(* (SHA2-128) Termination: sha256_tl_2n____lastblocks_ref_array always terminates. *)
lemma sha256_tl_2n____lastblocks_ref_array_terminates : islossless M.sha256_tl_2n____lastblocks_ref_array.
proof.
  proc. (* replace M.sha256_tl_2n____lastblocks_ref_array by its body *)

  while (0 < to_uint j) (to_uint i). (* the padding loop: i counts down to j *)

  (* while: code in the padding loop *)
  - move=> z. auto.
    move=> &hr [[hj h] <-]. split.
    - exact hj.                   (* j stays positive *)
    - apply (ule_decr _ _ 1 _ h). (* i shrinks by one, so the variant shrinks *)
      split.
      - done.
      - move=> _. move: hj.
        by smt().                 (* 1 <= j *)

  (* while: code before the padding loop *)
  - wp.

    while (true) (to_uint inlen - to_uint i). (* the byte loop: i counts up to inlen *)

    (* while: code in the byte loop *)
    - move=> z. auto.
      move=> &hr [h <-]. exact (ult_incr _ _ h). (* i grows by one, so the variant shrinks *)

    (* while: code before the byte loop *)
    - wp.

      while (true) (32 - k). (* the clearing loop: k counts up to 32 *)

      (* while: code in the clearing loop *)
      - move=> z. auto.
        move=> &hr [_ <-]. exact lt_incr. (* k grows by one, so the variant shrinks *)

      (* while: code before the clearing loop *)
      - auto. move=> &hr _ k0. split.
        - exact lt_stop.         (* the clearing loop stops once its variant is <= 0 *)
        - move=> _ i0. split.
          - exact ult_stop.      (* the byte loop stops once its variant is <= 0 *)
          - move=> _.
            case: (inlen{hr} \ult W64.of_int 56) => _ /= i1.
            - by apply ule_stop. (* the padding loop stops once its variant is <= 0 *)
            - by apply ule_stop. (* the padding loop stops once its variant is <= 0 *)
qed.

(* (SHA2-128) Termination: sha256_tl_2n__sha256_cached always terminates. *)
lemma sha256_tl_2n__sha256_cached_terminates : islossless M.sha256_tl_2n__sha256_cached.
proof.
  proc.                                                     (* replace M.sha256_tl_2n__sha256_cached by its body *)
  wp. call store_ref_array_terminates.                      (* SHA-256: store_ref_array always terminates *)
  wp. call blocks_1_ref_terminates.                         (* SHA-256: blocks_1_ref always terminates *)
  wp. call sha256_tl_2n____lastblocks_ref_array_terminates. (* SHA-256: sha256_tl_2n____lastblocks_ref_array always terminates *)
  wp. call sha256_tl_2n___blocks_0_ref_array_terminates.    (* SHA-256: sha256_tl_2n___blocks_0_ref_array always terminates *)
  wp.

  while (true) (8 - i). (* loop: i counts up to 8 *)

  (* while: code in loop *)
  - move=> z. auto.
    move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before loop *)
  - auto. move=> &hr _ /= i1.
    exact lt_stop. (* loop stops once its variant is <= 0 *)
qed.

(* (SHA2-128) Termination: sha256_compress_wots___blocks_0_ref_array always terminates. *)
lemma sha256_compress_wots___blocks_0_ref_array_terminates : islossless M.sha256_compress_wots___blocks_0_ref_array.
proof.
  proc.                (* replace M.sha256_compress_wots___blocks_0_ref_array by its body *)
  wp.
  seq 11 : true => //. (* split after the loop over the 128-byte blocks *)

  (* seq: code up to the loop over the 128-byte blocks *)
  - sp.

    if. (* the message holds at least 128 bytes *)

    (* if: 128 <= inlen *)
    - conseq (: true ==> true) => //. (* drop the facts about inlen *)

      while (true) (to_uint inlen). (* the block loop: inlen counts down by 128 *)

      (* while: code in the block loop *)
      - move=> z.
        wp. call sha256_avx2__sha256_compress_avx2_terminates. (* SHA-256: sha256_compress_avx2 always terminates *)

        while (true) (16 - t). (* the word loop: t counts up to 16 *)

        (* while: code in the word loop *)
        - move=> z0. auto.
          move=> &hr [_ <-]. exact lt_incr. (* t grows by one, so the variant shrinks *)

        (* while: code before the word loop *)
        - auto. move=> &hr [h <-] t0. split.
          - exact lt_stop.                      (* the word loop stops once its variant is <= 0 *)
          - move=> _.
            apply (ule_decr _ _ 128 _ h) => //. (* inlen shrinks by 128, so the variant shrinks *)

      (* while: code before the block loop *)
      - auto. move=> &hr _ n0.
        by apply ule_stop. (* the block loop stops once its variant is <= 0 *)

    (* if: inlen < 128 *)
    - by auto. (* only simple assignments remain *)

  (* seq: code after the loop over the 128-byte blocks *)
  - if. (* a 64-byte block remains *)

    (* if: 64 <= inlen %% 128 *)
    - conseq (: true ==> true) => //.                      (* drop the facts about inlen *)
      wp. call sha256_avx__sha256_compress_avx_terminates. (* SHA-256: sha256_compress_avx always terminates *)

      while (true) (8 - t). (* the word loop: t counts up to 8 *)

      (* while: code in the word loop *)
      - move=> z. auto.
        move=> &hr [_ <-]. exact lt_incr. (* t grows by one, so the variant shrinks *)

      (* while: code before the word loop *)
      - auto. move=> &hr _ t0.
        exact lt_stop. (* the word loop stops once its variant is <= 0 *)

    (* if: inlen %% 128 < 64 *)
    - by auto. (* only simple assignments remain *)
qed.

(* (SHA2-128) Termination: sha256_compress_wots____lastblocks_ref_array always terminates. *)
lemma sha256_compress_wots____lastblocks_ref_array_terminates : islossless M.sha256_compress_wots____lastblocks_ref_array.
proof.
  proc. (* replace M.sha256_compress_wots____lastblocks_ref_array by its body *)

  while (0 < to_uint j) (to_uint i). (* the padding loop: i counts down to j *)

  (* while: code in the padding loop *)
  - move=> z. auto.
    move=> &hr [[hj h] <-]. split.
    - exact hj.                   (* j stays positive *)
    - apply (ule_decr _ _ 1 _ h). (* i shrinks by one, so the variant shrinks *)
      split.
      - done.
      - move=> _. move: hj.
        by smt().                 (* 1 <= j *)

  (* while: code before the padding loop *)
  - wp.

    while (true) (to_uint inlen - to_uint i). (* the byte loop: i counts up to inlen *)

    (* while: code in the byte loop *)
    - move=> z. auto.
      move=> &hr [h <-]. exact (ult_incr _ _ h). (* i grows by one, so the variant shrinks *)

    (* while: code before the byte loop *)
    - wp.

      while (true) (32 - k). (* the clearing loop: k counts up to 32 *)

      (* while: code in the clearing loop *)
      - move=> z. auto.
        move=> &hr [_ <-]. exact lt_incr. (* k grows by one, so the variant shrinks *)

      (* while: code before the clearing loop *)
      - auto. move=> &hr _ k0. split.
        - exact lt_stop.         (* the clearing loop stops once its variant is <= 0 *)
        - move=> _ i0. split.
          - exact ult_stop.      (* the byte loop stops once its variant is <= 0 *)
          - move=> _.
            case: (inlen{hr} \ult W64.of_int 56) => _ /= i1.
            - by apply ule_stop. (* the padding loop stops once its variant is <= 0 *)
            - by apply ule_stop. (* the padding loop stops once its variant is <= 0 *)
qed.

(* (SHA2-128) Termination: sha256_compress_wots__sha256_cached always terminates. *)
lemma sha256_compress_wots__sha256_cached_terminates : islossless M.sha256_compress_wots__sha256_cached.
proof.
  proc.                                                             (* replace M.sha256_compress_wots__sha256_cached by its body *)
  wp. call store_ref_array_terminates.                              (* SHA-256: store_ref_array always terminates *)
  wp. call blocks_1_ref_terminates.                                 (* SHA-256: blocks_1_ref always terminates *)
  wp. call sha256_compress_wots____lastblocks_ref_array_terminates. (* SHA-256: sha256_compress_wots____lastblocks_ref_array always terminates *)
  wp. call sha256_compress_wots___blocks_0_ref_array_terminates.    (* SHA-256: sha256_compress_wots___blocks_0_ref_array always terminates *)
  wp.

  while (true) (8 - i). (* loop: i counts up to 8 *)

  (* while: code in loop *)
  - move=> z. auto.
    move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before loop *)
  - auto. move=> &hr _ /= i1.
    exact lt_stop. (* loop stops once its variant is <= 0 *)
qed.

(* (SHA2-128) Termination: sha256_compress_fors___blocks_0_ref_array always terminates. *)
lemma sha256_compress_fors___blocks_0_ref_array_terminates : islossless M.sha256_compress_fors___blocks_0_ref_array.
proof.
  proc.                (* replace M.sha256_compress_fors___blocks_0_ref_array by its body *)
  wp.
  seq 11 : true => //. (* split after the loop over the 128-byte blocks *)

  (* seq: code up to the loop over the 128-byte blocks *)
  - sp.

    if. (* the message holds at least 128 bytes *)

    (* if: 128 <= inlen *)
    - conseq (: true ==> true) => //. (* drop the facts about inlen *)

      while (true) (to_uint inlen). (* the block loop: inlen counts down by 128 *)

      (* while: code in the block loop *)
      - move=> z.
        wp. call sha256_avx2__sha256_compress_avx2_terminates. (* SHA-256: sha256_compress_avx2 always terminates *)

        while (true) (16 - t). (* the word loop: t counts up to 16 *)

        (* while: code in the word loop *)
        - move=> z0. auto.
          move=> &hr [_ <-]. exact lt_incr. (* t grows by one, so the variant shrinks *)

        (* while: code before the word loop *)
        - auto. move=> &hr [h <-] t0. split.
          - exact lt_stop.                      (* the word loop stops once its variant is <= 0 *)
          - move=> _.
            apply (ule_decr _ _ 128 _ h) => //. (* inlen shrinks by 128, so the variant shrinks *)

      (* while: code before the block loop *)
      - auto. move=> &hr _ n0.
        by apply ule_stop. (* the block loop stops once its variant is <= 0 *)

    (* if: inlen < 128 *)
    - by auto. (* only simple assignments remain *)

  (* seq: code after the loop over the 128-byte blocks *)
  - if. (* a 64-byte block remains *)

    (* if: 64 <= inlen %% 128 *)
    - conseq (: true ==> true) => //.                      (* drop the facts about inlen *)
      wp. call sha256_avx__sha256_compress_avx_terminates. (* SHA-256: sha256_compress_avx always terminates *)

      while (true) (8 - t). (* the word loop: t counts up to 8 *)

      (* while: code in the word loop *)
      - move=> z. auto.
        move=> &hr [_ <-]. exact lt_incr. (* t grows by one, so the variant shrinks *)

      (* while: code before the word loop *)
      - auto. move=> &hr _ t0.
        exact lt_stop. (* the word loop stops once its variant is <= 0 *)

    (* if: inlen %% 128 < 64 *)
    - by auto. (* only simple assignments remain *)
qed.

(* (SHA2-128) Termination: sha256_compress_fors____lastblocks_ref_array always terminates. *)
lemma sha256_compress_fors____lastblocks_ref_array_terminates : islossless M.sha256_compress_fors____lastblocks_ref_array.
proof.
  proc. (* replace M.sha256_compress_fors____lastblocks_ref_array by its body *)

  while (0 < to_uint j) (to_uint i). (* the padding loop: i counts down to j *)

  (* while: code in the padding loop *)
  - move=> z. auto.
    move=> &hr [[hj h] <-]. split.
    - exact hj.                   (* j stays positive *)
    - apply (ule_decr _ _ 1 _ h). (* i shrinks by one, so the variant shrinks *)
      split.
      - done.
      - move=> _. move: hj.
        by smt().                 (* 1 <= j *)

  (* while: code before the padding loop *)
  - wp.

    while (true) (to_uint inlen - to_uint i). (* the byte loop: i counts up to inlen *)

    (* while: code in the byte loop *)
    - move=> z. auto.
      move=> &hr [h <-]. exact (ult_incr _ _ h). (* i grows by one, so the variant shrinks *)

    (* while: code before the byte loop *)
    - wp.

      while (true) (32 - k). (* the clearing loop: k counts up to 32 *)

      (* while: code in the clearing loop *)
      - move=> z. auto.
        move=> &hr [_ <-]. exact lt_incr. (* k grows by one, so the variant shrinks *)

      (* while: code before the clearing loop *)
      - auto. move=> &hr _ k0. split.
        - exact lt_stop.         (* the clearing loop stops once its variant is <= 0 *)
        - move=> _ i0. split.
          - exact ult_stop.      (* the byte loop stops once its variant is <= 0 *)
          - move=> _.
            case: (inlen{hr} \ult W64.of_int 56) => _ /= i1.
            - by apply ule_stop. (* the padding loop stops once its variant is <= 0 *)
            - by apply ule_stop. (* the padding loop stops once its variant is <= 0 *)
qed.

(* (SHA2-128) Termination: sha256_compress_fors__sha256_cached always terminates. *)
lemma sha256_compress_fors__sha256_cached_terminates : islossless M.sha256_compress_fors__sha256_cached.
proof.
  proc.                                                             (* replace M.sha256_compress_fors__sha256_cached by its body *)
  wp. call store_ref_array_terminates.                              (* SHA-256: store_ref_array always terminates *)
  wp. call blocks_1_ref_terminates.                                 (* SHA-256: blocks_1_ref always terminates *)
  wp. call sha256_compress_fors____lastblocks_ref_array_terminates. (* SHA-256: sha256_compress_fors____lastblocks_ref_array always terminates *)
  wp. call sha256_compress_fors___blocks_0_ref_array_terminates.    (* SHA-256: sha256_compress_fors___blocks_0_ref_array always terminates *)
  wp.

  while (true) (8 - i). (* loop: i counts up to 8 *)

  (* while: code in loop *)
  - move=> z. auto.
    move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before loop *)
  - auto. move=> &hr _ /= i1.
    exact lt_stop. (* loop stops once its variant is <= 0 *)
qed.

(* (SHA2-128) Termination: sha256_parallel__init_cache always terminates. *)
lemma sha256_parallel__init_cache_terminates : islossless M.sha256_parallel__init_cache.
proof.
  proc. (* replace M.sha256_parallel__init_cache by its body *)
  wp.

  while (true) (inc - i). (* loop 2: i counts up to inc *)

  (* while: code in loop 2 *)
  - move=> z. auto.
    move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before loop 2 *)
  - wp.

    while (true) (inc - i). (* loop 1: i counts up to inc *)

    (* while: code in loop 1 *)
    - move=> z. auto.
      move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

    (* while: code before loop 1 *)
    - auto. move=> &hr _ /= i1. split.
      - exact lt_stop. (* loop 1 stops once its variant is <= 0 *)
      - move=> _ /= i2.
        exact lt_stop. (* loop 2 stops once its variant is <= 0 *)
qed.

(* (SHA2-128) Termination: sha256_parallel_adrsc__pack_byte always terminates. *)
lemma sha256_parallel_adrsc__pack_byte_terminates : islossless M.sha256_parallel_adrsc__pack_byte.
proof.
  proc.    (* replace M.sha256_parallel_adrsc__pack_byte by its body *)
  by auto. (* only simple assignments remain *)
qed.

(* (SHA2-128) Termination: sha256_parallel_adrsc__pack_word always terminates. *)
lemma sha256_parallel_adrsc__pack_word_terminates : islossless M.sha256_parallel_adrsc__pack_word.
proof.
  proc.    (* replace M.sha256_parallel_adrsc__pack_word by its body *)
  by auto. (* only simple assignments remain *)
qed.

(* (SHA2-128) Termination: sha256_parallel__rotate always terminates. *)
lemma sha256_parallel__rotate_terminates : islossless M.sha256_parallel__rotate.
proof.
  proc.    (* replace M.sha256_parallel__rotate by its body *)
  by auto. (* only simple assignments remain *)
qed.

(* (SHA2-128) Termination: sha256_parallel__sigma0 always terminates. *)
lemma sha256_parallel__sigma0_terminates : islossless M.sha256_parallel__sigma0.
proof.
  proc.                                        (* replace M.sha256_parallel__sigma0 by its body *)
  wp. call sha256_parallel__rotate_terminates. (* SHA-256: sha256_parallel__rotate always terminates *)
  wp. call sha256_parallel__rotate_terminates. (* SHA-256: sha256_parallel__rotate always terminates *)
  by auto.                                     (* only simple assignments remain *)
qed.

(* (SHA2-128) Termination: sha256_parallel__sigma1 always terminates. *)
lemma sha256_parallel__sigma1_terminates : islossless M.sha256_parallel__sigma1.
proof.
  proc.                                        (* replace M.sha256_parallel__sigma1 by its body *)
  wp. call sha256_parallel__rotate_terminates. (* SHA-256: sha256_parallel__rotate always terminates *)
  wp. call sha256_parallel__rotate_terminates. (* SHA-256: sha256_parallel__rotate always terminates *)
  by auto.                                     (* only simple assignments remain *)
qed.

(* (SHA2-128) Termination: sha256_parallel__compute_word always terminates. *)
lemma sha256_parallel__compute_word_terminates : islossless M.sha256_parallel__compute_word.
proof.
  proc.                                        (* replace M.sha256_parallel__compute_word by its body *)
  wp. call sha256_parallel__sigma1_terminates. (* SHA-256: sha256_parallel__sigma1 always terminates *)
  wp. call sha256_parallel__sigma0_terminates. (* SHA-256: sha256_parallel__sigma0 always terminates *)
  by auto.                                     (* only simple assignments remain *)
qed.

(* (SHA2-128) Termination: sha256_parallel__complete_schedule always terminates. *)
lemma sha256_parallel__complete_schedule_terminates : islossless M.sha256_parallel__complete_schedule.
proof.
  proc. (* replace M.sha256_parallel__complete_schedule by its body *)
  wp.

  while (true) (64 - word_idx). (* loop: word_idx counts up to 64 *)

  (* while: code in loop *)
  - move=> z.
    wp. call sha256_parallel__compute_word_terminates. (* SHA-256: sha256_parallel__compute_word always terminates *)
    auto. move=> &hr [_ <-] /=. exact lt_incr.         (* word_idx grows by one, so the variant shrinks *)

  (* while: code before loop *)
  - auto. move=> &hr _ /= word_idx1.
    exact lt_stop. (* loop stops once its variant is <= 0 *)
qed.

(* (SHA2-128) Termination: sha256_parallel__choice always terminates. *)
lemma sha256_parallel__choice_terminates : islossless M.sha256_parallel__choice.
proof.
  proc.    (* replace M.sha256_parallel__choice by its body *)
  by auto. (* only simple assignments remain *)
qed.

(* (SHA2-128) Termination: sha256_parallel__Sigma1 always terminates. *)
lemma sha256_parallel__Sigma1_terminates : islossless M.sha256_parallel__Sigma1.
proof.
  proc.                                        (* replace M.sha256_parallel__Sigma1 by its body *)
  wp. call sha256_parallel__rotate_terminates. (* SHA-256: sha256_parallel__rotate always terminates *)
  wp. call sha256_parallel__rotate_terminates. (* SHA-256: sha256_parallel__rotate always terminates *)
  wp. call sha256_parallel__rotate_terminates. (* SHA-256: sha256_parallel__rotate always terminates *)
  by auto.                                     (* only simple assignments remain *)
qed.

(* (SHA2-128) Termination: sha256_parallel__majority always terminates. *)
lemma sha256_parallel__majority_terminates : islossless M.sha256_parallel__majority.
proof.
  proc.    (* replace M.sha256_parallel__majority by its body *)
  by auto. (* only simple assignments remain *)
qed.

(* (SHA2-128) Termination: sha256_parallel__Sigma0 always terminates. *)
lemma sha256_parallel__Sigma0_terminates : islossless M.sha256_parallel__Sigma0.
proof.
  proc.                                        (* replace M.sha256_parallel__Sigma0 by its body *)
  wp. call sha256_parallel__rotate_terminates. (* SHA-256: sha256_parallel__rotate always terminates *)
  wp. call sha256_parallel__rotate_terminates. (* SHA-256: sha256_parallel__rotate always terminates *)
  wp. call sha256_parallel__rotate_terminates. (* SHA-256: sha256_parallel__rotate always terminates *)
  by auto.                                     (* only simple assignments remain *)
qed.

(* (SHA2-128) Termination: sha256_parallel__round always terminates. *)
lemma sha256_parallel__round_terminates : islossless M.sha256_parallel__round.
proof.
  proc.                                          (* replace M.sha256_parallel__round by its body *)
  wp. call sha256_parallel__Sigma0_terminates.   (* SHA-256: sha256_parallel__Sigma0 always terminates *)
  wp. call sha256_parallel__majority_terminates. (* SHA-256: sha256_parallel__majority always terminates *)
  wp. call sha256_parallel__Sigma1_terminates.   (* SHA-256: sha256_parallel__Sigma1 always terminates *)
  wp. call sha256_parallel__choice_terminates.   (* SHA-256: sha256_parallel__choice always terminates *)
  by auto.                                       (* only simple assignments remain *)
qed.

(* (SHA2-128) Termination: sha256_parallel__compress always terminates. *)
lemma sha256_parallel__compress_terminates : islossless M.sha256_parallel__compress.
proof.
  proc. (* replace M.sha256_parallel__compress by its body *)
  wp.

  while (true) (inc - i). (* loop 4: i counts up to inc *)

  (* while: code in loop 4 *)
  - move=> z. auto.
    move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before loop 4 *)
  - wp.

    while (true) (inc - i). (* loop 3: i counts up to inc *)

    (* while: code in loop 3 *)
    - move=> z. auto.
      move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

    (* while: code before loop 3 *)
    - wp.

      while (true) (64 - round_nr). (* loop 2: round_nr counts up to 64 *)

      (* while: code in loop 2 *)
      - move=> z.
        wp. call sha256_parallel__round_terminates. (* SHA-256: sha256_parallel__round always terminates *)
        auto. move=> &hr [_ <-] /=. exact lt_incr.  (* round_nr grows by one, so the variant shrinks *)

      (* while: code before loop 2 *)
      - wp.

        while (true) (inc - i). (* loop 1: i counts up to inc *)

        (* while: code in loop 1 *)
        - move=> z. auto.
          move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

        (* while: code before loop 1 *)
        - wp. call sha256_parallel__complete_schedule_terminates. (* SHA-256: sha256_parallel__complete_schedule always terminates *)
          auto. move=> &hr _ /= i1. split.
          - exact lt_stop.                                        (* loop 1 stops once its variant is <= 0 *)
          - move=> _ /= round_nr2. split.
            - exact lt_stop.                                      (* loop 2 stops once its variant is <= 0 *)
            - move=> _ /= i3. split.
              - exact lt_stop.                                    (* loop 3 stops once its variant is <= 0 *)
              - move=> _ /= i4.
                exact lt_stop.                                    (* loop 4 stops once its variant is <= 0 *)
qed.

(* (SHA2-128) Termination: sha256_parallel_adrsc__absorb_fixed always terminates. *)
lemma sha256_parallel_adrsc__absorb_fixed_terminates : islossless M.sha256_parallel_adrsc__absorb_fixed.
proof.
  proc. (* replace M.sha256_parallel_adrsc__absorb_fixed by its body *)

  while (true) (inc - i). (* the state loop: i counts up to inc *)

  (* while: code in the state loop *)
  - move=> z. auto.
    move=> &hr [_ <-]. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before the state loop *)
  - wp.
    conseq (: _ ==> true). (* the stop condition does not depend on the code *)
    - move=> &hr _ /= i0.
      exact lt_stop.       (* the state loop stops once its variant is <= 0 *)
    - seq 13 : true => //. (* split after the whole blocks *)

      (* seq: code up to the whole blocks *)
      - seq 4 : true => //. (* split after the copy of the state *)

        (* seq: the copy of the state *)
        - while (true) (inc - i). (* the copy loop: i counts up to inc *)

          (* while: code in the copy loop *)
          - move=> z. auto.
            move=> &hr [_ <-]. exact lt_incr. (* i grows by one, so the variant shrinks *)

          (* while: code before the copy loop *)
          - auto. move=> &hr _ /= i0.
            exact lt_stop. (* the copy loop stops once its variant is <= 0 *)

        (* seq: the whole blocks *)
        - sp.

          if. (* the input fills the current block *)

          (* if: avail_byte_nr <= in_byte_nr *)
          - wp.

            while (true) (to_uint in_byte_nr). (* the block loop: in_byte_nr counts down by 64 *)

            (* while: code in the block loop *)
            - move=> z.
              wp. call sha256_parallel__compress_terminates. (* SHA-256: compress always terminates *)

              while (true) (inc - i). (* the word loop: i counts up to inc *)

              (* while: code in the word loop *)
              - move=> z0.
                wp. call sha256_parallel_adrsc__pack_word_terminates. (* SHA-256: pack_word always terminates *)
                auto. move=> &hr [_ <-]. exact lt_incr.               (* i grows by one, so the variant shrinks *)

              (* while: code before the word loop *)
              - auto. move=> &hr [h <-] /= i0. split.
                - exact lt_stop.                     (* the word loop stops once its variant is <= 0 *)
                - move=> _.
                  apply (ule_decr _ _ 64 _ h) => //. (* in_byte_nr shrinks by 64, so the variant shrinks *)

            (* while: code before the block loop *)
            - conseq (: _ ==> true).                           (* the stop condition does not depend on the code *)
              - move=> &hr _ n0. split.
                - by apply ule_stop.                           (* the block loop stops once its variant is <= 0 *)
                - done.
              - wp. call sha256_parallel__compress_terminates. (* SHA-256: compress always terminates *)

                while (true) (16 - to_uint idx_word). (* the word loop: idx_word counts up to 16 *)

                (* while: code in the word loop *)
                - move=> z.
                  wp. call sha256_parallel_adrsc__pack_word_terminates. (* SHA-256: pack_word always terminates *)
                  auto. move=> &hr [h <-].
                  apply (ult_incrc _ 16 1 _ _ _ h) => //.               (* idx_word grows by one, so the variant shrinks *)

                (* while: code before the word loop *)
                - conseq (: _ ==> true). (* the stop condition does not depend on the code *)
                  - move=> &hr _ w0. move: w0.
                    move=> /= w0.
                    by apply ult_stopc.  (* the word loop stops once its variant is <= 0 *)

                  - if. (* a partly filled word *)

                    (* if: idx_byte <> 0 *)
                    - wp.

                      while (true) (4 - to_uint idx_byte). (* the byte loop: idx_byte counts up to 4 *)

                      (* while: code in the byte loop *)
                      - move=> z.
                        wp. call sha256_parallel_adrsc__pack_byte_terminates. (* SHA-256: pack_byte always terminates *)
                        auto. move=> &hr [h <-].
                        apply (ult_incrc _ 4 1 _ _ _ h) => //. (* idx_byte grows by one, so the variant shrinks *)

                      (* while: code before the byte loop *)
                      - auto. move=> &hr _ b0.
                        by apply ult_stopc. (* the byte loop stops once its variant is <= 0 *)

                    (* if: idx_byte = 0 *)
                    - by auto. (* only simple assignments remain *)

          (* if: in_byte_nr < avail_byte_nr *)
          - by auto. (* only simple assignments remain *)

      (* seq: code after the whole blocks *)
      - if. (* input bytes remain *)

        (* if: 0 < in_byte_nr *)
        - seq 3 : true => //. (* split after the whole words *)

          (* seq: code up to the whole words *)
          - sp.

            if. (* the bytes fill the current word *)

            (* if: target <= in_byte_nr *)
            - while (true) (to_uint in_byte_nr). (* the word loop: in_byte_nr counts down by 4 *)

              (* while: code in the word loop *)
              - move=> z.
                wp. call sha256_parallel_adrsc__pack_word_terminates. (* SHA-256: pack_word always terminates *)
                auto. move=> &hr [h <-].
                apply (ule_decr _ _ 4 _ h) => //.                     (* in_byte_nr shrinks by 4, so the variant shrinks *)

              (* while: code before the word loop *)
              - conseq (: _ ==> true). (* the stop condition does not depend on the code *)
                - move=> &hr _ /= n0.
                  by apply ule_stop.   (* the word loop stops once its variant is <= 0 *)

                - if. (* a partly filled word *)

                  (* if: idx_byte <> 0 *)
                  - wp.

                    while (true) (4 - to_uint idx_byte). (* the byte loop: idx_byte counts up to 4 *)

                    (* while: code in the byte loop *)
                    - move=> z.
                      wp. call sha256_parallel_adrsc__pack_byte_terminates. (* SHA-256: pack_byte always terminates *)
                      auto. move=> &hr [h <-].
                      apply (ult_incrc _ 4 1 _ _ _ h) => //. (* idx_byte grows by one, so the variant shrinks *)

                    (* while: code before the byte loop *)
                    - auto. move=> &hr _ b0.
                      by apply ult_stopc. (* the byte loop stops once its variant is <= 0 *)

                  (* if: idx_byte = 0 *)
                  - by auto. (* only simple assignments remain *)

            (* if: in_byte_nr < target *)
            - by auto. (* only simple assignments remain *)

          (* seq: the last bytes *)
          - if. (* a last partial word *)

            (* if: 0 < in_byte_nr *)
            - wp.

              while (true) (to_uint target - to_uint idx_byte). (* the byte loop: idx_byte counts up to target *)

              (* while: code in the byte loop *)
              - move=> z.
                wp. call sha256_parallel_adrsc__pack_byte_terminates. (* SHA-256: pack_byte always terminates *)
                auto. move=> &hr [h <-].
                exact (ult_incr _ _ h).                               (* idx_byte grows by one, so the variant shrinks *)

              (* while: code before the byte loop *)
              - auto. move=> &hr _ b0 idx0.
                exact ult_stop. (* the byte loop stops once its variant is <= 0 *)

            (* if: in_byte_nr = 0 *)
            - by auto. (* only simple assignments remain *)

        (* if: in_byte_nr = 0 *)
        - by auto. (* only simple assignments remain *)
qed.

(* (SHA2-128) Termination: sha256_parallel_n__pack_byte always terminates. *)
lemma sha256_parallel_n__pack_byte_terminates : islossless M.sha256_parallel_n__pack_byte.
proof.
  proc.    (* replace M.sha256_parallel_n__pack_byte by its body *)
  by auto. (* only simple assignments remain *)
qed.

(* (SHA2-128) Termination: sha256_parallel_n__pack_word always terminates. *)
lemma sha256_parallel_n__pack_word_terminates : islossless M.sha256_parallel_n__pack_word.
proof.
  proc.    (* replace M.sha256_parallel_n__pack_word by its body *)
  by auto. (* only simple assignments remain *)
qed.

(* (SHA2-128) Termination: sha256_parallel_n__absorb_fixed always terminates. *)
lemma sha256_parallel_n__absorb_fixed_terminates : islossless M.sha256_parallel_n__absorb_fixed.
proof.
  proc. (* replace M.sha256_parallel_n__absorb_fixed by its body *)

  while (true) (inc - i). (* the state loop: i counts up to inc *)

  (* while: code in the state loop *)
  - move=> z. auto.
    move=> &hr [_ <-]. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before the state loop *)
  - wp.
    conseq (: _ ==> true). (* the stop condition does not depend on the code *)
    - move=> &hr _ /= i0.
      exact lt_stop.       (* the state loop stops once its variant is <= 0 *)
    - seq 13 : true => //. (* split after the whole blocks *)

      (* seq: code up to the whole blocks *)
      - seq 4 : true => //. (* split after the copy of the state *)

        (* seq: the copy of the state *)
        - while (true) (inc - i). (* the copy loop: i counts up to inc *)

          (* while: code in the copy loop *)
          - move=> z. auto.
            move=> &hr [_ <-]. exact lt_incr. (* i grows by one, so the variant shrinks *)

          (* while: code before the copy loop *)
          - auto. move=> &hr _ /= i0.
            exact lt_stop. (* the copy loop stops once its variant is <= 0 *)

        (* seq: the whole blocks *)
        - sp.

          if. (* the input fills the current block *)

          (* if: avail_byte_nr <= in_byte_nr *)
          - wp.

            while (true) (to_uint in_byte_nr). (* the block loop: in_byte_nr counts down by 64 *)

            (* while: code in the block loop *)
            - move=> z.
              wp. call sha256_parallel__compress_terminates. (* SHA-256: compress always terminates *)

              while (true) (inc - i). (* the word loop: i counts up to inc *)

              (* while: code in the word loop *)
              - move=> z0.
                wp. call sha256_parallel_n__pack_word_terminates. (* SHA-256: pack_word always terminates *)
                auto. move=> &hr [_ <-]. exact lt_incr.           (* i grows by one, so the variant shrinks *)

              (* while: code before the word loop *)
              - auto. move=> &hr [h <-] /= i0. split.
                - exact lt_stop.                     (* the word loop stops once its variant is <= 0 *)
                - move=> _.
                  apply (ule_decr _ _ 64 _ h) => //. (* in_byte_nr shrinks by 64, so the variant shrinks *)

            (* while: code before the block loop *)
            - conseq (: _ ==> true).                           (* the stop condition does not depend on the code *)
              - move=> &hr _ n0. split.
                - by apply ule_stop.                           (* the block loop stops once its variant is <= 0 *)
                - done.
              - wp. call sha256_parallel__compress_terminates. (* SHA-256: compress always terminates *)

                while (true) (16 - to_uint idx_word). (* the word loop: idx_word counts up to 16 *)

                (* while: code in the word loop *)
                - move=> z.
                  wp. call sha256_parallel_n__pack_word_terminates. (* SHA-256: pack_word always terminates *)
                  auto. move=> &hr [h <-].
                  apply (ult_incrc _ 16 1 _ _ _ h) => //.           (* idx_word grows by one, so the variant shrinks *)

                (* while: code before the word loop *)
                - conseq (: _ ==> true). (* the stop condition does not depend on the code *)
                  - move=> &hr _ w0. move: w0.
                    move=> /= w0.
                    by apply ult_stopc.  (* the word loop stops once its variant is <= 0 *)

                  - if. (* a partly filled word *)

                    (* if: idx_byte <> 0 *)
                    - wp.

                      while (true) (4 - to_uint idx_byte). (* the byte loop: idx_byte counts up to 4 *)

                      (* while: code in the byte loop *)
                      - move=> z.
                        wp. call sha256_parallel_n__pack_byte_terminates. (* SHA-256: pack_byte always terminates *)
                        auto. move=> &hr [h <-].
                        apply (ult_incrc _ 4 1 _ _ _ h) => //. (* idx_byte grows by one, so the variant shrinks *)

                      (* while: code before the byte loop *)
                      - auto. move=> &hr _ b0.
                        by apply ult_stopc. (* the byte loop stops once its variant is <= 0 *)

                    (* if: idx_byte = 0 *)
                    - by auto. (* only simple assignments remain *)

          (* if: in_byte_nr < avail_byte_nr *)
          - by auto. (* only simple assignments remain *)

      (* seq: code after the whole blocks *)
      - if. (* input bytes remain *)

        (* if: 0 < in_byte_nr *)
        - seq 3 : true => //. (* split after the whole words *)

          (* seq: code up to the whole words *)
          - sp.

            if. (* the bytes fill the current word *)

            (* if: target <= in_byte_nr *)
            - while (true) (to_uint in_byte_nr). (* the word loop: in_byte_nr counts down by 4 *)

              (* while: code in the word loop *)
              - move=> z.
                wp. call sha256_parallel_n__pack_word_terminates. (* SHA-256: pack_word always terminates *)
                auto. move=> &hr [h <-].
                apply (ule_decr _ _ 4 _ h) => //.                 (* in_byte_nr shrinks by 4, so the variant shrinks *)

              (* while: code before the word loop *)
              - conseq (: _ ==> true). (* the stop condition does not depend on the code *)
                - move=> &hr _ /= n0.
                  by apply ule_stop.   (* the word loop stops once its variant is <= 0 *)

                - if. (* a partly filled word *)

                  (* if: idx_byte <> 0 *)
                  - wp.

                    while (true) (4 - to_uint idx_byte). (* the byte loop: idx_byte counts up to 4 *)

                    (* while: code in the byte loop *)
                    - move=> z.
                      wp. call sha256_parallel_n__pack_byte_terminates. (* SHA-256: pack_byte always terminates *)
                      auto. move=> &hr [h <-].
                      apply (ult_incrc _ 4 1 _ _ _ h) => //.            (* idx_byte grows by one, so the variant shrinks *)

                    (* while: code before the byte loop *)
                    - auto. move=> &hr _ b0.
                      by apply ult_stopc. (* the byte loop stops once its variant is <= 0 *)

                  (* if: idx_byte = 0 *)
                  - by auto. (* only simple assignments remain *)

            (* if: in_byte_nr < target *)
            - by auto. (* only simple assignments remain *)

          (* seq: the last bytes *)
          - if. (* a last partial word *)

            (* if: 0 < in_byte_nr *)
            - wp.

              while (true) (to_uint target - to_uint idx_byte). (* the byte loop: idx_byte counts up to target *)

              (* while: code in the byte loop *)
              - move=> z.
                wp. call sha256_parallel_n__pack_byte_terminates. (* SHA-256: pack_byte always terminates *)
                auto. move=> &hr [h <-].
                exact (ult_incr _ _ h).                           (* idx_byte grows by one, so the variant shrinks *)

              (* while: code before the byte loop *)
              - auto. move=> &hr _ b0 idx0.
                exact ult_stop. (* the byte loop stops once its variant is <= 0 *)

            (* if: in_byte_nr = 0 *)
            - by auto. (* only simple assignments remain *)

        (* if: in_byte_nr = 0 *)
        - by auto. (* only simple assignments remain *)
qed.

(* (SHA2-128) Termination: sha256_parallel__unpack_state always terminates. *)
lemma sha256_parallel__unpack_state_terminates : islossless M.sha256_parallel__unpack_state.
proof.
  proc. (* replace M.sha256_parallel__unpack_state by its body *)
  wp.

  while (true) (inc - i). (* loop: i counts up to inc *)

  (* while: code in loop *)
  - move=> z. auto.
    move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before loop *)
  - auto. move=> &hr _ /= i1.
    exact lt_stop. (* loop stops once its variant is <= 0 *)
qed.

(* (SHA2-128) Termination: sha256_parallel__finalise always terminates. *)
lemma sha256_parallel__finalise_terminates : islossless M.sha256_parallel__finalise.
proof.
  proc.                                              (* replace M.sha256_parallel__finalise by its body *)
  wp. call sha256_parallel__unpack_state_terminates. (* SHA-256: unpack_state always terminates *)
  call sha256_parallel__compress_terminates.         (* SHA-256: compress always terminates *)
  wp.
  seq 15 : true => //.                               (* split before the compression of a full block *)

  (* seq: code before the compression of a full block *)
  - wp.

    while (true) (inc - i). (* the copy loop: i counts up to inc *)

    (* while: code in the copy loop *)
    - move=> z. auto.
      move=> &hr [_ <-]. exact lt_incr. (* i grows by one, so the variant shrinks *)

    (* while: code before the copy loop *)
    - auto. move=> &hr _ /= i0.
      exact lt_stop. (* the copy loop stops once its variant is <= 0 *)

  (* seq: the compression of a full block *)
  - if. (* no room for the length *)

    (* if: 14 < idx_word *)
    - call sha256_parallel__compress_terminates. (* SHA-256: compress always terminates *)
      by auto.

    (* if: idx_word <= 14 *)
    - by auto. (* only simple assignments remain *)
qed.

(* (SHA2-128) Termination: __adrsc_set_tree_index always terminates. *)
lemma adrsc_set_tree_index_terminates : islossless M.__adrsc_set_tree_index.
proof.
  proc.    (* replace M.__adrsc_set_tree_index by its body *)
  by auto. (* only simple assignments remain *)
qed.

(* (SHA2-128) Termination: init_cache always terminates. *)
lemma init_cache_terminates : islossless M.init_cache.
proof.
  proc.                                                      (* replace M.init_cache by its body *)
  wp. call sha256_firstblock__sha256_initH_cache_terminates. (* SHA-256: sha256_firstblock__sha256_initH_cache always terminates *)
  by auto.                                                   (* only simple assignments remain *)
qed.

(* ------------------------------------------------------------------ *)
(* Section 10 / 11.2: PRF_msg(SK.prf, opt_rand, M') with M' = toByte(0, 1)
   || toByte(|ctx|, 1) || ctx || M read from memory: the randomizer R of
   Algorithm 19 line 3. SHAKE256 for SHAKE, HMAC-SHA-256 (n = 16) or HMAC-
   SHA-512 (n = 24, 32) for SHA2. *)

(* (SHA2-128) Termination: pRF_msg always terminates. *)
lemma pRF_msg_terminates : islossless M.pRF_msg.
proof.
  proc.                                                 (* replace M.pRF_msg by its body *)
  wp. call Misc.copy_nbytes_terminates.                 (* MISC: copy_nbytes always terminates *)
  wp. call sha256_hmac_outer__sha256_terminates.        (* SHA-256: sha256_hmac_outer__sha256 always terminates *)
  wp. call sha256_hmac_inner__sha256_absorb_terminates. (* SHA-256: sha256_hmac_inner__sha256_absorb always terminates *)
  wp. call Misc.copy_nbytes_terminates.                 (* MISC: copy_nbytes always terminates *)
  wp.

  while (true) (inc - i). (* loop 3: i counts up to inc *)

  (* while: code in loop 3 *)
  - move=> z. auto.
    move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before loop 3 *)
  - wp.

    while (true) (inc - i). (* loop 2: i counts up to inc *)

    (* while: code in loop 2 *)
    - move=> z. auto.
      move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

    (* while: code before loop 2 *)
    - wp.

      while (true) (64 - i). (* loop 1: i counts up to 64 *)

      (* while: code in loop 1 *)
      - move=> z. auto.
        move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

      (* while: code before loop 1 *)
      - wp. call Misc.copy_nbytes_terminates. (* MISC: copy_nbytes always terminates *)
        auto. move=> &hr _ /= i1. split.
        - exact lt_stop.                      (* loop 1 stops once its variant is <= 0 *)
        - move=> _ /= i2. split.
          - exact lt_stop.                    (* loop 2 stops once its variant is <= 0 *)
          - move=> _ /= i3.
            exact lt_stop.                    (* loop 3 stops once its variant is <= 0 *)
qed.

(* (SHA2-128) Termination: __PRF_msg always terminates. *)
lemma PRF_msg_terminates : islossless M.__PRF_msg.
proof.
  proc.                    (* replace M.__PRF_msg by its body *)
  wp.                      (* remove the trailing simple assignments *)
  call pRF_msg_terminates. (* M.pRF_msg always terminates *)
  by auto.                 (* only simple assignments remain *)
qed.

(* (SHA2-128) Correctness: if __PRF_msg terminates, its result is the one of
   the specification (partial correctness).

   Implementation: M.__PRF_msg (Jasmin).
   Specification:  PRF_msg (FIPS205_Hash). *)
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

(* (SHA2-128) Completeness: __PRF_msg always terminates, with the result of
   the specification (total correctness: PRF_msg_terminates and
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
proof.
  by conseq PRF_msg_terminates (PRF_msg_correct _sk_prf _opt_rand _msg).
qed.

(* ------------------------------------------------------------------ *)
(* Section 10 / 11.2: H_msg(R, PK.seed, PK.root, M'), the m-byte digest of
   Algorithms 19 and 20 (line 5 resp. 8): SHAKE256 for SHAKE, MGF1-SHA-256
   (n = 16) or MGF1-SHA-512 (n = 24, 32) of a SHA-2 digest for SHA2. *)

(* (SHA2-128) Termination: h_msg always terminates. *)
lemma h_msg_terminates : islossless M.h_msg.
proof.
  proc. (* replace M.h_msg by its body *)
  wp.

  while (true) (spx_m - i). (* loop 3: i counts up to spx_m *)

  (* while: code in loop 3 *)
  - move=> z. auto.
    move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before loop 3 *)
  - wp.

    while (true) (inc - hash_nr). (* loop 2: hash_nr counts up to inc *)

    (* while: code in loop 2 *)
    - move=> z.
      wp. call sha256_mgf1_seed__sha256_terminates. (* SHA-256: sha256_mgf1_seed__sha256 always terminates *)
      auto. move=> &hr [_ <-] /=. exact lt_incr.    (* hash_nr grows by one, so the variant shrinks *)

    (* while: code before loop 2 *)
    - wp.

      while (true) (3 - i). (* loop 1: i counts up to 3 *)

      (* while: code in loop 1 *)
      - move=> z. auto.
        move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

      (* while: code before loop 1 *)
      - wp. call sha256_mgf1_msg__sha256_absorb_terminates. (* SHA-256: sha256_mgf1_msg__sha256_absorb always terminates *)
        wp. call Misc.copy_nbytes_terminates.               (* MISC: copy_nbytes always terminates *)
        wp. call Misc.copy_nbytes_terminates.               (* MISC: copy_nbytes always terminates *)
        wp. call Misc.copy_nbytes_terminates.               (* MISC: copy_nbytes always terminates *)
        wp. call Misc.copy_nbytes_terminates.               (* MISC: copy_nbytes always terminates *)
        wp. call Misc.copy_nbytes_terminates.               (* MISC: copy_nbytes always terminates *)
        auto. move=> &hr _ /= i1. split.
        - exact lt_stop.                                    (* loop 1 stops once its variant is <= 0 *)
        - move=> _ /= hash_nr2. split.
          - exact lt_stop.                                  (* loop 2 stops once its variant is <= 0 *)
          - move=> _ /= i3.
            exact lt_stop.                                  (* loop 3 stops once its variant is <= 0 *)
qed.

(* (SHA2-128) Termination: __H_msg always terminates. *)
lemma H_msg_terminates : islossless M.__H_msg.
proof.
  proc.                  (* replace M.__H_msg by its body *)
  wp.                    (* remove the trailing simple assignments *)
  call h_msg_terminates. (* M.h_msg always terminates *)
  by auto.               (* only simple assignments remain *)
qed.

(* (SHA2-128) Correctness: if __H_msg terminates, its result is the one of
   the specification (partial correctness).

   Implementation: M.__H_msg (Jasmin).
   Specification:  H_msg (FIPS205_Hash). *)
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

(* (SHA2-128) Completeness: __H_msg always terminates, with the result of the
   specification (total correctness: H_msg_terminates and H_msg_correct
   together). *)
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
proof.
  by conseq H_msg_terminates (H_msg_correct _r _pk_seed _pk_root _msg).
qed.

(* ------------------------------------------------------------------ *)
(* Section 10 / 11.2: PRF(PK.seed, SK.seed, ADRS): the n-byte secret values
   of WOTS+ (Algorithms 6 and 7) and FORS (Algorithm 14). *)

(* (SHA2-128) Termination: pRF always terminates. *)
lemma pRF_terminates : islossless M.pRF.
proof.
  proc.                                            (* replace M.pRF by its body *)
  wp. call Misc.copy_nbytes_terminates.            (* MISC: copy_nbytes always terminates *)
  wp. call sha256_tl_1n__sha256_cached_terminates. (* SHA-256: sha256_tl_1n__sha256_cached always terminates *)
  wp. call Misc.copy_nbytes_terminates.            (* MISC: copy_nbytes always terminates *)
  wp. call Adrs.adrs_compress_terminates.          (* ADRS: adrs_compress always terminates *)
  by auto.                                         (* only simple assignments remain *)
qed.

(* (SHA2-128) Termination: __PRF always terminates. *)
lemma PRF_terminates : islossless M.__PRF.
proof.
  proc.                (* replace M.__PRF by its body *)
  wp.                  (* remove the trailing simple assignments *)
  call pRF_terminates. (* M.pRF always terminates *)
  by auto.             (* only simple assignments remain *)
qed.

(* (SHA2-128) Correctness: if __PRF terminates, its result is the one of the
   specification (partial correctness).

   Implementation: M.__PRF (Jasmin).
   Specification:  PRF (FIPS205_Hash). *)
lemma PRF_correct (_pk_seed _sk_seed : bytes) (_a : adrs) :
  hoare [ M.__PRF :
       cache_ok _pk_seed h_cache
    /\ to_list skseed = _sk_seed
    /\ adrs_of adrs = _a
    ==>
       to_list res = PRF R.p _pk_seed _sk_seed _a ].
proof. admit. qed.

(* (SHA2-128) Completeness: __PRF always terminates, with the result of the
   specification (total correctness: PRF_terminates and PRF_correct
   together). *)
lemma PRF_complete (_pk_seed _sk_seed : bytes) (_a : adrs) :
  phoare [ M.__PRF :
       cache_ok _pk_seed h_cache
    /\ to_list skseed = _sk_seed
    /\ adrs_of adrs = _a
    ==>
       to_list res = PRF R.p _pk_seed _sk_seed _a ] = 1%r.
proof.
  by conseq PRF_terminates (PRF_correct _pk_seed _sk_seed _a).
qed.

(* ------------------------------------------------------------------ *)
(* Section 10 / 11.2: F(PK.seed, ADRS, M_1), the n-byte chaining function of
   WOTS+ (Algorithm 5) and the FORS leaves (Algorithms 15 and 17). The input
   M_1 is the initial content of out (the function hashes in place). *)

(* (SHA2-128) Termination: f always terminates. *)
lemma f_terminates : islossless M.f.
proof.
  proc.                                            (* replace M.f by its body *)
  wp. call Misc.copy_nbytes_terminates.            (* MISC: copy_nbytes always terminates *)
  wp. call sha256_tl_1n__sha256_cached_terminates. (* SHA-256: sha256_tl_1n__sha256_cached always terminates *)
  wp. call Misc.copy_nbytes_terminates.            (* MISC: copy_nbytes always terminates *)
  wp. call Adrs.adrs_compress_terminates.          (* ADRS: adrs_compress always terminates *)
  by auto.                                         (* only simple assignments remain *)
qed.

(* (SHA2-128) Termination: __F always terminates. *)
lemma F_terminates : islossless M.__F.
proof.
  proc.              (* replace M.__F by its body *)
  wp.                (* remove the trailing simple assignments *)
  call f_terminates. (* M.f always terminates *)
  by auto.           (* only simple assignments remain *)
qed.

(* (SHA2-128) Correctness: if __F terminates, its result is the one of the
   specification (partial correctness).

   Implementation: M.__F (Jasmin).
   Specification:  F (FIPS205_Hash). *)
lemma F_correct (_pk_seed : bytes) (_a : adrs) (_m1 : bytes) :
  hoare [ M.__F :
       cache_ok _pk_seed h_cache
    /\ adrs_of adrs = _a
    /\ to_list out = _m1
    ==>
       to_list res = F R.p _pk_seed _a _m1 ].
proof. admit. qed.

(* (SHA2-128) Completeness: __F always terminates, with the result of the
   specification (total correctness: F_terminates and F_correct together). *)
lemma F_complete (_pk_seed : bytes) (_a : adrs) (_m1 : bytes) :
  phoare [ M.__F :
       cache_ok _pk_seed h_cache
    /\ adrs_of adrs = _a
    /\ to_list out = _m1
    ==>
       to_list res = F R.p _pk_seed _a _m1 ] = 1%r.
proof.
  by conseq F_terminates (F_correct _pk_seed _a _m1).
qed.

(* ------------------------------------------------------------------ *)
(* Section 10 / 11.2: H(PK.seed, ADRS, M_2), the 2n-to-n tree hash of XMSS
   (Algorithms 9 and 11) and FORS (Algorithms 15 and 17): M_2 = in1 || in2. *)

(* (SHA2-128) Termination: h always terminates. *)
lemma h_terminates : islossless M.h.
proof.
  proc.                                            (* replace M.h by its body *)
  wp. call Misc.copy_nbytes_terminates.            (* MISC: copy_nbytes always terminates *)
  wp. call sha256_tl_2n__sha256_cached_terminates. (* SHA-256: sha256_tl_2n__sha256_cached always terminates *)
  wp. call Misc.copy_nbytes_terminates.            (* MISC: copy_nbytes always terminates *)
  wp. call Misc.copy_nbytes_terminates.            (* MISC: copy_nbytes always terminates *)
  wp. call Adrs.adrs_compress_terminates.          (* ADRS: adrs_compress always terminates *)
  by auto.                                         (* only simple assignments remain *)
qed.

(* (SHA2-128) Termination: __H always terminates. *)
lemma H_terminates : islossless M.__H.
proof.
  proc.              (* replace M.__H by its body *)
  wp.                (* remove the trailing simple assignments *)
  call h_terminates. (* M.h always terminates *)
  by auto.           (* only simple assignments remain *)
qed.

(* (SHA2-128) Correctness: if __H terminates, its result is the one of the
   specification (partial correctness).

   Implementation: M.__H (Jasmin).
   Specification:  H (FIPS205_Hash). *)
lemma H_correct (_pk_seed : bytes) (_a : adrs) (_m1 _m2 : bytes) :
  hoare [ M.__H :
       cache_ok _pk_seed h_cache
    /\ adrs_of adrs = _a
    /\ to_list in1 = _m1
    /\ to_list in2 = _m2
    ==>
       to_list res = H R.p _pk_seed _a (_m1 ++ _m2) ].
proof. admit. qed.

(* (SHA2-128) Completeness: __H always terminates, with the result of the
   specification (total correctness: H_terminates and H_correct together). *)
lemma H_complete (_pk_seed : bytes) (_a : adrs) (_m1 _m2 : bytes) :
  phoare [ M.__H :
       cache_ok _pk_seed h_cache
    /\ adrs_of adrs = _a
    /\ to_list in1 = _m1
    /\ to_list in2 = _m2
    ==>
       to_list res = H R.p _pk_seed _a (_m1 ++ _m2) ] = 1%r.
proof.
  by conseq H_terminates (H_correct _pk_seed _a _m1 _m2).
qed.

(* ------------------------------------------------------------------ *)
(* Section 10 / 11.2: T_l(PK.seed, ADRS, M_l) for l = len: the compression
   of the len WOTS+ chain ends into the WOTS+ public key (Algorithms 6 and
   8). *)

(* (SHA2-128) Termination: t_len always terminates. *)
lemma t_len_terminates : islossless M.t_len.
proof.
  proc.                                                    (* replace M.t_len by its body *)
  wp. call Misc.copy_nbytes_terminates.                    (* MISC: copy_nbytes always terminates *)
  wp. call sha256_compress_wots__sha256_cached_terminates. (* SHA-256: sha256_compress_wots__sha256_cached always terminates *)
  wp.

  while (true) (35 - i). (* loop: i counts up to 35 *)

  (* while: code in loop *)
  - move=> z.
    wp. call Misc.copy_nbytes_terminates.      (* MISC: copy_nbytes always terminates *)
    auto. move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before loop *)
  - wp. call Adrs.adrs_compress_terminates. (* ADRS: adrs_compress always terminates *)
    auto. move=> &hr _ /= i1.
    exact lt_stop.                          (* loop stops once its variant is <= 0 *)
qed.

(* (SHA2-128) Termination: __T_len always terminates. *)
lemma T_len_terminates : islossless M.__T_len.
proof.
  proc.                  (* replace M.__T_len by its body *)
  wp.                    (* remove the trailing simple assignments *)
  call t_len_terminates. (* M.t_len always terminates *)
  by auto.               (* only simple assignments remain *)
qed.

(* (SHA2-128) Correctness: if __T_len terminates, its result is the one of
   the specification (partial correctness).

   Implementation: M.__T_len (Jasmin).
   Specification:  T_l (FIPS205_Hash). *)
lemma T_len_correct (_pk_seed : bytes) (_a : adrs) (_ml : bytes) :
  hoare [ M.__T_len :
       cache_ok _pk_seed h_cache
    /\ adrs_of adrs = _a
    /\ to_list chains = _ml
    ==>
       to_list res = T_l R.p _pk_seed _a _ml ].
proof. admit. qed.

(* (SHA2-128) Completeness: __T_len always terminates, with the result of the
   specification (total correctness: T_len_terminates and T_len_correct
   together). *)
lemma T_len_complete (_pk_seed : bytes) (_a : adrs) (_ml : bytes) :
  phoare [ M.__T_len :
       cache_ok _pk_seed h_cache
    /\ adrs_of adrs = _a
    /\ to_list chains = _ml
    ==>
       to_list res = T_l R.p _pk_seed _a _ml ] = 1%r.
proof.
  by conseq T_len_terminates (T_len_correct _pk_seed _a _ml).
qed.

(* ------------------------------------------------------------------ *)
(* Section 10 / 11.2: T_l(PK.seed, ADRS, M_l) for l = k: the compression of
   the k FORS roots into the FORS public key (Algorithm 17, line 24). *)

(* (SHA2-128) Termination: t_k always terminates. *)
lemma t_k_terminates : islossless M.t_k.
proof.
  proc.                                                    (* replace M.t_k by its body *)
  wp. call Misc.copy_nbytes_terminates.                    (* MISC: copy_nbytes always terminates *)
  wp. call sha256_compress_fors__sha256_cached_terminates. (* SHA-256: sha256_compress_fors__sha256_cached always terminates *)
  wp.

  while (true) (spx_k - i). (* loop: i counts up to spx_k *)

  (* while: code in loop *)
  - move=> z.
    wp. call Misc.copy_nbytes_terminates.      (* MISC: copy_nbytes always terminates *)
    auto. move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before loop *)
  - wp. call Adrs.adrs_compress_terminates. (* ADRS: adrs_compress always terminates *)
    auto. move=> &hr _ /= i1.
    exact lt_stop.                          (* loop stops once its variant is <= 0 *)
qed.

(* (SHA2-128) Termination: __T_k always terminates. *)
lemma T_k_terminates : islossless M.__T_k.
proof.
  proc.                (* replace M.__T_k by its body *)
  wp.                  (* remove the trailing simple assignments *)
  call t_k_terminates. (* M.t_k always terminates *)
  by auto.             (* only simple assignments remain *)
qed.

(* (SHA2-128) Correctness: if __T_k terminates, its result is the one of the
   specification (partial correctness).

   Implementation: M.__T_k (Jasmin).
   Specification:  T_l (FIPS205_Hash). *)
lemma T_k_correct (_pk_seed : bytes) (_a : adrs) (_ml : bytes) :
  hoare [ M.__T_k :
       cache_ok _pk_seed h_cache
    /\ adrs_of adrs = _a
    /\ to_list roots = _ml
    ==>
       to_list res = T_l R.p _pk_seed _a _ml ].
proof. admit. qed.

(* (SHA2-128) Completeness: __T_k always terminates, with the result of the
   specification (total correctness: T_k_terminates and T_k_correct
   together). *)
lemma T_k_complete (_pk_seed : bytes) (_a : adrs) (_ml : bytes) :
  phoare [ M.__T_k :
       cache_ok _pk_seed h_cache
    /\ adrs_of adrs = _a
    /\ to_list roots = _ml
    ==>
       to_list res = T_l R.p _pk_seed _a _ml ] = 1%r.
proof.
  by conseq T_k_terminates (T_k_correct _pk_seed _a _ml).
qed.

(* ------------------------------------------------------------------ *)
(* The parallel hashes of SHA2 (eight SHA-256 states in parallel, on 8-way
   AVX2 vectors): f_x8 computes F (or PRF) on eight lanes at once, H_lanes
   computes H on eight lanes for FORS, and H_adrs, H_children and H_digests
   are the three steps of H on eight lanes for the XMSS/FORS trees. The
   state caches copy the SHA-256 state cached for PK.seed into the eight
   lanes. *)

(* (SHA2-128) Termination: __sha256_x8_state_cache always terminates. *)
lemma sha256_x8_state_cache_terminates : islossless M.__sha256_x8_state_cache.
proof.
  proc. (* replace M.__sha256_x8_state_cache by its body *)

  while (true) (inc - i). (* loop over the 32-bit words of the cached state *)

  (* while: code in the word loop *)
  - move=> z. auto.
    move=> &hr [_ <-]. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before the word loop *)
  - auto. move=> &hr _ /= i0.
    exact lt_stop. (* the word loop stops once its variant is <= 0 *)
qed.

(* (SHA2-128) Termination: __H_state_cache always terminates. *)
lemma H_state_cache_terminates : islossless M.__H_state_cache.
proof.
  proc.         (* replace M.__H_state_cache by its body *)
  unroll for 2. (* write out the copies of the eight state words *)
  by auto.      (* only simple assignments remain *)
qed.

(* (SHA2-128) Termination: __F_x8 always terminates. *)
lemma F_x8_terminates : islossless M.__F_x8.
proof.
  proc.                                                    (* replace M.__F_x8 by its body *)
  wp. call Misc.copy_nbytes_terminates.                    (* MISC: copy_nbytes always terminates *)
  wp. call Misc.copy_nbytes_terminates.                    (* MISC: copy_nbytes always terminates *)
  wp. call Misc.copy_nbytes_terminates.                    (* MISC: copy_nbytes always terminates *)
  wp. call Misc.copy_nbytes_terminates.                    (* MISC: copy_nbytes always terminates *)
  wp. call Misc.copy_nbytes_terminates.                    (* MISC: copy_nbytes always terminates *)
  wp. call Misc.copy_nbytes_terminates.                    (* MISC: copy_nbytes always terminates *)
  wp. call Misc.copy_nbytes_terminates.                    (* MISC: copy_nbytes always terminates *)
  wp. call Misc.copy_nbytes_terminates.                    (* MISC: copy_nbytes always terminates *)
  wp. call sha256_parallel__finalise_terminates.           (* SHA-256: sha256_parallel__finalise always terminates *)
  wp. call sha256_parallel_n__absorb_fixed_terminates.     (* SHA-256: sha256_parallel_n__absorb_fixed always terminates *)
  wp. call sha256_parallel_adrsc__absorb_fixed_terminates. (* ADRS: sha256_parallel_adrsc__absorb_fixed always terminates *)
  wp. call sha256_parallel__init_cache_terminates.         (* SHA-256: sha256_parallel__init_cache always terminates *)
  by auto.                                                 (* only simple assignments remain *)
qed.

(* (SHA2-128) Termination: f_x8 always terminates. *)
lemma f_x8_terminates : islossless M.f_x8.
proof.
  proc.                    (* replace M.f_x8 by its body *)
  by call F_x8_terminates. (* HASH: F_x8 always terminates *)
qed.

(* (SHA2-128) Termination: f_x8 in place always terminates. *)
lemma f_x8_io_terminates : islossless M.f_x8_io.
proof.
  proc.                    (* replace M.f_x8_io by its body *)
  by call F_x8_terminates. (* HASH: F_x8 always terminates *)
qed.

(* (SHA2-128) Termination: sha256_parallel_tlen__pack_byte always terminates. *)
lemma sha256_parallel_tlen__pack_byte_terminates : islossless M.sha256_parallel_tlen__pack_byte.
proof.
  proc.    (* replace M.sha256_parallel_tlen__pack_byte by its body *)
  by auto. (* only simple assignments remain *)
qed.

(* (SHA2-128) Termination: sha256_parallel_tlen__pack_word always terminates. *)
lemma sha256_parallel_tlen__pack_word_terminates : islossless M.sha256_parallel_tlen__pack_word.
proof.
  proc.    (* replace M.sha256_parallel_tlen__pack_word by its body *)
  by auto. (* only simple assignments remain *)
qed.

(* (SHA2-128) Termination: sha256_parallel_tlen__absorb_fixed always terminates. *)
lemma sha256_parallel_tlen__absorb_fixed_terminates : islossless M.sha256_parallel_tlen__absorb_fixed.
proof.
  proc. (* replace M.sha256_parallel_tlen__absorb_fixed by its body *)

  while (true) (inc - i). (* the state loop: i counts up to inc *)

  (* while: code in the state loop *)
  - move=> z. auto.
    move=> &hr [_ <-]. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before the state loop *)
  - wp.
    conseq (: _ ==> true). (* the stop condition does not depend on the code *)
    - move=> &hr _ /= i0.
      exact lt_stop.       (* the state loop stops once its variant is <= 0 *)
    - seq 13 : true => //. (* split after the whole blocks *)

      (* seq: code up to the whole blocks *)
      - seq 4 : true => //. (* split after the copy of the state *)

        (* seq: the copy of the state *)
        - while (true) (inc - i). (* the copy loop: i counts up to inc *)

          (* while: code in the copy loop *)
          - move=> z. auto.
            move=> &hr [_ <-]. exact lt_incr. (* i grows by one, so the variant shrinks *)

          (* while: code before the copy loop *)
          - auto. move=> &hr _ /= i0.
            exact lt_stop. (* the copy loop stops once its variant is <= 0 *)

        (* seq: the whole blocks *)
        - sp.

          if. (* the input fills the current block *)

          (* if: avail_byte_nr <= in_byte_nr *)
          - wp.

            while (true) (to_uint in_byte_nr). (* the block loop: in_byte_nr counts down by 64 *)

            (* while: code in the block loop *)
            - move=> z.
              wp. call sha256_parallel__compress_terminates. (* SHA-256: compress always terminates *)

              while (true) (inc - i). (* the word loop: i counts up to inc *)

              (* while: code in the word loop *)
              - move=> z0.
                wp. call sha256_parallel_tlen__pack_word_terminates. (* SHA-256: pack_word always terminates *)
                auto. move=> &hr [_ <-]. exact lt_incr.              (* i grows by one, so the variant shrinks *)

              (* while: code before the word loop *)
              - auto. move=> &hr [h <-] /= i0. split.
                - exact lt_stop.                     (* the word loop stops once its variant is <= 0 *)
                - move=> _.
                  apply (ule_decr _ _ 64 _ h) => //. (* in_byte_nr shrinks by 64, so the variant shrinks *)

            (* while: code before the block loop *)
            - conseq (: _ ==> true).                           (* the stop condition does not depend on the code *)
              - move=> &hr _ n0. split.
                - by apply ule_stop.                           (* the block loop stops once its variant is <= 0 *)
                - done.
              - wp. call sha256_parallel__compress_terminates. (* SHA-256: compress always terminates *)

                while (true) (16 - to_uint idx_word). (* the word loop: idx_word counts up to 16 *)

                (* while: code in the word loop *)
                - move=> z.
                  wp. call sha256_parallel_tlen__pack_word_terminates. (* SHA-256: pack_word always terminates *)
                  auto. move=> &hr [h <-].
                  apply (ult_incrc _ 16 1 _ _ _ h) => //.              (* idx_word grows by one, so the variant shrinks *)

                (* while: code before the word loop *)
                - conseq (: _ ==> true). (* the stop condition does not depend on the code *)
                  - move=> &hr _ w0. move: w0.
                    move=> /= w0.
                    by apply ult_stopc.  (* the word loop stops once its variant is <= 0 *)

                  - if. (* a partly filled word *)

                    (* if: idx_byte <> 0 *)
                    - wp.

                      while (true) (4 - to_uint idx_byte). (* the byte loop: idx_byte counts up to 4 *)

                      (* while: code in the byte loop *)
                      - move=> z.
                        wp. call sha256_parallel_tlen__pack_byte_terminates. (* SHA-256: pack_byte always terminates *)
                        auto. move=> &hr [h <-].
                        apply (ult_incrc _ 4 1 _ _ _ h) => //. (* idx_byte grows by one, so the variant shrinks *)

                      (* while: code before the byte loop *)
                      - auto. move=> &hr _ b0.
                        by apply ult_stopc. (* the byte loop stops once its variant is <= 0 *)

                    (* if: idx_byte = 0 *)
                    - by auto. (* only simple assignments remain *)

          (* if: in_byte_nr < avail_byte_nr *)
          - by auto. (* only simple assignments remain *)

      (* seq: code after the whole blocks *)
      - if. (* input bytes remain *)

        (* if: 0 < in_byte_nr *)
        - seq 3 : true => //. (* split after the whole words *)

          (* seq: code up to the whole words *)
          - sp.

            if. (* the bytes fill the current word *)

            (* if: target <= in_byte_nr *)
            - while (true) (to_uint in_byte_nr). (* the word loop: in_byte_nr counts down by 4 *)

              (* while: code in the word loop *)
              - move=> z.
                wp. call sha256_parallel_tlen__pack_word_terminates. (* SHA-256: pack_word always terminates *)
                auto. move=> &hr [h <-].
                apply (ule_decr _ _ 4 _ h) => //.                    (* in_byte_nr shrinks by 4, so the variant shrinks *)

              (* while: code before the word loop *)
              - conseq (: _ ==> true). (* the stop condition does not depend on the code *)
                - move=> &hr _ /= n0.
                  by apply ule_stop.   (* the word loop stops once its variant is <= 0 *)

                - if. (* a partly filled word *)

                  (* if: idx_byte <> 0 *)
                  - wp.

                    while (true) (4 - to_uint idx_byte). (* the byte loop: idx_byte counts up to 4 *)

                    (* while: code in the byte loop *)
                    - move=> z.
                      wp. call sha256_parallel_tlen__pack_byte_terminates. (* SHA-256: pack_byte always terminates *)
                      auto. move=> &hr [h <-].
                      apply (ult_incrc _ 4 1 _ _ _ h) => //. (* idx_byte grows by one, so the variant shrinks *)

                    (* while: code before the byte loop *)
                    - auto. move=> &hr _ b0.
                      by apply ult_stopc. (* the byte loop stops once its variant is <= 0 *)

                  (* if: idx_byte = 0 *)
                  - by auto. (* only simple assignments remain *)

            (* if: in_byte_nr < target *)
            - by auto. (* only simple assignments remain *)

          (* seq: the last bytes *)
          - if. (* a last partial word *)

            (* if: 0 < in_byte_nr *)
            - wp.

              while (true) (to_uint target - to_uint idx_byte). (* the byte loop: idx_byte counts up to target *)

              (* while: code in the byte loop *)
              - move=> z.
                wp. call sha256_parallel_tlen__pack_byte_terminates. (* SHA-256: pack_byte always terminates *)
                auto. move=> &hr [h <-].
                exact (ult_incr _ _ h).                              (* idx_byte grows by one, so the variant shrinks *)

              (* while: code before the byte loop *)
              - auto. move=> &hr _ b0 idx0.
                exact ult_stop. (* the byte loop stops once its variant is <= 0 *)

            (* if: in_byte_nr = 0 *)
            - by auto. (* only simple assignments remain *)

        (* if: in_byte_nr = 0 *)
        - by auto. (* only simple assignments remain *)
qed.

(* (SHA2-128) Termination: t_len_x8 always terminates. *)
lemma t_len_x8_terminates : islossless M.t_len_x8.
proof.
  proc.                                                    (* replace M.t_len_x8 by its body *)
  wp. call Misc.copy_nbytes_terminates.                    (* MISC: copy_nbytes always terminates *)
  wp. call Misc.copy_nbytes_terminates.                    (* MISC: copy_nbytes always terminates *)
  wp. call Misc.copy_nbytes_terminates.                    (* MISC: copy_nbytes always terminates *)
  wp. call Misc.copy_nbytes_terminates.                    (* MISC: copy_nbytes always terminates *)
  wp. call Misc.copy_nbytes_terminates.                    (* MISC: copy_nbytes always terminates *)
  wp. call Misc.copy_nbytes_terminates.                    (* MISC: copy_nbytes always terminates *)
  wp. call Misc.copy_nbytes_terminates.                    (* MISC: copy_nbytes always terminates *)
  wp. call Misc.copy_nbytes_terminates.                    (* MISC: copy_nbytes always terminates *)
  wp. call sha256_parallel__finalise_terminates.           (* SHA-256: sha256_parallel__finalise always terminates *)
  wp. call sha256_parallel_tlen__absorb_fixed_terminates.  (* SHA-256: sha256_parallel_tlen__absorb_fixed always terminates *)
  wp. call sha256_parallel_adrsc__absorb_fixed_terminates. (* SHA-256: sha256_parallel_adrsc__absorb_fixed always terminates *)
  wp. call sha256_parallel__init_cache_terminates.         (* SHA-256: sha256_parallel__init_cache always terminates *)
  wp.

  while (true) (inc - i). (* the state loop: i counts up to inc *)

  (* while: code in the state loop *)
  - move=> z. auto.
    move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before the state loop *)
  - auto. move=> &hr _ /= i1.
    exact lt_stop. (* the state loop stops once its variant is <= 0 *)
qed.

(* (SHA2-128) Termination: __T_len_x8 always terminates. *)
lemma T_len_x8_terminates : islossless M.__T_len_x8.
proof.
  proc.                         (* replace M.__T_len_x8 by its body *)
  wp. call t_len_x8_terminates. (* HASH: t_len_x8 always terminates *)
  by auto.                      (* only simple assignments remain *)
qed.

(* (SHA2-128) Termination: h_adrs always terminates. *)
lemma h_adrs_terminates : islossless M.h_adrs.
proof.
  proc.                                                    (* replace M.h_adrs by its body *)
  wp. call sha256_parallel_adrsc__absorb_fixed_terminates. (* ADRS: sha256_parallel_adrsc__absorb_fixed always terminates *)
  wp.

  while (true) (8 - j). (* loop: j counts up to 8 *)

  (* while: code in loop *)
  - move=> z.
    wp. call adrsc_set_tree_index_terminates.  (* ADRS: adrsc_set_tree_index always terminates *)
    auto. move=> &hr [_ <-] /=. exact lt_incr. (* j grows by one, so the variant shrinks *)

  (* while: code before loop *)
  - wp. call Adrs.adrs_compress_terminates.          (* ADRS: adrs_compress always terminates *)
    wp. call sha256_parallel__init_cache_terminates. (* SHA-256: sha256_parallel__init_cache always terminates *)
    auto. move=> &hr _ /= j1.
    exact lt_stop.                                   (* loop stops once its variant is <= 0 *)
qed.

(* (SHA2-128) Termination: __H_adrs always terminates. *)
lemma H_adrs_terminates : islossless M.__H_adrs.
proof.
  proc.                   (* replace M.__H_adrs by its body *)
  wp.                     (* remove the trailing simple assignments *)
  call h_adrs_terminates. (* M.h_adrs always terminates *)
  by auto.                (* only simple assignments remain *)
qed.

(* (SHA2-128) Termination: h_children always terminates. *)
lemma h_children_terminates : islossless M.h_children.
proof.
  proc.                                                (* replace M.h_children by its body *)
  wp. call sha256_parallel_n__absorb_fixed_terminates. (* SHA-256: sha256_parallel_n__absorb_fixed always terminates *)
  wp. call sha256_parallel_n__absorb_fixed_terminates. (* SHA-256: sha256_parallel_n__absorb_fixed always terminates *)
  by auto.                                             (* only simple assignments remain *)
qed.

(* (SHA2-128) Termination: __H_children always terminates. *)
lemma H_children_terminates : islossless M.__H_children.
proof.
  proc.                       (* replace M.__H_children by its body *)
  wp.                         (* remove the trailing simple assignments *)
  call h_children_terminates. (* M.h_children always terminates *)
  by auto.                    (* only simple assignments remain *)
qed.

(* (SHA2-128) Termination: h_digests always terminates. *)
lemma h_digests_terminates : islossless M.h_digests.
proof.
  proc.                                          (* replace M.h_digests by its body *)
  wp. call Misc.copy_nbytes_terminates.          (* MISC: copy_nbytes always terminates *)
  wp. call Misc.copy_nbytes_terminates.          (* MISC: copy_nbytes always terminates *)
  wp. call Misc.copy_nbytes_terminates.          (* MISC: copy_nbytes always terminates *)
  wp. call Misc.copy_nbytes_terminates.          (* MISC: copy_nbytes always terminates *)
  wp. call Misc.copy_nbytes_terminates.          (* MISC: copy_nbytes always terminates *)
  wp. call Misc.copy_nbytes_terminates.          (* MISC: copy_nbytes always terminates *)
  wp. call Misc.copy_nbytes_terminates.          (* MISC: copy_nbytes always terminates *)
  wp. call Misc.copy_nbytes_terminates.          (* MISC: copy_nbytes always terminates *)
  wp. call sha256_parallel__finalise_terminates. (* SHA-256: sha256_parallel__finalise always terminates *)
  by auto.                                       (* only simple assignments remain *)
qed.

(* (SHA2-128) Termination: __H_digests always terminates. *)
lemma H_digests_terminates : islossless M.__H_digests.
proof.
  proc.                      (* replace M.__H_digests by its body *)
  wp.                        (* remove the trailing simple assignments *)
  call h_digests_terminates. (* M.h_digests always terminates *)
  by auto.                   (* only simple assignments remain *)
qed.

(* (SHA2-128) Termination: h_lanes always terminates. *)
lemma h_lanes_terminates : islossless M.h_lanes.
proof.
  proc.                                                    (* replace M.h_lanes by its body *)
  wp. call H_digests_terminates.                           (* HASH: H_digests always terminates *)
  wp. call H_children_terminates.                          (* HASH: H_children always terminates *)
  wp. call sha256_parallel_adrsc__absorb_fixed_terminates. (* ADRS: sha256_parallel_adrsc__absorb_fixed always terminates *)
  wp. call sha256_parallel__init_cache_terminates.         (* SHA-256: sha256_parallel__init_cache always terminates *)
  wp.

  while (true) (8 - i). (* loop: i counts up to 8 *)

  (* while: code in loop *)
  - move=> z. auto.
    move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before loop *)
  - auto. move=> &hr _ /= i1.
    exact lt_stop. (* loop stops once its variant is <= 0 *)
qed.

(* (SHA2-128) Termination: __H_lanes always terminates. *)
lemma H_lanes_terminates : islossless M.__H_lanes.
proof.
  proc.                    (* replace M.__H_lanes by its body *)
  wp.                      (* remove the trailing simple assignments *)
  call h_lanes_terminates. (* M.h_lanes always terminates *)
  by auto.                 (* only simple assignments remain *)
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

(* The ADRS and miscellaneous procedures of this same model M (AdrsT, MiscT). *)
clone AdrsT.AdrsSha2lT as Adrs with theory B <- B.
clone MiscT.MiscSha2lT as Misc with theory B <- B.

(* ==================================================================== *)
(* The SHA-2 code below the hashes. The tweakable hashes of SHA2 with
   n = 24 and 32 call SHA-512 for PRF_msg, H_msg, H and T (scalar HMAC and
   MGF1, with AVX and AVX2, and 4-way parallel on AVX2 vectors), and
   SHA-256 for PRF and F (with AVX and AVX2, and 8-way parallel for F_x8).
   Their termination lemmas come first, bottom-up, so that the hashes can
   call them. They are supporting lemmas only: no specification function. *)

(* (SHA2-192/256) Termination: __initH_ref always terminates. *)
lemma initH_ref_terminates : islossless M.__initH_ref.
proof.
  proc.    (* replace M.__initH_ref by its body *)
  by auto. (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: sha256_avx2__load_data always terminates. *)
lemma sha256_avx2__load_data_terminates : islossless M.sha256_avx2__load_data.
proof.
  proc. (* replace M.sha256_avx2__load_data by its body *)
  wp.

  while (true) (inc - i). (* loop: i counts up to inc *)

  (* while: code in loop *)
  - move=> z. auto.
    move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before loop *)
  - auto. move=> &hr _ /= i1.
    exact lt_stop. (* loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: sha256_avx2__copy_state always terminates. *)
lemma sha256_avx2__copy_state_terminates : islossless M.sha256_avx2__copy_state.
proof.
  proc. (* replace M.sha256_avx2__copy_state by its body *)
  wp.

  while (true) (inc - i). (* loop: i counts up to inc *)

  (* while: code in loop *)
  - move=> z. auto.
    move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before loop *)
  - auto. move=> &hr _ /= i1.
    exact lt_stop. (* loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: sha256_avx2__rotate always terminates. *)
lemma sha256_avx2__rotate_terminates : islossless M.sha256_avx2__rotate.
proof.
  proc.    (* replace M.sha256_avx2__rotate by its body *)
  by auto. (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: sha256_avx2__update always terminates. *)
lemma sha256_avx2__update_terminates : islossless M.sha256_avx2__update.
proof.
  proc.                                    (* replace M.sha256_avx2__update by its body *)
  wp. call sha256_avx2__rotate_terminates. (* SHA-256: sha256_avx2__rotate always terminates *)
  by auto.                                 (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: sha256_avx2__Sigma1 always terminates. *)
lemma sha256_avx2__Sigma1_terminates : islossless M.sha256_avx2__Sigma1.
proof.
  proc.    (* replace M.sha256_avx2__Sigma1 by its body *)
  by auto. (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: sha256_avx2__Ch always terminates. *)
lemma sha256_avx2__Ch_terminates : islossless M.sha256_avx2__Ch.
proof.
  proc.    (* replace M.sha256_avx2__Ch by its body *)
  by auto. (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: sha256_avx2__Maj always terminates. *)
lemma sha256_avx2__Maj_terminates : islossless M.sha256_avx2__Maj.
proof.
  proc.    (* replace M.sha256_avx2__Maj by its body *)
  by auto. (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: sha256_avx2__Sigma0 always terminates. *)
lemma sha256_avx2__Sigma0_terminates : islossless M.sha256_avx2__Sigma0.
proof.
  proc.    (* replace M.sha256_avx2__Sigma0 by its body *)
  by auto. (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: sha256_avx2__rotate_state always terminates. *)
lemma sha256_avx2__rotate_state_terminates : islossless M.sha256_avx2__rotate_state.
proof.
  proc. (* replace M.sha256_avx2__rotate_state by its body *)
  wp.

  while (true) (i). (* loop: i counts down to 0 *)

  (* while: code in loop *)
  - move=> z. auto.
    move=> &hr [_ <-] /=. exact lt_decr. (* i shrinks by one, so the variant shrinks *)

  (* while: code before loop *)
  - auto. move=> &hr _ /= i1.
    exact gt0_stop. (* loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: sha256_avx2__sha_round always terminates. *)
lemma sha256_avx2__sha_round_terminates : islossless M.sha256_avx2__sha_round.
proof.
  proc.                                          (* replace M.sha256_avx2__sha_round by its body *)
  wp. call sha256_avx2__rotate_state_terminates. (* SHA-256: sha256_avx2__rotate_state always terminates *)
  wp. call sha256_avx2__Sigma0_terminates.       (* SHA-256: sha256_avx2__Sigma0 always terminates *)
  wp. call sha256_avx2__Maj_terminates.          (* SHA-256: sha256_avx2__Maj always terminates *)
  wp. call sha256_avx2__Ch_terminates.           (* SHA-256: sha256_avx2__Ch always terminates *)
  wp. call sha256_avx2__Sigma1_terminates.       (* SHA-256: sha256_avx2__Sigma1 always terminates *)
  by auto.                                       (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: sha256_avx2__round_0_47 always terminates. *)
lemma sha256_avx2__round_0_47_terminates : islossless M.sha256_avx2__round_0_47.
proof.
  proc. (* replace M.sha256_avx2__round_0_47 by its body *)

  while (true) (3 - i). (* the block loop: i counts up to 3 *)

  (* while: code in the block loop *)
  - move=> z. wp.

    while (true) (64 - to_uint j). (* the round loop: j counts up to 64 in steps of 16 *)

    (* while: code in the round loop *)
    - move=> z0.
      wp. call sha256_avx2__sha_round_terminates. (* SHA-256: sha_round always terminates *)
      wp. call sha256_avx2__sha_round_terminates. (* SHA-256: sha_round always terminates *)
      wp. call sha256_avx2__sha_round_terminates. (* SHA-256: sha_round always terminates *)
      wp. call sha256_avx2__sha_round_terminates. (* SHA-256: sha_round always terminates *)
      wp. call sha256_avx2__update_terminates.    (* SHA-256: update always terminates *)
      auto. move=> &hr [h <-].
      apply (ult_incrc _ 64 16 _ _ _ h) => //.    (* j grows by 16, so the variant shrinks *)

    (* while: code before the round loop *)
    - auto. move=> &hr [_ <-] j0. split.
      - by apply ult_stopc. (* the round loop stops once its variant is <= 0 *)
      - move=> _.
        exact lt_incr.      (* i grows by one, so the variant shrinks *)

  (* while: code before the block loop *)
  - auto. move=> &hr _ i0.
    exact lt_stop. (* the block loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: sha256_avx2__round_48_63_b1 always terminates. *)
lemma sha256_avx2__round_48_63_b1_terminates : islossless M.sha256_avx2__round_48_63_b1.
proof.
  proc. (* replace M.sha256_avx2__round_48_63_b1 by its body *)
  wp.

  while (true) (64 - i). (* loop: i counts up to 64 *)

  (* while: code in loop *)
  - move=> z.
    wp. call sha256_avx2__sha_round_terminates. (* SHA-256: sha256_avx2__sha_round always terminates *)
    auto. move=> &hr [_ <-] /=. exact lt_incr.  (* i grows by one, so the variant shrinks *)

  (* while: code before loop *)
  - auto. move=> &hr _ /= i1.
    exact lt_stop. (* loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: sha256_avx2__accumulate_state always terminates. *)
lemma sha256_avx2__accumulate_state_terminates : islossless M.sha256_avx2__accumulate_state.
proof.
  proc. (* replace M.sha256_avx2__accumulate_state by its body *)
  wp.

  while (true) (inc - i). (* loop: i counts up to inc *)

  (* while: code in loop *)
  - move=> z. auto.
    move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before loop *)
  - auto. move=> &hr _ /= i1.
    exact lt_stop. (* loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: sha256_avx2__round_0_63_b2 always terminates. *)
lemma sha256_avx2__round_0_63_b2_terminates : islossless M.sha256_avx2__round_0_63_b2.
proof.
  proc. (* replace M.sha256_avx2__round_0_63_b2 by its body *)
  wp.

  while (true) (64 - i). (* loop: i counts up to 64 *)

  (* while: code in loop *)
  - move=> z.
    wp. call sha256_avx2__sha_round_terminates. (* SHA-256: sha256_avx2__sha_round always terminates *)
    auto. move=> &hr [_ <-] /=. exact lt_incr.  (* i grows by one, so the variant shrinks *)

  (* while: code before loop *)
  - auto. move=> &hr _ /= i1.
    exact lt_stop. (* loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: sha256_avx2__sha256_compress_avx2 always terminates. *)
lemma sha256_avx2__sha256_compress_avx2_terminates : islossless M.sha256_avx2__sha256_compress_avx2.
proof.
  proc.                                              (* replace M.sha256_avx2__sha256_compress_avx2 by its body *)
  wp. call sha256_avx2__accumulate_state_terminates. (* SHA-256: sha256_avx2__accumulate_state always terminates *)
  wp. call sha256_avx2__round_0_63_b2_terminates.    (* SHA-256: sha256_avx2__round_0_63_b2 always terminates *)
  wp. call sha256_avx2__copy_state_terminates.       (* SHA-256: sha256_avx2__copy_state always terminates *)
  wp. call sha256_avx2__accumulate_state_terminates. (* SHA-256: sha256_avx2__accumulate_state always terminates *)
  wp. call sha256_avx2__round_48_63_b1_terminates.   (* SHA-256: sha256_avx2__round_48_63_b1 always terminates *)
  wp. call sha256_avx2__round_0_47_terminates.       (* SHA-256: sha256_avx2__round_0_47 always terminates *)
  wp. call sha256_avx2__copy_state_terminates.       (* SHA-256: sha256_avx2__copy_state always terminates *)
  wp. call sha256_avx2__load_data_terminates.        (* SHA-256: sha256_avx2__load_data always terminates *)
  by auto.                                           (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: sha256_avx__copy_state always terminates. *)
lemma sha256_avx__copy_state_terminates : islossless M.sha256_avx__copy_state.
proof.
  proc. (* replace M.sha256_avx__copy_state by its body *)
  wp.

  while (true) (inc - i). (* loop: i counts up to inc *)

  (* while: code in loop *)
  - move=> z. auto.
    move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before loop *)
  - auto. move=> &hr _ /= i1.
    exact lt_stop. (* loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: sha256_avx__load_data always terminates. *)
lemma sha256_avx__load_data_terminates : islossless M.sha256_avx__load_data.
proof.
  proc. (* replace M.sha256_avx__load_data by its body *)
  wp.

  while (true) (inc - i). (* loop: i counts up to inc *)

  (* while: code in loop *)
  - move=> z. auto.
    move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before loop *)
  - auto. move=> &hr _ /= i1.
    exact lt_stop. (* loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: sha256_avx__rotate always terminates. *)
lemma sha256_avx__rotate_terminates : islossless M.sha256_avx__rotate.
proof.
  proc.    (* replace M.sha256_avx__rotate by its body *)
  by auto. (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: sha256_avx__update always terminates. *)
lemma sha256_avx__update_terminates : islossless M.sha256_avx__update.
proof.
  proc.                                   (* replace M.sha256_avx__update by its body *)
  wp. call sha256_avx__rotate_terminates. (* SHA-256: sha256_avx__rotate always terminates *)
  by auto.                                (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: sha256_avx__Sigma1 always terminates. *)
lemma sha256_avx__Sigma1_terminates : islossless M.sha256_avx__Sigma1.
proof.
  proc.    (* replace M.sha256_avx__Sigma1 by its body *)
  by auto. (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: sha256_avx__Ch always terminates. *)
lemma sha256_avx__Ch_terminates : islossless M.sha256_avx__Ch.
proof.
  proc.    (* replace M.sha256_avx__Ch by its body *)
  by auto. (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: sha256_avx__Maj always terminates. *)
lemma sha256_avx__Maj_terminates : islossless M.sha256_avx__Maj.
proof.
  proc.    (* replace M.sha256_avx__Maj by its body *)
  by auto. (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: sha256_avx__Sigma0 always terminates. *)
lemma sha256_avx__Sigma0_terminates : islossless M.sha256_avx__Sigma0.
proof.
  proc.    (* replace M.sha256_avx__Sigma0 by its body *)
  by auto. (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: sha256_avx__rotate_state always terminates. *)
lemma sha256_avx__rotate_state_terminates : islossless M.sha256_avx__rotate_state.
proof.
  proc. (* replace M.sha256_avx__rotate_state by its body *)
  wp.

  while (true) (i). (* loop: i counts down to 0 *)

  (* while: code in loop *)
  - move=> z. auto.
    move=> &hr [_ <-] /=. exact lt_decr. (* i shrinks by one, so the variant shrinks *)

  (* while: code before loop *)
  - auto. move=> &hr _ /= i1.
    exact gt0_stop. (* loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: sha256_avx__sha_round always terminates. *)
lemma sha256_avx__sha_round_terminates : islossless M.sha256_avx__sha_round.
proof.
  proc.                                         (* replace M.sha256_avx__sha_round by its body *)
  wp. call sha256_avx__rotate_state_terminates. (* SHA-256: sha256_avx__rotate_state always terminates *)
  wp. call sha256_avx__Sigma0_terminates.       (* SHA-256: sha256_avx__Sigma0 always terminates *)
  wp. call sha256_avx__Maj_terminates.          (* SHA-256: sha256_avx__Maj always terminates *)
  wp. call sha256_avx__Ch_terminates.           (* SHA-256: sha256_avx__Ch always terminates *)
  wp. call sha256_avx__Sigma1_terminates.       (* SHA-256: sha256_avx__Sigma1 always terminates *)
  by auto.                                      (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: sha256_avx__round_0_47 always terminates. *)
lemma sha256_avx__round_0_47_terminates : islossless M.sha256_avx__round_0_47.
proof.
  proc. (* replace M.sha256_avx__round_0_47 by its body *)

  while (true) (3 - i). (* the block loop: i counts up to 3 *)

  (* while: code in the block loop *)
  - move=> z. wp.

    while (true) (64 - to_uint j). (* the round loop: j counts up to 64 in steps of 16 *)

    (* while: code in the round loop *)
    - move=> z0.
      wp. call sha256_avx__sha_round_terminates. (* SHA-256: sha_round always terminates *)
      wp. call sha256_avx__sha_round_terminates. (* SHA-256: sha_round always terminates *)
      wp. call sha256_avx__sha_round_terminates. (* SHA-256: sha_round always terminates *)
      wp. call sha256_avx__sha_round_terminates. (* SHA-256: sha_round always terminates *)
      wp. call sha256_avx__update_terminates.    (* SHA-256: update always terminates *)
      auto. move=> &hr [h <-].
      apply (ult_incrc _ 64 16 _ _ _ h) => //.   (* j grows by 16, so the variant shrinks *)

    (* while: code before the round loop *)
    - auto. move=> &hr [_ <-] j0. split.
      - by apply ult_stopc. (* the round loop stops once its variant is <= 0 *)
      - move=> _.
        exact lt_incr.      (* i grows by one, so the variant shrinks *)

  (* while: code before the block loop *)
  - auto. move=> &hr _ i0.
    exact lt_stop. (* the block loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: sha256_avx__round_48_63 always terminates. *)
lemma sha256_avx__round_48_63_terminates : islossless M.sha256_avx__round_48_63.
proof.
  proc. (* replace M.sha256_avx__round_48_63 by its body *)
  wp.

  while (true) (64 - i). (* loop: i counts up to 64 *)

  (* while: code in loop *)
  - move=> z.
    wp. call sha256_avx__sha_round_terminates. (* SHA-256: sha256_avx__sha_round always terminates *)
    auto. move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before loop *)
  - auto. move=> &hr _ /= i1.
    exact lt_stop. (* loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: sha256_avx__accumulate_state always terminates. *)
lemma sha256_avx__accumulate_state_terminates : islossless M.sha256_avx__accumulate_state.
proof.
  proc. (* replace M.sha256_avx__accumulate_state by its body *)
  wp.

  while (true) (inc - i). (* loop: i counts up to inc *)

  (* while: code in loop *)
  - move=> z. auto.
    move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before loop *)
  - auto. move=> &hr _ /= i1.
    exact lt_stop. (* loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: sha256_avx__sha256_compress_avx always terminates. *)
lemma sha256_avx__sha256_compress_avx_terminates : islossless M.sha256_avx__sha256_compress_avx.
proof.
  proc.                                             (* replace M.sha256_avx__sha256_compress_avx by its body *)
  wp. call sha256_avx__accumulate_state_terminates. (* SHA-256: sha256_avx__accumulate_state always terminates *)
  wp. call sha256_avx__round_48_63_terminates.      (* SHA-256: sha256_avx__round_48_63 always terminates *)
  wp. call sha256_avx__round_0_47_terminates.       (* SHA-256: sha256_avx__round_0_47 always terminates *)
  wp. call sha256_avx__load_data_terminates.        (* SHA-256: sha256_avx__load_data always terminates *)
  wp. call sha256_avx__copy_state_terminates.       (* SHA-256: sha256_avx__copy_state always terminates *)
  by auto.                                          (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: sha256_firstblock___blocks_0_ref_array always terminates. *)
lemma sha256_firstblock___blocks_0_ref_array_terminates : islossless M.sha256_firstblock___blocks_0_ref_array.
proof.
  proc.                (* replace M.sha256_firstblock___blocks_0_ref_array by its body *)
  wp.
  seq 11 : true => //. (* split after the loop over the 128-byte blocks *)

  (* seq: code up to the loop over the 128-byte blocks *)
  - sp.

    if. (* the message holds at least 128 bytes *)

    (* if: 128 <= inlen *)
    - conseq (: true ==> true) => //. (* drop the facts about inlen *)

      while (true) (to_uint inlen). (* the block loop: inlen counts down by 128 *)

      (* while: code in the block loop *)
      - move=> z.
        wp. call sha256_avx2__sha256_compress_avx2_terminates. (* SHA-256: sha256_compress_avx2 always terminates *)

        while (true) (16 - t). (* the word loop: t counts up to 16 *)

        (* while: code in the word loop *)
        - move=> z0. auto.
          move=> &hr [_ <-]. exact lt_incr. (* t grows by one, so the variant shrinks *)

        (* while: code before the word loop *)
        - auto. move=> &hr [h <-] t0. split.
          - exact lt_stop.                      (* the word loop stops once its variant is <= 0 *)
          - move=> _.
            apply (ule_decr _ _ 128 _ h) => //. (* inlen shrinks by 128, so the variant shrinks *)

      (* while: code before the block loop *)
      - auto. move=> &hr _ n0.
        by apply ule_stop. (* the block loop stops once its variant is <= 0 *)

    (* if: inlen < 128 *)
    - by auto. (* only simple assignments remain *)

  (* seq: code after the loop over the 128-byte blocks *)
  - if. (* a 64-byte block remains *)

    (* if: 64 <= inlen %% 128 *)
    - conseq (: true ==> true) => //.                      (* drop the facts about inlen *)
      wp. call sha256_avx__sha256_compress_avx_terminates. (* SHA-256: sha256_compress_avx always terminates *)

      while (true) (8 - t). (* the word loop: t counts up to 8 *)

      (* while: code in the word loop *)
      - move=> z. auto.
        move=> &hr [_ <-]. exact lt_incr. (* t grows by one, so the variant shrinks *)

      (* while: code before the word loop *)
      - auto. move=> &hr _ t0.
        exact lt_stop. (* the word loop stops once its variant is <= 0 *)

    (* if: inlen %% 128 < 64 *)
    - by auto. (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: sha256_firstblock__sha256_initH_cache always terminates. *)
lemma sha256_firstblock__sha256_initH_cache_terminates : islossless M.sha256_firstblock__sha256_initH_cache.
proof.
  proc. (* replace M.sha256_firstblock__sha256_initH_cache by its body *)
  wp.

  while (true) (8 - i). (* loop 3: i counts up to 8 *)

  (* while: code in loop 3 *)
  - move=> z. auto.
    move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before loop 3 *)
  - wp. call sha256_firstblock___blocks_0_ref_array_terminates. (* SHA-256: sha256_firstblock___blocks_0_ref_array always terminates *)
    wp. call initH_ref_terminates.                              (* SHA-256: initH_ref always terminates *)
    wp.

    while (true) (spx_n - i). (* loop 2: i counts up to spx_n *)

    (* while: code in loop 2 *)
    - move=> z. auto.
      move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

    (* while: code before loop 2 *)
    - wp.

      while (true) (inc - i). (* loop 1: i counts up to inc *)

      (* while: code in loop 1 *)
      - move=> z. auto.
        move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

      (* while: code before loop 1 *)
      - auto. move=> &hr _ /= i1. split.
        - exact lt_stop.   (* loop 1 stops once its variant is <= 0 *)
        - move=> _ /= i2. split.
          - exact lt_stop. (* loop 2 stops once its variant is <= 0 *)
          - move=> _ /= i3.
            exact lt_stop. (* loop 3 stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: __SHA512_initH_ref always terminates. *)
lemma SHA512_initH_ref_terminates : islossless M.__SHA512_initH_ref.
proof.
  proc.    (* replace M.__SHA512_initH_ref by its body *)
  by auto. (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: sha512_avx2__load_data always terminates. *)
lemma sha512_avx2__load_data_terminates : islossless M.sha512_avx2__load_data.
proof.
  proc. (* replace M.sha512_avx2__load_data by its body *)
  wp.

  while (true) (inc - i). (* loop: i counts up to inc *)

  (* while: code in loop *)
  - move=> z. auto.
    move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before loop *)
  - auto. move=> &hr _ /= i1.
    exact lt_stop. (* loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: sha512_avx2__copy_state always terminates. *)
lemma sha512_avx2__copy_state_terminates : islossless M.sha512_avx2__copy_state.
proof.
  proc. (* replace M.sha512_avx2__copy_state by its body *)
  wp.

  while (true) (inc - i). (* loop: i counts up to inc *)

  (* while: code in loop *)
  - move=> z. auto.
    move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before loop *)
  - auto. move=> &hr _ /= i1.
    exact lt_stop. (* loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: sha512_avx2__rotate always terminates. *)
lemma sha512_avx2__rotate_terminates : islossless M.sha512_avx2__rotate.
proof.
  proc.    (* replace M.sha512_avx2__rotate by its body *)
  by auto. (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: sha512_avx2__update always terminates. *)
lemma sha512_avx2__update_terminates : islossless M.sha512_avx2__update.
proof.
  proc.                                    (* replace M.sha512_avx2__update by its body *)
  wp. call sha512_avx2__rotate_terminates. (* SHA-512: sha512_avx2__rotate always terminates *)
  by auto.                                 (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: sha512_avx2__Sigma1 always terminates. *)
lemma sha512_avx2__Sigma1_terminates : islossless M.sha512_avx2__Sigma1.
proof.
  proc.    (* replace M.sha512_avx2__Sigma1 by its body *)
  by auto. (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: sha512_avx2__Ch always terminates. *)
lemma sha512_avx2__Ch_terminates : islossless M.sha512_avx2__Ch.
proof.
  proc.    (* replace M.sha512_avx2__Ch by its body *)
  by auto. (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: sha512_avx2__Maj always terminates. *)
lemma sha512_avx2__Maj_terminates : islossless M.sha512_avx2__Maj.
proof.
  proc.    (* replace M.sha512_avx2__Maj by its body *)
  by auto. (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: sha512_avx2__Sigma0 always terminates. *)
lemma sha512_avx2__Sigma0_terminates : islossless M.sha512_avx2__Sigma0.
proof.
  proc.    (* replace M.sha512_avx2__Sigma0 by its body *)
  by auto. (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: sha512_avx2__rotate_state always terminates. *)
lemma sha512_avx2__rotate_state_terminates : islossless M.sha512_avx2__rotate_state.
proof.
  proc. (* replace M.sha512_avx2__rotate_state by its body *)
  wp.

  while (true) (i). (* loop: i counts down to 0 *)

  (* while: code in loop *)
  - move=> z. auto.
    move=> &hr [_ <-] /=. exact lt_decr. (* i shrinks by one, so the variant shrinks *)

  (* while: code before loop *)
  - auto. move=> &hr _ /= i1.
    exact gt0_stop. (* loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: sha512_avx2__sha_round always terminates. *)
lemma sha512_avx2__sha_round_terminates : islossless M.sha512_avx2__sha_round.
proof.
  proc.                                          (* replace M.sha512_avx2__sha_round by its body *)
  wp. call sha512_avx2__rotate_state_terminates. (* SHA-512: sha512_avx2__rotate_state always terminates *)
  wp. call sha512_avx2__Sigma0_terminates.       (* SHA-512: sha512_avx2__Sigma0 always terminates *)
  wp. call sha512_avx2__Maj_terminates.          (* SHA-512: sha512_avx2__Maj always terminates *)
  wp. call sha512_avx2__Ch_terminates.           (* SHA-512: sha512_avx2__Ch always terminates *)
  wp. call sha512_avx2__Sigma1_terminates.       (* SHA-512: sha512_avx2__Sigma1 always terminates *)
  by auto.                                       (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: sha512_avx2__round_0_63 always terminates. *)
lemma sha512_avx2__round_0_63_terminates : islossless M.sha512_avx2__round_0_63.
proof.
  proc. (* replace M.sha512_avx2__round_0_63 by its body *)

  while (true) (4 - i). (* the block loop: i counts up to 4 *)

  (* while: code in the block loop *)
  - move=> z. wp.

    while (true) (128 - to_uint j). (* the round loop: j counts up to 128 in steps of 16 *)

    (* while: code in the round loop *)
    - move=> z0.
      wp. call sha512_avx2__sha_round_terminates. (* SHA-512: sha_round always terminates *)
      wp. call sha512_avx2__sha_round_terminates. (* SHA-512: sha_round always terminates *)
      wp. call sha512_avx2__update_terminates.    (* SHA-512: update always terminates *)
      auto. move=> &hr [h <-].
      apply (ult_incrc _ 128 16 _ _ _ h) => //.   (* j grows by 16, so the variant shrinks *)

    (* while: code before the round loop *)
    - auto. move=> &hr [_ <-] j0. split.
      - by apply ult_stopc. (* the round loop stops once its variant is <= 0 *)
      - move=> _.
        exact lt_incr.      (* i grows by one, so the variant shrinks *)

  (* while: code before the block loop *)
  - auto. move=> &hr _ i0.
    exact lt_stop. (* the block loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: sha512_avx2__round_64_79_b1 always terminates. *)
lemma sha512_avx2__round_64_79_b1_terminates : islossless M.sha512_avx2__round_64_79_b1.
proof.
  proc. (* replace M.sha512_avx2__round_64_79_b1 by its body *)
  wp.

  while (true) (80 - i). (* loop: i counts up to 80 *)

  (* while: code in loop *)
  - move=> z.
    wp. call sha512_avx2__sha_round_terminates. (* SHA-512: sha512_avx2__sha_round always terminates *)
    auto. move=> &hr [_ <-] /=. exact lt_incr.  (* i grows by one, so the variant shrinks *)

  (* while: code before loop *)
  - auto. move=> &hr _ /= i1.
    exact lt_stop. (* loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: sha512_avx2__accumulate_state always terminates. *)
lemma sha512_avx2__accumulate_state_terminates : islossless M.sha512_avx2__accumulate_state.
proof.
  proc. (* replace M.sha512_avx2__accumulate_state by its body *)
  wp.

  while (true) (inc - i). (* loop: i counts up to inc *)

  (* while: code in loop *)
  - move=> z. auto.
    move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before loop *)
  - auto. move=> &hr _ /= i1.
    exact lt_stop. (* loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: sha512_avx2__round_0_79_b2 always terminates. *)
lemma sha512_avx2__round_0_79_b2_terminates : islossless M.sha512_avx2__round_0_79_b2.
proof.
  proc. (* replace M.sha512_avx2__round_0_79_b2 by its body *)
  wp.

  while (true) (80 - i). (* loop: i counts up to 80 *)

  (* while: code in loop *)
  - move=> z.
    wp. call sha512_avx2__sha_round_terminates. (* SHA-512: sha512_avx2__sha_round always terminates *)
    auto. move=> &hr [_ <-] /=. exact lt_incr.  (* i grows by one, so the variant shrinks *)

  (* while: code before loop *)
  - auto. move=> &hr _ /= i1.
    exact lt_stop. (* loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: sha512_avx2__sha512_compress_avx2 always terminates. *)
lemma sha512_avx2__sha512_compress_avx2_terminates : islossless M.sha512_avx2__sha512_compress_avx2.
proof.
  proc.                                              (* replace M.sha512_avx2__sha512_compress_avx2 by its body *)
  wp. call sha512_avx2__accumulate_state_terminates. (* SHA-512: sha512_avx2__accumulate_state always terminates *)
  wp. call sha512_avx2__round_0_79_b2_terminates.    (* SHA-512: sha512_avx2__round_0_79_b2 always terminates *)
  wp. call sha512_avx2__copy_state_terminates.       (* SHA-512: sha512_avx2__copy_state always terminates *)
  wp. call sha512_avx2__accumulate_state_terminates. (* SHA-512: sha512_avx2__accumulate_state always terminates *)
  wp. call sha512_avx2__round_64_79_b1_terminates.   (* SHA-512: sha512_avx2__round_64_79_b1 always terminates *)
  wp. call sha512_avx2__round_0_63_terminates.       (* SHA-512: sha512_avx2__round_0_63 always terminates *)
  wp. call sha512_avx2__copy_state_terminates.       (* SHA-512: sha512_avx2__copy_state always terminates *)
  wp. call sha512_avx2__load_data_terminates.        (* SHA-512: sha512_avx2__load_data always terminates *)
  by auto.                                           (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: sha512_avx__copy_state always terminates. *)
lemma sha512_avx__copy_state_terminates : islossless M.sha512_avx__copy_state.
proof.
  proc. (* replace M.sha512_avx__copy_state by its body *)
  wp.

  while (true) (inc - i). (* loop: i counts up to inc *)

  (* while: code in loop *)
  - move=> z. auto.
    move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before loop *)
  - auto. move=> &hr _ /= i1.
    exact lt_stop. (* loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: sha512_avx__load_data always terminates. *)
lemma sha512_avx__load_data_terminates : islossless M.sha512_avx__load_data.
proof.
  proc. (* replace M.sha512_avx__load_data by its body *)
  wp.

  while (true) (inc - i). (* loop: i counts up to inc *)

  (* while: code in loop *)
  - move=> z. auto.
    move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before loop *)
  - auto. move=> &hr _ /= i1.
    exact lt_stop. (* loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: sha512_avx__rotate always terminates. *)
lemma sha512_avx__rotate_terminates : islossless M.sha512_avx__rotate.
proof.
  proc.    (* replace M.sha512_avx__rotate by its body *)
  by auto. (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: sha512_avx__update always terminates. *)
lemma sha512_avx__update_terminates : islossless M.sha512_avx__update.
proof.
  proc.                                   (* replace M.sha512_avx__update by its body *)
  wp. call sha512_avx__rotate_terminates. (* SHA-512: sha512_avx__rotate always terminates *)
  by auto.                                (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: sha512_avx__Sigma1 always terminates. *)
lemma sha512_avx__Sigma1_terminates : islossless M.sha512_avx__Sigma1.
proof.
  proc.    (* replace M.sha512_avx__Sigma1 by its body *)
  by auto. (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: sha512_avx__Ch always terminates. *)
lemma sha512_avx__Ch_terminates : islossless M.sha512_avx__Ch.
proof.
  proc.    (* replace M.sha512_avx__Ch by its body *)
  by auto. (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: sha512_avx__Maj always terminates. *)
lemma sha512_avx__Maj_terminates : islossless M.sha512_avx__Maj.
proof.
  proc.    (* replace M.sha512_avx__Maj by its body *)
  by auto. (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: sha512_avx__Sigma0 always terminates. *)
lemma sha512_avx__Sigma0_terminates : islossless M.sha512_avx__Sigma0.
proof.
  proc.    (* replace M.sha512_avx__Sigma0 by its body *)
  by auto. (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: sha512_avx__rotate_state always terminates. *)
lemma sha512_avx__rotate_state_terminates : islossless M.sha512_avx__rotate_state.
proof.
  proc. (* replace M.sha512_avx__rotate_state by its body *)
  wp.

  while (true) (i). (* loop: i counts down to 0 *)

  (* while: code in loop *)
  - move=> z. auto.
    move=> &hr [_ <-] /=. exact lt_decr. (* i shrinks by one, so the variant shrinks *)

  (* while: code before loop *)
  - auto. move=> &hr _ /= i1.
    exact gt0_stop. (* loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: sha512_avx__sha_round always terminates. *)
lemma sha512_avx__sha_round_terminates : islossless M.sha512_avx__sha_round.
proof.
  proc.                                         (* replace M.sha512_avx__sha_round by its body *)
  wp. call sha512_avx__rotate_state_terminates. (* SHA-512: sha512_avx__rotate_state always terminates *)
  wp. call sha512_avx__Sigma0_terminates.       (* SHA-512: sha512_avx__Sigma0 always terminates *)
  wp. call sha512_avx__Maj_terminates.          (* SHA-512: sha512_avx__Maj always terminates *)
  wp. call sha512_avx__Ch_terminates.           (* SHA-512: sha512_avx__Ch always terminates *)
  wp. call sha512_avx__Sigma1_terminates.       (* SHA-512: sha512_avx__Sigma1 always terminates *)
  by auto.                                      (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: sha512_avx__round_0_63 always terminates. *)
lemma sha512_avx__round_0_63_terminates : islossless M.sha512_avx__round_0_63.
proof.
  proc. (* replace M.sha512_avx__round_0_63 by its body *)

  while (true) (4 - i). (* the block loop: i counts up to 4 *)

  (* while: code in the block loop *)
  - move=> z. wp.

    while (true) (128 - to_uint j). (* the round loop: j counts up to 128 in steps of 16 *)

    (* while: code in the round loop *)
    - move=> z0.
      wp. call sha512_avx__sha_round_terminates. (* SHA-512: sha_round always terminates *)
      wp. call sha512_avx__sha_round_terminates. (* SHA-512: sha_round always terminates *)
      wp. call sha512_avx__update_terminates.    (* SHA-512: update always terminates *)
      auto. move=> &hr [h <-].
      apply (ult_incrc _ 128 16 _ _ _ h) => //.  (* j grows by 16, so the variant shrinks *)

    (* while: code before the round loop *)
    - auto. move=> &hr [_ <-] j0. split.
      - by apply ult_stopc. (* the round loop stops once its variant is <= 0 *)
      - move=> _.
        exact lt_incr.      (* i grows by one, so the variant shrinks *)

  (* while: code before the block loop *)
  - auto. move=> &hr _ i0.
    exact lt_stop. (* the block loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: sha512_avx__round_64_79 always terminates. *)
lemma sha512_avx__round_64_79_terminates : islossless M.sha512_avx__round_64_79.
proof.
  proc. (* replace M.sha512_avx__round_64_79 by its body *)
  wp.

  while (true) (80 - i). (* loop: i counts up to 80 *)

  (* while: code in loop *)
  - move=> z.
    wp. call sha512_avx__sha_round_terminates. (* SHA-512: sha512_avx__sha_round always terminates *)
    auto. move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before loop *)
  - auto. move=> &hr _ /= i1.
    exact lt_stop. (* loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: sha512_avx__accumulate_state always terminates. *)
lemma sha512_avx__accumulate_state_terminates : islossless M.sha512_avx__accumulate_state.
proof.
  proc. (* replace M.sha512_avx__accumulate_state by its body *)
  wp.

  while (true) (inc - i). (* loop: i counts up to inc *)

  (* while: code in loop *)
  - move=> z. auto.
    move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before loop *)
  - auto. move=> &hr _ /= i1.
    exact lt_stop. (* loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: sha512_avx__sha512_compress_avx always terminates. *)
lemma sha512_avx__sha512_compress_avx_terminates : islossless M.sha512_avx__sha512_compress_avx.
proof.
  proc.                                             (* replace M.sha512_avx__sha512_compress_avx by its body *)
  wp. call sha512_avx__accumulate_state_terminates. (* SHA-512: sha512_avx__accumulate_state always terminates *)
  wp. call sha512_avx__round_64_79_terminates.      (* SHA-512: sha512_avx__round_64_79 always terminates *)
  wp. call sha512_avx__round_0_63_terminates.       (* SHA-512: sha512_avx__round_0_63 always terminates *)
  wp. call sha512_avx__load_data_terminates.        (* SHA-512: sha512_avx__load_data always terminates *)
  wp. call sha512_avx__copy_state_terminates.       (* SHA-512: sha512_avx__copy_state always terminates *)
  by auto.                                          (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: sha512_firstblock___SHA512_blocks_0_ref_array always terminates. *)
lemma sha512_firstblock___SHA512_blocks_0_ref_array_terminates : islossless M.sha512_firstblock___SHA512_blocks_0_ref_array.
proof.
  proc.                (* replace M.sha512_firstblock___SHA512_blocks_0_ref_array by its body *)
  wp.
  seq 11 : true => //. (* split after the loop over the 256-byte blocks *)

  (* seq: code up to the loop over the 256-byte blocks *)
  - sp.

    if. (* the message holds at least 256 bytes *)

    (* if: 256 <= inlen *)
    - conseq (: true ==> true) => //. (* drop the facts about inlen *)

      while (true) (to_uint inlen). (* the block loop: inlen counts down by 256 *)

      (* while: code in the block loop *)
      - move=> z.
        wp. call sha512_avx2__sha512_compress_avx2_terminates. (* SHA-512: sha512_compress_avx2 always terminates *)

        while (true) (32 - t). (* the word loop: t counts up to 32 *)

        (* while: code in the word loop *)
        - move=> z0. auto.
          move=> &hr [_ <-]. exact lt_incr. (* t grows by one, so the variant shrinks *)

        (* while: code before the word loop *)
        - auto. move=> &hr [h <-] t0. split.
          - exact lt_stop.                      (* the word loop stops once its variant is <= 0 *)
          - move=> _.
            apply (ule_decr _ _ 256 _ h) => //. (* inlen shrinks by 256, so the variant shrinks *)

      (* while: code before the block loop *)
      - auto. move=> &hr _ n0.
        by apply ule_stop. (* the block loop stops once its variant is <= 0 *)

    (* if: inlen < 256 *)
    - by auto. (* only simple assignments remain *)

  (* seq: code after the loop over the 256-byte blocks *)
  - if. (* a 128-byte block remains *)

    (* if: 128 <= inlen %% 256 *)
    - conseq (: true ==> true) => //.                      (* drop the facts about inlen *)
      wp. call sha512_avx__sha512_compress_avx_terminates. (* SHA-512: sha512_compress_avx always terminates *)

      while (true) (16 - t). (* the word loop: t counts up to 16 *)

      (* while: code in the word loop *)
      - move=> z. auto.
        move=> &hr [_ <-]. exact lt_incr. (* t grows by one, so the variant shrinks *)

      (* while: code before the word loop *)
      - auto. move=> &hr _ t0.
        exact lt_stop. (* the word loop stops once its variant is <= 0 *)

    (* if: inlen %% 256 < 128 *)
    - by auto. (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: sha512_firstblock__sha512_initH_cache always terminates. *)
lemma sha512_firstblock__sha512_initH_cache_terminates : islossless M.sha512_firstblock__sha512_initH_cache.
proof.
  proc. (* replace M.sha512_firstblock__sha512_initH_cache by its body *)
  wp.

  while (true) (8 - i). (* loop 3: i counts up to 8 *)

  (* while: code in loop 3 *)
  - move=> z. auto.
    move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before loop 3 *)
  - wp. call sha512_firstblock___SHA512_blocks_0_ref_array_terminates. (* SHA-512: sha512_firstblock___SHA512_blocks_0_ref_array always terminates *)
    wp. call SHA512_initH_ref_terminates.                              (* SHA-512: SHA512_initH_ref always terminates *)
    wp.

    while (true) (spx_n - i). (* loop 2: i counts up to spx_n *)

    (* while: code in loop 2 *)
    - move=> z. auto.
      move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

    (* while: code before loop 2 *)
    - wp.

      while (true) (inc - i). (* loop 1: i counts up to inc *)

      (* while: code in loop 1 *)
      - move=> z. auto.
        move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

      (* while: code before loop 1 *)
      - auto. move=> &hr _ /= i1. split.
        - exact lt_stop.   (* loop 1 stops once its variant is <= 0 *)
        - move=> _ /= i2. split.
          - exact lt_stop. (* loop 2 stops once its variant is <= 0 *)
          - move=> _ /= i3.
            exact lt_stop. (* loop 3 stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: __SHA512_ROTR_ref always terminates. *)
lemma SHA512_ROTR_ref_terminates : islossless M.__SHA512_ROTR_ref.
proof.
  proc.    (* replace M.__SHA512_ROTR_ref by its body *)
  by auto. (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: __SHA512_SHR_ref always terminates. *)
lemma SHA512_SHR_ref_terminates : islossless M.__SHA512_SHR_ref.
proof.
  proc.    (* replace M.__SHA512_SHR_ref by its body *)
  by auto. (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: __SHA512_SSIG1_ref always terminates. *)
lemma SHA512_SSIG1_ref_terminates : islossless M.__SHA512_SSIG1_ref.
proof.
  proc.                                (* replace M.__SHA512_SSIG1_ref by its body *)
  wp. call SHA512_SHR_ref_terminates.  (* SHA-512: SHA512_SHR_ref always terminates *)
  wp. call SHA512_ROTR_ref_terminates. (* SHA-512: SHA512_ROTR_ref always terminates *)
  wp. call SHA512_ROTR_ref_terminates. (* SHA-512: SHA512_ROTR_ref always terminates *)
  by auto.                             (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: __SHA512_SSIG0_ref always terminates. *)
lemma SHA512_SSIG0_ref_terminates : islossless M.__SHA512_SSIG0_ref.
proof.
  proc.                                (* replace M.__SHA512_SSIG0_ref by its body *)
  wp. call SHA512_SHR_ref_terminates.  (* SHA-512: SHA512_SHR_ref always terminates *)
  wp. call SHA512_ROTR_ref_terminates. (* SHA-512: SHA512_ROTR_ref always terminates *)
  wp. call SHA512_ROTR_ref_terminates. (* SHA-512: SHA512_ROTR_ref always terminates *)
  by auto.                             (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: __SHA512_Wt_ptr_ref always terminates. *)
lemma SHA512_Wt_ptr_ref_terminates : islossless M.__SHA512_Wt_ptr_ref.
proof.
  proc.                                 (* replace M.__SHA512_Wt_ptr_ref by its body *)
  wp. call SHA512_SSIG0_ref_terminates. (* SHA-512: SHA512_SSIG0_ref always terminates *)
  wp. call SHA512_SSIG1_ref_terminates. (* SHA-512: SHA512_SSIG1_ref always terminates *)
  by auto.                              (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: __SHA512_load_H_ref always terminates. *)
lemma SHA512_load_H_ref_terminates : islossless M.__SHA512_load_H_ref.
proof.
  proc.    (* replace M.__SHA512_load_H_ref by its body *)
  by auto. (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: __SHA512_BSIG1_ref always terminates. *)
lemma SHA512_BSIG1_ref_terminates : islossless M.__SHA512_BSIG1_ref.
proof.
  proc.                                (* replace M.__SHA512_BSIG1_ref by its body *)
  wp. call SHA512_ROTR_ref_terminates. (* SHA-512: SHA512_ROTR_ref always terminates *)
  wp. call SHA512_ROTR_ref_terminates. (* SHA-512: SHA512_ROTR_ref always terminates *)
  wp. call SHA512_ROTR_ref_terminates. (* SHA-512: SHA512_ROTR_ref always terminates *)
  by auto.                             (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: __SHA512_CH_ref always terminates. *)
lemma SHA512_CH_ref_terminates : islossless M.__SHA512_CH_ref.
proof.
  proc.    (* replace M.__SHA512_CH_ref by its body *)
  by auto. (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: __SHA512_BSIG0_ref always terminates. *)
lemma SHA512_BSIG0_ref_terminates : islossless M.__SHA512_BSIG0_ref.
proof.
  proc.                                (* replace M.__SHA512_BSIG0_ref by its body *)
  wp. call SHA512_ROTR_ref_terminates. (* SHA-512: SHA512_ROTR_ref always terminates *)
  wp. call SHA512_ROTR_ref_terminates. (* SHA-512: SHA512_ROTR_ref always terminates *)
  wp. call SHA512_ROTR_ref_terminates. (* SHA-512: SHA512_ROTR_ref always terminates *)
  by auto.                             (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: __SHA512_MAJ_ref always terminates. *)
lemma SHA512_MAJ_ref_terminates : islossless M.__SHA512_MAJ_ref.
proof.
  proc.    (* replace M.__SHA512_MAJ_ref by its body *)
  by auto. (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: __SHA512_store_H_ref always terminates. *)
lemma SHA512_store_H_ref_terminates : islossless M.__SHA512_store_H_ref.
proof.
  proc.    (* replace M.__SHA512_store_H_ref by its body *)
  by auto. (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: sha512_hmac_inner__compress always terminates. *)
lemma sha512_hmac_inner__compress_terminates : islossless M.sha512_hmac_inner__compress.
proof.
  proc.                                   (* replace M.sha512_hmac_inner__compress by its body *)
  wp. call SHA512_store_H_ref_terminates. (* SHA-512: SHA512_store_H_ref always terminates *)
  wp.

  while (true) (80 - to_uint tr). (* loop 3: tr counts up to 80 *)

  (* while: code in loop 3 *)
  - move=> z.
    wp. call SHA512_MAJ_ref_terminates.     (* SHA-512: SHA512_MAJ_ref always terminates *)
    wp. call SHA512_BSIG0_ref_terminates.   (* SHA-512: SHA512_BSIG0_ref always terminates *)
    wp. call SHA512_CH_ref_terminates.      (* SHA-512: SHA512_CH_ref always terminates *)
    wp. call SHA512_BSIG1_ref_terminates.   (* SHA-512: SHA512_BSIG1_ref always terminates *)
    auto. move=> &hr [h <-] /=.
    apply (ult_incrc _ 80 1 _ _ _ h) => //. (* tr grows by one, so the variant shrinks *)

  (* while: code before loop 3 *)
  - wp. call SHA512_load_H_ref_terminates. (* SHA-512: SHA512_load_H_ref always terminates *)
    wp.

    while (true) (80 - t). (* loop 2: t counts up to 80 *)

    (* while: code in loop 2 *)
    - move=> z.
      wp. call SHA512_Wt_ptr_ref_terminates.     (* SHA-512: SHA512_Wt_ptr_ref always terminates *)
      auto. move=> &hr [_ <-] /=. exact lt_incr. (* t grows by one, so the variant shrinks *)

    (* while: code before loop 2 *)
    - wp.

      while (true) (16 - t). (* loop 1: t counts up to 16 *)

      (* while: code in loop 1 *)
      - move=> z. auto.
        move=> &hr [_ <-] /=. exact lt_incr. (* t grows by one, so the variant shrinks *)

      (* while: code before loop 1 *)
      - auto. move=> &hr _ /= t1. split.
        - exact lt_stop.        (* loop 1 stops once its variant is <= 0 *)
        - move=> _ /= t2. split.
          - exact lt_stop.      (* loop 2 stops once its variant is <= 0 *)
          - move=> _ /= tr3.
            by apply ult_stopc. (* loop 3 stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: sha512_hmac_inner__absorb_fixed always terminates. *)
lemma sha512_hmac_inner__absorb_fixed_terminates : islossless M.sha512_hmac_inner__absorb_fixed.
proof.
  proc. (* replace M.sha512_hmac_inner__absorb_fixed by its body *)

  while (true) (to_uint target - to_uint idx_W). (* the tail loop: idx_W counts up to target *)

  (* while: code in the tail loop *)
  - move=> z. auto.
    move=> &hr [h <-]. exact (ult_incr _ _ h). (* idx_W grows by one, so the variant shrinks *)

  (* while: code before the tail loop *)
  - wp.

    while (true) (to_uint in_len). (* the block loop: in_len counts down by 128 *)

    (* while: code in the block loop *)
    - move=> z.
      wp. call sha512_hmac_inner__compress_terminates. (* SHA-512: compress always terminates *)

      while (true) (128 - to_uint idx_W). (* the byte loop: idx_W counts up to 128 *)

      (* while: code in the byte loop *)
      - move=> z0. auto.
        move=> &hr [h <-].
        apply (ult_incrc _ 128 1 _ _ _ h) => //. (* idx_W grows by one, so the variant shrinks *)

      (* while: code before the byte loop *)
      - auto. move=> &hr [h <-] idx0. split.
        - by apply ult_stopc.                 (* the byte loop stops once its variant is <= 0 *)
        - move=> _.
          apply (ule_decr _ _ 128 _ h) => //. (* in_len shrinks by 128, so the variant shrinks *)

    (* while: code before the block loop *)
    - wp. sp.

      if. (* the prefix fills the current block *)

      (* if: avail <= in_len *)
      - wp. call sha512_hmac_inner__compress_terminates. (* SHA-512: compress always terminates *)

        while (true) (128 - to_uint idx_W). (* the byte loop: idx_W counts up to 128 *)

        (* while: code in the byte loop *)
        - move=> z. auto.
          move=> &hr [h <-].
          apply (ult_incrc _ 128 1 _ _ _ h) => //. (* idx_W grows by one, so the variant shrinks *)

        (* while: code before the byte loop *)
        - auto. move=> &hr _ idx0. split.
          - by apply ult_stopc.  (* the byte loop stops once its variant is <= 0 *)
          - move=> _ idx1 len1. split.
            - by apply ule_stop. (* the block loop stops once its variant is <= 0 *)
            - move=> _ /= idx2.
              exact ult_stop.    (* the tail loop stops once its variant is <= 0 *)

      (* if: in_len < avail *)
      - auto. move=> &hr _ idx1 len1. split.
        - by apply ule_stop. (* the block loop stops once its variant is <= 0 *)
        - move=> _ /= idx2.
          exact ult_stop.    (* the tail loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: sha512_hmac_inner__absorb_pointer always terminates. *)
lemma sha512_hmac_inner__absorb_pointer_terminates : islossless M.sha512_hmac_inner__absorb_pointer.
proof.
  proc. (* replace M.sha512_hmac_inner__absorb_pointer by its body *)

  while (true) (to_uint target - to_uint idx_W). (* the tail loop: idx_W counts up to target *)

  (* while: code in the tail loop *)
  - move=> z. auto.
    move=> &hr [h <-]. exact (ult_incr _ _ h). (* idx_W grows by one, so the variant shrinks *)

  (* while: code before the tail loop *)
  - wp.

    while (true) (to_uint in_len). (* the block loop: in_len counts down by 128 *)

    (* while: code in the block loop *)
    - move=> z.
      wp. call sha512_hmac_inner__compress_terminates. (* SHA-512: compress always terminates *)

      while (true) (128 - to_uint idx_W). (* the byte loop: idx_W counts up to 128 *)

      (* while: code in the byte loop *)
      - move=> z0. auto.
        move=> &hr [h <-].
        apply (ult_incrc _ 128 1 _ _ _ h) => //. (* idx_W grows by one, so the variant shrinks *)

      (* while: code before the byte loop *)
      - auto. move=> &hr [h <-] idx0. split.
        - by apply ult_stopc.                 (* the byte loop stops once its variant is <= 0 *)
        - move=> _.
          apply (ule_decr _ _ 128 _ h) => //. (* in_len shrinks by 128, so the variant shrinks *)

    (* while: code before the block loop *)
    - wp.
      conseq (: _ ==> true). (* the stop conditions do not depend on the code *)
      - move=> &hr _ /= idx0 len0. split.
        - by apply ule_stop. (* the block loop stops once its variant is <= 0 *)
        - move=> _ idx1.
          exact ult_stop.    (* the tail loop stops once its variant is <= 0 *)
      - sp.

        if. (* the message fills the current block *)

        (* if: avail <= in_len *)
        - conseq (: true ==> true) => //.                  (* drop the facts about in_len *)
          wp. call sha512_hmac_inner__compress_terminates. (* SHA-512: compress always terminates *)

          while (true) (128 - to_uint idx_W). (* the byte loop: idx_W counts up to 128 *)

          (* while: code in the byte loop *)
          - move=> z. auto.
            move=> &hr [h <-].
            apply (ult_incrc _ 128 1 _ _ _ h) => //. (* idx_W grows by one, so the variant shrinks *)

          (* while: code before the byte loop *)
          - auto. move=> &hr _ idx0.
            by apply ult_stopc. (* the byte loop stops once its variant is <= 0 *)

        (* if: in_len < avail *)
        - by auto. (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: sha512_hmac_inner__finish always terminates. *)
lemma sha512_hmac_inner__finish_terminates : islossless M.sha512_hmac_inner__finish.
proof.
  proc.                                        (* replace M.sha512_hmac_inner__finish by its body *)
  call sha512_hmac_inner__compress_terminates. (* SHA-512: compress always terminates *)

  while (true) (to_uint idx_W). (* the length loop: idx_W counts down to 112 *)

  (* while: code in the length loop *)
  - move=> z. auto.
    move=> &hr [h <-].
    apply (ule_decr _ _ 1 _ h) => //. (* idx_W shrinks by one, so the variant shrinks *)

  (* while: code before the length loop *)
  - wp.
    conseq (: _ ==> true). (* the stop condition does not depend on the code *)
    - move=> &hr _ idx0. split.
      - by apply ule_stop. (* the length loop stops once its variant is <= 0 *)
      - done.
    - seq 3 : true => //.  (* split after the separator byte *)

      (* seq: code up to the separator byte *)
      - sp.

        if. (* the separator byte fills the block *)

        (* if: idx_W = 128 *)
        - wp. call sha512_hmac_inner__compress_terminates. (* SHA-512: compress always terminates *)
          by auto.

        (* if: idx_W <> 128 *)
        - by auto. (* only simple assignments remain *)

      (* seq: code after the separator byte *)
      - if. (* room for the length field *)

        (* if: idx_W < 112 *)
        - while (true) (112 - to_uint idx_W). (* the zero loop: idx_W counts up to 112 *)

          (* while: code in the zero loop *)
          - move=> z. auto.
            move=> &hr [h <-].
            apply (ult_incrc _ 112 1 _ _ _ h) => //. (* idx_W grows by one, so the variant shrinks *)

          (* while: code before the zero loop *)
          - auto. move=> &hr _ idx0.
            by apply ult_stopc. (* the zero loop stops once its variant is <= 0 *)

        (* if: 112 <= idx_W *)
        - while (true) (112 - to_uint idx_W). (* the zero loop of the next block: idx_W counts up to 112 *)

          (* while: code in the zero loop of the next block *)
          - move=> z. auto.
            move=> &hr [h <-].
            apply (ult_incrc _ 112 1 _ _ _ h) => //. (* idx_W grows by one, so the variant shrinks *)

          (* while: code before the zero loop of the next block *)
          - wp. call sha512_hmac_inner__compress_terminates. (* SHA-512: compress always terminates *)

            while (true) (128 - to_uint idx_W). (* the zero loop: idx_W counts up to 128 *)

            (* while: code in the zero loop *)
            - move=> z. auto.
              move=> &hr [h <-].
              apply (ult_incrc _ 128 1 _ _ _ h) => //. (* idx_W grows by one, so the variant shrinks *)

            (* while: code before the zero loop *)
            - auto. move=> &hr _ idx0. split.
              - by apply ult_stopc. (* the zero loop stops once its variant is <= 0 *)
              - move=> _ idx1.
                by apply ult_stopc. (* the zero loop of the next block stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: __SHA512_store_ref_array always terminates. *)
lemma SHA512_store_ref_array_terminates : islossless M.__SHA512_store_ref_array.
proof.
  proc. (* replace M.__SHA512_store_ref_array by its body *)
  wp.

  while (true) (8 - i). (* loop: i counts up to 8 *)

  (* while: code in loop *)
  - move=> z. auto.
    move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before loop *)
  - auto. move=> &hr _ /= i1.
    exact lt_stop. (* loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: sha512_hmac_inner__sha512_absorb always terminates. *)
lemma sha512_hmac_inner__sha512_absorb_terminates : islossless M.sha512_hmac_inner__sha512_absorb.
proof.
  proc.                                                  (* replace M.sha512_hmac_inner__sha512_absorb by its body *)
  wp. call SHA512_store_ref_array_terminates.            (* SHA-512: store_ref_array always terminates *)
  wp. call sha512_hmac_inner__finish_terminates.         (* SHA-512: finish always terminates *)
  wp. call sha512_hmac_inner__absorb_pointer_terminates. (* SHA-512: absorb_pointer always terminates *)
  wp. call sha512_hmac_inner__absorb_pointer_terminates. (* SHA-512: absorb_pointer always terminates *)
  wp.
  seq 15 : true => //.                                   (* split after the first length byte *)

  (* seq: code up to the first length byte *)
  - seq 14 : true => //. (* split before the first length byte *)

    (* seq: code before the first length byte *)
    - wp. call sha512_hmac_inner__absorb_fixed_terminates. (* SHA-512: absorb_fixed always terminates *)
      wp. call SHA512_initH_ref_terminates.                (* SHA-512: initH_ref always terminates *)
      by auto.

    (* seq: the first length byte *)
    - if. (* the byte fills the block *)

      (* if: idx_W = 128 *)
      - wp. call sha512_hmac_inner__compress_terminates. (* SHA-512: compress always terminates *)
        by auto.

      (* if: idx_W <> 128 *)
      - by auto. (* only simple assignments remain *)

  (* seq: code after the first length byte *)
  - sp.

    if. (* the second length byte fills the block *)

    (* if: idx_W = 128 *)
    - wp. call sha512_hmac_inner__compress_terminates. (* SHA-512: compress always terminates *)
      by auto.

    (* if: idx_W <> 128 *)
    - by auto. (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: sha512_hmac_outer____SHA512_lastblocks_ref_array always terminates. *)
lemma sha512_hmac_outer____SHA512_lastblocks_ref_array_terminates : islossless M.sha512_hmac_outer____SHA512_lastblocks_ref_array.
proof.
  proc. (* replace M.sha512_hmac_outer____SHA512_lastblocks_ref_array by its body *)

  while (0 < to_uint j) (to_uint i). (* the padding loop: i counts down to j *)

  (* while: code in the padding loop *)
  - move=> z. auto.
    move=> &hr [[hj h] <-]. split.
    - exact hj.                   (* j stays positive *)
    - apply (ule_decr _ _ 1 _ h). (* i shrinks by one, so the variant shrinks *)
      split.
      - done.
      - move=> _. move: hj.
        by smt().                 (* 1 <= j *)

  (* while: code before the padding loop *)
  - wp.

    while (true) (to_uint inlen - to_uint i). (* the byte loop: i counts up to inlen *)

    (* while: code in the byte loop *)
    - move=> z. auto.
      move=> &hr [h <-]. exact (ult_incr _ _ h). (* i grows by one, so the variant shrinks *)

    (* while: code before the byte loop *)
    - wp.

      while (true) (32 - k). (* the clearing loop: k counts up to 32 *)

      (* while: code in the clearing loop *)
      - move=> z. auto.
        move=> &hr [_ <-]. exact lt_incr. (* k grows by one, so the variant shrinks *)

      (* while: code before the clearing loop *)
      - auto. move=> &hr _ k0. split.
        - exact lt_stop.         (* the clearing loop stops once its variant is <= 0 *)
        - move=> _ i0. split.
          - exact ult_stop.      (* the byte loop stops once its variant is <= 0 *)
          - move=> _.
            case: (inlen{hr} \ult W64.of_int 112) => _ /= i1.
            - by apply ule_stop. (* the padding loop stops once its variant is <= 0 *)
            - by apply ule_stop. (* the padding loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: _SHA512_blocks_1_ref always terminates. *)
lemma SHA512_blocks_1_ref_terminates : islossless M._SHA512_blocks_1_ref.
proof.
  proc. (* replace M._SHA512_blocks_1_ref by its body *)
  sp.   (* move the leading assignments into the precondition *)

  if. (* one block or two *)

  (* if: nblocks = 1 *)
  - wp. call sha512_avx__sha512_compress_avx_terminates. (* SHA-512: sha512_compress_avx always terminates *)
    wp.

    while (true) (16 - t). (* the word loop: t counts up to 16 *)

    (* while: code in the word loop *)
    - move=> z. auto.
      move=> &hr [_ <-]. exact lt_incr. (* t grows by one, so the variant shrinks *)

    (* while: code before the word loop *)
    - auto. move=> &hr _ t0.
      exact lt_stop. (* the word loop stops once its variant is <= 0 *)

  (* if: nblocks <> 1 *)
  - wp. call sha512_avx2__sha512_compress_avx2_terminates. (* SHA-512: sha512_compress_avx2 always terminates *)
    wp.

    while (true) (32 - t). (* the word loop: t counts up to 32 *)

    (* while: code in the word loop *)
    - move=> z. auto.
      move=> &hr [_ <-]. exact lt_incr. (* t grows by one, so the variant shrinks *)

    (* while: code before the word loop *)
    - auto. move=> &hr _ t0.
      exact lt_stop. (* the word loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: sha512_hmac_outer__sha512 always terminates. *)
lemma sha512_hmac_outer__sha512_terminates : islossless M.sha512_hmac_outer__sha512.
proof.
  proc.                                                                 (* replace M.sha512_hmac_outer__sha512 by its body *)
  wp. call SHA512_store_ref_array_terminates.                           (* SHA-512: SHA512_store_ref_array always terminates *)
  wp. call SHA512_blocks_1_ref_terminates.                              (* SHA-512: SHA512_blocks_1_ref always terminates *)
  wp. call sha512_hmac_outer____SHA512_lastblocks_ref_array_terminates. (* SHA-512: sha512_hmac_outer____SHA512_lastblocks_ref_array always terminates *)
  wp.

  while (true) (inc - i). (* loop 2: i counts up to inc *)

  (* while: code in loop 2 *)
  - move=> z.
    wp. call sha512_avx__sha512_compress_avx_terminates. (* SHA-512: sha512_avx__sha512_compress_avx always terminates *)
    auto. move=> &hr [_ <-] /=. exact lt_incr.           (* i grows by one, so the variant shrinks *)

  (* while: code before loop 2 *)
  - wp.

    while (true) (inc - i). (* loop 1: i counts up to inc *)

    (* while: code in loop 1 *)
    - move=> z.
      wp. call sha512_avx2__sha512_compress_avx2_terminates. (* SHA-512: sha512_avx2__sha512_compress_avx2 always terminates *)
      auto. move=> &hr [_ <-] /=. exact lt_incr.             (* i grows by one, so the variant shrinks *)

    (* while: code before loop 1 *)
    - wp. call SHA512_initH_ref_terminates. (* SHA-512: SHA512_initH_ref always terminates *)
      auto. move=> &hr _ /= i1. split.
      - exact lt_stop0.                     (* loop 1 stops once its variant is <= 0 *)
      - move=> _ /= i2.
        exact lt_stop.                      (* loop 2 stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: sha512_mgf1_msg__compress always terminates. *)
lemma sha512_mgf1_msg__compress_terminates : islossless M.sha512_mgf1_msg__compress.
proof.
  proc.                                   (* replace M.sha512_mgf1_msg__compress by its body *)
  wp. call SHA512_store_H_ref_terminates. (* SHA-512: SHA512_store_H_ref always terminates *)
  wp.

  while (true) (80 - to_uint tr). (* loop 3: tr counts up to 80 *)

  (* while: code in loop 3 *)
  - move=> z.
    wp. call SHA512_MAJ_ref_terminates.     (* SHA-512: SHA512_MAJ_ref always terminates *)
    wp. call SHA512_BSIG0_ref_terminates.   (* SHA-512: SHA512_BSIG0_ref always terminates *)
    wp. call SHA512_CH_ref_terminates.      (* SHA-512: SHA512_CH_ref always terminates *)
    wp. call SHA512_BSIG1_ref_terminates.   (* SHA-512: SHA512_BSIG1_ref always terminates *)
    auto. move=> &hr [h <-] /=.
    apply (ult_incrc _ 80 1 _ _ _ h) => //. (* tr grows by one, so the variant shrinks *)

  (* while: code before loop 3 *)
  - wp. call SHA512_load_H_ref_terminates. (* SHA-512: SHA512_load_H_ref always terminates *)
    wp.

    while (true) (80 - t). (* loop 2: t counts up to 80 *)

    (* while: code in loop 2 *)
    - move=> z.
      wp. call SHA512_Wt_ptr_ref_terminates.     (* SHA-512: SHA512_Wt_ptr_ref always terminates *)
      auto. move=> &hr [_ <-] /=. exact lt_incr. (* t grows by one, so the variant shrinks *)

    (* while: code before loop 2 *)
    - wp.

      while (true) (16 - t). (* loop 1: t counts up to 16 *)

      (* while: code in loop 1 *)
      - move=> z. auto.
        move=> &hr [_ <-] /=. exact lt_incr. (* t grows by one, so the variant shrinks *)

      (* while: code before loop 1 *)
      - auto. move=> &hr _ /= t1. split.
        - exact lt_stop.        (* loop 1 stops once its variant is <= 0 *)
        - move=> _ /= t2. split.
          - exact lt_stop.      (* loop 2 stops once its variant is <= 0 *)
          - move=> _ /= tr3.
            by apply ult_stopc. (* loop 3 stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: sha512_mgf1_msg__absorb_fixed always terminates. *)
lemma sha512_mgf1_msg__absorb_fixed_terminates : islossless M.sha512_mgf1_msg__absorb_fixed.
proof.
  proc. (* replace M.sha512_mgf1_msg__absorb_fixed by its body *)

  while (true) (to_uint target - to_uint idx_W). (* the tail loop: idx_W counts up to target *)

  (* while: code in the tail loop *)
  - move=> z. auto.
    move=> &hr [h <-]. exact (ult_incr _ _ h). (* idx_W grows by one, so the variant shrinks *)

  (* while: code before the tail loop *)
  - wp.

    while (true) (to_uint in_len). (* the block loop: in_len counts down by 128 *)

    (* while: code in the block loop *)
    - move=> z.
      wp. call sha512_mgf1_msg__compress_terminates. (* SHA-512: compress always terminates *)

      while (true) (128 - to_uint idx_W). (* the byte loop: idx_W counts up to 128 *)

      (* while: code in the byte loop *)
      - move=> z0. auto.
        move=> &hr [h <-].
        apply (ult_incrc _ 128 1 _ _ _ h) => //. (* idx_W grows by one, so the variant shrinks *)

      (* while: code before the byte loop *)
      - auto. move=> &hr [h <-] idx0. split.
        - by apply ult_stopc.                 (* the byte loop stops once its variant is <= 0 *)
        - move=> _.
          apply (ule_decr _ _ 128 _ h) => //. (* in_len shrinks by 128, so the variant shrinks *)

    (* while: code before the block loop *)
    - wp. sp.

      if. (* the prefix fills the current block *)

      (* if: avail <= in_len *)
      - wp. call sha512_mgf1_msg__compress_terminates. (* SHA-512: compress always terminates *)

        while (true) (128 - to_uint idx_W). (* the byte loop: idx_W counts up to 128 *)

        (* while: code in the byte loop *)
        - move=> z. auto.
          move=> &hr [h <-].
          apply (ult_incrc _ 128 1 _ _ _ h) => //. (* idx_W grows by one, so the variant shrinks *)

        (* while: code before the byte loop *)
        - auto. move=> &hr _ idx0. split.
          - by apply ult_stopc.  (* the byte loop stops once its variant is <= 0 *)
          - move=> _ idx1 len1. split.
            - by apply ule_stop. (* the block loop stops once its variant is <= 0 *)
            - move=> _ /= idx2.
              exact ult_stop.    (* the tail loop stops once its variant is <= 0 *)

      (* if: in_len < avail *)
      - auto. move=> &hr _ idx1 len1. split.
        - by apply ule_stop. (* the block loop stops once its variant is <= 0 *)
        - move=> _ /= idx2.
          exact ult_stop.    (* the tail loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: sha512_mgf1_msg__absorb_pointer always terminates. *)
lemma sha512_mgf1_msg__absorb_pointer_terminates : islossless M.sha512_mgf1_msg__absorb_pointer.
proof.
  proc. (* replace M.sha512_mgf1_msg__absorb_pointer by its body *)

  while (true) (to_uint target - to_uint idx_W). (* the tail loop: idx_W counts up to target *)

  (* while: code in the tail loop *)
  - move=> z. auto.
    move=> &hr [h <-]. exact (ult_incr _ _ h). (* idx_W grows by one, so the variant shrinks *)

  (* while: code before the tail loop *)
  - wp.

    while (true) (to_uint in_len). (* the block loop: in_len counts down by 128 *)

    (* while: code in the block loop *)
    - move=> z.
      wp. call sha512_mgf1_msg__compress_terminates. (* SHA-512: compress always terminates *)

      while (true) (128 - to_uint idx_W). (* the byte loop: idx_W counts up to 128 *)

      (* while: code in the byte loop *)
      - move=> z0. auto.
        move=> &hr [h <-].
        apply (ult_incrc _ 128 1 _ _ _ h) => //. (* idx_W grows by one, so the variant shrinks *)

      (* while: code before the byte loop *)
      - auto. move=> &hr [h <-] idx0. split.
        - by apply ult_stopc.                 (* the byte loop stops once its variant is <= 0 *)
        - move=> _.
          apply (ule_decr _ _ 128 _ h) => //. (* in_len shrinks by 128, so the variant shrinks *)

    (* while: code before the block loop *)
    - wp.
      conseq (: _ ==> true). (* the stop conditions do not depend on the code *)
      - move=> &hr _ /= idx0 len0. split.
        - by apply ule_stop. (* the block loop stops once its variant is <= 0 *)
        - move=> _ idx1.
          exact ult_stop.    (* the tail loop stops once its variant is <= 0 *)
      - sp.

        if. (* the message fills the current block *)

        (* if: avail <= in_len *)
        - conseq (: true ==> true) => //.                (* drop the facts about in_len *)
          wp. call sha512_mgf1_msg__compress_terminates. (* SHA-512: compress always terminates *)

          while (true) (128 - to_uint idx_W). (* the byte loop: idx_W counts up to 128 *)

          (* while: code in the byte loop *)
          - move=> z. auto.
            move=> &hr [h <-].
            apply (ult_incrc _ 128 1 _ _ _ h) => //. (* idx_W grows by one, so the variant shrinks *)

          (* while: code before the byte loop *)
          - auto. move=> &hr _ idx0.
            by apply ult_stopc. (* the byte loop stops once its variant is <= 0 *)

        (* if: in_len < avail *)
        - by auto. (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: sha512_mgf1_msg__finish always terminates. *)
lemma sha512_mgf1_msg__finish_terminates : islossless M.sha512_mgf1_msg__finish.
proof.
  proc.                                      (* replace M.sha512_mgf1_msg__finish by its body *)
  call sha512_mgf1_msg__compress_terminates. (* SHA-512: compress always terminates *)

  while (true) (to_uint idx_W). (* the length loop: idx_W counts down to 112 *)

  (* while: code in the length loop *)
  - move=> z. auto.
    move=> &hr [h <-].
    apply (ule_decr _ _ 1 _ h) => //. (* idx_W shrinks by one, so the variant shrinks *)

  (* while: code before the length loop *)
  - wp.
    conseq (: _ ==> true). (* the stop condition does not depend on the code *)
    - move=> &hr _ idx0. split.
      - by apply ule_stop. (* the length loop stops once its variant is <= 0 *)
      - done.
    - seq 3 : true => //.  (* split after the separator byte *)

      (* seq: code up to the separator byte *)
      - sp.

        if. (* the separator byte fills the block *)

        (* if: idx_W = 128 *)
        - wp. call sha512_mgf1_msg__compress_terminates. (* SHA-512: compress always terminates *)
          by auto.

        (* if: idx_W <> 128 *)
        - by auto. (* only simple assignments remain *)

      (* seq: code after the separator byte *)
      - if. (* room for the length field *)

        (* if: idx_W < 112 *)
        - while (true) (112 - to_uint idx_W). (* the zero loop: idx_W counts up to 112 *)

          (* while: code in the zero loop *)
          - move=> z. auto.
            move=> &hr [h <-].
            apply (ult_incrc _ 112 1 _ _ _ h) => //. (* idx_W grows by one, so the variant shrinks *)

          (* while: code before the zero loop *)
          - auto. move=> &hr _ idx0.
            by apply ult_stopc. (* the zero loop stops once its variant is <= 0 *)

        (* if: 112 <= idx_W *)
        - while (true) (112 - to_uint idx_W). (* the zero loop of the next block: idx_W counts up to 112 *)

          (* while: code in the zero loop of the next block *)
          - move=> z. auto.
            move=> &hr [h <-].
            apply (ult_incrc _ 112 1 _ _ _ h) => //. (* idx_W grows by one, so the variant shrinks *)

          (* while: code before the zero loop of the next block *)
          - wp. call sha512_mgf1_msg__compress_terminates. (* SHA-512: compress always terminates *)

            while (true) (128 - to_uint idx_W). (* the zero loop: idx_W counts up to 128 *)

            (* while: code in the zero loop *)
            - move=> z. auto.
              move=> &hr [h <-].
              apply (ult_incrc _ 128 1 _ _ _ h) => //. (* idx_W grows by one, so the variant shrinks *)

            (* while: code before the zero loop *)
            - auto. move=> &hr _ idx0. split.
              - by apply ult_stopc. (* the zero loop stops once its variant is <= 0 *)
              - move=> _ idx1.
                by apply ult_stopc. (* the zero loop of the next block stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: sha512_mgf1_msg__sha512_absorb always terminates. *)
lemma sha512_mgf1_msg__sha512_absorb_terminates : islossless M.sha512_mgf1_msg__sha512_absorb.
proof.
  proc.                                                (* replace M.sha512_mgf1_msg__sha512_absorb by its body *)
  wp. call SHA512_store_ref_array_terminates.          (* SHA-512: store_ref_array always terminates *)
  wp. call sha512_mgf1_msg__finish_terminates.         (* SHA-512: finish always terminates *)
  wp. call sha512_mgf1_msg__absorb_pointer_terminates. (* SHA-512: absorb_pointer always terminates *)
  wp. call sha512_mgf1_msg__absorb_pointer_terminates. (* SHA-512: absorb_pointer always terminates *)
  wp.
  seq 15 : true => //.                                 (* split after the first length byte *)

  (* seq: code up to the first length byte *)
  - seq 14 : true => //. (* split before the first length byte *)

    (* seq: code before the first length byte *)
    - wp. call sha512_mgf1_msg__absorb_fixed_terminates. (* SHA-512: absorb_fixed always terminates *)
      wp. call SHA512_initH_ref_terminates.              (* SHA-512: initH_ref always terminates *)
      by auto.

    (* seq: the first length byte *)
    - if. (* the byte fills the block *)

      (* if: idx_W = 128 *)
      - wp. call sha512_mgf1_msg__compress_terminates. (* SHA-512: compress always terminates *)
        by auto.

      (* if: idx_W <> 128 *)
      - by auto. (* only simple assignments remain *)

  (* seq: code after the first length byte *)
  - sp.

    if. (* the second length byte fills the block *)

    (* if: idx_W = 128 *)
    - wp. call sha512_mgf1_msg__compress_terminates. (* SHA-512: compress always terminates *)
      by auto.

    (* if: idx_W <> 128 *)
    - by auto. (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: sha512_mgf1_seed____SHA512_lastblocks_ref_array always terminates. *)
lemma sha512_mgf1_seed____SHA512_lastblocks_ref_array_terminates : islossless M.sha512_mgf1_seed____SHA512_lastblocks_ref_array.
proof.
  proc. (* replace M.sha512_mgf1_seed____SHA512_lastblocks_ref_array by its body *)

  while (0 < to_uint j) (to_uint i). (* the padding loop: i counts down to j *)

  (* while: code in the padding loop *)
  - move=> z. auto.
    move=> &hr [[hj h] <-]. split.
    - exact hj.                   (* j stays positive *)
    - apply (ule_decr _ _ 1 _ h). (* i shrinks by one, so the variant shrinks *)
      split.
      - done.
      - move=> _. move: hj.
        by smt().                 (* 1 <= j *)

  (* while: code before the padding loop *)
  - wp.

    while (true) (to_uint inlen - to_uint i). (* the byte loop: i counts up to inlen *)

    (* while: code in the byte loop *)
    - move=> z. auto.
      move=> &hr [h <-]. exact (ult_incr _ _ h). (* i grows by one, so the variant shrinks *)

    (* while: code before the byte loop *)
    - wp.

      while (true) (32 - k). (* the clearing loop: k counts up to 32 *)

      (* while: code in the clearing loop *)
      - move=> z. auto.
        move=> &hr [_ <-]. exact lt_incr. (* k grows by one, so the variant shrinks *)

      (* while: code before the clearing loop *)
      - auto. move=> &hr _ k0. split.
        - exact lt_stop.         (* the clearing loop stops once its variant is <= 0 *)
        - move=> _ i0. split.
          - exact ult_stop.      (* the byte loop stops once its variant is <= 0 *)
          - move=> _.
            case: (inlen{hr} \ult W64.of_int 112) => _ /= i1.
            - by apply ule_stop. (* the padding loop stops once its variant is <= 0 *)
            - by apply ule_stop. (* the padding loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: sha512_mgf1_seed__sha512 always terminates. *)
lemma sha512_mgf1_seed__sha512_terminates : islossless M.sha512_mgf1_seed__sha512.
proof.
  proc.                                                                (* replace M.sha512_mgf1_seed__sha512 by its body *)
  wp. call SHA512_store_ref_array_terminates.                          (* SHA-512: SHA512_store_ref_array always terminates *)
  wp. call SHA512_blocks_1_ref_terminates.                             (* SHA-512: SHA512_blocks_1_ref always terminates *)
  wp. call sha512_mgf1_seed____SHA512_lastblocks_ref_array_terminates. (* SHA-512: sha512_mgf1_seed____SHA512_lastblocks_ref_array always terminates *)
  wp.

  while (true) (inc - i). (* loop 2: i counts up to inc *)

  (* while: code in loop 2 *)
  - move=> z.
    wp. call sha512_avx__sha512_compress_avx_terminates. (* SHA-512: sha512_avx__sha512_compress_avx always terminates *)
    auto. move=> &hr [_ <-] /=. exact lt_incr.           (* i grows by one, so the variant shrinks *)

  (* while: code before loop 2 *)
  - wp.

    while (true) (inc - i). (* loop 1: i counts up to inc *)

    (* while: code in loop 1 *)
    - move=> z.
      wp. call sha512_avx2__sha512_compress_avx2_terminates. (* SHA-512: sha512_avx2__sha512_compress_avx2 always terminates *)
      auto. move=> &hr [_ <-] /=. exact lt_incr.             (* i grows by one, so the variant shrinks *)

    (* while: code before loop 1 *)
    - wp. call SHA512_initH_ref_terminates. (* SHA-512: SHA512_initH_ref always terminates *)
      auto. move=> &hr _ /= i1. split.
      - exact lt_stop.                      (* loop 1 stops once its variant is <= 0 *)
      - move=> _ /= i2.
        exact lt_stop.                      (* loop 2 stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: sha256_tl_1n___blocks_0_ref_array always terminates. *)
lemma sha256_tl_1n___blocks_0_ref_array_terminates : islossless M.sha256_tl_1n___blocks_0_ref_array.
proof.
  proc.                (* replace M.sha256_tl_1n___blocks_0_ref_array by its body *)
  wp.
  seq 11 : true => //. (* split after the loop over the 128-byte blocks *)

  (* seq: code up to the loop over the 128-byte blocks *)
  - sp.

    if. (* the message holds at least 128 bytes *)

    (* if: 128 <= inlen *)
    - conseq (: true ==> true) => //. (* drop the facts about inlen *)

      while (true) (to_uint inlen). (* the block loop: inlen counts down by 128 *)

      (* while: code in the block loop *)
      - move=> z.
        wp. call sha256_avx2__sha256_compress_avx2_terminates. (* SHA-256: sha256_compress_avx2 always terminates *)

        while (true) (16 - t). (* the word loop: t counts up to 16 *)

        (* while: code in the word loop *)
        - move=> z0. auto.
          move=> &hr [_ <-]. exact lt_incr. (* t grows by one, so the variant shrinks *)

        (* while: code before the word loop *)
        - auto. move=> &hr [h <-] t0. split.
          - exact lt_stop.                      (* the word loop stops once its variant is <= 0 *)
          - move=> _.
            apply (ule_decr _ _ 128 _ h) => //. (* inlen shrinks by 128, so the variant shrinks *)

      (* while: code before the block loop *)
      - auto. move=> &hr _ n0.
        by apply ule_stop. (* the block loop stops once its variant is <= 0 *)

    (* if: inlen < 128 *)
    - by auto. (* only simple assignments remain *)

  (* seq: code after the loop over the 128-byte blocks *)
  - if. (* a 64-byte block remains *)

    (* if: 64 <= inlen %% 128 *)
    - conseq (: true ==> true) => //.                      (* drop the facts about inlen *)
      wp. call sha256_avx__sha256_compress_avx_terminates. (* SHA-256: sha256_compress_avx always terminates *)

      while (true) (8 - t). (* the word loop: t counts up to 8 *)

      (* while: code in the word loop *)
      - move=> z. auto.
        move=> &hr [_ <-]. exact lt_incr. (* t grows by one, so the variant shrinks *)

      (* while: code before the word loop *)
      - auto. move=> &hr _ t0.
        exact lt_stop. (* the word loop stops once its variant is <= 0 *)

    (* if: inlen %% 128 < 64 *)
    - by auto. (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: sha256_tl_1n____lastblocks_ref_array always terminates. *)
lemma sha256_tl_1n____lastblocks_ref_array_terminates : islossless M.sha256_tl_1n____lastblocks_ref_array.
proof.
  proc. (* replace M.sha256_tl_1n____lastblocks_ref_array by its body *)

  while (0 < to_uint j) (to_uint i). (* the padding loop: i counts down to j *)

  (* while: code in the padding loop *)
  - move=> z. auto.
    move=> &hr [[hj h] <-]. split.
    - exact hj.                   (* j stays positive *)
    - apply (ule_decr _ _ 1 _ h). (* i shrinks by one, so the variant shrinks *)
      split.
      - done.
      - move=> _. move: hj.
        by smt().                 (* 1 <= j *)

  (* while: code before the padding loop *)
  - wp.

    while (true) (to_uint inlen - to_uint i). (* the byte loop: i counts up to inlen *)

    (* while: code in the byte loop *)
    - move=> z. auto.
      move=> &hr [h <-]. exact (ult_incr _ _ h). (* i grows by one, so the variant shrinks *)

    (* while: code before the byte loop *)
    - wp.

      while (true) (32 - k). (* the clearing loop: k counts up to 32 *)

      (* while: code in the clearing loop *)
      - move=> z. auto.
        move=> &hr [_ <-]. exact lt_incr. (* k grows by one, so the variant shrinks *)

      (* while: code before the clearing loop *)
      - auto. move=> &hr _ k0. split.
        - exact lt_stop.         (* the clearing loop stops once its variant is <= 0 *)
        - move=> _ i0. split.
          - exact ult_stop.      (* the byte loop stops once its variant is <= 0 *)
          - move=> _.
            case: (inlen{hr} \ult W64.of_int 56) => _ /= i1.
            - by apply ule_stop. (* the padding loop stops once its variant is <= 0 *)
            - by apply ule_stop. (* the padding loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: _blocks_1_ref always terminates. *)
lemma blocks_1_ref_terminates : islossless M._blocks_1_ref.
proof.
  proc. (* replace M._blocks_1_ref by its body *)
  sp.   (* move the leading assignments into the precondition *)

  if. (* one block or two *)

  (* if: nblocks = 1 *)
  - wp. call sha256_avx__sha256_compress_avx_terminates. (* SHA-256: sha256_compress_avx always terminates *)
    wp.

    while (true) (8 - t). (* the word loop: t counts up to 8 *)

    (* while: code in the word loop *)
    - move=> z. auto.
      move=> &hr [_ <-]. exact lt_incr. (* t grows by one, so the variant shrinks *)

    (* while: code before the word loop *)
    - auto. move=> &hr _ t0.
      exact lt_stop. (* the word loop stops once its variant is <= 0 *)

  (* if: nblocks <> 1 *)
  - wp. call sha256_avx2__sha256_compress_avx2_terminates. (* SHA-256: sha256_compress_avx2 always terminates *)
    wp.

    while (true) (16 - t). (* the word loop: t counts up to 16 *)

    (* while: code in the word loop *)
    - move=> z. auto.
      move=> &hr [_ <-]. exact lt_incr. (* t grows by one, so the variant shrinks *)

    (* while: code before the word loop *)
    - auto. move=> &hr _ t0.
      exact lt_stop. (* the word loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: __store_ref_array always terminates. *)
lemma store_ref_array_terminates : islossless M.__store_ref_array.
proof.
  proc. (* replace M.__store_ref_array by its body *)
  wp.

  while (true) (8 - i). (* loop: i counts up to 8 *)

  (* while: code in loop *)
  - move=> z. auto.
    move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before loop *)
  - auto. move=> &hr _ /= i1.
    exact lt_stop. (* loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: sha256_tl_1n__sha256_cached always terminates. *)
lemma sha256_tl_1n__sha256_cached_terminates : islossless M.sha256_tl_1n__sha256_cached.
proof.
  proc.                                                     (* replace M.sha256_tl_1n__sha256_cached by its body *)
  wp. call store_ref_array_terminates.                      (* SHA-256: store_ref_array always terminates *)
  wp. call blocks_1_ref_terminates.                         (* SHA-256: blocks_1_ref always terminates *)
  wp. call sha256_tl_1n____lastblocks_ref_array_terminates. (* SHA-256: sha256_tl_1n____lastblocks_ref_array always terminates *)
  wp. call sha256_tl_1n___blocks_0_ref_array_terminates.    (* SHA-256: sha256_tl_1n___blocks_0_ref_array always terminates *)
  wp.

  while (true) (8 - i). (* loop: i counts up to 8 *)

  (* while: code in loop *)
  - move=> z. auto.
    move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before loop *)
  - auto. move=> &hr _ /= i1.
    exact lt_stop. (* loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: sha512_tl_2n___SHA512_blocks_0_ref_array always terminates. *)
lemma sha512_tl_2n___SHA512_blocks_0_ref_array_terminates : islossless M.sha512_tl_2n___SHA512_blocks_0_ref_array.
proof.
  proc.                (* replace M.sha512_tl_2n___SHA512_blocks_0_ref_array by its body *)
  wp.
  seq 11 : true => //. (* split after the loop over the 256-byte blocks *)

  (* seq: code up to the loop over the 256-byte blocks *)
  - sp.

    if. (* the message holds at least 256 bytes *)

    (* if: 256 <= inlen *)
    - conseq (: true ==> true) => //. (* drop the facts about inlen *)

      while (true) (to_uint inlen). (* the block loop: inlen counts down by 256 *)

      (* while: code in the block loop *)
      - move=> z.
        wp. call sha512_avx2__sha512_compress_avx2_terminates. (* SHA-512: sha512_compress_avx2 always terminates *)

        while (true) (32 - t). (* the word loop: t counts up to 32 *)

        (* while: code in the word loop *)
        - move=> z0. auto.
          move=> &hr [_ <-]. exact lt_incr. (* t grows by one, so the variant shrinks *)

        (* while: code before the word loop *)
        - auto. move=> &hr [h <-] t0. split.
          - exact lt_stop.                      (* the word loop stops once its variant is <= 0 *)
          - move=> _.
            apply (ule_decr _ _ 256 _ h) => //. (* inlen shrinks by 256, so the variant shrinks *)

      (* while: code before the block loop *)
      - auto. move=> &hr _ n0.
        by apply ule_stop. (* the block loop stops once its variant is <= 0 *)

    (* if: inlen < 256 *)
    - by auto. (* only simple assignments remain *)

  (* seq: code after the loop over the 256-byte blocks *)
  - if. (* a 128-byte block remains *)

    (* if: 128 <= inlen %% 256 *)
    - conseq (: true ==> true) => //.                      (* drop the facts about inlen *)
      wp. call sha512_avx__sha512_compress_avx_terminates. (* SHA-512: sha512_compress_avx always terminates *)

      while (true) (16 - t). (* the word loop: t counts up to 16 *)

      (* while: code in the word loop *)
      - move=> z. auto.
        move=> &hr [_ <-]. exact lt_incr. (* t grows by one, so the variant shrinks *)

      (* while: code before the word loop *)
      - auto. move=> &hr _ t0.
        exact lt_stop. (* the word loop stops once its variant is <= 0 *)

    (* if: inlen %% 256 < 128 *)
    - by auto. (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: sha512_tl_2n____SHA512_lastblocks_ref_array always terminates. *)
lemma sha512_tl_2n____SHA512_lastblocks_ref_array_terminates : islossless M.sha512_tl_2n____SHA512_lastblocks_ref_array.
proof.
  proc. (* replace M.sha512_tl_2n____SHA512_lastblocks_ref_array by its body *)

  while (0 < to_uint j) (to_uint i). (* the padding loop: i counts down to j *)

  (* while: code in the padding loop *)
  - move=> z. auto.
    move=> &hr [[hj h] <-]. split.
    - exact hj.                   (* j stays positive *)
    - apply (ule_decr _ _ 1 _ h). (* i shrinks by one, so the variant shrinks *)
      split.
      - done.
      - move=> _. move: hj.
        by smt().                 (* 1 <= j *)

  (* while: code before the padding loop *)
  - wp.

    while (true) (to_uint inlen - to_uint i). (* the byte loop: i counts up to inlen *)

    (* while: code in the byte loop *)
    - move=> z. auto.
      move=> &hr [h <-]. exact (ult_incr _ _ h). (* i grows by one, so the variant shrinks *)

    (* while: code before the byte loop *)
    - wp.

      while (true) (32 - k). (* the clearing loop: k counts up to 32 *)

      (* while: code in the clearing loop *)
      - move=> z. auto.
        move=> &hr [_ <-]. exact lt_incr. (* k grows by one, so the variant shrinks *)

      (* while: code before the clearing loop *)
      - auto. move=> &hr _ k0. split.
        - exact lt_stop.         (* the clearing loop stops once its variant is <= 0 *)
        - move=> _ i0. split.
          - exact ult_stop.      (* the byte loop stops once its variant is <= 0 *)
          - move=> _.
            case: (inlen{hr} \ult W64.of_int 112) => _ /= i1.
            - by apply ule_stop. (* the padding loop stops once its variant is <= 0 *)
            - by apply ule_stop. (* the padding loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: sha512_tl_2n__sha512_cached always terminates. *)
lemma sha512_tl_2n__sha512_cached_terminates : islossless M.sha512_tl_2n__sha512_cached.
proof.
  proc.                                                            (* replace M.sha512_tl_2n__sha512_cached by its body *)
  wp. call SHA512_store_ref_array_terminates.                      (* SHA-512: SHA512_store_ref_array always terminates *)
  wp. call SHA512_blocks_1_ref_terminates.                         (* SHA-512: SHA512_blocks_1_ref always terminates *)
  wp. call sha512_tl_2n____SHA512_lastblocks_ref_array_terminates. (* SHA-512: sha512_tl_2n____SHA512_lastblocks_ref_array always terminates *)
  wp. call sha512_tl_2n___SHA512_blocks_0_ref_array_terminates.    (* SHA-512: sha512_tl_2n___SHA512_blocks_0_ref_array always terminates *)
  wp.

  while (true) (8 - i). (* loop: i counts up to 8 *)

  (* while: code in loop *)
  - move=> z. auto.
    move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before loop *)
  - auto. move=> &hr _ /= i1.
    exact lt_stop. (* loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: sha512_compress_wots___SHA512_blocks_0_ref_array always terminates. *)
lemma sha512_compress_wots___SHA512_blocks_0_ref_array_terminates : islossless M.sha512_compress_wots___SHA512_blocks_0_ref_array.
proof.
  proc.                (* replace M.sha512_compress_wots___SHA512_blocks_0_ref_array by its body *)
  wp.
  seq 11 : true => //. (* split after the loop over the 256-byte blocks *)

  (* seq: code up to the loop over the 256-byte blocks *)
  - sp.

    if. (* the message holds at least 256 bytes *)

    (* if: 256 <= inlen *)
    - conseq (: true ==> true) => //. (* drop the facts about inlen *)

      while (true) (to_uint inlen). (* the block loop: inlen counts down by 256 *)

      (* while: code in the block loop *)
      - move=> z.
        wp. call sha512_avx2__sha512_compress_avx2_terminates. (* SHA-512: sha512_compress_avx2 always terminates *)

        while (true) (32 - t). (* the word loop: t counts up to 32 *)

        (* while: code in the word loop *)
        - move=> z0. auto.
          move=> &hr [_ <-]. exact lt_incr. (* t grows by one, so the variant shrinks *)

        (* while: code before the word loop *)
        - auto. move=> &hr [h <-] t0. split.
          - exact lt_stop.                      (* the word loop stops once its variant is <= 0 *)
          - move=> _.
            apply (ule_decr _ _ 256 _ h) => //. (* inlen shrinks by 256, so the variant shrinks *)

      (* while: code before the block loop *)
      - auto. move=> &hr _ n0.
        by apply ule_stop. (* the block loop stops once its variant is <= 0 *)

    (* if: inlen < 256 *)
    - by auto. (* only simple assignments remain *)

  (* seq: code after the loop over the 256-byte blocks *)
  - if. (* a 128-byte block remains *)

    (* if: 128 <= inlen %% 256 *)
    - conseq (: true ==> true) => //.                      (* drop the facts about inlen *)
      wp. call sha512_avx__sha512_compress_avx_terminates. (* SHA-512: sha512_compress_avx always terminates *)

      while (true) (16 - t). (* the word loop: t counts up to 16 *)

      (* while: code in the word loop *)
      - move=> z. auto.
        move=> &hr [_ <-]. exact lt_incr. (* t grows by one, so the variant shrinks *)

      (* while: code before the word loop *)
      - auto. move=> &hr _ t0.
        exact lt_stop. (* the word loop stops once its variant is <= 0 *)

    (* if: inlen %% 256 < 128 *)
    - by auto. (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: sha512_compress_wots____SHA512_lastblocks_ref_array always terminates. *)
lemma sha512_compress_wots____SHA512_lastblocks_ref_array_terminates : islossless M.sha512_compress_wots____SHA512_lastblocks_ref_array.
proof.
  proc. (* replace M.sha512_compress_wots____SHA512_lastblocks_ref_array by its body *)

  while (0 < to_uint j) (to_uint i). (* the padding loop: i counts down to j *)

  (* while: code in the padding loop *)
  - move=> z. auto.
    move=> &hr [[hj h] <-]. split.
    - exact hj.                   (* j stays positive *)
    - apply (ule_decr _ _ 1 _ h). (* i shrinks by one, so the variant shrinks *)
      split.
      - done.
      - move=> _. move: hj.
        by smt().                 (* 1 <= j *)

  (* while: code before the padding loop *)
  - wp.

    while (true) (to_uint inlen - to_uint i). (* the byte loop: i counts up to inlen *)

    (* while: code in the byte loop *)
    - move=> z. auto.
      move=> &hr [h <-]. exact (ult_incr _ _ h). (* i grows by one, so the variant shrinks *)

    (* while: code before the byte loop *)
    - wp.

      while (true) (32 - k). (* the clearing loop: k counts up to 32 *)

      (* while: code in the clearing loop *)
      - move=> z. auto.
        move=> &hr [_ <-]. exact lt_incr. (* k grows by one, so the variant shrinks *)

      (* while: code before the clearing loop *)
      - auto. move=> &hr _ k0. split.
        - exact lt_stop.         (* the clearing loop stops once its variant is <= 0 *)
        - move=> _ i0. split.
          - exact ult_stop.      (* the byte loop stops once its variant is <= 0 *)
          - move=> _.
            case: (inlen{hr} \ult W64.of_int 112) => _ /= i1.
            - by apply ule_stop. (* the padding loop stops once its variant is <= 0 *)
            - by apply ule_stop. (* the padding loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: sha512_compress_wots__sha512_cached always terminates. *)
lemma sha512_compress_wots__sha512_cached_terminates : islossless M.sha512_compress_wots__sha512_cached.
proof.
  proc.                                                                 (* replace M.sha512_compress_wots__sha512_cached by its body *)
  wp. call SHA512_store_ref_array_terminates.                           (* SHA-512: SHA512_store_ref_array always terminates *)
  wp. call SHA512_blocks_1_ref_terminates.                              (* SHA-512: SHA512_blocks_1_ref always terminates *)
  wp. call sha512_compress_wots____SHA512_lastblocks_ref_array_terminates. (* SHA-512: sha512_compress_wots____SHA512_lastblocks_ref_array always terminates *)
  wp. call sha512_compress_wots___SHA512_blocks_0_ref_array_terminates. (* SHA-512: sha512_compress_wots___SHA512_blocks_0_ref_array always terminates *)
  wp.

  while (true) (8 - i). (* loop: i counts up to 8 *)

  (* while: code in loop *)
  - move=> z. auto.
    move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before loop *)
  - auto. move=> &hr _ /= i1.
    exact lt_stop. (* loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: sha512_compress_fors___SHA512_blocks_0_ref_array always terminates. *)
lemma sha512_compress_fors___SHA512_blocks_0_ref_array_terminates : islossless M.sha512_compress_fors___SHA512_blocks_0_ref_array.
proof.
  proc.                (* replace M.sha512_compress_fors___SHA512_blocks_0_ref_array by its body *)
  wp.
  seq 11 : true => //. (* split after the loop over the 256-byte blocks *)

  (* seq: code up to the loop over the 256-byte blocks *)
  - sp.

    if. (* the message holds at least 256 bytes *)

    (* if: 256 <= inlen *)
    - conseq (: true ==> true) => //. (* drop the facts about inlen *)

      while (true) (to_uint inlen). (* the block loop: inlen counts down by 256 *)

      (* while: code in the block loop *)
      - move=> z.
        wp. call sha512_avx2__sha512_compress_avx2_terminates. (* SHA-512: sha512_compress_avx2 always terminates *)

        while (true) (32 - t). (* the word loop: t counts up to 32 *)

        (* while: code in the word loop *)
        - move=> z0. auto.
          move=> &hr [_ <-]. exact lt_incr. (* t grows by one, so the variant shrinks *)

        (* while: code before the word loop *)
        - auto. move=> &hr [h <-] t0. split.
          - exact lt_stop.                      (* the word loop stops once its variant is <= 0 *)
          - move=> _.
            apply (ule_decr _ _ 256 _ h) => //. (* inlen shrinks by 256, so the variant shrinks *)

      (* while: code before the block loop *)
      - auto. move=> &hr _ n0.
        by apply ule_stop. (* the block loop stops once its variant is <= 0 *)

    (* if: inlen < 256 *)
    - by auto. (* only simple assignments remain *)

  (* seq: code after the loop over the 256-byte blocks *)
  - if. (* a 128-byte block remains *)

    (* if: 128 <= inlen %% 256 *)
    - conseq (: true ==> true) => //.                      (* drop the facts about inlen *)
      wp. call sha512_avx__sha512_compress_avx_terminates. (* SHA-512: sha512_compress_avx always terminates *)

      while (true) (16 - t). (* the word loop: t counts up to 16 *)

      (* while: code in the word loop *)
      - move=> z. auto.
        move=> &hr [_ <-]. exact lt_incr. (* t grows by one, so the variant shrinks *)

      (* while: code before the word loop *)
      - auto. move=> &hr _ t0.
        exact lt_stop. (* the word loop stops once its variant is <= 0 *)

    (* if: inlen %% 256 < 128 *)
    - by auto. (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: sha512_compress_fors____SHA512_lastblocks_ref_array always terminates. *)
lemma sha512_compress_fors____SHA512_lastblocks_ref_array_terminates : islossless M.sha512_compress_fors____SHA512_lastblocks_ref_array.
proof.
  proc. (* replace M.sha512_compress_fors____SHA512_lastblocks_ref_array by its body *)

  while (0 < to_uint j) (to_uint i). (* the padding loop: i counts down to j *)

  (* while: code in the padding loop *)
  - move=> z. auto.
    move=> &hr [[hj h] <-]. split.
    - exact hj.                   (* j stays positive *)
    - apply (ule_decr _ _ 1 _ h). (* i shrinks by one, so the variant shrinks *)
      split.
      - done.
      - move=> _. move: hj.
        by smt().                 (* 1 <= j *)

  (* while: code before the padding loop *)
  - wp.

    while (true) (to_uint inlen - to_uint i). (* the byte loop: i counts up to inlen *)

    (* while: code in the byte loop *)
    - move=> z. auto.
      move=> &hr [h <-]. exact (ult_incr _ _ h). (* i grows by one, so the variant shrinks *)

    (* while: code before the byte loop *)
    - wp.

      while (true) (32 - k). (* the clearing loop: k counts up to 32 *)

      (* while: code in the clearing loop *)
      - move=> z. auto.
        move=> &hr [_ <-]. exact lt_incr. (* k grows by one, so the variant shrinks *)

      (* while: code before the clearing loop *)
      - auto. move=> &hr _ k0. split.
        - exact lt_stop.         (* the clearing loop stops once its variant is <= 0 *)
        - move=> _ i0. split.
          - exact ult_stop.      (* the byte loop stops once its variant is <= 0 *)
          - move=> _.
            case: (inlen{hr} \ult W64.of_int 112) => _ /= i1.
            - by apply ule_stop. (* the padding loop stops once its variant is <= 0 *)
            - by apply ule_stop. (* the padding loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: sha512_compress_fors__sha512_cached always terminates. *)
lemma sha512_compress_fors__sha512_cached_terminates : islossless M.sha512_compress_fors__sha512_cached.
proof.
  proc.                                                                 (* replace M.sha512_compress_fors__sha512_cached by its body *)
  wp. call SHA512_store_ref_array_terminates.                           (* SHA-512: SHA512_store_ref_array always terminates *)
  wp. call SHA512_blocks_1_ref_terminates.                              (* SHA-512: SHA512_blocks_1_ref always terminates *)
  wp. call sha512_compress_fors____SHA512_lastblocks_ref_array_terminates. (* SHA-512: sha512_compress_fors____SHA512_lastblocks_ref_array always terminates *)
  wp. call sha512_compress_fors___SHA512_blocks_0_ref_array_terminates. (* SHA-512: sha512_compress_fors___SHA512_blocks_0_ref_array always terminates *)
  wp.

  while (true) (8 - i). (* loop: i counts up to 8 *)

  (* while: code in loop *)
  - move=> z. auto.
    move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before loop *)
  - auto. move=> &hr _ /= i1.
    exact lt_stop. (* loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: sha256_parallel__init_cache always terminates. *)
lemma sha256_parallel__init_cache_terminates : islossless M.sha256_parallel__init_cache.
proof.
  proc. (* replace M.sha256_parallel__init_cache by its body *)
  wp.

  while (true) (inc - i). (* loop 2: i counts up to inc *)

  (* while: code in loop 2 *)
  - move=> z. auto.
    move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before loop 2 *)
  - wp.

    while (true) (inc - i). (* loop 1: i counts up to inc *)

    (* while: code in loop 1 *)
    - move=> z. auto.
      move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

    (* while: code before loop 1 *)
    - auto. move=> &hr _ /= i1. split.
      - exact lt_stop. (* loop 1 stops once its variant is <= 0 *)
      - move=> _ /= i2.
        exact lt_stop. (* loop 2 stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: sha256_parallel_adrsc__pack_byte always terminates. *)
lemma sha256_parallel_adrsc__pack_byte_terminates : islossless M.sha256_parallel_adrsc__pack_byte.
proof.
  proc.    (* replace M.sha256_parallel_adrsc__pack_byte by its body *)
  by auto. (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: sha256_parallel_adrsc__pack_word always terminates. *)
lemma sha256_parallel_adrsc__pack_word_terminates : islossless M.sha256_parallel_adrsc__pack_word.
proof.
  proc.    (* replace M.sha256_parallel_adrsc__pack_word by its body *)
  by auto. (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: sha256_parallel__rotate always terminates. *)
lemma sha256_parallel__rotate_terminates : islossless M.sha256_parallel__rotate.
proof.
  proc.    (* replace M.sha256_parallel__rotate by its body *)
  by auto. (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: sha256_parallel__sigma0 always terminates. *)
lemma sha256_parallel__sigma0_terminates : islossless M.sha256_parallel__sigma0.
proof.
  proc.                                        (* replace M.sha256_parallel__sigma0 by its body *)
  wp. call sha256_parallel__rotate_terminates. (* SHA-256: sha256_parallel__rotate always terminates *)
  wp. call sha256_parallel__rotate_terminates. (* SHA-256: sha256_parallel__rotate always terminates *)
  by auto.                                     (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: sha256_parallel__sigma1 always terminates. *)
lemma sha256_parallel__sigma1_terminates : islossless M.sha256_parallel__sigma1.
proof.
  proc.                                        (* replace M.sha256_parallel__sigma1 by its body *)
  wp. call sha256_parallel__rotate_terminates. (* SHA-256: sha256_parallel__rotate always terminates *)
  wp. call sha256_parallel__rotate_terminates. (* SHA-256: sha256_parallel__rotate always terminates *)
  by auto.                                     (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: sha256_parallel__compute_word always terminates. *)
lemma sha256_parallel__compute_word_terminates : islossless M.sha256_parallel__compute_word.
proof.
  proc.                                        (* replace M.sha256_parallel__compute_word by its body *)
  wp. call sha256_parallel__sigma1_terminates. (* SHA-256: sha256_parallel__sigma1 always terminates *)
  wp. call sha256_parallel__sigma0_terminates. (* SHA-256: sha256_parallel__sigma0 always terminates *)
  by auto.                                     (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: sha256_parallel__complete_schedule always terminates. *)
lemma sha256_parallel__complete_schedule_terminates : islossless M.sha256_parallel__complete_schedule.
proof.
  proc. (* replace M.sha256_parallel__complete_schedule by its body *)
  wp.

  while (true) (64 - word_idx). (* loop: word_idx counts up to 64 *)

  (* while: code in loop *)
  - move=> z.
    wp. call sha256_parallel__compute_word_terminates. (* SHA-256: sha256_parallel__compute_word always terminates *)
    auto. move=> &hr [_ <-] /=. exact lt_incr.         (* word_idx grows by one, so the variant shrinks *)

  (* while: code before loop *)
  - auto. move=> &hr _ /= word_idx1.
    exact lt_stop. (* loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: sha256_parallel__choice always terminates. *)
lemma sha256_parallel__choice_terminates : islossless M.sha256_parallel__choice.
proof.
  proc.    (* replace M.sha256_parallel__choice by its body *)
  by auto. (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: sha256_parallel__Sigma1 always terminates. *)
lemma sha256_parallel__Sigma1_terminates : islossless M.sha256_parallel__Sigma1.
proof.
  proc.                                        (* replace M.sha256_parallel__Sigma1 by its body *)
  wp. call sha256_parallel__rotate_terminates. (* SHA-256: sha256_parallel__rotate always terminates *)
  wp. call sha256_parallel__rotate_terminates. (* SHA-256: sha256_parallel__rotate always terminates *)
  wp. call sha256_parallel__rotate_terminates. (* SHA-256: sha256_parallel__rotate always terminates *)
  by auto.                                     (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: sha256_parallel__majority always terminates. *)
lemma sha256_parallel__majority_terminates : islossless M.sha256_parallel__majority.
proof.
  proc.    (* replace M.sha256_parallel__majority by its body *)
  by auto. (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: sha256_parallel__Sigma0 always terminates. *)
lemma sha256_parallel__Sigma0_terminates : islossless M.sha256_parallel__Sigma0.
proof.
  proc.                                        (* replace M.sha256_parallel__Sigma0 by its body *)
  wp. call sha256_parallel__rotate_terminates. (* SHA-256: sha256_parallel__rotate always terminates *)
  wp. call sha256_parallel__rotate_terminates. (* SHA-256: sha256_parallel__rotate always terminates *)
  wp. call sha256_parallel__rotate_terminates. (* SHA-256: sha256_parallel__rotate always terminates *)
  by auto.                                     (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: sha256_parallel__round always terminates. *)
lemma sha256_parallel__round_terminates : islossless M.sha256_parallel__round.
proof.
  proc.                                          (* replace M.sha256_parallel__round by its body *)
  wp. call sha256_parallel__Sigma0_terminates.   (* SHA-256: sha256_parallel__Sigma0 always terminates *)
  wp. call sha256_parallel__majority_terminates. (* SHA-256: sha256_parallel__majority always terminates *)
  wp. call sha256_parallel__Sigma1_terminates.   (* SHA-256: sha256_parallel__Sigma1 always terminates *)
  wp. call sha256_parallel__choice_terminates.   (* SHA-256: sha256_parallel__choice always terminates *)
  by auto.                                       (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: sha256_parallel__compress always terminates. *)
lemma sha256_parallel__compress_terminates : islossless M.sha256_parallel__compress.
proof.
  proc. (* replace M.sha256_parallel__compress by its body *)
  wp.

  while (true) (inc - i). (* loop 4: i counts up to inc *)

  (* while: code in loop 4 *)
  - move=> z. auto.
    move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before loop 4 *)
  - wp.

    while (true) (inc - i). (* loop 3: i counts up to inc *)

    (* while: code in loop 3 *)
    - move=> z. auto.
      move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

    (* while: code before loop 3 *)
    - wp.

      while (true) (64 - round_nr). (* loop 2: round_nr counts up to 64 *)

      (* while: code in loop 2 *)
      - move=> z.
        wp. call sha256_parallel__round_terminates. (* SHA-256: sha256_parallel__round always terminates *)
        auto. move=> &hr [_ <-] /=. exact lt_incr.  (* round_nr grows by one, so the variant shrinks *)

      (* while: code before loop 2 *)
      - wp.

        while (true) (inc - i). (* loop 1: i counts up to inc *)

        (* while: code in loop 1 *)
        - move=> z. auto.
          move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

        (* while: code before loop 1 *)
        - wp. call sha256_parallel__complete_schedule_terminates. (* SHA-256: sha256_parallel__complete_schedule always terminates *)
          auto. move=> &hr _ /= i1. split.
          - exact lt_stop.                                        (* loop 1 stops once its variant is <= 0 *)
          - move=> _ /= round_nr2. split.
            - exact lt_stop.                                      (* loop 2 stops once its variant is <= 0 *)
            - move=> _ /= i3. split.
              - exact lt_stop.                                    (* loop 3 stops once its variant is <= 0 *)
              - move=> _ /= i4.
                exact lt_stop.                                    (* loop 4 stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: sha256_parallel_adrsc__absorb_fixed always terminates. *)
lemma sha256_parallel_adrsc__absorb_fixed_terminates : islossless M.sha256_parallel_adrsc__absorb_fixed.
proof.
  proc. (* replace M.sha256_parallel_adrsc__absorb_fixed by its body *)

  while (true) (inc - i). (* the state loop: i counts up to inc *)

  (* while: code in the state loop *)
  - move=> z. auto.
    move=> &hr [_ <-]. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before the state loop *)
  - wp.
    conseq (: _ ==> true). (* the stop condition does not depend on the code *)
    - move=> &hr _ /= i0.
      exact lt_stop.       (* the state loop stops once its variant is <= 0 *)
    - seq 13 : true => //. (* split after the whole blocks *)

      (* seq: code up to the whole blocks *)
      - seq 4 : true => //. (* split after the copy of the state *)

        (* seq: the copy of the state *)
        - while (true) (inc - i). (* the copy loop: i counts up to inc *)

          (* while: code in the copy loop *)
          - move=> z. auto.
            move=> &hr [_ <-]. exact lt_incr. (* i grows by one, so the variant shrinks *)

          (* while: code before the copy loop *)
          - auto. move=> &hr _ /= i0.
            exact lt_stop. (* the copy loop stops once its variant is <= 0 *)

        (* seq: the whole blocks *)
        - sp.

          if. (* the input fills the current block *)

          (* if: avail_byte_nr <= in_byte_nr *)
          - wp.

            while (true) (to_uint in_byte_nr). (* the block loop: in_byte_nr counts down by 64 *)

            (* while: code in the block loop *)
            - move=> z.
              wp. call sha256_parallel__compress_terminates. (* SHA-256: compress always terminates *)

              while (true) (inc - i). (* the word loop: i counts up to inc *)

              (* while: code in the word loop *)
              - move=> z0.
                wp. call sha256_parallel_adrsc__pack_word_terminates. (* SHA-256: pack_word always terminates *)
                auto. move=> &hr [_ <-]. exact lt_incr.               (* i grows by one, so the variant shrinks *)

              (* while: code before the word loop *)
              - auto. move=> &hr [h <-] /= i0. split.
                - exact lt_stop.                     (* the word loop stops once its variant is <= 0 *)
                - move=> _.
                  apply (ule_decr _ _ 64 _ h) => //. (* in_byte_nr shrinks by 64, so the variant shrinks *)

            (* while: code before the block loop *)
            - conseq (: _ ==> true).                           (* the stop condition does not depend on the code *)
              - move=> &hr _ n0. split.
                - by apply ule_stop.                           (* the block loop stops once its variant is <= 0 *)
                - done.
              - wp. call sha256_parallel__compress_terminates. (* SHA-256: compress always terminates *)

                while (true) (16 - to_uint idx_word). (* the word loop: idx_word counts up to 16 *)

                (* while: code in the word loop *)
                - move=> z.
                  wp. call sha256_parallel_adrsc__pack_word_terminates. (* SHA-256: pack_word always terminates *)
                  auto. move=> &hr [h <-].
                  apply (ult_incrc _ 16 1 _ _ _ h) => //.               (* idx_word grows by one, so the variant shrinks *)

                (* while: code before the word loop *)
                - conseq (: _ ==> true). (* the stop condition does not depend on the code *)
                  - move=> &hr _ w0. move: w0.
                    move=> /= w0.
                    by apply ult_stopc.  (* the word loop stops once its variant is <= 0 *)

                  - if. (* a partly filled word *)

                    (* if: idx_byte <> 0 *)
                    - wp.

                      while (true) (4 - to_uint idx_byte). (* the byte loop: idx_byte counts up to 4 *)

                      (* while: code in the byte loop *)
                      - move=> z.
                        wp. call sha256_parallel_adrsc__pack_byte_terminates. (* SHA-256: pack_byte always terminates *)
                        auto. move=> &hr [h <-].
                        apply (ult_incrc _ 4 1 _ _ _ h) => //. (* idx_byte grows by one, so the variant shrinks *)

                      (* while: code before the byte loop *)
                      - auto. move=> &hr _ b0.
                        by apply ult_stopc. (* the byte loop stops once its variant is <= 0 *)

                    (* if: idx_byte = 0 *)
                    - by auto. (* only simple assignments remain *)

          (* if: in_byte_nr < avail_byte_nr *)
          - by auto. (* only simple assignments remain *)

      (* seq: code after the whole blocks *)
      - if. (* input bytes remain *)

        (* if: 0 < in_byte_nr *)
        - seq 3 : true => //. (* split after the whole words *)

          (* seq: code up to the whole words *)
          - sp.

            if. (* the bytes fill the current word *)

            (* if: target <= in_byte_nr *)
            - while (true) (to_uint in_byte_nr). (* the word loop: in_byte_nr counts down by 4 *)

              (* while: code in the word loop *)
              - move=> z.
                wp. call sha256_parallel_adrsc__pack_word_terminates. (* SHA-256: pack_word always terminates *)
                auto. move=> &hr [h <-].
                apply (ule_decr _ _ 4 _ h) => //.                     (* in_byte_nr shrinks by 4, so the variant shrinks *)

              (* while: code before the word loop *)
              - conseq (: _ ==> true). (* the stop condition does not depend on the code *)
                - move=> &hr _ /= n0.
                  by apply ule_stop.   (* the word loop stops once its variant is <= 0 *)

                - if. (* a partly filled word *)

                  (* if: idx_byte <> 0 *)
                  - wp.

                    while (true) (4 - to_uint idx_byte). (* the byte loop: idx_byte counts up to 4 *)

                    (* while: code in the byte loop *)
                    - move=> z.
                      wp. call sha256_parallel_adrsc__pack_byte_terminates. (* SHA-256: pack_byte always terminates *)
                      auto. move=> &hr [h <-].
                      apply (ult_incrc _ 4 1 _ _ _ h) => //. (* idx_byte grows by one, so the variant shrinks *)

                    (* while: code before the byte loop *)
                    - auto. move=> &hr _ b0.
                      by apply ult_stopc. (* the byte loop stops once its variant is <= 0 *)

                  (* if: idx_byte = 0 *)
                  - by auto. (* only simple assignments remain *)

            (* if: in_byte_nr < target *)
            - by auto. (* only simple assignments remain *)

          (* seq: the last bytes *)
          - if. (* a last partial word *)

            (* if: 0 < in_byte_nr *)
            - wp.

              while (true) (to_uint target - to_uint idx_byte). (* the byte loop: idx_byte counts up to target *)

              (* while: code in the byte loop *)
              - move=> z.
                wp. call sha256_parallel_adrsc__pack_byte_terminates. (* SHA-256: pack_byte always terminates *)
                auto. move=> &hr [h <-].
                exact (ult_incr _ _ h).                               (* idx_byte grows by one, so the variant shrinks *)

              (* while: code before the byte loop *)
              - auto. move=> &hr _ b0 idx0.
                exact ult_stop. (* the byte loop stops once its variant is <= 0 *)

            (* if: in_byte_nr = 0 *)
            - by auto. (* only simple assignments remain *)

        (* if: in_byte_nr = 0 *)
        - by auto. (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: sha256_parallel_n__pack_byte always terminates. *)
lemma sha256_parallel_n__pack_byte_terminates : islossless M.sha256_parallel_n__pack_byte.
proof.
  proc.    (* replace M.sha256_parallel_n__pack_byte by its body *)
  by auto. (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: sha256_parallel_n__pack_word always terminates. *)
lemma sha256_parallel_n__pack_word_terminates : islossless M.sha256_parallel_n__pack_word.
proof.
  proc.    (* replace M.sha256_parallel_n__pack_word by its body *)
  by auto. (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: sha256_parallel_n__absorb_fixed always terminates. *)
lemma sha256_parallel_n__absorb_fixed_terminates : islossless M.sha256_parallel_n__absorb_fixed.
proof.
  proc. (* replace M.sha256_parallel_n__absorb_fixed by its body *)

  while (true) (inc - i). (* the state loop: i counts up to inc *)

  (* while: code in the state loop *)
  - move=> z. auto.
    move=> &hr [_ <-]. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before the state loop *)
  - wp.
    conseq (: _ ==> true). (* the stop condition does not depend on the code *)
    - move=> &hr _ /= i0.
      exact lt_stop.       (* the state loop stops once its variant is <= 0 *)
    - seq 13 : true => //. (* split after the whole blocks *)

      (* seq: code up to the whole blocks *)
      - seq 4 : true => //. (* split after the copy of the state *)

        (* seq: the copy of the state *)
        - while (true) (inc - i). (* the copy loop: i counts up to inc *)

          (* while: code in the copy loop *)
          - move=> z. auto.
            move=> &hr [_ <-]. exact lt_incr. (* i grows by one, so the variant shrinks *)

          (* while: code before the copy loop *)
          - auto. move=> &hr _ /= i0.
            exact lt_stop. (* the copy loop stops once its variant is <= 0 *)

        (* seq: the whole blocks *)
        - sp.

          if. (* the input fills the current block *)

          (* if: avail_byte_nr <= in_byte_nr *)
          - wp.

            while (true) (to_uint in_byte_nr). (* the block loop: in_byte_nr counts down by 64 *)

            (* while: code in the block loop *)
            - move=> z.
              wp. call sha256_parallel__compress_terminates. (* SHA-256: compress always terminates *)

              while (true) (inc - i). (* the word loop: i counts up to inc *)

              (* while: code in the word loop *)
              - move=> z0.
                wp. call sha256_parallel_n__pack_word_terminates. (* SHA-256: pack_word always terminates *)
                auto. move=> &hr [_ <-]. exact lt_incr.           (* i grows by one, so the variant shrinks *)

              (* while: code before the word loop *)
              - auto. move=> &hr [h <-] /= i0. split.
                - exact lt_stop.                     (* the word loop stops once its variant is <= 0 *)
                - move=> _.
                  apply (ule_decr _ _ 64 _ h) => //. (* in_byte_nr shrinks by 64, so the variant shrinks *)

            (* while: code before the block loop *)
            - conseq (: _ ==> true).                           (* the stop condition does not depend on the code *)
              - move=> &hr _ n0. split.
                - by apply ule_stop.                           (* the block loop stops once its variant is <= 0 *)
                - done.
              - wp. call sha256_parallel__compress_terminates. (* SHA-256: compress always terminates *)

                while (true) (16 - to_uint idx_word). (* the word loop: idx_word counts up to 16 *)

                (* while: code in the word loop *)
                - move=> z.
                  wp. call sha256_parallel_n__pack_word_terminates. (* SHA-256: pack_word always terminates *)
                  auto. move=> &hr [h <-].
                  apply (ult_incrc _ 16 1 _ _ _ h) => //.           (* idx_word grows by one, so the variant shrinks *)

                (* while: code before the word loop *)
                - conseq (: _ ==> true). (* the stop condition does not depend on the code *)
                  - move=> &hr _ w0. move: w0.
                    move=> /= w0.
                    by apply ult_stopc.  (* the word loop stops once its variant is <= 0 *)

                  - if. (* a partly filled word *)

                    (* if: idx_byte <> 0 *)
                    - wp.

                      while (true) (4 - to_uint idx_byte). (* the byte loop: idx_byte counts up to 4 *)

                      (* while: code in the byte loop *)
                      - move=> z.
                        wp. call sha256_parallel_n__pack_byte_terminates. (* SHA-256: pack_byte always terminates *)
                        auto. move=> &hr [h <-].
                        apply (ult_incrc _ 4 1 _ _ _ h) => //. (* idx_byte grows by one, so the variant shrinks *)

                      (* while: code before the byte loop *)
                      - auto. move=> &hr _ b0.
                        by apply ult_stopc. (* the byte loop stops once its variant is <= 0 *)

                    (* if: idx_byte = 0 *)
                    - by auto. (* only simple assignments remain *)

          (* if: in_byte_nr < avail_byte_nr *)
          - by auto. (* only simple assignments remain *)

      (* seq: code after the whole blocks *)
      - if. (* input bytes remain *)

        (* if: 0 < in_byte_nr *)
        - seq 3 : true => //. (* split after the whole words *)

          (* seq: code up to the whole words *)
          - sp.

            if. (* the bytes fill the current word *)

            (* if: target <= in_byte_nr *)
            - while (true) (to_uint in_byte_nr). (* the word loop: in_byte_nr counts down by 4 *)

              (* while: code in the word loop *)
              - move=> z.
                wp. call sha256_parallel_n__pack_word_terminates. (* SHA-256: pack_word always terminates *)
                auto. move=> &hr [h <-].
                apply (ule_decr _ _ 4 _ h) => //.                 (* in_byte_nr shrinks by 4, so the variant shrinks *)

              (* while: code before the word loop *)
              - conseq (: _ ==> true). (* the stop condition does not depend on the code *)
                - move=> &hr _ /= n0.
                  by apply ule_stop.   (* the word loop stops once its variant is <= 0 *)

                - if. (* a partly filled word *)

                  (* if: idx_byte <> 0 *)
                  - wp.

                    while (true) (4 - to_uint idx_byte). (* the byte loop: idx_byte counts up to 4 *)

                    (* while: code in the byte loop *)
                    - move=> z.
                      wp. call sha256_parallel_n__pack_byte_terminates. (* SHA-256: pack_byte always terminates *)
                      auto. move=> &hr [h <-].
                      apply (ult_incrc _ 4 1 _ _ _ h) => //.            (* idx_byte grows by one, so the variant shrinks *)

                    (* while: code before the byte loop *)
                    - auto. move=> &hr _ b0.
                      by apply ult_stopc. (* the byte loop stops once its variant is <= 0 *)

                  (* if: idx_byte = 0 *)
                  - by auto. (* only simple assignments remain *)

            (* if: in_byte_nr < target *)
            - by auto. (* only simple assignments remain *)

          (* seq: the last bytes *)
          - if. (* a last partial word *)

            (* if: 0 < in_byte_nr *)
            - wp.

              while (true) (to_uint target - to_uint idx_byte). (* the byte loop: idx_byte counts up to target *)

              (* while: code in the byte loop *)
              - move=> z.
                wp. call sha256_parallel_n__pack_byte_terminates. (* SHA-256: pack_byte always terminates *)
                auto. move=> &hr [h <-].
                exact (ult_incr _ _ h).                           (* idx_byte grows by one, so the variant shrinks *)

              (* while: code before the byte loop *)
              - auto. move=> &hr _ b0 idx0.
                exact ult_stop. (* the byte loop stops once its variant is <= 0 *)

            (* if: in_byte_nr = 0 *)
            - by auto. (* only simple assignments remain *)

        (* if: in_byte_nr = 0 *)
        - by auto. (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: sha256_parallel__unpack_state always terminates. *)
lemma sha256_parallel__unpack_state_terminates : islossless M.sha256_parallel__unpack_state.
proof.
  proc. (* replace M.sha256_parallel__unpack_state by its body *)
  wp.

  while (true) (inc - i). (* loop: i counts up to inc *)

  (* while: code in loop *)
  - move=> z. auto.
    move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before loop *)
  - auto. move=> &hr _ /= i1.
    exact lt_stop. (* loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: sha256_parallel__finalise always terminates. *)
lemma sha256_parallel__finalise_terminates : islossless M.sha256_parallel__finalise.
proof.
  proc.                                              (* replace M.sha256_parallel__finalise by its body *)
  wp. call sha256_parallel__unpack_state_terminates. (* SHA-256: unpack_state always terminates *)
  call sha256_parallel__compress_terminates.         (* SHA-256: compress always terminates *)
  wp.
  seq 15 : true => //.                               (* split before the compression of a full block *)

  (* seq: code before the compression of a full block *)
  - wp.

    while (true) (inc - i). (* the copy loop: i counts up to inc *)

    (* while: code in the copy loop *)
    - move=> z. auto.
      move=> &hr [_ <-]. exact lt_incr. (* i grows by one, so the variant shrinks *)

    (* while: code before the copy loop *)
    - auto. move=> &hr _ /= i0.
      exact lt_stop. (* the copy loop stops once its variant is <= 0 *)

  (* seq: the compression of a full block *)
  - if. (* no room for the length *)

    (* if: 14 < idx_word *)
    - call sha256_parallel__compress_terminates. (* SHA-256: compress always terminates *)
      by auto.

    (* if: idx_word <= 14 *)
    - by auto. (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: sha512_parallel__init_cache always terminates. *)
lemma sha512_parallel__init_cache_terminates : islossless M.sha512_parallel__init_cache.
proof.
  proc. (* replace M.sha512_parallel__init_cache by its body *)
  wp.

  while (true) (inc - i). (* loop 2: i counts up to inc *)

  (* while: code in loop 2 *)
  - move=> z. auto.
    move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before loop 2 *)
  - wp.

    while (true) (inc - i). (* loop 1: i counts up to inc *)

    (* while: code in loop 1 *)
    - move=> z. auto.
      move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

    (* while: code before loop 1 *)
    - auto. move=> &hr _ /= i1. split.
      - exact lt_stop. (* loop 1 stops once its variant is <= 0 *)
      - move=> _ /= i2.
        exact lt_stop. (* loop 2 stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: __adrsc_set_tree_index always terminates. *)
lemma adrsc_set_tree_index_terminates : islossless M.__adrsc_set_tree_index.
proof.
  proc.    (* replace M.__adrsc_set_tree_index by its body *)
  by auto. (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: sha512_parallel_adrsc__pack_byte always terminates. *)
lemma sha512_parallel_adrsc__pack_byte_terminates : islossless M.sha512_parallel_adrsc__pack_byte.
proof.
  proc.    (* replace M.sha512_parallel_adrsc__pack_byte by its body *)
  by auto. (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: sha512_parallel_adrsc__pack_word always terminates. *)
lemma sha512_parallel_adrsc__pack_word_terminates : islossless M.sha512_parallel_adrsc__pack_word.
proof.
  proc.    (* replace M.sha512_parallel_adrsc__pack_word by its body *)
  by auto. (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: sha512_parallel__rotate always terminates. *)
lemma sha512_parallel__rotate_terminates : islossless M.sha512_parallel__rotate.
proof.
  proc.    (* replace M.sha512_parallel__rotate by its body *)
  by auto. (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: sha512_parallel__sigma0 always terminates. *)
lemma sha512_parallel__sigma0_terminates : islossless M.sha512_parallel__sigma0.
proof.
  proc.                                        (* replace M.sha512_parallel__sigma0 by its body *)
  wp. call sha512_parallel__rotate_terminates. (* SHA-512: sha512_parallel__rotate always terminates *)
  wp. call sha512_parallel__rotate_terminates. (* SHA-512: sha512_parallel__rotate always terminates *)
  by auto.                                     (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: sha512_parallel__sigma1 always terminates. *)
lemma sha512_parallel__sigma1_terminates : islossless M.sha512_parallel__sigma1.
proof.
  proc.                                        (* replace M.sha512_parallel__sigma1 by its body *)
  wp. call sha512_parallel__rotate_terminates. (* SHA-512: sha512_parallel__rotate always terminates *)
  wp. call sha512_parallel__rotate_terminates. (* SHA-512: sha512_parallel__rotate always terminates *)
  by auto.                                     (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: sha512_parallel__compute_word always terminates. *)
lemma sha512_parallel__compute_word_terminates : islossless M.sha512_parallel__compute_word.
proof.
  proc.                                        (* replace M.sha512_parallel__compute_word by its body *)
  wp. call sha512_parallel__sigma1_terminates. (* SHA-512: sha512_parallel__sigma1 always terminates *)
  wp. call sha512_parallel__sigma0_terminates. (* SHA-512: sha512_parallel__sigma0 always terminates *)
  by auto.                                     (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: sha512_parallel__complete_schedule always terminates. *)
lemma sha512_parallel__complete_schedule_terminates : islossless M.sha512_parallel__complete_schedule.
proof.
  proc. (* replace M.sha512_parallel__complete_schedule by its body *)
  wp.

  while (true) (80 - word_idx). (* loop: word_idx counts up to 80 *)

  (* while: code in loop *)
  - move=> z.
    wp. call sha512_parallel__compute_word_terminates. (* SHA-512: sha512_parallel__compute_word always terminates *)
    auto. move=> &hr [_ <-] /=. exact lt_incr.         (* word_idx grows by one, so the variant shrinks *)

  (* while: code before loop *)
  - auto. move=> &hr _ /= word_idx1.
    exact lt_stop. (* loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: sha512_parallel__choice always terminates. *)
lemma sha512_parallel__choice_terminates : islossless M.sha512_parallel__choice.
proof.
  proc.    (* replace M.sha512_parallel__choice by its body *)
  by auto. (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: sha512_parallel__Sigma1 always terminates. *)
lemma sha512_parallel__Sigma1_terminates : islossless M.sha512_parallel__Sigma1.
proof.
  proc.                                        (* replace M.sha512_parallel__Sigma1 by its body *)
  wp. call sha512_parallel__rotate_terminates. (* SHA-512: sha512_parallel__rotate always terminates *)
  wp. call sha512_parallel__rotate_terminates. (* SHA-512: sha512_parallel__rotate always terminates *)
  wp. call sha512_parallel__rotate_terminates. (* SHA-512: sha512_parallel__rotate always terminates *)
  by auto.                                     (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: sha512_parallel__majority always terminates. *)
lemma sha512_parallel__majority_terminates : islossless M.sha512_parallel__majority.
proof.
  proc.    (* replace M.sha512_parallel__majority by its body *)
  by auto. (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: sha512_parallel__Sigma0 always terminates. *)
lemma sha512_parallel__Sigma0_terminates : islossless M.sha512_parallel__Sigma0.
proof.
  proc.                                        (* replace M.sha512_parallel__Sigma0 by its body *)
  wp. call sha512_parallel__rotate_terminates. (* SHA-512: sha512_parallel__rotate always terminates *)
  wp. call sha512_parallel__rotate_terminates. (* SHA-512: sha512_parallel__rotate always terminates *)
  wp. call sha512_parallel__rotate_terminates. (* SHA-512: sha512_parallel__rotate always terminates *)
  by auto.                                     (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: sha512_parallel__round always terminates. *)
lemma sha512_parallel__round_terminates : islossless M.sha512_parallel__round.
proof.
  proc.                                          (* replace M.sha512_parallel__round by its body *)
  wp. call sha512_parallel__Sigma0_terminates.   (* SHA-512: sha512_parallel__Sigma0 always terminates *)
  wp. call sha512_parallel__majority_terminates. (* SHA-512: sha512_parallel__majority always terminates *)
  wp. call sha512_parallel__Sigma1_terminates.   (* SHA-512: sha512_parallel__Sigma1 always terminates *)
  wp. call sha512_parallel__choice_terminates.   (* SHA-512: sha512_parallel__choice always terminates *)
  by auto.                                       (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: sha512_parallel__compress always terminates. *)
lemma sha512_parallel__compress_terminates : islossless M.sha512_parallel__compress.
proof.
  proc. (* replace M.sha512_parallel__compress by its body *)
  wp.

  while (true) (inc - i). (* loop 4: i counts up to inc *)

  (* while: code in loop 4 *)
  - move=> z. auto.
    move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before loop 4 *)
  - wp.

    while (true) (inc - i). (* loop 3: i counts up to inc *)

    (* while: code in loop 3 *)
    - move=> z. auto.
      move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

    (* while: code before loop 3 *)
    - wp.

      while (true) (80 - round_nr). (* loop 2: round_nr counts up to 80 *)

      (* while: code in loop 2 *)
      - move=> z.
        wp. call sha512_parallel__round_terminates. (* SHA-512: sha512_parallel__round always terminates *)
        auto. move=> &hr [_ <-] /=. exact lt_incr.  (* round_nr grows by one, so the variant shrinks *)

      (* while: code before loop 2 *)
      - wp.

        while (true) (inc - i). (* loop 1: i counts up to inc *)

        (* while: code in loop 1 *)
        - move=> z. auto.
          move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

        (* while: code before loop 1 *)
        - wp. call sha512_parallel__complete_schedule_terminates. (* SHA-512: sha512_parallel__complete_schedule always terminates *)
          auto. move=> &hr _ /= i1. split.
          - exact lt_stop.                                        (* loop 1 stops once its variant is <= 0 *)
          - move=> _ /= round_nr2. split.
            - exact lt_stop.                                      (* loop 2 stops once its variant is <= 0 *)
            - move=> _ /= i3. split.
              - exact lt_stop.                                    (* loop 3 stops once its variant is <= 0 *)
              - move=> _ /= i4.
                exact lt_stop.                                    (* loop 4 stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: sha512_parallel_adrsc__absorb_fixed always terminates. *)
lemma sha512_parallel_adrsc__absorb_fixed_terminates : islossless M.sha512_parallel_adrsc__absorb_fixed.
proof.
  proc. (* replace M.sha512_parallel_adrsc__absorb_fixed by its body *)

  while (true) (inc - i). (* the state loop: i counts up to inc *)

  (* while: code in the state loop *)
  - move=> z. auto.
    move=> &hr [_ <-]. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before the state loop *)
  - wp.
    conseq (: _ ==> true). (* the stop condition does not depend on the code *)
    - move=> &hr _ /= i0.
      exact lt_stop.       (* the state loop stops once its variant is <= 0 *)
    - seq 13 : true => //. (* split after the whole blocks *)

      (* seq: code up to the whole blocks *)
      - seq 4 : true => //. (* split after the copy of the state *)

        (* seq: the copy of the state *)
        - while (true) (inc - i). (* the copy loop: i counts up to inc *)

          (* while: code in the copy loop *)
          - move=> z. auto.
            move=> &hr [_ <-]. exact lt_incr. (* i grows by one, so the variant shrinks *)

          (* while: code before the copy loop *)
          - auto. move=> &hr _ /= i0.
            exact lt_stop. (* the copy loop stops once its variant is <= 0 *)

        (* seq: the whole blocks *)
        - sp.

          if. (* the input fills the current block *)

          (* if: avail_byte_nr <= in_byte_nr *)
          - wp.

            while (true) (to_uint in_byte_nr). (* the block loop: in_byte_nr counts down by 128 *)

            (* while: code in the block loop *)
            - move=> z.
              wp. call sha512_parallel__compress_terminates. (* SHA-512: compress always terminates *)

              while (true) (inc - i). (* the word loop: i counts up to inc *)

              (* while: code in the word loop *)
              - move=> z0.
                wp. call sha512_parallel_adrsc__pack_word_terminates. (* SHA-512: pack_word always terminates *)
                auto. move=> &hr [_ <-]. exact lt_incr.               (* i grows by one, so the variant shrinks *)

              (* while: code before the word loop *)
              - auto. move=> &hr [h <-] /= i0. split.
                - exact lt_stop.                      (* the word loop stops once its variant is <= 0 *)
                - move=> _.
                  apply (ule_decr _ _ 128 _ h) => //. (* in_byte_nr shrinks by 128, so the variant shrinks *)

            (* while: code before the block loop *)
            - conseq (: _ ==> true).                           (* the stop condition does not depend on the code *)
              - move=> &hr _ n0. split.
                - by apply ule_stop.                           (* the block loop stops once its variant is <= 0 *)
                - done.
              - wp. call sha512_parallel__compress_terminates. (* SHA-512: compress always terminates *)

                while (true) (16 - to_uint idx_word). (* the word loop: idx_word counts up to 16 *)

                (* while: code in the word loop *)
                - move=> z.
                  wp. call sha512_parallel_adrsc__pack_word_terminates. (* SHA-512: pack_word always terminates *)
                  auto. move=> &hr [h <-].
                  apply (ult_incrc _ 16 1 _ _ _ h) => //.               (* idx_word grows by one, so the variant shrinks *)

                (* while: code before the word loop *)
                - conseq (: _ ==> true). (* the stop condition does not depend on the code *)
                  - move=> &hr _ w0. move: w0.
                    move=> /= w0.
                    by apply ult_stopc.  (* the word loop stops once its variant is <= 0 *)

                  - if. (* a partly filled word *)

                    (* if: idx_byte <> 0 *)
                    - wp.

                      while (true) (8 - to_uint idx_byte). (* the byte loop: idx_byte counts up to 8 *)

                      (* while: code in the byte loop *)
                      - move=> z.
                        wp. call sha512_parallel_adrsc__pack_byte_terminates. (* SHA-512: pack_byte always terminates *)
                        auto. move=> &hr [h <-].
                        apply (ult_incrc _ 8 1 _ _ _ h) => //. (* idx_byte grows by one, so the variant shrinks *)

                      (* while: code before the byte loop *)
                      - auto. move=> &hr _ b0.
                        by apply ult_stopc. (* the byte loop stops once its variant is <= 0 *)

                    (* if: idx_byte = 0 *)
                    - by auto. (* only simple assignments remain *)

          (* if: in_byte_nr < avail_byte_nr *)
          - by auto. (* only simple assignments remain *)

      (* seq: code after the whole blocks *)
      - if. (* input bytes remain *)

        (* if: 0 < in_byte_nr *)
        - seq 3 : true => //. (* split after the whole words *)

          (* seq: code up to the whole words *)
          - sp.

            if. (* the bytes fill the current word *)

            (* if: target <= in_byte_nr *)
            - while (true) (to_uint in_byte_nr). (* the word loop: in_byte_nr counts down by 8 *)

              (* while: code in the word loop *)
              - move=> z.
                wp. call sha512_parallel_adrsc__pack_word_terminates. (* SHA-512: pack_word always terminates *)
                auto. move=> &hr [h <-].
                apply (ule_decr _ _ 8 _ h) => //.                     (* in_byte_nr shrinks by 8, so the variant shrinks *)

              (* while: code before the word loop *)
              - conseq (: _ ==> true). (* the stop condition does not depend on the code *)
                - move=> &hr _ /= n0.
                  by apply ule_stop.   (* the word loop stops once its variant is <= 0 *)

                - if. (* a partly filled word *)

                  (* if: idx_byte <> 0 *)
                  - wp.

                    while (true) (8 - to_uint idx_byte). (* the byte loop: idx_byte counts up to 8 *)

                    (* while: code in the byte loop *)
                    - move=> z.
                      wp. call sha512_parallel_adrsc__pack_byte_terminates. (* SHA-512: pack_byte always terminates *)
                      auto. move=> &hr [h <-].
                      apply (ult_incrc _ 8 1 _ _ _ h) => //. (* idx_byte grows by one, so the variant shrinks *)

                    (* while: code before the byte loop *)
                    - auto. move=> &hr _ b0.
                      by apply ult_stopc. (* the byte loop stops once its variant is <= 0 *)

                  (* if: idx_byte = 0 *)
                  - by auto. (* only simple assignments remain *)

            (* if: in_byte_nr < target *)
            - by auto. (* only simple assignments remain *)

          (* seq: the last bytes *)
          - if. (* a last partial word *)

            (* if: 0 < in_byte_nr *)
            - wp.

              while (true) (to_uint target - to_uint idx_byte). (* the byte loop: idx_byte counts up to target *)

              (* while: code in the byte loop *)
              - move=> z.
                wp. call sha512_parallel_adrsc__pack_byte_terminates. (* SHA-512: pack_byte always terminates *)
                auto. move=> &hr [h <-].
                exact (ult_incr _ _ h).                               (* idx_byte grows by one, so the variant shrinks *)

              (* while: code before the byte loop *)
              - auto. move=> &hr _ b0 idx0.
                exact ult_stop. (* the byte loop stops once its variant is <= 0 *)

            (* if: in_byte_nr = 0 *)
            - by auto. (* only simple assignments remain *)

        (* if: in_byte_nr = 0 *)
        - by auto. (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: sha512_parallel_n__pack_byte always terminates. *)
lemma sha512_parallel_n__pack_byte_terminates : islossless M.sha512_parallel_n__pack_byte.
proof.
  proc.    (* replace M.sha512_parallel_n__pack_byte by its body *)
  by auto. (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: sha512_parallel_n__pack_word always terminates. *)
lemma sha512_parallel_n__pack_word_terminates : islossless M.sha512_parallel_n__pack_word.
proof.
  proc.    (* replace M.sha512_parallel_n__pack_word by its body *)
  by auto. (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: sha512_parallel_n__absorb_fixed always terminates. *)
lemma sha512_parallel_n__absorb_fixed_terminates : islossless M.sha512_parallel_n__absorb_fixed.
proof.
  proc. (* replace M.sha512_parallel_n__absorb_fixed by its body *)

  while (true) (inc - i). (* the state loop: i counts up to inc *)

  (* while: code in the state loop *)
  - move=> z. auto.
    move=> &hr [_ <-]. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before the state loop *)
  - wp.
    conseq (: _ ==> true). (* the stop condition does not depend on the code *)
    - move=> &hr _ /= i0.
      exact lt_stop.       (* the state loop stops once its variant is <= 0 *)
    - seq 13 : true => //. (* split after the whole blocks *)

      (* seq: code up to the whole blocks *)
      - seq 4 : true => //. (* split after the copy of the state *)

        (* seq: the copy of the state *)
        - while (true) (inc - i). (* the copy loop: i counts up to inc *)

          (* while: code in the copy loop *)
          - move=> z. auto.
            move=> &hr [_ <-]. exact lt_incr. (* i grows by one, so the variant shrinks *)

          (* while: code before the copy loop *)
          - auto. move=> &hr _ /= i0.
            exact lt_stop. (* the copy loop stops once its variant is <= 0 *)

        (* seq: the whole blocks *)
        - sp.

          if. (* the input fills the current block *)

          (* if: avail_byte_nr <= in_byte_nr *)
          - wp.

            while (true) (to_uint in_byte_nr). (* the block loop: in_byte_nr counts down by 128 *)

            (* while: code in the block loop *)
            - move=> z.
              wp. call sha512_parallel__compress_terminates. (* SHA-512: compress always terminates *)

              while (true) (inc - i). (* the word loop: i counts up to inc *)

              (* while: code in the word loop *)
              - move=> z0.
                wp. call sha512_parallel_n__pack_word_terminates. (* SHA-512: pack_word always terminates *)
                auto. move=> &hr [_ <-]. exact lt_incr.           (* i grows by one, so the variant shrinks *)

              (* while: code before the word loop *)
              - auto. move=> &hr [h <-] /= i0. split.
                - exact lt_stop.                      (* the word loop stops once its variant is <= 0 *)
                - move=> _.
                  apply (ule_decr _ _ 128 _ h) => //. (* in_byte_nr shrinks by 128, so the variant shrinks *)

            (* while: code before the block loop *)
            - conseq (: _ ==> true).                           (* the stop condition does not depend on the code *)
              - move=> &hr _ n0. split.
                - by apply ule_stop.                           (* the block loop stops once its variant is <= 0 *)
                - done.
              - wp. call sha512_parallel__compress_terminates. (* SHA-512: compress always terminates *)

                while (true) (16 - to_uint idx_word). (* the word loop: idx_word counts up to 16 *)

                (* while: code in the word loop *)
                - move=> z.
                  wp. call sha512_parallel_n__pack_word_terminates. (* SHA-512: pack_word always terminates *)
                  auto. move=> &hr [h <-].
                  apply (ult_incrc _ 16 1 _ _ _ h) => //.           (* idx_word grows by one, so the variant shrinks *)

                (* while: code before the word loop *)
                - conseq (: _ ==> true). (* the stop condition does not depend on the code *)
                  - move=> &hr _ w0. move: w0.
                    move=> /= w0.
                    by apply ult_stopc.  (* the word loop stops once its variant is <= 0 *)

                  - if. (* a partly filled word *)

                    (* if: idx_byte <> 0 *)
                    - wp.

                      while (true) (8 - to_uint idx_byte). (* the byte loop: idx_byte counts up to 8 *)

                      (* while: code in the byte loop *)
                      - move=> z.
                        wp. call sha512_parallel_n__pack_byte_terminates. (* SHA-512: pack_byte always terminates *)
                        auto. move=> &hr [h <-].
                        apply (ult_incrc _ 8 1 _ _ _ h) => //. (* idx_byte grows by one, so the variant shrinks *)

                      (* while: code before the byte loop *)
                      - auto. move=> &hr _ b0.
                        by apply ult_stopc. (* the byte loop stops once its variant is <= 0 *)

                    (* if: idx_byte = 0 *)
                    - by auto. (* only simple assignments remain *)

          (* if: in_byte_nr < avail_byte_nr *)
          - by auto. (* only simple assignments remain *)

      (* seq: code after the whole blocks *)
      - if. (* input bytes remain *)

        (* if: 0 < in_byte_nr *)
        - seq 3 : true => //. (* split after the whole words *)

          (* seq: code up to the whole words *)
          - sp.

            if. (* the bytes fill the current word *)

            (* if: target <= in_byte_nr *)
            - while (true) (to_uint in_byte_nr). (* the word loop: in_byte_nr counts down by 8 *)

              (* while: code in the word loop *)
              - move=> z.
                wp. call sha512_parallel_n__pack_word_terminates. (* SHA-512: pack_word always terminates *)
                auto. move=> &hr [h <-].
                apply (ule_decr _ _ 8 _ h) => //.                 (* in_byte_nr shrinks by 8, so the variant shrinks *)

              (* while: code before the word loop *)
              - conseq (: _ ==> true). (* the stop condition does not depend on the code *)
                - move=> &hr _ /= n0.
                  by apply ule_stop.   (* the word loop stops once its variant is <= 0 *)

                - if. (* a partly filled word *)

                  (* if: idx_byte <> 0 *)
                  - wp.

                    while (true) (8 - to_uint idx_byte). (* the byte loop: idx_byte counts up to 8 *)

                    (* while: code in the byte loop *)
                    - move=> z.
                      wp. call sha512_parallel_n__pack_byte_terminates. (* SHA-512: pack_byte always terminates *)
                      auto. move=> &hr [h <-].
                      apply (ult_incrc _ 8 1 _ _ _ h) => //.            (* idx_byte grows by one, so the variant shrinks *)

                    (* while: code before the byte loop *)
                    - auto. move=> &hr _ b0.
                      by apply ult_stopc. (* the byte loop stops once its variant is <= 0 *)

                  (* if: idx_byte = 0 *)
                  - by auto. (* only simple assignments remain *)

            (* if: in_byte_nr < target *)
            - by auto. (* only simple assignments remain *)

          (* seq: the last bytes *)
          - if. (* a last partial word *)

            (* if: 0 < in_byte_nr *)
            - wp.

              while (true) (to_uint target - to_uint idx_byte). (* the byte loop: idx_byte counts up to target *)

              (* while: code in the byte loop *)
              - move=> z.
                wp. call sha512_parallel_n__pack_byte_terminates. (* SHA-512: pack_byte always terminates *)
                auto. move=> &hr [h <-].
                exact (ult_incr _ _ h).                           (* idx_byte grows by one, so the variant shrinks *)

              (* while: code before the byte loop *)
              - auto. move=> &hr _ b0 idx0.
                exact ult_stop. (* the byte loop stops once its variant is <= 0 *)

            (* if: in_byte_nr = 0 *)
            - by auto. (* only simple assignments remain *)

        (* if: in_byte_nr = 0 *)
        - by auto. (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: sha512_parallel__unpack_state always terminates. *)
lemma sha512_parallel__unpack_state_terminates : islossless M.sha512_parallel__unpack_state.
proof.
  proc. (* replace M.sha512_parallel__unpack_state by its body *)
  wp.

  while (true) (inc - i). (* loop: i counts up to inc *)

  (* while: code in loop *)
  - move=> z. auto.
    move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before loop *)
  - auto. move=> &hr _ /= i1.
    exact lt_stop. (* loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: sha512_parallel__finalise always terminates. *)
lemma sha512_parallel__finalise_terminates : islossless M.sha512_parallel__finalise.
proof.
  proc.                                              (* replace M.sha512_parallel__finalise by its body *)
  wp. call sha512_parallel__unpack_state_terminates. (* SHA-512: unpack_state always terminates *)
  call sha512_parallel__compress_terminates.         (* SHA-512: compress always terminates *)
  wp.
  seq 15 : true => //.                               (* split before the compression of a full block *)

  (* seq: code before the compression of a full block *)
  - wp.

    while (true) (inc - i). (* the copy loop: i counts up to inc *)

    (* while: code in the copy loop *)
    - move=> z. auto.
      move=> &hr [_ <-]. exact lt_incr. (* i grows by one, so the variant shrinks *)

    (* while: code before the copy loop *)
    - auto. move=> &hr _ /= i0.
      exact lt_stop. (* the copy loop stops once its variant is <= 0 *)

  (* seq: the compression of a full block *)
  - if. (* no room for the length *)

    (* if: 14 < idx_word *)
    - call sha512_parallel__compress_terminates. (* SHA-512: compress always terminates *)
      by auto.

    (* if: idx_word <= 14 *)
    - by auto. (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: init_cache always terminates. *)
lemma init_cache_terminates : islossless M.init_cache.
proof.
  proc.                                                      (* replace M.init_cache by its body *)
  wp. call sha512_firstblock__sha512_initH_cache_terminates. (* SHA-512: sha512_firstblock__sha512_initH_cache always terminates *)
  wp. call sha256_firstblock__sha256_initH_cache_terminates. (* SHA-256: sha256_firstblock__sha256_initH_cache always terminates *)
  by auto.                                                   (* only simple assignments remain *)
qed.

(* ------------------------------------------------------------------ *)
(* Section 10 / 11.2: PRF_msg(SK.prf, opt_rand, M') with M' = toByte(0, 1)
   || toByte(|ctx|, 1) || ctx || M read from memory: the randomizer R of
   Algorithm 19 line 3. SHAKE256 for SHAKE, HMAC-SHA-256 (n = 16) or HMAC-
   SHA-512 (n = 24, 32) for SHA2. *)

(* (SHA2-192/256) Termination: pRF_msg always terminates. *)
lemma pRF_msg_terminates : islossless M.pRF_msg.
proof.
  proc.                                                 (* replace M.pRF_msg by its body *)
  wp. call Misc.copy_nbytes_terminates.                 (* MISC: copy_nbytes always terminates *)
  wp. call sha512_hmac_outer__sha512_terminates.        (* SHA-512: sha512_hmac_outer__sha512 always terminates *)
  wp. call sha512_hmac_inner__sha512_absorb_terminates. (* SHA-512: sha512_hmac_inner__sha512_absorb always terminates *)
  wp. call Misc.copy_nbytes_terminates.                 (* MISC: copy_nbytes always terminates *)
  wp.

  while (true) (inc - i). (* loop 3: i counts up to inc *)

  (* while: code in loop 3 *)
  - move=> z. auto.
    move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before loop 3 *)
  - wp.

    while (true) (inc - i). (* loop 2: i counts up to inc *)

    (* while: code in loop 2 *)
    - move=> z. auto.
      move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

    (* while: code before loop 2 *)
    - wp.

      while (true) (128 - i). (* loop 1: i counts up to 128 *)

      (* while: code in loop 1 *)
      - move=> z. auto.
        move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

      (* while: code before loop 1 *)
      - wp. call Misc.copy_nbytes_terminates. (* MISC: copy_nbytes always terminates *)
        auto. move=> &hr _ /= i1. split.
        - exact lt_stop.                      (* loop 1 stops once its variant is <= 0 *)
        - move=> _ /= i2. split.
          - exact lt_stop.                    (* loop 2 stops once its variant is <= 0 *)
          - move=> _ /= i3.
            exact lt_stop.                    (* loop 3 stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: __PRF_msg always terminates. *)
lemma PRF_msg_terminates : islossless M.__PRF_msg.
proof.
  proc.                    (* replace M.__PRF_msg by its body *)
  wp.                      (* remove the trailing simple assignments *)
  call pRF_msg_terminates. (* M.pRF_msg always terminates *)
  by auto.                 (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Correctness: if __PRF_msg terminates, its result is the one
   of the specification (partial correctness).

   Implementation: M.__PRF_msg (Jasmin).
   Specification:  PRF_msg (FIPS205_Hash). *)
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

(* (SHA2-192/256) Completeness: __PRF_msg always terminates, with the result
   of the specification (total correctness: PRF_msg_terminates and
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
proof.
  by conseq PRF_msg_terminates (PRF_msg_correct _sk_prf _opt_rand _msg).
qed.

(* ------------------------------------------------------------------ *)
(* Section 10 / 11.2: H_msg(R, PK.seed, PK.root, M'), the m-byte digest of
   Algorithms 19 and 20 (line 5 resp. 8): SHAKE256 for SHAKE, MGF1-SHA-256
   (n = 16) or MGF1-SHA-512 (n = 24, 32) of a SHA-2 digest for SHA2. *)

(* (SHA2-192/256) Termination: h_msg always terminates. *)
lemma h_msg_terminates : islossless M.h_msg.
proof.
  proc. (* replace M.h_msg by its body *)
  wp.

  while (true) (spx_m - i). (* loop 3: i counts up to spx_m *)

  (* while: code in loop 3 *)
  - move=> z. auto.
    move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before loop 3 *)
  - wp.

    while (true) (inc - hash_nr). (* loop 2: hash_nr counts up to inc *)

    (* while: code in loop 2 *)
    - move=> z.
      wp. call sha512_mgf1_seed__sha512_terminates. (* SHA-512: sha512_mgf1_seed__sha512 always terminates *)
      auto. move=> &hr [_ <-] /=. exact lt_incr.    (* hash_nr grows by one, so the variant shrinks *)

    (* while: code before loop 2 *)
    - wp.

      while (true) (3 - i). (* loop 1: i counts up to 3 *)

      (* while: code in loop 1 *)
      - move=> z. auto.
        move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

      (* while: code before loop 1 *)
      - wp. call sha512_mgf1_msg__sha512_absorb_terminates. (* SHA-512: sha512_mgf1_msg__sha512_absorb always terminates *)
        wp. call Misc.copy_nbytes_terminates.               (* MISC: copy_nbytes always terminates *)
        wp. call Misc.copy_nbytes_terminates.               (* MISC: copy_nbytes always terminates *)
        wp. call Misc.copy_nbytes_terminates.               (* MISC: copy_nbytes always terminates *)
        wp. call Misc.copy_nbytes_terminates.               (* MISC: copy_nbytes always terminates *)
        wp. call Misc.copy_nbytes_terminates.               (* MISC: copy_nbytes always terminates *)
        auto. move=> &hr _ /= i1. split.
        - exact lt_stop.                                    (* loop 1 stops once its variant is <= 0 *)
        - move=> _ /= hash_nr2. split.
          - exact lt_stop.                                  (* loop 2 stops once its variant is <= 0 *)
          - move=> _ /= i3.
            exact lt_stop.                                  (* loop 3 stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: __H_msg always terminates. *)
lemma H_msg_terminates : islossless M.__H_msg.
proof.
  proc.                  (* replace M.__H_msg by its body *)
  wp.                    (* remove the trailing simple assignments *)
  call h_msg_terminates. (* M.h_msg always terminates *)
  by auto.               (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Correctness: if __H_msg terminates, its result is the one
   of the specification (partial correctness).

   Implementation: M.__H_msg (Jasmin).
   Specification:  H_msg (FIPS205_Hash). *)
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

(* (SHA2-192/256) Completeness: __H_msg always terminates, with the result of
   the specification (total correctness: H_msg_terminates and H_msg_correct
   together). *)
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
proof.
  by conseq H_msg_terminates (H_msg_correct _r _pk_seed _pk_root _msg).
qed.

(* ------------------------------------------------------------------ *)
(* Section 10 / 11.2: PRF(PK.seed, SK.seed, ADRS): the n-byte secret values
   of WOTS+ (Algorithms 6 and 7) and FORS (Algorithm 14). *)

(* (SHA2-192/256) Termination: pRF always terminates. *)
lemma pRF_terminates : islossless M.pRF.
proof.
  proc.                                            (* replace M.pRF by its body *)
  wp. call Misc.copy_nbytes_terminates.            (* MISC: copy_nbytes always terminates *)
  wp. call sha256_tl_1n__sha256_cached_terminates. (* SHA-256: sha256_tl_1n__sha256_cached always terminates *)
  wp. call Misc.copy_nbytes_terminates.            (* MISC: copy_nbytes always terminates *)
  wp. call Adrs.adrs_compress_terminates.          (* ADRS: adrs_compress always terminates *)
  by auto.                                         (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: __PRF always terminates. *)
lemma PRF_terminates : islossless M.__PRF.
proof.
  proc.                (* replace M.__PRF by its body *)
  wp.                  (* remove the trailing simple assignments *)
  call pRF_terminates. (* M.pRF always terminates *)
  by auto.             (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Correctness: if __PRF terminates, its result is the one of
   the specification (partial correctness).

   Implementation: M.__PRF (Jasmin).
   Specification:  PRF (FIPS205_Hash). *)
lemma PRF_correct (_pk_seed _sk_seed : bytes) (_a : adrs) :
  hoare [ M.__PRF :
       cache_ok _pk_seed h_cache
    /\ to_list skseed = _sk_seed
    /\ adrs_of adrs = _a
    ==>
       to_list res = PRF R.p _pk_seed _sk_seed _a ].
proof. admit. qed.

(* (SHA2-192/256) Completeness: __PRF always terminates, with the result of
   the specification (total correctness: PRF_terminates and PRF_correct
   together). *)
lemma PRF_complete (_pk_seed _sk_seed : bytes) (_a : adrs) :
  phoare [ M.__PRF :
       cache_ok _pk_seed h_cache
    /\ to_list skseed = _sk_seed
    /\ adrs_of adrs = _a
    ==>
       to_list res = PRF R.p _pk_seed _sk_seed _a ] = 1%r.
proof.
  by conseq PRF_terminates (PRF_correct _pk_seed _sk_seed _a).
qed.

(* ------------------------------------------------------------------ *)
(* Section 10 / 11.2: F(PK.seed, ADRS, M_1), the n-byte chaining function of
   WOTS+ (Algorithm 5) and the FORS leaves (Algorithms 15 and 17). The input
   M_1 is the initial content of out (the function hashes in place). *)

(* (SHA2-192/256) Termination: f always terminates. *)
lemma f_terminates : islossless M.f.
proof.
  proc.                                            (* replace M.f by its body *)
  wp. call Misc.copy_nbytes_terminates.            (* MISC: copy_nbytes always terminates *)
  wp. call sha256_tl_1n__sha256_cached_terminates. (* SHA-256: sha256_tl_1n__sha256_cached always terminates *)
  wp. call Misc.copy_nbytes_terminates.            (* MISC: copy_nbytes always terminates *)
  wp. call Adrs.adrs_compress_terminates.          (* ADRS: adrs_compress always terminates *)
  by auto.                                         (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: __F always terminates. *)
lemma F_terminates : islossless M.__F.
proof.
  proc.              (* replace M.__F by its body *)
  wp.                (* remove the trailing simple assignments *)
  call f_terminates. (* M.f always terminates *)
  by auto.           (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Correctness: if __F terminates, its result is the one of
   the specification (partial correctness).

   Implementation: M.__F (Jasmin).
   Specification:  F (FIPS205_Hash). *)
lemma F_correct (_pk_seed : bytes) (_a : adrs) (_m1 : bytes) :
  hoare [ M.__F :
       cache_ok _pk_seed h_cache
    /\ adrs_of adrs = _a
    /\ to_list out = _m1
    ==>
       to_list res = F R.p _pk_seed _a _m1 ].
proof. admit. qed.

(* (SHA2-192/256) Completeness: __F always terminates, with the result of the
   specification (total correctness: F_terminates and F_correct together). *)
lemma F_complete (_pk_seed : bytes) (_a : adrs) (_m1 : bytes) :
  phoare [ M.__F :
       cache_ok _pk_seed h_cache
    /\ adrs_of adrs = _a
    /\ to_list out = _m1
    ==>
       to_list res = F R.p _pk_seed _a _m1 ] = 1%r.
proof.
  by conseq F_terminates (F_correct _pk_seed _a _m1).
qed.

(* ------------------------------------------------------------------ *)
(* Section 10 / 11.2: H(PK.seed, ADRS, M_2), the 2n-to-n tree hash of XMSS
   (Algorithms 9 and 11) and FORS (Algorithms 15 and 17): M_2 = in1 || in2. *)

(* (SHA2-192/256) Termination: h always terminates. *)
lemma h_terminates : islossless M.h.
proof.
  proc.                                            (* replace M.h by its body *)
  wp. call Misc.copy_nbytes_terminates.            (* MISC: copy_nbytes always terminates *)
  wp. call sha512_tl_2n__sha512_cached_terminates. (* SHA-512: sha512_tl_2n__sha512_cached always terminates *)
  wp. call Misc.copy_nbytes_terminates.            (* MISC: copy_nbytes always terminates *)
  wp. call Misc.copy_nbytes_terminates.            (* MISC: copy_nbytes always terminates *)
  wp. call Adrs.adrs_compress_terminates.          (* ADRS: adrs_compress always terminates *)
  by auto.                                         (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: __H always terminates. *)
lemma H_terminates : islossless M.__H.
proof.
  proc.              (* replace M.__H by its body *)
  wp.                (* remove the trailing simple assignments *)
  call h_terminates. (* M.h always terminates *)
  by auto.           (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Correctness: if __H terminates, its result is the one of
   the specification (partial correctness).

   Implementation: M.__H (Jasmin).
   Specification:  H (FIPS205_Hash). *)
lemma H_correct (_pk_seed : bytes) (_a : adrs) (_m1 _m2 : bytes) :
  hoare [ M.__H :
       cache_ok _pk_seed h_cache
    /\ adrs_of adrs = _a
    /\ to_list in1 = _m1
    /\ to_list in2 = _m2
    ==>
       to_list res = H R.p _pk_seed _a (_m1 ++ _m2) ].
proof. admit. qed.

(* (SHA2-192/256) Completeness: __H always terminates, with the result of the
   specification (total correctness: H_terminates and H_correct together). *)
lemma H_complete (_pk_seed : bytes) (_a : adrs) (_m1 _m2 : bytes) :
  phoare [ M.__H :
       cache_ok _pk_seed h_cache
    /\ adrs_of adrs = _a
    /\ to_list in1 = _m1
    /\ to_list in2 = _m2
    ==>
       to_list res = H R.p _pk_seed _a (_m1 ++ _m2) ] = 1%r.
proof.
  by conseq H_terminates (H_correct _pk_seed _a _m1 _m2).
qed.

(* ------------------------------------------------------------------ *)
(* Section 10 / 11.2: T_l(PK.seed, ADRS, M_l) for l = len: the compression
   of the len WOTS+ chain ends into the WOTS+ public key (Algorithms 6 and
   8). *)

(* (SHA2-192/256) Termination: t_len always terminates. *)
lemma t_len_terminates : islossless M.t_len.
proof.
  proc.                                                    (* replace M.t_len by its body *)
  wp. call Misc.copy_nbytes_terminates.                    (* MISC: copy_nbytes always terminates *)
  wp. call sha512_compress_wots__sha512_cached_terminates. (* SHA-512: sha512_compress_wots__sha512_cached always terminates *)
  wp.

  while (true) (spx_len - i). (* loop: i counts up to spx_len *)

  (* while: code in loop *)
  - move=> z.
    wp. call Misc.copy_nbytes_terminates.      (* MISC: copy_nbytes always terminates *)
    auto. move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before loop *)
  - wp. call Adrs.adrs_compress_terminates. (* ADRS: adrs_compress always terminates *)
    auto. move=> &hr _ /= i1.
    exact lt_stop.                          (* loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: __T_len always terminates. *)
lemma T_len_terminates : islossless M.__T_len.
proof.
  proc.                  (* replace M.__T_len by its body *)
  wp.                    (* remove the trailing simple assignments *)
  call t_len_terminates. (* M.t_len always terminates *)
  by auto.               (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Correctness: if __T_len terminates, its result is the one
   of the specification (partial correctness).

   Implementation: M.__T_len (Jasmin).
   Specification:  T_l (FIPS205_Hash). *)
lemma T_len_correct (_pk_seed : bytes) (_a : adrs) (_ml : bytes) :
  hoare [ M.__T_len :
       cache_ok _pk_seed h_cache
    /\ adrs_of adrs = _a
    /\ to_list chains = _ml
    ==>
       to_list res = T_l R.p _pk_seed _a _ml ].
proof. admit. qed.

(* (SHA2-192/256) Completeness: __T_len always terminates, with the result of
   the specification (total correctness: T_len_terminates and T_len_correct
   together). *)
lemma T_len_complete (_pk_seed : bytes) (_a : adrs) (_ml : bytes) :
  phoare [ M.__T_len :
       cache_ok _pk_seed h_cache
    /\ adrs_of adrs = _a
    /\ to_list chains = _ml
    ==>
       to_list res = T_l R.p _pk_seed _a _ml ] = 1%r.
proof.
  by conseq T_len_terminates (T_len_correct _pk_seed _a _ml).
qed.

(* ------------------------------------------------------------------ *)
(* Section 10 / 11.2: T_l(PK.seed, ADRS, M_l) for l = k: the compression of
   the k FORS roots into the FORS public key (Algorithm 17, line 24). *)

(* (SHA2-192/256) Termination: t_k always terminates. *)
lemma t_k_terminates : islossless M.t_k.
proof.
  proc.                                                    (* replace M.t_k by its body *)
  wp. call Misc.copy_nbytes_terminates.                    (* MISC: copy_nbytes always terminates *)
  wp. call sha512_compress_fors__sha512_cached_terminates. (* SHA-512: sha512_compress_fors__sha512_cached always terminates *)
  wp.

  while (true) (spx_k - i). (* loop: i counts up to spx_k *)

  (* while: code in loop *)
  - move=> z.
    wp. call Misc.copy_nbytes_terminates.      (* MISC: copy_nbytes always terminates *)
    auto. move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before loop *)
  - wp. call Adrs.adrs_compress_terminates. (* ADRS: adrs_compress always terminates *)
    auto. move=> &hr _ /= i1.
    exact lt_stop.                          (* loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: __T_k always terminates. *)
lemma T_k_terminates : islossless M.__T_k.
proof.
  proc.                (* replace M.__T_k by its body *)
  wp.                  (* remove the trailing simple assignments *)
  call t_k_terminates. (* M.t_k always terminates *)
  by auto.             (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Correctness: if __T_k terminates, its result is the one of
   the specification (partial correctness).

   Implementation: M.__T_k (Jasmin).
   Specification:  T_l (FIPS205_Hash). *)
lemma T_k_correct (_pk_seed : bytes) (_a : adrs) (_ml : bytes) :
  hoare [ M.__T_k :
       cache_ok _pk_seed h_cache
    /\ adrs_of adrs = _a
    /\ to_list roots = _ml
    ==>
       to_list res = T_l R.p _pk_seed _a _ml ].
proof. admit. qed.

(* (SHA2-192/256) Completeness: __T_k always terminates, with the result of
   the specification (total correctness: T_k_terminates and T_k_correct
   together). *)
lemma T_k_complete (_pk_seed : bytes) (_a : adrs) (_ml : bytes) :
  phoare [ M.__T_k :
       cache_ok _pk_seed h_cache
    /\ adrs_of adrs = _a
    /\ to_list roots = _ml
    ==>
       to_list res = T_l R.p _pk_seed _a _ml ] = 1%r.
proof.
  by conseq T_k_terminates (T_k_correct _pk_seed _a _ml).
qed.

(* ------------------------------------------------------------------ *)
(* The parallel hashes of SHA2 (eight SHA-256 states in parallel, on 8-way
   AVX2 vectors): f_x8 computes F (or PRF) on eight lanes at once, H_lanes
   computes H on eight lanes for FORS, and H_adrs, H_children and H_digests
   are the three steps of H on eight lanes for the XMSS/FORS trees. The
   state caches copy the SHA-256 state cached for PK.seed into the eight
   lanes. *)

(* (SHA2-192/256) Termination: __sha256_x8_state_cache always terminates. *)
lemma sha256_x8_state_cache_terminates : islossless M.__sha256_x8_state_cache.
proof.
  proc. (* replace M.__sha256_x8_state_cache by its body *)

  while (true) (inc - i). (* loop over the 32-bit words of the cached state *)

  (* while: code in the word loop *)
  - move=> z. auto.
    move=> &hr [_ <-]. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before the word loop *)
  - auto. move=> &hr _ /= i0.
    exact lt_stop. (* the word loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: __H_state_cache always terminates. *)
lemma H_state_cache_terminates : islossless M.__H_state_cache.
proof.
  proc.         (* replace M.__H_state_cache by its body *)
  unroll for 2. (* write out the copies of the eight state words *)
  by auto.      (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: __F_x8 always terminates. *)
lemma F_x8_terminates : islossless M.__F_x8.
proof.
  proc.                                                    (* replace M.__F_x8 by its body *)
  wp. call Misc.copy_nbytes_terminates.                    (* MISC: copy_nbytes always terminates *)
  wp. call Misc.copy_nbytes_terminates.                    (* MISC: copy_nbytes always terminates *)
  wp. call Misc.copy_nbytes_terminates.                    (* MISC: copy_nbytes always terminates *)
  wp. call Misc.copy_nbytes_terminates.                    (* MISC: copy_nbytes always terminates *)
  wp. call Misc.copy_nbytes_terminates.                    (* MISC: copy_nbytes always terminates *)
  wp. call Misc.copy_nbytes_terminates.                    (* MISC: copy_nbytes always terminates *)
  wp. call Misc.copy_nbytes_terminates.                    (* MISC: copy_nbytes always terminates *)
  wp. call Misc.copy_nbytes_terminates.                    (* MISC: copy_nbytes always terminates *)
  wp. call sha256_parallel__finalise_terminates.           (* SHA-256: sha256_parallel__finalise always terminates *)
  wp. call sha256_parallel_n__absorb_fixed_terminates.     (* SHA-256: sha256_parallel_n__absorb_fixed always terminates *)
  wp. call sha256_parallel_adrsc__absorb_fixed_terminates. (* ADRS: sha256_parallel_adrsc__absorb_fixed always terminates *)
  wp. call sha256_parallel__init_cache_terminates.         (* SHA-256: sha256_parallel__init_cache always terminates *)
  by auto.                                                 (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: f_x8 always terminates. *)
lemma f_x8_terminates : islossless M.f_x8.
proof.
  proc.                    (* replace M.f_x8 by its body *)
  by call F_x8_terminates. (* HASH: F_x8 always terminates *)
qed.

(* (SHA2-192/256) Termination: f_x8 in place always terminates. *)
lemma f_x8_io_terminates : islossless M.f_x8_io.
proof.
  proc.                    (* replace M.f_x8_io by its body *)
  by call F_x8_terminates. (* HASH: F_x8 always terminates *)
qed.

(* (SHA2-192/256) Termination: sha512_parallel_tlen__pack_byte always terminates. *)
lemma sha512_parallel_tlen__pack_byte_terminates : islossless M.sha512_parallel_tlen__pack_byte.
proof.
  proc.    (* replace M.sha512_parallel_tlen__pack_byte by its body *)
  by auto. (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: sha512_parallel_tlen__pack_word always terminates. *)
lemma sha512_parallel_tlen__pack_word_terminates : islossless M.sha512_parallel_tlen__pack_word.
proof.
  proc.    (* replace M.sha512_parallel_tlen__pack_word by its body *)
  by auto. (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: sha512_parallel_tlen__absorb_fixed always terminates. *)
lemma sha512_parallel_tlen__absorb_fixed_terminates : islossless M.sha512_parallel_tlen__absorb_fixed.
proof.
  proc. (* replace M.sha512_parallel_tlen__absorb_fixed by its body *)

  while (true) (inc - i). (* the state loop: i counts up to inc *)

  (* while: code in the state loop *)
  - move=> z. auto.
    move=> &hr [_ <-]. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before the state loop *)
  - wp.
    conseq (: _ ==> true). (* the stop condition does not depend on the code *)
    - move=> &hr _ /= i0.
      exact lt_stop.       (* the state loop stops once its variant is <= 0 *)
    - seq 13 : true => //. (* split after the whole blocks *)

      (* seq: code up to the whole blocks *)
      - seq 4 : true => //. (* split after the copy of the state *)

        (* seq: the copy of the state *)
        - while (true) (inc - i). (* the copy loop: i counts up to inc *)

          (* while: code in the copy loop *)
          - move=> z. auto.
            move=> &hr [_ <-]. exact lt_incr. (* i grows by one, so the variant shrinks *)

          (* while: code before the copy loop *)
          - auto. move=> &hr _ /= i0.
            exact lt_stop. (* the copy loop stops once its variant is <= 0 *)

        (* seq: the whole blocks *)
        - sp.

          if. (* the input fills the current block *)

          (* if: avail_byte_nr <= in_byte_nr *)
          - wp.

            while (true) (to_uint in_byte_nr). (* the block loop: in_byte_nr counts down by 128 *)

            (* while: code in the block loop *)
            - move=> z.
              wp. call sha512_parallel__compress_terminates. (* SHA-512: compress always terminates *)

              while (true) (inc - i). (* the word loop: i counts up to inc *)

              (* while: code in the word loop *)
              - move=> z0.
                wp. call sha512_parallel_tlen__pack_word_terminates. (* SHA-512: pack_word always terminates *)
                auto. move=> &hr [_ <-]. exact lt_incr.              (* i grows by one, so the variant shrinks *)

              (* while: code before the word loop *)
              - auto. move=> &hr [h <-] /= i0. split.
                - exact lt_stop.                      (* the word loop stops once its variant is <= 0 *)
                - move=> _.
                  apply (ule_decr _ _ 128 _ h) => //. (* in_byte_nr shrinks by 128, so the variant shrinks *)

            (* while: code before the block loop *)
            - conseq (: _ ==> true).                           (* the stop condition does not depend on the code *)
              - move=> &hr _ n0. split.
                - by apply ule_stop.                           (* the block loop stops once its variant is <= 0 *)
                - done.
              - wp. call sha512_parallel__compress_terminates. (* SHA-512: compress always terminates *)

                while (true) (16 - to_uint idx_word). (* the word loop: idx_word counts up to 16 *)

                (* while: code in the word loop *)
                - move=> z.
                  wp. call sha512_parallel_tlen__pack_word_terminates. (* SHA-512: pack_word always terminates *)
                  auto. move=> &hr [h <-].
                  apply (ult_incrc _ 16 1 _ _ _ h) => //.              (* idx_word grows by one, so the variant shrinks *)

                (* while: code before the word loop *)
                - conseq (: _ ==> true). (* the stop condition does not depend on the code *)
                  - move=> &hr _ w0. move: w0.
                    move=> /= w0.
                    by apply ult_stopc.  (* the word loop stops once its variant is <= 0 *)

                  - if. (* a partly filled word *)

                    (* if: idx_byte <> 0 *)
                    - wp.

                      while (true) (8 - to_uint idx_byte). (* the byte loop: idx_byte counts up to 8 *)

                      (* while: code in the byte loop *)
                      - move=> z.
                        wp. call sha512_parallel_tlen__pack_byte_terminates. (* SHA-512: pack_byte always terminates *)
                        auto. move=> &hr [h <-].
                        apply (ult_incrc _ 8 1 _ _ _ h) => //. (* idx_byte grows by one, so the variant shrinks *)

                      (* while: code before the byte loop *)
                      - auto. move=> &hr _ b0.
                        by apply ult_stopc. (* the byte loop stops once its variant is <= 0 *)

                    (* if: idx_byte = 0 *)
                    - by auto. (* only simple assignments remain *)

          (* if: in_byte_nr < avail_byte_nr *)
          - by auto. (* only simple assignments remain *)

      (* seq: code after the whole blocks *)
      - if. (* input bytes remain *)

        (* if: 0 < in_byte_nr *)
        - seq 3 : true => //. (* split after the whole words *)

          (* seq: code up to the whole words *)
          - sp.

            if. (* the bytes fill the current word *)

            (* if: target <= in_byte_nr *)
            - while (true) (to_uint in_byte_nr). (* the word loop: in_byte_nr counts down by 8 *)

              (* while: code in the word loop *)
              - move=> z.
                wp. call sha512_parallel_tlen__pack_word_terminates. (* SHA-512: pack_word always terminates *)
                auto. move=> &hr [h <-].
                apply (ule_decr _ _ 8 _ h) => //.                    (* in_byte_nr shrinks by 8, so the variant shrinks *)

              (* while: code before the word loop *)
              - conseq (: _ ==> true). (* the stop condition does not depend on the code *)
                - move=> &hr _ /= n0.
                  by apply ule_stop.   (* the word loop stops once its variant is <= 0 *)

                - if. (* a partly filled word *)

                  (* if: idx_byte <> 0 *)
                  - wp.

                    while (true) (8 - to_uint idx_byte). (* the byte loop: idx_byte counts up to 8 *)

                    (* while: code in the byte loop *)
                    - move=> z.
                      wp. call sha512_parallel_tlen__pack_byte_terminates. (* SHA-512: pack_byte always terminates *)
                      auto. move=> &hr [h <-].
                      apply (ult_incrc _ 8 1 _ _ _ h) => //. (* idx_byte grows by one, so the variant shrinks *)

                    (* while: code before the byte loop *)
                    - auto. move=> &hr _ b0.
                      by apply ult_stopc. (* the byte loop stops once its variant is <= 0 *)

                  (* if: idx_byte = 0 *)
                  - by auto. (* only simple assignments remain *)

            (* if: in_byte_nr < target *)
            - by auto. (* only simple assignments remain *)

          (* seq: the last bytes *)
          - if. (* a last partial word *)

            (* if: 0 < in_byte_nr *)
            - wp.

              while (true) (to_uint target - to_uint idx_byte). (* the byte loop: idx_byte counts up to target *)

              (* while: code in the byte loop *)
              - move=> z.
                wp. call sha512_parallel_tlen__pack_byte_terminates. (* SHA-512: pack_byte always terminates *)
                auto. move=> &hr [h <-].
                exact (ult_incr _ _ h).                              (* idx_byte grows by one, so the variant shrinks *)

              (* while: code before the byte loop *)
              - auto. move=> &hr _ b0 idx0.
                exact ult_stop. (* the byte loop stops once its variant is <= 0 *)

            (* if: in_byte_nr = 0 *)
            - by auto. (* only simple assignments remain *)

        (* if: in_byte_nr = 0 *)
        - by auto. (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: t_len_x8 always terminates. *)
lemma t_len_x8_terminates : islossless M.t_len_x8.
proof.
  proc. (* replace M.t_len_x8 by its body *)
  wp.

  while (true) (2 - h_0). (* the half loop: h_0 counts up to 2, four keys per half *)

  (* while: code in the half loop *)
  - move=> z.
    wp. call Misc.copy_nbytes_terminates.                    (* MISC: copy_nbytes always terminates *)
    wp. call Misc.copy_nbytes_terminates.                    (* MISC: copy_nbytes always terminates *)
    wp. call Misc.copy_nbytes_terminates.                    (* MISC: copy_nbytes always terminates *)
    wp. call Misc.copy_nbytes_terminates.                    (* MISC: copy_nbytes always terminates *)
    wp. call sha512_parallel__finalise_terminates.           (* SHA-512: sha512_parallel__finalise always terminates *)
    wp. call sha512_parallel_tlen__absorb_fixed_terminates.  (* SHA-512: sha512_parallel_tlen__absorb_fixed always terminates *)
    wp. call sha512_parallel_adrsc__absorb_fixed_terminates. (* SHA-512: sha512_parallel_adrsc__absorb_fixed always terminates *)
    wp. call sha512_parallel__init_cache_terminates.         (* SHA-512: sha512_parallel__init_cache always terminates *)
    auto. move=> &hr [_ <-] /=. exact lt_incr.               (* h_0 grows by one, so the variant shrinks *)

  (* while: code before the half loop *)
  - wp.

    while (true) (inc - i). (* the state loop: i counts up to inc *)

    (* while: code in the state loop *)
    - move=> z. auto.
      move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

    (* while: code before the state loop *)
    - auto. move=> &hr _ /= i1. split.
      - exact lt_stop. (* the state loop stops once its variant is <= 0 *)
      - move=> _ /= h_02.
        exact lt_stop. (* the half loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: __T_len_x8 always terminates. *)
lemma T_len_x8_terminates : islossless M.__T_len_x8.
proof.
  proc.                         (* replace M.__T_len_x8 by its body *)
  wp. call t_len_x8_terminates. (* HASH: t_len_x8 always terminates *)
  by auto.                      (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: h_adrs always terminates. *)
lemma h_adrs_terminates : islossless M.h_adrs.
proof.
  proc.                                                    (* replace M.h_adrs by its body *)
  wp. call sha512_parallel_adrsc__absorb_fixed_terminates. (* ADRS: sha512_parallel_adrsc__absorb_fixed always terminates *)
  wp.

  while (true) (4 - j). (* loop: j counts up to 4 *)

  (* while: code in loop *)
  - move=> z.
    wp. call adrsc_set_tree_index_terminates.  (* ADRS: adrsc_set_tree_index always terminates *)
    auto. move=> &hr [_ <-] /=. exact lt_incr. (* j grows by one, so the variant shrinks *)

  (* while: code before loop *)
  - wp. call Adrs.adrs_compress_terminates.          (* ADRS: adrs_compress always terminates *)
    wp. call sha512_parallel__init_cache_terminates. (* SHA-512: sha512_parallel__init_cache always terminates *)
    auto. move=> &hr _ /= j1.
    exact lt_stop.                                   (* loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: __H_adrs always terminates. *)
lemma H_adrs_terminates : islossless M.__H_adrs.
proof.
  proc.                   (* replace M.__H_adrs by its body *)
  wp.                     (* remove the trailing simple assignments *)
  call h_adrs_terminates. (* M.h_adrs always terminates *)
  by auto.                (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: h_children always terminates. *)
lemma h_children_terminates : islossless M.h_children.
proof.
  proc.                                                (* replace M.h_children by its body *)
  wp. call sha512_parallel_n__absorb_fixed_terminates. (* SHA-512: sha512_parallel_n__absorb_fixed always terminates *)
  wp. call sha512_parallel_n__absorb_fixed_terminates. (* SHA-512: sha512_parallel_n__absorb_fixed always terminates *)
  by auto.                                             (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: __H_children always terminates. *)
lemma H_children_terminates : islossless M.__H_children.
proof.
  proc.                       (* replace M.__H_children by its body *)
  wp.                         (* remove the trailing simple assignments *)
  call h_children_terminates. (* M.h_children always terminates *)
  by auto.                    (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: h_digests always terminates. *)
lemma h_digests_terminates : islossless M.h_digests.
proof.
  proc.                                          (* replace M.h_digests by its body *)
  wp. call Misc.copy_nbytes_terminates.          (* MISC: copy_nbytes always terminates *)
  wp. call Misc.copy_nbytes_terminates.          (* MISC: copy_nbytes always terminates *)
  wp. call Misc.copy_nbytes_terminates.          (* MISC: copy_nbytes always terminates *)
  wp. call Misc.copy_nbytes_terminates.          (* MISC: copy_nbytes always terminates *)
  wp. call sha512_parallel__finalise_terminates. (* SHA-512: sha512_parallel__finalise always terminates *)
  by auto.                                       (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: __H_digests always terminates. *)
lemma H_digests_terminates : islossless M.__H_digests.
proof.
  proc.                      (* replace M.__H_digests by its body *)
  wp.                        (* remove the trailing simple assignments *)
  call h_digests_terminates. (* M.h_digests always terminates *)
  by auto.                   (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: h_lanes always terminates. *)
lemma h_lanes_terminates : islossless M.h_lanes.
proof.
  proc.                                                    (* replace M.h_lanes by its body *)
  wp. call H_digests_terminates.                           (* HASH: H_digests always terminates *)
  wp. call H_children_terminates.                          (* HASH: H_children always terminates *)
  wp. call sha512_parallel_adrsc__absorb_fixed_terminates. (* ADRS: sha512_parallel_adrsc__absorb_fixed always terminates *)
  wp. call sha512_parallel__init_cache_terminates.         (* SHA-512: sha512_parallel__init_cache always terminates *)
  wp.

  while (true) (8 - i). (* loop: i counts up to 8 *)

  (* while: code in loop *)
  - move=> z. auto.
    move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before loop *)
  - auto. move=> &hr _ /= i1.
    exact lt_stop. (* loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: __H_lanes always terminates. *)
lemma H_lanes_terminates : islossless M.__H_lanes.
proof.
  proc.                    (* replace M.__H_lanes by its body *)
  wp.                      (* remove the trailing simple assignments *)
  call h_lanes_terminates. (* M.h_lanes always terminates *)
  by auto.                 (* only simple assignments remain *)
qed.

end HashSha2lT.
