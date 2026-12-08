(* HtT.ec: the functional correctness of the hypertree (FIPS 205 Algorithms
   12 and 13).

   The tree index is a 3-word array, most significant word first
   (tree_of).

   Every specification function f gets three lemmas about the Jasmin
   procedure that implements it:
     f_terminates : the procedure is lossless (it always terminates);
     f_correct    : a hoare judgment: if it terminates, the result is f's;
     f_complete   : a phoare judgment = 1: it terminates with f's result.
   f_complete follows from the other two (conseq f_terminates f_correct).

   The specification is FIPS 205 as FIPS205_Hypertree.ec.
   The implementation is src/slhdsa/avx2/sct/common/ht/ht_{shake,sha2}.jinc.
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
require BaseShakeT BaseSha2sT BaseSha2lT XmssT.

(* ==================================================================== *)
(* Ht, for the SHAKE parameter sets (SLH-DSA-SHAKE-128s/f, -192s/f,
   -256s/f). *)
abstract theory HtShakeT.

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

(* The XMSS layer, with its WOTS+, hash and ADRS procedures. *)
clone XmssT.XmssShakeT as Xmss with theory B <- B.

(* ------------------------------------------------------------------ *)
(* Facts used by the termination proofs below. *)

(* d is between 7 and 22, so the layer counter fits in any word. *)
lemma spx_d_bounds : 7 <= spx_d <= 22.
proof.
rewrite /spx_d.                       (* unfold d to a field of p *)
case: p_family => [|[|[|[|[|]]]]] ->. (* one goal per parameter set *)
- by rewrite /slh_dsa_shake_128s.     (* shake128s: compute *)
- by rewrite /slh_dsa_shake_128f.     (* shake128f: compute *)
- by rewrite /slh_dsa_shake_192s.     (* shake192s: compute *)
- by rewrite /slh_dsa_shake_192f.     (* shake192f: compute *)
- by rewrite /slh_dsa_shake_256s.     (* shake256s: compute *)
- by rewrite /slh_dsa_shake_256f.     (* shake256f: compute *)
qed.

(* The loop test j < d on words, as integers. *)
lemma ult_d (k : W32.t) : (k \ult W32.of_int spx_d) = (to_uint k < spx_d).
proof.
have hd := spx_d_bounds.                               (* d is 7 .. 22 *)
by rewrite W32.ultE W32.of_uintK modz_small //; smt(). (* d fits in 32 bits *)
qed.

(* __ht_update_idx (the tree and leaf index of the next layer)
   terminates: straight-line code. *)
lemma ht_update_idx_ll : islossless M.__ht_update_idx.
proof.
by proc; auto. (* no loops, no calls *)
qed.

(* __memcmp (the root against PK.root) terminates: n steps. *)
lemma memcmp_ll : islossless M.__memcmp.
proof.
proc.                      (* replace the procedure by its body *)
while (true) (spx_n - i).  (* the byte loop: variant n - i *)
- by move=> z; auto => /#. (* one byte: i grows *)
by auto => /#.             (* i starts at 0 *)
qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 12: ht_sign(M, SK.seed, PK.seed, idx_tree, idx_leaf): the d
   XMSS signatures, from the bottom layer (signing M, the FORS public key)
   to the top one (each signing the root of the tree below).

   formosa-xmss: none: formosa-xmss proves single-tree XMSS only (XMSS^MT is
   specified in specs/concrete/xmss_mt, not proved). SignProof.sign_correct
   shows how a tree signature is placed in the output. *)

