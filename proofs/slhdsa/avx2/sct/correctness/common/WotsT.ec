(* WotsT.ec: the functional correctness of WOTS+ (FIPS 205 Algorithms 5 to
   8).


   Every specification function f gets three lemmas about the Jasmin
   procedure that implements it:
     f_terminates : the procedure is lossless (it always terminates);
     f_correct    : a hoare judgment: if it terminates, the result is f's;
     f_complete   : a phoare judgment = 1: it terminates with f's result.
   f_complete follows from the other two (conseq f_terminates f_correct).

   The specification is FIPS 205 as FIPS205_WOTS.ec.
   The implementation is src/slhdsa/avx2/sct/common/wots/wots_{shake,sha2}.jinc.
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
require import FIPS205_WOTS FIPS205_XMSS FIPS205_Hypertree FIPS205_FORS FIPS205_Internal.
require import SlhdsaRepr.
require BaseShakeT BaseSha2sT BaseSha2lT AdrsT EncodingT HashT.

(* chain (Algorithm 5) has no procedure of its own: the implementation runs
   all len chains at once, 4 (SHAKE) or 8 (SHA2) lanes wide, in
   wots_chains_x4 / wots_chains_x8 and their refill variants. Its lemma,
   "each lane computes chain", is a supporting lemma of the three below.
   formosa-xmss: GenChainProof.gen_chain_correct (__gen_chain_inplace ~
   Chain.chain) is the one-lane version. *)

(* ==================================================================== *)
(* Wots, for the SHAKE parameter sets (SLH-DSA-SHAKE-128s/f, -192s/f,
   -256s/f). *)
abstract theory WotsShakeT.

clone import BaseShakeT.BaseShakeT as B.

(* The lemmas of AdrsT, EncodingT and HashT, about this same model M. *)
clone AdrsT.AdrsShakeT as Adrs with theory B <- B.
clone EncodingT.EncodingShakeT as Enc with theory B <- B.
clone HashT.HashShakeT as Hash with theory B <- B.
import R.
import Array_fors_kpad_bytes WArray_fors_kpad_bytes Array_fors_roots
 WArray_fors_roots Array_fors_sig WArray_fors_sig Array_fors_tree_bytes
 Array_ht_sig Array_idx_leaf_len Array_idx_tree_len Array_lanes2_bytes
 WArray_lanes2_bytes Array_md_len Array_seeds_bytes Array_sk_bytes
 WArray_sk_bytes Array_spx_k Array_spx_len Array_spx_len1 Array_spx_m
 Array_spx_n WArray_spx_n Array_spx_sig Array_wots_lanes
 Array_wots_lanes_bytes WArray_wots_lanes_bytes Array_wots_sig WArray_wots_sig
 Array_wots_sig4 WArray_wots_sig4 Array_xmss_sig Array_xmss_tree_bytes.

(* ------------------------------------------------------------------ *)
(* Supporting lemmas: the chain procedures always terminate. *)

(* len is between 35 and 67 (n between 16 and 32), so the batch counts
   below fit in a 64-bit word. *)
lemma spx_len_bounds : 35 <= spx_len <= 67.
proof.
have := Hash.spx_n_bounds.  (* 16 <= n <= 32 ... *)
rewrite /spx_len /spx_len1. (* ... and len = (8n + 3)/4 + 3 *)
smt().                      (* so 35 <= len <= 67 *)
qed.

(* The len secret values (wots_sk_x4) always terminate: four lanes of PRF
   per batch, for (len + 3)/4 batches. *)
lemma wots_sk_x4_ll : islossless M.wots_sk_x4.
proof.
proc.                                                                                                    (* replace the procedure by its body *)
have hl := spx_len_bounds.                                                                               (* 35 <= len <= 67 *)
have hN : to_uint (W64.of_int ((spx_len + 3) %/ 4 * 4 %/ 4)) = (spx_len + 3) %/ 4 * 4 %/ 4.              (* the batch count fits in 64 bits *)
- by rewrite W64.of_uintK modz_small; smt().                                                             (* it is below 2^64 *)
while (true) (inc - i).                                                                                  (* the copy out: variant inc - i *)
- by move=> z; auto => /#.                                                                               (* one word: the variant decreases *)
wp.                                                                                                      (* the counter of the copy *)
while (0 <= to_uint batch <= (spx_len + 3) %/ 4 * 4 %/ 4) ((spx_len + 3) %/ 4 * 4 %/ 4 - to_uint batch). (* the batches: variant count - batch *)
- move=> z.                                                                                              (* one batch; z is the variant before it *)
  wp.                                                                                                    (* the batch counter, the copy of the lanes *)
  call Hash.thash_x4_wrap_ll.                                                                            (* the four PRFs terminate (HashT) *)
  wp.                                                                                                    (* the lanes *)
  while (true) (4 - j).                                                                                  (* the chain addresses: variant 4 - j *)
  + by move=> z'; auto => /#.                                                                            (* one lane: the variant decreases *)
  auto => &hr [#] hb0 hb1 hlt hz.                                                                        (* batch below the count *)
  move: hlt; rewrite W64.ultE hN => hlt.                                                                 (* as integers *)
  move=> j0.                                                                                             (* after the addresses *)
  split; 1: smt().                                                                                       (* the address loop ends *)
  move=> _.                                                                                              (* then *)
  rewrite W64.to_uintD_small /=; smt().                                                                  (* batch + 1: no overflow, the variant decreases *)
wp.                                                                                                      (* batch <- 0 *)
while (true) (4 - j).                                                                                    (* SK.seed in every lane: variant 4 - j *)
- move=> z.                                                                                              (* one lane *)
  wp.                                                                                                    (* the lane *)
  call Hash.copy_nbytes_ll.                                                                              (* the copy terminates (HashT) *)
  by auto => /#.                                                                                         (* the variant decreases *)
wp.                                                                                                      (* j <- 0 *)
call Adrs.adrs_clone_ll.                                                                                 (* the copy of ADRS terminates (AdrsT) *)
call Hash.copy_nbytes_ll.                                                                                (* the copy of PK.seed terminates (HashT) *)
auto => />.                                                                                              (* the loop conditions *)
move=> j.                                                                                                (* after the lane loop *)
split; 1: smt().                                                                                         (* it ends *)
move=> _.                                                                                                (* then *)
split; 1: smt().                                                                                         (* the batch invariant holds at 0 *)
move=> b.                                                                                                (* after the batch loop *)
rewrite W64.ultE hN.                                                                                     (* as integers *)
smt().                                                                                                   (* it ends, and so does the copy out *)
qed.

(* The chains of pkGen (wots_chains_x4) always terminate: w - 1 steps of
   four lanes per batch, for (len + 3)/4 batches. *)
lemma wots_chains_x4_ll : islossless M.wots_chains_x4.
proof.
proc.                                                                                                    (* replace the procedure by its body *)
have hl := spx_len_bounds.                                                                               (* 35 <= len <= 67 *)
have hN : to_uint (W64.of_int ((spx_len + 3) %/ 4 * 4 %/ 4)) = (spx_len + 3) %/ 4 * 4 %/ 4.              (* the batch count fits in 64 bits *)
- by rewrite W64.of_uintK modz_small; smt().                                                             (* it is below 2^64 *)
while (true) (inc - i).                                                                                  (* the copy out: variant inc - i *)
- by move=> z; auto => /#.                                                                               (* one word: the variant decreases *)
wp.                                                                                                      (* the counter of the copy *)
while (0 <= to_uint batch <= (spx_len + 3) %/ 4 * 4 %/ 4) ((spx_len + 3) %/ 4 * 4 %/ 4 - to_uint batch). (* the batches: variant count - batch *)
- move=> z.                                                                                              (* one batch; z is the variant before it *)
  wp.                                                                                                    (* the batch counter *)
  while (0 <= to_uint pos <= 15) (15 - to_uint pos).                                                     (* the w - 1 steps: variant 15 - pos *)
  + move=> z'.                                                                                           (* one step; z' is the variant before it *)
    wp.                                                                                                  (* the step counter, the copy of the lanes *)
    call Hash.thash_x4_io_ll.                                                                            (* the four Fs terminate (HashT) *)
    wp.                                                                                                  (* the lanes *)
    while (true) (4 - j).                                                                                (* the hash addresses: variant 4 - j *)
    * by move=> z''; auto => /#.                                                                         (* one lane: the variant decreases *)
    auto => &hr [#] hp0 hp1 hlt hz.                                                                      (* pos below 15 *)
    move: hlt; rewrite W32.ultE /= => hlt.                                                               (* as integers *)
    move=> j0.                                                                                           (* after the addresses *)
    split; 1: smt().                                                                                     (* the address loop ends *)
    move=> _.                                                                                            (* then *)
    rewrite W32.to_uintD_small /=; smt().                                                                (* pos + 1: no overflow, the variant decreases *)
  wp.                                                                                                    (* pos <- 0, the offset *)
  while (true) (4 - j).                                                                                  (* the chain addresses: variant 4 - j *)
  + by move=> z'; auto => /#.                                                                            (* one lane: the variant decreases *)
  auto => &hr [#] hb0 hb1 hlt hz.                                                                        (* batch below the count *)
  move: hlt; rewrite W64.ultE hN => hlt.                                                                 (* as integers *)
  move=> j0.                                                                                             (* after the addresses *)
  split; 1: smt().                                                                                       (* the address loop ends *)
  move=> _.                                                                                              (* then (pos = 0 met the invariant) *)
  move=> p.                                                                                              (* after the steps *)
  rewrite W32.ultE /=.                                                                                   (* as integers *)
  split; 1: smt().                                                                                       (* the step loop ends *)
  move=> _ _.                                                                                            (* then *)
  rewrite W64.to_uintD_small /=; smt().                                                                  (* batch + 1: no overflow, the variant decreases *)
wp.                                                                                                      (* batch <- 0 *)
call Adrs.adrs_clone_ll.                                                                                 (* the copy of ADRS terminates (AdrsT) *)
call Hash.copy_nbytes_ll.                                                                                (* the copy of PK.seed terminates (HashT) *)
while (true) (inc - i).                                                                                  (* the zero padding: variant inc - i *)
- by move=> z; auto => /#.                                                                               (* one word: the variant decreases *)
wp.                                                                                                      (* its counter *)
while (true) (inc - i).                                                                                  (* the copy in: variant inc - i *)
- by move=> z; auto => /#.                                                                               (* one word: the variant decreases *)
auto => />.                                                                                              (* the loop conditions *)
move=> i.                                                                                                (* after the copy in *)
split; 1: smt().                                                                                         (* it ends *)
move=> _ i0.                                                                                             (* after the padding *)
split; 1: smt().                                                                                         (* it ends *)
move=> _.                                                                                                (* then *)
split; 1: smt().                                                                                         (* the batch invariant holds at 0 *)
move=> b.                                                                                                (* after the batch loop *)
rewrite W64.ultE hN.                                                                                     (* as integers *)
smt().                                                                                                   (* it ends, and so does the copy out *)
qed.

(* Their wrappers: the secret values ... *)
lemma wots_sk_x4_wrap_ll : islossless M.__wots_sk_x4.
proof.
proc.               (* replace the procedure by its body *)
wp.                 (* the copies of the result *)
call wots_sk_x4_ll. (* the one call terminates *)
by auto.            (* the copies of the arguments *)
qed.

(* ... and the chains of pkGen. *)
lemma wots_chains_x4_wrap_ll : islossless M.__wots_chains_x4.
proof.
proc.                   (* replace the procedure by its body *)
wp.                     (* the copies of the result *)
call wots_chains_x4_ll. (* the one call terminates *)
by auto.                (* the copies of the arguments *)
qed.

(* pkGen without its wrapper always terminates: ADRS operations, the
   secret values, the chains and T_len, in sequence. *)
lemma wots_pkgen_ll : islossless M.wots_pkgen.
proof.
proc.                                   (* replace the procedure by its body *)
wp.                                     (* the copy of the result *)
call Hash.T_len_terminates.             (* T_len terminates (HashT) *)
wp.                                     (* the public-key ADRS *)
call Adrs.setKeyPairAddress_terminates. (* setKeyPairAddress terminates (AdrsT) *)
call Adrs.getKeyPairAddress_terminates. (* getKeyPairAddress terminates (AdrsT) *)
call Adrs.setTypeAndClear_terminates.   (* setTypeAndClear terminates (AdrsT) *)
wp.                                     (* the chains *)
call wots_chains_x4_wrap_ll.            (* the chains terminate *)
wp.                                     (* the secret values *)
call wots_sk_x4_wrap_ll.                (* the secret values terminate *)
wp.                                     (* the secret-key ADRS *)
call Adrs.setKeyPairAddress_terminates. (* setKeyPairAddress terminates (AdrsT) *)
call Adrs.getKeyPairAddress_terminates. (* getKeyPairAddress terminates (AdrsT) *)
call Adrs.setTypeAndClear_terminates.   (* setTypeAndClear terminates (AdrsT) *)
call Adrs.adrs_clone_ll.                (* the copy of ADRS terminates (AdrsT) *)
by auto.                                (* the rest are assignments *)
qed.
(* ------------------------------------------------------------------ *)
(* Algorithm 6: wots_pkGen(SK.seed, PK.seed, ADRS): the WOTS+ public key,
   T_len of the len chain ends from the PRF-derived secret values.

   formosa-xmss: Correctness_WOTS.pkgen_correct (__wots_pkgen ~ WOTS.pkGen),
   with expand_seed_correct for the secret values and
   GenChainProof.gen_chain_correct for the chains. SLH-DSA has no L-tree:
   the end is one T_len call. *)

(* Termination: __wots_pkgen always terminates. *)
lemma wots_pkGen_terminates : islossless M.__wots_pkgen.
proof.
proc.               (* replace the procedure by its body *)
wp.                 (* the copies of the result *)
call wots_pkgen_ll. (* the one call terminates *)
by auto.            (* the copies of the arguments *)
qed.

(* Correctness: if __wots_pkgen terminates, its result is the one of the
   specification (partial correctness). *)
lemma wots_pkGen_correct (_sk_seed _pk_seed : bytes) (_a : adrs) :
  hoare [ M.__wots_pkgen :
       to_list skseed = _sk_seed
    /\ to_list pkseed = _pk_seed
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = wots_pkGen R.p _sk_seed _pk_seed _a ].
proof. admit. qed.

(* Completeness: __wots_pkgen always terminates, with the result of the
   specification (total correctness: wots_pkGen_terminates and
   wots_pkGen_correct together). *)
lemma wots_pkGen_complete (_sk_seed _pk_seed : bytes) (_a : adrs) :
  phoare [ M.__wots_pkgen :
       to_list skseed = _sk_seed
    /\ to_list pkseed = _pk_seed
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = wots_pkGen R.p _sk_seed _pk_seed _a ] = 1%r.
proof. by conseq wots_pkGen_terminates (wots_pkGen_correct _sk_seed _pk_seed _a). qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 7: wots_sign(M, SK.seed, PK.seed, ADRS): the len chain values,
   chain i advanced by the i-th digit of wots_digits M.

   formosa-xmss: Correctness_WOTS.wots_sign_seed_addr (__wots_sign ~
   WOTS.sign_seed): the closest one; the secret values come from the PRF as
   in SLH-DSA. *)

(* Termination: __wots_sign always terminates. *)
lemma wots_sign_terminates : islossless M.__wots_sign.
proof. admit. qed.

(* Correctness: if __wots_sign terminates, its result is the one of the
   specification (partial correctness). *)
lemma wots_sign_correct (_m _sk_seed _pk_seed : bytes) (_a : adrs) :
  hoare [ M.__wots_sign :
       to_list m = _m
    /\ to_list skseed = _sk_seed
    /\ to_list pkseed = _pk_seed
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = wots_sign R.p _m _sk_seed _pk_seed _a ].
proof. admit. qed.

(* Completeness: __wots_sign always terminates, with the result of the
   specification (total correctness: wots_sign_terminates and
   wots_sign_correct together). *)
lemma wots_sign_complete (_m _sk_seed _pk_seed : bytes) (_a : adrs) :
  phoare [ M.__wots_sign :
       to_list m = _m
    /\ to_list skseed = _sk_seed
    /\ to_list pkseed = _pk_seed
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = wots_sign R.p _m _sk_seed _pk_seed _a ] = 1%r.
proof. by conseq wots_sign_terminates (wots_sign_correct _m _sk_seed _pk_seed _a). qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 8: wots_pkFromSig(sig, M, PK.seed, ADRS): the WOTS+ public key
   from a signature, each chain completed to w - 1 steps, then T_len.

   formosa-xmss: Correctness_WOTS.pk_from_sig_correct (__wots_pk_from_sig ~
   WOTS.pkFromSig); the signature is an array here, not a pointer into
   memory as there. *)

(* Termination: __wots_pkfromsig always terminates. *)
lemma wots_pkFromSig_terminates : islossless M.__wots_pkfromsig.
proof. admit. qed.

(* Correctness: if __wots_pkfromsig terminates, its result is the one of the
   specification (partial correctness). *)
lemma wots_pkFromSig_correct (_sig _m _pk_seed : bytes) (_a : adrs) :
  hoare [ M.__wots_pkfromsig :
       to_list sig_wots = _sig
    /\ to_list m = _m
    /\ to_list pkseed = _pk_seed
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = wots_pkFromSig R.p _sig _m _pk_seed _a ].
proof. admit. qed.

(* Completeness: __wots_pkfromsig always terminates, with the result of the
   specification (total correctness: wots_pkFromSig_terminates and
   wots_pkFromSig_correct together). *)
lemma wots_pkFromSig_complete (_sig _m _pk_seed : bytes) (_a : adrs) :
  phoare [ M.__wots_pkfromsig :
       to_list sig_wots = _sig
    /\ to_list m = _m
    /\ to_list pkseed = _pk_seed
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = wots_pkFromSig R.p _sig _m _pk_seed _a ] = 1%r.
proof. by conseq wots_pkFromSig_terminates (wots_pkFromSig_correct _sig _m _pk_seed _a). qed.

end WotsShakeT.

(* ==================================================================== *)
(* Wots, for the SHA2 parameter sets with n = 16 (SLH-DSA-SHA2-128s/f). *)
abstract theory WotsSha2sT.

clone import BaseSha2sT.BaseSha2sT as B.

(* The lemmas of AdrsT, EncodingT and HashT, about this same model M. *)
clone AdrsT.AdrsSha2sT as Adrs with theory B <- B.
clone EncodingT.EncodingSha2sT as Enc with theory B <- B.
clone HashT.HashSha2sT as Hash with theory B <- B.
import R.
import Array_adrsc_fors WArray_adrsc_fors Array_fors_kpad8_bytes
 WArray_fors_kpad8_bytes Array_fors_roots Array_fors_sig WArray_fors_sig
 Array_fors_tree_bytes Array_ht_sig Array_idx_leaf_len Array_idx_tree_len
 Array_md_len Array_mgf1_out256 Array_spx_k Array_spx_m Array_spx_sig
 Array_xmss_sig WArray_xmss_sig Array_xmss_stack_bytes WArray_xmss_stack_bytes
 Array_xmss_tree_bytes WArray_xmss_tree_bytes.

(* ------------------------------------------------------------------ *)
(* Algorithm 6: wots_pkGen(SK.seed, PK.seed, ADRS): the WOTS+ public key,
   T_len of the len chain ends from the PRF-derived secret values.

   formosa-xmss: Correctness_WOTS.pkgen_correct (__wots_pkgen ~ WOTS.pkGen),
   with expand_seed_correct for the secret values and
   GenChainProof.gen_chain_correct for the chains. SLH-DSA has no L-tree:
   the end is one T_len call. *)

(* Termination: __wots_pkgen always terminates. *)
lemma wots_pkGen_terminates : islossless M.__wots_pkgen.
proof. admit. qed.

(* Correctness: if __wots_pkgen terminates, its result is the one of the
   specification (partial correctness). *)
lemma wots_pkGen_correct (_sk_seed _pk_seed : bytes) (_a : adrs) :
  hoare [ M.__wots_pkgen :
       to_list skseed = _sk_seed
    /\ cache_ok _pk_seed cache_single
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = wots_pkGen R.p _sk_seed _pk_seed _a ].
proof. admit. qed.

(* Completeness: __wots_pkgen always terminates, with the result of the
   specification (total correctness: wots_pkGen_terminates and
   wots_pkGen_correct together). *)
lemma wots_pkGen_complete (_sk_seed _pk_seed : bytes) (_a : adrs) :
  phoare [ M.__wots_pkgen :
       to_list skseed = _sk_seed
    /\ cache_ok _pk_seed cache_single
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = wots_pkGen R.p _sk_seed _pk_seed _a ] = 1%r.
proof. by conseq wots_pkGen_terminates (wots_pkGen_correct _sk_seed _pk_seed _a). qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 7: wots_sign(M, SK.seed, PK.seed, ADRS): the len chain values,
   chain i advanced by the i-th digit of wots_digits M.

   formosa-xmss: Correctness_WOTS.wots_sign_seed_addr (__wots_sign ~
   WOTS.sign_seed): the closest one; the secret values come from the PRF as
   in SLH-DSA. *)

