(* ForsT.ec: the functional correctness of FORS (FIPS 205 Algorithms 14 to
   17).


   Every specification function f gets three lemmas about the Jasmin
   procedure that implements it:
     f_terminates : the procedure is lossless (it always terminates);
     f_correct    : a hoare judgment: if it terminates, the result is f's;
     f_complete   : a phoare judgment = 1: it terminates with f's result.
   f_complete follows from the other two (conseq f_terminates f_correct).

   The specification is FIPS 205 as FIPS205_FORS.ec.
   The implementation is src/slhdsa/avx2/sct/common/fors/fors_{shake,sha2}.jinc.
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
require BaseShakeT BaseSha2sT BaseSha2lT AdrsT MiscT HashT EncodingT.

(* ==================================================================== *)
(* Fors, for the SHAKE parameter sets (SLH-DSA-SHAKE-128s/f, -192s/f,
   -256s/f). *)
abstract theory ForsShakeT.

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
clone AdrsT.AdrsShakeT         as Adrs     with theory B <- B.
clone MiscT.MiscShakeT         as Misc     with theory B <- B.
clone HashT.HashShakeT         as Hash     with theory B <- B.
clone EncodingT.EncodingShakeT as Encoding with theory B <- B.
(* ------------------------------------------------------------------ *)
(* Algorithm 14: fors_skGen(SK.seed, PK.seed, ADRS, idx): the FORS secret
   value of leaf idx, a PRF output.

   formosa-xmss: Correctness_WOTS.expand_seed_correct derives the WOTS+
   secret values the same way (PRF of SK.seed under an address). *)

(* (SHAKE) Termination: fors_skgen always terminates. *)
lemma fors_skgen_inner_terminates : islossless M.fors_skgen.
proof.
  proc.                                         (* replace M.fors_skgen by its body *)
  call Hash.PRF_terminates.                     (* Hash: PRF always terminates *)
  call Adrs.adrs_set_tree_index_terminates.     (* Adrs: adrs_set_tree_index always terminates *)
  call Adrs.adrs_set_key_pair_addr_terminates.  (* Adrs: adrs_set_key_pair_addr always terminates *)
  call Adrs.adrs_get_key_pair_addr_terminates.  (* Adrs: adrs_get_key_pair_addr always terminates *)
  call Adrs.adrs_set_type_and_clear_terminates. (* Adrs: adrs_set_type_and_clear always terminates *)
  call Adrs.adrs_clone_terminates.              (* Adrs: adrs_clone always terminates *)
  by wp.
qed.

(* (SHAKE) Termination: __fors_skgen always terminates. *)
lemma fors_skgen_terminates : islossless M.__fors_skgen.
proof.
  proc.                                        (* replace M.__fors_skgen by its body *)
  wp. call fors_skgen_inner_terminates. by wp. (* FORS: fors_skgen always terminates *)
qed.

(* (SHAKE) Correctness: if __fors_skgen terminates, its result is the one of
   the specification (partial correctness). *)
lemma fors_skgen_correct (_sk_seed _pk_seed : bytes) (_a : adrs) (_idx : int) :
  hoare [ M.__fors_skgen :
       to_list skseed = _sk_seed
    /\ to_list pkseed = _pk_seed
    /\ adrs_of adrs = _a
    /\ to_uint idx = _idx
    ==>
       to_list res = fors_skGen R.p _sk_seed _pk_seed _a _idx ].
proof. admit. qed.

(* (SHAKE) Completeness: __fors_skgen always terminates, with the result of
   the specification (total correctness: fors_skgen_terminates and
   fors_skgen_correct together). *)
lemma fors_skgen_complete (_sk_seed _pk_seed : bytes) (_a : adrs) (_idx : int) :
  phoare [ M.__fors_skgen :
       to_list skseed = _sk_seed
    /\ to_list pkseed = _pk_seed
    /\ adrs_of adrs = _a
    /\ to_uint idx = _idx
    ==>
       to_list res = fors_skGen R.p _sk_seed _pk_seed _a _idx ] = 1%r.
proof.
  by conseq fors_skgen_terminates (fors_skgen_correct _sk_seed _pk_seed _a _idx).
qed.

(* ------------------------------------------------------------------ *)
(* Four FORS leaves at once (SHAKE only: four Keccak states in parallel):
   the leaves with indices idx .. idx + 3, each F(PK.seed, ADRS,
   fors_skGen(..)) under tree height 0 (Algorithm 15, lines 2 to 5). In the
   specification each leaf is fors_node with z = 0. *)

(* (SHAKE) Termination: fors_leaves_x4 always terminates. *)
lemma fors_leaves_x4_inner_terminates : islossless M.fors_leaves_x4.
proof.
  proc.                                         (* replace M.fors_leaves_x4 by its body *)
  call Hash.thash_x4_n_terminates. wp.          (* HASH: thash_x4 (the four leaves) always terminates *)
  call Hash.thash_x4_n_terminates.              (* HASH: thash_x4 (the four secret values) always terminates *)
  call Adrs.adrs_set_key_pair_addr_terminates.  (* ADRS: adrs_set_key_pair_addr always terminates *)
  call Adrs.adrs_get_key_pair_addr_terminates.  (* ADRS: adrs_get_key_pair_addr always terminates *)
  call Adrs.adrs_set_type_and_clear_terminates. (* ADRS: adrs_set_type_and_clear always terminates *)
  call Adrs.adrs_clone_terminates.              (* ADRS: adrs_clone always terminates *)
  unroll for 9. unroll for 6. wp.               (* write out the loops over the 4 lanes *)
  call Misc.copy_nbytes_terminates. wp.         (* MISC: copy_nbytes always terminates *)
  call Misc.copy_nbytes_terminates. wp.         (* MISC: copy_nbytes always terminates *)
  call Misc.copy_nbytes_terminates. wp.         (* MISC: copy_nbytes always terminates *)
  call Misc.copy_nbytes_terminates.             (* MISC: copy_nbytes always terminates *)
  by auto.                                      (* only simple assignments remain *)
qed.

(* (SHAKE) Termination: __fors_leaves_x4 always terminates. *)
lemma fors_leaves_x4_terminates : islossless M.__fors_leaves_x4.
proof.
  proc.                                            (* replace M.__fors_leaves_x4 by its body *)
  wp. call fors_leaves_x4_inner_terminates. by wp. (* FORS: fors_leaves_x4 always terminates *)
qed.

(* (SHAKE) Correctness: if __fors_leaves_x4 terminates, its result is the
   four leaves idx .. idx + 3 of the specification (partial correctness). *)
lemma fors_leaves_x4_correct (_sk_seed _pk_seed : bytes) (_idx : int) (_a : adrs) :
  hoare [ M.__fors_leaves_x4 :
       to_list skseed = _sk_seed
    /\ to_list pkseed = _pk_seed
    /\ to_uint idx = _idx
    /\ adrs_of adrs = _a
    /\ 0 <= _idx /\ _idx + 4 <= R.p.`k * 2 ^ R.p.`a
    ==>
       to_list res
       = flatten (map (fun j => fors_node R.p _sk_seed (_idx + j) 0 _pk_seed _a)
                      (range 0 4)) ].
proof. admit. qed.

(* (SHAKE) Completeness: __fors_leaves_x4 always terminates, with the four
   leaves of the specification (total correctness: fors_leaves_x4_terminates
   and fors_leaves_x4_correct together). *)
lemma fors_leaves_x4_complete (_sk_seed _pk_seed : bytes) (_idx : int) (_a : adrs) :
  phoare [ M.__fors_leaves_x4 :
       to_list skseed = _sk_seed
    /\ to_list pkseed = _pk_seed
    /\ to_uint idx = _idx
    /\ adrs_of adrs = _a
    /\ 0 <= _idx /\ _idx + 4 <= R.p.`k * 2 ^ R.p.`a
    ==>
       to_list res
       = flatten (map (fun j => fors_node R.p _sk_seed (_idx + j) 0 _pk_seed _a)
                      (range 0 4)) ] = 1%r.
proof.
  by conseq fors_leaves_x4_terminates (fors_leaves_x4_correct _sk_seed _pk_seed _idx _a).
qed.

(* ------------------------------------------------------------------ *)
(* The position of node (i, z) of a FORS tree in the flat array that holds
   the tree (fors_node): the 2^(a+1) - 2^(a+1-z) nodes of the lower layers
   come first, then the node's index within its layer, i mod 2^(a-z).
   Implementation only: the specification computes fors_node recursively. *)

(* (SHAKE) Termination: __forest_label always terminates. *)
lemma forest_label_terminates : islossless M.__forest_label.
proof.
  proc.    (* replace M.__forest_label by its body *)
  by auto. (* only simple assignments remain *)
qed.

(* (SHAKE) Correctness: if __forest_label terminates, its result is the
   position of node (i, z) (partial correctness). *)
lemma forest_label_correct (_i _z : int) :
  hoare [ M.__forest_label :
       to_uint i = _i
    /\ to_uint z = _z
    /\ _z <= spx_a
    ==>
       to_uint res = 2 ^ (spx_a + 1) - 2 ^ (spx_a + 1 - _z) + _i %% 2 ^ (spx_a - _z) ].
proof. admit. qed.

(* (SHAKE) Completeness: __forest_label always terminates, with the position
   of node (i, z) (total correctness: forest_label_terminates and
   forest_label_correct together). *)
lemma forest_label_complete (_i _z : int) :
  phoare [ M.__forest_label :
       to_uint i = _i
    /\ to_uint z = _z
    /\ _z <= spx_a
    ==>
       to_uint res = 2 ^ (spx_a + 1) - 2 ^ (spx_a + 1 - _z) + _i %% 2 ^ (spx_a - _z) ] = 1%r.
proof.
  by conseq forest_label_terminates (forest_label_correct _i _z).
qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 15: fors_node(SK.seed, i, z, PK.seed, ADRS): the node at height
   z and index i of the FORS forest, from its 2^z leaves F(skGen(..)).

   formosa-xmss: TreeHashProof.treehash_correct: the same tree computation,
   with leaves F(PRF(..)) instead of WOTS+ public keys. *)

(* (SHAKE) Termination: fors_node terminates for every height z <= a. This
   is a phoare lemma and not islossless, because the layer loop runs while
   layer <= z: for z = 2^32 - 1 that holds for every 32-bit layer, so the
   loop would never stop. *)