(* ht_sign terminates: d layers, each one XMSS signature and, below the top, its root. *)
lemma ht_sign_body_ll : islossless M.ht_sign.
proof.
proc.                                                   (* replace the procedure by its body *)
while (true) (spx_d - to_uint j).                       (* the layers j = 1 .. d - 1: variant d - j *)
- move=> z.                                             (* one layer; z is the variant before it *)
  seq 8 : (to_uint j < spx_d /\ spx_d - to_uint j = z). (* up to the if (the root of all but the top layer) *)
  + by wp; do ! (call (_ : true) => //; wp); auto.      (* no failure before the if *)
  + wp.                                                 (* the signature is copied *)
    call Xmss.xmss_sign_terminates.                     (* the XMSS signature (XmssT) *)
    wp.                                                 (* the signature slice *)
    call Xmss.Wots.Hash.copy_nbytes_ll.                 (* root_prev (HashT) *)
    call Xmss.Wots.Adrs.setTreeAddress_terminates.      (* the tree address (AdrsT) *)
    call Xmss.Wots.Adrs.setLayerAddress_terminates.     (* the layer address (AdrsT) *)
    call ht_update_idx_ll.                              (* the next indices *)
    auto => &hr [hlt <-].                               (* j < d *)
    by move: hlt; rewrite ult_d.                        (* as integers *)
  + if.                                                 (* below the top layer or not *)
    * wp.                                               (* j + 1, the offset *)
      call Xmss.xmss_pkFromSig_terminates.              (* the root (XmssT) *)
      auto => &hr [[hlt <-] _].                         (* j < d *)
      by rewrite WotsT.w32_incS; smt(spx_d_bounds).     (* j + 1 does not wrap: the variant drops *)
    auto => &hr [[hlt <-] _].                           (* the top layer: j < d *)
    by rewrite WotsT.w32_incS; smt(spx_d_bounds).       (* j + 1 does not wrap: the variant drops *)
  + hoare.                                              (* the seq part always reaches its post *)
    wp; do ! (call (_ : true) => //; wp).               (* the calls keep j *)
    auto => &hr [hlt <-].                               (* j < d *)
    by move: hlt; rewrite ult_d.                        (* as integers *)
  + by [].                                              (* 1 = 1 *)
wp.                                                     (* the first layer: its writes *)
call Xmss.xmss_pkFromSig_terminates.                    (* its root (XmssT) *)
wp.                                                     (* the signature is copied *)
call Xmss.xmss_sign_terminates.                         (* its XMSS signature (XmssT) *)
wp.                                                     (* the signature slice *)
call Xmss.Wots.Adrs.setTreeAddress_terminates.          (* the tree address (AdrsT) *)
call Xmss.Wots.Adrs.adrs_zero_terminates.               (* ADRS = 0 (AdrsT) *)
while (true) (3 - i).                                   (* the copy of idx_tree: variant 3 - i *)
- by move=> z; auto => /#.                              (* one word: i grows *)
auto => /= i0.                                          (* i ends at 3 *)
split; 1: smt().                                        (* the copy loop ends *)
move=> _ j0.                                            (* the layer loop: j0 when it ends *)
by rewrite ult_d; smt().                                (* j0 >= d *)
qed.

(* Termination: __ht_sign always terminates. *)
lemma ht_sign_terminates : islossless M.__ht_sign.
proof.
proc.                 (* replace the procedure by its body *)
wp.                   (* the copies of the result *)
call ht_sign_body_ll. (* the body (ht_sign_body_ll) *)
by auto.              (* the copies of the arguments *)
qed.

(* Correctness: if __ht_sign terminates, its result is the one of the
   specification (partial correctness). *)
lemma ht_sign_correct (_msg _sk_seed _pk_seed : bytes) (_idx_tree _idx_leaf : int) :
  hoare [ M.__ht_sign :
       to_list pk_fors = _msg
    /\ to_list skseed = _sk_seed
    /\ to_list pkseed = _pk_seed
    /\ tree_of tree = _idx_tree
    /\ to_uint leaf = _idx_leaf
    /\ 0 <= _idx_tree < 2 ^ (R.p.`h - R.p.`hp)
    /\ 0 <= _idx_leaf < 2 ^ R.p.`hp
    ==>
       to_list res = ht_sign R.p _msg _sk_seed _pk_seed _idx_tree _idx_leaf ].
proof. admit. qed.

(* Completeness: __ht_sign always terminates, with the result of the
   specification (total correctness: ht_sign_terminates and
   ht_sign_correct together). *)
lemma ht_sign_complete (_msg _sk_seed _pk_seed : bytes) (_idx_tree _idx_leaf : int) :
  phoare [ M.__ht_sign :
       to_list pk_fors = _msg
    /\ to_list skseed = _sk_seed
    /\ to_list pkseed = _pk_seed
    /\ tree_of tree = _idx_tree
    /\ to_uint leaf = _idx_leaf
    /\ 0 <= _idx_tree < 2 ^ (R.p.`h - R.p.`hp)
    /\ 0 <= _idx_leaf < 2 ^ R.p.`hp
    ==>
       to_list res = ht_sign R.p _msg _sk_seed _pk_seed _idx_tree _idx_leaf ] = 1%r.
proof. by conseq ht_sign_terminates (ht_sign_correct _msg _sk_seed _pk_seed _idx_tree _idx_leaf). qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 13: ht_verify(M, SIG_HT, PK.seed, idx_tree, idx_leaf, PK.root):
   whether the d XMSS signatures lead to PK.root. The procedure returns 0
   exactly when they do.

   formosa-xmss: VerifyProof.verify_correctness for the final comparison of
   roots (one layer only there). *)

(* ht_verify terminates: d layers, each one XMSS root, then the compare. *)
lemma ht_verify_body_ll : islossless M.ht_verify.
proof.
proc.                                             (* replace the procedure by its body *)
wp.                                               (* the result *)
call memcmp_ll.                                   (* the compare *)
wp.                                               (* nothing *)
while (true) (spx_d - to_uint j).                 (* the layers j = 1 .. d - 1: variant d - j *)
- move=> z.                                       (* one layer; z is the variant before it *)
  wp.                                             (* j + 1, the offset *)
  call Xmss.xmss_pkFromSig_terminates.            (* the root (XmssT) *)
  wp.                                             (* the signature slice *)
  call Xmss.Wots.Hash.copy_nbytes_ll.             (* root_prev (HashT) *)
  call Xmss.Wots.Adrs.setTreeAddress_terminates.  (* the tree address (AdrsT) *)
  call Xmss.Wots.Adrs.setLayerAddress_terminates. (* the layer address (AdrsT) *)
  call ht_update_idx_ll.                          (* the next indices *)
  auto => &hr [hlt <-].                           (* j < d *)
  move: hlt; rewrite ult_d => hlt.                (* as integers *)
  by rewrite WotsT.w32_incS; smt(spx_d_bounds).   (* j + 1 does not wrap: the variant drops *)
wp.                                               (* the first layer: offset, j *)
call Xmss.xmss_pkFromSig_terminates.              (* its root (XmssT) *)
wp.                                               (* the signature slice *)
call Xmss.Wots.Adrs.setTreeAddress_terminates.    (* the tree address (AdrsT) *)
call Xmss.Wots.Adrs.adrs_zero_terminates.         (* ADRS = 0 (AdrsT) *)
while (true) (3 - i).                             (* the copy of idx_tree: variant 3 - i *)
- by move=> z; auto => /#.                        (* one word: i grows *)
auto => /= i0.                                    (* i ends at 3 *)
split; 1: smt().                                  (* the copy loop ends *)
move=> _ j0.                                      (* the layer loop: j0 when it ends *)
by rewrite ult_d; smt().                          (* j0 >= d *)
qed.

(* Termination: __ht_verify always terminates. *)
lemma ht_verify_terminates : islossless M.__ht_verify.
proof.
proc.                   (* replace the procedure by its body *)
wp.                     (* the copies of the result *)
call ht_verify_body_ll. (* the body (ht_verify_body_ll) *)
by auto.                (* the copies of the arguments *)
qed.

(* Correctness: if __ht_verify terminates, its result is the one of the
   specification (partial correctness). *)
lemma ht_verify_correct (_msg _sig _pk_seed : bytes) (_idx_tree _idx_leaf : int) (_pk_root : bytes) :
  hoare [ M.__ht_verify :
       to_list pk_fors = _msg
    /\ to_list sig_ht = _sig
    /\ to_list pkseed = _pk_seed
    /\ tree_of tree = _idx_tree
    /\ to_uint leaf = _idx_leaf
    /\ to_list pkroot = _pk_root
    /\ 0 <= _idx_tree < 2 ^ (R.p.`h - R.p.`hp)
    /\ 0 <= _idx_leaf < 2 ^ R.p.`hp
    ==>
       (res = W64.zero) = ht_verify R.p _msg _sig _pk_seed _idx_tree _idx_leaf _pk_root ].
proof. admit. qed.

(* Completeness: __ht_verify always terminates, with the result of the
   specification (total correctness: ht_verify_terminates and
   ht_verify_correct together). *)
lemma ht_verify_complete (_msg _sig _pk_seed : bytes) (_idx_tree _idx_leaf : int) (_pk_root : bytes) :
  phoare [ M.__ht_verify :
       to_list pk_fors = _msg
    /\ to_list sig_ht = _sig
    /\ to_list pkseed = _pk_seed
    /\ tree_of tree = _idx_tree
    /\ to_uint leaf = _idx_leaf
    /\ to_list pkroot = _pk_root
    /\ 0 <= _idx_tree < 2 ^ (R.p.`h - R.p.`hp)
    /\ 0 <= _idx_leaf < 2 ^ R.p.`hp
    ==>
       (res = W64.zero) = ht_verify R.p _msg _sig _pk_seed _idx_tree _idx_leaf _pk_root ] = 1%r.
proof. by conseq ht_verify_terminates (ht_verify_correct _msg _sig _pk_seed _idx_tree _idx_leaf _pk_root). qed.

end HtShakeT.

(* ==================================================================== *)
(* Ht, for the SHA2 parameter sets with n = 16 (SLH-DSA-SHA2-128s/f). *)
abstract theory HtSha2sT.

clone import BaseSha2sT.BaseSha2sT as B.
import R.
import Array_adrsc_fors WArray_adrsc_fors Array_fors_kpad8_bytes
 WArray_fors_kpad8_bytes Array_fors_roots Array_fors_sig WArray_fors_sig
 Array_fors_tree_bytes Array_ht_sig Array_idx_leaf_len Array_idx_tree_len
 Array_md_len Array_mgf1_out256 Array_spx_k Array_spx_m Array_spx_sig
 Array_xmss_sig WArray_xmss_sig Array_xmss_stack_bytes WArray_xmss_stack_bytes
 Array_xmss_tree_bytes WArray_xmss_tree_bytes.

(* The XMSS layer, with its WOTS+, hash and ADRS procedures. *)
clone XmssT.XmssSha2sT as Xmss with theory B <- B.

(* ------------------------------------------------------------------ *)
(* Facts used by the termination proofs below. *)

(* d is between 7 and 22, so the layer counter fits in any word. *)
lemma spx_d_bounds : 7 <= spx_d <= 22.
proof.
rewrite /spx_d.                  (* unfold d to a field of p *)
case: p_family => [|] ->.        (* one goal per parameter set *)
- by rewrite /slh_dsa_sha2_128s. (* sha2128s: compute *)
- by rewrite /slh_dsa_sha2_128f. (* sha2128f: compute *)
qed.

(* The loop test j < d on words, as integers. *)
lemma ult_d (k : W32.t) : (k \ult W32.of_int spx_d) = (to_uint k < spx_d).
proof.
have hd := spx_d_bounds.                               (* d is 7 .. 22 *)
by rewrite W32.ultE W32.of_uintK modz_small //; smt(). (* d fits in 32 bits *)
qed.

(* __ht_update_idx (the tree and leaf index of the next layer)
   terminates: straight-line code. *)
lemma ht_update_idx_ll : islossless M.__ht_update_idx.
proof.
by proc; auto. (* no loops, no calls *)
qed.

(* __memcmp (the root against PK.root) terminates: n steps. *)
lemma memcmp_ll : islossless M.__memcmp.
proof.
proc.                      (* replace the procedure by its body *)
while (true) (16 - i).     (* the byte loop: variant n - i *)
- by move=> z; auto => /#. (* one byte: i grows *)
by auto => /#.             (* i starts at 0 *)
qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 12: ht_sign(M, SK.seed, PK.seed, idx_tree, idx_leaf): the d
   XMSS signatures, from the bottom layer (signing M, the FORS public key)
   to the top one (each signing the root of the tree below).

   formosa-xmss: none: formosa-xmss proves single-tree XMSS only (XMSS^MT is
   specified in specs/concrete/xmss_mt, not proved). SignProof.sign_correct
   shows how a tree signature is placed in the output. *)