(* Termination: __wots_sign always terminates. *)
lemma wots_sign_terminates : islossless M.__wots_sign.
proof. admit. qed.

(* Correctness: if __wots_sign terminates, its result is the one of the
   specification (partial correctness). *)
lemma wots_sign_correct (_m _sk_seed _pk_seed : bytes) (_a : adrs) :
  hoare [ M.__wots_sign :
       to_list m = _m
    /\ to_list skseed = _sk_seed
    /\ cache_ok _pk_seed cache_single
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = wots_sign R.p _m _sk_seed _pk_seed _a ].
proof. admit. qed.

(* Completeness: __wots_sign always terminates, with the result of the
   specification (total correctness: wots_sign_terminates and
   wots_sign_correct together). *)
lemma wots_sign_complete (_m _sk_seed _pk_seed : bytes) (_a : adrs) :
  phoare [ M.__wots_sign :
       to_list m = _m
    /\ to_list skseed = _sk_seed
    /\ cache_ok _pk_seed cache_single
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = wots_sign R.p _m _sk_seed _pk_seed _a ] = 1%r.
proof. by conseq wots_sign_terminates (wots_sign_correct _m _sk_seed _pk_seed _a). qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 8: wots_pkFromSig(sig, M, PK.seed, ADRS): the WOTS+ public key
   from a signature, each chain completed to w - 1 steps, then T_len.

   formosa-xmss: Correctness_WOTS.pk_from_sig_correct (__wots_pk_from_sig ~
   WOTS.pkFromSig); the signature is an array here, not a pointer into
   memory as there. *)

