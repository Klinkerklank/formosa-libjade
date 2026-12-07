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
require import SlhdsaRepr.
require BaseShakeT BaseSha2sT BaseSha2lT WotsT.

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

clone WotsT.WotsShakeT as Wots with theory B <- B.

(* ------------------------------------------------------------------ *)
(* The procedures XMSS calls that no earlier file needs: they terminate. *)

(* h' is between 3 and 9, so the tree heights fit in any word. *)
lemma spx_hp_bounds : 3 <= spx_hp <= 9.
proof.
rewrite /spx_hp.                      (* unfold h' to a field of p *)
case: p_family => [|[|[|[|[|]]]]] ->. (* one goal per parameter set *)
- by rewrite /slh_dsa_shake_128s.     (* shake128s: compute *)
- by rewrite /slh_dsa_shake_128f.     (* shake128f: compute *)
- by rewrite /slh_dsa_shake_192s.     (* shake192s: compute *)
- by rewrite /slh_dsa_shake_192f.     (* shake192f: compute *)
- by rewrite /slh_dsa_shake_256s.     (* shake256s: compute *)
- by rewrite /slh_dsa_shake_256f.     (* shake256f: compute *)
qed.

(* thash_x4 on one n-byte block per lane, with each lane's key pair
   address, always terminates: loops of fixed length and one permutation. *)
lemma thash_x4_kp_body_ll : islossless M.thash_x4_n_kp____thash_x4.
proof.
proc.                                 (* replace the procedure by its body *)
while (true) (4 - l).                 (* the copy of the four lanes: variant 4 - l *)
- move=> z.                           (* one lane; z is the variant before it *)
  wp.                                 (* the lane counter *)
  while (true) (inc - k).             (* its n/8 words: variant inc - k *)
  + by move=> z'; auto => /#.         (* one word: the variant decreases *)
  by auto => /#.                      (* the lane: the variant decreases *)
wp.                                   (* the lane counter starts at 0 *)
call Wots.Hash.keccakf1600_avx2x4_ll. (* the permutation terminates *)
while (true) (25 - k).                (* the zero words up to 25: variant 25 - k *)
- by move=> z; auto => /#.            (* one word: the variant decreases *)
wp.                                   (* the padding *)
while (true) (inc - k).               (* the four inputs, word by word: variant inc - k *)
- by move=> z; auto => /#.            (* one word: the variant decreases *)
wp.                                   (* the addresses *)
while (true) (inc - k).               (* PK.seed, word by word: variant inc - k *)
- by move=> z; auto => /#.            (* one word: the variant decreases *)
by auto => /#.                        (* the loops end *)
qed.

(* Its wrapper. *)
lemma thash_x4_kp_ll : islossless M.thash_x4_n_kp__thash_x4.
proof.
proc.                        (* replace the procedure by its body *)
by call thash_x4_kp_body_ll. (* the one call terminates *)
qed.

(* thash_x4 on two n-byte blocks per lane (H on four node pairs) always
   terminates, in the same way. *)
lemma thash_x4_2n_body_ll : islossless M.thash_x4_2n____thash_x4.
proof.
proc.                                 (* replace the procedure by its body *)
while (true) (4 - l).                 (* the copy of the four lanes: variant 4 - l *)
- move=> z.                           (* one lane; z is the variant before it *)
  wp.                                 (* the lane counter *)
  while (true) (inc - k).             (* its n/8 words: variant inc - k *)
  + by move=> z'; auto => /#.         (* one word: the variant decreases *)
  by auto => /#.                      (* the lane: the variant decreases *)
wp.                                   (* the lane counter starts at 0 *)
call Wots.Hash.keccakf1600_avx2x4_ll. (* the permutation terminates *)
while (true) (25 - k).                (* the zero words up to 25: variant 25 - k *)
- by move=> z; auto => /#.            (* one word: the variant decreases *)
wp.                                   (* the padding *)
while (true) (inc - k).               (* the four inputs, word by word: variant inc - k *)
- by move=> z; auto => /#.            (* one word: the variant decreases *)
wp.                                   (* the addresses *)
while (true) (inc - k).               (* PK.seed, word by word: variant inc - k *)
- by move=> z; auto => /#.            (* one word: the variant decreases *)
by auto => /#.                        (* the loops end *)
qed.

(* Its wrapper. *)
lemma thash_x4_2n_ll : islossless M.thash_x4_2n__thash_x4.
proof.
proc.                        (* replace the procedure by its body *)
by call thash_x4_2n_body_ll. (* the one call terminates *)
qed.

(* T_len on four lanes always terminates: the len * n bytes of each lane
   are absorbed in a fixed number of 136-byte blocks. *)
lemma t_len_x4_ll : islossless M.t_len_x4.
proof.
proc.                                 (* replace the procedure by its body *)
while (true) (4 - l).                 (* the copy of the four lanes: variant 4 - l *)
- move=> z.                           (* one lane; z is the variant before it *)
  wp.                                 (* the lane counter *)
  while (true) (inc - k).             (* its n/8 words: variant inc - k *)
  + by move=> z'; auto => /#.         (* one word: the variant decreases *)
  by auto => /#.                      (* the lane: the variant decreases *)
wp.                                   (* the lane counter starts at 0 *)
call Wots.Hash.keccakf1600_avx2x4_ll. (* the last permutation terminates *)
while (true) (4 - l).                 (* the padding of the four lanes: variant 4 - l *)
- by move=> z; auto => /#.            (* one lane: the variant decreases *)
wp.                                   (* the padding constant *)
while (true) (inc - k).               (* the last partial block: variant inc - k *)
- move=> z.                           (* one word; z is the variant before it *)
  wp.                                 (* the word counter *)
  while (true) (4 - l).               (* its four lanes: variant 4 - l *)
  + by move=> z'; auto => /#.         (* one lane: the variant decreases *)
  by auto => /#.                      (* the word: the variant decreases *)
wp.                                   (* the size of the last block *)
while (true) (to_uint (W64.of_int ((spx_len * spx_n - (136 - spx_n - 32)) %/ 136)) - to_uint blk). (* the full blocks: variant (their count) - blk *)
- move=> z.                                                      (* one block; z is the variant before it *)
  wp.                                                            (* the block counter and offset *)
  call Wots.Hash.keccakf1600_avx2x4_ll.                          (* its permutation terminates *)
  while (true) (inc - k).                                        (* its 17 words: variant inc - k *)
  + move=> z'.                                                   (* one word; z' is the variant before it *)
    wp.                                                          (* the word counter *)
    while (true) (4 - l).                                        (* its four lanes: variant 4 - l *)
    * by move=> z''; auto => /#.                                 (* one lane: the variant decreases *)
    by auto => /#.                                               (* the word: the variant decreases *)
  auto => &hr /> hb.                                             (* the block; hb: blk is below the count *)
  smt(W64.ultE W64.to_uintD_small W64.to_uint_cmp W64.to_uint1). (* blk + 1 does not wrap: the variant decreases *)
wp.                                                              (* the first block *)
call Wots.Hash.keccakf1600_avx2x4_ll.                            (* its permutation terminates *)
while (true) (inc - k).                                          (* the inputs in the first block: variant inc - k *)
- move=> z.                                                      (* one word; z is the variant before it *)
  wp.                                                            (* the word counter *)
  while (true) (4 - l).                                          (* its four lanes: variant 4 - l *)
  + by move=> z'; auto => /#.                                    (* one lane: the variant decreases *)
  by auto => /#.                                                 (* the word: the variant decreases *)
wp.                                                              (* the word counter starts at 0 *)
while (true) (4 - l).                                            (* the key pair addresses: variant 4 - l *)
- by move=> z; auto => /#.                                       (* one lane: the variant decreases *)
wp.                                                              (* the lane counter starts at 0 *)
while (true) (4 - k).                                            (* the ADRS words: variant 4 - k *)
- move=> z.                                                      (* one word; z is the variant before it *)
  wp.                                                            (* the word counter *)
  while (true) (4 - l).                                          (* its four lanes: variant 4 - l *)
  + by move=> z'; auto => /#.                                    (* one lane: the variant decreases *)
  by auto => /#.                                                 (* the word: the variant decreases *)
wp.                                                              (* the word counter starts at 0 *)
while (true) (inc - k).                                          (* PK.seed, word by word: variant inc - k *)
- move=> z.                                                      (* one word; z is the variant before it *)
  wp.                                                            (* the word counter *)
  while (true) (4 - l).                                          (* its four lanes: variant 4 - l *)
  + by move=> z'; auto => /#.                                    (* one lane: the variant decreases *)
  by auto => /#.                                                 (* the word: the variant decreases *)
wp.                                                              (* the word counter starts at 0 *)
while (true) (25 - k).                                           (* the zero words up to 25: variant 25 - k *)
- by move=> z; auto => /#.                                       (* one word: the variant decreases *)
auto.                                                            (* the loops end ... *)
smt(W64.ultE).                                                   (* ... the block loop too, at its count *)
qed.

(* The four WOTS+ public keys (leaves) of four key pairs always terminate:
   len chains of w - 1 = 15 steps each, then T_len. *)
lemma wots_leaves_x4_body_ll : islossless M.wots_leaves_x4.
proof.
proc.                                                           (* replace the procedure by its body *)
have hL : to_uint (W32.of_int spx_len) = spx_len.               (* len fits in 32 bits *)
- by rewrite W32.of_uintK modz_small; smt(Wots.spx_len_bounds). (* it is below 2^32 *)
call t_len_x4_ll.                                               (* T_len terminates *)
wp.                                                             (* the last chain counter *)
while (true) (spx_len - to_uint chain).                         (* the chains: variant len - chain *)
- move=> z.                                                     (* one chain; z is the variant before it *)
  wp.                                                           (* the chain counter *)
  while (true) (4 - l).                                         (* the copy of its four ends: variant 4 - l *)
  + move=> z'.                                                  (* one lane; z' is the variant before it *)
    wp.                                                         (* the lane counter *)
    while (true) (inc - w).                                     (* its n/8 words: variant inc - w *)
    * by move=> z''; auto => /#.                                (* one word: the variant decreases *)
    by auto => /#.                                              (* the lane: the variant decreases *)
  wp.                                                           (* the offset of the chain *)
  call thash_x4_kp_ll.                                          (* its last step terminates *)
  while (true) (4 - l).                                         (* its hash address: variant 4 - l *)
  + by move=> z'; auto => /#.                                   (* one lane: the variant decreases *)
  wp.                                                           (* the last hash address *)
  while (true) (14 - to_uint pos).                              (* its steps, two at a time: variant 14 - pos *)
  + move=> z'.                                                  (* two steps; z' is the variant before them *)
    wp.                                                         (* the step counter *)
    call thash_x4_kp_ll.                                        (* the second step terminates *)
    while (true) (4 - l).                                       (* its hash address: variant 4 - l *)
    * by move=> z''; auto => /#.                                (* one lane: the variant decreases *)
    wp.                                                         (* the step counter *)
    call thash_x4_kp_ll.                                        (* the first step terminates *)
    while (true) (4 - l).                                       (* its hash address: variant 4 - l *)
    * by move=> z''; auto => /#.                                (* one lane: the variant decreases *)
    auto => &hr /> hp.                                          (* the steps; hp: pos is below 14 *)
    rewrite W32.ultE /= in hp.                                  (* pos < 14 *)
    by rewrite W32.to_uintD_small /= /#.                        (* pos + 2 does not wrap: the variant decreases *)
  wp.                                                           (* the step counter starts at 0 *)
  call thash_x4_kp_ll.                                          (* the secret value (PRF) terminates *)
  while (true) (4 - l).                                         (* its chain address: variant 4 - l *)
  + by move=> z'; auto => /#.                                   (* one lane: the variant decreases *)
  auto => &hr /> hc.                                            (* the chain; hc: chain is below len *)
  have hc1 : to_uint (chain{hr} + W32.one) = to_uint chain{hr} + 1. (* chain + 1 does not wrap *)
  - by rewrite W32.to_uintD_small /=; smt(W32.ultE W32.to_uint_cmp Wots.spx_len_bounds). (* chain + 1 <= len < 2^32 *)
  move=> l0; split => [/# | _ p].          (* the inner loops end ... *)
  split => [| /#].                         (* ... and the variant decreases *)
  by rewrite W32.ultE /= /#.               (* the step loop ends at 14 *)
wp.                                        (* the chain counter starts at 0 *)
while (true) (4 - l).                      (* the key pair addresses: variant 4 - l *)
- by move=> z; auto => /#.                 (* one lane: the variant decreases *)
wp.                                        (* the lane counter starts at 0 *)
call Wots.Adrs.setTypeAndClear_terminates. (* the WOTS_PK address *)
call Wots.Adrs.adrs_clone_ll.              (* ... from ADRS *)
call Wots.Adrs.setTypeAndClear_terminates. (* the WOTS_PRF address *)
call Wots.Adrs.adrs_clone_ll.              (* ... from ADRS *)
call Wots.Adrs.setTypeAndClear_terminates. (* the WOTS_HASH address *)
call Wots.Adrs.adrs_clone_ll.              (* ... from ADRS *)
while (true) (4 - l).                      (* SK.seed in four lanes: variant 4 - l *)
- move=> z.                                (* one lane; z is the variant before it *)
  wp.                                      (* the lane counter *)
  call Wots.Hash.copy_nbytes_ll.           (* the copy terminates *)
  by auto => /#.                           (* the lane: the variant decreases *)
wp.                                        (* the lane counter starts at 0 *)
call Wots.Hash.copy_nbytes_ll.             (* the copy of PK.seed terminates *)
auto.                                      (* the loops end ... *)
smt(W32.ultE).                             (* ... the chain loop too, at len *)
qed.

(* Its wrapper. *)
lemma wots_leaves_x4_ll : islossless M.__wots_leaves_x4.
proof.
proc.                                 (* replace the procedure by its body *)
wp.                                   (* the copy of the result *)
by call wots_leaves_x4_body_ll; auto. (* the one call terminates *)
qed.

(* The label of a tree node is straight-line code. *)
lemma tree_label_ll : islossless M.__tree_label.
proof.
by proc; auto. (* straight-line code *)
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

(* The tree of the procedure: for every height layer = 0 .. z, the nodes
   from node = 2^(z - layer) * i up to rightmost, four at a time while four
   are left. It terminates when z <= h' (for z = 2^32 - 1 the 32-bit test
   layer <= z would always hold). *)
lemma xmss_node_body_ll : phoare [M.xmss_node : to_uint z <= spx_hp ==> true] = 1%r.
proof.
proc.                          (* replace the procedure by its body *)
have hH := spx_hp_bounds.      (* 3 <= h' <= 9 *)
call Wots.Hash.copy_nbytes_ll. (* the copy of the root terminates *)
wp.                            (* after the heights *)
while (to_uint z <= spx_hp /\ to_uint layer <= to_uint z + 1) (to_uint z + 1 - to_uint layer). (* the heights: variant z + 1 - layer *)
- move=> v. (* one height; v is the variant before it *)
  wp.       (* the height counter *)
  while (to_uint z <= spx_hp /\ to_uint layer <= to_uint z /\ to_uint z + 1 - to_uint layer = v) (to_uint rightmost - to_uint node). (* its nodes: variant rightmost - node *)
  + move=> v'. (* one step; v' is the variant before it *)
    wp.        (* the node counter *)
    if.        (* leaves (height 0) or inner nodes *)
    * seq 6 : ((to_uint z <= spx_hp /\ to_uint layer <= to_uint z /\ to_uint z + 1 - to_uint layer = v) /\ node \ult rightmost /\ to_uint rightmost - to_uint node = v' /\ avail_nodes = rightmost - node). (* leaves: up to the branch on four *)
      - wp.                                          (* no fact needed: the addresses ... *)
        call (: true).                               (* ... the key pair address *)
        - by auto.                                   (* (straight-line) *)
        call (: true).                               (* ... the type *)
        - by auto.                                   (* (straight-line) *)
        by auto.                                     (* the counts *)
      - wp.                                          (* the counts *)
        call Wots.Adrs.setKeyPairAddress_terminates. (* the key pair address terminates *)
        call Wots.Adrs.setTypeAndClear_terminates.   (* the type terminates *)
        by auto.                                     (* the facts hold *)
      - if.                                          (* four leaves at once, or one *)
        + wp.                                        (* node + 3, then + 1 *)
          call wots_leaves_x4_ll.                    (* the four leaves terminate *)
          auto => &hr /> hz hl hn ha.                (* ha: four nodes are left *)
          rewrite W32.ultE in hn.                    (* node < rightmost *)
          rewrite W32.uleE /= W32.to_uintB 1:W32.uleE 1:/# in ha. (* 4 <= rightmost - node *)
          rewrite W32.to_uintD_small. (* node + 4 does not wrap ... *)
          - by have := W32.to_uint_cmp rightmost{hr}; rewrite W32.of_uintK /=; smt(). (* ... as it is at most rightmost *)
          by rewrite W32.of_uintK /= /#. (* the variant decreases by 4 *)
        wp.                              (* node + 1 *)
        call Wots.wots_pkGen_terminates. (* the one leaf terminates *)
        auto => &hr /> hz hl hn _.       (* hn: node < rightmost *)
        rewrite W32.ultE in hn.          (* as integers *)
        rewrite W32.to_uintD_small.      (* node + 1 does not wrap ... *)
        - by have := W32.to_uint_cmp rightmost{hr}; rewrite W32.to_uint1 /=; smt(). (* ... as it is at most rightmost *)
        by rewrite W32.to_uint1 /#. (* the variant decreases by 1 *)
      - hoare.                      (* the facts hold surely *)
        wp.                         (* the counts *)
        call (: true).              (* the key pair address *)
        - by auto.                  (* (straight-line) *)
        call (: true).              (* the type *)
        - by auto.                  (* (straight-line) *)
        by auto.                    (* the facts hold *)
      by [].                        (* probability 1 *)
    seq 15 : ((to_uint z <= spx_hp /\ to_uint layer <= to_uint z /\ to_uint z + 1 - to_uint layer = v) /\ node \ult rightmost /\ to_uint rightmost - to_uint node = v' /\ avail_nodes = rightmost - node). (* inner nodes: up to the branch on four *)
    - wp.                                        (* no fact needed: the addresses and labels *)
      call (: true); 1: by auto.                 (* the label of the node *)
      call (: true); 1: by auto.                 (* its tree index *)
      call (: true); 1: by auto.                 (* its tree height *)
      call (: true); 1: by auto.                 (* the type *)
      wp.                                        (* the offset of the children *)
      call (: true); 1: by auto.                 (* the label of the left child *)
      by auto.                                   (* the copies *)
    - wp.                                        (* the counts *)
      call tree_label_ll.                        (* the label of the node terminates *)
      call Wots.Adrs.setTreeIndex_terminates.    (* its tree index terminates *)
      call Wots.Adrs.setTreeHeight_terminates.   (* its tree height terminates *)
      call Wots.Adrs.setTypeAndClear_terminates. (* the type terminates *)
      wp.                                        (* the offset of the children *)
      call tree_label_ll.                        (* the label of the left child terminates *)
      by auto.                                   (* the facts hold *)
    - if.                                        (* four parents at once, or one *)
      + wp.                                      (* node + 3, then + 1 *)
        while ((to_uint z <= spx_hp /\ to_uint layer <= to_uint z /\ to_uint z + 1 - to_uint layer = v) /\ node \ult rightmost /\ to_uint rightmost - to_uint node = v' /\ W32.of_int 4 \ule rightmost - node) (4 - j). (* the copy of the four parents: variant 4 - j *)
        * move=> v''.                    (* one parent; v'' is the variant before it *)
          wp.                            (* the parent counter *)
          call Wots.Hash.copy_nbytes_ll. (* its copy terminates *)
          by auto => /#.                 (* the variant decreases *)
        wp.                              (* the parent counter starts at 0 *)
        call thash_x4_2n_ll.             (* the four parents (H) terminate *)
        wp.                              (* the children *)
        while ((to_uint z <= spx_hp /\ to_uint layer <= to_uint z /\ to_uint z + 1 - to_uint layer = v) /\ node \ult rightmost /\ to_uint rightmost - to_uint node = v' /\ W32.of_int 4 \ule rightmost - node) (4 - j). (* their addresses: variant 4 - j *)
        * by move=> v''; auto => /#.                            (* one parent: the variant decreases *)
        auto => &hr /> hz hl hn ha.                             (* ha: four nodes are left *)
        rewrite W32.ultE in hn.                                 (* node < rightmost *)
        rewrite W32.uleE /= W32.to_uintB 1:W32.uleE 1:/# in ha. (* 4 <= rightmost - node *)
        move=> j0; split => [/# | _ j1]; split => [/# | _].     (* the address and copy loops end *)
        rewrite W32.to_uintD_small.                             (* node + 4 does not wrap ... *)
        - by have := W32.to_uint_cmp rightmost{hr}; rewrite W32.of_uintK /=; smt(). (* ... as it is at most rightmost *)
        by rewrite W32.of_uintK /= /#. (* the variant decreases by 4 *)
      wp.                              (* node + 1 *)
      call Wots.Hash.H_terminates.     (* the one parent (H) terminates *)
      call Wots.Hash.copy_nbytes_ll.   (* the right child copy terminates *)
      call Wots.Hash.copy_nbytes_ll.   (* the left child copy terminates *)
      auto => &hr /> hz hl hn _.       (* hn: node < rightmost *)
      rewrite W32.ultE in hn.          (* as integers *)
      rewrite W32.to_uintD_small.      (* node + 1 does not wrap ... *)
      - by have := W32.to_uint_cmp rightmost{hr}; rewrite W32.to_uint1 /=; smt(). (* ... as it is at most rightmost *)
      by rewrite W32.to_uint1 /#. (* the variant decreases by 1 *)
    - hoare.                      (* the facts hold surely *)
      wp.                         (* the counts *)
      call (: true); 1: by auto.  (* the label of the node *)
      call (: true); 1: by auto.  (* its tree index *)
      call (: true); 1: by auto.  (* its tree height *)
      call (: true); 1: by auto.  (* the type *)
      wp.                         (* the offset of the children *)
      call (: true); 1: by auto.  (* the label of the left child *)
      by auto.                    (* the facts hold *)
    by [].                        (* probability 1 *)
  auto => &hr /> hz _ hl.         (* the first and last node of the height *)
  rewrite W32.uleE in hl.         (* layer <= z *)
  have hl1 : to_uint (layer{hr} + W32.one) = to_uint layer{hr} + 1. (* layer + 1 does not wrap ... *)
  - by rewrite W32.to_uintD_small W32.to_uint1 //=; smt(). (* ... as z <= 9 *)
  rewrite hl1 /=.                                          (* the variant decreases *)
  split; 1: smt().                                         (* the invariant at the first node *)
  move=> n; split; 2: smt().                               (* the next height *)
  by rewrite W32.ultE /#.                                  (* the nodes end at rightmost *)
auto => &hr /> hz.                                         (* layer = 0 *)
split; 1: smt(W32.to_uint_cmp).                            (* the invariant holds *)
by move=> l _ hl; rewrite W32.uleE /#.                     (* the heights end after z *)
qed.

(* Termination: __xmss_node terminates for every height z <= h' (all its
   calls); for z = 2^32 - 1 it would not. *)
lemma xmss_node_terminates : phoare [M.__xmss_node : to_uint z <= spx_hp ==> true] = 1%r.
proof.
proc.                   (* replace the procedure by its body *)
wp.                     (* the copies of the results *)
call xmss_node_body_ll. (* the one call terminates *)
by auto.                (* z is passed on *)
qed.

(* Correctness: if __xmss_node terminates, its result is the one of the
   specification (partial correctness). *)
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

(* Completeness: __xmss_node always terminates, with the result of the
   specification (total correctness: xmss_node_terminates and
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
proof. by conseq xmss_node_terminates (xmss_node_correct _sk_seed _pk_seed _i _z _a). qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 10: xmss_sign(M, SK.seed, idx, PK.seed, ADRS): the WOTS+
   signature of M with leaf idx, followed by the authentication path of idx.

   For SHA2 the procedure also returns the root of the tree (xmss_node at i
   = 0, z = h'), which Algorithm 12 then needs no xmss_pkFromSig for.

   formosa-xmss: TreeSigAuthPathProof.treesig_correct (~ TreeSig.treesig)
   and build_auth_path_correct (~ TreeSig.buildAuthPath). *)

(* The authentication path (heights j = 0 .. h' - 1, each an xmss_node
   with z = j <= h') and the WOTS+ signature always terminate. *)
lemma xmss_sign_body_ll : islossless M.xmss_sign.
proof.
proc.                                                       (* replace the procedure by its body *)
have hH := spx_hp_bounds.                                   (* 3 <= h' <= 9 *)
have hh : to_uint (W32.of_int spx_hp) = spx_hp.             (* h' fits in 32 bits *)
- by rewrite W32.of_uintK modz_small; smt().                (* it is below 2^32 *)
wp.                                                         (* the copy of the WOTS+ signature *)
call Wots.wots_sign_terminates.                             (* the WOTS+ signature terminates *)
wp.                                                         (* its part of the signature *)
call Wots.Adrs.setKeyPairAddress_terminates.                (* the key pair address terminates *)
call Wots.Adrs.setTypeAndClear_terminates.                  (* the type terminates *)
wp.                                                         (* after the path *)
while (to_uint j <= spx_hp) (spx_hp - to_uint j).           (* the heights: variant h' - j *)
- move=> v.                                                 (* one height; v is the variant before it *)
  wp.                                                       (* the counters and the copy *)
  call xmss_node_terminates.                                (* the node at height j < h' terminates *)
  auto => &hr /> _ hj.                                      (* hj: j < h' *)
  rewrite W32.ultE hh in hj.                                (* as integers *)
  have hj1 : to_uint (j{hr} + W32.one) = to_uint j{hr} + 1. (* j + 1 does not wrap *)
  - by rewrite W32.to_uintD_small W32.to_uint1 //=; smt().  (* j + 1 <= h' < 2^32 *)
  smt().                                                    (* the precondition, the invariant and the variant *)
auto => &hr /=.                                             (* j = 0 *)
split; 1: smt().                                            (* the invariant holds *)
by move=> j _ hj; rewrite W32.ultE hh /#.                   (* the loop ends at h' *)
qed.

(* Termination: __xmss_sign always terminates. *)
lemma xmss_sign_terminates : islossless M.__xmss_sign.
proof.
proc.                            (* replace the procedure by its body *)
wp.                              (* the copies of the results *)
by call xmss_sign_body_ll; auto. (* the one call terminates *)
qed.

(* Correctness: if __xmss_sign terminates, its result is the one of the
   specification (partial correctness). *)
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

(* Completeness: __xmss_sign always terminates, with the result of the
   specification (total correctness: xmss_sign_terminates and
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
proof. by conseq xmss_sign_terminates (xmss_sign_correct _m _sk_seed _pk_seed _idx _a). qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 11: xmss_pkFromSig(idx, SIG_XMSS, M, PK.seed, ADRS): the root
   of the XMSS tree, from the WOTS+ public key of the signature and the
   authentication path.

   formosa-xmss: RootFromSigProof.compute_root_equiv (__new_compute_root_ ~
   ComputeRoot.compute_root) for the authentication path loop, and
   Correctness_WOTS.pk_from_sig_correct for the leaf. *)

(* The WOTS+ public key and the h' steps up the authentication path always
   terminate. *)
lemma xmss_pkfromsig_body_ll : islossless M.xmss_pkfromsig.
proof.
proc.                                             (* replace the procedure by its body *)
have hH := spx_hp_bounds.                         (* 3 <= h' <= 9 *)
have hh : to_uint (W32.of_int spx_hp) = spx_hp.   (* h' fits in 32 bits *)
- by rewrite W32.of_uintK modz_small; smt().      (* it is below 2^32 *)
call Wots.Hash.copy_nbytes_ll.                    (* the copy of the root terminates *)
wp.                                               (* after the path *)
while (to_uint k <= spx_hp) (spx_hp - to_uint k). (* the heights: variant h' - k *)
- move=> v.                                       (* one height; v is the variant before it *)
  wp.                                             (* the counters *)
  call Wots.Hash.copy_nbytes_ll.                  (* the copy of the parent terminates *)
  wp.                                             (* its copy *)
  call Wots.Hash.H_terminates.                    (* the parent (H) terminates *)
  seq 5 : (to_uint k <= spx_hp /\ k \ult W32.of_int spx_hp /\ spx_hp - to_uint k = v). (* up to the branch on the side *)
  + wp.                                                         (* no fact needed: the tree height *)
    call (: true); 1: by auto.                                  (* (straight-line) *)
    by auto.                                                    (* the side *)
  + wp.                                                         (* the side *)
    call Wots.Adrs.setTreeHeight_terminates.                    (* the tree height terminates *)
    by auto.                                                    (* the facts hold *)
  + if.                                                         (* the node is a left or a right child *)
    * call Wots.Hash.copy_nbytes_ll.                            (* the right input terminates *)
      call Wots.Hash.copy_nbytes_ll.                            (* the left input terminates *)
      call Wots.Adrs.setTreeIndex_terminates.                   (* the tree index terminates *)
      wp.                                                       (* the parent index *)
      call Wots.Adrs.getTreeIndex_terminates.                   (* the tree index read terminates *)
      auto => &hr /> _ hk.                                      (* hk: k < h' *)
      rewrite W32.ultE hh in hk.                                (* as integers *)
      have hk1 : to_uint (k{hr} + W32.one) = to_uint k{hr} + 1. (* k + 1 does not wrap *)
      - by rewrite W32.to_uintD_small W32.to_uint1 //=; smt().  (* k + 1 <= h' < 2^32 *)
      smt().                                                    (* the invariant and the variant *)
    call Wots.Hash.copy_nbytes_ll.                              (* the right input terminates *)
    call Wots.Hash.copy_nbytes_ll.                              (* the left input terminates *)
    call Wots.Adrs.setTreeIndex_terminates.                     (* the tree index terminates *)
    wp.                                                         (* the parent index *)
    call Wots.Adrs.getTreeIndex_terminates.                     (* the tree index read terminates *)
    auto => &hr /> _ hk.                                        (* hk: k < h' *)
    rewrite W32.ultE hh in hk.                                  (* as integers *)
    have hk1 : to_uint (k{hr} + W32.one) = to_uint k{hr} + 1.   (* k + 1 does not wrap *)
    - by rewrite W32.to_uintD_small W32.to_uint1 //=; smt().    (* k + 1 <= h' < 2^32 *)
    smt().                                                      (* the invariant and the variant *)
  + hoare.                                                      (* the facts hold surely *)
    wp.                                                         (* the side *)
    call (: true); 1: by auto.                                  (* the tree height *)
    by auto.                                                    (* the facts hold *)
  by [].                                                        (* probability 1 *)
wp.                                                             (* the path starts at the leaf *)
call Wots.Adrs.setTreeIndex_terminates.                         (* the tree index terminates *)
call Wots.Adrs.setTypeAndClear_terminates.                      (* the type terminates *)
wp.                                                             (* after the WOTS+ public key *)
call Wots.wots_pkFromSig_terminates.                            (* the WOTS+ public key terminates *)
wp.                                                             (* its part of the signature *)
call Wots.Adrs.setKeyPairAddress_terminates.                    (* the key pair address terminates *)
call Wots.Adrs.setTypeAndClear_terminates.                      (* the type terminates *)
auto => &hr /=.                                                 (* k = 0 *)
split; 1: smt().                                                (* the invariant holds *)
by move=> k _ hk; rewrite W32.ultE hh /#.                       (* the loop ends at h' *)
qed.

(* Termination: __xmss_pkfromsig always terminates. *)
lemma xmss_pkFromSig_terminates : islossless M.__xmss_pkfromsig.
proof.
proc.                                 (* replace the procedure by its body *)
wp.                                   (* the copies of the results *)
by call xmss_pkfromsig_body_ll; auto. (* the one call terminates *)
qed.

(* Correctness: if __xmss_pkfromsig terminates, its result is the one of the
   specification (partial correctness). *)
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

(* Completeness: __xmss_pkfromsig always terminates, with the result of the
   specification (total correctness: xmss_pkFromSig_terminates and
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
proof. by conseq xmss_pkFromSig_terminates (xmss_pkFromSig_correct _idx _sig _m _pk_seed _a). qed.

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

clone WotsT.WotsSha2sT as Wots with theory B <- B.

(* ------------------------------------------------------------------ *)
(* The procedures XMSS calls that no earlier file needs: they terminate. *)

(* h' is 9 or 3, so the tree heights fit in any word. *)
lemma spx_hp_bounds : 3 <= spx_hp <= 9.
proof.
rewrite /spx_hp.                 (* unfold h' to a field of p *)
case: p_family => [|] ->.        (* one goal per parameter set *)
- by rewrite /slh_dsa_sha2_128s. (* sha2128s: compute *)
- by rewrite /slh_dsa_sha2_128f. (* sha2128f: compute *)
qed.

(* The broadcast of the cached SHA-256 state for H always terminates: 8
   words. *)
lemma H_state_cache_ll : islossless M.__H_state_cache.
proof.
proc.                      (* replace the procedure by its body *)
while (true) (8 - i).      (* the words: variant 8 - i *)
- by move=> z; auto => /#. (* one word: the variant decreases *)
by auto => /#.             (* the loop ends *)
qed.

(* The eight WOTS+ public keys (leaves) of eight key pairs always terminate:
   len chains of w - 1 = 15 steps each, then T_len. *)
lemma wots_leaves_x8_body_ll : islossless M.wots_leaves_x8.
proof.
proc.                                             (* replace the procedure by its body *)
call Wots.Hash.T_len_x8_ll.                       (* T_len terminates *)
wp.                                               (* the last chain counter *)
while (true) (35 - to_uint chain).                (* the chains: variant len - chain *)
- move=> z.                                       (* one chain; z is the variant before it *)
  wp.                                             (* the chain counter *)
  while (true) (8 - l).                           (* the copy of its eight ends: variant 8 - l *)
  + move=> z'.                                    (* one lane; z' is the variant before it *)
    wp.                                           (* the lane counter *)
    while (true) (inc - w).                       (* its n/8 words: variant inc - w *)
    * by move=> z''; auto => /#.                  (* one word: the variant decreases *)
    by auto => /#.                                (* the lane: the variant decreases *)
  wp.                                             (* the offset of the chain *)
  call Wots.Hash.f_x8_ll.                         (* its last step terminates *)
  call Wots.Adrs.adrsc_x8_set_hash_addr_ll.       (* its hash address terminates *)
  while (true) (14 - to_uint pos).                (* its steps, two at a time: variant 14 - pos *)
  + move=> z'.                                    (* two steps; z' is the variant before them *)
    wp.                                           (* the step counter *)
    call Wots.Hash.f_x8_ll.                       (* the second step terminates *)
    call Wots.Adrs.adrsc_x8_set_hash_addr_ll.     (* its hash address terminates *)
    wp.                                           (* the step counter *)
    call Wots.Hash.f_x8_ll.                       (* the first step terminates *)
    call Wots.Adrs.adrsc_x8_set_hash_addr_ll.     (* its hash address terminates *)
    auto => &hr /> hp.                            (* the steps; hp: pos is below 14 *)
    rewrite W32.ultE /= in hp.                    (* pos < 14 *)
    by rewrite !W32.to_uintD_small /= /#.         (* pos + 2 does not wrap: the variant decreases *)
  wp.                                             (* the step counter starts at 0 *)
  call Wots.Hash.f_x8_ll.                         (* the secret value (PRF) terminates *)
  call Wots.Adrs.adrsc_x8_set_same_chain_addr_ll. (* the hash chain address terminates *)
  call Wots.Adrs.adrsc_x8_set_same_chain_addr_ll. (* the PRF chain address terminates *)
  auto => &hr /> hc.                              (* the chain; hc: chain is below len *)
  rewrite W32.ultE /= in hc.                      (* chain < 35 *)
  have hc1 : to_uint (chain{hr} + W32.one) = to_uint chain{hr} + 1. (* chain + 1 does not wrap *)
  - by rewrite W32.to_uintD_small W32.to_uint1 //=; smt().   (* chain + 1 <= 35 < 2^32 *)
  move=> p; split => [| _ l0]; 1: by rewrite W32.ultE /= /#. (* the step loop ends at 14 *)
  smt().                                                     (* the copy loop ends; the variant decreases *)
wp.                                                          (* the chain counter starts at 0 *)
call Wots.Hash.sha256_x8_state_cache_ll.                     (* the cached state terminates *)
call Wots.Adrs.adrsc_x8_set_keypair_addr_ll.                 (* the WOTS_PK key pairs *)
call Wots.Adrs.adrsc_x8_ll.                                  (* ... its compressed addresses *)
call Wots.Adrs.setTypeAndClear_terminates.                   (* ... its type *)
call Wots.Adrs.adrsc_x8_set_keypair_addr_ll.                 (* the WOTS_PRF key pairs *)
call Wots.Adrs.adrsc_x8_ll.                                  (* ... its compressed addresses *)
call Wots.Adrs.setTypeAndClear_terminates.                   (* ... its type *)
call Wots.Adrs.adrsc_x8_set_keypair_addr_ll.                 (* the WOTS_HASH key pairs *)
call Wots.Adrs.adrsc_x8_ll.                                  (* ... its compressed addresses *)
call Wots.Adrs.setTypeAndClear_terminates.                   (* ... its type *)
call Wots.Adrs.adrs_clone_ll.                                (* the copy of ADRS terminates *)
while (true) (8 - l).                                        (* SK.seed in eight lanes: variant 8 - l *)
- move=> z.                                                  (* one lane; z is the variant before it *)
  wp.                                                        (* the lane counter *)
  call Wots.Hash.copy_nbytes_ll.                             (* the copy terminates *)
  by auto => /#.                                             (* the lane: the variant decreases *)
auto => /=.                                                  (* the loops end ... *)
move=> l; split => [/# | _ c].                               (* ... the lane loop at 8 *)
by rewrite W32.ultE /= /#.                                   (* ... the chain loop at len *)
qed.

(* Its wrapper. *)
lemma wots_leaves_x8_ll : islossless M.__wots_leaves_x8.
proof.
proc.                                 (* replace the procedure by its body *)
wp.                                   (* the copy of the result *)
by call wots_leaves_x8_body_ll; auto. (* the one call terminates *)
qed.

(* The label of a tree node is straight-line code. *)
lemma tree_label_ll : islossless M.__tree_label.
proof.
by proc; auto. (* straight-line code *)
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

(* The tree of the procedure: for every height layer = 0 .. z, the nodes
   from node = 2^(z - layer) * i up to rightmost, eight at a time while
   eight are left; then the authentication path of leaf idx (h' nodes)
   and the root. It terminates when z <= h' (for z = 2^32 - 1 the 32-bit
   test layer <= z would always hold). *)
lemma xmss_node_body_ll : phoare [M.xmss_node : to_uint z <= spx_hp ==> true] = 1%r.
proof.
proc.                                           (* replace the procedure by its body *)
have hH := spx_hp_bounds.                       (* 3 <= h' <= 9 *)
have hh : to_uint (W32.of_int spx_hp) = spx_hp. (* h' fits in 32 bits *)
- by rewrite W32.of_uintK modz_small; smt().    (* it is below 2^32 *)
wp.                                             (* the root after the path *)
call Wots.Hash.copy_nbytes_ll.                  (* the copy of the root terminates *)
wp.                                             (* its offset *)
call tree_label_ll.                             (* its label terminates *)
wp.                                             (* after the path *)
while (true) (spx_hp - to_uint auth_j).         (* the path: variant h' - j *)
- move=> v.                                     (* one node; v is the variant before it *)
  wp.                                           (* the counters *)
  while (true) (inc - auth_w).                  (* its n/8 words: variant inc - w *)
  + by move=> v'; auto => /#.                   (* one word: the variant decreases *)
  wp.                                           (* its offset *)
  call tree_label_ll.                           (* its label terminates *)
  auto => &hr /> hj.                            (* hj: j < h' *)
  rewrite W32.ultE hh in hj.                    (* as integers *)
  have hj1 : to_uint (auth_j{hr} + W32.one) = to_uint auth_j{hr} + 1. (* j + 1 does not wrap *)
  - by rewrite W32.to_uintD_small W32.to_uint1 //=; smt(). (* j + 1 <= h' < 2^32 *)
  smt().                                                   (* the word loop ends; the variant decreases *)
wp.                                                        (* the path starts at leaf idx *)
while (to_uint z <= spx_hp /\ to_uint layer <= to_uint z + 1) (to_uint z + 1 - to_uint layer). (* the heights: variant z + 1 - layer *)
- move=> v. (* one height; v is the variant before it *)
  wp.       (* the height counter *)
  while (to_uint z <= spx_hp /\ to_uint layer <= to_uint z /\ to_uint z + 1 - to_uint layer = v) (to_uint rightmost - to_uint node). (* its nodes: variant rightmost - node *)
  + move=> v'. (* one step; v' is the variant before it *)
    wp.        (* the fence *)
    if.        (* leaves (height 0) or inner nodes *)
    * seq 6 : ((to_uint z <= spx_hp /\ to_uint layer <= to_uint z /\ to_uint z + 1 - to_uint layer = v) /\ node \ult rightmost /\ to_uint rightmost - to_uint node = v' /\ avail_nodes = rightmost - node). (* leaves: up to the branch on eight *)
      - wp.                                          (* no fact needed: the addresses ... *)
        call (: true).                               (* ... the key pair address *)
        - by auto.                                   (* (straight-line) *)
        call (: true).                               (* ... the type *)
        - by auto.                                   (* (straight-line) *)
        by auto.                                     (* the counts *)
      - wp.                                          (* the counts *)
        call Wots.Adrs.setKeyPairAddress_terminates. (* the key pair address terminates *)
        call Wots.Adrs.setTypeAndClear_terminates.   (* the type terminates *)
        by auto.                                     (* the facts hold *)
      - if.                                          (* eight leaves at once, or one *)
        + wp.                                        (* node + 8 *)
          call wots_leaves_x8_ll.                    (* the eight leaves terminate *)
          auto => &hr /> hz hl hn ha.                (* ha: eight nodes are left *)
          rewrite W32.ultE in hn.                    (* node < rightmost *)
          rewrite W32.uleE /= W32.to_uintB 1:W32.uleE 1:/# in ha. (* 8 <= rightmost - node *)
          rewrite W32.to_uintD_small. (* node + 8 does not wrap ... *)
          - by have := W32.to_uint_cmp rightmost{hr}; rewrite W32.of_uintK /=; smt(). (* ... as it is at most rightmost *)
          by rewrite W32.of_uintK /= /#. (* the variant decreases by 8 *)
        wp.                              (* node + 1 *)
        call Wots.wots_pkGen_terminates. (* the one leaf terminates *)
        auto => &hr /> hz hl hn _.       (* hn: node < rightmost *)
        rewrite W32.ultE in hn.          (* as integers *)
        rewrite W32.to_uintD_small.      (* node + 1 does not wrap ... *)
        - by have := W32.to_uint_cmp rightmost{hr}; rewrite W32.to_uint1 /=; smt(). (* ... as it is at most rightmost *)
        by rewrite W32.to_uint1 /#. (* the variant decreases by 1 *)
      - hoare.                      (* the facts hold surely *)
        wp.                         (* the counts *)
        call (: true).              (* the key pair address *)
        - by auto.                  (* (straight-line) *)
        call (: true).              (* the type *)
        - by auto.                  (* (straight-line) *)
        by auto.                    (* the facts hold *)
      by [].                        (* probability 1 *)
    seq 15 : ((to_uint z <= spx_hp /\ to_uint layer <= to_uint z /\ to_uint z + 1 - to_uint layer = v) /\ node \ult rightmost /\ to_uint rightmost - to_uint node = v' /\ avail_nodes = rightmost - node). (* inner nodes: up to the branch on eight *)
    * wp.                                                       (* no fact needed: the addresses and labels *)
      call (: true); 1: by auto.                                (* the label of the node *)
      call (: true); 1: by auto.                                (* its tree index *)
      call (: true); 1: by auto.                                (* its tree height *)
      call (: true); 1: by auto.                                (* the type *)
      wp.                                                       (* the offset of the children *)
      call (: true); 1: by auto.                                (* the label of the left child *)
      by auto.                                                  (* the copies *)
    * wp.                                                       (* the counts *)
      call tree_label_ll.                                       (* the label of the node terminates *)
      call Wots.Adrs.setTreeIndex_terminates.                   (* its tree index terminates *)
      call Wots.Adrs.setTreeHeight_terminates.                  (* its tree height terminates *)
      call Wots.Adrs.setTypeAndClear_terminates.                (* the type terminates *)
      wp.                                                       (* the offset of the children *)
      call tree_label_ll.                                       (* the label of the left child terminates *)
      by auto.                                                  (* the facts hold *)
    * if.                                                       (* eight parents at once (8-way H), or one *)
      - wp.                                                     (* node + 8 *)
        call Wots.Hash.H_digests_ll.                            (* the digests terminate *)
        wp.                                                     (* the children *)
        call Wots.Hash.H_children_ll.                           (* the children blocks terminate *)
        wp.                                                     (* the ADRS blocks *)
        call Wots.Hash.H_adrs_ll.                               (* the ADRS blocks terminate *)
        auto => &hr /> hz hl hn _ ha.                           (* ha: eight nodes are left *)
        rewrite W32.ultE in hn.                                 (* node < rightmost *)
        rewrite W32.uleE /= W32.to_uintB 1:W32.uleE 1:/# in ha. (* 8 <= rightmost - node *)
        rewrite W32.to_uintD_small.                             (* node + 8 does not wrap ... *)
        - by have := W32.to_uint_cmp rightmost{hr}; rewrite W32.of_uintK /=; smt(). (* ... as it is at most rightmost *)
        by rewrite W32.of_uintK /= /#. (* the variant decreases by 8 *)
      wp.                              (* node + 1 *)
      call Wots.Hash.H_terminates.     (* the one parent (H) terminates *)
      call Wots.Hash.copy_nbytes_ll.   (* the right child copy terminates *)
      call Wots.Hash.copy_nbytes_ll.   (* the left child copy terminates *)
      auto => &hr /> hz hl hn _.       (* hn: node < rightmost *)
      rewrite W32.ultE in hn.          (* as integers *)
      rewrite W32.to_uintD_small.      (* node + 1 does not wrap ... *)
      - by have := W32.to_uint_cmp rightmost{hr}; rewrite W32.to_uint1 /=; smt(). (* ... as it is at most rightmost *)
      by rewrite W32.to_uint1 /#. (* the variant decreases by 1 *)
    * hoare.                      (* the facts hold surely *)
      wp.                         (* the counts *)
      call (: true); 1: by auto.  (* the label of the node *)
      call (: true); 1: by auto.  (* its tree index *)
      call (: true); 1: by auto.  (* its tree height *)
      call (: true); 1: by auto.  (* the type *)
      wp.                         (* the offset of the children *)
      call (: true); 1: by auto.  (* the label of the left child *)
      by auto.                    (* the facts hold *)
    by [].                        (* probability 1 *)
  auto => &hr /> hz _ hl.         (* the first and last node of the height *)
  rewrite W32.uleE in hl.         (* layer <= z *)
  have hl1 : to_uint (layer{hr} + W32.one) = to_uint layer{hr} + 1. (* layer + 1 does not wrap ... *)
  - by rewrite W32.to_uintD_small W32.to_uint1 //=; smt().      (* ... as z <= 9 *)
  rewrite hl1 /=.                                               (* the variant decreases *)
  split; 1: smt().                                              (* the invariant at the first node *)
  move=> n; split; 2: smt().                                    (* the next height *)
  by rewrite W32.ultE /#.                                       (* the nodes end at rightmost *)
wp.                                                             (* layer = 0 *)
sp.                                                             (* the initial assignments *)
if.                                                             (* the cached state of H, when the tree has eight nodes *)
- call H_state_cache_ll.                                        (* its broadcast terminates *)
  auto => &hr /> hz.                                            (* z <= h' *)
  move=> _; split; 1: smt(W32.to_uint_cmp).                     (* the invariant holds *)
  move=> l; split => [_ hl | _ _ a]; 1: by rewrite W32.uleE /#. (* the heights end after z ... *)
  by rewrite W32.ultE hh /#.                                    (* ... and the path after h' *)
auto => &hr /> hz _.                                            (* no cached state: z <= h' *)
split; 1: smt(W32.to_uint_cmp).                                 (* the invariant holds *)
move=> l; split => [_ hl | _ _ a]; 1: by rewrite W32.uleE /#.   (* the heights end after z ... *)
by rewrite W32.ultE hh /#.                                      (* ... and the path after h' *)
qed.

(* Termination: __xmss_node terminates for every height z <= h' (all its
   calls); for z = 2^32 - 1 it would not. *)
lemma xmss_node_terminates : phoare [M.__xmss_node : to_uint z <= spx_hp ==> true] = 1%r.
proof.
proc.                   (* replace the procedure by its body *)
wp.                     (* the copies of the results *)
call xmss_node_body_ll. (* the one call terminates *)
by auto.                (* z is passed on *)
qed.

(* Correctness: if __xmss_node terminates, its result is the one of the
   specification (partial correctness). *)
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

(* Completeness: __xmss_node always terminates, with the result of the
   specification (total correctness: xmss_node_terminates and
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
proof. by conseq xmss_node_terminates (xmss_node_correct _sk_seed _pk_seed _i _z _a). qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 10: xmss_sign(M, SK.seed, idx, PK.seed, ADRS): the WOTS+
   signature of M with leaf idx, followed by the authentication path of idx.

   For SHA2 the procedure also returns the root of the tree (xmss_node at i
   = 0, z = h'), which Algorithm 12 then needs no xmss_pkFromSig for.

   formosa-xmss: TreeSigAuthPathProof.treesig_correct (~ TreeSig.treesig)
   and build_auth_path_correct (~ TreeSig.buildAuthPath). *)

(* The tree (xmss_node at height h', with the authentication path of idx),
   the copies and the WOTS+ signature always terminate. *)
lemma xmss_sign_body_ll : islossless M.xmss_sign.
proof.
proc.                                           (* replace the procedure by its body *)
have hH := spx_hp_bounds.                       (* 3 <= h' <= 9 *)
have hh : to_uint (W32.of_int spx_hp) = spx_hp. (* h' fits in 32 bits *)
- by rewrite W32.of_uintK modz_small; smt().    (* it is below 2^32 *)
wp.                                             (* the copy of the WOTS+ signature *)
call Wots.wots_sign_terminates.                 (* the WOTS+ signature terminates *)
wp.                                             (* its part of the signature *)
call Wots.Adrs.setKeyPairAddress_terminates.    (* the key pair address terminates *)
call Wots.Adrs.setTypeAndClear_terminates.      (* the type terminates *)
wp.                                             (* the root *)
call Wots.Hash.copy_nbytes_ll.                  (* the copy of the root terminates *)
wp.                                             (* after the path *)
while (true) (inc - w).                         (* the copy of the path: variant inc - w *)
- by move=> v; auto => /#.                      (* one word: the variant decreases *)
wp.                                             (* the word counter starts at 0 *)
call xmss_node_terminates.                      (* the tree of height h' terminates *)
auto => /=.                                     (* z = h' *)
rewrite hh.                                     (* as an integer *)
smt().                                          (* h' <= h', and the copy loop ends *)
qed.

(* Termination: __xmss_sign always terminates. *)
lemma xmss_sign_terminates : islossless M.__xmss_sign.
proof.
proc.                            (* replace the procedure by its body *)
wp.                              (* the copies of the results *)
by call xmss_sign_body_ll; auto. (* the one call terminates *)
qed.

(* Correctness: if __xmss_sign terminates, its result is the one of the
   specification (partial correctness). *)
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

(* Completeness: __xmss_sign always terminates, with the result of the
   specification (total correctness: xmss_sign_terminates and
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
proof. by conseq xmss_sign_terminates (xmss_sign_correct _m _sk_seed _pk_seed _idx _a). qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 11: xmss_pkFromSig(idx, SIG_XMSS, M, PK.seed, ADRS): the root
   of the XMSS tree, from the WOTS+ public key of the signature and the
   authentication path.

   formosa-xmss: RootFromSigProof.compute_root_equiv (__new_compute_root_ ~
   ComputeRoot.compute_root) for the authentication path loop, and
   Correctness_WOTS.pk_from_sig_correct for the leaf. *)

(* The WOTS+ public key and the h' steps up the authentication path always
   terminate. *)
lemma xmss_pkfromsig_body_ll : islossless M.xmss_pkfromsig.
proof.
proc.                                             (* replace the procedure by its body *)
have hH := spx_hp_bounds.                         (* 3 <= h' <= 9 *)
have hh : to_uint (W32.of_int spx_hp) = spx_hp.   (* h' fits in 32 bits *)
- by rewrite W32.of_uintK modz_small; smt().      (* it is below 2^32 *)
call Wots.Hash.copy_nbytes_ll.                    (* the copy of the root terminates *)
wp.                                               (* after the path *)
while (to_uint k <= spx_hp) (spx_hp - to_uint k). (* the heights: variant h' - k *)
- move=> v.                                       (* one height; v is the variant before it *)
  wp.                                             (* the counters *)
  call Wots.Hash.copy_nbytes_ll.                  (* the copy of the parent terminates *)
  wp.                                             (* its copy *)
  call Wots.Hash.H_terminates.                    (* the parent (H) terminates *)
  seq 5 : (to_uint k <= spx_hp /\ k \ult W32.of_int spx_hp /\ spx_hp - to_uint k = v). (* up to the branch on the side *)
  + wp.                                                         (* no fact needed: the tree height *)
    call (: true); 1: by auto.                                  (* (straight-line) *)
    by auto.                                                    (* the side *)
  + wp.                                                         (* the side *)
    call Wots.Adrs.setTreeHeight_terminates.                    (* the tree height terminates *)
    by auto.                                                    (* the facts hold *)
  + if.                                                         (* the node is a left or a right child *)
    * call Wots.Hash.copy_nbytes_ll.                            (* the right input terminates *)
      call Wots.Hash.copy_nbytes_ll.                            (* the left input terminates *)
      call Wots.Adrs.setTreeIndex_terminates.                   (* the tree index terminates *)
      wp.                                                       (* the parent index *)
      call Wots.Adrs.getTreeIndex_terminates.                   (* the tree index read terminates *)
      auto => &hr /> _ hk.                                      (* hk: k < h' *)
      rewrite W32.ultE hh in hk.                                (* as integers *)
      have hk1 : to_uint (k{hr} + W32.one) = to_uint k{hr} + 1. (* k + 1 does not wrap *)
      - by rewrite W32.to_uintD_small W32.to_uint1 //=; smt().  (* k + 1 <= h' < 2^32 *)
      smt().                                                    (* the invariant and the variant *)
    call Wots.Hash.copy_nbytes_ll.                              (* the right input terminates *)
    call Wots.Hash.copy_nbytes_ll.                              (* the left input terminates *)
    call Wots.Adrs.setTreeIndex_terminates.                     (* the tree index terminates *)
    wp.                                                         (* the parent index *)
    call Wots.Adrs.getTreeIndex_terminates.                     (* the tree index read terminates *)
    auto => &hr /> _ hk.                                        (* hk: k < h' *)
    rewrite W32.ultE hh in hk.                                  (* as integers *)
    have hk1 : to_uint (k{hr} + W32.one) = to_uint k{hr} + 1.   (* k + 1 does not wrap *)
    - by rewrite W32.to_uintD_small W32.to_uint1 //=; smt().    (* k + 1 <= h' < 2^32 *)
    smt().                                                      (* the invariant and the variant *)
  + hoare.                                                      (* the facts hold surely *)
    wp.                                                         (* the side *)
    call (: true); 1: by auto.                                  (* the tree height *)
    by auto.                                                    (* the facts hold *)
  by [].                                                        (* probability 1 *)
wp.                                                             (* the path starts at the leaf *)
call Wots.Adrs.setTreeIndex_terminates.                         (* the tree index terminates *)
call Wots.Adrs.setTypeAndClear_terminates.                      (* the type terminates *)
wp.                                                             (* after the WOTS+ public key *)
call Wots.wots_pkFromSig_terminates.                            (* the WOTS+ public key terminates *)
wp.                                                             (* its part of the signature *)
call Wots.Adrs.setKeyPairAddress_terminates.                    (* the key pair address terminates *)
call Wots.Adrs.setTypeAndClear_terminates.                      (* the type terminates *)
auto => &hr /=.                                                 (* k = 0 *)
split; 1: smt().                                                (* the invariant holds *)
by move=> k _ hk; rewrite W32.ultE hh /#.                       (* the loop ends at h' *)
qed.

(* Termination: __xmss_pkfromsig always terminates. *)
lemma xmss_pkFromSig_terminates : islossless M.__xmss_pkfromsig.
proof.
proc.                                 (* replace the procedure by its body *)
wp.                                   (* the copies of the results *)
by call xmss_pkfromsig_body_ll; auto. (* the one call terminates *)
qed.

(* Correctness: if __xmss_pkfromsig terminates, its result is the one of the
   specification (partial correctness). *)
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

(* Completeness: __xmss_pkfromsig always terminates, with the result of the
   specification (total correctness: xmss_pkFromSig_terminates and
   xmss_pkFromSig_correct together). *)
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
proof. by conseq xmss_pkFromSig_terminates (xmss_pkFromSig_correct _idx _sig _m _pk_seed _a). qed.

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

clone WotsT.WotsSha2lT as Wots with theory B <- B.

(* ------------------------------------------------------------------ *)
(* The procedures XMSS calls that no earlier file needs: they terminate. *)

(* h' is 9, 3, 8 or 4, so the tree heights fit in any word. *)
lemma spx_hp_bounds : 3 <= spx_hp <= 9.
proof.
rewrite /spx_hp.                 (* unfold h' to a field of p *)
case: p_family => [|[|[|]]] ->.  (* one goal per parameter set *)
- by rewrite /slh_dsa_sha2_192s. (* sha2192s: compute *)
- by rewrite /slh_dsa_sha2_192f. (* sha2192f: compute *)
- by rewrite /slh_dsa_sha2_256s. (* sha2256s: compute *)
- by rewrite /slh_dsa_sha2_256f. (* sha2256f: compute *)
qed.

(* The broadcast of the cached SHA-256 state for H always terminates: 8
   words. *)
lemma H_state_cache_ll : islossless M.__H_state_cache.
proof.
proc.                      (* replace the procedure by its body *)
while (true) (8 - i).      (* the words: variant 8 - i *)
- by move=> z; auto => /#. (* one word: the variant decreases *)
by auto => /#.             (* the loop ends *)
qed.

(* The eight WOTS+ public keys (leaves) of eight key pairs always terminate:
   len chains of w - 1 = 15 steps each, then T_len. *)
lemma wots_leaves_x8_body_ll : islossless M.wots_leaves_x8.
proof.
proc.                                                          (* replace the procedure by its body *)
have hL : to_uint (W32.of_int spx_len) = spx_len.              (* len fits in 32 bits *)
- by rewrite W32.of_uintK modz_small; smt(Wots.spx_len_cases). (* it is below 2^32 *)
call Wots.Hash.T_len_x8_ll.                                    (* T_len terminates *)
wp.                                                            (* the last chain counter *)
while (true) (spx_len - to_uint chain).                        (* the chains: variant len - chain *)
- move=> z.                                                    (* one chain; z is the variant before it *)
  wp.                                                          (* the chain counter *)
  while (true) (8 - l).                                        (* the copy of its eight ends: variant 8 - l *)
  + move=> z'.                                                 (* one lane; z' is the variant before it *)
    wp.                                                        (* the lane counter *)
    while (true) (inc - w).                                    (* its n/8 words: variant inc - w *)
    * by move=> z''; auto => /#.                               (* one word: the variant decreases *)
    by auto => /#.                                             (* the lane: the variant decreases *)
  wp.                                                          (* the offset of the chain *)
  call Wots.Hash.f_x8_ll.                                      (* its last step terminates *)
  call Wots.Adrs.adrsc_x8_set_hash_addr_ll.                    (* its hash address terminates *)
  while (true) (14 - to_uint pos).                             (* its steps, two at a time: variant 14 - pos *)
  + move=> z'.                                                 (* two steps; z' is the variant before them *)
    wp.                                                        (* the step counter *)
    call Wots.Hash.f_x8_ll.                                    (* the second step terminates *)
    call Wots.Adrs.adrsc_x8_set_hash_addr_ll.                  (* its hash address terminates *)
    wp.                                                        (* the step counter *)
    call Wots.Hash.f_x8_ll.                                    (* the first step terminates *)
    call Wots.Adrs.adrsc_x8_set_hash_addr_ll.                  (* its hash address terminates *)
    auto => &hr /> hp.                                         (* the steps; hp: pos is below 14 *)
    rewrite W32.ultE /= in hp.                                 (* pos < 14 *)
    by rewrite !W32.to_uintD_small /= /#.                      (* pos + 2 does not wrap: the variant decreases *)
  wp.                                                          (* the step counter starts at 0 *)
  call Wots.Hash.f_x8_ll.                                      (* the secret value (PRF) terminates *)
  call Wots.Adrs.adrsc_x8_set_same_chain_addr_ll.              (* the hash chain address terminates *)
  call Wots.Adrs.adrsc_x8_set_same_chain_addr_ll.              (* the PRF chain address terminates *)
  auto => &hr /> hc.                                           (* the chain; hc: chain is below len *)
  rewrite W32.ultE hL in hc.                                   (* chain < len *)
  have hc1 : to_uint (chain{hr} + W32.one) = to_uint chain{hr} + 1. (* chain + 1 does not wrap *)
  - by rewrite W32.to_uintD_small W32.to_uint1 //=; smt(Wots.spx_len_cases). (* chain + 1 <= len < 2^32 *)
  move=> p; split => [| _ l0]; 1: by rewrite W32.ultE /= /#. (* the step loop ends at 14 *)
  smt().                                                     (* the copy loop ends; the variant decreases *)
wp.                                                          (* the chain counter starts at 0 *)
call Wots.Hash.sha256_x8_state_cache_ll.                     (* the cached state terminates *)
call Wots.Adrs.adrsc_x8_set_keypair_addr_ll.                 (* the WOTS_PK key pairs *)
call Wots.Adrs.adrsc_x8_ll.                                  (* ... its compressed addresses *)
call Wots.Adrs.setTypeAndClear_terminates.                   (* ... its type *)
call Wots.Adrs.adrsc_x8_set_keypair_addr_ll.                 (* the WOTS_PRF key pairs *)
call Wots.Adrs.adrsc_x8_ll.                                  (* ... its compressed addresses *)
call Wots.Adrs.setTypeAndClear_terminates.                   (* ... its type *)
call Wots.Adrs.adrsc_x8_set_keypair_addr_ll.                 (* the WOTS_HASH key pairs *)
call Wots.Adrs.adrsc_x8_ll.                                  (* ... its compressed addresses *)
call Wots.Adrs.setTypeAndClear_terminates.                   (* ... its type *)
call Wots.Adrs.adrs_clone_ll.                                (* the copy of ADRS terminates *)
while (true) (8 - l).                                        (* SK.seed in eight lanes: variant 8 - l *)
- move=> z.                                                  (* one lane; z is the variant before it *)
  wp.                                                        (* the lane counter *)
  call Wots.Hash.copy_nbytes_ll.                             (* the copy terminates *)
  by auto => /#.                                             (* the lane: the variant decreases *)
auto => /=.                                                  (* the loops end ... *)
move=> l; split => [/# | _ c].                               (* ... the lane loop at 8 *)
by rewrite W32.ultE hL /#.                                   (* ... the chain loop at len *)
qed.

(* Its wrapper. *)
lemma wots_leaves_x8_ll : islossless M.__wots_leaves_x8.
proof.
proc.                                 (* replace the procedure by its body *)
wp.                                   (* the copy of the result *)
by call wots_leaves_x8_body_ll; auto. (* the one call terminates *)
qed.

(* The label of a tree node is straight-line code. *)
lemma tree_label_ll : islossless M.__tree_label.
proof.
by proc; auto. (* straight-line code *)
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

(* The tree of the procedure: for every height layer = 0 .. z, the nodes
   from node = 2^(z - layer) * i up to rightmost, eight at a time while
   eight are left; then the authentication path of leaf idx (h' nodes)
   and the root. It terminates when z <= h' (for z = 2^32 - 1 the 32-bit
   test layer <= z would always hold). *)
lemma xmss_node_body_ll : phoare [M.xmss_node : to_uint z <= spx_hp ==> true] = 1%r.
proof.
proc.                                           (* replace the procedure by its body *)
have hH := spx_hp_bounds.                       (* 3 <= h' <= 9 *)
have hh : to_uint (W32.of_int spx_hp) = spx_hp. (* h' fits in 32 bits *)
- by rewrite W32.of_uintK modz_small; smt().    (* it is below 2^32 *)
wp.                                             (* the root after the path *)
call Wots.Hash.copy_nbytes_ll.                  (* the copy of the root terminates *)
wp.                                             (* its offset *)
call tree_label_ll.                             (* its label terminates *)
wp.                                             (* after the path *)
while (true) (spx_hp - to_uint auth_j).         (* the path: variant h' - j *)
- move=> v.                                     (* one node; v is the variant before it *)
  wp.                                           (* the counters *)
  while (true) (inc - auth_w).                  (* its n/8 words: variant inc - w *)
  + by move=> v'; auto => /#.                   (* one word: the variant decreases *)
  wp.                                           (* its offset *)
  call tree_label_ll.                           (* its label terminates *)
  auto => &hr /> hj.                            (* hj: j < h' *)
  rewrite W32.ultE hh in hj.                    (* as integers *)
  have hj1 : to_uint (auth_j{hr} + W32.one) = to_uint auth_j{hr} + 1. (* j + 1 does not wrap *)
  - by rewrite W32.to_uintD_small W32.to_uint1 //=; smt(). (* j + 1 <= h' < 2^32 *)
  smt().                                                   (* the word loop ends; the variant decreases *)
wp.                                                        (* the path starts at leaf idx *)
while (to_uint z <= spx_hp /\ to_uint layer <= to_uint z + 1) (to_uint z + 1 - to_uint layer). (* the heights: variant z + 1 - layer *)
- move=> v. (* one height; v is the variant before it *)
  wp.       (* the height counter *)
  while (to_uint z <= spx_hp /\ to_uint layer <= to_uint z /\ to_uint z + 1 - to_uint layer = v) (to_uint rightmost - to_uint node). (* its nodes: variant rightmost - node *)
  + move=> v'. (* one step; v' is the variant before it *)
    wp.        (* the fence *)
    if.        (* leaves (height 0) or inner nodes *)
    * seq 6 : ((to_uint z <= spx_hp /\ to_uint layer <= to_uint z /\ to_uint z + 1 - to_uint layer = v) /\ node \ult rightmost /\ to_uint rightmost - to_uint node = v' /\ avail_nodes = rightmost - node). (* leaves: up to the branch on eight *)
      - wp.                                          (* no fact needed: the addresses ... *)
        call (: true).                               (* ... the key pair address *)
        - by auto.                                   (* (straight-line) *)
        call (: true).                               (* ... the type *)
        - by auto.                                   (* (straight-line) *)
        by auto.                                     (* the counts *)
      - wp.                                          (* the counts *)
        call Wots.Adrs.setKeyPairAddress_terminates. (* the key pair address terminates *)
        call Wots.Adrs.setTypeAndClear_terminates.   (* the type terminates *)
        by auto.                                     (* the facts hold *)
      - if.                                          (* eight leaves at once, or one *)
        + wp.                                        (* node + 8 *)
          call wots_leaves_x8_ll.                    (* the eight leaves terminate *)
          auto => &hr /> hz hl hn ha.                (* ha: eight nodes are left *)
          rewrite W32.ultE in hn.                    (* node < rightmost *)
          rewrite W32.uleE /= W32.to_uintB 1:W32.uleE 1:/# in ha. (* 8 <= rightmost - node *)
          rewrite W32.to_uintD_small. (* node + 8 does not wrap ... *)
          - by have := W32.to_uint_cmp rightmost{hr}; rewrite W32.of_uintK /=; smt(). (* ... as it is at most rightmost *)
          by rewrite W32.of_uintK /= /#. (* the variant decreases by 8 *)
        wp.                              (* node + 1 *)
        call Wots.wots_pkGen_terminates. (* the one leaf terminates *)
        auto => &hr /> hz hl hn _.       (* hn: node < rightmost *)
        rewrite W32.ultE in hn.          (* as integers *)
        rewrite W32.to_uintD_small.      (* node + 1 does not wrap ... *)
        - by have := W32.to_uint_cmp rightmost{hr}; rewrite W32.to_uint1 /=; smt(). (* ... as it is at most rightmost *)
        by rewrite W32.to_uint1 /#. (* the variant decreases by 1 *)
      - hoare.                      (* the facts hold surely *)
        wp.                         (* the counts *)
        call (: true).              (* the key pair address *)
        - by auto.                  (* (straight-line) *)
        call (: true).              (* the type *)
        - by auto.                  (* (straight-line) *)
        by auto.                    (* the facts hold *)
      by [].                        (* probability 1 *)
    seq 15 : ((to_uint z <= spx_hp /\ to_uint layer <= to_uint z /\ to_uint z + 1 - to_uint layer = v) /\ node \ult rightmost /\ to_uint rightmost - to_uint node = v' /\ avail_nodes = rightmost - node). (* inner nodes: up to the branch on eight *)
    * wp.                                                       (* no fact needed: the addresses and labels *)
      call (: true); 1: by auto.                                (* the label of the node *)
      call (: true); 1: by auto.                                (* its tree index *)
      call (: true); 1: by auto.                                (* its tree height *)
      call (: true); 1: by auto.                                (* the type *)
      wp.                                                       (* the offset of the children *)
      call (: true); 1: by auto.                                (* the label of the left child *)
      by auto.                                                  (* the copies *)
    * wp.                                                       (* the counts *)
      call tree_label_ll.                                       (* the label of the node terminates *)
      call Wots.Adrs.setTreeIndex_terminates.                   (* its tree index terminates *)
      call Wots.Adrs.setTreeHeight_terminates.                  (* its tree height terminates *)
      call Wots.Adrs.setTypeAndClear_terminates.                (* the type terminates *)
      wp.                                                       (* the offset of the children *)
      call tree_label_ll.                                       (* the label of the left child terminates *)
      by auto.                                                  (* the facts hold *)
    * if.                                                       (* eight parents at once (8-way H), or one *)
      - wp.                                                     (* node + 8 *)
        call Wots.Hash.H_digests_ll.                            (* the digests terminate *)
        wp.                                                     (* the children *)
        call Wots.Hash.H_children_ll.                           (* the children blocks terminate *)
        wp.                                                     (* the ADRS blocks *)
        call Wots.Hash.H_adrs_ll.                               (* the ADRS blocks terminate *)
        auto => &hr /> hz hl hn _ ha.                           (* ha: eight nodes are left *)
        rewrite W32.ultE in hn.                                 (* node < rightmost *)
        rewrite W32.uleE /= W32.to_uintB 1:W32.uleE 1:/# in ha. (* 8 <= rightmost - node *)
        rewrite W32.to_uintD_small.                             (* node + 8 does not wrap ... *)
        - by have := W32.to_uint_cmp rightmost{hr}; rewrite W32.of_uintK /=; smt(). (* ... as it is at most rightmost *)
        by rewrite W32.of_uintK /= /#. (* the variant decreases by 8 *)
      wp.                              (* node + 1 *)
      call Wots.Hash.H_terminates.     (* the one parent (H) terminates *)
      call Wots.Hash.copy_nbytes_ll.   (* the right child copy terminates *)
      call Wots.Hash.copy_nbytes_ll.   (* the left child copy terminates *)
      auto => &hr /> hz hl hn _.       (* hn: node < rightmost *)
      rewrite W32.ultE in hn.          (* as integers *)
      rewrite W32.to_uintD_small.      (* node + 1 does not wrap ... *)
      - by have := W32.to_uint_cmp rightmost{hr}; rewrite W32.to_uint1 /=; smt(). (* ... as it is at most rightmost *)
      by rewrite W32.to_uint1 /#. (* the variant decreases by 1 *)
    * hoare.                      (* the facts hold surely *)
      wp.                         (* the counts *)
      call (: true); 1: by auto.  (* the label of the node *)
      call (: true); 1: by auto.  (* its tree index *)
      call (: true); 1: by auto.  (* its tree height *)
      call (: true); 1: by auto.  (* the type *)
      wp.                         (* the offset of the children *)
      call (: true); 1: by auto.  (* the label of the left child *)
      by auto.                    (* the facts hold *)
    by [].                        (* probability 1 *)
  auto => &hr /> hz _ hl.         (* the first and last node of the height *)
  rewrite W32.uleE in hl.         (* layer <= z *)
  have hl1 : to_uint (layer{hr} + W32.one) = to_uint layer{hr} + 1. (* layer + 1 does not wrap ... *)
  - by rewrite W32.to_uintD_small W32.to_uint1 //=; smt().      (* ... as z <= 9 *)
  rewrite hl1 /=.                                               (* the variant decreases *)
  split; 1: smt().                                              (* the invariant at the first node *)
  move=> n; split; 2: smt().                                    (* the next height *)
  by rewrite W32.ultE /#.                                       (* the nodes end at rightmost *)
wp.                                                             (* layer = 0 *)
sp.                                                             (* the initial assignments *)
if.                                                             (* the cached state of H, when the tree has eight nodes *)
- call H_state_cache_ll.                                        (* its broadcast terminates *)
  auto => &hr /> hz.                                            (* z <= h' *)
  move=> _; split; 1: smt(W32.to_uint_cmp).                     (* the invariant holds *)
  move=> l; split => [_ hl | _ _ a]; 1: by rewrite W32.uleE /#. (* the heights end after z ... *)
  by rewrite W32.ultE hh /#.                                    (* ... and the path after h' *)
auto => &hr /> hz _.                                            (* no cached state: z <= h' *)
split; 1: smt(W32.to_uint_cmp).                                 (* the invariant holds *)
move=> l; split => [_ hl | _ _ a]; 1: by rewrite W32.uleE /#.   (* the heights end after z ... *)
by rewrite W32.ultE hh /#.                                      (* ... and the path after h' *)
qed.

(* Termination: __xmss_node terminates for every height z <= h' (all its
   calls); for z = 2^32 - 1 it would not. *)
lemma xmss_node_terminates : phoare [M.__xmss_node : to_uint z <= spx_hp ==> true] = 1%r.
proof.
proc.                   (* replace the procedure by its body *)
wp.                     (* the copies of the results *)
call xmss_node_body_ll. (* the one call terminates *)
by auto.                (* z is passed on *)
qed.

(* Correctness: if __xmss_node terminates, its result is the one of the
   specification (partial correctness). *)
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

(* Completeness: __xmss_node always terminates, with the result of the
   specification (total correctness: xmss_node_terminates and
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
proof. by conseq xmss_node_terminates (xmss_node_correct _sk_seed _pk_seed _i _z _a). qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 10: xmss_sign(M, SK.seed, idx, PK.seed, ADRS): the WOTS+
   signature of M with leaf idx, followed by the authentication path of idx.

   For SHA2 the procedure also returns the root of the tree (xmss_node at i
   = 0, z = h'), which Algorithm 12 then needs no xmss_pkFromSig for.

   formosa-xmss: TreeSigAuthPathProof.treesig_correct (~ TreeSig.treesig)
   and build_auth_path_correct (~ TreeSig.buildAuthPath). *)

(* The tree (xmss_node at height h', with the authentication path of idx),
   the copies and the WOTS+ signature always terminate. *)
lemma xmss_sign_body_ll : islossless M.xmss_sign.
proof.
proc.                                           (* replace the procedure by its body *)
have hH := spx_hp_bounds.                       (* 3 <= h' <= 9 *)
have hh : to_uint (W32.of_int spx_hp) = spx_hp. (* h' fits in 32 bits *)
- by rewrite W32.of_uintK modz_small; smt().    (* it is below 2^32 *)
wp.                                             (* the copy of the WOTS+ signature *)
call Wots.wots_sign_terminates.                 (* the WOTS+ signature terminates *)
wp.                                             (* its part of the signature *)
call Wots.Adrs.setKeyPairAddress_terminates.    (* the key pair address terminates *)
call Wots.Adrs.setTypeAndClear_terminates.      (* the type terminates *)
wp.                                             (* the root *)
call Wots.Hash.copy_nbytes_ll.                  (* the copy of the root terminates *)
wp.                                             (* after the path *)
while (true) (inc - w).                         (* the copy of the path: variant inc - w *)
- by move=> v; auto => /#.                      (* one word: the variant decreases *)
wp.                                             (* the word counter starts at 0 *)
call xmss_node_terminates.                      (* the tree of height h' terminates *)
auto => /=.                                     (* z = h' *)
rewrite hh.                                     (* as an integer *)
smt().                                          (* h' <= h', and the copy loop ends *)
qed.

(* Termination: __xmss_sign always terminates. *)
lemma xmss_sign_terminates : islossless M.__xmss_sign.
proof.
proc.                            (* replace the procedure by its body *)
wp.                              (* the copies of the results *)
by call xmss_sign_body_ll; auto. (* the one call terminates *)
qed.

(* Correctness: if __xmss_sign terminates, its result is the one of the
   specification (partial correctness). *)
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

(* Completeness: __xmss_sign always terminates, with the result of the
   specification (total correctness: xmss_sign_terminates and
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
proof. by conseq xmss_sign_terminates (xmss_sign_correct _m _sk_seed _pk_seed _idx _a). qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 11: xmss_pkFromSig(idx, SIG_XMSS, M, PK.seed, ADRS): the root
   of the XMSS tree, from the WOTS+ public key of the signature and the
   authentication path.

   formosa-xmss: RootFromSigProof.compute_root_equiv (__new_compute_root_ ~
   ComputeRoot.compute_root) for the authentication path loop, and
   Correctness_WOTS.pk_from_sig_correct for the leaf. *)

(* The WOTS+ public key and the h' steps up the authentication path always
   terminate. *)
lemma xmss_pkfromsig_body_ll : islossless M.xmss_pkfromsig.
proof.
proc.                                             (* replace the procedure by its body *)
have hH := spx_hp_bounds.                         (* 3 <= h' <= 9 *)
have hh : to_uint (W32.of_int spx_hp) = spx_hp.   (* h' fits in 32 bits *)
- by rewrite W32.of_uintK modz_small; smt().      (* it is below 2^32 *)
call Wots.Hash.copy_nbytes_ll.                    (* the copy of the root terminates *)
wp.                                               (* after the path *)
while (to_uint k <= spx_hp) (spx_hp - to_uint k). (* the heights: variant h' - k *)
- move=> v.                                       (* one height; v is the variant before it *)
  wp.                                             (* the counters *)
  call Wots.Hash.copy_nbytes_ll.                  (* the copy of the parent terminates *)
  wp.                                             (* its copy *)
  call Wots.Hash.H_terminates.                    (* the parent (H) terminates *)
  seq 5 : (to_uint k <= spx_hp /\ k \ult W32.of_int spx_hp /\ spx_hp - to_uint k = v). (* up to the branch on the side *)
  + wp.                                                         (* no fact needed: the tree height *)
    call (: true); 1: by auto.                                  (* (straight-line) *)
    by auto.                                                    (* the side *)
  + wp.                                                         (* the side *)
    call Wots.Adrs.setTreeHeight_terminates.                    (* the tree height terminates *)
    by auto.                                                    (* the facts hold *)
  + if.                                                         (* the node is a left or a right child *)
    * call Wots.Hash.copy_nbytes_ll.                            (* the right input terminates *)
      call Wots.Hash.copy_nbytes_ll.                            (* the left input terminates *)
      call Wots.Adrs.setTreeIndex_terminates.                   (* the tree index terminates *)
      wp.                                                       (* the parent index *)
      call Wots.Adrs.getTreeIndex_terminates.                   (* the tree index read terminates *)
      auto => &hr /> _ hk.                                      (* hk: k < h' *)
      rewrite W32.ultE hh in hk.                                (* as integers *)
      have hk1 : to_uint (k{hr} + W32.one) = to_uint k{hr} + 1. (* k + 1 does not wrap *)
      - by rewrite W32.to_uintD_small W32.to_uint1 //=; smt().  (* k + 1 <= h' < 2^32 *)
      smt().                                                    (* the invariant and the variant *)
    call Wots.Hash.copy_nbytes_ll.                              (* the right input terminates *)
    call Wots.Hash.copy_nbytes_ll.                              (* the left input terminates *)
    call Wots.Adrs.setTreeIndex_terminates.                     (* the tree index terminates *)
    wp.                                                         (* the parent index *)
    call Wots.Adrs.getTreeIndex_terminates.                     (* the tree index read terminates *)
    auto => &hr /> _ hk.                                        (* hk: k < h' *)
    rewrite W32.ultE hh in hk.                                  (* as integers *)
    have hk1 : to_uint (k{hr} + W32.one) = to_uint k{hr} + 1.   (* k + 1 does not wrap *)
    - by rewrite W32.to_uintD_small W32.to_uint1 //=; smt().    (* k + 1 <= h' < 2^32 *)
    smt().                                                      (* the invariant and the variant *)
  + hoare.                                                      (* the facts hold surely *)
    wp.                                                         (* the side *)
    call (: true); 1: by auto.                                  (* the tree height *)
    by auto.                                                    (* the facts hold *)
  by [].                                                        (* probability 1 *)
wp.                                                             (* the path starts at the leaf *)
call Wots.Adrs.setTreeIndex_terminates.                         (* the tree index terminates *)
call Wots.Adrs.setTypeAndClear_terminates.                      (* the type terminates *)
wp.                                                             (* after the WOTS+ public key *)
call Wots.wots_pkFromSig_terminates.                            (* the WOTS+ public key terminates *)
wp.                                                             (* its part of the signature *)
call Wots.Adrs.setKeyPairAddress_terminates.                    (* the key pair address terminates *)
call Wots.Adrs.setTypeAndClear_terminates.                      (* the type terminates *)
auto => &hr /=.                                                 (* k = 0 *)
split; 1: smt().                                                (* the invariant holds *)
by move=> k _ hk; rewrite W32.ultE hh /#.                       (* the loop ends at h' *)
qed.

(* Termination: __xmss_pkfromsig always terminates. *)
lemma xmss_pkFromSig_terminates : islossless M.__xmss_pkfromsig.
proof.
proc.                                 (* replace the procedure by its body *)
wp.                                   (* the copies of the results *)
by call xmss_pkfromsig_body_ll; auto. (* the one call terminates *)
qed.

(* Correctness: if __xmss_pkfromsig terminates, its result is the one of the
   specification (partial correctness). *)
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

(* Completeness: __xmss_pkfromsig always terminates, with the result of the
   specification (total correctness: xmss_pkFromSig_terminates and
   xmss_pkFromSig_correct together). *)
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
proof. by conseq xmss_pkFromSig_terminates (xmss_pkFromSig_correct _idx _sig _m _pk_seed _a). qed.

end XmssSha2lT.