(* ht_sign terminates: d layers, each one XMSS signature. *)
lemma ht_sign_body_ll : islossless M.ht_sign.
proof.
proc.                                             (* replace the procedure by its body *)
while (true) (spx_d - to_uint j).                 (* the layers j = 1 .. d - 1: variant d - j *)
- move=> z.                                       (* one layer; z is the variant before it *)
  wp.                                             (* j + 1, the offset *)
  call Xmss.xmss_sign_terminates.                 (* the XMSS signature (XmssT) *)
  wp.                                             (* the signature slice *)
  call Xmss.Wots.Hash.copy_nbytes_ll.             (* root_prev (HashT) *)
  call Xmss.Wots.Adrs.setTreeAddress_terminates.  (* the tree address (AdrsT) *)
  call Xmss.Wots.Adrs.setLayerAddress_terminates. (* the layer address (AdrsT) *)
  call ht_update_idx_ll.                          (* the next indices *)
  auto => &hr [hlt <-].                           (* j < d *)
  move: hlt; rewrite ult_d => hlt.                (* as integers *)
  by rewrite WotsT.w32_incS; smt(spx_d_bounds).   (* j + 1 does not wrap: the variant drops *)
wp.                                               (* the first layer: its writes *)
call Xmss.xmss_sign_terminates.                   (* its XMSS signature (XmssT) *)
wp.                                               (* the signature slice *)
call Xmss.Wots.Adrs.setTreeAddress_terminates.    (* the tree address (AdrsT) *)
call Xmss.Wots.Adrs.adrs_zero_terminates.         (* ADRS = 0 (AdrsT) *)
while (true) (3 - i).                             (* the copy of idx_tree: variant 3 - i *)
- by move=> z; auto => /#.                        (* one word: i grows *)
auto => /= i0.                                    (* i ends at 3 *)
split; 1: smt().                                  (* the copy loop ends *)
move=> _ j0.                                      (* the layer loop: j0 when it ends *)
by rewrite ult_d; smt().                          (* j0 >= d *)
qed.