(* Termination: __wots_pkfromsig always terminates. *)
lemma wots_pkFromSig_terminates : islossless M.__wots_pkfromsig.
proof. admit. qed.

(* Correctness: if __wots_pkfromsig terminates, its result is the one of the
   specification (partial correctness). *)
lemma wots_pkFromSig_correct (_sig _m _pk_seed : bytes) (_a : adrs) :
  hoare [ M.__wots_pkfromsig :
       to_list sig_wots = _sig
    /\ to_list m = _m
    /\ cache_ok _pk_seed cache_single
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = wots_pkFromSig R.p _sig _m _pk_seed _a ].
proof. admit. qed.

(* Completeness: __wots_pkfromsig always terminates, with the result of the
   specification (total correctness: wots_pkFromSig_terminates and
   wots_pkFromSig_correct together). *)
lemma wots_pkFromSig_complete (_sig _m _pk_seed : bytes) (_a : adrs) :
  phoare [ M.__wots_pkfromsig :
       to_list sig_wots = _sig
    /\ to_list m = _m
    /\ cache_ok _pk_seed cache_single
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = wots_pkFromSig R.p _sig _m _pk_seed _a ] = 1%r.
proof. by conseq wots_pkFromSig_terminates (wots_pkFromSig_correct _sig _m _pk_seed _a). qed.