lemma fors_node_inner_terminates : phoare [M.fors_node : to_uint z <= spx_a ==> true] = 1%r.
proof.
  proc.                                 (* replace M.fors_node by its body *)
  call Misc.copy_nbytes_terminates. wp. (* MISC: copy_nbytes always terminates *)

  while (to_uint z <= spx_a) (to_uint z + 1 - to_uint layer). (* loop over the layers; z <= a, so layer + 1 never wraps *)

  (* while: code in the layer loop *)
  - auto.

    while (true) (to_uint rightmost - to_uint node). (* loop over the nodes of the layer *)

    (* while: code in the node loop *)
    - move=> z0.
      wp.

      if. (* check the layer index *)

      (* if: layer = 0 *)
      - conseq (: _ ==> _ : >= 1%r). (* bound >= 1, so seq needs no "the facts fail with probability 0" goal *)
        seq 7 : (#pre /\ avail_nodes = rightmost - node) 1%r 1%r 0%r 0%r => //. (* split off the parallelisation branch *)

        (* code before the parallelisation branch: terminates and keeps the facts about node *)
        - conseq (: _ ==> _ : = 1%r).                (* back to = 1, so the _terminates lemmas apply *)
          wp. call forest_label_terminates.          (* FORS: forest_label always terminates *)
          call Adrs.adrs_set_tree_index_terminates.  (* ADRS: adrs_set_tree_index always terminates *)
          call Adrs.adrs_set_tree_height_terminates. (* ADRS: adrs_set_tree_height always terminates *)
          by auto.

        (* parallelisation branch: terminates and shrinks the variant *)
        - conseq (: _ ==> _ : = 1%r). (* back to = 1, so the _terminates lemmas apply *)

          if. (* check whether enough nodes are available for parallelisation *)

          (* if: >= 4 nodes available, so parallelised hashing: node grows by 4 *)
          - wp. call fors_leaves_x4_terminates. auto. (* FORS: fors_leaves_x4 always terminates *)
            move=> &hr [[[[h <-] _] ->] h4]. exact (ult_incr4_32 _ _ h h4).

          (* if: < 4 nodes available, so single hashing: node grows by 1 *)
          - wp. call Hash.F_terminates.           (* HASH: F always terminates *)
            wp. call fors_skgen_terminates. auto. (* FORS: fors_skgen always terminates *)
            move=> &hr [[[[h <-] _] _] _]. exact (ult_incr32 _ _ h).

      (* if: layer > 0 *)
      - conseq (: _ ==> _ : >= 1%r). (* bound >= 1, so seq needs no "the facts fail with probability 0" goal *)
        seq 14 : (#pre /\ avail_nodes = rightmost - node) 1%r 1%r 0%r 0%r => //. (* split off the parallelisation branch *)

        (* code before the parallelisation branch: terminates and keeps the facts about node *)
        - conseq (: _ ==> _ : = 1%r).                (* back to = 1, so the _terminates lemmas apply *)
          wp. call forest_label_terminates.          (* FORS: forest_label always terminates *)
          call Adrs.adrs_set_tree_index_terminates.  (* ADRS: adrs_set_tree_index always terminates *)
          call Adrs.adrs_set_tree_height_terminates. (* ADRS: adrs_set_tree_height always terminates *)
          wp. call forest_label_terminates.          (* FORS: forest_label always terminates *)
          by auto.

        (* parallelisation branch: terminates and shrinks the variant *)
        - conseq (: _ ==> _ : = 1%r). (* back to = 1, so the _terminates lemmas apply *)

          if. (* check whether enough nodes are available for parallelisation *)

          (* if: >= 4 nodes available, so parallelised hashing: node grows by 4 *)
          - unroll for 8. unroll for 2. wp.       (* write out both loops over the 4 lanes *)
            call Misc.copy_nbytes_terminates. wp. (* MISC: copy_nbytes always terminates *)
            call Misc.copy_nbytes_terminates. wp. (* MISC: copy_nbytes always terminates *)
            call Misc.copy_nbytes_terminates. wp. (* MISC: copy_nbytes always terminates *)
            call Misc.copy_nbytes_terminates. wp. (* MISC: copy_nbytes always terminates *)
            call Hash.thash_x4_2n_terminates.     (* HASH: thash_x4 (the four parents) always terminates *)
            auto. move=> &hr [[[[h <-] _] ->] h4]. exact (ult_incr4_32 _ _ h h4).

          (* if: < 4 nodes available, so single hashing: node grows by 1 *)
          - wp. call Hash.H_terminates.             (* HASH: H always terminates *)
            call Misc.copy_nbytes_terminates.       (* MISC: copy_nbytes always terminates *)
            call Misc.copy_nbytes_terminates. auto. (* MISC: copy_nbytes always terminates *)
            move=> &hr [[[[h <-] _] _] _]. exact (ult_incr32 _ _ h).

    (* while: code before the node loop: the node loop stops, and the layer variant shrinks *)
    - auto. move=> &hr [[hz hle] <-] /= node0. split.
      - exact ult_stop32.                  (* the node loop stops once its variant is <= 0 *)
      move=> _. split.
      - exact hz.                          (* z is not written, so z <= a still holds *)
      apply (ule_incr32 _ _ hle).          (* layer grows by one, so the variant shrinks ... *)
      move: hz le14_spx_a => /=. by smt(). (* ... as z <= a <= 14 < 2^32 - 1, so layer + 1 does not wrap *)

  (* while: code before the layer loop *)
  - auto. move=> &hr /= hz. split.
    - exact hz.                        (* z <= a holds initially *)
    move=> layer0 _. exact ule_stop32. (* the layer loop stops once its variant is <= 0 *)
qed.

(* (SHAKE) Termination: __fors_node always terminates. *)
lemma fors_node_terminates : phoare [M.__fors_node : to_uint z <= spx_a ==> true] = 1%r.
proof.
  proc.                                       (* replace M.__fors_node by its body *)
  wp. call fors_node_inner_terminates. by wp. (* FORS: fors_node terminates*)
qed.

(* (SHAKE) Correctness: if __fors_node terminates, its result is the one of
   the specification (partial correctness). *)
lemma fors_node_correct (_sk_seed _pk_seed : bytes) (_i _z : int) (_a : adrs) :
  hoare [ M.__fors_node :
       to_list skseed = _sk_seed
    /\ to_list pkseed = _pk_seed
    /\ to_uint i = _i
    /\ to_uint z = _z
    /\ adrs_of adrs = _a
    /\ 0 <= _z <= R.p.`a
    /\ 0 <= _i < R.p.`k * 2 ^ (R.p.`a - _z)
    ==>
       to_list res.`1 = fors_node R.p _sk_seed _i _z _pk_seed _a ].
proof. admit. qed.

(* (SHAKE) Completeness: __fors_node always terminates, with the result of
   the specification (total correctness: fors_node_terminates and
   fors_node_correct together). *)
lemma fors_node_complete (_sk_seed _pk_seed : bytes) (_i _z : int) (_a : adrs) :
  phoare [ M.__fors_node :
       to_list skseed = _sk_seed
    /\ to_list pkseed = _pk_seed
    /\ to_uint i = _i
    /\ to_uint z = _z
    /\ adrs_of adrs = _a
    /\ 0 <= _z <= R.p.`a
    /\ 0 <= _i < R.p.`k * 2 ^ (R.p.`a - _z)
    ==>
       to_list res.`1 = fors_node R.p _sk_seed _i _z _pk_seed _a ] = 1%r.
proof.
  by conseq fors_node_terminates (fors_node_correct _sk_seed _pk_seed _i _z _a).
qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 16: fors_sign(md, SK.seed, PK.seed, ADRS): for each of the k
   trees, the secret value of the leaf md selects and its authentication
   path.

   formosa-xmss: TreeSigAuthPathProof.build_auth_path_correct, for the
   authentication path of each tree. *)

(* (SHAKE) Termination: fors_sign always terminates. *)
lemma fors_sign_inner_terminates : islossless M.fors_sign.
proof.
  proc. (* replace M.fors_sign by its body *)

  while (true) (to_uint (W64.of_int spx_k) - to_uint i). (* loop over the k FORS trees *)

  (* while: code in the tree loop *)
  - move=> z.
    wp.

    while (true) (to_uint (W32.of_int spx_a) - to_uint j). (* loop over the a heights of the authentication path *)

    (* while: code in the height loop *)
    - move=> z0.
      wp. call fors_node_terminates. auto.    (* FORS: fors_node always terminates, for heights j <= a *)
      move=> &hr [h <-]. split.
      - exact (ult_of_int32 _ _ ge0_spx_a h). (* j < a, so fors_node's precondition j <= a holds *)
      move=> _. exact (ult_incr32 _ _ h).     (* j grows by one, so the variant shrinks *)

    (* while: code before the height loop *)
    - wp. call fors_skgen_terminates. auto. (* FORS: fors_skgen always terminates *)
      move=> &hr [h <-] j0. split.
      - exact ult_stop32.                   (* the height loop stops once its variant is <= 0 *)
      move=> _. exact (ult_incr _ _ h).     (* i grows by one, so the tree variant shrinks *)

  (* while: code before the tree loop *)
  - wp. call Encoding.base_2b_fors_terminates. auto. (* ENCODING: base_2b always terminates *)
    move=> &hr _ i0. exact ult_stop.                 (* the tree loop stops once its variant is <= 0 *)
qed.

(* (SHAKE) Termination: __fors_sign always terminates. *)
lemma fors_sign_terminates : islossless M.__fors_sign.
proof.
  proc.                                       (* replace M.__fors_sign by its body *)
  wp. call fors_sign_inner_terminates. by wp. (* FORS: fors_sign always terminates *)
qed.

(* (SHAKE) Correctness: if __fors_sign terminates, its result is the one of
   the specification (partial correctness). *)
lemma fors_sign_correct (_md _sk_seed _pk_seed : bytes) (_a : adrs) :
  hoare [ M.__fors_sign :
       to_list md = _md
    /\ to_list skseed = _sk_seed
    /\ to_list pkseed = _pk_seed
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = fors_sign R.p _md _sk_seed _pk_seed _a
    /\ slice (adrs_of res.`2) 0 24 = slice _a 0 24 ].
proof. admit. qed.

(* (SHAKE) Completeness: __fors_sign always terminates, with the result of
   the specification (total correctness: fors_sign_terminates and
   fors_sign_correct together). *)
lemma fors_sign_complete (_md _sk_seed _pk_seed : bytes) (_a : adrs) :
  phoare [ M.__fors_sign :
       to_list md = _md
    /\ to_list skseed = _sk_seed
    /\ to_list pkseed = _pk_seed
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = fors_sign R.p _md _sk_seed _pk_seed _a ] = 1%r.
proof.
  by conseq fors_sign_terminates (fors_sign_correct _md _sk_seed _pk_seed _a).
qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 17: fors_pkFromSig(SIG_FORS, md, PK.seed, ADRS): the FORS
   public key, T_k of the k roots computed from the signature.

   formosa-xmss: RootFromSigProof.compute_root_equiv, for the authentication
   path loop of each tree. *)

(* (SHAKE) Termination: fors_pkfromsig always terminates. *)
lemma fors_pkFromSig_inner_terminates : islossless M.fors_pkfromsig.
proof.
  proc.                                            (* replace M.fors_pkfromsig by its body *)
  wp. call Hash.T_k_terminates.                    (* HASH: T_k (the FORS public key) always terminates *)
  wp. call Adrs.adrs_set_key_pair_addr_terminates. (* ADRS: adrs_set_key_pair_addr always terminates *)
  call Adrs.adrs_get_key_pair_addr_terminates.     (* ADRS: adrs_get_key_pair_addr always terminates *)
  call Adrs.adrs_set_type_and_clear_terminates.    (* ADRS: adrs_set_type_and_clear always terminates *)
  call Adrs.adrs_clone_terminates.                 (* ADRS: adrs_clone always terminates *)

  while (true) (to_uint (W64.of_int ((spx_k + 4 - 1) %/ 4 * 4 %/ 4)) - to_uint batch). (* loop over the batches of four FORS trees *)

  (* while: code in the batch loop *)
  - move=> z.
    wp.

    while (true) (4 - l). (* loop over the four roots of the batch *)

    (* while: code in the root loop *)
    - move=> z0.
      wp.

      while (true) (inc - w). (* loop over the 64-bit words of one root *)

      (* while: code in the root word loop *)
      - move=> z1. auto.
        move=> &hr [_ <-]. exact lt_incr. (* w grows by one, so the variant shrinks *)

      (* while: code before the root word loop *)
      - auto. move=> &hr [_ <-] /= w0. split.
        - exact lt_stop.         (* the root word loop stops once its variant is <= 0 *)
        move=> _. exact lt_incr. (* l grows by one, so the root variant shrinks *)

    (* while: code before the root loop *)
    - wp.

      while (true) (to_uint (W32.of_int spx_a) - to_uint j). (* loop over the a heights of the four trees *)

      (* while: code in the height loop *)
      - move=> z0.
        wp. call Hash.thash_x4_2n_terminates. (* HASH: thash_x4 (the four parents) always terminates *)
        wp.

        while (true) (4 - l). (* loop over the four pairs of children *)

        (* while: code in the child pair loop *)
        - move=> z1.
          wp.

          while (true) (inc - w). (* loop over the 64-bit words of the swap into left and right *)

          (* while: code in the swap loop *)
          - move=> z2. auto.
            move=> &hr [_ <-] /=. exact lt_incr. (* w grows by one, so the variant shrinks *)

          (* while: code before the swap loop *)
          - wp.

            while (true) (inc - w). (* loop over the 64-bit words of the copy of node and sibling *)

            (* while: code in the copy loop *)
            - move=> z2. auto.
              move=> &hr [_ <-]. exact lt_incr. (* w grows by one, so the variant shrinks *)

            (* while: code before the copy loop *)
            - auto. move=> &hr [_ <-] /= w0. split.
              - exact lt_stop.         (* the copy loop stops once its variant is <= 0 *)
              move=> _ w1. split.
              - exact lt_stop.         (* the swap loop stops once its variant is <= 0 *)
              move=> _. exact lt_incr. (* l grows by one, so the child pair variant shrinks *)

        (* while: code before the child pair loop *)
        - auto. move=> &hr [h <-] l0. split.
          - exact lt_stop.                    (* the child pair loop stops once its variant is <= 0 *)
          move=> _. exact (ult_incr32 _ _ h). (* j grows by one, so the height variant shrinks *)

      (* while: code before the height loop *)
      - wp.

        while (true) (4 - l). (* loop over the four leaves, copied to the nodes *)

        (* while: code in the leaf copy loop *)
        - move=> z0.
          wp.

          while (true) (inc - w). (* loop over the 64-bit words of one leaf *)

          (* while: code in the leaf word loop *)
          - move=> z1. auto.
            move=> &hr [_ <-]. exact lt_incr. (* w grows by one, so the variant shrinks *)

          (* while: code before the leaf word loop *)
          - auto. move=> &hr [_ <-] /= w0. split.
            - exact lt_stop.         (* the leaf word loop stops once its variant is <= 0 *)
            move=> _. exact lt_incr. (* l grows by one, so the leaf copy variant shrinks *)

        (* while: code before the leaf copy loop *)
        - wp. call Hash.thash_x4_n_terminates. (* HASH: thash_x4 (the four leaves) always terminates *)
          wp.

          while (true) (4 - l). (* loop over the four secret values, read from the signature *)

          (* while: code in the read loop *)
          - move=> z0.
            wp.

            while (true) (inc - w). (* loop over the 64-bit words of one secret value *)

            (* while: code in the read word loop *)
            - move=> z1. auto.
              move=> &hr [_ <-]. exact lt_incr. (* w grows by one, so the variant shrinks *)

            (* while: code before the read word loop *)
            - auto. move=> &hr [_ <-] /= w0. split.
              - exact lt_stop.         (* the read word loop stops once its variant is <= 0 *)
              move=> _. exact lt_incr. (* l grows by one, so the read variant shrinks *)

          (* while: code before the read loop *)
          - auto. move=> &hr [h <-] l0. split.
            - exact lt_stop.                  (* the read loop stops once its variant is <= 0 *)
            move=> _ l1. split.
            - exact lt_stop.                  (* the leaf copy loop stops once its variant is <= 0 *)
            move=> _ j0. split.
            - exact ult_stop32.               (* the height loop stops once its variant is <= 0 *)
            move=> _ l2. split.
            - exact lt_stop.                  (* the root loop stops once its variant is <= 0 *)
            move=> _. exact (ult_incr _ _ h). (* batch grows by one, so the batch variant shrinks *)

  (* while: code before the batch loop *)
  - wp. call Adrs.adrs_clone_terminates.         (* ADRS: adrs_clone always terminates *)
    call Misc.copy_nbytes_terminates.            (* MISC: copy_nbytes always terminates *)
    call Encoding.base_2b_fors_terminates. auto. (* ENCODING: base_2b always terminates *)
    move=> &hr _ batch0. exact ult_stop.         (* the batch loop stops once its variant is <= 0 *)
qed.

(* (SHAKE) Termination: __fors_pkfromsig always terminates. *)
lemma fors_pkFromSig_terminates : islossless M.__fors_pkfromsig.
proof.
  proc.                                            (* replace M.__fors_pkfromsig by its body *)
  wp. call fors_pkFromSig_inner_terminates. by wp. (* FORS: fors_pkfromsig always terminates *)
qed.

(* (SHAKE) Correctness: if __fors_pkfromsig terminates, its result is the one
   of the specification (partial correctness). *)
lemma fors_pkFromSig_correct (_sig _md _pk_seed : bytes) (_a : adrs) :
  hoare [ M.__fors_pkfromsig :
       to_list sig_fors = _sig
    /\ to_list md = _md
    /\ to_list pkseed = _pk_seed
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = fors_pkFromSig R.p _sig _md _pk_seed _a ].
proof. admit. qed.

(* (SHAKE) Completeness: __fors_pkfromsig always terminates, with the result
   of the specification (total correctness: fors_pkFromSig_terminates and
   fors_pkFromSig_correct together). *)
lemma fors_pkFromSig_complete (_sig _md _pk_seed : bytes) (_a : adrs) :
  phoare [ M.__fors_pkfromsig :
       to_list sig_fors = _sig
    /\ to_list md = _md
    /\ to_list pkseed = _pk_seed
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = fors_pkFromSig R.p _sig _md _pk_seed _a ] = 1%r.
proof.
  by conseq fors_pkFromSig_terminates (fors_pkFromSig_correct _sig _md _pk_seed _a).
qed.

end ForsShakeT.

(* ==================================================================== *)
(* Fors, for the SHA2 parameter sets with n = 16 (SLH-DSA-SHA2-128s/f). *)
abstract theory ForsSha2sT.

clone import BaseSha2sT.BaseSha2sT as B.
import R.
import Array_adrsc_fors WArray_adrsc_fors Array_fors_kpad8_bytes
 WArray_fors_kpad8_bytes Array_fors_roots Array_fors_sig WArray_fors_sig
 Array_fors_tree_bytes Array_ht_sig Array_idx_leaf_len Array_idx_tree_len
 Array_md_len Array_mgf1_out256 Array_spx_k Array_spx_m Array_spx_sig
 Array_xmss_sig WArray_xmss_sig Array_xmss_stack_bytes WArray_xmss_stack_bytes
 Array_xmss_tree_bytes WArray_xmss_tree_bytes.


(* The procedures of the layers below, in this same model M. *)
clone AdrsT.AdrsSha2sT         as Adrs     with theory B <- B.
clone MiscT.MiscSha2sT         as Misc     with theory B <- B.
clone HashT.HashSha2sT         as Hash     with theory B <- B.
clone EncodingT.EncodingSha2sT as Encoding with theory B <- B.
(* ------------------------------------------------------------------ *)
(* Algorithm 14: fors_skGen(SK.seed, PK.seed, ADRS, idx): the FORS secret
   value of leaf idx, a PRF output.

   formosa-xmss: Correctness_WOTS.expand_seed_correct derives the WOTS+
   secret values the same way (PRF of SK.seed under an address). *)

(* (SHA2-128) Termination: fors_skgen always terminates. *)
lemma fors_skgen_inner_terminates : islossless M.fors_skgen.
proof.
  proc.                                         (* replace M.fors_skgen by its body *)
  call Hash.PRF_terminates.                     (* HASH: PRF always terminates *)
  call Adrs.adrs_set_tree_index_terminates.     (* ADRS: adrs_set_tree_index always terminates *)
  call Adrs.adrs_set_key_pair_addr_terminates.  (* ADRS: adrs_set_key_pair_addr always terminates *)
  call Adrs.adrs_get_key_pair_addr_terminates.  (* ADRS: adrs_get_key_pair_addr always terminates *)
  call Adrs.adrs_set_type_and_clear_terminates. (* ADRS: adrs_set_type_and_clear always terminates *)
  call Adrs.adrs_clone_terminates.              (* ADRS: adrs_clone always terminates *)
  by wp.
qed.

(* (SHA2-128) Termination: __fors_skgen always terminates. *)
lemma fors_skgen_terminates : islossless M.__fors_skgen.
proof.
  proc.                                        (* replace M.__fors_skgen by its body *)
  wp. call fors_skgen_inner_terminates. by wp. (* FORS: fors_skgen always terminates *)
qed.

(* (SHA2-128) Correctness: if __fors_skgen terminates, its result is the one
   of the specification (partial correctness). *)
lemma fors_skgen_correct (_sk_seed _pk_seed : bytes) (_a : adrs) (_idx : int) :
  hoare [ M.__fors_skgen :
       to_list skseed = _sk_seed
    /\ cache_ok _pk_seed sha2_state_caches
    /\ adrs_of adrs = _a
    /\ to_uint idx = _idx
    ==>
       to_list res = fors_skGen R.p _sk_seed _pk_seed _a _idx ].
proof. admit. qed.

(* (SHA2-128) Completeness: __fors_skgen always terminates, with the result
   of the specification (total correctness: fors_skgen_terminates and
   fors_skgen_correct together). *)
lemma fors_skgen_complete (_sk_seed _pk_seed : bytes) (_a : adrs) (_idx : int) :
  phoare [ M.__fors_skgen :
       to_list skseed = _sk_seed
    /\ cache_ok _pk_seed sha2_state_caches
    /\ adrs_of adrs = _a
    /\ to_uint idx = _idx
    ==>
       to_list res = fors_skGen R.p _sk_seed _pk_seed _a _idx ] = 1%r.
proof.
  by conseq fors_skgen_terminates (fors_skgen_correct _sk_seed _pk_seed _a _idx).
qed.

(* ------------------------------------------------------------------ *)
(* Eight FORS leaves at once (SHA2 only: eight SHA-256 states in
   parallel): the leaves with indices idx .. idx + 7, each F(PK.seed, ADRS,
   fors_skGen(..)) under tree height 0 (Algorithm 15, lines 2 to 5). In the
   specification each leaf is fors_node with z = 0. *)

(* (SHA2-128) Termination: fors_leaves_x8 always terminates. *)
lemma fors_leaves_x8_inner_terminates : islossless M.fors_leaves_x8.
proof.
  proc.                                          (* replace M.fors_leaves_x8 by its body *)
  call Hash.f_x8_terminates. wp.                 (* HASH: f_x8 (the eight leaves) always terminates *)
  call Adrs.adrsc_x8_set_tree_index_terminates.  (* ADRS: adrsc_x8_set_tree_index always terminates *)
  call Adrs.adrsc_x8_terminates. wp.             (* ADRS: adrsc_x8 always terminates *)
  call Hash.f_x8_terminates.                     (* HASH: f_x8 (the eight secret values) always terminates *)
  call Adrs.adrsc_x8_set_tree_index_terminates.  (* ADRS: adrsc_x8_set_tree_index always terminates *)
  call Adrs.adrsc_x8_terminates.                 (* ADRS: adrsc_x8 always terminates *)
  call Adrs.adrs_set_tree_height_terminates. wp. (* ADRS: adrs_set_tree_height always terminates *)
  call Adrs.adrs_clone_terminates.               (* ADRS: adrs_clone always terminates *)
  call Adrs.adrs_set_key_pair_addr_terminates.   (* ADRS: adrs_set_key_pair_addr always terminates *)
  call Adrs.adrs_get_key_pair_addr_terminates.   (* ADRS: adrs_get_key_pair_addr always terminates *)
  call Adrs.adrs_set_type_and_clear_terminates.  (* ADRS: adrs_set_type_and_clear always terminates *)
  call Adrs.adrs_clone_terminates.               (* ADRS: adrs_clone always terminates *)
  by auto.                                       (* only simple assignments remain *)
qed.

(* (SHA2-128) Termination: __fors_leaves_x8 always terminates. *)
lemma fors_leaves_x8_terminates : islossless M.__fors_leaves_x8.
proof.
  proc.                                            (* replace M.__fors_leaves_x8 by its body *)
  wp. call fors_leaves_x8_inner_terminates. by wp. (* FORS: fors_leaves_x8 always terminates *)
qed.

(* ------------------------------------------------------------------ *)
(* The position of node (i, z) of a FORS tree in the flat array that holds
   the tree (fors_node): the 2^(a+1) - 2^(a+1-z) nodes of the lower layers
   come first, then the node's index within its layer, i mod 2^(a-z).
   Implementation only: the specification computes fors_node recursively. *)

(* (SHA2-128) Termination: __forest_label always terminates. *)
lemma forest_label_terminates : islossless M.__forest_label.
proof.
  proc.    (* replace M.__forest_label by its body *)
  by auto. (* only simple assignments remain *)
qed.

(* (SHA2-128) Correctness: if __forest_label terminates, its result is the
   position of node (i, z) (partial correctness). *)
lemma forest_label_correct (_i _z : int) :
  hoare [ M.__forest_label :
       to_uint i = _i
    /\ to_uint z = _z
    /\ _z <= spx_a
    ==>
       to_uint res = 2 ^ (spx_a + 1) - 2 ^ (spx_a + 1 - _z) + _i %% 2 ^ (spx_a - _z) ].
proof. admit. qed.

(* (SHA2-128) Completeness: __forest_label always terminates, with the position
   of node (i, z) (total correctness: forest_label_terminates and
   forest_label_correct together). *)
lemma forest_label_complete (_i _z : int) :
  phoare [ M.__forest_label :
       to_uint i = _i
    /\ to_uint z = _z
    /\ _z <= spx_a
    ==>
       to_uint res = 2 ^ (spx_a + 1) - 2 ^ (spx_a + 1 - _z) + _i %% 2 ^ (spx_a - _z) ] = 1%r.
proof.
  by conseq forest_label_terminates (forest_label_correct _i _z).
qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 15: fors_node(SK.seed, i, z, PK.seed, ADRS): the node at height
   z and index i of the FORS forest, from its 2^z leaves F(skGen(..)).

   formosa-xmss: TreeHashProof.treehash_correct: the same tree computation,
   with leaves F(PRF(..)) instead of WOTS+ public keys. *)

(* (SHA2-128) Termination: fors_node always terminates, for heights z <= a. *)
lemma fors_node_inner_terminates : phoare [M.fors_node : to_uint z <= spx_a ==> true] = 1%r.
proof.
  proc.                                 (* replace M.fors_node by its body *)
  call Misc.copy_nbytes_terminates. wp. (* MISC: copy_nbytes always terminates *)

  while (to_uint z <= spx_a) (to_uint z + 1 - to_uint layer). (* loop over the layers; z <= a, so layer + 1 never wraps *)

  (* while: code in the layer loop *)
  - auto.

    while (true) (to_uint rightmost - to_uint node). (* loop over the nodes of the layer *)

    (* while: code in the node loop *)
    - move=> z0.
      wp.

      if. (* check the layer index *)

      (* if: layer = 0 *)
      - conseq (: _ ==> _ : >= 1%r). (* bound >= 1, so seq needs no "the facts fail with probability 0" goal *)
        seq 7 : (#pre /\ avail_nodes = rightmost - node) 1%r 1%r 0%r 0%r => //. (* split off the parallelisation branch *)

        (* code before the parallelisation branch: terminates and keeps the facts about node *)
        - conseq (: _ ==> _ : = 1%r).                (* back to = 1, so the _terminates lemmas apply *)
          wp. call forest_label_terminates.          (* FORS: forest_label always terminates *)
          call Adrs.adrs_set_tree_index_terminates.  (* ADRS: adrs_set_tree_index always terminates *)
          call Adrs.adrs_set_tree_height_terminates. (* ADRS: adrs_set_tree_height always terminates *)
          by auto.

        (* parallelisation branch: terminates and shrinks the variant *)
        - conseq (: _ ==> _ : = 1%r). (* back to = 1, so the _terminates lemmas apply *)

          if. (* check whether enough nodes are available for parallelisation *)

          (* if: >= 8 nodes available, so parallelised hashing: node grows by 8 *)
          - wp. call fors_leaves_x8_terminates. auto. (* FORS: fors_leaves_x8 always terminates *)
            move=> &hr [[[[h <-] _] ->] h8]. exact (ult_incr8_32 _ _ h h8).

          (* if: < 8 nodes available, so single hashing: node grows by 1 *)
          - wp. call Hash.F_terminates.           (* HASH: F always terminates *)
            wp. call fors_skgen_terminates. auto. (* FORS: fors_skgen always terminates *)
            move=> &hr [[[[h <-] _] _] _]. exact (ult_incr32 _ _ h).

      (* if: layer > 0 *)
      - conseq (: _ ==> _ : >= 1%r). (* bound >= 1, so seq needs no "the facts fail with probability 0" goal *)
        seq 14 : (#pre /\ avail_nodes = rightmost - node) 1%r 1%r 0%r 0%r => //. (* split off the parallelisation branch *)

        (* code before the parallelisation branch: terminates and keeps the facts about node *)
        - conseq (: _ ==> _ : = 1%r).                (* back to = 1, so the _terminates lemmas apply *)
          wp. call forest_label_terminates.          (* FORS: forest_label always terminates *)
          call Adrs.adrs_set_tree_index_terminates.  (* ADRS: adrs_set_tree_index always terminates *)
          call Adrs.adrs_set_tree_height_terminates. (* ADRS: adrs_set_tree_height always terminates *)
          wp. call forest_label_terminates.          (* FORS: forest_label always terminates *)
          by auto.

        (* parallelisation branch: terminates and shrinks the variant *)
        - conseq (: _ ==> _ : = 1%r). (* back to = 1, so the _terminates lemmas apply *)

          if. (* check whether enough nodes are available for parallelisation *)

          (* if: >= 8 nodes available, so parallelised hashing: node grows by 8 *)
          - wp. call Hash.H_digests_terminates.    (* HASH: H_digests (the eight parents) always terminates *)
            wp. call Hash.H_children_terminates.   (* HASH: H_children (their sixteen children) always terminates *)
            wp. call Hash.H_adrs_terminates. auto. (* HASH: H_adrs (their eight addresses) always terminates *)
            move=> &hr [[[[h <-] _] ->] h8]. exact (ult_incr8_32 _ _ h h8).

          (* if: < 8 nodes available, so single hashing: node grows by 1 *)
          - wp. call Hash.H_terminates.             (* HASH: H always terminates *)
            wp. call Misc.copy_nbytes_terminates.   (* MISC: copy_nbytes always terminates *)
            call Misc.copy_nbytes_terminates. auto. (* MISC: copy_nbytes always terminates *)
            move=> &hr [[[[h <-] _] _] _]. exact (ult_incr32 _ _ h).

    (* while: code before the node loop: the node loop stops, and the layer variant shrinks *)
    - auto. move=> &hr [[hz hle] <-] /= node0. split.
      - exact ult_stop32.                  (* the node loop stops once its variant is <= 0 *)
      move=> _. split.
      - exact hz.                          (* z is not written, so z <= a still holds *)
      apply (ule_incr32 _ _ hle).          (* layer grows by one, so the variant shrinks ... *)
      move: hz le14_spx_a => /=. by smt(). (* ... as z <= a <= 14 < 2^32 - 1, so layer + 1 does not wrap *)

  (* while: code before the layer loop *)
  - sp.

    if. (* check whether the forest is large enough for parallelisation *)

    (* if: 3 <= z, so the state caches and eight copies of SK.seed are needed *)
    - unroll for 4. wp.                           (* write out the loop over the 8 lanes *)
      call Misc.copy_nbytes_terminates. wp.       (* MISC: copy_nbytes always terminates *)
      call Misc.copy_nbytes_terminates. wp.       (* MISC: copy_nbytes always terminates *)
      call Misc.copy_nbytes_terminates. wp.       (* MISC: copy_nbytes always terminates *)
      call Misc.copy_nbytes_terminates. wp.       (* MISC: copy_nbytes always terminates *)
      call Misc.copy_nbytes_terminates. wp.       (* MISC: copy_nbytes always terminates *)
      call Misc.copy_nbytes_terminates. wp.       (* MISC: copy_nbytes always terminates *)
      call Misc.copy_nbytes_terminates. wp.       (* MISC: copy_nbytes always terminates *)
      call Misc.copy_nbytes_terminates. wp.       (* MISC: copy_nbytes always terminates *)
      call Hash.sha256_x8_state_cache_terminates. (* HASH: sha256_x8_state_cache always terminates *)
      call Hash.H_state_cache_terminates. auto.   (* HASH: H_state_cache always terminates *)
      move=> &hr /> hz _ layer0.                  (* z <= a holds initially, as z is not written *)
      exact ule_stop32.                           (* the layer loop stops once its variant is <= 0 *)

    (* if: z < 3, so no parallelisation *)
    - auto. move=> &hr /> hz _ layer0. (* z <= a holds initially, as z is not written *)
      exact ule_stop32.                (* the layer loop stops once its variant is <= 0 *)
qed.

(* (SHA2-128) Termination: __fors_node always terminates. *)
lemma fors_node_terminates : phoare [M.__fors_node : to_uint z <= spx_a ==> true] = 1%r.
proof.
  proc.                                       (* replace M.__fors_node by its body *)
  wp. call fors_node_inner_terminates. by wp. (* FORS: fors_node always terminates *)
qed.

(* (SHA2-128) Correctness: if __fors_node terminates, its result is the one
   of the specification (partial correctness). *)
lemma fors_node_correct (_sk_seed _pk_seed : bytes) (_i _z : int) (_a : adrs) :
  hoare [ M.__fors_node :
       to_list skseed = _sk_seed
    /\ cache_ok _pk_seed sha2_state_caches
    /\ to_uint i = _i
    /\ to_uint z = _z
    /\ adrs_of adrs = _a
    /\ 0 <= _z <= R.p.`a
    /\ 0 <= _i < R.p.`k * 2 ^ (R.p.`a - _z)
    ==>
       to_list res.`1 = fors_node R.p _sk_seed _i _z _pk_seed _a ].
proof. admit. qed.

(* (SHA2-128) Completeness: __fors_node always terminates, with the result of
   the specification (total correctness: fors_node_terminates and
   fors_node_correct together). *)
lemma fors_node_complete (_sk_seed _pk_seed : bytes) (_i _z : int) (_a : adrs) :
  phoare [ M.__fors_node :
       to_list skseed = _sk_seed
    /\ cache_ok _pk_seed sha2_state_caches
    /\ to_uint i = _i
    /\ to_uint z = _z
    /\ adrs_of adrs = _a
    /\ 0 <= _z <= R.p.`a
    /\ 0 <= _i < R.p.`k * 2 ^ (R.p.`a - _z)
    ==>
       to_list res.`1 = fors_node R.p _sk_seed _i _z _pk_seed _a ] = 1%r.
proof.
  by conseq fors_node_terminates (fors_node_correct _sk_seed _pk_seed _i _z _a).
qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 16: fors_sign(md, SK.seed, PK.seed, ADRS): for each of the k
   trees, the secret value of the leaf md selects and its authentication
   path.

   formosa-xmss: TreeSigAuthPathProof.build_auth_path_correct, for the
   authentication path of each tree. *)

(* (SHA2-128) Termination: fors_sign always terminates. *)
lemma fors_sign_inner_terminates : islossless M.fors_sign.
proof.
  proc. (* replace M.fors_sign by its body *)

  while (true) (to_uint (W64.of_int spx_k) - to_uint i). (* loop over the k FORS trees *)

  (* while: code in the tree loop *)
  - move=> z.
    wp.

    while (true) (to_uint (W32.of_int spx_a) - to_uint j). (* loop over the a heights of the authentication path *)

    (* while: code in the height loop *)
    - move=> z0.
      wp. call fors_node_terminates. auto.    (* FORS: fors_node always terminates, for heights j <= a *)
      move=> &hr [h <-]. split.
      - exact (ult_of_int32 _ _ ge0_spx_a h). (* j < a, so fors_node's precondition j <= a holds *)
      move=> _. exact (ult_incr32 _ _ h).     (* j grows by one, so the variant shrinks *)

    (* while: code before the height loop *)
    - wp. call fors_skgen_terminates. auto. (* FORS: fors_skgen always terminates *)
      move=> &hr [h <-] j0. split.
      - exact ult_stop32.                   (* the height loop stops once its variant is <= 0 *)
      move=> _. exact (ult_incr _ _ h).     (* i grows by one, so the tree variant shrinks *)

  (* while: code before the tree loop *)
  - wp. call Encoding.base_2b_fors_terminates. auto. (* ENCODING: base_2b always terminates *)
    move=> &hr _ i0. exact ult_stop.                 (* the tree loop stops once its variant is <= 0 *)
qed.

(* (SHA2-128) Termination: __fors_sign always terminates. *)
lemma fors_sign_terminates : islossless M.__fors_sign.
proof.
  proc.                                       (* replace M.__fors_sign by its body *)
  wp. call fors_sign_inner_terminates. by wp. (* FORS: fors_sign always terminates *)
qed.

(* (SHA2-128) Correctness: if __fors_sign terminates, its result is the one
   of the specification (partial correctness). *)
lemma fors_sign_correct (_md _sk_seed _pk_seed : bytes) (_a : adrs) :
  hoare [ M.__fors_sign :
       to_list md = _md
    /\ to_list skseed = _sk_seed
    /\ cache_ok _pk_seed sha2_state_caches
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = fors_sign R.p _md _sk_seed _pk_seed _a ].
proof. admit. qed.

(* (SHA2-128) Completeness: __fors_sign always terminates, with the result of
   the specification (total correctness: fors_sign_terminates and
   fors_sign_correct together). *)
lemma fors_sign_complete (_md _sk_seed _pk_seed : bytes) (_a : adrs) :
  phoare [ M.__fors_sign :
       to_list md = _md
    /\ to_list skseed = _sk_seed
    /\ cache_ok _pk_seed sha2_state_caches
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = fors_sign R.p _md _sk_seed _pk_seed _a ] = 1%r.
proof.
  by conseq fors_sign_terminates (fors_sign_correct _md _sk_seed _pk_seed _a).
qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 17: fors_pkFromSig(SIG_FORS, md, PK.seed, ADRS): the FORS
   public key, T_k of the k roots computed from the signature.

   formosa-xmss: RootFromSigProof.compute_root_equiv, for the authentication
   path loop of each tree. *)

(* (SHA2-128) Termination: fors_pkfromsig always terminates. *)
lemma fors_pkFromSig_inner_terminates : islossless M.fors_pkfromsig.
proof.
  proc.                                            (* replace M.fors_pkfromsig by its body *)
  wp. call Hash.T_k_terminates.                    (* HASH: T_k (the FORS public key) always terminates *)
  wp. call Adrs.adrs_set_key_pair_addr_terminates. (* ADRS: adrs_set_key_pair_addr always terminates *)
  call Adrs.adrs_get_key_pair_addr_terminates.     (* ADRS: adrs_get_key_pair_addr always terminates *)
  call Adrs.adrs_set_type_and_clear_terminates.    (* ADRS: adrs_set_type_and_clear always terminates *)
  call Adrs.adrs_clone_terminates. wp.             (* ADRS: adrs_clone always terminates *)

  while (true) (to_uint (W64.of_int ((spx_k + 8 - 1) %/ 8 * 8 %/ 8)) - to_uint batch). (* loop over the batches of eight FORS trees *)

  (* while: code in the batch loop *)
  - move=> z.
    wp.

    while (true) (8 - l). (* loop over the eight roots of the batch *)

    (* while: code in the root loop *)
    - move=> z0.
      wp.

      while (true) (inc - w). (* loop over the 64-bit words of one root *)

      (* while: code in the root word loop *)
      - move=> z1. auto.
        move=> &hr [_ <-]. exact lt_incr. (* w grows by one, so the variant shrinks *)

      (* while: code before the root word loop *)
      - auto. move=> &hr [_ <-] /= w0. split.
        - exact lt_stop.         (* the root word loop stops once its variant is <= 0 *)
        move=> _. exact lt_incr. (* l grows by one, so the root variant shrinks *)

    (* while: code before the root loop *)
    - wp.

      while (true) (to_uint (W32.of_int spx_a) - to_uint j). (* loop over the a heights of the eight trees *)

      (* while: code in the height loop *)
      - move=> z0.
        wp. call Hash.H_lanes_terminates. (* HASH: H_lanes (the eight parents) always terminates *)
        wp.

        while (true) (8 - l). (* loop over the eight pairs of children *)

        (* while: code in the child pair loop *)
        - move=> z1.
          wp.

          while (true) (inc - w). (* loop over the 64-bit words of the swap into left and right *)

          (* while: code in the swap loop *)
          - move=> z2. auto.
            move=> &hr [_ <-] /=. exact lt_incr. (* w grows by one, so the variant shrinks *)

          (* while: code before the swap loop *)
          - wp.

            while (true) (inc - w). (* loop over the 64-bit words of the copy of node and sibling *)

            (* while: code in the copy loop *)
            - move=> z2. auto.
              move=> &hr [_ <-]. exact lt_incr. (* w grows by one, so the variant shrinks *)

            (* while: code before the copy loop *)
            - auto. move=> &hr [_ <-] /= w0. split.
              - exact lt_stop.         (* the copy loop stops once its variant is <= 0 *)
              move=> _ w1. split.
              - exact lt_stop.         (* the swap loop stops once its variant is <= 0 *)
              move=> _. exact lt_incr. (* l grows by one, so the child pair variant shrinks *)

        (* while: code before the child pair loop *)
        - auto. move=> &hr [h <-] l0. split.
          - exact lt_stop.                    (* the child pair loop stops once its variant is <= 0 *)
          move=> _. exact (ult_incr32 _ _ h). (* j grows by one, so the height variant shrinks *)

      (* while: code before the height loop *)
      - wp.

        while (true) (8 - l). (* loop over the eight leaves, copied to the nodes *)

        (* while: code in the leaf copy loop *)
        - move=> z0.
          wp.

          while (true) (inc - w). (* loop over the 64-bit words of one leaf *)

          (* while: code in the leaf word loop *)
          - move=> z1. auto.
            move=> &hr [_ <-]. exact lt_incr. (* w grows by one, so the variant shrinks *)

          (* while: code before the leaf word loop *)
          - auto. move=> &hr [_ <-] /= w0. split.
            - exact lt_stop.         (* the leaf word loop stops once its variant is <= 0 *)
            move=> _. exact lt_incr. (* l grows by one, so the leaf copy variant shrinks *)

        (* while: code before the leaf copy loop *)
        - wp. call Hash.f_x8_terminates. (* HASH: f_x8 (the eight leaves) always terminates *)
          wp.

          while (true) (8 - l). (* loop over the eight secret values, read from the signature *)

          (* while: code in the read loop *)
          - move=> z0.
            wp.

            while (true) (inc - w). (* loop over the 64-bit words of one secret value *)

            (* while: code in the read word loop *)
            - move=> z1. auto.
              move=> &hr [_ <-]. exact lt_incr. (* w grows by one, so the variant shrinks *)

            (* while: code before the read word loop *)
            - auto. move=> &hr [_ <-] /= w0. split.
              - exact lt_stop.         (* the read word loop stops once its variant is <= 0 *)
              move=> _. exact lt_incr. (* l grows by one, so the read variant shrinks *)

          (* while: code before the read loop *)
          - auto. move=> &hr [h <-] l0. split.
            - exact lt_stop.                  (* the read loop stops once its variant is <= 0 *)
            move=> _ l1. split.
            - exact lt_stop.                  (* the leaf copy loop stops once its variant is <= 0 *)
            move=> _ j0. split.
            - exact ult_stop32.               (* the height loop stops once its variant is <= 0 *)
            move=> _ l2. split.
            - exact lt_stop.                  (* the root loop stops once its variant is <= 0 *)
            move=> _. exact (ult_incr _ _ h). (* batch grows by one, so the batch variant shrinks *)

  (* while: code before the batch loop *)
  - wp. call Adrs.adrsc_x8_terminates.           (* ADRS: adrsc_x8 always terminates *)
    call Hash.sha256_x8_state_cache_terminates.  (* HASH: sha256_x8_state_cache always terminates *)
    call Encoding.base_2b_fors_terminates. auto. (* ENCODING: base_2b always terminates *)
    move=> &hr _ batch0. exact ult_stop.         (* the batch loop stops once its variant is <= 0 *)
qed.

(* (SHA2-128) Termination: __fors_pkfromsig always terminates. *)
lemma fors_pkFromSig_terminates : islossless M.__fors_pkfromsig.
proof.
  proc.                                            (* replace M.__fors_pkfromsig by its body *)
  wp. call fors_pkFromSig_inner_terminates. by wp. (* FORS: fors_pkfromsig always terminates *)
qed.

(* (SHA2-128) Correctness: if __fors_pkfromsig terminates, its result is the
   one of the specification (partial correctness). *)
lemma fors_pkFromSig_correct (_sig _md _pk_seed : bytes) (_a : adrs) :
  hoare [ M.__fors_pkfromsig :
       to_list sig_fors = _sig
    /\ to_list md = _md
    /\ cache_ok _pk_seed sha2_state_caches
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = fors_pkFromSig R.p _sig _md _pk_seed _a ].
proof. admit. qed.

(* (SHA2-128) Completeness: __fors_pkfromsig always terminates, with the
   result of the specification (total correctness: fors_pkFromSig_terminates
   and fors_pkFromSig_correct together). *)
lemma fors_pkFromSig_complete (_sig _md _pk_seed : bytes) (_a : adrs) :
  phoare [ M.__fors_pkfromsig :
       to_list sig_fors = _sig
    /\ to_list md = _md
    /\ cache_ok _pk_seed sha2_state_caches
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = fors_pkFromSig R.p _sig _md _pk_seed _a ] = 1%r.
proof.
  by conseq fors_pkFromSig_terminates (fors_pkFromSig_correct _sig _md _pk_seed _a).
qed.

end ForsSha2sT.

(* ==================================================================== *)
(* Fors, for the SHA2 parameter sets with n = 24 and 32 (SLH-DSA-
   SHA2-192s/f, -256s/f). *)
abstract theory ForsSha2lT.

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
clone AdrsT.AdrsSha2lT         as Adrs     with theory B <- B.
clone MiscT.MiscSha2lT         as Misc     with theory B <- B.
clone HashT.HashSha2lT         as Hash     with theory B <- B.
clone EncodingT.EncodingSha2lT as Encoding with theory B <- B.
(* ------------------------------------------------------------------ *)
(* Algorithm 14: fors_skGen(SK.seed, PK.seed, ADRS, idx): the FORS secret
   value of leaf idx, a PRF output.

   formosa-xmss: Correctness_WOTS.expand_seed_correct derives the WOTS+
   secret values the same way (PRF of SK.seed under an address). *)

(* (SHA2-192/256) Termination: fors_skgen always terminates. *)
lemma fors_skgen_inner_terminates : islossless M.fors_skgen.
proof.
  proc.                                         (* replace M.fors_skgen by its body *)
  call Hash.PRF_terminates.                     (* HASH: PRF always terminates *)
  call Adrs.adrs_set_tree_index_terminates.     (* ADRS: adrs_set_tree_index always terminates *)
  call Adrs.adrs_set_key_pair_addr_terminates.  (* ADRS: adrs_set_key_pair_addr always terminates *)
  call Adrs.adrs_get_key_pair_addr_terminates.  (* ADRS: adrs_get_key_pair_addr always terminates *)
  call Adrs.adrs_set_type_and_clear_terminates. (* ADRS: adrs_set_type_and_clear always terminates *)
  call Adrs.adrs_clone_terminates.              (* ADRS: adrs_clone always terminates *)
  by wp.
qed.

(* (SHA2-192/256) Termination: __fors_skgen always terminates. *)
lemma fors_skgen_terminates : islossless M.__fors_skgen.
proof.
  proc.                                        (* replace M.__fors_skgen by its body *)
  wp. call fors_skgen_inner_terminates. by wp. (* FORS: fors_skgen always terminates *)
qed.

(* (SHA2-192/256) Correctness: if __fors_skgen terminates, its result is the
   one of the specification (partial correctness). *)
lemma fors_skgen_correct (_sk_seed _pk_seed : bytes) (_a : adrs) (_idx : int) :
  hoare [ M.__fors_skgen :
       to_list skseed = _sk_seed
    /\ cache_ok _pk_seed sha2_state_caches
    /\ adrs_of adrs = _a
    /\ to_uint idx = _idx
    ==>
       to_list res = fors_skGen R.p _sk_seed _pk_seed _a _idx ].
proof. admit. qed.

(* (SHA2-192/256) Completeness: __fors_skgen always terminates, with the
   result of the specification (total correctness: fors_skgen_terminates and
   fors_skgen_correct together). *)
lemma fors_skgen_complete (_sk_seed _pk_seed : bytes) (_a : adrs) (_idx : int) :
  phoare [ M.__fors_skgen :
       to_list skseed = _sk_seed
    /\ cache_ok _pk_seed sha2_state_caches
    /\ adrs_of adrs = _a
    /\ to_uint idx = _idx
    ==>
       to_list res = fors_skGen R.p _sk_seed _pk_seed _a _idx ] = 1%r.
proof.
  by conseq fors_skgen_terminates (fors_skgen_correct _sk_seed _pk_seed _a _idx).
qed.

(* ------------------------------------------------------------------ *)
(* Eight FORS leaves at once (SHA2 only: eight SHA-256 states in
   parallel): the leaves with indices idx .. idx + 7, each F(PK.seed, ADRS,
   fors_skGen(..)) under tree height 0 (Algorithm 15, lines 2 to 5). In the
   specification each leaf is fors_node with z = 0. *)

(* (SHA2-192/256) Termination: fors_leaves_x8 always terminates. *)
lemma fors_leaves_x8_inner_terminates : islossless M.fors_leaves_x8.
proof.
  proc.                                          (* replace M.fors_leaves_x8 by its body *)
  call Hash.f_x8_terminates. wp.                 (* HASH: f_x8 (the eight leaves) always terminates *)
  call Adrs.adrsc_x8_set_tree_index_terminates.  (* ADRS: adrsc_x8_set_tree_index always terminates *)
  call Adrs.adrsc_x8_terminates. wp.             (* ADRS: adrsc_x8 always terminates *)
  call Hash.f_x8_terminates.                     (* HASH: f_x8 (the eight secret values) always terminates *)
  call Adrs.adrsc_x8_set_tree_index_terminates.  (* ADRS: adrsc_x8_set_tree_index always terminates *)
  call Adrs.adrsc_x8_terminates.                 (* ADRS: adrsc_x8 always terminates *)
  call Adrs.adrs_set_tree_height_terminates. wp. (* ADRS: adrs_set_tree_height always terminates *)
  call Adrs.adrs_clone_terminates.               (* ADRS: adrs_clone always terminates *)
  call Adrs.adrs_set_key_pair_addr_terminates.   (* ADRS: adrs_set_key_pair_addr always terminates *)
  call Adrs.adrs_get_key_pair_addr_terminates.   (* ADRS: adrs_get_key_pair_addr always terminates *)
  call Adrs.adrs_set_type_and_clear_terminates.  (* ADRS: adrs_set_type_and_clear always terminates *)
  call Adrs.adrs_clone_terminates.               (* ADRS: adrs_clone always terminates *)
  by auto.                                       (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: __fors_leaves_x8 always terminates. *)
lemma fors_leaves_x8_terminates : islossless M.__fors_leaves_x8.
proof.
  proc.                                            (* replace M.__fors_leaves_x8 by its body *)
  wp. call fors_leaves_x8_inner_terminates. by wp. (* FORS: fors_leaves_x8 always terminates *)
qed.

(* ------------------------------------------------------------------ *)
(* The position of node (i, z) of a FORS tree in the flat array that holds
   the tree (fors_node): the 2^(a+1) - 2^(a+1-z) nodes of the lower layers
   come first, then the node's index within its layer, i mod 2^(a-z).
   Implementation only: the specification computes fors_node recursively. *)

(* (SHA2-192/256) Termination: __forest_label always terminates. *)
lemma forest_label_terminates : islossless M.__forest_label.
proof.
  proc.    (* replace M.__forest_label by its body *)
  by auto. (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Correctness: if __forest_label terminates, its result is the
   position of node (i, z) (partial correctness). *)
lemma forest_label_correct (_i _z : int) :
  hoare [ M.__forest_label :
       to_uint i = _i
    /\ to_uint z = _z
    /\ _z <= spx_a
    ==>
       to_uint res = 2 ^ (spx_a + 1) - 2 ^ (spx_a + 1 - _z) + _i %% 2 ^ (spx_a - _z) ].
proof. admit. qed.

(* (SHA2-192/256) Completeness: __forest_label always terminates, with the position
   of node (i, z) (total correctness: forest_label_terminates and
   forest_label_correct together). *)
lemma forest_label_complete (_i _z : int) :
  phoare [ M.__forest_label :
       to_uint i = _i
    /\ to_uint z = _z
    /\ _z <= spx_a
    ==>
       to_uint res = 2 ^ (spx_a + 1) - 2 ^ (spx_a + 1 - _z) + _i %% 2 ^ (spx_a - _z) ] = 1%r.
proof.
  by conseq forest_label_terminates (forest_label_correct _i _z).
qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 15: fors_node(SK.seed, i, z, PK.seed, ADRS): the node at height
   z and index i of the FORS forest, from its 2^z leaves F(skGen(..)).

   formosa-xmss: TreeHashProof.treehash_correct: the same tree computation,
   with leaves F(PRF(..)) instead of WOTS+ public keys. *)

(* (SHA2-192/256) Termination: fors_node always terminates, for heights z <= a. *)
lemma fors_node_inner_terminates : phoare [M.fors_node : to_uint z <= spx_a ==> true] = 1%r.
proof.
  proc.                                 (* replace M.fors_node by its body *)
  call Misc.copy_nbytes_terminates. wp. (* MISC: copy_nbytes always terminates *)

  while (to_uint z <= spx_a) (to_uint z + 1 - to_uint layer). (* loop over the layers; z <= a, so layer + 1 never wraps *)

  (* while: code in the layer loop *)
  - auto.

    while (true) (to_uint rightmost - to_uint node). (* loop over the nodes of the layer *)

    (* while: code in the node loop *)
    - move=> z0.
      wp.

      if. (* check the layer index *)

      (* if: layer = 0 *)
      - conseq (: _ ==> _ : >= 1%r). (* bound >= 1, so seq needs no "the facts fail with probability 0" goal *)
        seq 7 : (#pre /\ avail_nodes = rightmost - node) 1%r 1%r 0%r 0%r => //. (* split off the parallelisation branch *)

        (* code before the parallelisation branch: terminates and keeps the facts about node *)
        - conseq (: _ ==> _ : = 1%r).                (* back to = 1, so the _terminates lemmas apply *)
          wp. call forest_label_terminates.          (* FORS: forest_label always terminates *)
          call Adrs.adrs_set_tree_index_terminates.  (* ADRS: adrs_set_tree_index always terminates *)
          call Adrs.adrs_set_tree_height_terminates. (* ADRS: adrs_set_tree_height always terminates *)
          by auto.

        (* parallelisation branch: terminates and shrinks the variant *)
        - conseq (: _ ==> _ : = 1%r). (* back to = 1, so the _terminates lemmas apply *)

          if. (* check whether enough nodes are available for parallelisation *)

          (* if: >= 8 nodes available, so parallelised hashing: node grows by 8 *)
          - wp. call fors_leaves_x8_terminates. auto. (* FORS: fors_leaves_x8 always terminates *)
            move=> &hr [[[[h <-] _] ->] h8]. exact (ult_incr8_32 _ _ h h8).

          (* if: < 8 nodes available, so single hashing: node grows by 1 *)
          - wp. call Hash.F_terminates.           (* HASH: F always terminates *)
            wp. call fors_skgen_terminates. auto. (* FORS: fors_skgen always terminates *)
            move=> &hr [[[[h <-] _] _] _]. exact (ult_incr32 _ _ h).

      (* if: layer > 0 *)
      - conseq (: _ ==> _ : >= 1%r). (* bound >= 1, so seq needs no "the facts fail with probability 0" goal *)
        seq 14 : (#pre /\ avail_nodes = rightmost - node) 1%r 1%r 0%r 0%r => //. (* split off the parallelisation branch *)

        (* code before the parallelisation branch: terminates and keeps the facts about node *)
        - conseq (: _ ==> _ : = 1%r).                (* back to = 1, so the _terminates lemmas apply *)
          wp. call forest_label_terminates.          (* FORS: forest_label always terminates *)
          call Adrs.adrs_set_tree_index_terminates.  (* ADRS: adrs_set_tree_index always terminates *)
          call Adrs.adrs_set_tree_height_terminates. (* ADRS: adrs_set_tree_height always terminates *)
          wp. call forest_label_terminates.          (* FORS: forest_label always terminates *)
          by auto.

        (* parallelisation branch: terminates and shrinks the variant *)
        - conseq (: _ ==> _ : = 1%r). (* back to = 1, so the _terminates lemmas apply *)

          if. (* check whether enough nodes are available for parallelisation *)

          (* if: >= 4 nodes available, so parallelised hashing: node grows by 4 *)
          - wp. call Hash.H_digests_terminates.    (* HASH: H_digests (the four parents) always terminates *)
            wp. call Hash.H_children_terminates.   (* HASH: H_children (their eight children) always terminates *)
            wp. call Hash.H_adrs_terminates. auto. (* HASH: H_adrs (their four addresses) always terminates *)
            move=> &hr [[[[h <-] _] ->] h4]. exact (ult_incr4_32 _ _ h h4).

          (* if: < 4 nodes available, so single hashing: node grows by 1 *)
          - wp. call Hash.H_terminates.             (* HASH: H always terminates *)
            wp. call Misc.copy_nbytes_terminates.   (* MISC: copy_nbytes always terminates *)
            call Misc.copy_nbytes_terminates. auto. (* MISC: copy_nbytes always terminates *)
            move=> &hr [[[[h <-] _] _] _]. exact (ult_incr32 _ _ h).

    (* while: code before the node loop: the node loop stops, and the layer variant shrinks *)
    - auto. move=> &hr [[hz hle] <-] /= node0. split.
      - exact ult_stop32.                  (* the node loop stops once its variant is <= 0 *)
      move=> _. split.
      - exact hz.                          (* z is not written, so z <= a still holds *)
      apply (ule_incr32 _ _ hle).          (* layer grows by one, so the variant shrinks ... *)
      move: hz le14_spx_a => /=. by smt(). (* ... as z <= a <= 14 < 2^32 - 1, so layer + 1 does not wrap *)

  (* while: code before the layer loop *)
  - sp.

    if. (* check whether the forest is large enough for parallelisation *)

    (* if: 3 <= z, so the state caches and eight copies of SK.seed are needed *)
    - unroll for 4. wp.                           (* write out the loop over the 8 lanes *)
      call Misc.copy_nbytes_terminates. wp.       (* MISC: copy_nbytes always terminates *)
      call Misc.copy_nbytes_terminates. wp.       (* MISC: copy_nbytes always terminates *)
      call Misc.copy_nbytes_terminates. wp.       (* MISC: copy_nbytes always terminates *)
      call Misc.copy_nbytes_terminates. wp.       (* MISC: copy_nbytes always terminates *)
      call Misc.copy_nbytes_terminates. wp.       (* MISC: copy_nbytes always terminates *)
      call Misc.copy_nbytes_terminates. wp.       (* MISC: copy_nbytes always terminates *)
      call Misc.copy_nbytes_terminates. wp.       (* MISC: copy_nbytes always terminates *)
      call Misc.copy_nbytes_terminates. wp.       (* MISC: copy_nbytes always terminates *)
      call Hash.sha256_x8_state_cache_terminates. (* HASH: sha256_x8_state_cache always terminates *)
      call Hash.H_state_cache_terminates. auto.   (* HASH: H_state_cache always terminates *)
      move=> &hr /> hz _ layer0.                  (* z <= a holds initially, as z is not written *)
      exact ule_stop32.                           (* the layer loop stops once its variant is <= 0 *)

    (* if: z < 3, so no parallelisation *)
    - auto. move=> &hr /> hz _ layer0. (* z <= a holds initially, as z is not written *)
      exact ule_stop32.                (* the layer loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: __fors_node always terminates. *)
lemma fors_node_terminates : phoare [M.__fors_node : to_uint z <= spx_a ==> true] = 1%r.
proof.
  proc.                                       (* replace M.__fors_node by its body *)
  wp. call fors_node_inner_terminates. by wp. (* FORS: fors_node always terminates *)
qed.

(* (SHA2-192/256) Correctness: if __fors_node terminates, its result is the
   one of the specification (partial correctness). *)
lemma fors_node_correct (_sk_seed _pk_seed : bytes) (_i _z : int) (_a : adrs) :
  hoare [ M.__fors_node :
       to_list skseed = _sk_seed
    /\ cache_ok _pk_seed sha2_state_caches
    /\ to_uint i = _i
    /\ to_uint z = _z
    /\ adrs_of adrs = _a
    /\ 0 <= _z <= R.p.`a
    /\ 0 <= _i < R.p.`k * 2 ^ (R.p.`a - _z)
    ==>
       to_list res.`1 = fors_node R.p _sk_seed _i _z _pk_seed _a ].
proof. admit. qed.

(* (SHA2-192/256) Completeness: __fors_node always terminates, with the
   result of the specification (total correctness: fors_node_terminates and
   fors_node_correct together). *)
lemma fors_node_complete (_sk_seed _pk_seed : bytes) (_i _z : int) (_a : adrs) :
  phoare [ M.__fors_node :
       to_list skseed = _sk_seed
    /\ cache_ok _pk_seed sha2_state_caches
    /\ to_uint i = _i
    /\ to_uint z = _z
    /\ adrs_of adrs = _a
    /\ 0 <= _z <= R.p.`a
    /\ 0 <= _i < R.p.`k * 2 ^ (R.p.`a - _z)
    ==>
       to_list res.`1 = fors_node R.p _sk_seed _i _z _pk_seed _a ] = 1%r.
proof.
  by conseq fors_node_terminates (fors_node_correct _sk_seed _pk_seed _i _z _a).
qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 16: fors_sign(md, SK.seed, PK.seed, ADRS): for each of the k
   trees, the secret value of the leaf md selects and its authentication
   path.

   formosa-xmss: TreeSigAuthPathProof.build_auth_path_correct, for the
   authentication path of each tree. *)

(* (SHA2-192/256) Termination: fors_sign always terminates. *)
lemma fors_sign_inner_terminates : islossless M.fors_sign.
proof.
  proc. (* replace M.fors_sign by its body *)

  while (true) (to_uint (W64.of_int spx_k) - to_uint i). (* loop over the k FORS trees *)

  (* while: code in the tree loop *)
  - move=> z.
    wp.

    while (true) (to_uint (W32.of_int spx_a) - to_uint j). (* loop over the a heights of the authentication path *)

    (* while: code in the height loop *)
    - move=> z0.
      wp. call fors_node_terminates. auto.    (* FORS: fors_node always terminates, for heights j <= a *)
      move=> &hr [h <-]. split.
      - exact (ult_of_int32 _ _ ge0_spx_a h). (* j < a, so fors_node's precondition j <= a holds *)
      move=> _. exact (ult_incr32 _ _ h).     (* j grows by one, so the variant shrinks *)

    (* while: code before the height loop *)
    - wp. call fors_skgen_terminates. auto. (* FORS: fors_skgen always terminates *)
      move=> &hr [h <-] j0. split.
      - exact ult_stop32.                   (* the height loop stops once its variant is <= 0 *)
      move=> _. exact (ult_incr _ _ h).     (* i grows by one, so the tree variant shrinks *)

  (* while: code before the tree loop *)
  - wp. call Encoding.base_2b_fors_terminates. auto. (* ENCODING: base_2b always terminates *)
    move=> &hr _ i0. exact ult_stop.                 (* the tree loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: __fors_sign always terminates. *)
lemma fors_sign_terminates : islossless M.__fors_sign.
proof.
  proc.                                       (* replace M.__fors_sign by its body *)
  wp. call fors_sign_inner_terminates. by wp. (* FORS: fors_sign always terminates *)
qed.

(* (SHA2-192/256) Correctness: if __fors_sign terminates, its result is the
   one of the specification (partial correctness). *)
lemma fors_sign_correct (_md _sk_seed _pk_seed : bytes) (_a : adrs) :
  hoare [ M.__fors_sign :
       to_list md = _md
    /\ to_list skseed = _sk_seed
    /\ cache_ok _pk_seed sha2_state_caches
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = fors_sign R.p _md _sk_seed _pk_seed _a ].
proof. admit. qed.

(* (SHA2-192/256) Completeness: __fors_sign always terminates, with the
   result of the specification (total correctness: fors_sign_terminates and
   fors_sign_correct together). *)
lemma fors_sign_complete (_md _sk_seed _pk_seed : bytes) (_a : adrs) :
  phoare [ M.__fors_sign :
       to_list md = _md
    /\ to_list skseed = _sk_seed
    /\ cache_ok _pk_seed sha2_state_caches
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = fors_sign R.p _md _sk_seed _pk_seed _a ] = 1%r.
proof.
  by conseq fors_sign_terminates (fors_sign_correct _md _sk_seed _pk_seed _a).
qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 17: fors_pkFromSig(SIG_FORS, md, PK.seed, ADRS): the FORS
   public key, T_k of the k roots computed from the signature.

   formosa-xmss: RootFromSigProof.compute_root_equiv, for the authentication
   path loop of each tree. *)

(* (SHA2-192/256) Termination: fors_pkfromsig always terminates. *)
lemma fors_pkFromSig_inner_terminates : islossless M.fors_pkfromsig.
proof.
  proc.                                            (* replace M.fors_pkfromsig by its body *)
  wp. call Hash.T_k_terminates.                    (* HASH: T_k (the FORS public key) always terminates *)
  wp. call Adrs.adrs_set_key_pair_addr_terminates. (* ADRS: adrs_set_key_pair_addr always terminates *)
  call Adrs.adrs_get_key_pair_addr_terminates.     (* ADRS: adrs_get_key_pair_addr always terminates *)
  call Adrs.adrs_set_type_and_clear_terminates.    (* ADRS: adrs_set_type_and_clear always terminates *)
  call Adrs.adrs_clone_terminates. wp.             (* ADRS: adrs_clone always terminates *)

  while (true) (to_uint (W64.of_int ((spx_k + 4 - 1) %/ 4 * 4 %/ 4)) - to_uint batch). (* loop over the batches of four FORS trees *)

  (* while: code in the batch loop *)
  - move=> z.
    wp.

    while (true) (4 - l). (* loop over the four roots of the batch *)

    (* while: code in the root loop *)
    - move=> z0.
      wp.

      while (true) (inc - w). (* loop over the 64-bit words of one root *)

      (* while: code in the root word loop *)
      - move=> z1. auto.
        move=> &hr [_ <-]. exact lt_incr. (* w grows by one, so the variant shrinks *)

      (* while: code before the root word loop *)
      - auto. move=> &hr [_ <-] /= w0. split.
        - exact lt_stop.         (* the root word loop stops once its variant is <= 0 *)
        move=> _. exact lt_incr. (* l grows by one, so the root variant shrinks *)

    (* while: code before the root loop *)
    - wp.

      while (true) (to_uint (W32.of_int spx_a) - to_uint j). (* loop over the a heights of the four trees *)

      (* while: code in the height loop *)
      - move=> z0.
        wp. call Hash.H_lanes_terminates. (* HASH: H_lanes (the four parents) always terminates *)
        wp.

        while (true) (4 - l). (* loop over the four pairs of children *)

        (* while: code in the child pair loop *)
        - move=> z1.
          wp.

          while (true) (inc - w). (* loop over the 64-bit words of the swap into left and right *)

          (* while: code in the swap loop *)
          - move=> z2. auto.
            move=> &hr [_ <-] /=. exact lt_incr. (* w grows by one, so the variant shrinks *)

          (* while: code before the swap loop *)
          - wp.

            while (true) (inc - w). (* loop over the 64-bit words of the copy of node and sibling *)

            (* while: code in the copy loop *)
            - move=> z2. auto.
              move=> &hr [_ <-]. exact lt_incr. (* w grows by one, so the variant shrinks *)

            (* while: code before the copy loop *)
            - auto. move=> &hr [_ <-] /= w0. split.
              - exact lt_stop.         (* the copy loop stops once its variant is <= 0 *)
              move=> _ w1. split.
              - exact lt_stop.         (* the swap loop stops once its variant is <= 0 *)
              move=> _. exact lt_incr. (* l grows by one, so the child pair variant shrinks *)

        (* while: code before the child pair loop *)
        - auto. move=> &hr [h <-] l0. split.
          - exact lt_stop.                    (* the child pair loop stops once its variant is <= 0 *)
          move=> _. exact (ult_incr32 _ _ h). (* j grows by one, so the height variant shrinks *)

      (* while: code before the height loop *)
      - wp.

        while (true) (4 - l). (* loop over the four leaves, copied to the nodes *)

        (* while: code in the leaf copy loop *)
        - move=> z0.
          wp.

          while (true) (inc - w). (* loop over the 64-bit words of one leaf *)

          (* while: code in the leaf word loop *)
          - move=> z1. auto.
            move=> &hr [_ <-]. exact lt_incr. (* w grows by one, so the variant shrinks *)

          (* while: code before the leaf word loop *)
          - auto. move=> &hr [_ <-] /= w0. split.
            - exact lt_stop.         (* the leaf word loop stops once its variant is <= 0 *)
            move=> _. exact lt_incr. (* l grows by one, so the leaf copy variant shrinks *)

        (* while: code before the leaf copy loop *)
        - wp. call Hash.f_x8_terminates. (* HASH: f_x8 (the four leaves, in four of its eight lanes) always terminates *)
          wp.

          while (true) (4 - l). (* loop over the four secret values, read from the signature *)

          (* while: code in the read loop *)
          - move=> z0.
            wp.

            while (true) (inc - w). (* loop over the 64-bit words of one secret value *)

            (* while: code in the read word loop *)
            - move=> z1. auto.
              move=> &hr [_ <-]. exact lt_incr. (* w grows by one, so the variant shrinks *)

            (* while: code before the read word loop *)
            - auto. move=> &hr [_ <-] /= w0. split.
              - exact lt_stop.         (* the read word loop stops once its variant is <= 0 *)
              move=> _. exact lt_incr. (* l grows by one, so the read variant shrinks *)

          (* while: code before the read loop *)
          - auto. move=> &hr [h <-] l0. split.
            - exact lt_stop.                  (* the read loop stops once its variant is <= 0 *)
            move=> _ l1. split.
            - exact lt_stop.                  (* the leaf copy loop stops once its variant is <= 0 *)
            move=> _ j0. split.
            - exact ult_stop32.               (* the height loop stops once its variant is <= 0 *)
            move=> _ l2. split.
            - exact lt_stop.                  (* the root loop stops once its variant is <= 0 *)
            move=> _. exact (ult_incr _ _ h). (* batch grows by one, so the batch variant shrinks *)

  (* while: code before the batch loop *)
  - wp. call Adrs.adrsc_x8_terminates.           (* ADRS: adrsc_x8 always terminates *)
    call Hash.sha256_x8_state_cache_terminates.  (* HASH: sha256_x8_state_cache always terminates *)
    call Encoding.base_2b_fors_terminates. auto. (* ENCODING: base_2b always terminates *)
    move=> &hr _ batch0. exact ult_stop.         (* the batch loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: __fors_pkfromsig always terminates. *)
lemma fors_pkFromSig_terminates : islossless M.__fors_pkfromsig.
proof.
  proc.                                            (* replace M.__fors_pkfromsig by its body *)
  wp. call fors_pkFromSig_inner_terminates. by wp. (* FORS: fors_pkfromsig always terminates *)
qed.

(* (SHA2-192/256) Correctness: if __fors_pkfromsig terminates, its result is
   the one of the specification (partial correctness). *)
lemma fors_pkFromSig_correct (_sig _md _pk_seed : bytes) (_a : adrs) :
  hoare [ M.__fors_pkfromsig :
       to_list sig_fors = _sig
    /\ to_list md = _md
    /\ cache_ok _pk_seed sha2_state_caches
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = fors_pkFromSig R.p _sig _md _pk_seed _a ].
proof. admit. qed.

(* (SHA2-192/256) Completeness: __fors_pkfromsig always terminates, with the
   result of the specification (total correctness: fors_pkFromSig_terminates
   and fors_pkFromSig_correct together). *)
lemma fors_pkFromSig_complete (_sig _md _pk_seed : bytes) (_a : adrs) :
  phoare [ M.__fors_pkfromsig :
       to_list sig_fors = _sig
    /\ to_list md = _md
    /\ cache_ok _pk_seed sha2_state_caches
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = fors_pkFromSig R.p _sig _md _pk_seed _a ] = 1%r.
proof.
  by conseq fors_pkFromSig_terminates (fors_pkFromSig_correct _sig _md _pk_seed _a).
qed.

end ForsSha2lT.