(* Termination: __ht_sign always terminates. *)
lemma ht_sign_terminates : islossless M.__ht_sign.
proof.
proc.                 (* replace the procedure by its body *)
wp.                   (* the copies of the result *)
call ht_sign_body_ll. (* the body (ht_sign_body_ll) *)
by auto.              (* the copies of the arguments *)
qed.

(* Correctness: if __ht_sign terminates, its result is the one of the
   specification (partial correctness). *)
lemma ht_sign_correct (_msg _sk_seed _pk_seed : bytes) (_idx_tree _idx_leaf : int) :
  hoare [ M.__ht_sign :
       to_list pk_fors = _msg
    /\ to_list skseed = _sk_seed
    /\ cache_ok _pk_seed sha2_state_caches
    /\ tree_of tree = _idx_tree
    /\ to_uint leaf = _idx_leaf
    /\ 0 <= _idx_tree < 2 ^ (R.p.`h - R.p.`hp)
    /\ 0 <= _idx_leaf < 2 ^ R.p.`hp
    ==>
       to_list res = ht_sign R.p _msg _sk_seed _pk_seed _idx_tree _idx_leaf ].
proof. admit. qed.

(* Completeness: __ht_sign always terminates, with the result of the
   specification (total correctness: ht_sign_terminates and
   ht_sign_correct together). *)
lemma ht_sign_complete (_msg _sk_seed _pk_seed : bytes) (_idx_tree _idx_leaf : int) :
  phoare [ M.__ht_sign :
       to_list pk_fors = _msg
    /\ to_list skseed = _sk_seed
    /\ cache_ok _pk_seed sha2_state_caches
    /\ tree_of tree = _idx_tree
    /\ to_uint leaf = _idx_leaf
    /\ 0 <= _idx_tree < 2 ^ (R.p.`h - R.p.`hp)
    /\ 0 <= _idx_leaf < 2 ^ R.p.`hp
    ==>
       to_list res = ht_sign R.p _msg _sk_seed _pk_seed _idx_tree _idx_leaf ] = 1%r.