end WotsSha2sT.

(* ==================================================================== *)
(* Wots, for the SHA2 parameter sets with n = 24 and 32 (SLH-DSA-
   SHA2-192s/f, -256s/f). *)
abstract theory WotsSha2lT.

clone import BaseSha2lT.BaseSha2lT as B.

(* The lemmas of AdrsT, EncodingT and HashT, about this same model M. *)
clone AdrsT.AdrsSha2lT as Adrs with theory B <- B.
clone EncodingT.EncodingSha2lT as Enc with theory B <- B.
clone HashT.HashSha2lT as Hash with theory B <- B.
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
(* Algorithm 6: wots_pkGen(SK.seed, PK.seed, ADRS): the WOTS+ public key,
   T_len of the len chain ends from the PRF-derived secret values.

   formosa-xmss: Correctness_WOTS.pkgen_correct (__wots_pkgen ~ WOTS.pkGen),
   with expand_seed_correct for the secret values and
   GenChainProof.gen_chain_correct for the chains. SLH-DSA has no L-tree:
   the end is one T_len call. *)

(* Termination: __wots_pkgen always terminates. *)
lemma wots_pkGen_terminates : islossless M.__wots_pkgen.
proof. admit. qed.

(* Correctness: if __wots_pkgen terminates, its result is the one of the
   specification (partial correctness). *)
