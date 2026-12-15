(* XmssT.ec: the functional correctness of XMSS (FIPS 205 Algorithms 9 to
   11).


   Every specification function f gets three lemmas about the Jasmin
   procedure that implements it:
     f_terminates : the procedure is lossless (it always terminates);
     f_correct    : a hoare judgment: if it terminates, the result is f's;
     f_complete   : a phoare judgment = 1: it terminates with f's result.
   f_complete follows from the other two (conseq f_terminates f_correct).

   The specification is FIPS 205 as FIPS205_XMSS.ec.
   The implementation is src/slhdsa/avx2/sct/common/xmss/xmss_{shake,sha2}.jinc.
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
require BaseShakeT BaseSha2sT BaseSha2lT AdrsT MiscT HashT WotsT.

(* ==================================================================== *)
(* Xmss, for the SHAKE parameter sets (SLH-DSA-SHAKE-128s/f, -192s/f,
   -256s/f). *)
abstract theory XmssShakeT.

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

(* The procedures of the layers below, in this same model M. *)
clone AdrsT.AdrsShakeT as Adrs with theory B <- B.
clone MiscT.MiscShakeT as Misc with theory B <- B.
clone HashT.HashShakeT as Hash with theory B <- B.
clone WotsT.WotsShakeT as Wots with theory B <- B.

(* ------------------------------------------------------------------ *)
(* The procedures below the three XMSS algorithms: the label of a tree
   node in the flat tree (tree_label) and four WOTS+ public keys at once,
   the leaves of the tree (wots_leaves_x4). They are supporting lemmas
   only: no specification function. *)

(* hp is at most 9 (the largest h' of FIPS 205, Table 2), for every
   parameter set of the family. *)
lemma le9_spx_hp : spx_hp <= 9.
proof.
  rewrite /spx_hp.                      (* unfold spx_hp to a field of p *)
  case: p_family => [|[|[|[|[|]]]]] ->. (* one goal per parameter set *)
  - by rewrite /slh_dsa_shake_128s.     (* shake128s: compute *)
  - by rewrite /slh_dsa_shake_128f.     (* shake128f: compute *)
  - by rewrite /slh_dsa_shake_192s.     (* shake192s: compute *)
  - by rewrite /slh_dsa_shake_192f.     (* shake192f: compute *)
  - by rewrite /slh_dsa_shake_256s.     (* shake256s: compute *)
  by rewrite /slh_dsa_shake_256f.       (* shake256f: compute *)
qed.

(* (SHAKE) Termination: __tree_label always terminates. *)
lemma tree_label_terminates : islossless M.__tree_label.
proof.
  proc.    (* replace M.__tree_label by its body *)
  by auto. (* only simple assignments remain *)
qed.

(* (SHAKE) Termination: wots_leaves_x4 always terminates. *)
lemma wots_leaves_x4_inner_terminates : islossless M.wots_leaves_x4.
proof.
  proc.                          (* replace M.wots_leaves_x4 by its body *)
  call Hash.t_len_x4_terminates. (* HASH: t_len_x4 (the four public keys) always terminates *)
  wp.

  while (true) (to_uint (W32.of_int spx_len) - to_uint chain). (* the chain loop: the len chains of the four keys *)

  (* while: code in the chain loop *)
  - move=> z. wp.

    while (true) (4 - l). (* the store loop over the four lanes *)

    (* while: code in the store loop *)
    - move=> z0. wp.

      while (true) (inc - w). (* the word loop over the words of one chain end *)

      (* while: code in the word loop *)
      - move=> z1. auto.
        move=> &hr [_ <-] /=. exact lt_incr. (* w grows by one, so the variant shrinks *)

      (* while: code before the word loop *)
      auto. move=> &hr [_ <-] /= w0. split.
      - exact lt_stop.         (* the word loop stops once its variant is <= 0 *)
      move=> _. exact lt_incr. (* l grows by one, so the variant shrinks *)

    (* while: code before the store loop *)
    wp. call Hash.thash_x4_n_kp_terminates. (* HASH: thash_x4 (the last chain step) always terminates *)

    while (true) (4 - l). (* the tweak loop over the four lanes *)

    (* while: code in the tweak loop *)
    - move=> z0. auto.
      move=> &hr [_ <-] /=. exact lt_incr. (* l grows by one, so the variant shrinks *)

    (* while: code before the tweak loop *)
    wp.

    while (true) (to_uint (W32.of_int (16 - 2)) - to_uint pos). (* the step loop: two chain steps per round, up to w - 2 *)

    (* while: code in the step loop *)
    - move=> z0.
      wp. call Hash.thash_x4_n_kp_terminates. (* HASH: thash_x4 (the second chain step) always terminates *)

      while (true) (4 - l). (* the tweak loop over the four lanes *)

      (* while: code in the tweak loop *)
      - move=> z1. auto.
        move=> &hr [_ <-] /=. exact lt_incr. (* l grows by one, so the variant shrinks *)

      (* while: code before the tweak loop *)
      wp. call Hash.thash_x4_n_kp_terminates. (* HASH: thash_x4 (the first chain step) always terminates *)

      while (true) (4 - l). (* the tweak loop over the four lanes *)

      (* while: code in the tweak loop *)
      - move=> z1. auto.
        move=> &hr [_ <-] /=. exact lt_incr. (* l grows by one, so the variant shrinks *)

      (* while: code before the tweak loop *)
      auto. move=> &hr [h <-] l0. split.
      - exact lt_stop.                        (* the tweak loop stops once its variant is <= 0 *)
      move=> _ l1. split.
      - exact lt_stop.                        (* the tweak loop stops once its variant is <= 0 *)
      move=> _.
      move: h. rewrite W32.ultE /=. move=> h. (* pos < 14 as integers *)
      rewrite W32.to_uintD_small /=.          (* pos + 2 does not wrap around ... *)
      - by smt(W32.to_uint_cmp).              (* ... as pos < 14 *)
      by smt().                               (* pos grows by two, so the variant shrinks *)

    (* while: code before the step loop *)
    wp. call Hash.thash_x4_n_kp_terminates. (* HASH: thash_x4 (the PRF of the four chains) always terminates *)

    while (true) (4 - l). (* the tweak loop over the four lanes *)

    (* while: code in the tweak loop *)
    - move=> z0. auto.
      move=> &hr [_ <-] /=. exact lt_incr. (* l grows by one, so the variant shrinks *)

    (* while: code before the tweak loop *)
    auto. move=> &hr [h <-] l0. split.
    - exact lt_stop.                    (* the tweak loop stops once its variant is <= 0 *)
    move=> _ p0. split.
    - by apply ult_stopc32.             (* the step loop stops once its variant is <= 0 *)
    move=> _ l1. split.
    - exact lt_stop.                    (* the tweak loop stops once its variant is <= 0 *)
    move=> _ l2. split.
    - exact lt_stop.                    (* the store loop stops once its variant is <= 0 *)
    move=> _. exact (ult_incr32 _ _ h). (* chain grows by one, so the variant shrinks *)

  (* while: code before the chain loop *)
  wp.

  while (true) (4 - l). (* the key pair loop over the four lanes *)

  (* while: code in the key pair loop *)
  - move=> z. auto.
    move=> &hr [_ <-] /=. exact lt_incr. (* l grows by one, so the variant shrinks *)

  (* while: code before the key pair loop *)
  wp. call Adrs.adrs_set_type_and_clear_terminates. (* ADRS: set_type_and_clear always terminates *)
  call Adrs.adrs_clone_terminates.                  (* ADRS: adrs_clone always terminates *)
  call Adrs.adrs_set_type_and_clear_terminates.     (* ADRS: set_type_and_clear always terminates *)
  call Adrs.adrs_clone_terminates.                  (* ADRS: adrs_clone always terminates *)
  call Adrs.adrs_set_type_and_clear_terminates.     (* ADRS: set_type_and_clear always terminates *)
  call Adrs.adrs_clone_terminates.                  (* ADRS: adrs_clone always terminates *)

  while (true) (4 - l). (* the seed loop over the four lanes *)

  (* while: code in the seed loop *)
  - move=> z.
    wp. call Misc.copy_nbytes_terminates.      (* MISC: copy_nbytes always terminates *)
    auto. move=> &hr [_ <-] /=. exact lt_incr. (* l grows by one, so the variant shrinks *)

  (* while: code before the seed loop *)
  wp. call Misc.copy_nbytes_terminates. (* MISC: copy_nbytes always terminates *)
  auto. move=> _ _ l0. split.
  - exact lt_stop.                      (* the seed loop stops once its variant is <= 0 *)
  move=> _ l1. split.
  - exact lt_stop.                      (* the key pair loop stops once its variant is <= 0 *)
  move=> _ c0.
  exact ult_stop32.                     (* the chain loop stops once its variant is <= 0 *)
qed.

(* (SHAKE) Termination: __wots_leaves_x4 always terminates. *)
lemma wots_leaves_x4_terminates : islossless M.__wots_leaves_x4.
proof.
  proc.                                     (* replace M.__wots_leaves_x4 by its body *)
  wp. call wots_leaves_x4_inner_terminates. (* XMSS: wots_leaves_x4 always terminates *)
  by auto.                                  (* only simple assignments remain *)
qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 9: xmss_node(SK.seed, i, z, PK.seed, ADRS): the node at height
   z and index i of the XMSS tree, from its 2^z WOTS+ public keys (the
   implementation is iterative, the specification recursive).

   For SHA2 the procedure writes the root after an authentication path, at
   offset h' * n of its (h' + 1) * n-byte output.

   formosa-xmss: TreeHashProof.treehash_correct (~ TreeHash.treehash), with
   gen_leaf_equiv for the leaves: the same iterative computation (RFC 8391
   treehash), except that the leaves are WOTS+ keys compressed with T_len
   instead of an L-tree. *)