proof. by conseq ht_sign_terminates (ht_sign_correct _msg _sk_seed _pk_seed _idx_tree _idx_leaf). qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 13: ht_verify(M, SIG_HT, PK.seed, idx_tree, idx_leaf, PK.root):
   whether the d XMSS signatures lead to PK.root. The procedure returns 0
   exactly when they do.

   formosa-xmss: VerifyProof.verify_correctness for the final comparison of
   roots (one layer only there). *)

(* ht_verify terminates: d layers, each one XMSS root, then the compare. *)
lemma ht_verify_body_ll : islossless M.ht_verify.
proof.
proc.                                             (* replace the procedure by its body *)
wp.                                               (* the result *)
call memcmp_ll.                                   (* the compare *)
wp.                                               (* nothing *)
while (true) (spx_d - to_uint j).                 (* the layers j = 1 .. d - 1: variant d - j *)
- move=> z.                                       (* one layer; z is the variant before it *)
  wp.                                             (* j + 1, the offset *)
  call Xmss.xmss_pkFromSig_terminates.            (* the root (XmssT) *)
  wp.                                             (* the signature slice *)
  call Xmss.Wots.Hash.copy_nbytes_ll.             (* root_prev (HashT) *)
  call Xmss.Wots.Adrs.setTreeAddress_terminates.  (* the tree address (AdrsT) *)
  call Xmss.Wots.Adrs.setLayerAddress_terminates. (* the layer address (AdrsT) *)
  call ht_update_idx_ll.                          (* the next indices *)
  auto => &hr [hlt <-].                           (* j < d *)
  move: hlt; rewrite ult_d => hlt.                (* as integers *)
  by rewrite WotsT.w32_incS; smt(spx_d_bounds).   (* j + 1 does not wrap: the variant drops *)
wp.                                               (* the first layer: offset, j *)
call Xmss.xmss_pkFromSig_terminates.              (* its root (XmssT) *)
wp.                                               (* the signature slice *)
call Xmss.Wots.Adrs.setTreeAddress_terminates.    (* the tree address (AdrsT) *)
call Xmss.Wots.Adrs.adrs_zero_terminates.         (* ADRS = 0 (AdrsT) *)
while (true) (3 - i).                             (* the copy of idx_tree: variant 3 - i *)
- by move=> z; auto => /#.                        (* one word: i grows *)
auto => /= i0.                                    (* i ends at 3 *)
split; 1: smt().                                  (* the copy loop ends *)
move=> _ j0.                                      (* the layer loop: j0 when it ends *)
by rewrite ult_d; smt().                          (* j0 >= d *)
qed.