lemma wots_pkGen_correct (_sk_seed _pk_seed : bytes) (_a : adrs) :
  hoare [ M.__wots_pkgen :
       to_list skseed = _sk_seed
    /\ cache_ok _pk_seed cache_single
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = wots_pkGen R.p _sk_seed _pk_seed _a ].
proof. admit. qed.

(* Completeness: __wots_pkgen always terminates, with the result of the
   specification (total correctness: wots_pkGen_terminates and
   wots_pkGen_correct together). *)
lemma wots_pkGen_complete (_sk_seed _pk_seed : bytes) (_a : adrs) :
  phoare [ M.__wots_pkgen :
       to_list skseed = _sk_seed
    /\ cache_ok _pk_seed cache_single
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = wots_pkGen R.p _sk_seed _pk_seed _a ] = 1%r.
proof. by conseq wots_pkGen_terminates (wots_pkGen_correct _sk_seed _pk_seed _a). qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 7: wots_sign(M, SK.seed, PK.seed, ADRS): the len chain values,
   chain i advanced by the i-th digit of wots_digits M.

   formosa-xmss: Correctness_WOTS.wots_sign_seed_addr (__wots_sign ~
   WOTS.sign_seed): the closest one; the secret values come from the PRF as
   in SLH-DSA. *)

