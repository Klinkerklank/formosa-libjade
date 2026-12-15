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
require import SlhdsaRepr SlhdsaSupport.
require BaseShakeT BaseSha2sT BaseSha2lT AdrsT XmssT MiscT.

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

(* The ADRS, XMSS and helper procedures of this same model M (AdrsT, XmssT,
   MiscT). *)
clone AdrsT.AdrsShakeT as Adrs with theory B <- B.
clone XmssT.XmssShakeT as Xmss with theory B <- B.
clone MiscT.MiscShakeT as Misc with theory B <- B.

(* ------------------------------------------------------------------ *)
(* One layer up in the hypertree (Algorithms 12 and 13, in the loop over
   the layers): idx_leaf <- idx_tree mod 2^h' and idx_tree <- idx_tree >> h'.
   No specification function of its own. *)

(* (SHAKE) Termination: __ht_update_idx always terminates. *)
lemma ht_update_idx_terminates : islossless M.__ht_update_idx.
proof.
  proc.    (* replace M.__ht_update_idx by its body *)
  by auto. (* only simple statements remain *)
qed.

(* (SHAKE) Correctness: if __ht_update_idx terminates, its results are the
   low h' bits of the tree index and the tree index shifted right by h'
   (partial correctness). *)
lemma ht_update_idx_correct (_idx_tree : int) :
  hoare [ M.__ht_update_idx :
       tree_of idx_tree = _idx_tree
    ==>
       to_uint res.`1 = _idx_tree %% 2 ^ R.p.`hp
    /\ tree_of res.`2 = _idx_tree %/ 2 ^ R.p.`hp ].
proof. admit. qed.

(* (SHAKE) Completeness: __ht_update_idx always terminates, with those
   results (total correctness: ht_update_idx_terminates and
   ht_update_idx_correct together). *)
lemma ht_update_idx_complete (_idx_tree : int) :
  phoare [ M.__ht_update_idx :
       tree_of idx_tree = _idx_tree
    ==>
       to_uint res.`1 = _idx_tree %% 2 ^ R.p.`hp
    /\ tree_of res.`2 = _idx_tree %/ 2 ^ R.p.`hp ] = 1%r.
proof.
  by conseq ht_update_idx_terminates (ht_update_idx_correct _idx_tree).
qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 12: ht_sign(M, SK.seed, PK.seed, idx_tree, idx_leaf): the d
   XMSS signatures, from the bottom layer (signing M, the FORS public key)
   to the top one (each signing the root of the tree below).

   formosa-xmss: none: formosa-xmss proves single-tree XMSS only (XMSS^MT is
   specified in specs/concrete/xmss_mt, not proved). SignProof.sign_correct
   shows how a tree signature is placed in the output. *)