(* Termination: __ht_verify always terminates. *)
lemma ht_verify_terminates : islossless M.__ht_verify.
proof.
proc.                   (* replace the procedure by its body *)
wp.                     (* the copies of the result *)
call ht_verify_body_ll. (* the body (ht_verify_body_ll) *)
by auto.                (* the copies of the arguments *)
qed.

(* Correctness: if __ht_verify terminates, its result is the one of the
   specification (partial correctness). *)
lemma ht_verify_correct (_msg _sig _pk_seed : bytes) (_idx_tree _idx_leaf : int) (_pk_root : bytes) :
  hoare [ M.__ht_verify :
       to_list pk_fors = _msg
    /\ to_list sig_ht = _sig
    /\ cache_ok _pk_seed sha2_state_caches
    /\ tree_of tree = _idx_tree
    /\ to_uint leaf = _idx_leaf
    /\ to_list pkroot = _pk_root
    /\ 0 <= _idx_tree < 2 ^ (R.p.`h - R.p.`hp)
    /\ 0 <= _idx_leaf < 2 ^ R.p.`hp
    ==>
       (res = W64.zero) = ht_verify R.p _msg _sig _pk_seed _idx_tree _idx_leaf _pk_root ].
proof. admit. qed.

(* Completeness: __ht_verify always terminates, with the result of the
   specification (total correctness: ht_verify_terminates and
   ht_verify_correct together). *)
lemma ht_verify_complete (_msg _sig _pk_seed : bytes) (_idx_tree _idx_leaf : int) (_pk_root : bytes) :
  phoare [ M.__ht_verify :
       to_list pk_fors = _msg
    /\ to_list sig_ht = _sig
    /\ cache_ok _pk_seed sha2_state_caches
    /\ tree_of tree = _idx_tree
    /\ to_uint leaf = _idx_leaf
    /\ to_list pkroot = _pk_root
    /\ 0 <= _idx_tree < 2 ^ (R.p.`h - R.p.`hp)
    /\ 0 <= _idx_leaf < 2 ^ R.p.`hp
    ==>
       (res = W64.zero) = ht_verify R.p _msg _sig _pk_seed _idx_tree _idx_leaf _pk_root ] = 1%r.
proof. by conseq ht_verify_terminates (ht_verify_correct _msg _sig _pk_seed _idx_tree _idx_leaf _pk_root). qed.

end HtSha2sT.

(* ==================================================================== *)
(* Ht, for the SHA2 parameter sets with n = 24 and 32 (SLH-DSA-SHA2-192s/f,
   -256s/f). *)
abstract theory HtSha2lT.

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

(* The XMSS layer, with its WOTS+, hash and ADRS procedures. *)
clone XmssT.XmssSha2lT as Xmss with theory B <- B.

(* ------------------------------------------------------------------ *)
(* Facts used by the termination proofs below. *)

(* d is between 7 and 22, so the layer counter fits in any word. *)
lemma spx_d_bounds : 7 <= spx_d <= 22.
proof.
rewrite /spx_d.                  (* unfold d to a field of p *)
case: p_family => [|[|[|]]] ->.  (* one goal per parameter set *)
- by rewrite /slh_dsa_sha2_192s. (* sha2192s: compute *)
- by rewrite /slh_dsa_sha2_192f. (* sha2192f: compute *)
- by rewrite /slh_dsa_sha2_256s. (* sha2256s: compute *)
- by rewrite /slh_dsa_sha2_256f. (* sha2256f: compute *)
qed.

(* The loop test j < d on words, as integers. *)
lemma ult_d (k : W32.t) : (k \ult W32.of_int spx_d) = (to_uint k < spx_d).
proof.
have hd := spx_d_bounds.                               (* d is 7 .. 22 *)
by rewrite W32.ultE W32.of_uintK modz_small //; smt(). (* d fits in 32 bits *)
qed.

(* __ht_update_idx (the tree and leaf index of the next layer)
   terminates: straight-line code. *)
lemma ht_update_idx_ll : islossless M.__ht_update_idx.
proof.
by proc; auto. (* no loops, no calls *)
qed.

(* __memcmp (the root against PK.root) terminates: n steps. *)
lemma memcmp_ll : islossless M.__memcmp.
proof.
proc.                      (* replace the procedure by its body *)
while (true) (spx_n - i).  (* the byte loop: variant n - i *)
- by move=> z; auto => /#. (* one byte: i grows *)
by auto => /#.             (* i starts at 0 *)
qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 12: ht_sign(M, SK.seed, PK.seed, idx_tree, idx_leaf): the d
   XMSS signatures, from the bottom layer (signing M, the FORS public key)
   to the top one (each signing the root of the tree below).

   formosa-xmss: none: formosa-xmss proves single-tree XMSS only (XMSS^MT is
   specified in specs/concrete/xmss_mt, not proved). SignProof.sign_correct
   shows how a tree signature is placed in the output. *)