(* Termination: __wots_sign always terminates. *)
lemma wots_sign_terminates : islossless M.__wots_sign.
proof. admit. qed.

(* Correctness: if __wots_sign terminates, its result is the one of the
   specification (partial correctness). *)
lemma wots_sign_correct (_m _sk_seed _pk_seed : bytes) (_a : adrs) :
  hoare [ M.__wots_sign :
       to_list m = _m
    /\ to_list skseed = _sk_seed
    /\ cache_ok _pk_seed cache_single
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = wots_sign R.p _m _sk_seed _pk_seed _a ].
proof. admit. qed.

(* Completeness: __wots_sign always terminates, with the result of the
   specification (total correctness: wots_sign_terminates and
   wots_sign_correct together). *)
lemma wots_sign_complete (_m _sk_seed _pk_seed : bytes) (_a : adrs) :
  phoare [ M.__wots_sign :
       to_list m = _m
    /\ to_list skseed = _sk_seed
    /\ cache_ok _pk_seed cache_single
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = wots_sign R.p _m _sk_seed _pk_seed _a ] = 1%r.
proof. by conseq wots_sign_terminates (wots_sign_correct _m _sk_seed _pk_seed _a). qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 8: wots_pkFromSig(sig, M, PK.seed, ADRS): the WOTS+ public key
   from a signature, each chain completed to w - 1 steps, then T_len.

   formosa-xmss: Correctness_WOTS.pk_from_sig_correct (__wots_pk_from_sig ~
   WOTS.pkFromSig); the signature is an array here, not a pointer into
   memory as there. *)

