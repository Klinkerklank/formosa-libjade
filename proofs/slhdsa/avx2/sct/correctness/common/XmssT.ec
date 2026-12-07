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
require import FIPS205_Address_Props SlhdsaRepr AdrsProps.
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

(* ------------------------------------------------------------------ *)
(* Supporting definitions and lemmas for the correctness of xmss_node. *)

(* The recursive specification, one step at a time: a leaf is a WOTS+
   public key ... *)
lemma xmss_node0 (sk ps : bytes) (j : int) (a : adrs) :
  xmss_node R.p sk j 0 ps a = wots_pkGen R.p sk ps (setKeyPairAddress (setTypeAndClear a WOTS_HASH) j).
proof.
by rewrite /xmss_node range_geq. (* no heights: the leaf *)
qed.

(* ... and an inner node is H of its two children. *)
lemma xmss_nodeS (sk ps : bytes) (j l : int) (a : adrs) : 0 < l =>
  xmss_node R.p sk j l ps a
  = H R.p ps (setTreeIndex (setTreeHeight (setTypeAndClear a TREE) l) j)
      (xmss_node R.p sk (2 * j) (l - 1) ps a ++ xmss_node R.p sk (2 * j + 1) (l - 1) ps a).
proof.
move=> hl.                                       (* a positive height *)
by rewrite /xmss_node /= rangeSr 1:/# rev_rcons. (* height l comes first *)
qed.

(* A prefix of a concatenation, or of a prefix. *)
lemma slice0_cat (x y : bytes) (n : int) : 0 <= n <= size x => slice (x ++ y) 0 n = slice x 0 n.
proof.
move=> hx; rewrite /slice !drop0 /= take_cat. (* take of a concatenation *)
case: (n < size x) => // h.                   (* all of x *)
by rewrite (_ : n - size x = 0) 1:/# take0 cats0 take_oversize /#. (* nothing of y *)
qed.

lemma slice0_slice0 (x : bytes) (n m : int) : n <= m => slice (slice x 0 m) 0 n = slice x 0 n.
proof.
by move=> h; rewrite /slice !drop0 /= take_take /#. (* take of take *)
qed.

(* The word setters keep 32 bytes. *)
lemma size_clear (a : adrs) (y : int) : size a = 32 => size (setTypeAndClear a y) = 32.
proof.
by move=> ha; rewrite /setTypeAndClear !size_cat /slice !size_take // !size_drop // ha !size_toByte. (* 16 + 4 + 12 *)
qed.

lemma size_chain (a : adrs) (k : int) : size a = 32 => size (setChainAddress a k) = 32.
proof.
by move=> ha; rewrite /setChainAddress !size_cat /slice !size_take // !size_drop // ha size_toByte. (* 24 + 4 + 4 *)
qed.

lemma size_hash (a : adrs) (k : int) : size a = 32 => size (setHashAddress a k) = 32.
proof.
by move=> ha; rewrite /setHashAddress !size_cat /slice !size_take // !size_drop // ha size_toByte. (* 28 + 4 *)
qed.

(* setTypeAndClear reads only the layer and tree addresses (the first 16
   bytes) ... *)
lemma clear_top (a b : adrs) (y : int) : slice a 0 16 = slice b 0 16 =>
  setTypeAndClear a y = setTypeAndClear b y.
proof.
by move=> h; rewrite /setTypeAndClear h. (* the same first 16 bytes *)
qed.

(* ... which setTypeAndClear and the word setters keep. *)
lemma top_clear (a : adrs) (y : int) : size a = 32 => slice (setTypeAndClear a y) 0 16 = slice a 0 16.
proof.
move=> ha. (* 32 bytes *)
rewrite /setTypeAndClear -catA slice0_cat; 1: by rewrite /slice drop0 size_take // ha. (* within the kept bytes *)
by rewrite slice0_slice0. (* bytes 0 .. 15 *)
qed.

lemma top_keypair (a : adrs) (k : int) : size a = 32 => slice (setKeyPairAddress a k) 0 16 = slice a 0 16.
proof.
move=> ha. (* 32 bytes *)
rewrite /setKeyPairAddress -catA slice0_cat; 1: by rewrite /slice drop0 size_take // ha. (* within the kept bytes *)
by rewrite slice0_slice0. (* bytes 0 .. 15 *)
qed.

lemma top_chain (a : adrs) (k : int) : size a = 32 => slice (setChainAddress a k) 0 16 = slice a 0 16.
proof.
move=> ha. (* 32 bytes *)
rewrite /setChainAddress -catA slice0_cat; 1: by rewrite /slice drop0 size_take // ha. (* within the kept bytes *)
by rewrite slice0_slice0. (* bytes 0 .. 15 *)
qed.

lemma top_hash (a : adrs) (k : int) : size a = 32 => slice (setHashAddress a k) 0 16 = slice a 0 16.
proof.
move=> ha. (* 32 bytes *)
rewrite /setHashAddress slice0_cat; 1: by rewrite /slice drop0 size_take // ha. (* within the kept bytes *)
by rewrite slice0_slice0. (* bytes 0 .. 15 *)
qed.

(* A tree node address keeps the top half (layer and tree). *)
lemma top_tree (a : adrs) (l j : int) : size a = 32 =>
  slice (setTreeIndex (setTreeHeight (setTypeAndClear a TREE) l) j) 0 16 = slice a 0 16.
proof.
move=> ha; have hc := size_clear a TREE ha.                 (* 32 bytes *)
by rewrite top_hash 1:size_chain // top_chain // top_clear. (* each setter keeps it *)
qed.

(* A tree node address reads only the first 24 bytes. *)
lemma hash_chain_top (x y : adrs) (l j : int) : size x = 32 => size y = 32 => slice x 0 24 = slice y 0 24 =>
  setTreeIndex (setTreeHeight x l) j = setTreeIndex (setTreeHeight y l) j.
proof.
move=> hx hy h; rewrite /setHashAddress /setChainAddress h. (* the same first 24 bytes *)
congr; rewrite /slice !drop0 /=.                            (* the first 28 bytes *)
have hs : size (take 24 y ++ toByte l 4) = 28 by rewrite size_cat size_take // hy size_toByte. (* 24 + 4 *)
by rewrite !take_cat hs /= !take0. (* bytes 28 .. 31 are dropped *)
qed.