(* (SHAKE) Termination: xmss_node always terminates, for z <= h'. *)
lemma xmss_node_inner_terminates : phoare [M.xmss_node : to_uint z <= spx_hp ==> true] = 1%r.
proof.
  proc.                                 (* replace M.xmss_node by its body *)
  call Misc.copy_nbytes_terminates. wp. (* MISC: copy_nbytes always terminates *)

  while (to_uint z <= spx_hp) (to_uint z + 1 - to_uint layer). (* loop over the layers; z <= h', so layer + 1 never wraps *)

  (* while: code in the layer loop *)
  - auto.

    while (true) (to_uint rightmost - to_uint node). (* loop over the nodes of the layer *)

    (* while: code in the node loop *)
    - move=> z0.
      wp.

      if. (* check the layer index *)

      (* if: layer = 0 *)
      - conseq (: _ ==> _ : >= 1%r). (* bound >= 1, so seq needs no "the facts fail with probability 0" goal *)
        seq 6 : (#pre /\ avail_nodes = rightmost - node) 1%r 1%r 0%r 0%r => //. (* split off the parallelisation branch *)

        (* code before the parallelisation branch: terminates and keeps the facts about node *)
        - conseq (: _ ==> _ : = 1%r).                      (* back to = 1, so the _terminates lemmas apply *)
          wp. call Adrs.adrs_set_key_pair_addr_terminates. (* ADRS: set_key_pair_addr always terminates *)
          call Adrs.adrs_set_type_and_clear_terminates.    (* ADRS: set_type_and_clear always terminates *)
          by auto.

        (* parallelisation branch: terminates and shrinks the variant *)
        - conseq (: _ ==> _ : = 1%r). (* back to = 1, so the _terminates lemmas apply *)

          if. (* check whether enough nodes are available for parallelisation *)

          (* if: >= 4 nodes available, so four leaves at once: node grows by 4 *)
          - wp. call wots_leaves_x4_terminates. auto. (* XMSS: wots_leaves_x4 always terminates *)
            move=> &hr [[[[h <-] _] ->] h4]. exact (ult_incr4_32 _ _ h h4).

          (* if: < 4 nodes available, so one leaf: node grows by 1 *)
          - wp. call Wots.wots_pkGen_terminates. auto. (* WOTS: wots_pkGen always terminates *)
            move=> &hr [[[[h <-] _] _] _]. exact (ult_incr32 _ _ h).

      (* if: layer > 0 *)
      - conseq (: _ ==> _ : >= 1%r). (* bound >= 1, so seq needs no "the facts fail with probability 0" goal *)
        seq 15 : (#pre /\ avail_nodes = rightmost - node) 1%r 1%r 0%r 0%r => //. (* split off the parallelisation branch *)

        (* code before the parallelisation branch: terminates and keeps the facts about node *)
        - conseq (: _ ==> _ : = 1%r).                   (* back to = 1, so the _terminates lemmas apply *)
          wp. call tree_label_terminates.               (* XMSS: tree_label always terminates *)
          call Adrs.adrs_set_tree_index_terminates.     (* ADRS: adrs_set_tree_index always terminates *)
          call Adrs.adrs_set_tree_height_terminates.    (* ADRS: adrs_set_tree_height always terminates *)
          call Adrs.adrs_set_type_and_clear_terminates. (* ADRS: set_type_and_clear always terminates *)
          wp. call tree_label_terminates.               (* XMSS: tree_label always terminates *)
          by auto.

        (* parallelisation branch: terminates and shrinks the variant *)
        - conseq (: _ ==> _ : = 1%r). (* back to = 1, so the _terminates lemmas apply *)

          if. (* check whether enough nodes are available for parallelisation *)

          (* if: >= 4 nodes available, so four parents at once: node grows by 4 *)
          - unroll for 8. unroll for 2. wp.       (* write out both loops over the 4 lanes *)
            call Misc.copy_nbytes_terminates. wp. (* MISC: copy_nbytes always terminates *)
            call Misc.copy_nbytes_terminates. wp. (* MISC: copy_nbytes always terminates *)
            call Misc.copy_nbytes_terminates. wp. (* MISC: copy_nbytes always terminates *)
            call Misc.copy_nbytes_terminates. wp. (* MISC: copy_nbytes always terminates *)
            call Hash.thash_x4_2n_terminates.     (* HASH: thash_x4 (the four parents) always terminates *)
            auto. move=> &hr [[[[h <-] _] ->] h4]. exact (ult_incr4_32 _ _ h h4).

          (* if: < 4 nodes available, so one parent: node grows by 1 *)
          - wp. call Hash.H_terminates.             (* HASH: H always terminates *)
            call Misc.copy_nbytes_terminates.       (* MISC: copy_nbytes always terminates *)
            call Misc.copy_nbytes_terminates. auto. (* MISC: copy_nbytes always terminates *)
            move=> &hr [[[[h <-] _] _] _]. exact (ult_incr32 _ _ h).

    (* while: code before the node loop: the node loop stops, and the layer variant shrinks *)
    - auto. move=> &hr [[hz hle] <-] /= node0. split.
      - exact ult_stop32.                  (* the node loop stops once its variant is <= 0 *)
      move=> _. split.
      - exact hz.                          (* z is not written, so z <= h' still holds *)
      apply (ule_incr32 _ _ hle).          (* layer grows by one, so the variant shrinks ... *)
      move: hz le9_spx_hp => /=. by smt(). (* ... as z <= h' <= 9 < 2^32 - 1, so layer + 1 does not wrap *)

  (* while: code before the layer loop *)
  - auto. move=> &hr /= hz. split.
    - exact hz.                        (* z <= h' holds initially *)
    move=> layer0 _. exact ule_stop32. (* the layer loop stops once its variant is <= 0 *)
qed.

(* (SHAKE) Termination: __xmss_node always terminates, for z <= h'. *)
lemma xmss_node_terminates : phoare [M.__xmss_node : to_uint z <= spx_hp ==> true] = 1%r.
proof.
  proc.                                (* replace M.__xmss_node by its body *)
  wp. call xmss_node_inner_terminates. (* XMSS: xmss_node always terminates, for z <= h' *)
  by auto.                             (* z is passed unchanged, so z <= h' still holds *)
qed.

(* (SHAKE) Correctness: if __xmss_node terminates, its result is the one of
   the specification (partial correctness). *)
lemma xmss_node_correct (_sk_seed _pk_seed : bytes) (_i _z : int) (_a : adrs) :
  hoare [ M.__xmss_node :
       to_list skseed = _sk_seed
    /\ to_list pkseed = _pk_seed
    /\ to_uint i = _i
    /\ to_uint z = _z
    /\ adrs_of adrs = _a
    /\ 0 <= _z <= R.p.`hp
    /\ 0 <= _i < 2 ^ (R.p.`hp - _z)
    ==>
       to_list res.`1 = xmss_node R.p _sk_seed _i _z _pk_seed _a ].
proof. admit. qed.

(* (SHAKE) Completeness: __xmss_node always terminates, with the result of
   the specification (total correctness: xmss_node_terminates and
   xmss_node_correct together). *)
lemma xmss_node_complete (_sk_seed _pk_seed : bytes) (_i _z : int) (_a : adrs) :
  phoare [ M.__xmss_node :
       to_list skseed = _sk_seed
    /\ to_list pkseed = _pk_seed
    /\ to_uint i = _i
    /\ to_uint z = _z
    /\ adrs_of adrs = _a
    /\ 0 <= _z <= R.p.`hp
    /\ 0 <= _i < 2 ^ (R.p.`hp - _z)
    ==>
       to_list res.`1 = xmss_node R.p _sk_seed _i _z _pk_seed _a ] = 1%r.
proof.
  by conseq xmss_node_terminates (xmss_node_correct _sk_seed _pk_seed _i _z _a).
qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 10: xmss_sign(M, SK.seed, idx, PK.seed, ADRS): the WOTS+
   signature of M with leaf idx, followed by the authentication path of idx.

   For SHA2 the procedure also returns the root of the tree (xmss_node at i
   = 0, z = h'), which Algorithm 12 then needs no xmss_pkFromSig for.

   formosa-xmss: TreeSigAuthPathProof.treesig_correct (~ TreeSig.treesig)
   and build_auth_path_correct (~ TreeSig.buildAuthPath). *)

(* (SHAKE) Termination: xmss_sign always terminates. *)
lemma xmss_sign_inner_terminates : islossless M.xmss_sign.
proof.
  proc.                                            (* replace M.xmss_sign by its body *)
  wp. call Wots.wots_sign_terminates.              (* WOTS: wots_sign always terminates *)
  wp. call Adrs.adrs_set_key_pair_addr_terminates. (* ADRS: set_key_pair_addr always terminates *)
  call Adrs.adrs_set_type_and_clear_terminates.    (* ADRS: set_type_and_clear always terminates *)
  wp.

  while (true) (to_uint (W32.of_int spx_hp) - to_uint j). (* the authentication path loop: one node per height j < h' *)

  (* while: code in the authentication path loop *)
  - move=> z.
    wp. call xmss_node_terminates.           (* XMSS: xmss_node always terminates, for z <= h' *)
    auto. move=> &hr [h <-]. split.
    - exact (ult_of_int32 _ _ ge0_spx_hp h). (* the height j < h' is at most h' *)
    move=> _. exact (ult_incr32 _ _ h).      (* j grows by one, so the variant shrinks *)

  (* while: code before the authentication path loop *)
  auto. move=> _ _ j0.
  exact ult_stop32. (* the authentication path loop stops once its variant is <= 0 *)
qed.

(* (SHAKE) Termination: __xmss_sign always terminates. *)
lemma xmss_sign_terminates : islossless M.__xmss_sign.
proof.
  proc.                                (* replace M.__xmss_sign by its body *)
  wp. call xmss_sign_inner_terminates. (* XMSS: xmss_sign always terminates *)
  by auto.                             (* only simple assignments remain *)
qed.

(* (SHAKE) Correctness: if __xmss_sign terminates, its result is the one of
   the specification (partial correctness). *)
lemma xmss_sign_correct (_m _sk_seed _pk_seed : bytes) (_idx : int) (_a : adrs) :
  hoare [ M.__xmss_sign :
       to_list m = _m
    /\ to_list skseed = _sk_seed
    /\ to_list pkseed = _pk_seed
    /\ to_uint idx = _idx
    /\ adrs_of adrs = _a
    /\ 0 <= _idx < 2 ^ R.p.`hp
    ==>
       to_list res.`1 = xmss_sign R.p _m _sk_seed _idx _pk_seed _a ].
proof. admit. qed.

(* (SHAKE) Completeness: __xmss_sign always terminates, with the result of
   the specification (total correctness: xmss_sign_terminates and
   xmss_sign_correct together). *)
lemma xmss_sign_complete (_m _sk_seed _pk_seed : bytes) (_idx : int) (_a : adrs) :
  phoare [ M.__xmss_sign :
       to_list m = _m
    /\ to_list skseed = _sk_seed
    /\ to_list pkseed = _pk_seed
    /\ to_uint idx = _idx
    /\ adrs_of adrs = _a
    /\ 0 <= _idx < 2 ^ R.p.`hp
    ==>
       to_list res.`1 = xmss_sign R.p _m _sk_seed _idx _pk_seed _a ] = 1%r.
proof.
  by conseq xmss_sign_terminates (xmss_sign_correct _m _sk_seed _pk_seed _idx _a).
qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 11: xmss_pkFromSig(idx, SIG_XMSS, M, PK.seed, ADRS): the root
   of the XMSS tree, from the WOTS+ public key of the signature and the
   authentication path.

   formosa-xmss: RootFromSigProof.compute_root_equiv (__new_compute_root_ ~
   ComputeRoot.compute_root) for the authentication path loop, and
   Correctness_WOTS.pk_from_sig_correct for the leaf. *)

(* (SHAKE) Termination: xmss_pkfromsig always terminates. *)
lemma xmss_pkFromSig_inner_terminates : islossless M.xmss_pkfromsig.
proof.
  proc.                                 (* replace M.xmss_pkfromsig by its body *)
  call Misc.copy_nbytes_terminates. wp. (* MISC: copy_nbytes always terminates *)

  while (true) (to_uint (W32.of_int spx_hp) - to_uint k). (* the height loop: one hash per height k < h' *)

  (* while: code in the height loop *)
  - move=> z.
    wp. call Misc.copy_nbytes_terminates. (* MISC: copy_nbytes always terminates *)
    wp. call Hash.H_terminates.           (* HASH: H always terminates *)
    conseq (: _ ==> _ : >= 1%r).          (* bound >= 1, so seq needs no "the facts fail with probability 0" goal *)
    seq 5 : (#pre) 1%r 1%r 0%r 0%r => //. (* split off the order check *)

    (* code before the order check: terminates and keeps the facts about k *)
    - conseq (: _ ==> _ : = 1%r).                    (* back to = 1, so the _terminates lemmas apply *)
      wp. call Adrs.adrs_set_tree_height_terminates. (* ADRS: adrs_set_tree_height always terminates *)
      by auto.

    (* order check: terminates and shrinks the variant *)
    - conseq (: _ ==> _ : = 1%r). (* back to = 1, so the _terminates lemmas apply *)

      if. (* check whether the node is a left or a right child *)

      (* if: left child: the node goes first *)
      - call Misc.copy_nbytes_terminates.                      (* MISC: copy_nbytes always terminates *)
        call Misc.copy_nbytes_terminates.                      (* MISC: copy_nbytes always terminates *)
        call Adrs.adrs_set_tree_index_terminates.              (* ADRS: adrs_set_tree_index always terminates *)
        wp. call Adrs.adrs_get_tree_index_terminates.          (* ADRS: adrs_get_tree_index always terminates *)
        auto. move=> &hr [[h <-] _]. exact (ult_incr32 _ _ h). (* k grows by one, so the variant shrinks *)

      (* if: right child: the authentication node goes first *)
      - call Misc.copy_nbytes_terminates.                      (* MISC: copy_nbytes always terminates *)
        call Misc.copy_nbytes_terminates.                      (* MISC: copy_nbytes always terminates *)
        call Adrs.adrs_set_tree_index_terminates.              (* ADRS: adrs_set_tree_index always terminates *)
        wp. call Adrs.adrs_get_tree_index_terminates.          (* ADRS: adrs_get_tree_index always terminates *)
        auto. move=> &hr [[h <-] _]. exact (ult_incr32 _ _ h). (* k grows by one, so the variant shrinks *)

  (* while: code before the height loop *)
  wp. call Adrs.adrs_set_tree_index_terminates.    (* ADRS: adrs_set_tree_index always terminates *)
  call Adrs.adrs_set_type_and_clear_terminates.    (* ADRS: set_type_and_clear always terminates *)
  wp. call Wots.wots_pkFromSig_terminates.         (* WOTS: wots_pkFromSig always terminates *)
  wp. call Adrs.adrs_set_key_pair_addr_terminates. (* ADRS: set_key_pair_addr always terminates *)
  call Adrs.adrs_set_type_and_clear_terminates.    (* ADRS: set_type_and_clear always terminates *)
  auto. move=> _ _ k0.
  exact ult_stop32.                                (* the height loop stops once its variant is <= 0 *)
qed.

(* (SHAKE) Termination: __xmss_pkfromsig always terminates. *)
lemma xmss_pkFromSig_terminates : islossless M.__xmss_pkfromsig.
proof.
  proc.                                     (* replace M.__xmss_pkfromsig by its body *)
  wp. call xmss_pkFromSig_inner_terminates. (* XMSS: xmss_pkfromsig always terminates *)
  by auto.                                  (* only simple assignments remain *)
qed.

(* (SHAKE) Correctness: if __xmss_pkfromsig terminates, its result is the one
   of the specification (partial correctness). *)
lemma xmss_pkFromSig_correct (_idx : int) (_sig _m _pk_seed : bytes) (_a : adrs) :
  hoare [ M.__xmss_pkfromsig :
       to_uint idx = _idx
    /\ to_list sig_xmss = _sig
    /\ to_list m = _m
    /\ to_list pkseed = _pk_seed
    /\ adrs_of adrs = _a
    /\ 0 <= _idx < 2 ^ R.p.`hp
    ==>
       to_list res.`1 = xmss_pkFromSig R.p _idx _sig _m _pk_seed _a ].
proof. admit. qed.

(* (SHAKE) Completeness: __xmss_pkfromsig always terminates, with the result
   of the specification (total correctness: xmss_pkFromSig_terminates and
   xmss_pkFromSig_correct together). *)
lemma xmss_pkFromSig_complete (_idx : int) (_sig _m _pk_seed : bytes) (_a : adrs) :
  phoare [ M.__xmss_pkfromsig :
       to_uint idx = _idx
    /\ to_list sig_xmss = _sig
    /\ to_list m = _m
    /\ to_list pkseed = _pk_seed
    /\ adrs_of adrs = _a
    /\ 0 <= _idx < 2 ^ R.p.`hp
    ==>
       to_list res.`1 = xmss_pkFromSig R.p _idx _sig _m _pk_seed _a ] = 1%r.
proof.
  by conseq xmss_pkFromSig_terminates (xmss_pkFromSig_correct _idx _sig _m _pk_seed _a).
qed.

end XmssShakeT.

(* ==================================================================== *)
(* Xmss, for the SHA2 parameter sets with n = 16 (SLH-DSA-SHA2-128s/f). *)
abstract theory XmssSha2sT.

clone import BaseSha2sT.BaseSha2sT as B.
import R.
import Array_adrsc_fors WArray_adrsc_fors Array_fors_kpad8_bytes
 WArray_fors_kpad8_bytes Array_fors_roots Array_fors_sig WArray_fors_sig
 Array_fors_tree_bytes Array_ht_sig Array_idx_leaf_len Array_idx_tree_len
 Array_md_len Array_mgf1_out256 Array_spx_k Array_spx_m Array_spx_sig
 Array_xmss_sig WArray_xmss_sig Array_xmss_stack_bytes WArray_xmss_stack_bytes
 Array_xmss_tree_bytes WArray_xmss_tree_bytes.

(* The procedures of the layers below, in this same model M. *)
clone AdrsT.AdrsSha2sT as Adrs with theory B <- B.
clone MiscT.MiscSha2sT as Misc with theory B <- B.
clone HashT.HashSha2sT as Hash with theory B <- B.
clone WotsT.WotsSha2sT as Wots with theory B <- B.

(* ------------------------------------------------------------------ *)
(* The procedures below the three XMSS algorithms: the label of a tree
   node in the flat tree (tree_label) and eight WOTS+ public keys at once,
   the leaves of the tree (wots_leaves_x8). They are supporting lemmas
   only: no specification function. *)

(* hp is at most 9 (the largest h' of FIPS 205, Table 2), for every
   parameter set of the family. *)
lemma le9_spx_hp : spx_hp <= 9.
proof.
  rewrite /spx_hp.                 (* unfold spx_hp to a field of p *)
  case: p_family => [|] ->.        (* one goal per parameter set *)
  - by rewrite /slh_dsa_sha2_128s. (* sha2128s: compute *)
  by rewrite /slh_dsa_sha2_128f.   (* sha2128f: compute *)
qed.

(* (SHA2-128) Termination: __tree_label always terminates. *)
lemma tree_label_terminates : islossless M.__tree_label.
proof.
  proc.    (* replace M.__tree_label by its body *)
  by auto. (* only simple assignments remain *)
qed.

(* (SHA2-128) Termination: wots_leaves_x8 always terminates. *)
lemma wots_leaves_x8_inner_terminates : islossless M.wots_leaves_x8.
proof.
  proc.                          (* replace M.wots_leaves_x8 by its body *)
  call Hash.T_len_x8_terminates. (* HASH: T_len_x8 (the eight public keys) always terminates *)
  wp.

  while (true) (to_uint (W32.of_int 35) - to_uint chain). (* the chain loop: the len chains of the eight keys *)

  (* while: code in the chain loop *)
  - move=> z. wp.

    while (true) (8 - l). (* the store loop over the eight lanes *)

    (* while: code in the store loop *)
    - move=> z0. wp.

      while (true) (inc - w). (* the word loop over the words of one chain end *)

      (* while: code in the word loop *)
      - move=> z1. auto.
        move=> &hr [_ <-] /=. exact lt_incr. (* w grows by one, so the variant shrinks *)

      (* while: code before the word loop *)
      auto. move=> &hr [_ <-] /= w0. split.
      - exact lt_stop.         (* the word loop stops once its variant is <= 0 *)
      move=> _. exact lt_incr. (* l grows by one, so the variant shrinks *)

    (* while: code before the store loop *)
    wp. call Hash.f_x8_terminates.               (* HASH: f_x8 (the last chain step) always terminates *)
    call Adrs.adrsc_x8_set_hash_addr_terminates. (* ADRS: adrsc_x8_set_hash_addr always terminates *)

    while (true) (to_uint (W32.of_int (16 - 2)) - to_uint pos). (* the step loop: two chain steps per round, up to w - 2 *)

    (* while: code in the step loop *)
    - move=> z0.
      wp. call Hash.f_x8_terminates.               (* HASH: f_x8 (the second chain step) always terminates *)
      call Adrs.adrsc_x8_set_hash_addr_terminates. (* ADRS: adrsc_x8_set_hash_addr always terminates *)
      wp. call Hash.f_x8_terminates.               (* HASH: f_x8 (the first chain step) always terminates *)
      call Adrs.adrsc_x8_set_hash_addr_terminates. (* ADRS: adrsc_x8_set_hash_addr always terminates *)
      auto. move=> &hr [h <-] /=.
      move: h. rewrite W32.ultE /=. move=> h.      (* pos < 14 as integers *)
      rewrite W32.to_uintD_small /=.               (* pos + 2 does not wrap around ... *)
      - by smt(W32.to_uint_cmp).                   (* ... as pos < 14 *)
      by smt().                                    (* pos grows by two, so the variant shrinks *)

    (* while: code before the step loop *)
    wp. call Hash.f_x8_terminates.                     (* HASH: f_x8 (the PRF of the eight chains) always terminates *)
    call Adrs.adrsc_x8_set_same_chain_addr_terminates. (* ADRS: adrsc_x8_set_same_chain_addr always terminates *)
    call Adrs.adrsc_x8_set_same_chain_addr_terminates. (* ADRS: adrsc_x8_set_same_chain_addr always terminates *)
    auto. move=> &hr [h <-] p0. split.
    - by apply ult_stopc32.                            (* the step loop stops once its variant is <= 0 *)
    move=> _ l0. split.
    - exact lt_stop.                                   (* the store loop stops once its variant is <= 0 *)
    move=> _. exact (ult_incrc32 _ 35 _ h).            (* chain grows by one, so the variant shrinks *)

  (* while: code before the chain loop *)
  wp. call Hash.sha256_x8_state_cache_terminates. (* HASH: sha256_x8_state_cache always terminates *)
  call Adrs.adrsc_x8_set_keypair_addr_terminates. (* ADRS: adrsc_x8_set_keypair_addr always terminates *)
  call Adrs.adrsc_x8_terminates.                  (* ADRS: adrsc_x8 always terminates *)
  call Adrs.adrs_set_type_and_clear_terminates.   (* ADRS: set_type_and_clear always terminates *)
  call Adrs.adrsc_x8_set_keypair_addr_terminates. (* ADRS: adrsc_x8_set_keypair_addr always terminates *)
  call Adrs.adrsc_x8_terminates.                  (* ADRS: adrsc_x8 always terminates *)
  call Adrs.adrs_set_type_and_clear_terminates.   (* ADRS: set_type_and_clear always terminates *)
  call Adrs.adrsc_x8_set_keypair_addr_terminates. (* ADRS: adrsc_x8_set_keypair_addr always terminates *)
  call Adrs.adrsc_x8_terminates.                  (* ADRS: adrsc_x8 always terminates *)
  call Adrs.adrs_set_type_and_clear_terminates.   (* ADRS: set_type_and_clear always terminates *)
  call Adrs.adrs_clone_terminates.                (* ADRS: adrs_clone always terminates *)

  while (true) (8 - l). (* the seed loop over the eight lanes *)

  (* while: code in the seed loop *)
  - move=> z.
    wp. call Misc.copy_nbytes_terminates.      (* MISC: copy_nbytes always terminates *)
    auto. move=> &hr [_ <-] /=. exact lt_incr. (* l grows by one, so the variant shrinks *)

  (* while: code before the seed loop *)
  auto. move=> _ _ l0. split.
  - exact lt_stop.      (* the seed loop stops once its variant is <= 0 *)
  move=> _ c0.
  by apply ult_stopc32. (* the chain loop stops once its variant is <= 0 *)
qed.

(* (SHA2-128) Termination: __wots_leaves_x8 always terminates. *)
lemma wots_leaves_x8_terminates : islossless M.__wots_leaves_x8.
proof.
  proc.                                     (* replace M.__wots_leaves_x8 by its body *)
  wp. call wots_leaves_x8_inner_terminates. (* XMSS: wots_leaves_x8 always terminates *)
  by auto.                                  (* only simple assignments remain *)
qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 9: xmss_node(SK.seed, i, z, PK.seed, ADRS): the node at height
   z and index i of the XMSS tree, from its 2^z WOTS+ public keys (the
   implementation is iterative, the specification recursive).

   For SHA2 the procedure writes the root after an authentication path, at
   offset h' * n of its (h' + 1) * n-byte output.

   formosa-xmss: TreeHashProof.treehash_correct (~ TreeHash.treehash), with
   gen_leaf_equiv for the leaves: the same iterative computation (RFC 8391
   treehash), except that the leaves are WOTS+ keys compressed with T_len
   instead of an L-tree. *)

(* (SHA2-128) Termination: xmss_node always terminates, for z <= h'. *)
lemma xmss_node_inner_terminates : phoare [M.xmss_node : to_uint z <= spx_hp ==> true] = 1%r.
proof.
  proc.                                 (* replace M.xmss_node by its body *)
  wp. call Misc.copy_nbytes_terminates. (* MISC: copy_nbytes always terminates *)
  wp. call tree_label_terminates.       (* XMSS: tree_label always terminates *)
  wp.

  while (true) (to_uint (W32.of_int spx_hp) - to_uint auth_j). (* the authentication path loop: one node per height *)

  (* while: code in the authentication path loop *)
  - move=> z0. wp.

    while (true) (inc - auth_w). (* the word loop over the words of one node *)

    (* while: code in the word loop *)
    - move=> z1. auto.
      move=> &hr [_ <-] /=. exact lt_incr. (* auth_w grows by one, so the variant shrinks *)

    (* while: code before the word loop *)
    wp. call tree_label_terminates.     (* XMSS: tree_label always terminates *)
    auto. move=> &hr [h <-] /= w0. split.
    - exact lt_stop.                    (* the word loop stops once its variant is <= 0 *)
    move=> _. exact (ult_incr32 _ _ h). (* auth_j grows by one, so the variant shrinks *)

  (* while: code before the authentication path loop *)
  wp.
  conseq (: _ ==> true). (* the stop condition does not depend on the code *)
  - move=> &hr _ j0. split.
    - exact ult_stop32.  (* the authentication path loop stops once its variant is <= 0 *)
    done.

  while (to_uint z <= spx_hp) (to_uint z + 1 - to_uint layer). (* loop over the layers; z <= h', so layer + 1 never wraps *)

  (* while: code in the layer loop *)
  - move=> zl. wp.

    while (true) (to_uint rightmost - to_uint node). (* loop over the nodes of the layer *)

    (* while: code in the node loop *)
    - move=> z0.
      wp.

      if. (* check the layer index *)

      (* if: layer = 0 *)
      - conseq (: _ ==> _ : >= 1%r). (* bound >= 1, so seq needs no "the facts fail with probability 0" goal *)
        seq 6 : (#pre /\ avail_nodes = rightmost - node) 1%r 1%r 0%r 0%r => //. (* split off the parallelisation branch *)

        (* code before the parallelisation branch: terminates and keeps the facts about node *)
        - conseq (: _ ==> _ : = 1%r).                      (* back to = 1, so the _terminates lemmas apply *)
          wp. call Adrs.adrs_set_key_pair_addr_terminates. (* ADRS: set_key_pair_addr always terminates *)
          call Adrs.adrs_set_type_and_clear_terminates.    (* ADRS: set_type_and_clear always terminates *)
          by auto.

        (* parallelisation branch: terminates and shrinks the variant *)
        - conseq (: _ ==> _ : = 1%r). (* back to = 1, so the _terminates lemmas apply *)

          if. (* check whether enough nodes are available for parallelisation *)

          (* if: >= 8 nodes available, so eight leaves at once: node grows by 8 *)
          - wp. call wots_leaves_x8_terminates. auto. (* XMSS: wots_leaves_x8 always terminates *)
            move=> &hr [[[[h <-] _] ->] h8]. exact (ult_incr8_32 _ _ h h8).

          (* if: < 8 nodes available, so one leaf: node grows by 1 *)
          - wp. call Wots.wots_pkGen_terminates. auto. (* WOTS: wots_pkGen always terminates *)
            move=> &hr [[[[h <-] _] _] _]. exact (ult_incr32 _ _ h).

      (* if: layer > 0 *)
      - conseq (: _ ==> _ : >= 1%r). (* bound >= 1, so seq needs no "the facts fail with probability 0" goal *)
        seq 15 : (#pre /\ avail_nodes = rightmost - node) 1%r 1%r 0%r 0%r => //. (* split off the parallelisation branch *)

        (* code before the parallelisation branch: terminates and keeps the facts about node *)
        - conseq (: _ ==> _ : = 1%r).                   (* back to = 1, so the _terminates lemmas apply *)
          wp. call tree_label_terminates.               (* XMSS: tree_label always terminates *)
          call Adrs.adrs_set_tree_index_terminates.     (* ADRS: adrs_set_tree_index always terminates *)
          call Adrs.adrs_set_tree_height_terminates.    (* ADRS: adrs_set_tree_height always terminates *)
          call Adrs.adrs_set_type_and_clear_terminates. (* ADRS: set_type_and_clear always terminates *)
          wp. call tree_label_terminates.               (* XMSS: tree_label always terminates *)
          by auto.

        (* parallelisation branch: terminates and shrinks the variant *)
        - conseq (: _ ==> _ : = 1%r). (* back to = 1, so the _terminates lemmas apply *)

          if. (* check whether the tree is large enough and enough nodes are available for parallelisation *)

          (* if: >= 8 nodes available, so 8 parents at once: node grows by 8 *)
          - wp. call Hash.H_digests_terminates.  (* HASH: H_digests (the 8 parents) always terminates *)
            wp. call Hash.H_children_terminates. (* HASH: H_children (the children) always terminates *)
            wp. call Hash.H_adrs_terminates.     (* HASH: H_adrs (the addresses) always terminates *)
            auto. move=> &hr [[[[h <-] _] ->] [_ h8]]. exact (ult_incr8_32 _ _ h h8).

          (* if: < 8 nodes available, so one parent: node grows by 1 *)
          - wp. call Hash.H_terminates.             (* HASH: H always terminates *)
            call Misc.copy_nbytes_terminates.       (* MISC: copy_nbytes always terminates *)
            call Misc.copy_nbytes_terminates. auto. (* MISC: copy_nbytes always terminates *)
            move=> &hr [[[[h <-] _] _] _]. exact (ult_incr32 _ _ h).

    (* while: code before the node loop: the node loop stops, and the layer variant shrinks *)
    auto. move=> &hr [[hz hle] <-] /= node0. split.
    - exact ult_stop32.                  (* the node loop stops once its variant is <= 0 *)
    move=> _. split.
    - exact hz.                          (* z is not written, so z <= h' still holds *)
    apply (ule_incr32 _ _ hle).          (* layer grows by one, so the variant shrinks ... *)
    move: hz le9_spx_hp => /=. by smt(). (* ... as z <= h' <= 9 < 2^32 - 1, so layer + 1 does not wrap *)

  (* while: code before the layer loop *)
  wp.
  conseq (: _ ==> _ : >= 1%r).                          (* bound >= 1, so seq needs no "the facts fail with probability 0" goal *)
  seq 10 : (to_uint z <= spx_hp) 1%r 1%r 0%r 0%r => //. (* split off the cache check *)

  (* code before the cache check: only simple assignments *)
  - conseq (: _ ==> _ : = 1%r).
    by auto.

  (* the cache check: terminates and starts the layer loop *)
  conseq (: _ ==> _ : = 1%r). (* back to = 1, so the _terminates lemmas apply *)

  if. (* check whether the tree is large enough for parallelisation *)

  (* if: large enough, so cache the H state *)
  - call Hash.H_state_cache_terminates. (* HASH: H_state_cache always terminates *)
    auto. move=> &hr [hz _]. split.
    - exact hz.                         (* z <= h' holds initially *)
    move=> layer0 _. exact ule_stop32.  (* the layer loop stops once its variant is <= 0 *)

  (* if: too small, so no cache *)
  auto. move=> &hr [hz _]. split.
  - exact hz.                        (* z <= h' holds initially *)
  move=> layer0 _. exact ule_stop32. (* the layer loop stops once its variant is <= 0 *)
qed.

(* (SHA2-128) Termination: __xmss_node always terminates, for z <= h'. *)
lemma xmss_node_terminates : phoare [M.__xmss_node : to_uint z <= spx_hp ==> true] = 1%r.
proof.
  proc.                                (* replace M.__xmss_node by its body *)
  wp. call xmss_node_inner_terminates. (* XMSS: xmss_node always terminates, for z <= h' *)
  by auto.                             (* z is passed unchanged, so z <= h' still holds *)
qed.

(* (SHA2-128) Correctness: if __xmss_node terminates, its result is the one
   of the specification (partial correctness). *)
lemma xmss_node_correct (_sk_seed _pk_seed : bytes) (_i _z : int) (_a : adrs) :
  hoare [ M.__xmss_node :
       to_list skseed = _sk_seed
    /\ cache_ok _pk_seed sha2_state_caches
    /\ to_uint i = _i
    /\ to_uint z = _z
    /\ adrs_of adrs = _a
    /\ 0 <= _z <= R.p.`hp
    /\ 0 <= _i < 2 ^ (R.p.`hp - _z)
    ==>
       slice (to_list res.`1) (R.p.`hp * R.p.`n) ((R.p.`hp + 1) * R.p.`n)
         = xmss_node R.p _sk_seed _i _z _pk_seed _a ].
proof. admit. qed.

(* (SHA2-128) Completeness: __xmss_node always terminates, with the result of
   the specification (total correctness: xmss_node_terminates and
   xmss_node_correct together). *)
lemma xmss_node_complete (_sk_seed _pk_seed : bytes) (_i _z : int) (_a : adrs) :
  phoare [ M.__xmss_node :
       to_list skseed = _sk_seed
    /\ cache_ok _pk_seed sha2_state_caches
    /\ to_uint i = _i
    /\ to_uint z = _z
    /\ adrs_of adrs = _a
    /\ 0 <= _z <= R.p.`hp
    /\ 0 <= _i < 2 ^ (R.p.`hp - _z)
    ==>
       slice (to_list res.`1) (R.p.`hp * R.p.`n) ((R.p.`hp + 1) * R.p.`n)
         = xmss_node R.p _sk_seed _i _z _pk_seed _a ] = 1%r.
proof.
  by conseq xmss_node_terminates (xmss_node_correct _sk_seed _pk_seed _i _z _a).
qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 10: xmss_sign(M, SK.seed, idx, PK.seed, ADRS): the WOTS+
   signature of M with leaf idx, followed by the authentication path of idx.

   For SHA2 the procedure also returns the root of the tree (xmss_node at i
   = 0, z = h'), which Algorithm 12 then needs no xmss_pkFromSig for.

   formosa-xmss: TreeSigAuthPathProof.treesig_correct (~ TreeSig.treesig)
   and build_auth_path_correct (~ TreeSig.buildAuthPath). *)

(* (SHA2-128) Termination: xmss_sign always terminates. *)
lemma xmss_sign_inner_terminates : islossless M.xmss_sign.
proof.
  proc.                                            (* replace M.xmss_sign by its body *)
  wp. call Wots.wots_sign_terminates.              (* WOTS: wots_sign always terminates *)
  wp. call Adrs.adrs_set_key_pair_addr_terminates. (* ADRS: set_key_pair_addr always terminates *)
  call Adrs.adrs_set_type_and_clear_terminates.    (* ADRS: set_type_and_clear always terminates *)
  wp. call Misc.copy_nbytes_terminates.            (* MISC: copy_nbytes always terminates *)
  wp.

  while (true) (inc - w). (* the copy loop over the words of the authentication path *)

  (* while: code in the copy loop *)
  - move=> z. auto.
    move=> &hr [_ <-] /=. exact lt_incr. (* w grows by one, so the variant shrinks *)

  (* while: code before the copy loop *)
  wp. call xmss_node_terminates.           (* XMSS: xmss_node (the whole tree, z = h') always terminates *)
  auto. split.
  - rewrite W32.of_uintK.                  (* h' fits in 32 bits ... *)
    move: ge0_spx_hp le9_spx_hp. by smt(). (* ... as 0 <= h' <= 9, so z = h' <= h' *)
  move=> _ w0.
  exact lt_stop.                           (* the copy loop stops once its variant is <= 0 *)
qed.

(* (SHA2-128) Termination: __xmss_sign always terminates. *)
lemma xmss_sign_terminates : islossless M.__xmss_sign.
proof.
  proc.                                (* replace M.__xmss_sign by its body *)
  wp. call xmss_sign_inner_terminates. (* XMSS: xmss_sign always terminates *)
  by auto.                             (* only simple assignments remain *)
qed.

(* (SHA2-128) Correctness: if __xmss_sign terminates, its result is the one
   of the specification (partial correctness). *)
lemma xmss_sign_correct (_m _sk_seed _pk_seed : bytes) (_idx : int) (_a : adrs) :
  hoare [ M.__xmss_sign :
       to_list m = _m
    /\ to_list skseed = _sk_seed
    /\ cache_ok _pk_seed sha2_state_caches
    /\ to_uint idx = _idx
    /\ adrs_of adrs = _a
    /\ 0 <= _idx < 2 ^ R.p.`hp
    ==>
       to_list res.`1 = xmss_sign R.p _m _sk_seed _idx _pk_seed _a
    /\ to_list res.`2 = xmss_node R.p _sk_seed 0 R.p.`hp _pk_seed _a ].
proof. admit. qed.

(* (SHA2-128) Completeness: __xmss_sign always terminates, with the result of
   the specification (total correctness: xmss_sign_terminates and
   xmss_sign_correct together). *)
lemma xmss_sign_complete (_m _sk_seed _pk_seed : bytes) (_idx : int) (_a : adrs) :
  phoare [ M.__xmss_sign :
       to_list m = _m
    /\ to_list skseed = _sk_seed
    /\ cache_ok _pk_seed sha2_state_caches
    /\ to_uint idx = _idx
    /\ adrs_of adrs = _a
    /\ 0 <= _idx < 2 ^ R.p.`hp
    ==>
       to_list res.`1 = xmss_sign R.p _m _sk_seed _idx _pk_seed _a
    /\ to_list res.`2 = xmss_node R.p _sk_seed 0 R.p.`hp _pk_seed _a ] = 1%r.
proof.
  by conseq xmss_sign_terminates (xmss_sign_correct _m _sk_seed _pk_seed _idx _a).
qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 11: xmss_pkFromSig(idx, SIG_XMSS, M, PK.seed, ADRS): the root
   of the XMSS tree, from the WOTS+ public key of the signature and the
   authentication path.

   formosa-xmss: RootFromSigProof.compute_root_equiv (__new_compute_root_ ~
   ComputeRoot.compute_root) for the authentication path loop, and
   Correctness_WOTS.pk_from_sig_correct for the leaf. *)

(* (SHA2-128) Termination: xmss_pkfromsig always terminates. *)
lemma xmss_pkFromSig_inner_terminates : islossless M.xmss_pkfromsig.
proof.
  proc.                                 (* replace M.xmss_pkfromsig by its body *)
  call Misc.copy_nbytes_terminates. wp. (* MISC: copy_nbytes always terminates *)

  while (true) (to_uint (W32.of_int spx_hp) - to_uint k). (* the height loop: one hash per height k < h' *)

  (* while: code in the height loop *)
  - move=> z.
    wp. call Misc.copy_nbytes_terminates. (* MISC: copy_nbytes always terminates *)
    wp. call Hash.H_terminates.           (* HASH: H always terminates *)
    conseq (: _ ==> _ : >= 1%r).          (* bound >= 1, so seq needs no "the facts fail with probability 0" goal *)
    seq 5 : (#pre) 1%r 1%r 0%r 0%r => //. (* split off the order check *)

    (* code before the order check: terminates and keeps the facts about k *)
    - conseq (: _ ==> _ : = 1%r).                    (* back to = 1, so the _terminates lemmas apply *)
      wp. call Adrs.adrs_set_tree_height_terminates. (* ADRS: adrs_set_tree_height always terminates *)
      by auto.

    (* order check: terminates and shrinks the variant *)
    - conseq (: _ ==> _ : = 1%r). (* back to = 1, so the _terminates lemmas apply *)

      if. (* check whether the node is a left or a right child *)

      (* if: left child: the node goes first *)
      - call Misc.copy_nbytes_terminates.                      (* MISC: copy_nbytes always terminates *)
        call Misc.copy_nbytes_terminates.                      (* MISC: copy_nbytes always terminates *)
        call Adrs.adrs_set_tree_index_terminates.              (* ADRS: adrs_set_tree_index always terminates *)
        wp. call Adrs.adrs_get_tree_index_terminates.          (* ADRS: adrs_get_tree_index always terminates *)
        auto. move=> &hr [[h <-] _]. exact (ult_incr32 _ _ h). (* k grows by one, so the variant shrinks *)

      (* if: right child: the authentication node goes first *)
      - call Misc.copy_nbytes_terminates.                      (* MISC: copy_nbytes always terminates *)
        call Misc.copy_nbytes_terminates.                      (* MISC: copy_nbytes always terminates *)
        call Adrs.adrs_set_tree_index_terminates.              (* ADRS: adrs_set_tree_index always terminates *)
        wp. call Adrs.adrs_get_tree_index_terminates.          (* ADRS: adrs_get_tree_index always terminates *)
        auto. move=> &hr [[h <-] _]. exact (ult_incr32 _ _ h). (* k grows by one, so the variant shrinks *)

  (* while: code before the height loop *)
  wp. call Adrs.adrs_set_tree_index_terminates.    (* ADRS: adrs_set_tree_index always terminates *)
  call Adrs.adrs_set_type_and_clear_terminates.    (* ADRS: set_type_and_clear always terminates *)
  wp. call Wots.wots_pkFromSig_terminates.         (* WOTS: wots_pkFromSig always terminates *)
  wp. call Adrs.adrs_set_key_pair_addr_terminates. (* ADRS: set_key_pair_addr always terminates *)
  call Adrs.adrs_set_type_and_clear_terminates.    (* ADRS: set_type_and_clear always terminates *)
  auto. move=> _ _ k0.
  exact ult_stop32.                                (* the height loop stops once its variant is <= 0 *)
qed.

(* (SHA2-128) Termination: __xmss_pkfromsig always terminates. *)
lemma xmss_pkFromSig_terminates : islossless M.__xmss_pkfromsig.
proof.
  proc.                                     (* replace M.__xmss_pkfromsig by its body *)
  wp. call xmss_pkFromSig_inner_terminates. (* XMSS: xmss_pkfromsig always terminates *)
  by auto.                                  (* only simple assignments remain *)
qed.

(* (SHA2-128) Correctness: if __xmss_pkfromsig terminates, its result is the
   one of the specification (partial correctness). *)
lemma xmss_pkFromSig_correct (_idx : int) (_sig _m _pk_seed : bytes) (_a : adrs) :
  hoare [ M.__xmss_pkfromsig :
       to_uint idx = _idx
    /\ to_list sig_xmss = _sig
    /\ to_list m = _m
    /\ cache_ok _pk_seed sha2_state_caches
    /\ adrs_of adrs = _a
    /\ 0 <= _idx < 2 ^ R.p.`hp
    ==>
       to_list res.`1 = xmss_pkFromSig R.p _idx _sig _m _pk_seed _a ].
proof. admit. qed.

(* (SHA2-128) Completeness: __xmss_pkfromsig always terminates, with the
   result of the specification (total correctness: xmss_pkFromSig_terminates
   and xmss_pkFromSig_correct together). *)
lemma xmss_pkFromSig_complete (_idx : int) (_sig _m _pk_seed : bytes) (_a : adrs) :
  phoare [ M.__xmss_pkfromsig :
       to_uint idx = _idx
    /\ to_list sig_xmss = _sig
    /\ to_list m = _m
    /\ cache_ok _pk_seed sha2_state_caches
    /\ adrs_of adrs = _a
    /\ 0 <= _idx < 2 ^ R.p.`hp
    ==>
       to_list res.`1 = xmss_pkFromSig R.p _idx _sig _m _pk_seed _a ] = 1%r.
proof.
  by conseq xmss_pkFromSig_terminates (xmss_pkFromSig_correct _idx _sig _m _pk_seed _a).
qed.

end XmssSha2sT.

(* ==================================================================== *)
(* Xmss, for the SHA2 parameter sets with n = 24 and 32 (SLH-DSA-
   SHA2-192s/f, -256s/f). *)
abstract theory XmssSha2lT.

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

(* The procedures of the layers below, in this same model M. *)
clone AdrsT.AdrsSha2lT as Adrs with theory B <- B.
clone MiscT.MiscSha2lT as Misc with theory B <- B.
clone HashT.HashSha2lT as Hash with theory B <- B.
clone WotsT.WotsSha2lT as Wots with theory B <- B.

(* ------------------------------------------------------------------ *)
(* The procedures below the three XMSS algorithms: the label of a tree
   node in the flat tree (tree_label) and eight WOTS+ public keys at once,
   the leaves of the tree (wots_leaves_x8). They are supporting lemmas
   only: no specification function. *)

(* hp is at most 9 (the largest h' of FIPS 205, Table 2), for every
   parameter set of the family. *)
lemma le9_spx_hp : spx_hp <= 9.
proof.
  rewrite /spx_hp.                 (* unfold spx_hp to a field of p *)
  case: p_family => [|[|[|]]] ->.  (* one goal per parameter set *)
  - by rewrite /slh_dsa_sha2_192s. (* sha2192s: compute *)
  - by rewrite /slh_dsa_sha2_192f. (* sha2192f: compute *)
  - by rewrite /slh_dsa_sha2_256s. (* sha2256s: compute *)
  by rewrite /slh_dsa_sha2_256f.   (* sha2256f: compute *)
qed.

(* (SHA2-192/256) Termination: __tree_label always terminates. *)
lemma tree_label_terminates : islossless M.__tree_label.
proof.
  proc.    (* replace M.__tree_label by its body *)
  by auto. (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: wots_leaves_x8 always terminates. *)
lemma wots_leaves_x8_inner_terminates : islossless M.wots_leaves_x8.
proof.
  proc.                          (* replace M.wots_leaves_x8 by its body *)
  call Hash.T_len_x8_terminates. (* HASH: T_len_x8 (the eight public keys) always terminates *)
  wp.

  while (true) (to_uint (W32.of_int spx_len) - to_uint chain). (* the chain loop: the len chains of the eight keys *)

  (* while: code in the chain loop *)
  - move=> z. wp.

    while (true) (8 - l). (* the store loop over the eight lanes *)

    (* while: code in the store loop *)
    - move=> z0. wp.

      while (true) (inc - w). (* the word loop over the words of one chain end *)

      (* while: code in the word loop *)
      - move=> z1. auto.
        move=> &hr [_ <-] /=. exact lt_incr. (* w grows by one, so the variant shrinks *)

      (* while: code before the word loop *)
      auto. move=> &hr [_ <-] /= w0. split.
      - exact lt_stop.         (* the word loop stops once its variant is <= 0 *)
      move=> _. exact lt_incr. (* l grows by one, so the variant shrinks *)

    (* while: code before the store loop *)
    wp. call Hash.f_x8_terminates.               (* HASH: f_x8 (the last chain step) always terminates *)
    call Adrs.adrsc_x8_set_hash_addr_terminates. (* ADRS: adrsc_x8_set_hash_addr always terminates *)

    while (true) (to_uint (W32.of_int (16 - 2)) - to_uint pos). (* the step loop: two chain steps per round, up to w - 2 *)

    (* while: code in the step loop *)
    - move=> z0.
      wp. call Hash.f_x8_terminates.               (* HASH: f_x8 (the second chain step) always terminates *)
      call Adrs.adrsc_x8_set_hash_addr_terminates. (* ADRS: adrsc_x8_set_hash_addr always terminates *)
      wp. call Hash.f_x8_terminates.               (* HASH: f_x8 (the first chain step) always terminates *)
      call Adrs.adrsc_x8_set_hash_addr_terminates. (* ADRS: adrsc_x8_set_hash_addr always terminates *)
      auto. move=> &hr [h <-] /=.
      move: h. rewrite W32.ultE /=. move=> h.      (* pos < 14 as integers *)
      rewrite W32.to_uintD_small /=.               (* pos + 2 does not wrap around ... *)
      - by smt(W32.to_uint_cmp).                   (* ... as pos < 14 *)
      by smt().                                    (* pos grows by two, so the variant shrinks *)

    (* while: code before the step loop *)
    wp. call Hash.f_x8_terminates.                     (* HASH: f_x8 (the PRF of the eight chains) always terminates *)
    call Adrs.adrsc_x8_set_same_chain_addr_terminates. (* ADRS: adrsc_x8_set_same_chain_addr always terminates *)
    call Adrs.adrsc_x8_set_same_chain_addr_terminates. (* ADRS: adrsc_x8_set_same_chain_addr always terminates *)
    auto. move=> &hr [h <-] p0. split.
    - by apply ult_stopc32.                            (* the step loop stops once its variant is <= 0 *)
    move=> _ l0. split.
    - exact lt_stop.                                   (* the store loop stops once its variant is <= 0 *)
    move=> _. exact (ult_incr32 _ _ h).                (* chain grows by one, so the variant shrinks *)

  (* while: code before the chain loop *)
  wp. call Hash.sha256_x8_state_cache_terminates. (* HASH: sha256_x8_state_cache always terminates *)
  call Adrs.adrsc_x8_set_keypair_addr_terminates. (* ADRS: adrsc_x8_set_keypair_addr always terminates *)
  call Adrs.adrsc_x8_terminates.                  (* ADRS: adrsc_x8 always terminates *)
  call Adrs.adrs_set_type_and_clear_terminates.   (* ADRS: set_type_and_clear always terminates *)
  call Adrs.adrsc_x8_set_keypair_addr_terminates. (* ADRS: adrsc_x8_set_keypair_addr always terminates *)
  call Adrs.adrsc_x8_terminates.                  (* ADRS: adrsc_x8 always terminates *)
  call Adrs.adrs_set_type_and_clear_terminates.   (* ADRS: set_type_and_clear always terminates *)
  call Adrs.adrsc_x8_set_keypair_addr_terminates. (* ADRS: adrsc_x8_set_keypair_addr always terminates *)
  call Adrs.adrsc_x8_terminates.                  (* ADRS: adrsc_x8 always terminates *)
  call Adrs.adrs_set_type_and_clear_terminates.   (* ADRS: set_type_and_clear always terminates *)
  call Adrs.adrs_clone_terminates.                (* ADRS: adrs_clone always terminates *)

  while (true) (8 - l). (* the seed loop over the eight lanes *)

  (* while: code in the seed loop *)
  - move=> z.
    wp. call Misc.copy_nbytes_terminates.      (* MISC: copy_nbytes always terminates *)
    auto. move=> &hr [_ <-] /=. exact lt_incr. (* l grows by one, so the variant shrinks *)

  (* while: code before the seed loop *)
  auto. move=> _ _ l0. split.
  - exact lt_stop.  (* the seed loop stops once its variant is <= 0 *)
  move=> _ c0.
  exact ult_stop32. (* the chain loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: __wots_leaves_x8 always terminates. *)
lemma wots_leaves_x8_terminates : islossless M.__wots_leaves_x8.
proof.
  proc.                                     (* replace M.__wots_leaves_x8 by its body *)
  wp. call wots_leaves_x8_inner_terminates. (* XMSS: wots_leaves_x8 always terminates *)
  by auto.                                  (* only simple assignments remain *)
qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 9: xmss_node(SK.seed, i, z, PK.seed, ADRS): the node at height
   z and index i of the XMSS tree, from its 2^z WOTS+ public keys (the
   implementation is iterative, the specification recursive).

   For SHA2 the procedure writes the root after an authentication path, at
   offset h' * n of its (h' + 1) * n-byte output.

   formosa-xmss: TreeHashProof.treehash_correct (~ TreeHash.treehash), with
   gen_leaf_equiv for the leaves: the same iterative computation (RFC 8391
   treehash), except that the leaves are WOTS+ keys compressed with T_len
   instead of an L-tree. *)

(* (SHA2-192/256) Termination: xmss_node always terminates, for z <= h'. *)
lemma xmss_node_inner_terminates : phoare [M.xmss_node : to_uint z <= spx_hp ==> true] = 1%r.
proof.
  proc.                                 (* replace M.xmss_node by its body *)
  wp. call Misc.copy_nbytes_terminates. (* MISC: copy_nbytes always terminates *)
  wp. call tree_label_terminates.       (* XMSS: tree_label always terminates *)
  wp.

  while (true) (to_uint (W32.of_int spx_hp) - to_uint auth_j). (* the authentication path loop: one node per height *)

  (* while: code in the authentication path loop *)
  - move=> z0. wp.

    while (true) (inc - auth_w). (* the word loop over the words of one node *)

    (* while: code in the word loop *)
    - move=> z1. auto.
      move=> &hr [_ <-] /=. exact lt_incr. (* auth_w grows by one, so the variant shrinks *)

    (* while: code before the word loop *)
    wp. call tree_label_terminates.     (* XMSS: tree_label always terminates *)
    auto. move=> &hr [h <-] /= w0. split.
    - exact lt_stop.                    (* the word loop stops once its variant is <= 0 *)
    move=> _. exact (ult_incr32 _ _ h). (* auth_j grows by one, so the variant shrinks *)

  (* while: code before the authentication path loop *)
  wp.
  conseq (: _ ==> true). (* the stop condition does not depend on the code *)
  - move=> &hr _ j0. split.
    - exact ult_stop32.  (* the authentication path loop stops once its variant is <= 0 *)
    done.

  while (to_uint z <= spx_hp) (to_uint z + 1 - to_uint layer). (* loop over the layers; z <= h', so layer + 1 never wraps *)

  (* while: code in the layer loop *)
  - move=> zl. wp.

    while (true) (to_uint rightmost - to_uint node). (* loop over the nodes of the layer *)

    (* while: code in the node loop *)
    - move=> z0.
      wp.

      if. (* check the layer index *)

      (* if: layer = 0 *)
      - conseq (: _ ==> _ : >= 1%r). (* bound >= 1, so seq needs no "the facts fail with probability 0" goal *)
        seq 6 : (#pre /\ avail_nodes = rightmost - node) 1%r 1%r 0%r 0%r => //. (* split off the parallelisation branch *)

        (* code before the parallelisation branch: terminates and keeps the facts about node *)
        - conseq (: _ ==> _ : = 1%r).                      (* back to = 1, so the _terminates lemmas apply *)
          wp. call Adrs.adrs_set_key_pair_addr_terminates. (* ADRS: set_key_pair_addr always terminates *)
          call Adrs.adrs_set_type_and_clear_terminates.    (* ADRS: set_type_and_clear always terminates *)
          by auto.

        (* parallelisation branch: terminates and shrinks the variant *)
        - conseq (: _ ==> _ : = 1%r). (* back to = 1, so the _terminates lemmas apply *)

          if. (* check whether enough nodes are available for parallelisation *)

          (* if: >= 8 nodes available, so eight leaves at once: node grows by 8 *)
          - wp. call wots_leaves_x8_terminates. auto. (* XMSS: wots_leaves_x8 always terminates *)
            move=> &hr [[[[h <-] _] ->] h8]. exact (ult_incr8_32 _ _ h h8).

          (* if: < 8 nodes available, so one leaf: node grows by 1 *)
          - wp. call Wots.wots_pkGen_terminates. auto. (* WOTS: wots_pkGen always terminates *)
            move=> &hr [[[[h <-] _] _] _]. exact (ult_incr32 _ _ h).

      (* if: layer > 0 *)
      - conseq (: _ ==> _ : >= 1%r). (* bound >= 1, so seq needs no "the facts fail with probability 0" goal *)
        seq 15 : (#pre /\ avail_nodes = rightmost - node) 1%r 1%r 0%r 0%r => //. (* split off the parallelisation branch *)

        (* code before the parallelisation branch: terminates and keeps the facts about node *)
        - conseq (: _ ==> _ : = 1%r).                   (* back to = 1, so the _terminates lemmas apply *)
          wp. call tree_label_terminates.               (* XMSS: tree_label always terminates *)
          call Adrs.adrs_set_tree_index_terminates.     (* ADRS: adrs_set_tree_index always terminates *)
          call Adrs.adrs_set_tree_height_terminates.    (* ADRS: adrs_set_tree_height always terminates *)
          call Adrs.adrs_set_type_and_clear_terminates. (* ADRS: set_type_and_clear always terminates *)
          wp. call tree_label_terminates.               (* XMSS: tree_label always terminates *)
          by auto.

        (* parallelisation branch: terminates and shrinks the variant *)
        - conseq (: _ ==> _ : = 1%r). (* back to = 1, so the _terminates lemmas apply *)

          if. (* check whether the tree is large enough and enough nodes are available for parallelisation *)

          (* if: >= 4 nodes available, so 4 parents at once: node grows by 4 *)
          - wp. call Hash.H_digests_terminates.  (* HASH: H_digests (the 4 parents) always terminates *)
            wp. call Hash.H_children_terminates. (* HASH: H_children (the children) always terminates *)
            wp. call Hash.H_adrs_terminates.     (* HASH: H_adrs (the addresses) always terminates *)
            auto. move=> &hr [[[[h <-] _] ->] [_ h4]]. exact (ult_incr4_32 _ _ h h4).

          (* if: < 4 nodes available, so one parent: node grows by 1 *)
          - wp. call Hash.H_terminates.             (* HASH: H always terminates *)
            call Misc.copy_nbytes_terminates.       (* MISC: copy_nbytes always terminates *)
            call Misc.copy_nbytes_terminates. auto. (* MISC: copy_nbytes always terminates *)
            move=> &hr [[[[h <-] _] _] _]. exact (ult_incr32 _ _ h).

    (* while: code before the node loop: the node loop stops, and the layer variant shrinks *)
    auto. move=> &hr [[hz hle] <-] /= node0. split.
    - exact ult_stop32.                  (* the node loop stops once its variant is <= 0 *)
    move=> _. split.
    - exact hz.                          (* z is not written, so z <= h' still holds *)
    apply (ule_incr32 _ _ hle).          (* layer grows by one, so the variant shrinks ... *)
    move: hz le9_spx_hp => /=. by smt(). (* ... as z <= h' <= 9 < 2^32 - 1, so layer + 1 does not wrap *)

  (* while: code before the layer loop *)
  wp.
  conseq (: _ ==> _ : >= 1%r).                          (* bound >= 1, so seq needs no "the facts fail with probability 0" goal *)
  seq 10 : (to_uint z <= spx_hp) 1%r 1%r 0%r 0%r => //. (* split off the cache check *)

  (* code before the cache check: only simple assignments *)
  - conseq (: _ ==> _ : = 1%r).
    by auto.

  (* the cache check: terminates and starts the layer loop *)
  conseq (: _ ==> _ : = 1%r). (* back to = 1, so the _terminates lemmas apply *)

  if. (* check whether the tree is large enough for parallelisation *)

  (* if: large enough, so cache the H state *)
  - call Hash.H_state_cache_terminates. (* HASH: H_state_cache always terminates *)
    auto. move=> &hr [hz _]. split.
    - exact hz.                         (* z <= h' holds initially *)
    move=> layer0 _. exact ule_stop32.  (* the layer loop stops once its variant is <= 0 *)

  (* if: too small, so no cache *)
  auto. move=> &hr [hz _]. split.
  - exact hz.                        (* z <= h' holds initially *)
  move=> layer0 _. exact ule_stop32. (* the layer loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: __xmss_node always terminates, for z <= h'. *)
lemma xmss_node_terminates : phoare [M.__xmss_node : to_uint z <= spx_hp ==> true] = 1%r.
proof.
  proc.                                (* replace M.__xmss_node by its body *)
  wp. call xmss_node_inner_terminates. (* XMSS: xmss_node always terminates, for z <= h' *)
  by auto.                             (* z is passed unchanged, so z <= h' still holds *)
qed.

(* (SHA2-192/256) Correctness: if __xmss_node terminates, its result is the
   one of the specification (partial correctness). *)
lemma xmss_node_correct (_sk_seed _pk_seed : bytes) (_i _z : int) (_a : adrs) :
  hoare [ M.__xmss_node :
       to_list skseed = _sk_seed
    /\ cache_ok _pk_seed sha2_state_caches
    /\ to_uint i = _i
    /\ to_uint z = _z
    /\ adrs_of adrs = _a
    /\ 0 <= _z <= R.p.`hp
    /\ 0 <= _i < 2 ^ (R.p.`hp - _z)
    ==>
       slice (to_list res.`1) (R.p.`hp * R.p.`n) ((R.p.`hp + 1) * R.p.`n)
         = xmss_node R.p _sk_seed _i _z _pk_seed _a ].
proof. admit. qed.

(* (SHA2-192/256) Completeness: __xmss_node always terminates, with the
   result of the specification (total correctness: xmss_node_terminates and
   xmss_node_correct together). *)
lemma xmss_node_complete (_sk_seed _pk_seed : bytes) (_i _z : int) (_a : adrs) :
  phoare [ M.__xmss_node :
       to_list skseed = _sk_seed
    /\ cache_ok _pk_seed sha2_state_caches
    /\ to_uint i = _i
    /\ to_uint z = _z
    /\ adrs_of adrs = _a
    /\ 0 <= _z <= R.p.`hp
    /\ 0 <= _i < 2 ^ (R.p.`hp - _z)
    ==>
       slice (to_list res.`1) (R.p.`hp * R.p.`n) ((R.p.`hp + 1) * R.p.`n)
         = xmss_node R.p _sk_seed _i _z _pk_seed _a ] = 1%r.
proof.
  by conseq xmss_node_terminates (xmss_node_correct _sk_seed _pk_seed _i _z _a).
qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 10: xmss_sign(M, SK.seed, idx, PK.seed, ADRS): the WOTS+
   signature of M with leaf idx, followed by the authentication path of idx.

   For SHA2 the procedure also returns the root of the tree (xmss_node at i
   = 0, z = h'), which Algorithm 12 then needs no xmss_pkFromSig for.

   formosa-xmss: TreeSigAuthPathProof.treesig_correct (~ TreeSig.treesig)
   and build_auth_path_correct (~ TreeSig.buildAuthPath). *)

(* (SHA2-192/256) Termination: xmss_sign always terminates. *)
lemma xmss_sign_inner_terminates : islossless M.xmss_sign.
proof.
  proc.                                            (* replace M.xmss_sign by its body *)
  wp. call Wots.wots_sign_terminates.              (* WOTS: wots_sign always terminates *)
  wp. call Adrs.adrs_set_key_pair_addr_terminates. (* ADRS: set_key_pair_addr always terminates *)
  call Adrs.adrs_set_type_and_clear_terminates.    (* ADRS: set_type_and_clear always terminates *)
  wp. call Misc.copy_nbytes_terminates.            (* MISC: copy_nbytes always terminates *)
  wp.

  while (true) (inc - w). (* the copy loop over the words of the authentication path *)

  (* while: code in the copy loop *)
  - move=> z. auto.
    move=> &hr [_ <-] /=. exact lt_incr. (* w grows by one, so the variant shrinks *)

  (* while: code before the copy loop *)
  wp. call xmss_node_terminates.           (* XMSS: xmss_node (the whole tree, z = h') always terminates *)
  auto. split.
  - rewrite W32.of_uintK.                  (* h' fits in 32 bits ... *)
    move: ge0_spx_hp le9_spx_hp. by smt(). (* ... as 0 <= h' <= 9, so z = h' <= h' *)
  move=> _ w0.
  exact lt_stop.                           (* the copy loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: __xmss_sign always terminates. *)
lemma xmss_sign_terminates : islossless M.__xmss_sign.
proof.
  proc.                                (* replace M.__xmss_sign by its body *)
  wp. call xmss_sign_inner_terminates. (* XMSS: xmss_sign always terminates *)
  by auto.                             (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Correctness: if __xmss_sign terminates, its result is the
   one of the specification (partial correctness). *)
lemma xmss_sign_correct (_m _sk_seed _pk_seed : bytes) (_idx : int) (_a : adrs) :
  hoare [ M.__xmss_sign :
       to_list m = _m
    /\ to_list skseed = _sk_seed
    /\ cache_ok _pk_seed sha2_state_caches
    /\ to_uint idx = _idx
    /\ adrs_of adrs = _a
    /\ 0 <= _idx < 2 ^ R.p.`hp
    ==>
       to_list res.`1 = xmss_sign R.p _m _sk_seed _idx _pk_seed _a
    /\ to_list res.`2 = xmss_node R.p _sk_seed 0 R.p.`hp _pk_seed _a ].
proof. admit. qed.

(* (SHA2-192/256) Completeness: __xmss_sign always terminates, with the
   result of the specification (total correctness: xmss_sign_terminates and
   xmss_sign_correct together). *)
lemma xmss_sign_complete (_m _sk_seed _pk_seed : bytes) (_idx : int) (_a : adrs) :
  phoare [ M.__xmss_sign :
       to_list m = _m
    /\ to_list skseed = _sk_seed
    /\ cache_ok _pk_seed sha2_state_caches
    /\ to_uint idx = _idx
    /\ adrs_of adrs = _a
    /\ 0 <= _idx < 2 ^ R.p.`hp
    ==>
       to_list res.`1 = xmss_sign R.p _m _sk_seed _idx _pk_seed _a
    /\ to_list res.`2 = xmss_node R.p _sk_seed 0 R.p.`hp _pk_seed _a ] = 1%r.
proof.
  by conseq xmss_sign_terminates (xmss_sign_correct _m _sk_seed _pk_seed _idx _a).
qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 11: xmss_pkFromSig(idx, SIG_XMSS, M, PK.seed, ADRS): the root
   of the XMSS tree, from the WOTS+ public key of the signature and the
   authentication path.

   formosa-xmss: RootFromSigProof.compute_root_equiv (__new_compute_root_ ~
   ComputeRoot.compute_root) for the authentication path loop, and
   Correctness_WOTS.pk_from_sig_correct for the leaf. *)

(* (SHA2-192/256) Termination: xmss_pkfromsig always terminates. *)
lemma xmss_pkFromSig_inner_terminates : islossless M.xmss_pkfromsig.
proof.
  proc.                                 (* replace M.xmss_pkfromsig by its body *)
  call Misc.copy_nbytes_terminates. wp. (* MISC: copy_nbytes always terminates *)

  while (true) (to_uint (W32.of_int spx_hp) - to_uint k). (* the height loop: one hash per height k < h' *)

  (* while: code in the height loop *)
  - move=> z.
    wp. call Misc.copy_nbytes_terminates. (* MISC: copy_nbytes always terminates *)
    wp. call Hash.H_terminates.           (* HASH: H always terminates *)
    conseq (: _ ==> _ : >= 1%r).          (* bound >= 1, so seq needs no "the facts fail with probability 0" goal *)
    seq 5 : (#pre) 1%r 1%r 0%r 0%r => //. (* split off the order check *)

    (* code before the order check: terminates and keeps the facts about k *)
    - conseq (: _ ==> _ : = 1%r).                    (* back to = 1, so the _terminates lemmas apply *)
      wp. call Adrs.adrs_set_tree_height_terminates. (* ADRS: adrs_set_tree_height always terminates *)
      by auto.

    (* order check: terminates and shrinks the variant *)
    - conseq (: _ ==> _ : = 1%r). (* back to = 1, so the _terminates lemmas apply *)

      if. (* check whether the node is a left or a right child *)

      (* if: left child: the node goes first *)
      - call Misc.copy_nbytes_terminates.                      (* MISC: copy_nbytes always terminates *)
        call Misc.copy_nbytes_terminates.                      (* MISC: copy_nbytes always terminates *)
        call Adrs.adrs_set_tree_index_terminates.              (* ADRS: adrs_set_tree_index always terminates *)
        wp. call Adrs.adrs_get_tree_index_terminates.          (* ADRS: adrs_get_tree_index always terminates *)
        auto. move=> &hr [[h <-] _]. exact (ult_incr32 _ _ h). (* k grows by one, so the variant shrinks *)

      (* if: right child: the authentication node goes first *)
      - call Misc.copy_nbytes_terminates.                      (* MISC: copy_nbytes always terminates *)
        call Misc.copy_nbytes_terminates.                      (* MISC: copy_nbytes always terminates *)
        call Adrs.adrs_set_tree_index_terminates.              (* ADRS: adrs_set_tree_index always terminates *)
        wp. call Adrs.adrs_get_tree_index_terminates.          (* ADRS: adrs_get_tree_index always terminates *)
        auto. move=> &hr [[h <-] _]. exact (ult_incr32 _ _ h). (* k grows by one, so the variant shrinks *)

  (* while: code before the height loop *)
  wp. call Adrs.adrs_set_tree_index_terminates.    (* ADRS: adrs_set_tree_index always terminates *)
  call Adrs.adrs_set_type_and_clear_terminates.    (* ADRS: set_type_and_clear always terminates *)
  wp. call Wots.wots_pkFromSig_terminates.         (* WOTS: wots_pkFromSig always terminates *)
  wp. call Adrs.adrs_set_key_pair_addr_terminates. (* ADRS: set_key_pair_addr always terminates *)
  call Adrs.adrs_set_type_and_clear_terminates.    (* ADRS: set_type_and_clear always terminates *)
  auto. move=> _ _ k0.
  exact ult_stop32.                                (* the height loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: __xmss_pkfromsig always terminates. *)
lemma xmss_pkFromSig_terminates : islossless M.__xmss_pkfromsig.
proof.
  proc.                                     (* replace M.__xmss_pkfromsig by its body *)
  wp. call xmss_pkFromSig_inner_terminates. (* XMSS: xmss_pkfromsig always terminates *)
  by auto.                                  (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Correctness: if __xmss_pkfromsig terminates, its result is
   the one of the specification (partial correctness). *)
lemma xmss_pkFromSig_correct (_idx : int) (_sig _m _pk_seed : bytes) (_a : adrs) :
  hoare [ M.__xmss_pkfromsig :
       to_uint idx = _idx
    /\ to_list sig_xmss = _sig
    /\ to_list m = _m
    /\ cache_ok _pk_seed sha2_state_caches
    /\ adrs_of adrs = _a
    /\ 0 <= _idx < 2 ^ R.p.`hp
    ==>
       to_list res.`1 = xmss_pkFromSig R.p _idx _sig _m _pk_seed _a ].
proof. admit. qed.

(* (SHA2-192/256) Completeness: __xmss_pkfromsig always terminates, with the
   result of the specification (total correctness: xmss_pkFromSig_terminates
   and xmss_pkFromSig_correct together). *)
lemma xmss_pkFromSig_complete (_idx : int) (_sig _m _pk_seed : bytes) (_a : adrs) :
  phoare [ M.__xmss_pkfromsig :
       to_uint idx = _idx
    /\ to_list sig_xmss = _sig
    /\ to_list m = _m
    /\ cache_ok _pk_seed sha2_state_caches
    /\ adrs_of adrs = _a
    /\ 0 <= _idx < 2 ^ R.p.`hp
    ==>
       to_list res.`1 = xmss_pkFromSig R.p _idx _sig _m _pk_seed _a ] = 1%r.
proof.
  by conseq xmss_pkFromSig_terminates (xmss_pkFromSig_correct _idx _sig _m _pk_seed _a).
qed.

end XmssSha2lT.