(* Termination: __wots_pkfromsig always terminates. *)
lemma wots_pkFromSig_terminates : islossless M.__wots_pkfromsig.
proof. admit. qed.

(* Correctness: if __wots_pkfromsig terminates, its result is the one of the
   specification (partial correctness). *)
lemma wots_pkFromSig_correct (_sig _m _pk_seed : bytes) (_a : adrs) :
  hoare [ M.__wots_pkfromsig :
       to_list sig_wots = _sig
    /\ to_list m = _m
    /\ cache_ok _pk_seed cache_single
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = wots_pkFromSig R.p _sig _m _pk_seed _a ].
proof. admit. qed.

(* Completeness: __wots_pkfromsig always terminates, with the result of the
   specification (total correctness: wots_pkFromSig_terminates and
   wots_pkFromSig_correct together). *)
lemma wots_pkFromSig_complete (_sig _m _pk_seed : bytes) (_a : adrs) :
  phoare [ M.__wots_pkfromsig :
       to_list sig_wots = _sig
    /\ to_list m = _m
    /\ cache_ok _pk_seed cache_single
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = wots_pkFromSig R.p _sig _m _pk_seed _a ] = 1%r.
proof. by conseq wots_pkFromSig_terminates (wots_pkFromSig_correct _sig _m _pk_seed _a). qed.

end WotsSha2lT.