(* (SHAKE) Termination: ht_sign always terminates. *)
lemma ht_sign_inner_terminates : islossless M.ht_sign.
proof.
  proc. (* replace M.ht_sign by its body *)

  while (true) (to_uint (W32.of_int spx_d) - to_uint j). (* loop over all layers of the hypertree *)

  (* while: code in the layer loop *)
  - move=> z.
    conseq (: _ ==> _ : >= 1%r). (* bound >= 1, so seq needs no "the facts fail with probability 0" goal *)
    seq 8 : (j \ult W32.of_int spx_d /\ to_uint (W32.of_int spx_d) - to_uint j = z) 1%r 1%r 0%r 0%r => //. (* split off the XMSS pk check *)

    (* the XMSS sig computation terminates and keeps the facts about j *)
    - conseq (: _ ==> _ : = 1%r).               (* back to = 1, so the _terminates lemmas apply *)
      wp. call Xmss.xmss_sign_terminates. auto. (* XMSS: xmss_sign always terminates *)
      call Misc.copy_nbytes_terminates.         (* MISC: copy_nbytes always terminates *)
      call Adrs.adrs_set_tree_addr_terminates.  (* ADRS: adrs_set_tree_addr always terminates *)
      call Adrs.adrs_set_layer_addr_terminates. (* ADRS: adrs_set_layer_addr always terminates *)
      by call ht_update_idx_terminates.         (* HT: ht_update_idx always terminates *)

    (* the XMSS pk check terminates and shrinks the variant *)
    - conseq (: _ ==> _ : = 1%r). (* back to = 1, so the _terminates lemmas apply *)

      if. (* check whether the current XMSS pk must be computed *)

      (* if: the XMSS pk must be computed *)
      - wp. call Xmss.xmss_pkFromSig_terminates. auto.   (* XMSS: xmss_pkFromSig always terminates *)
        move=> &hr [[h <-] _]. exact (ult_incr32 _ _ h). (* the layer index grows by one, so the variant shrinks *)

      (* if: the XMSS pk need not be computed *)
      - auto.                                            (* only the counter updates remain *)
        move=> &hr [[h <-] _]. exact (ult_incr32 _ _ h). (* the layer index grows by one, so the variant shrinks *)

  (* while: code before the layer loop *)
  - wp. call Xmss.xmss_pkFromSig_terminates.     (* XMSS: xmss_pkFromSig always terminates *)
    wp. call Xmss.xmss_sign_terminates.          (* XMSS: xmss_sign always terminates *)
    wp. call Adrs.adrs_set_tree_addr_terminates. (* ADRS: adrs_set_tree_addr always terminates *)
    call Adrs.adrs_init_terminates.              (* ADRS: adrs_init always terminates *)
    unroll for 8. auto.                          (* write out the three word copies of idx_tree *)
    move=> _ _ j0. exact ult_stop32.             (* the layer loop stops once its variant is <= 0 *)
qed.

(* (SHAKE) Termination: __ht_sign always terminates. *)
lemma ht_sign_terminates : islossless M.__ht_sign.
proof.
  proc.                                       (* replace M.__ht_sign by its body *)
  wp. call ht_sign_inner_terminates. by auto. (* HT: ht_sign always terminates *)
qed.

(* (SHAKE) Correctness: if __ht_sign terminates, its result is the one of the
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

(* (SHAKE) Completeness: __ht_sign always terminates, with the result of the
   specification (total correctness: ht_sign_terminates and ht_sign_correct
   together). *)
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
proof.
  by conseq ht_sign_terminates (ht_sign_correct _msg _sk_seed _pk_seed _idx_tree _idx_leaf).
qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 13: ht_verify(M, SIG_HT, PK.seed, idx_tree, idx_leaf, PK.root):
   whether the d XMSS signatures lead to PK.root. The procedure returns 0
   exactly when they do.

   formosa-xmss: VerifyProof.verify_correctness for the final comparison of
   roots (one layer only there). *)

(* (SHAKE) Termination: ht_verify always terminates. *)
lemma ht_verify_inner_terminates : islossless M.ht_verify.
proof.
  proc.                                (* replace M.ht_verify by its body *)
  wp. call Misc.memcmp_terminates. wp. (* MISC: memcmp always terminates *)

  while (true) (to_uint (W32.of_int spx_d) - to_uint j). (* loop over all layers of the hypertree *)

  (* while: code in the layer loop *)
  - auto. call Xmss.xmss_pkFromSig_terminates.         (* XMSS: xmss_pkFromSig always terminates *)
    wp. call Misc.copy_nbytes_terminates.              (* MISC: copy_nbytes always terminates *)
    call Adrs.adrs_set_tree_addr_terminates.           (* ADRS: adrs_set_tree_addr always terminates *)
    call Adrs.adrs_set_layer_addr_terminates.          (* ADRS: adrs_set_layer_addr always terminates *)
    call ht_update_idx_terminates.                     (* HT: ht_update_idx always terminates *)
    skip. move=> &hr [h <-]. exact (ult_incr32 _ _ h). (* the layer index grows by one, so the variant shrinks *)

  (* while: code before the layer loop *)
  - wp. call Xmss.xmss_pkFromSig_terminates. wp. (* XMSS: xmss_pkFromSig always terminates *)
    call Adrs.adrs_set_tree_addr_terminates.     (* ADRS: adrs_set_tree_addr always terminates *)
    call Adrs.adrs_init_terminates.              (* ADRS: adrs_init always terminates *)
    unroll for 8. auto.                          (* write out the three word copies of idx_tree *)
    move=> _ _ j0. exact ult_stop32.             (* the layer loop stops once its variant is <= 0 *)