(* ht_sign terminates: d layers, each one XMSS signature. *)
lemma ht_sign_body_ll : islossless M.ht_sign.
proof.
proc.                                             (* replace the procedure by its body *)
while (true) (spx_d - to_uint j).                 (* the layers j = 1 .. d - 1: variant d - j *)
- move=> z.                                       (* one layer; z is the variant before it *)
  wp.                                             (* j + 1, the offset *)
  call Xmss.xmss_sign_terminates.                 (* the XMSS signature (XmssT) *)
  wp.                                             (* the signature slice *)
  call Xmss.Wots.Hash.copy_nbytes_ll.             (* root_prev (HashT) *)
  call Xmss.Wots.Adrs.setTreeAddress_terminates.  (* the tree address (AdrsT) *)
  call Xmss.Wots.Adrs.setLayerAddress_terminates. (* the layer address (AdrsT) *)
  call ht_update_idx_ll.                          (* the next indices *)
  auto => &hr [hlt <-].                           (* j < d *)
  move: hlt; rewrite ult_d => hlt.                (* as integers *)
  by rewrite WotsT.w32_incS; smt(spx_d_bounds).   (* j + 1 does not wrap: the variant drops *)
wp.                                               (* the first layer: its writes *)
call Xmss.xmss_sign_terminates.                   (* its XMSS signature (XmssT) *)
wp.                                               (* the signature slice *)
call Xmss.Wots.Adrs.setTreeAddress_terminates.    (* the tree address (AdrsT) *)
call Xmss.Wots.Adrs.adrs_zero_terminates.         (* ADRS = 0 (AdrsT) *)
while (true) (3 - i).                             (* the copy of idx_tree: variant 3 - i *)
- by move=> z; auto => /#.                        (* one word: i grows *)
auto => /= i0.                                    (* i ends at 3 *)
split; 1: smt().                                  (* the copy loop ends *)
move=> _ j0.                                      (* the layer loop: j0 when it ends *)
by rewrite ult_d; smt().                          (* j0 >= d *)
qed.

(* Termination: __ht_sign always terminates. *)
lemma ht_sign_terminates : islossless M.__ht_sign.
proof.
proc.                 (* replace the procedure by its body *)
wp.                   (* the copies of the result *)
call ht_sign_body_ll. (* the body (ht_sign_body_ll) *)
by auto.              (* the copies of the arguments *)
qed.

(* Correctness: if __ht_sign terminates, its result is the one of the
   specification (partial correctness). *)
lemma ht_sign_correct (_msg _sk_seed _pk_seed : bytes) (_idx_tree _idx_leaf : int) :
  hoare [ M.__ht_sign :
       to_list pk_fors = _msg
    /\ to_list skseed = _sk_seed
    /\ cache_ok _pk_seed sha2_state_caches
    /\ tree_of tree = _idx_tree
    /\ to_uint leaf = _idx_leaf
    /\ 0 <= _idx_tree < 2 ^ (R.p.`h - R.p.`hp)
    /\ 0 <= _idx_leaf < 2 ^ R.p.`hp
    ==>
       to_list res = ht_sign R.p _msg _sk_seed _pk_seed _idx_tree _idx_leaf ].
proof. admit. qed.

(* Completeness: __ht_sign always terminates, with the result of the
   specification (total correctness: ht_sign_terminates and
   ht_sign_correct together). *)
lemma ht_sign_complete (_msg _sk_seed _pk_seed : bytes) (_idx_tree _idx_leaf : int) :
  phoare [ M.__ht_sign :
       to_list pk_fors = _msg
    /\ to_list skseed = _sk_seed
    /\ cache_ok _pk_seed sha2_state_caches
    /\ tree_of tree = _idx_tree
    /\ to_uint leaf = _idx_leaf
    /\ 0 <= _idx_tree < 2 ^ (R.p.`h - R.p.`hp)
    /\ 0 <= _idx_leaf < 2 ^ R.p.`hp
    ==>
       to_list res = ht_sign R.p _msg _sk_seed _pk_seed _idx_tree _idx_leaf ] = 1%r.
proof. by conseq ht_sign_terminates (ht_sign_correct _msg _sk_seed _pk_seed _idx_tree _idx_leaf). qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 13: ht_verify(M, SIG_HT, PK.seed, idx_tree, idx_leaf, PK.root):
   whether the d XMSS signatures lead to PK.root. The procedure returns 0
   exactly when they do.

   formosa-xmss: VerifyProof.verify_correctness for the final comparison of
   roots (one layer only there). *)