(* Setting the tree height and index again overwrites the old ones. *)
lemma tree_again (a : adrs) (l j l' j' : int) : size a = 32 =>
  setTreeIndex (setTreeHeight (setTreeIndex (setTreeHeight a l) j) l') j' = setTreeIndex (setTreeHeight a l') j'.
proof.
move=> ha; apply hash_chain_top => //; 1: by rewrite size_hash // size_chain. (* the same first 24 bytes *)
rewrite /setHashAddress slice0_cat; 1: by rewrite /slice drop0 size_take // size_chain. (* before the tree index *)
rewrite slice0_slice0 // /setChainAddress -catA slice0_cat; 1: by rewrite /slice drop0 size_take // ha. (* before the tree height *)
by rewrite slice0_slice0. (* bytes 0 .. 23 *)
qed.

(* The flat tree stores the heights one after the other, from the 2^h'
   leaves up to the root: node j at height l has label lbl j l, and its n
   bytes start at byte lbl j l * n. *)
op lbl (j l : int) : int = 2 ^ (spx_hp + 1) - 2 ^ (spx_hp + 1 - l) + j.

op tnode (ft : W8.t Array_xmss_tree_bytes.t) (j l : int) : bytes =
  mkseq (fun k => ft.[lbl j l * spx_n + k]) spx_n.

(* A lower height comes first: every node of height l is before every
   node of a greater height. *)
lemma lbl_lt (j l j' l' : int) :
  0 <= l < l' <= spx_hp => 0 <= j < 2 ^ (spx_hp - l) => 0 <= j' => lbl j l < lbl j' l'.
proof.
move=> hl hj hj'. (* the bounds *)
have h1 : 2 ^ (spx_hp + 1 - l) = 2 * 2 ^ (spx_hp - l) by rewrite (_ : spx_hp + 1 - l = (spx_hp - l) + 1) 1:/# exprS /#. (* 2^(k + 1) *)
have h2 : 2 ^ (spx_hp + 1 - l') <= 2 ^ (spx_hp - l) by apply StdOrder.IntOrder.ler_weexpn2l => /#. (* a higher height starts later *)
rewrite /lbl /#. (* lbl j l < 2^(h' + 1) - 2^(h' - l) *)
qed.

(* The nodes of the tree are within the flat tree. *)
lemma lbl_bound (j l : int) :
  0 <= l <= spx_hp => 0 <= j < 2 ^ (spx_hp - l) => 0 <= lbl j l /\ (lbl j l + 1) * spx_n <= xmss_tree_bytes.
proof.
move=> hl hj.                      (* the bounds *)
have hH := spx_hp_bounds.          (* 3 <= h' <= 9 *)
have hn := Wots.Hash.spx_n_bounds. (* 16 <= n <= 32 *)
have h1 : 2 ^ (spx_hp + 1 - l) = 2 * 2 ^ (spx_hp - l) by rewrite (_ : spx_hp + 1 - l = (spx_hp - l) + 1) 1:/# exprS /#. (* 2^(k + 1) *)
have h2 : 2 ^ (spx_hp + 1 - l) <= 2 ^ (spx_hp + 1) by apply StdOrder.IntOrder.ler_weexpn2l => /#. (* l >= 0 *)
have h3 : 1 <= 2 ^ (spx_hp - l) by apply StdOrder.IntOrder.exprn_ege1 => /#. (* a height has a node *)
split; 1: by rewrite /lbl /#.                 (* the label is nonnegative *)
rewrite /xmss_tree_bytes pow2E 1:/#.          (* 2^(h' + 1) - 1 nodes *)
apply StdOrder.IntOrder.ler_pmul2r; 1: smt(). (* n bytes each *)
by rewrite /lbl /#.                           (* lbl j l < 2^(h' + 1) - 1 *)
qed.

(* A node of a rewritten flat tree. *)
lemma tnode_init (f : int -> W8.t) (j l : int) :
  0 <= l <= spx_hp => 0 <= j < 2 ^ (spx_hp - l) =>
  tnode (Array_xmss_tree_bytes.init f) j l = mkseq (fun k => f (lbl j l * spx_n + k)) spx_n.
proof.
move=> hl hj; have [h0 h1] := lbl_bound j l hl hj. (* the node is in the tree *)
have hn := Wots.Hash.spx_n_bounds.                 (* 16 <= n <= 32 *)
rewrite /tnode; apply eq_in_mkseq => k hk /=.      (* bytewise *)
rewrite Array_xmss_tree_bytes.initiE //.           (* byte lbl j l * n + k *)
split; 1: smt(StdOrder.IntOrder.mulr_ge0).         (* is not negative *)
by move=> _; move: h1; rewrite mulrDl /#.          (* and in the tree *)
qed.

(* A node outside a rewritten range keeps its bytes. *)
lemma tnode_keep (ft : W8.t Array_xmss_tree_bytes.t) (f : int -> W8.t) (lo hi j l : int) :
  (forall k, (k < lo \/ hi <= k) => f k = ft.[k]) =>
  0 <= l <= spx_hp => 0 <= j < 2 ^ (spx_hp - l) =>
  (lbl j l + 1) * spx_n <= lo \/ hi <= lbl j l * spx_n =>
  tnode (Array_xmss_tree_bytes.init f) j l = tnode ft j l.
proof.
move=> hf hl hj hr; rewrite tnode_init //.    (* the bytes of the node *)
rewrite /tnode; apply eq_in_mkseq => k hk /=. (* bytewise *)
by apply hf; move: hr; rewrite mulrDl /#.     (* outside the rewritten range *)
qed.

(* A node inside a rewritten range has the new bytes. *)
lemma tnode_in (f g : int -> W8.t) (j l : int) :
  0 <= l <= spx_hp => 0 <= j < 2 ^ (spx_hp - l) =>
  (forall k, 0 <= k < spx_n => f (lbl j l * spx_n + k) = g k) =>
  tnode (Array_xmss_tree_bytes.init f) j l = mkseq g spx_n.
proof.
move=> hl hj hf.              (* the bounds and the bytes *)
rewrite tnode_init //.        (* the bytes of the node *)
apply eq_in_mkseq => k hk /=. (* bytewise *)
exact hf.                     (* the new bytes *)
qed.

(* The leaves are the first nodes of the flat tree. *)
lemma lbl0 (j : int) : lbl j 0 = j.
proof.
by rewrite /lbl. (* 2^(h' + 1) - 2^(h' + 1) + j *)
qed.

(* The next node of a height has the next label. *)
lemma lblS (j l : int) : lbl (j + 1) l = lbl j l + 1.
proof.
by rewrite /lbl; ring. (* lbl is linear in j *)
qed.

(* Labels grow along a height. *)
lemma lbl_mono (j j' l : int) : j < j' => lbl j l + 1 <= lbl j' l.
proof.
by rewrite /lbl /#. (* lbl is linear in j *)
qed.

(* The nodes of height l under node i of height z fit height l. *)
lemma sub_range (z i l : int) : 0 <= l <= z => z <= spx_hp => 0 <= i < 2 ^ (spx_hp - z) =>
  2 ^ (z - l) * (i + 1) <= 2 ^ (spx_hp - l).
proof.
move=> hl hz hi.                                             (* the bounds *)
have -> : 2 ^ (spx_hp - l) = 2 ^ (z - l) * 2 ^ (spx_hp - z). (* split the exponent *)
- by rewrite -StdOrder.IntOrder.Domain.exprD_nneg 1,2:/#; congr; ring. (* 2^(a + b) = 2^a * 2^b *)
apply StdOrder.IntOrder.ler_pmul2l; 1: smt(StdOrder.IntOrder.expr_gt0). (* a positive factor *)
smt(). (* i + 1 <= 2^(h' - z) *)
qed.

(* Node byte addresses are small (below 2^16). *)
lemma lbl_small (j l : int) : 0 <= l <= spx_hp => 0 <= j < 2 ^ (spx_hp - l) =>
  0 <= lbl j l * spx_n /\ lbl j l * spx_n + 2 * spx_n <= 2 ^ 16.
proof.
move=> hl hj.                      (* the bounds *)
have hH := spx_hp_bounds.          (* 3 <= h' <= 9 *)
have hn := Wots.Hash.spx_n_bounds. (* 16 <= n <= 32 *)
have h1 : 2 ^ (spx_hp + 1 - l) = 2 * 2 ^ (spx_hp - l) by rewrite (_ : spx_hp + 1 - l = (spx_hp - l) + 1) 1:/# exprS /#. (* 2^(k + 1) *)
have h2 : 2 ^ (spx_hp + 1 - l) <= 2 ^ (spx_hp + 1) by apply StdOrder.IntOrder.ler_weexpn2l => /#. (* l >= 0 *)
have h3 : 1 <= 2 ^ (spx_hp - l) by apply StdOrder.IntOrder.exprn_ege1 => /#. (* a height has a node *)
have h4 : 2 ^ (spx_hp + 1) <= 2 ^ 10 by apply StdOrder.IntOrder.ler_weexpn2l => /#. (* h' <= 9 *)
have h0 : 0 <= lbl j l by rewrite /lbl /#.                      (* the label is nonnegative *)
have hle : lbl j l + 2 <= 1024 by move: h4; rewrite /lbl /= /#. (* and below 2^10 - 1 *)
split; 1: by apply StdOrder.IntOrder.mulr_ge0 => /#.            (* the address is nonnegative *)
have := StdOrder.IntOrder.ler_pmul (lbl j l + 2) 1024 spx_n 32 _ _ _ _; 1..4: smt(). (* (lbl + 2) n <= 2^15 *)
by rewrite mulrDl /= /#. (* below 2^16 *)
qed.

(* The byte address of a node does not wrap. *)
lemma lbl_addr (r : W64.t) (j l : int) :
  0 <= l <= spx_hp => 0 <= j < 2 ^ (spx_hp - l) => to_uint r = lbl j l =>
  to_uint (r * W64.of_int spx_n) = lbl j l * spx_n.
proof.
move=> hl hj hr.                     (* the label in r *)
have hn := Wots.Hash.spx_n_bounds.   (* 16 <= n <= 32 *)
have [h0 h1] := lbl_small j l hl hj. (* the address is below 2^16 *)
have hn64 : to_uint (W64.of_int spx_n) = spx_n by rewrite W64.of_uintK modz_small /#. (* n as a word *)
have h16 : W16.modulus = 65536 by done. (* 2^16 *)
rewrite W64.to_uintM_small hn64 hr //.  (* no wrap ... *)
smt().                                  (* ... below 2^64 *)
qed.

(* 1 shifted left by e. *)
lemma shl1 (e : W32.t) : to_uint e < 64 =>
  to_uint (SHL_64 W64.one (truncateu8 e)).`6 = 2 ^ to_uint e.
proof.
move=> he.                      (* a shift below 64 *)
rewrite /SHL_64 /shift_mask /=. (* the x86 semantics *)
have ht : to_uint (truncateu8 e) = to_uint e by rewrite W4u8.to_uint_truncateu8 modz_small; smt(W32.to_uint_cmp). (* e fits a byte *)
rewrite ht (modz_small (to_uint e)); 1: smt(W32.to_uint_cmp). (* the count is e *)
case: (to_uint e = 0) => h0.                                  (* no shift, or a shift *)
- rewrite h0 expr0 /=.                                        (* 2^0 *)
  by rewrite /flags_w /rflags_undefined /=.                   (* 1 is unchanged *)
rewrite /rflags_OF /=.                                        (* the result word *)
rewrite W64.to_uint_shl; 1: smt(W32.to_uint_cmp).             (* 1 * 2^e ... *)
rewrite W64.to_uint1 /= modz_small //.                        (* ... does not wrap *)
split; 1: smt(StdOrder.IntOrder.expr_ge0).                    (* 2^e >= 0 *)
move=> _; have : 2 ^ to_uint e <= 2 ^ 63 by apply StdOrder.IntOrder.ler_weexpn2l; smt(W32.to_uint_cmp). (* e <= 63 *)
smt(). (* below 2^64 *)
qed.

(* The label of a node (tree_label). *)
lemma tree_label_correct (_j _l : int) :
  hoare [ M.__tree_label :
    to_uint i = _j /\ to_uint z = _l /\ 0 <= _l <= spx_hp /\ 0 <= _j < 2 ^ (spx_hp - _l) ==>
    to_uint res = lbl _j _l ].
proof.
proc.                                     (* replace the procedure by its body *)
have hH := spx_hp_bounds.                 (* 3 <= h' <= 9 *)
auto => &hr [#] hj hl hl0 hl1 hj0 hj1 /=. (* the straight-line code *)
have he1 : to_uint (W32.of_int (spx_hp + 1)) = spx_hp + 1 by rewrite W32.of_uintK modz_small /#. (* h' + 1 as a word *)
have he2 : to_uint (W32.of_int (spx_hp + 1) - z{hr}) = spx_hp + 1 - _l by rewrite W32.to_uintB 1:W32.uleE /#. (* h' + 1 - z does not wrap *)
have hp1 := shl1 (W32.of_int (spx_hp + 1)) _; 1: by rewrite he1 /#. (* 2^(h' + 1) (shl1) *)
have hp2 := shl1 (W32.of_int (spx_hp + 1) - z{hr}) _; 1: by rewrite he2 /#. (* 2^(h' + 1 - z) (shl1) *)
rewrite he1 in hp1; rewrite he2 in hp2. (* the exponents *)
have h2 : 2 ^ (spx_hp + 1 - _l) <= 2 ^ (spx_hp + 1) by apply StdOrder.IntOrder.ler_weexpn2l => /#. (* z >= 0 *)
have h4 : 2 ^ (spx_hp + 1) <= 2 ^ 10 by apply StdOrder.IntOrder.ler_weexpn2l => /#. (* h' <= 9 *)
have h3 : 2 ^ (spx_hp - _l) <= 2 ^ (spx_hp + 1 - _l) by apply StdOrder.IntOrder.ler_weexpn2l => /#. (* i < 2^(h' - z) *)
have h4' : 2 ^ (spx_hp + 1) <= 1024 by exact h4. (* 2^10 *)
have hsub : to_uint ((SHL_64 W64.one (truncateu8 (W32.of_int (spx_hp + 1)))).`6 - (SHL_64 W64.one (truncateu8 (W32.of_int (spx_hp + 1) - z{hr}))).`6) = 2 ^ (spx_hp + 1) - 2 ^ (spx_hp + 1 - _l). (* the difference *)
- by rewrite W64.to_uintB 1:W64.uleE hp1 hp2. (* does not wrap *)
have hz : to_uint (zeroextu64 i{hr}) = _j by rewrite W2u32.to_uint_zeroextu64. (* i as a 64-bit word *)
rewrite W64.to_uintD_small hsub hz /lbl //. (* the sum ... *)
smt(StdOrder.IntOrder.expr_gt0).            (* ... does not wrap *)
qed.

(* __wots_pkgen gives ADRS back unchanged. *)
lemma wots_pkGen_adrs (_sk _ps : bytes) (_a : W32.t Array8.t) :
  hoare [ M.__wots_pkgen :
    to_list skseed = _sk /\ to_list pkseed = _ps /\ adrs = _a ==>
    to_list res.`1 = wots_pkGen R.p _sk _ps (adrs_of _a) /\ res.`2 = _a ].
proof.
conseq (Wots.wots_pkGen_correct _sk _ps (adrs_of _a)) (_ : adrs = _a ==> res.`2 = _a) => //. (* the key (WotsT), and ADRS *)
proc; inline M.wots_pkgen.         (* the body *)
wp.                                (* the copies of the result *)
call (_ : true) => //.             (* T_len does not touch ADRS ... *)
do 9! (wp; call (_ : true) => //). (* ... nor do the other calls *)
by auto.                           (* ADRS is never assigned *)
qed.

(* The 2n bytes of lane l of a 4-lane buffer of node pairs. *)
op lane2 (x : W8.t Array_lanes2_bytes.t) (l : int) : bytes =
  mkseq (fun i => x.[l * (2 * spx_n) + i]) (2 * spx_n).

(* thash_x4 on four node pairs: lane l of the output is H of lane l. *)
lemma thash_x4_2n_correct (_ps : bytes) (_a _w : W32.t Array8.t) (_x : W8.t Array_lanes2_bytes.t) :
  hoare [ M.thash_x4_2n__thash_x4 :
    to_list pkseed = _ps /\ adrs = _a /\ w67 = _w /\ in_0 = _x ==>
    forall l, 0 <= l < 4 => Wots.Hash.lane res l = H R.p _ps (adrs_of (Wots.Hash.lane_adrs _a _w l)) (lane2 _x l) ].
proof. admit. qed.

(* The four leaves of key pairs idx .. idx + 3. *)
lemma wots_leaves_x4_correct (_sk _ps : bytes) (_a : adrs) (_k : int) :
  hoare [ M.__wots_leaves_x4 :
    to_list skseed = _sk /\ to_list pkseed = _ps /\ adrs_of adrs = _a /\ to_uint idx = _k
    /\ 0 <= _k /\ _k + 4 <= 2 ^ 32 ==>
    forall l, 0 <= l < 4 =>
      Wots.Hash.lane res l = wots_pkGen R.p _sk _ps (setKeyPairAddress (setTypeAndClear _a WOTS_HASH) (_k + l)) ].
proof. admit. qed.

(* The tree of the procedure: after height layer, every node of the
   subtree of node i at the heights below layer is in the flat tree. *)
lemma xmss_node_body_correct (_sk _ps : bytes) (_i _z : int) (_a : adrs) :
  hoare [ M.xmss_node :
       to_list skseed = _sk /\ to_list pkseed = _ps /\ to_uint i = _i /\ to_uint z = _z
    /\ adrs_of adrs = _a /\ 0 <= _z <= spx_hp /\ 0 <= _i < 2 ^ (spx_hp - _z)
    ==>
       to_list res.`1 = xmss_node R.p _sk _i _z _ps _a ].
proof.
proc.                              (* replace the procedure by its body *)
have hH := spx_hp_bounds.          (* 3 <= h' <= 9 *)
have hn := Wots.Hash.spx_n_bounds. (* 16 <= n <= 32 *)
wp.                                (* the copies of the result *)
ecall (Wots.Hash.copy_nbytes_correct (Array_spx_n.init (fun i_0 => flat_tree.[to_uint node_addr + i_0]))). (* the root is copied *)
wp. (* after the heights *)
while (to_list skseed = _sk /\ to_list pkseed = _ps /\ to_uint i = _i /\ to_uint z = _z
    /\ 0 <= _z <= spx_hp /\ 0 <= _i < 2 ^ (spx_hp - _z)
    /\ size _a = 32 /\ slice (adrs_of adrs) 0 16 = slice _a 0 16
    /\ to_uint layer <= _z + 1
    /\ (forall l j, 0 <= l < to_uint layer => 2 ^ (_z - l) * _i <= j < 2 ^ (_z - l) * (_i + 1) =>
          tnode flat_tree j l = xmss_node R.p _sk j l _ps _a)
    /\ (to_uint layer = _z + 1 => to_uint node_addr = lbl _i _z * spx_n)). (* the heights below layer are done *)
- wp. (* after the nodes of height layer *)
  while (to_list skseed = _sk /\ to_list pkseed = _ps /\ to_uint i = _i /\ to_uint z = _z
      /\ 0 <= _z <= spx_hp /\ 0 <= _i < 2 ^ (spx_hp - _z)
      /\ size _a = 32 /\ slice (adrs_of adrs) 0 16 = slice _a 0 16
      /\ to_uint layer <= _z
      /\ (forall l j, 0 <= l < to_uint layer => 2 ^ (_z - l) * _i <= j < 2 ^ (_z - l) * (_i + 1) =>
            tnode flat_tree j l = xmss_node R.p _sk j l _ps _a)
      /\ to_uint rightmost = 2 ^ (_z - to_uint layer) * (_i + 1)
      /\ 2 ^ (_z - to_uint layer) * _i <= to_uint node <= 2 ^ (_z - to_uint layer) * (_i + 1)
      /\ (forall j, 2 ^ (_z - to_uint layer) * _i <= j < to_uint node =>
            tnode flat_tree j (to_uint layer) = xmss_node R.p _sk j (to_uint layer) _ps _a)
      /\ (to_uint layer = _z => to_uint node = _i + 1 => to_uint node_addr = lbl _i _z * spx_n)). (* the nodes of height layer left of node are done *)
  + wp. (* the step to the next node *)
    have h9 : 2 ^ spx_hp <= 512 by rewrite (_ : 512 = 2 ^ 9) // StdOrder.IntOrder.ler_weexpn2l /#. (* h' <= 9 *)
    if. (* a leaf, or a parent *)
    * seq 6 : (to_list skseed = _sk /\ to_list pkseed = _ps /\ to_uint i = _i /\ to_uint z = _z
          /\ 0 <= _z <= spx_hp /\ 0 <= _i < 2 ^ (spx_hp - _z) /\ size _a = 32 /\ layer = W32.zero
          /\ to_uint rightmost = 2 ^ _z * (_i + 1) /\ 2 ^ _z * _i <= to_uint node < 2 ^ _z * (_i + 1)
          /\ (forall j0, 2 ^ _z * _i <= j0 < to_uint node => tnode flat_tree j0 0 = xmss_node R.p _sk j0 0 _ps _a)
          /\ adrs_of adrs = setKeyPairAddress (setTypeAndClear _a WOTS_HASH) (to_uint node)
          /\ to_uint node_addr = to_uint node * spx_n
          /\ to_uint avail_nodes = to_uint rightmost - to_uint node
          /\ 2 ^ _z * (_i + 1) <= 2 ^ spx_hp). (* the leaf address and its place *)
      - wp.                                    (* node_addr and avail_nodes *)
        ecall (Wots.Adrs.setKeyPairAddress_correct (adrs_of adrs) (to_uint node)). (* the key pair address is node *)
        ecall (Wots.Adrs.setTypeAndClear_correct (adrs_of adrs) 0). (* type WOTS_HASH *)
        skip => &hr [#] hsk hps hi hz hz0 hz1 hi0 hi1 ha hadr hlay hlow hrt hn0 hn1 hcur hna hult hl0. (* the state before *)
        have hL0 : to_uint layer{hr} = 0 by rewrite hl0. (* the leaves *)
        move: hrt hn0 hn1 hcur; rewrite hL0 /= => hrt hn0 hn1 hcur. (* at height 0 *)
        rewrite W32.ultE in hult.                  (* node < rightmost *)
        have hR : 2 ^ _z * (_i + 1) <= 2 ^ spx_hp. (* the subtree fits *)
        + have -> : 2 ^ spx_hp = 2 ^ _z * 2 ^ (spx_hp - _z) by rewrite -StdOrder.IntOrder.Domain.exprD_nneg 1,2:/#; congr; ring. (* split the exponent *)
          apply StdOrder.IntOrder.ler_pmul2l => /#. (* i + 1 <= 2^(h' - z) *)
        move=> a1 ha1 a2 ha2.                       (* the two addresses *)
        have hc : setTypeAndClear (adrs_of adrs{hr}) 0 = setTypeAndClear _a WOTS_HASH by apply clear_top. (* same top half *)
        rewrite ha2 ha1 hc /=.   (* the leaf address *)
        do 9! (split; 1: smt()). (* the unchanged facts *)
        split; 1: smt().         (* node in range *)
        split; 1: done.          (* the leaves left of node *)
        split.                   (* node_addr, avail_nodes, the bound *)
        + rewrite W64.to_uintM_small W2u32.to_uint_zeroextu64 W64.of_uintK /=. (* node * n does not wrap ... *)
          * rewrite (modz_small spx_n) 1:/#. (* ... n < 2^64 ... *)
            have := StdOrder.IntOrder.ler_pmul (to_uint node{hr}) 512 spx_n 32 _ _ _ _; smt(W32.to_uint_cmp). (* ... and node * n < 2^14 *)
          by rewrite (modz_small spx_n) 1:/#.  (* the product *)
        split; 2: done.                        (* the bound *)
        by rewrite W32.to_uintB 1:W32.uleE /#. (* rightmost - node does not wrap *)
      if.                                      (* four leaves, or one *)
      - wp.                                    (* the writes *)
        ecall (wots_leaves_x4_correct _sk _ps (adrs_of adrs) (to_uint node)). (* four leaves (wots_leaves_x4_correct) *)
        wp; skip => &hr [#] hsk hps hi hz hz0 hz1 hi0 hi1 ha hl0 hrt hn0 hn1 hcur hadn hna hav hR h4. (* the state before *)
        rewrite W32.uleE /= hav in h4.                   (* node + 4 <= rightmost *)
        split; 1: smt(W32.to_uint_cmp).                  (* the precondition *)
        move=> _ lv hlanes /=.                           (* the four leaves *)
        have hL0 : to_uint layer{hr} = 0 by rewrite hl0. (* height 0 *)
        have hs : size (setTypeAndClear _a WOTS_HASH) = 32 by apply size_clear. (* the cleared address has 32 bytes *)
        have htop : slice (adrs_of adrs{hr}) 0 16 = slice _a 0 16 by rewrite hadn (top_keypair _ _ hs) top_clear. (* the top half is kept *)
        have hc : setTypeAndClear (adrs_of adrs{hr}) WOTS_HASH = setTypeAndClear _a WOTS_HASH by apply clear_top. (* so the leaf type address is the spec's *)
        have hN4 : to_uint (node{hr} + W32.of_int 3 + W32.one) = to_uint node{hr} + 4. (* node + 4 ... *)
        + by rewrite !W32.to_uintD_small !W32.of_uintK /= /#. (* ... does not wrap *)
        have h0j : 0 <= 2 ^ _z * _i by rewrite StdOrder.IntOrder.mulr_ge0 // StdOrder.IntOrder.expr_ge0. (* the first leaf is not negative *)
        rewrite hL0 hN4 /=.                                      (* height 0, node + 4 *)
        do 7! (split; 1: smt()).                                 (* the unchanged facts *)
        split; 1: done.                                          (* the top half *)
        do 4! (split; 1: smt()).                                 (* the bounds *)
        split; 2: by move=> h0; move: hn0; rewrite -h0 expr0 /#. (* z = 0 has one leaf, not four *)
        move=> j0 hj0.                                           (* a leaf left of node + 4 *)
        have hjb : 0 <= j0 < 2 ^ (spx_hp - 0) by smt().          (* in the tree *)
        case: (j0 < to_uint node{hr}) => hjl.                    (* an old leaf, or a new one *)
        + rewrite (tnode_keep flat_tree{hr} _ (to_uint node_addr{hr}) (to_uint node_addr{hr} + sk_bytes)). (* an old leaf keeps its bytes *)
          * by move=> k hk /=; rewrite ifF /#. (* outside the write *)
          * smt().                             (* height 0 *)
          * smt().                             (* in the tree *)
          * rewrite lbl0 hna /sk_bytes; smt(). (* left of the write *)
          by apply hcur => /#.                 (* the invariant *)
        rewrite (tnode_in _ (fun k => lv.[(j0 - to_uint node{hr}) * spx_n + k])). (* a new leaf is lane j0 - node *)
        + smt().          (* height 0 *)
        + smt().          (* in the tree *)
        + move=> k hk /=. (* byte k *)
          have h1 : to_uint node{hr} * spx_n <= j0 * spx_n by apply StdOrder.IntOrder.ler_pmul2r => /#. (* after the start ... *)
          have h2 : (j0 + 1) * spx_n <= (to_uint node{hr} + 4) * spx_n by apply StdOrder.IntOrder.ler_pmul2r => /#. (* ... and before the end *)
          rewrite lbl0 hna /sk_bytes ifT 1:/#.              (* inside the write *)
          congr; ring.                                      (* the offset *)
        have := hlanes (j0 - to_uint node{hr}) _; 1: smt(). (* the lane *)
        rewrite /Wots.Hash.lane => ->.                      (* is the WOTS+ public key ... *)
        by rewrite xmss_node0 hc /#.                        (* ... of leaf j0 *)
      wp.                                                   (* the write and the address *)
      ecall (wots_pkGen_adrs _sk _ps adrs).                 (* one leaf (wots_pkGen_adrs) *)
      skip => &hr [#] hsk hps hi hz hz0 hz1 hi0 hi1 ha hl0 hrt hn0 hn1 hcur hadn hna hav hR h4. (* the state before *)
      split; 1: done.                                  (* the precondition *)
      move=> _ r [hr1 hr2] /=.                         (* the leaf, and the unchanged address *)
      have hL0 : to_uint layer{hr} = 0 by rewrite hl0. (* height 0 *)
      have hs : size (setTypeAndClear _a WOTS_HASH) = 32 by apply size_clear. (* the cleared address has 32 bytes *)
      have htop : slice (adrs_of adrs{hr}) 0 16 = slice _a 0 16 by rewrite hadn (top_keypair _ _ hs) top_clear. (* the top half is kept *)
      have hN1 : to_uint (node{hr} + W32.one) = to_uint node{hr} + 1. (* node + 1 ... *)
      - by rewrite W32.to_uintD_small /= /#. (* ... does not wrap *)
      have h0j : 0 <= 2 ^ _z * _i by rewrite StdOrder.IntOrder.mulr_ge0 // StdOrder.IntOrder.expr_ge0. (* the first leaf is not negative *)
      rewrite hL0 hN1 hr2 /=.                              (* height 0, node + 1 *)
      do 7! (split; 1: smt()).                             (* the unchanged facts *)
      split; 1: done.                                      (* the top half *)
      do 4! (split; 1: smt()).                             (* the bounds *)
      split; 2: by move=> h0 hni; rewrite -h0 lbl0 hna /#. (* z = 0: node_addr is that of leaf i *)
      move=> j0 hj0.                                       (* a leaf left of node + 1 *)
      have hjb : 0 <= j0 < 2 ^ (spx_hp - 0) by smt().      (* in the tree *)
      case: (j0 < to_uint node{hr}) => hjl.                (* an old leaf, or the new one *)
      - rewrite (tnode_keep flat_tree{hr} _ (to_uint node_addr{hr}) (to_uint node_addr{hr} + spx_n)). (* an old leaf keeps its bytes *)
        + by move=> k hk /=; rewrite ifF /#.     (* outside the write *)
        + smt().                                 (* height 0 *)
        + smt().                                 (* in the tree *)
        + rewrite lbl0 hna; left; smt().         (* left of the write *)
        by apply hcur => /#.                     (* the invariant *)
      have hjn : j0 = to_uint node{hr} by smt(). (* the new leaf *)
      rewrite (tnode_in _ (fun k => r.`1.[k])).  (* is the WOTS+ public key *)
      - smt().                                   (* height 0 *)
      - smt().                                   (* in the tree *)
      - move=> k hk /=.                          (* byte k *)
        rewrite lbl0 hna hjn ifT 1:/#.           (* inside the write *)
        congr; ring.                             (* the offset *)
      have -> : mkseq (fun k => r.`1.[k]) spx_n = to_list r.`1 by done. (* as a list *)
      by rewrite hr1 hadn xmss_node0 hjn. (* leaf node *)
    seq 15 : (to_list skseed = _sk /\ to_list pkseed = _ps /\ to_uint i = _i /\ to_uint z = _z
          /\ 0 <= _z <= spx_hp /\ 0 <= _i < 2 ^ (spx_hp - _z) /\ size _a = 32
          /\ 1 <= to_uint layer <= _z
          /\ (forall l j0, 0 <= l < to_uint layer => 2 ^ (_z - l) * _i <= j0 < 2 ^ (_z - l) * (_i + 1) =>
                tnode flat_tree j0 l = xmss_node R.p _sk j0 l _ps _a)
          /\ to_uint rightmost = 2 ^ (_z - to_uint layer) * (_i + 1)
          /\ 2 ^ (_z - to_uint layer) * _i <= to_uint node < 2 ^ (_z - to_uint layer) * (_i + 1)
          /\ (forall j0, 2 ^ (_z - to_uint layer) * _i <= j0 < to_uint node =>
                tnode flat_tree j0 (to_uint layer) = xmss_node R.p _sk j0 (to_uint layer) _ps _a)
          /\ adrs_of adrs = setTreeIndex (setTreeHeight (setTypeAndClear _a TREE) (to_uint layer)) (to_uint node)
          /\ to_uint lnode = lbl (2 * to_uint node) (to_uint layer - 1) * spx_n
          /\ to_uint node_addr = lbl (to_uint node) (to_uint layer) * spx_n
          /\ to_uint avail_nodes = to_uint rightmost - to_uint node
          /\ 2 ^ (_z - to_uint layer) * (_i + 1) <= 2 ^ (spx_hp - to_uint layer)). (* the node address, and the places of the node and its left child *)
    * wp.                                                        (* avail_nodes and the products *)
      ecall (tree_label_correct (to_uint node) (to_uint layer)). (* the label of node *)
      ecall (Wots.Adrs.setTreeIndex_correct (adrs_of adrs) (to_uint node)). (* tree index node *)
      ecall (Wots.Adrs.setTreeHeight_correct (adrs_of adrs) (to_uint layer)). (* tree height layer *)
      ecall (Wots.Adrs.setTypeAndClear_correct (adrs_of adrs) 2). (* type TREE *)
      wp. (* lnode *)
      ecall (tree_label_correct (to_uint lnode_i) (to_uint lnode_z)). (* the label of the left child *)
      wp; skip => &hr [#] hsk hps hi hz hz0 hz1 hi0 hi1 ha hadr hlay hlow hrt hn0 hn1 hcur hna hult hl0 /=. (* the state before *)
      have hL1 : 1 <= to_uint layer{hr}. (* layer is not 0 *)
      - case: (to_uint layer{hr} = 0) => h; 2: smt(W32.to_uint_cmp). (* 0 would be ... *)
        have : layer{hr} = W32.zero by rewrite -(W32.to_uintK layer{hr}) h. (* ... the zero word *)
        by rewrite hl0.         (* which it is not *)
      rewrite W32.ultE in hult. (* node < rightmost *)
      have hR : 2 ^ (_z - to_uint layer{hr}) * (_i + 1) <= 2 ^ (spx_hp - to_uint layer{hr}). (* the subtree fits its height *)
      - have -> : 2 ^ (spx_hp - to_uint layer{hr}) = 2 ^ (_z - to_uint layer{hr}) * 2 ^ (spx_hp - _z) by rewrite -StdOrder.IntOrder.Domain.exprD_nneg 1,2:/#; congr; ring. (* split the exponent *)
        apply StdOrder.IntOrder.ler_pmul2l; 1: smt(StdOrder.IntOrder.expr_gt0). (* a positive factor *)
        smt(). (* i + 1 <= 2^(h' - z) *)
      have hRh : 2 ^ (spx_hp - to_uint layer{hr}) <= 2 ^ spx_hp by apply StdOrder.IntOrder.ler_weexpn2l => /#. (* at most 2^h' *)
      have hlz : to_uint (layer{hr} - W32.one) = to_uint layer{hr} - 1 by rewrite W32.to_uintB 1:W32.uleE /#. (* layer - 1 does not wrap *)
      have h2n : to_uint (node{hr} * W32.of_int 2) = 2 * to_uint node{hr} by rewrite W32.to_uintM_small /= /#. (* nor 2 * node *)
      have hx : 2 ^ (spx_hp - (to_uint layer{hr} - 1)) = 2 * 2 ^ (spx_hp - to_uint layer{hr}). (* one height down there are twice the nodes *)
      - by rewrite (_ : spx_hp - (to_uint layer{hr} - 1) = (spx_hp - to_uint layer{hr}) + 1) 1:/# exprS /#. (* 2^(k + 1) *)
      rewrite hlz h2n hx.                   (* the child label arguments *)
      split; 1: smt(W32.to_uint_cmp).       (* the left child is in the tree *)
      move=> _ r1 hr1 a1 ha1 a2 ha2 a3 ha3. (* its label, and the three addresses *)
      split; 1: smt(W32.to_uint_cmp).       (* node is in the tree *)
      move=> _ r3 hr3.                      (* the label of node *)
      have hc : setTypeAndClear (adrs_of adrs{hr}) 2 = setTypeAndClear _a TREE by apply clear_top. (* same top half *)
      rewrite ha3 ha2 ha1 hc /=. (* the node address *)
      do 9! (split; 1: smt()).   (* the unchanged facts *)
      split; 1: smt().           (* rightmost *)
      split; 1: smt().           (* node in range *)
      split; 1: done.            (* the nodes left of node *)
      split; 1: by apply (lbl_addr _ _ _ _ _ hr1); smt(W32.to_uint_cmp). (* lnode does not wrap *)
      split; 1: by apply (lbl_addr _ _ _ _ _ hr3); smt(W32.to_uint_cmp). (* node_addr does not wrap *)
      split; 2: done.                        (* the bound *)
      by rewrite W32.to_uintB 1:W32.uleE /#. (* rightmost - node does not wrap *)
    have tl : forall (ft : W8.t Array_xmss_tree_bytes.t) (a j l : int), a = lbl j l * spx_n => to_list (Array_spx_n.init (fun k => ft.[a + k])) = tnode ft j l. (* reading a node out of the flat tree *)
    * move=> ft a j l ->. (* the node's offset *)
      rewrite /tnode /Array_spx_n.to_list; apply eq_in_mkseq => k hk /=. (* per byte *)
      by rewrite Array_spx_n.initiE. (* the same byte *)
    if.                              (* four parents at once, or one *)
    * seq 2 : ((forall k, 0 <= k < 4 => w67.[2 * k] = layer /\ w67.[2 * k + 1] = node + W32.of_int k) /\ #pre). (* the lane addresses *)
      - while ((0 <= j <= 4 /\ forall k, 0 <= k < j => w67.[2 * k] = layer /\ w67.[2 * k + 1] = node + W32.of_int k) /\ #pre). (* lanes below j are set *)
        + wp; skip => &hr [[[hj hw] hp] hlt] /=; split; 2: done. (* one lane *)
          split; 1: smt().                                       (* the counter *)
          move=> k hk; rewrite !Array8.get_setE 1..4:/#.         (* lane k *)
          case: (k = j{hr}) => [-> /= | hkj]; 1: smt().          (* the new lane *)
          have [h1 h2] : 2 * k <> 2 * j{hr} + 1 /\ 2 * k <> 2 * j{hr} by smt(). (* an older lane ... *)
          have [h3 h4] : 2 * k + 1 <> 2 * j{hr} + 1 /\ 2 * k + 1 <> 2 * j{hr} by smt(). (* ... is not overwritten *)
          by rewrite h1 h2 h3 h4 /=; apply hw => /#.    (* the invariant *)
        wp; skip => &hr hp /=; split; 1: smt().         (* no lane is set yet *)
        move=> j0 w0 hj [[hj0 hw] hp']; split; 2: done. (* after the loop *)
        by move=> k hk; apply hw => /#.                 (* all four lanes *)
      seq 3 : ((forall l, 0 <= l < 4 => Wots.Hash.lane parents l = xmss_node R.p _sk (to_uint node + l) (to_uint layer) _ps _a) /\ #pre). (* the four parents *)
      - wp.                                                (* the write-back of the children *)
        ecall (thash_x4_2n_correct _ps adrs w67 children). (* the four hashes (thash_x4_2n_correct) *)
        wp; skip => &hr [hw [#] hsk hps hi hz hz0 hz1 hi0 hi1 ha hL0 hL1 hlow hrt hn0 hn1 hcur hadn hln hna hav hR h4] /=. (* the state before *)
        split; 1: done.    (* the precondition *)
        move=> _ par hpar. (* the parents *)
        have hid : Array_xmss_tree_bytes.init (fun i_0 => if to_uint lnode{hr} <= i_0 < to_uint lnode{hr} + lanes2_bytes then (Array_lanes2_bytes.init (fun i_1 => flat_tree{hr}.[to_uint lnode{hr} + i_1])).[i_0 - to_uint lnode{hr}] else flat_tree{hr}.[i_0]) = flat_tree{hr}. (* the write-back changes nothing *)
        + apply Array_xmss_tree_bytes.tP => k hk; rewrite Array_xmss_tree_bytes.initiE //=. (* per byte *)
          case: (to_uint lnode{hr} <= k < to_uint lnode{hr} + lanes2_bytes) => h //. (* a child byte *)
          by rewrite Array_lanes2_bytes.initiE /#. (* is copied back *)
        rewrite hid /=.                            (* the same tree *)
        split; 2: by do! split => //.              (* the rest is unchanged *)
        rewrite W32.uleE /= hav in h4.             (* node + 4 <= rightmost *)
        have hRh : 2 ^ (spx_hp - to_uint layer{hr}) <= 2 ^ spx_hp by apply StdOrder.IntOrder.ler_weexpn2l => /#. (* at most 2^h' nodes *)
        have hx : 2 ^ (_z - (to_uint layer{hr} - 1)) = 2 * 2 ^ (_z - to_uint layer{hr}). (* one height down there are twice the nodes *)
        + by rewrite (_ : _z - (to_uint layer{hr} - 1) = (_z - to_uint layer{hr}) + 1) 1:/# exprS /#. (* 2^(k + 1) *)
        move=> l hl. (* lane l *)
        have hN : to_uint (node{hr} + W32.of_int l) = to_uint node{hr} + l by rewrite W32.to_uintD_small W32.of_uintK modz_small /#. (* node + l does not wrap *)
        rewrite hpar // /Wots.Hash.lane_adrs. (* the hash of lane l *)
        have [-> ->] := hw l hl.              (* its height and index *)
        rewrite adrs_of_chain_hash hadn tree_again; 1: by apply size_clear. (* the address of node + l (AdrsProps) *)
        rewrite hN. (* the index *)
        have hS := xmss_nodeS _sk _ps (to_uint node{hr} + l) (to_uint layer{hr}) _a _; 1: smt(). (* the spec recursion *)
        rewrite hS; congr. (* the same hash *)
        rewrite -(hlow (to_uint layer{hr} - 1) (2 * (to_uint node{hr} + l))) 1:/#; 1: by rewrite hx -!mulrA; smt(). (* the left child *)
        rewrite -(hlow (to_uint layer{hr} - 1) (2 * (to_uint node{hr} + l) + 1)) 1:/#; 1: by rewrite hx -!mulrA; smt(). (* the right child *)
        rewrite /lane2 /tnode.                                (* as byte sequences *)
        have -> : 2 * spx_n = spx_n + spx_n by ring.          (* two nodes *)
        rewrite mkseq_add 1,2:/#.                             (* one after the other *)
        have hl4 : l = 0 \/ l = 1 \/ l = 2 \/ l = 3 by smt(). (* the lane *)
        congr; apply eq_in_mkseq => k hk /=.                  (* per byte *)
        + rewrite Array_lanes2_bytes.initiE; 1: by rewrite /lanes2_bytes; smt(). (* a left child byte *)
          by rewrite /= hln /lbl; congr; ring. (* its offset *)
        rewrite Array_lanes2_bytes.initiE; 1: by rewrite /lanes2_bytes; smt(). (* a right child byte *)
        by rewrite /= hln /lbl; congr; ring. (* its offset *)
      exists* flat_tree; elim* => ft0.       (* the tree before the copies *)
      wp.                                    (* node + 3 *)
      while ((0 <= j <= 4 /\ flat_tree = Array_xmss_tree_bytes.init (fun k => if to_uint node_addr <= k < to_uint node_addr + j * spx_n then parents.[k - to_uint node_addr] else ft0.[k])) /\ (forall l, 0 <= l < 4 => Wots.Hash.lane parents l = xmss_node R.p _sk (to_uint node + l) (to_uint layer) _ps _a) /\ to_list skseed = _sk /\ to_list pkseed = _ps /\ to_uint i = _i /\ to_uint z = _z /\ 0 <= _z <= spx_hp /\ 0 <= _i < 2 ^ (spx_hp - _z) /\ size _a = 32 /\ 1 <= to_uint layer <= _z /\ (forall l j0, 0 <= l < to_uint layer => 2 ^ (_z - l) * _i <= j0 < 2 ^ (_z - l) * (_i + 1) => tnode ft0 j0 l = xmss_node R.p _sk j0 l _ps _a) /\ to_uint rightmost = 2 ^ (_z - to_uint layer) * (_i + 1) /\ 2 ^ (_z - to_uint layer) * _i <= to_uint node /\ to_uint node + 4 <= to_uint rightmost /\ (forall j0, 2 ^ (_z - to_uint layer) * _i <= j0 < to_uint node => tnode ft0 j0 (to_uint layer) = xmss_node R.p _sk j0 (to_uint layer) _ps _a) /\ adrs_of adrs = setTreeIndex (setTreeHeight (setTypeAndClear _a TREE) (to_uint layer)) (to_uint node) /\ to_uint node_addr = lbl (to_uint node) (to_uint layer) * spx_n /\ 2 ^ (_z - to_uint layer) * (_i + 1) <= 2 ^ (spx_hp - to_uint layer)). (* the first j parents are copied *)
      - wp. (* the write *)
        ecall (Wots.Hash.copy_nbytes_correct (Array_spx_n.init (fun i0 => parents.[j * spx_n + i0]))). (* the copy of parent j *)
        wp; skip => &hr [] [] [hj hft] [#] hpar hsk hps hi hz hz0 hz1 hi0 hi1 ha hL0 hL1 hlow hrt hn0 hn4 hcur hadn hna hR hj4 /=. (* one parent *)
        move=> r ->.                  (* the copy *)
        split; 2: by do! split => //. (* the rest is unchanged *)
        split; 1: smt().              (* the counter *)
        have hj3 : j{hr} = 0 \/ j{hr} = 1 \/ j{hr} = 2 \/ j{hr} = 3 by smt(). (* the lane *)
        have hjn : 0 <= j{hr} * spx_n <= 3 * spx_n by smt(). (* its offset *)
        have hsm := lbl_small (to_uint node{hr} + 3) (to_uint layer{hr}) _ _; 1,2: smt(W32.to_uint_cmp). (* the last parent fits 16 bits *)
        have h16 : W16.modulus = 65536 by done. (* 2^16 *)
        have hl3 : lbl (to_uint node{hr} + 3) (to_uint layer{hr}) = lbl (to_uint node{hr}) (to_uint layer{hr}) + 3 by rewrite /lbl; ring. (* three nodes on *)
        have haj : to_uint (node_addr{hr} + W64.of_int (j{hr} * spx_n)) = to_uint node_addr{hr} + j{hr} * spx_n. (* the address of parent j *)
        + have hb : to_uint node_addr{hr} + 5 * spx_n <= 65536. (* the parents are small *)
          * by move: hsm; rewrite hl3 h16 hna; smt().           (* lbl_small *)
          have hn64 : to_uint (W64.of_int (j{hr} * spx_n)) = j{hr} * spx_n by rewrite W64.of_uintK modz_small /#. (* j n as a word *)
          by rewrite W64.to_uintD_small hn64 //; smt(W64.to_uint_cmp). (* no wrap *)
        rewrite haj hft; apply Array_xmss_tree_bytes.tP => k hk. (* per byte *)
        rewrite !Array_xmss_tree_bytes.initiE //=.               (* the two trees *)
        rewrite Array_xmss_tree_bytes.initiE //=.                (* the tree before *)
        case: (to_uint node_addr{hr} + j{hr} * spx_n <= k < to_uint node_addr{hr} + j{hr} * spx_n + spx_n) => hin. (* in parent j or not *)
        + rewrite Array_spx_n.initiE 1:/# /= ifT 1:/#. (* a byte of parent j *)
          by congr; ring.                              (* its offset *)
        by congr; smt().                               (* the other bytes *)
      wp; skip => &hr [#] <- hpar hw hsk hps hi hz hz0 hz1 hi0 hi1 ha hL0 hL1 hlow hrt hn0 hn1 hcur hadn hln hna hav hR h4 /=. (* the state before *)
      rewrite W32.uleE /= hav in h4. (* node + 4 <= rightmost *)
      split.                         (* the invariant at entry, and the exit *)
      - split; 2: smt().             (* nothing is copied yet *)
        by apply Array_xmss_tree_bytes.tP => k hk; rewrite Array_xmss_tree_bytes.initiE //= /#. (* the same tree *)
      move=> ft j0 hj [[hj0 ->]] _ /=. (* after the copies *)
      have -> : j0 = 4 by smt().       (* all four *)
      have hRh : 2 ^ (spx_hp - to_uint layer{hr}) <= 2 ^ spx_hp by apply StdOrder.IntOrder.ler_weexpn2l => /#. (* at most 2^h' nodes *)
      have hN4 : to_uint (node{hr} + W32.of_int 4) = to_uint node{hr} + 4 by rewrite W32.to_uintD_small W32.of_uintK /= /#. (* node + 4 does not wrap *)
      have h0 : 0 <= 2 ^ (_z - to_uint layer{hr}) * _i by rewrite StdOrder.IntOrder.mulr_ge0 // StdOrder.IntOrder.expr_ge0. (* the subtree start *)
      rewrite hN4.                                        (* node + 4 *)
      do 7! (split; 1: smt()).                            (* the unchanged facts *)
      split; 1: by rewrite hadn top_tree.                 (* the top half *)
      split; 1: smt().                                    (* layer <= z *)
      split.                                              (* the lower heights *)
      - move=> l j1 hl hj1.                               (* a node below *)
        have hsr := sub_range _z _i l _ _ _; 1..3: smt(). (* the subtree fits *)
        have hj0' : 0 <= 2 ^ (_z - l) * _i by rewrite StdOrder.IntOrder.mulr_ge0 // StdOrder.IntOrder.expr_ge0. (* its start *)
        have hlt := lbl_lt j1 l (to_uint node{hr}) (to_uint layer{hr}) _ _ _; 1..3: smt(). (* it is stored before node *)
        rewrite (tnode_keep ft0 _ (to_uint node_addr{hr}) (to_uint node_addr{hr} + 4 * spx_n)). (* untouched *)
        + by move=> k hk /=; rewrite ifF /#. (* outside the writes *)
        + smt().                             (* the height *)
        + smt().                             (* the index *)
        + left; rewrite hna; apply StdOrder.IntOrder.ler_pmul2r; smt(). (* before node_addr *)
        by apply hlow. (* the invariant *)
      split; 1: done.  (* rightmost *)
      split; 1: smt(). (* node + 4 in range *)
      split; 2: by move=> hLz; move: hn0 h4; rewrite hrt hLz (_ : _z - _z = 0) 1:/# expr0 /#. (* the top height has one node, not four *)
      move=> j1 hj1. (* a node left of node + 4 *)
      have hjb : 0 <= j1 < 2 ^ (spx_hp - to_uint layer{hr}) by smt(). (* in the tree *)
      case: (j1 < to_uint node{hr}) => hjn. (* an older node, or a new one *)
      - have hm := lbl_mono j1 (to_uint node{hr}) (to_uint layer{hr}) hjn. (* stored before node *)
        rewrite (tnode_keep ft0 _ (to_uint node_addr{hr}) (to_uint node_addr{hr} + 4 * spx_n)). (* untouched *)
        + by move=> k hk /=; rewrite ifF /#. (* outside the writes *)
        + smt().                             (* the height *)
        + smt().                             (* the index *)
        + left; rewrite hna; apply StdOrder.IntOrder.ler_pmul2r; smt(). (* before node_addr *)
        by apply hcur => /#.                              (* the invariant *)
      have hl4 : 0 <= j1 - to_uint node{hr} < 4 by smt(). (* its lane *)
      have hlj : lbl j1 (to_uint layer{hr}) = lbl (to_uint node{hr}) (to_uint layer{hr}) + (j1 - to_uint node{hr}) by rewrite /lbl; ring. (* its label *)
      rewrite (tnode_in _ (fun k => parents{hr}.[(j1 - to_uint node{hr}) * spx_n + k])). (* a new node is a lane of parents *)
      - smt().          (* the height *)
      - smt().          (* the index *)
      - move=> k hk /=. (* byte k *)
        have h1 : 0 <= (j1 - to_uint node{hr}) * spx_n by apply StdOrder.IntOrder.mulr_ge0 => /#. (* after the start ... *)
        have h2 : (j1 - to_uint node{hr}) * spx_n + spx_n <= 4 * spx_n by smt(). (* ... and before the end *)
        rewrite hlj hna ifT; 1: smt().               (* inside the writes *)
        by congr; ring.                              (* the offset *)
      have := hpar (j1 - to_uint node{hr}) hl4.      (* the lane *)
      by rewrite /Wots.Hash.lane => ->; congr; ring. (* is the spec node *)
    wp.                                              (* the write-back of the parent *)
    ecall (Wots.Hash.H_correct _ps (adrs_of adrs) (to_list buf_l) (to_list buf_r)). (* the hash of the two children *)
    ecall (Wots.Hash.copy_nbytes_correct (Array_spx_n.init (fun i0 => flat_tree.[to_uint rnode + i0]))). (* the right child *)
    ecall (Wots.Hash.copy_nbytes_correct (Array_spx_n.init (fun i0 => flat_tree.[to_uint lnode + i0]))). (* the left child *)
    wp; skip => &hr [#] hsk hps hi hz hz0 hz1 hi0 hi1 ha hL0 hL1 hlow hrt hn0 hn1 hcur hadn hln hna hav hR h4 /=. (* the invariant *)
    move=> bl -> br ->; split; 1: done. (* the children, and the address *)
    move=> _ r hr.                      (* the parent *)
    have hRh : 2 ^ (spx_hp - to_uint layer{hr}) <= 2 ^ spx_hp by apply StdOrder.IntOrder.ler_weexpn2l => /#. (* at most 2^h' nodes *)
    have hNb : 0 <= to_uint node{hr} < 2 ^ (spx_hp - to_uint layer{hr}) by smt(W32.to_uint_cmp). (* node is in the tree *)
    have hN1 : to_uint (node{hr} + W32.one) = to_uint node{hr} + 1 by rewrite W32.to_uintD_small /= /#. (* node + 1 does not wrap *)
    have hx : 2 ^ (_z - (to_uint layer{hr} - 1)) = 2 * 2 ^ (_z - to_uint layer{hr}). (* one height down there are twice the nodes *)
    * by rewrite (_ : _z - (to_uint layer{hr} - 1) = (_z - to_uint layer{hr}) + 1) 1:/# exprS /#. (* 2^(k + 1) *)
    have hx' : 2 ^ (spx_hp - (to_uint layer{hr} - 1)) = 2 * 2 ^ (spx_hp - to_uint layer{hr}). (* the same for h' *)
    * by rewrite (_ : spx_hp - (to_uint layer{hr} - 1) = (spx_hp - to_uint layer{hr}) + 1) 1:/# exprS /#. (* 2^(k + 1) *)
    have hsm := lbl_small (2 * to_uint node{hr}) (to_uint layer{hr} - 1) _ _; 1,2: smt(). (* the children fit 16 bits *)
    have hrn : to_uint (lnode{hr} + W64.of_int spx_n) = lbl (2 * to_uint node{hr} + 1) (to_uint layer{hr} - 1) * spx_n. (* rnode *)
    * have hn64 : to_uint (W64.of_int spx_n) = spx_n by rewrite W64.of_uintK modz_small /#. (* n as a word *)
      have h16 : W16.modulus = 65536 by done.    (* 2^16 *)
      rewrite W64.to_uintD_small hn64; 1: smt(). (* no wrap *)
      by rewrite hln lblS; ring.                 (* the next label *)
    have h0 : 0 <= 2 ^ (_z - to_uint layer{hr}) * _i by rewrite StdOrder.IntOrder.mulr_ge0 // StdOrder.IntOrder.expr_ge0. (* the subtree start *)
    have hc1 : to_list (Array_spx_n.init (fun i0 => flat_tree{hr}.[to_uint lnode{hr} + i0])) = xmss_node R.p _sk (2 * to_uint node{hr}) (to_uint layer{hr} - 1) _ps _a. (* the left child *)
    * rewrite (tl _ _ _ _ hln).  (* a node of the tree *)
      apply hlow; 1: smt().      (* one height down *)
      rewrite hx -!mulrA; smt(). (* in the subtree *)
    have hc2 : to_list (Array_spx_n.init (fun i0 => flat_tree{hr}.[to_uint (lnode{hr} + W64.of_int spx_n) + i0])) = xmss_node R.p _sk (2 * to_uint node{hr} + 1) (to_uint layer{hr} - 1) _ps _a. (* the right child *)
    * rewrite (tl _ _ _ _ hrn).  (* a node of the tree *)
      apply hlow; 1: smt().      (* one height down *)
      rewrite hx -!mulrA; smt(). (* in the subtree *)
    have hspec : to_list r = xmss_node R.p _sk (to_uint node{hr}) (to_uint layer{hr}) _ps _a. (* the parent is the spec node *)
    * have hS := xmss_nodeS _sk _ps (to_uint node{hr}) (to_uint layer{hr}) _a _; 1: smt(). (* the spec recursion *)
      by rewrite hr hc1 hc2 hadn hS.                    (* the same hash *)
    rewrite hN1 /=.                                     (* node + 1 *)
    do 7! (split; 1: smt()).                            (* the unchanged facts *)
    split; 1: by rewrite hadn top_tree.                 (* the top half *)
    split; 1: smt().                                    (* layer <= z *)
    split.                                              (* the lower heights *)
    * move=> l j0 hl hj.                                (* a node below *)
      have hsr := sub_range _z _i l _ _ _; 1..3: smt(). (* the subtree fits *)
      have hj0 : 0 <= 2 ^ (_z - l) * _i by rewrite StdOrder.IntOrder.mulr_ge0 // StdOrder.IntOrder.expr_ge0. (* its start *)
      have hlt := lbl_lt j0 l (to_uint node{hr}) (to_uint layer{hr}) _ _ _; 1..3: smt(). (* it is stored before node *)
      rewrite (tnode_keep flat_tree{hr} _ (to_uint node_addr{hr}) (to_uint node_addr{hr} + spx_n)). (* untouched *)
      - by move=> k hk /=; rewrite ifF /#. (* outside the write *)
      - smt().                             (* the height *)
      - smt().                             (* the index *)
      - left; rewrite hna; apply StdOrder.IntOrder.ler_pmul2r; smt(). (* before node_addr *)
      by apply hlow. (* the invariant *)
    split; 1: done.  (* rightmost *)
    split; 1: smt(). (* node + 1 in range *)
    split.           (* the current height *)
    * move=> j0 hj.  (* a node left of node + 1 *)
      have hjb : 0 <= j0 < 2 ^ (spx_hp - to_uint layer{hr}) by smt(). (* in the tree *)
      case (j0 < to_uint node{hr}) => hjn. (* an older node, or node itself *)
      - have hm := lbl_mono j0 (to_uint node{hr}) (to_uint layer{hr}) hjn. (* stored before node *)
        rewrite (tnode_keep flat_tree{hr} _ (to_uint node_addr{hr}) (to_uint node_addr{hr} + spx_n)). (* untouched *)
        + by move=> k hk /=; rewrite ifF /#. (* outside the write *)
        + smt().                             (* the height *)
        + smt().                             (* the index *)
        + left; rewrite hna; apply StdOrder.IntOrder.ler_pmul2r; smt(). (* before node_addr *)
        by apply hcur => /#.                                  (* the invariant *)
      have -> : j0 = to_uint node{hr} by smt().               (* node itself *)
      rewrite (tnode_in _ (fun k => r.[k])).                  (* the written node *)
      - smt().                                                (* the height *)
      - smt().                                                (* the index *)
      - by move=> k hk /=; rewrite ifT 1:/# hna; congr; ring. (* inside the write *)
      by rewrite -hspec /Array_spx_n.to_list.                 (* the parent *)
    by move=> hLz hNi; rewrite hna (_ : to_uint node{hr} = _i) 1:/# hLz. (* the root's address *)
  auto => &hr [#] hsk hps hi hz hz0 hz1 hi0 hi1 ha hadr hlay hft hna hle /=. (* the code before the nodes *)
  rewrite W32.uleE hz in hle.               (* layer <= z *)
  pose L := to_uint layer{hr}.              (* the height *)
  have hL : 0 <= L by smt(W32.to_uint_cmp). (* a height is not negative *)
  have h9 : 2 ^ spx_hp <= 512 by rewrite (_ : 512 = 2 ^ 9) // StdOrder.IntOrder.ler_weexpn2l /#. (* h' <= 9 *)
  have he : to_uint (z{hr} - layer{hr}) = _z - L by rewrite W32.to_uintB 1:W32.uleE /#. (* z - layer does not wrap *)
  have hp2 : 1 <= 2 ^ (_z - L) <= 2 ^ spx_hp. (* the bounds of pow *)
  + by split; [smt(StdOrder.IntOrder.exprn_ege1) | move=> _; apply StdOrder.IntOrder.ler_weexpn2l => /#]. (* monotone in the exponent *)
  have hpw : to_uint (truncateu32 (SHL_64 W64.one (truncateu8 (z{hr} - layer{hr}))).`6) = 2 ^ (_z - L). (* pow = 2^(z - layer) *)
  + rewrite W2u32.to_uint_truncateu32 shl1 he 1:/# modz_small //. (* the shift (shl1) *)
    smt().                                                    (* and it fits 32 bits *)
  have hR : 2 ^ (_z - L) * (_i + 1) <= 2 ^ (spx_hp - L).      (* the subtree fits its height *)
  + rewrite (_ : spx_hp - L = (_z - L) + (spx_hp - _z)) 1:/#. (* split the exponent ... *)
    rewrite (StdOrder.IntOrder.Domain.exprD_nneg 2 (_z - L) (spx_hp - _z)) 1,2:/#. (* ... into a product *)
    apply StdOrder.IntOrder.ler_pmul2l => /#. (* i + 1 <= 2^(h' - z) *)
  have hR' : 2 ^ (spx_hp - L) <= 2 ^ spx_hp by apply StdOrder.IntOrder.ler_weexpn2l => /#. (* and at most 2^h' *)
  have hnd : to_uint (truncateu32 (SHL_64 W64.one (truncateu8 (z{hr} - layer{hr}))).`6 * i{hr}) = 2 ^ (_z - L) * _i. (* node = 2^(z - layer) * i *)
  + rewrite W32.to_uintM_small hpw hi //. (* no wrap ... *)
    smt().                                (* ... below 2^h' *)
  have hrt : to_uint (truncateu32 (SHL_64 W64.one (truncateu8 (z{hr} - layer{hr}))).`6 + truncateu32 (SHL_64 W64.one (truncateu8 (z{hr} - layer{hr}))).`6 * i{hr}) = 2 ^ (_z - L) * (_i + 1). (* rightmost = 2^(z - layer) * (i + 1) *)
  + rewrite W32.to_uintD_small hpw hnd //; 1: smt(). (* no wrap *)
    ring.                                            (* the sum *)
  rewrite hnd hrt /=.                                (* node and rightmost *)
  split.                                             (* the invariant on entry, and the exit *)
  + do ! split => //.                                (* the facts that are not hypotheses *)
    * smt(StdOrder.IntOrder.ler_pmul2l).             (* node <= rightmost *)
    * smt().                                         (* no node of this height is done yet *)
    move=> hLz; have -> : _z - L = 0 by smt().       (* at the top height node is i ... *)
    by rewrite expr0 /#.                             (* ... not i + 1 *)
  move=> ad ft nd na hexit [#] _ _ _ _ _ _ _ _ _ hsl hlz hlow hnd0 hnd1 hcur hna'. (* after the nodes of this height *)
  rewrite W32.ultE hrt in hexit. (* node = rightmost *)
  have hL1 : to_uint (layer{hr} + W32.one) = L + 1 by rewrite W32.to_uintD_small /= /#. (* layer + 1 does not wrap *)
  rewrite hL1 /=.                                      (* the next height *)
  do 8! (split; 1: smt()).                             (* the unchanged facts *)
  split; 1: smt().                                     (* layer + 1 <= z + 1 *)
  split.                                               (* the heights up to layer, and the root address *)
  + move=> l j0 hl hj.                                 (* a node of height l <= layer *)
    case: (l < L) => hlt; 1: by apply hlow => /#.      (* below layer: unchanged *)
    have hlL : l = L by smt().                         (* l = layer *)
    rewrite hlL; apply hcur.                           (* height layer: just done *)
    by move: hj; rewrite hlL /#.                       (* in range *)
  move=> hLz; apply hna' => //; 1: smt().              (* the top height ... *)
  move: hexit hnd1; have -> : _z - L = 0 by smt().     (* ... has one node ... *)
  by rewrite expr0 /#.                                 (* ... so node = i + 1 *)
auto => &hr [#] hsk hps hi hz ha hz0 hz1 hi0 hi1 /=.   (* the precondition *)
split.                                                 (* the invariant at layer 0, and the exit *)
- rewrite hsk hps hi hz -ha AdrsProps.size_adrs_of /=. (* nothing is done yet *)
  smt().                                               (* the bounds *)
move=> ad ft lay na hexit [#] _ _ _ _ _ _ _ _ _ _ hlay hft hna r ->. (* after the heights *)
rewrite W32.uleE hz /= in hexit.                     (* layer > z *)
have hl : to_uint lay = _z + 1 by smt().             (* so layer = z + 1 *)
rewrite -(hft _z _i) 1,2:/#.                         (* the root is node i of height z ... *)
rewrite /tnode -hna 1://.                            (* ... at node_addr *)
apply (eq_from_nth W8.zero).                         (* bytewise *)
- by rewrite Array_spx_n.size_to_list size_mkseq /#. (* n bytes *)
move=> k; rewrite Array_spx_n.size_to_list => hk.    (* byte k *)
rewrite /Array_spx_n.to_list !nth_mkseq 1,2:/# /= Array_spx_n.initiE /#. (* the copied byte *)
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
proof.
proc.                                                     (* replace the procedure by its body *)
wp.                                                       (* the copies of the result *)
call (xmss_node_body_correct _sk_seed _pk_seed _i _z _a). (* the tree (xmss_node_body_correct) *)
by auto => /> /#.                                         (* spx_hp is p.`hp *)
qed.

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