qed.

(* (SHAKE) Termination: __ht_verify always terminates. *)
lemma ht_verify_terminates : islossless M.__ht_verify.
proof.
  proc.                                         (* replace M.__ht_verify by its body *)
  wp. call ht_verify_inner_terminates. by auto. (* HT: ht_verify always terminates *)
qed.

(* (SHAKE) Correctness: if __ht_verify terminates, its result is the one of
   the specification (partial correctness). *)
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

(* (SHAKE) Completeness: __ht_verify always terminates, with the result of
   the specification (total correctness: ht_verify_terminates and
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
proof.
  by conseq ht_verify_terminates (ht_verify_correct _msg _sig _pk_seed _idx_tree _idx_leaf _pk_root).
qed.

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

(* The ADRS, XMSS and helper procedures of this same model M (AdrsT, XmssT,
   MiscT). *)
clone AdrsT.AdrsSha2sT as Adrs with theory B <- B.
clone XmssT.XmssSha2sT as Xmss with theory B <- B.
clone MiscT.MiscSha2sT as Misc with theory B <- B.

(* ------------------------------------------------------------------ *)
(* One layer up in the hypertree (Algorithms 12 and 13, in the loop over
   the layers): idx_leaf <- idx_tree mod 2^h' and idx_tree <- idx_tree >> h'.
   No specification function of its own. *)

(* (SHA2-128) Termination: __ht_update_idx always terminates. *)
lemma ht_update_idx_terminates : islossless M.__ht_update_idx.
proof.
  proc.    (* replace M.__ht_update_idx by its body *)
  by auto. (* only simple statements remain *)
qed.

(* (SHA2-128) Correctness: if __ht_update_idx terminates, its results are the
   low h' bits of the tree index and the tree index shifted right by h'
   (partial correctness). *)
lemma ht_update_idx_correct (_idx_tree : int) :
  hoare [ M.__ht_update_idx :
       tree_of idx_tree = _idx_tree
    ==>
       to_uint res.`1 = _idx_tree %% 2 ^ R.p.`hp
    /\ tree_of res.`2 = _idx_tree %/ 2 ^ R.p.`hp ].
proof. admit. qed.

(* (SHA2-128) Completeness: __ht_update_idx always terminates, with those
   results (total correctness: ht_update_idx_terminates and
   ht_update_idx_correct together). *)
lemma ht_update_idx_complete (_idx_tree : int) :
  phoare [ M.__ht_update_idx :
       tree_of idx_tree = _idx_tree
    ==>
       to_uint res.`1 = _idx_tree %% 2 ^ R.p.`hp
    /\ tree_of res.`2 = _idx_tree %/ 2 ^ R.p.`hp ] = 1%r.
proof.
  by conseq ht_update_idx_terminates (ht_update_idx_correct _idx_tree).
qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 12: ht_sign(M, SK.seed, PK.seed, idx_tree, idx_leaf): the d
   XMSS signatures, from the bottom layer (signing M, the FORS public key)
   to the top one (each signing the root of the tree below).

   formosa-xmss: none: formosa-xmss proves single-tree XMSS only (XMSS^MT is
   specified in specs/concrete/xmss_mt, not proved). SignProof.sign_correct
   shows how a tree signature is placed in the output. *)

(* (SHA2-128) Termination: ht_sign always terminates. *)
lemma ht_sign_inner_terminates : islossless M.ht_sign.
proof.
  proc. (* replace M.ht_sign by its body *)

  while (true) (to_uint (W32.of_int spx_d) - to_uint j). (* loop over all layers of the hypertree *)

  (* while: code in the layer loop *)
  - move=> z.
    wp. call Xmss.xmss_sign_terminates.                (* XMSS: xmss_sign (signature and root) always terminates *)
    wp. call Misc.copy_nbytes_terminates.              (* MISC: copy_nbytes always terminates *)
    call Adrs.adrs_set_tree_addr_terminates.           (* ADRS: adrs_set_tree_addr always terminates *)
    call Adrs.adrs_set_layer_addr_terminates.          (* ADRS: adrs_set_layer_addr always terminates *)
    call ht_update_idx_terminates.                     (* HT: ht_update_idx always terminates *)
    skip. move=> &hr [h <-]. exact (ult_incr32 _ _ h). (* the layer index grows by one, so the variant shrinks *)

  (* while: code before the layer loop *)
  - wp. call Xmss.xmss_sign_terminates. wp.  (* XMSS: xmss_sign (signature and root) always terminates *)
    call Adrs.adrs_set_tree_addr_terminates. (* ADRS: adrs_set_tree_addr always terminates *)
    call Adrs.adrs_init_terminates.          (* ADRS: adrs_init always terminates *)
    unroll for 8. auto.                      (* write out the three word copies of idx_tree *)
    move=> _ _ j0. exact ult_stop32.         (* the layer loop stops once its variant is <= 0 *)
qed.

(* (SHA2-128) Termination: __ht_sign always terminates. *)
lemma ht_sign_terminates : islossless M.__ht_sign.
proof.
  proc.                                       (* replace M.__ht_sign by its body *)
  wp. call ht_sign_inner_terminates. by auto. (* HT: ht_sign always terminates *)
qed.

(* (SHA2-128) Correctness: if __ht_sign terminates, its result is the one of
   the specification (partial correctness). *)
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

(* (SHA2-128) Completeness: __ht_sign always terminates, with the result of
   the specification (total correctness: ht_sign_terminates and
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
proof.
  by conseq ht_sign_terminates (ht_sign_correct _msg _sk_seed _pk_seed _idx_tree _idx_leaf).
qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 13: ht_verify(M, SIG_HT, PK.seed, idx_tree, idx_leaf, PK.root):
   whether the d XMSS signatures lead to PK.root. The procedure returns 0
   exactly when they do.

   formosa-xmss: VerifyProof.verify_correctness for the final comparison of
   roots (one layer only there). *)

(* (SHA2-128) Termination: ht_verify always terminates. *)
lemma ht_verify_inner_terminates : islossless M.ht_verify.
proof.
  proc.                                (* replace M.ht_verify by its body *)
  wp. call Misc.memcmp_terminates. wp. (* MISC: memcmp always terminates *)

  while (true) (to_uint (W32.of_int spx_d) - to_uint j). (* loop over all layers of the hypertree *)

  (* while: code in the layer loop *)
  - auto. call Xmss.xmss_pkFromSig_terminates.         (* XMSS: xmss_pkFromSig always terminates *)
    wp. call Misc.copy_nbytes_terminates.              (* MISC: copy_nbytes always terminates *)
    call Adrs.adrs_set_tree_addr_terminates.           (* ADRS: adrs_set_tree_addr always terminates *)
    call Adrs.adrs_set_layer_addr_terminates.          (* ADRS: adrs_set_layer_addr always terminates *)
    call ht_update_idx_terminates.                     (* HT: ht_update_idx always terminates *)
    skip. move=> &hr [h <-]. exact (ult_incr32 _ _ h). (* the layer index grows by one, so the variant shrinks *)

  (* while: code before the layer loop *)
  - wp. call Xmss.xmss_pkFromSig_terminates. wp. (* XMSS: xmss_pkFromSig always terminates *)
    call Adrs.adrs_set_tree_addr_terminates.     (* ADRS: adrs_set_tree_addr always terminates *)
    call Adrs.adrs_init_terminates.              (* ADRS: adrs_init always terminates *)
    unroll for 8. auto.                          (* write out the three word copies of idx_tree *)
    move=> _ _ j0. exact ult_stop32.             (* the layer loop stops once its variant is <= 0 *)
qed.

(* (SHA2-128) Termination: __ht_verify always terminates. *)
lemma ht_verify_terminates : islossless M.__ht_verify.
proof.
  proc.                                         (* replace M.__ht_verify by its body *)
  wp. call ht_verify_inner_terminates. by auto. (* HT: ht_verify always terminates *)
qed.

(* (SHA2-128) Correctness: if __ht_verify terminates, its result is the one
   of the specification (partial correctness). *)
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

(* (SHA2-128) Completeness: __ht_verify always terminates, with the result of
   the specification (total correctness: ht_verify_terminates and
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
proof.
  by conseq ht_verify_terminates (ht_verify_correct _msg _sig _pk_seed _idx_tree _idx_leaf _pk_root).
qed.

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

(* The ADRS, XMSS and helper procedures of this same model M (AdrsT, XmssT,
   MiscT). *)
clone AdrsT.AdrsSha2lT as Adrs with theory B <- B.
clone XmssT.XmssSha2lT as Xmss with theory B <- B.
clone MiscT.MiscSha2lT as Misc with theory B <- B.

(* ------------------------------------------------------------------ *)
(* One layer up in the hypertree (Algorithms 12 and 13, in the loop over
   the layers): idx_leaf <- idx_tree mod 2^h' and idx_tree <- idx_tree >> h'.
   No specification function of its own. *)

(* (SHA2-192/256) Termination: __ht_update_idx always terminates. *)
lemma ht_update_idx_terminates : islossless M.__ht_update_idx.
proof.
  proc.    (* replace M.__ht_update_idx by its body *)
  by auto. (* only simple statements remain *)
qed.

(* (SHA2-192/256) Correctness: if __ht_update_idx terminates, its results are the
   low h' bits of the tree index and the tree index shifted right by h'
   (partial correctness). *)
lemma ht_update_idx_correct (_idx_tree : int) :
  hoare [ M.__ht_update_idx :
       tree_of idx_tree = _idx_tree
    ==>
       to_uint res.`1 = _idx_tree %% 2 ^ R.p.`hp
    /\ tree_of res.`2 = _idx_tree %/ 2 ^ R.p.`hp ].
proof. admit. qed.

(* (SHA2-192/256) Completeness: __ht_update_idx always terminates, with those
   results (total correctness: ht_update_idx_terminates and
   ht_update_idx_correct together). *)
lemma ht_update_idx_complete (_idx_tree : int) :
  phoare [ M.__ht_update_idx :
       tree_of idx_tree = _idx_tree
    ==>
       to_uint res.`1 = _idx_tree %% 2 ^ R.p.`hp
    /\ tree_of res.`2 = _idx_tree %/ 2 ^ R.p.`hp ] = 1%r.
proof.
  by conseq ht_update_idx_terminates (ht_update_idx_correct _idx_tree).
qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 12: ht_sign(M, SK.seed, PK.seed, idx_tree, idx_leaf): the d
   XMSS signatures, from the bottom layer (signing M, the FORS public key)
   to the top one (each signing the root of the tree below).

   formosa-xmss: none: formosa-xmss proves single-tree XMSS only (XMSS^MT is
   specified in specs/concrete/xmss_mt, not proved). SignProof.sign_correct
   shows how a tree signature is placed in the output. *)

(* (SHA2-192/256) Termination: ht_sign always terminates. *)
lemma ht_sign_inner_terminates : islossless M.ht_sign.
proof.
  proc. (* replace M.ht_sign by its body *)

  while (true) (to_uint (W32.of_int spx_d) - to_uint j). (* loop over all layers of the hypertree *)

  (* while: code in the layer loop *)
  - move=> z.
    wp. call Xmss.xmss_sign_terminates.                (* XMSS: xmss_sign (signature and root) always terminates *)
    wp. call Misc.copy_nbytes_terminates.              (* MISC: copy_nbytes always terminates *)
    call Adrs.adrs_set_tree_addr_terminates.           (* ADRS: adrs_set_tree_addr always terminates *)
    call Adrs.adrs_set_layer_addr_terminates.          (* ADRS: adrs_set_layer_addr always terminates *)
    call ht_update_idx_terminates.                     (* HT: ht_update_idx always terminates *)
    skip. move=> &hr [h <-]. exact (ult_incr32 _ _ h). (* the layer index grows by one, so the variant shrinks *)

  (* while: code before the layer loop *)
  - wp. call Xmss.xmss_sign_terminates. wp.  (* XMSS: xmss_sign (signature and root) always terminates *)
    call Adrs.adrs_set_tree_addr_terminates. (* ADRS: adrs_set_tree_addr always terminates *)
    call Adrs.adrs_init_terminates.          (* ADRS: adrs_init always terminates *)
    unroll for 8. auto.                      (* write out the three word copies of idx_tree *)
    move=> _ _ j0. exact ult_stop32.         (* the layer loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: __ht_sign always terminates. *)
lemma ht_sign_terminates : islossless M.__ht_sign.
proof.
  proc.                                       (* replace M.__ht_sign by its body *)
  wp. call ht_sign_inner_terminates. by auto. (* HT: ht_sign always terminates *)
qed.

(* (SHA2-192/256) Correctness: if __ht_sign terminates, its result is the one
   of the specification (partial correctness). *)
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

(* (SHA2-192/256) Completeness: __ht_sign always terminates, with the result
   of the specification (total correctness: ht_sign_terminates and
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
proof.
  by conseq ht_sign_terminates (ht_sign_correct _msg _sk_seed _pk_seed _idx_tree _idx_leaf).
qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 13: ht_verify(M, SIG_HT, PK.seed, idx_tree, idx_leaf, PK.root):
   whether the d XMSS signatures lead to PK.root. The procedure returns 0
   exactly when they do.

   formosa-xmss: VerifyProof.verify_correctness for the final comparison of
   roots (one layer only there). *)

(* (SHA2-192/256) Termination: ht_verify always terminates. *)
lemma ht_verify_inner_terminates : islossless M.ht_verify.
proof.
  proc.                                (* replace M.ht_verify by its body *)
  wp. call Misc.memcmp_terminates. wp. (* MISC: memcmp always terminates *)

  while (true) (to_uint (W32.of_int spx_d) - to_uint j). (* loop over all layers of the hypertree *)

  (* while: code in the layer loop *)
  - auto. call Xmss.xmss_pkFromSig_terminates.         (* XMSS: xmss_pkFromSig always terminates *)
    wp. call Misc.copy_nbytes_terminates.              (* MISC: copy_nbytes always terminates *)
    call Adrs.adrs_set_tree_addr_terminates.           (* ADRS: adrs_set_tree_addr always terminates *)
    call Adrs.adrs_set_layer_addr_terminates.          (* ADRS: adrs_set_layer_addr always terminates *)
    call ht_update_idx_terminates.                     (* HT: ht_update_idx always terminates *)
    skip. move=> &hr [h <-]. exact (ult_incr32 _ _ h). (* the layer index grows by one, so the variant shrinks *)

  (* while: code before the layer loop *)
  - wp. call Xmss.xmss_pkFromSig_terminates. wp. (* XMSS: xmss_pkFromSig always terminates *)
    call Adrs.adrs_set_tree_addr_terminates.     (* ADRS: adrs_set_tree_addr always terminates *)
    call Adrs.adrs_init_terminates.              (* ADRS: adrs_init always terminates *)
    unroll for 8. auto.                          (* write out the three word copies of idx_tree *)
    move=> _ _ j0. exact ult_stop32.             (* the layer loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: __ht_verify always terminates. *)
lemma ht_verify_terminates : islossless M.__ht_verify.
proof.
  proc.                                         (* replace M.__ht_verify by its body *)
  wp. call ht_verify_inner_terminates. by auto. (* HT: ht_verify always terminates *)
qed.

(* (SHA2-192/256) Correctness: if __ht_verify terminates, its result is the
   one of the specification (partial correctness). *)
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

(* (SHA2-192/256) Completeness: __ht_verify always terminates, with the
   result of the specification (total correctness: ht_verify_terminates and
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
proof.
  by conseq ht_verify_terminates (ht_verify_correct _msg _sig _pk_seed _idx_tree _idx_leaf _pk_root).
qed.

end HtSha2lT.