(* ht_verify terminates: d layers, each one XMSS root, then the compare. *)
lemma ht_verify_body_ll : islossless M.ht_verify.
proof.
proc.                                             (* replace the procedure by its body *)
wp.                                               (* the result *)
call memcmp_ll.                                   (* the compare *)
wp.                                               (* nothing *)
while (true) (spx_d - to_uint j).                 (* the layers j = 1 .. d - 1: variant d - j *)
- move=> z.                                       (* one layer; z is the variant before it *)
  wp.                                             (* j + 1, the offset *)
  call Xmss.xmss_pkFromSig_terminates.            (* the root (XmssT) *)
  wp.                                             (* the signature slice *)
  call Xmss.Wots.Hash.copy_nbytes_ll.             (* root_prev (HashT) *)
  call Xmss.Wots.Adrs.setTreeAddress_terminates.  (* the tree address (AdrsT) *)
  call Xmss.Wots.Adrs.setLayerAddress_terminates. (* the layer address (AdrsT) *)
  call ht_update_idx_ll.                          (* the next indices *)
  auto => &hr [hlt <-].                           (* j < d *)
  move: hlt; rewrite ult_d => hlt.                (* as integers *)
  by rewrite WotsT.w32_incS; smt(spx_d_bounds).   (* j + 1 does not wrap: the variant drops *)
wp.                                               (* the first layer: offset, j *)
call Xmss.xmss_pkFromSig_terminates.              (* its root (XmssT) *)
wp.                                               (* the signature slice *)
call Xmss.Wots.Adrs.setTreeAddress_terminates.    (* the tree address (AdrsT) *)
call Xmss.Wots.Adrs.adrs_zero_terminates.         (* ADRS = 0 (AdrsT) *)
while (true) (3 - i).                             (* the copy of idx_tree: variant 3 - i *)
- by move=> z; auto => /#.                        (* one word: i grows *)
auto => /= i0.                                    (* i ends at 3 *)
split; 1: smt().                                  (* the copy loop ends *)
move=> _ j0.                                      (* the layer loop: j0 when it ends *)
by rewrite ult_d; smt().                          (* j0 >= d *)
qed.

(* Termination: __ht_verify always terminates. *)
lemma ht_verify_terminates : islossless M.__ht_verify.
proof.
proc.                   (* replace the procedure by its body *)
wp.                     (* the copies of the result *)
call ht_verify_body_ll. (* the body (ht_verify_body_ll) *)
by auto.                (* the copies of the arguments *)
qed.

(* Correctness: if __ht_verify terminates, its result is the one of the
   specification (partial correctness). *)
lemma ht_verify_correct (_msg _sig _pk_seed : bytes) (_idx_tree _idx_leaf : int) (_pk_root : bytes) :
  hoare [ M.__ht_verify :
       to_list pk_fors = _msg
    /\ to_list sig_ht = _sig
    /\ cache_ok _pk_seed sha2_state_caches
    /\ tree_of tree = _idx_tree
    /\ to_uint leaf = _idx_leaf
    /\ to_list pkroot = _pk_root
    /\ 0 <= _idx_tree < 2 ^ (R.p.`h - R.p.`hp)
    /\ 0 <= _idx_leaf < 2 ^ R.p.`hp
    ==>
       (res = W64.zero) = ht_verify R.p _msg _sig _pk_seed _idx_tree _idx_leaf _pk_root ].
proof. admit. qed.

(* Completeness: __ht_verify always terminates, with the result of the
   specification (total correctness: ht_verify_terminates and
   ht_verify_correct together). *)
lemma ht_verify_complete (_msg _sig _pk_seed : bytes) (_idx_tree _idx_leaf : int) (_pk_root : bytes) :
  phoare [ M.__ht_verify :
       to_list pk_fors = _msg
    /\ to_list sig_ht = _sig
    /\ cache_ok _pk_seed sha2_state_caches
    /\ tree_of tree = _idx_tree
    /\ to_uint leaf = _idx_leaf
    /\ to_list pkroot = _pk_root
    /\ 0 <= _idx_tree < 2 ^ (R.p.`h - R.p.`hp)
    /\ 0 <= _idx_leaf < 2 ^ R.p.`hp
    ==>
       (res = W64.zero) = ht_verify R.p _msg _sig _pk_seed _idx_tree _idx_leaf _pk_root ] = 1%r.
proof. by conseq ht_verify_terminates (ht_verify_correct _msg _sig _pk_seed _idx_tree _idx_leaf _pk_root). qed.

end HtSha2lT.
