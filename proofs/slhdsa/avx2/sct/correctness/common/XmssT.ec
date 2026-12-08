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
from JazzEC require import Keccak1600_Jazz.
from Keccak require import Keccak1600_fixedsizes_avx2.
from Keccak require Keccakf1600 Keccak1600_ref Keccakf1600_avx2x4.
require BaseShakeT BaseSha2sT BaseSha2lT WotsT.
require import HashProps.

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
import Keccak1600_avx2 Keccak1600_Spec.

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

(* The SHAKE input of lane l of thash_x4_2n: PK.seed || ADRS_l || M_l. *)
op x42_in (ps : bytes) (a w67 : W32.t Array8.t) (x : W8.t Array_lanes2_bytes.t) (l : int) : bytes =
  ps ++ adrs_of (Wots.Hash.lane_adrs a w67 l) ++ lane2 x l.

(* The input has 3 n + 32 bytes ... *)
lemma size_x42_in ps a w67 x l : size ps = spx_n => size (x42_in ps a w67 x l) = 3 * spx_n + 32.
proof.
move=> hps. (* PK.seed has n bytes *)
rewrite /x42_in !size_cat hps AdrsProps.size_adrs_of /lane2 size_mkseq. (* n + 32 + 2 n *)
smt(Wots.Hash.spx_n_bounds). (* n is positive *)
qed.

(* ... and byte j is a byte of PK.seed, of ADRS_l or of M_l. *)
lemma nth_x42_in ps a w67 x l j :
  size ps = spx_n => 0 <= l < 4 => 0 <= j < 3 * spx_n + 32 =>
  nth W8.zero (x42_in ps a w67 x l) j
  = if j < spx_n then nth W8.zero ps j
    else if j < spx_n + 32 then (Wots.Hash.lane_adrs a w67 l).[(j - spx_n) %/ 4] \bits8 (3 - (j - spx_n) %% 4)
    else x.[l * (2 * spx_n) + (j - spx_n - 32)].
proof.
move=> hps hl hj.                                            (* PK.seed has n bytes; a lane; a byte *)
rewrite /x42_in nth_cat size_cat hps AdrsProps.size_adrs_of. (* in PK.seed || ADRS_l or in M_l? *)
case: (j < spx_n + 32) => hj1.                               (* in PK.seed || ADRS_l ... *)
- rewrite nth_cat hps.                                       (* ... in PK.seed or in ADRS_l? *)
  case: (j < spx_n) => hj2 //.                               (* PK.seed: as it is *)
  by rewrite AdrsProps.nth_adrs_of 1:/#.                     (* ADRS_l: big-endian words *)
rewrite /lane2 nth_mkseq 1:/#.                               (* M_l: byte j - n - 32 of lane l *)
rewrite (_ : !(j < spx_n)) 1:/# /=.                          (* not in PK.seed *)
by congr; ring.                                              (* the same index *)
qed.

(* The words of the state the code builds, lane by lane, against the words
   of the absorb. Words 0 .. n/8 - 1: PK.seed, broadcast ... *)
lemma x42_pkseed (pk : W8.t Array_spx_n.t) a w67 x i l :
  0 <= i < spx_n %/ 8 => 0 <= l < 4 =>
  VPBROADCAST_4u64 (WArray_spx_n.get64_direct (WArray_spx_n.init8 (fun j => pk.[j])) (8 * i)) \bits64 l
  = (ABSORB1600 (W8.of_int 31) 136 (x42_in (to_list pk) a w67 x l)).[i].
proof.
move=> hi hl.                     (* a PK.seed word; a lane *)
have hn := Wots.Hash.spx_n_cases. (* n is 16, 24 or 32 *)
have hps : size (to_list pk) = spx_n by rewrite Array_spx_n.size_to_list. (* PK.seed has n bytes *)
rewrite Keccak1600_avx2x4.VPBROADCAST_4u64_bits64 1://.          (* every lane holds the loaded word *)
apply eq_sym.                                                    (* the absorb word ... *)
apply absorb_word.                                               (* ... bytewise *)
- by rewrite size_x42_in //; smt().                              (* the input is short *)
- smt().                                                         (* a state word *)
move=> b hb.                                                     (* byte b *)
rewrite size_x42_in // (_ : 8 * i + b < 3 * spx_n + 32) 1:/# /=. (* an input byte *)
rewrite nth_x42_in // 1:/# (_ : 8 * i + b < spx_n) 1:/# /=.      (* of PK.seed *)
rewrite Wots.Hash.nth_spx_n 1:/#.                                (* byte 8 i + b of pk *)
rewrite /get64_direct W8u8.pack8bE 1:// W8u8.Pack.initiE 1:// /=. (* byte b of the load *)
by rewrite WArray_spx_n.initiE 1:/#. (* is byte 8 i + b of pk *)
qed.

(* ... words n/8 .. n/8 + 2: ADRS words 0 .. 5, byte-swapped and broadcast ... *)
lemma x42_adrs ps (a w67 : W32.t Array8.t) x j l :
  size ps = spx_n => 0 <= j < 3 => 0 <= l < 4 =>
  VPBROADCAST_4u64 (VPSHUFB_256 (WArray32.get256_direct (WArray32.init32 (fun i => a.[i])) 0)
    (W256.of_int 5450820224535587589046646557282624883716316803370763927244989279700374323715) \bits64 j) \bits64 l
  = (ABSORB1600 (W8.of_int 31) 136 (x42_in ps a w67 x l)).[spx_n %/ 8 + j].
proof.
move=> hps hj hl.                                       (* PK.seed has n bytes; an ADRS qword; a lane *)
have hn := Wots.Hash.spx_n_cases.                       (* n is 16, 24 or 32 *)
rewrite Keccak1600_avx2x4.VPBROADCAST_4u64_bits64 1://. (* every lane holds qword j *)
apply eq_sym.                                           (* the absorb word ... *)
apply absorb_word.                                      (* ... bytewise *)
- by rewrite size_x42_in //; smt().                     (* the input is short *)
- smt().                                                (* a state word *)
move=> b hb.                                            (* byte b *)
rewrite size_x42_in // (_ : 8 * (spx_n %/ 8 + j) + b < 3 * spx_n + 32) 1:/# /=. (* an input byte *)
rewrite nth_x42_in // 1:/# (_ : !(8 * (spx_n %/ 8 + j) + b < spx_n)) 1:/#
        (_ : 8 * (spx_n %/ 8 + j) + b < spx_n + 32) 1:/# /=. (* of ADRS_l *)
rewrite bits64_bits8_256 1,2:/# vpshufb_bswap32_bits8 1:/# AdrsProps.get256_adrs_bits8 1:/#. (* the swapped byte of the load *)
have -> : (8 * (spx_n %/ 8 + j) + b - spx_n) = 8 * j + b by smt(). (* ADRS byte 8 j + b *)
rewrite /Wots.Hash.lane_adrs !Array8.get_setE 1,2:/# (_ : (8 * j + b) %/ 4 <> 7) 1:/#
        (_ : (8 * j + b) %/ 4 <> 6) 1:/# /=. (* words 0 .. 5 are those of ADRS *)
by congr; smt().                             (* the same byte *)
qed.

(* ... word n/8 + 3: ADRS words 6 and 7 of lane l, from w67 ... *)
lemma x42_w67 ps (a w67 : W32.t Array8.t) x l :
  size ps = spx_n => 0 <= l < 4 =>
  VPSHUFB_256 (WArray32.get256_direct (WArray32.init32 (fun i => w67.[i])) 0)
    (W256.of_int 5450820224535587589046646557282624883716316803370763927244989279700374323715) \bits64 l
  = (ABSORB1600 (W8.of_int 31) 136 (x42_in ps a w67 x l)).[spx_n %/ 8 + 3].
proof.
move=> hps hl.                      (* PK.seed has n bytes; a lane *)
have hn := Wots.Hash.spx_n_cases.   (* n is 16, 24 or 32 *)
apply eq_sym.                       (* the absorb word ... *)
apply absorb_word.                  (* ... bytewise *)
- by rewrite size_x42_in //; smt(). (* the input is short *)
- smt().                            (* a state word *)
move=> b hb.                        (* byte b *)
rewrite size_x42_in // (_ : 8 * (spx_n %/ 8 + 3) + b < 3 * spx_n + 32) 1:/# /=. (* an input byte *)
rewrite nth_x42_in // 1:/# (_ : !(8 * (spx_n %/ 8 + 3) + b < spx_n)) 1:/#
        (_ : 8 * (spx_n %/ 8 + 3) + b < spx_n + 32) 1:/# /=. (* of ADRS_l *)
rewrite bits64_bits8_256 1,2:/# vpshufb_bswap32_bits8 1:/# AdrsProps.get256_adrs_bits8 1:/#. (* the swapped byte of the load *)
have -> : (8 * (spx_n %/ 8 + 3) + b - spx_n) = 24 + b by smt(). (* ADRS byte 24 + b *)
rewrite /Wots.Hash.lane_adrs !Array8.get_setE 1,2:/#.           (* words 6 and 7 of ADRS_l *)
case: (b < 4) => hb4.                                           (* word 6 or word 7 *)
- rewrite (_ : (24 + b) %/ 4 = 6) 1:/# /=.                      (* word 6: w67.[2 l] *)
  by congr; smt().                                              (* the same byte *)
rewrite (_ : (24 + b) %/ 4 = 7) 1:/# /=.                        (* word 7: w67.[2 l + 1] *)
by congr; smt().                                                (* the same byte *)
qed.

(* ... words n/8 + 4 + k: word k of each lane's two nodes ... *)
lemma x42_msg ps (a w67 : W32.t Array8.t) (x : W8.t Array_lanes2_bytes.t) k l :
  size ps = spx_n => 0 <= k < 2 * spx_n %/ 8 => 0 <= l < 4 =>
  WArray_lanes2_bytes.get64_direct (WArray_lanes2_bytes.init8 (fun i => x.[i])) (l * (2 * spx_n) + 8 * k)
  = (ABSORB1600 (W8.of_int 31) 136 (x42_in ps a w67 x l)).[spx_n %/ 8 + 4 + k].
proof.
move=> hps hk hl.                   (* PK.seed has n bytes; a message word; a lane *)
have hn := Wots.Hash.spx_n_cases.   (* n is 16, 24 or 32 *)
apply eq_sym.                       (* the absorb word ... *)
apply absorb_word.                  (* ... bytewise *)
- by rewrite size_x42_in //; smt(). (* the input is short *)
- smt().                            (* a state word *)
move=> b hb.                        (* byte b *)
rewrite size_x42_in // (_ : 8 * (spx_n %/ 8 + 4 + k) + b < 3 * spx_n + 32) 1:/# /=. (* an input byte *)
rewrite nth_x42_in // 1:/# (_ : !(8 * (spx_n %/ 8 + 4 + k) + b < spx_n)) 1:/#
        (_ : !(8 * (spx_n %/ 8 + 4 + k) + b < spx_n + 32)) 1:/# /=. (* of M_l *)
rewrite /get64_direct W8u8.pack8bE 1:// W8u8.Pack.initiE 1:// /=. (* byte b of the load *)
rewrite WArray_lanes2_bytes.initiE 1:/# /=. (* a byte of x *)
by congr; smt().                            (* the same byte *)
qed.

(* THASH_X4_PAD_9F: the trail byte 0x1F in byte 0 and the rate bit 0x80 in
   byte 7 of each lane, for an input that ends at word 16. *)
lemma pad9F_bits8 (i : int) : 0 <= i < 32 =>
  W256.of_int (-57896044618658097514056787839663509855088730943769228312827222930916928126945) \bits8 i
  = if i %% 8 = 0 then W8.of_int 31 else if i %% 8 = 7 then W8.of_int 128 else W8.zero.
proof.
move=> hi.                                (* i is a byte of the word *)
have : i \in iota_ 0 32 by smt(mem_iota). (* one of the 32 bytes *)
move: i hi => i _.                        (* forget the bounds *)
move: i.                                  (* for all i in the list *)
apply/List.allP.                          (* check every listed i *)
rewrite -iotaredE /=.                     (* the 32 values of i *)
by circuit.                               (* bit by bit *)
qed.

(* ... word (3 n + 32)/8: THASH_X4_PAD_1F, the trail byte right after the
   input, when that is not word 16 ... *)
lemma x42_pad1F ps (a w67 : W32.t Array8.t) x l :
  size ps = spx_n => 0 <= l < 4 => (spx_n + 32 + 2 * spx_n) %/ 8 <> 16 =>
  W256.of_int 194590153796987103689458225493986751267109480675054880555039 \bits64 l
  = (ABSORB1600 (W8.of_int 31) 136 (x42_in ps a w67 x l)).[(spx_n + 32 + 2 * spx_n) %/ 8].
proof.
move=> hps hl h16.                                               (* PK.seed has n bytes; a lane; not word 16 *)
have hn := Wots.Hash.spx_n_cases.                                (* n is 16, 24 or 32 *)
apply eq_sym.                                                    (* the absorb word ... *)
apply absorb_word.                                               (* ... bytewise *)
- by rewrite size_x42_in //; smt().                              (* the input is short *)
- smt().                                                         (* a state word *)
move=> b hb.                                                     (* byte b *)
rewrite size_x42_in // bits64_bits8_256 1,2:// pad1F_bits8 1:/#. (* the byte of the constant *)
rewrite (_ : !(8 * ((spx_n + 32 + 2 * spx_n) %/ 8) + b < 3 * spx_n + 32)) 1:/# /=. (* past the input *)
rewrite (_ : (8 * l + b) %% 8 = b) 1:/#. (* byte b of the lane *)
case: (b = 0) => [-> /=|hb0].            (* the trail byte or not *)
- smt().                                 (* 0x1F right after the input *)
rewrite (_ : 8 * ((spx_n + 32 + 2 * spx_n) %/ 8) + b <> 3 * spx_n + 32) 1:/# /=. (* not the trail byte *)
rewrite (_ : 8 * ((spx_n + 32 + 2 * spx_n) %/ 8) + b <> 135) 1:/# /=. (* nor the rate byte: zero *)
by []. (* both are zero *)
qed.

(* ... word 16: THASH_X4_PAD_80, the rate bit in byte 135, when the input
   ends before word 16 ... *)
lemma x42_pad80 ps (a w67 : W32.t Array8.t) x l :
  size ps = spx_n => 0 <= l < 4 => (spx_n + 32 + 2 * spx_n) %/ 8 <> 16 =>
  W256.of_int (-57896044618658097708646941636650613544546956437755979579936703605971808681984) \bits64 l
  = (ABSORB1600 (W8.of_int 31) 136 (x42_in ps a w67 x l)).[136 %/ 8 - 1].
proof.
move=> hps hl h16.                  (* PK.seed has n bytes; a lane; not word 16 *)
have hn := Wots.Hash.spx_n_cases.   (* n is 16, 24 or 32 *)
apply eq_sym.                       (* the absorb word ... *)
apply absorb_word.                  (* ... bytewise *)
- by rewrite size_x42_in //; smt(). (* the input is short *)
- smt().                            (* a state word *)
move=> b hb.                        (* byte b *)
rewrite size_x42_in // bits64_bits8_256 1,2:// pad80_bits8 1:/# /=. (* the byte of the constant *)
rewrite (_ : !(128 + b < 3 * spx_n + 32)) 1:/# (_ : 128 + b <> 3 * spx_n + 32) 1:/# /=. (* past the input and the trail byte *)
rewrite (_ : (8 * l + b) %% 8 = b) 1:/#. (* byte b of the lane *)
smt().                                   (* 0x80 in byte 135, else zero *)
qed.

(* ... or THASH_X4_PAD_9F, when the input ends at word 16 (n = 32) ... *)
lemma x42_pad9F ps (a w67 : W32.t Array8.t) x l :
  size ps = spx_n => 0 <= l < 4 => (spx_n + 32 + 2 * spx_n) %/ 8 = 16 =>
  W256.of_int (-57896044618658097514056787839663509855088730943769228312827222930916928126945) \bits64 l
  = (ABSORB1600 (W8.of_int 31) 136 (x42_in ps a w67 x l)).[(spx_n + 32 + 2 * spx_n) %/ 8].
proof.
move=> hps hl h16.                  (* PK.seed has n bytes; a lane; word 16 *)
have hn := Wots.Hash.spx_n_cases.   (* n is 16, 24 or 32 *)
have h32 : spx_n = 32 by smt().     (* so n = 32 *)
apply eq_sym.                       (* the absorb word ... *)
apply absorb_word.                  (* ... bytewise *)
- by rewrite size_x42_in //; smt(). (* the input is short *)
- smt().                            (* a state word *)
move=> b hb.                        (* byte b *)
rewrite size_x42_in // bits64_bits8_256 1,2:// pad9F_bits8 1:/# h16 h32 /=. (* the byte of the constant *)
rewrite (_ : !(128 + b < 128)) 1:/# /=.  (* past the input *)
rewrite (_ : (8 * l + b) %% 8 = b) 1:/#. (* byte b of the lane *)
smt().                                   (* 0x1F in byte 128, 0x80 in byte 135, else zero *)
qed.

(* ... and the other words are zero. *)
lemma x42_zero ps (a w67 : W32.t Array8.t) x i l :
  size ps = spx_n => (spx_n + 32 + 2 * spx_n) %/ 8 < i < 25 => i <> 16 => 0 <= l < 4 =>
  W64.zero = (ABSORB1600 (W8.of_int 31) 136 (x42_in ps a w67 x l)).[i].
proof.
move=> hps hi h16 hl.                 (* PK.seed has n bytes; a word past the trail byte, not 16; a lane *)
have hn := Wots.Hash.spx_n_cases.     (* n is 16, 24 or 32 *)
apply eq_sym.                         (* the absorb word ... *)
apply absorb_word.                    (* ... bytewise *)
- by rewrite size_x42_in //; smt().   (* the input is short *)
- smt().                              (* a state word *)
move=> b hb.                          (* byte b *)
rewrite size_x42_in // W8u8.get_zero. (* a zero byte *)
smt().                                (* past the input, neither trail nor rate byte *)
qed.

(* x42_ok st i: word i of st is, in each lane l, word i of the absorb of
   lane l's input. *)
op x42_ok (ps : bytes) (a w : W32.t Array8.t) (x : W8.t Array_lanes2_bytes.t) (st : W256.t Array25.t) (i : int) =
  forall l, 0 <= l < 4 => st.[i] \bits64 l = (ABSORB1600 (W8.of_int 31) 136 (x42_in ps a w x l)).[i].

(* Writing another word keeps it ... *)
lemma x42_ok_set ps a w x (st : W256.t Array25.t) i j v :
  i <> j => x42_ok ps a w x st i => x42_ok ps a w x st.[j <- v] i.
proof.
move=> hij hok l hl. (* another word; lane l *)
rewrite Array25.get_set_if (_ : !(0 <= j < 25 /\ i = j)) 1:/# /=. (* word i is unchanged *)
by rewrite hok. (* and was right *)
qed.

(* ... and writing the right word makes it. *)
lemma x42_ok_setE ps a w x (st : W256.t Array25.t) i v :
  0 <= i < 25 =>
  (forall l, 0 <= l < 4 => v \bits64 l = (ABSORB1600 (W8.of_int 31) 136 (x42_in ps a w x l)).[i]) =>
  x42_ok ps a w x st.[i <- v] i.
proof.
move=> hi hv l hl.                      (* a state word; lane l *)
by rewrite Array25.get_setE 1:// /= hv. (* the written word is right *)
qed.

(* The 4-way hash of four node pairs: the state is built word by word
   (PK.seed, ADRS, the 2 n message bytes, the padding), permuted once,
   and the first n bytes of each lane are copied out. *)
lemma thash_x4_2n_body_correct (_ps : bytes) (_a _w : W32.t Array8.t) (_x : W8.t Array_lanes2_bytes.t) :
  hoare [ M.thash_x4_2n____thash_x4 :
    to_list pkseed = _ps /\ adrs = _a /\ w67 = _w /\ in_0 = _x ==>
    forall l, 0 <= l < 4 => Wots.Hash.lane res l = H R.p _ps (adrs_of (Wots.Hash.lane_adrs _a _w l)) (lane2 _x l) ].
proof.
proc. (* replace the procedure by its body *)
seq 23 : (forall l, 0 <= l < 4 =>
           Keccak1600_avx2x4.st4x_get st l = ABSORB1600 (W8.of_int 31) 136 (x42_in _ps _a _w _x l)). (* lane l of the built state is the absorb of its input *)
- conseq (_ : _ ==> forall i, 0 <= i < 25 => x42_ok _ps _a _w _x st i). (* word by word *)
  + move=> &hr _ st' hst l hl.                          (* lane l *)
    apply Array25.tP => i hi.                           (* word i *)
    by rewrite Keccak1600_avx2x4.st4x_getiE 1,2:// hst. (* is right *)
  while (size _ps = spx_n /\ (spx_n + 32 + 2 * spx_n) %/ 8 + 1 <= k <= 25
         /\ v = W256.of_int 0
         /\ forall i, 0 <= i < k \/ i = 16 => x42_ok _ps _a _w _x st i). (* the zero words: words below k and 16 are right *)
  + wp.                                                   (* one word, written unless it is word 16 *)
    skip.                                                 (* nothing before it *)
    move=> &hr [#] hps hk0 hk1 hv hok hk.                 (* the invariant, k < 25 *)
    have hn := Wots.Hash.spx_n_cases.                     (* n is 16, 24 or 32 *)
    case: (k{hr} <> 136 %/ 8 - 1) => hk16 /=.             (* not word 16: written *)
    * rewrite hv /=.                                      (* with zero *)
      split; 1: smt().                                    (* the bounds ... *)
      split; 1: smt().                                    (* ... of k *)
      move=> i hi.                                        (* a word below k + 1 *)
      case: (i = k{hr}) => [->|hik].                      (* the new word ... *)
      - apply x42_ok_setE; 1: smt().                      (* ... is written ... *)
        move=> l hl.                                      (* ... in lane l ... *)
        rewrite -(x42_zero _ps _a _w _x k{hr} l) 1..4:/#. (* ... with the zero word of the absorb *)
        by rewrite zero256_bits64.                        (* zero *)
      by apply x42_ok_set; smt().                         (* an old word: kept *)
    rewrite hv /=.                                        (* word 16: skipped *)
    do 2! (split; 1: smt()).                              (* the bounds of k *)
    move=> i hi.                                          (* a word below k + 1 *)
    case: (i = k{hr}) => [->|hik].                        (* word 16 ... *)
    - smt().                                              (* ... was right *)
    by apply hok; smt().                                  (* an old word *)
  wp.                                                     (* the padding *)
  while (size _ps = spx_n /\ in_0 = _x /\ inc = 2 * spx_n %/ 8 /\ 0 <= k <= inc
         /\ forall i, 0 <= i < spx_n %/ 8 + 4 + k => x42_ok _ps _a _w _x st i). (* the message words: words below n/8 + 4 + k are right *)
  + auto.                                           (* one word *)
    move=> &hr [#] hps -> -> hk0 hk1 hok hk /=.     (* the invariant, k < 2 n/8 *)
    have hn := Wots.Hash.spx_n_cases.               (* n is 16, 24 or 32 *)
    split; 1: smt().                                (* the bounds ... *)
    split; 1: smt().                                (* ... of k *)
    move=> i hi.                                    (* a word below n/8 + 4 + k + 1 *)
    case: (i = spx_n %/ 8 + 4 + k{hr}) => [->|hik]. (* the new word ... *)
    * apply x42_ok_setE; 1: smt().                  (* ... is written ... *)
      move=> l hl.                                  (* ... in lane l ... *)
      have [h0 [h1 [h2 h3]]] := u256_insert4
        (WArray_lanes2_bytes.get64_direct (WArray_lanes2_bytes.init8 ("_.[_]" _x)) (0 * (2 * spx_n) + 8 * k{hr}))
        (WArray_lanes2_bytes.get64_direct (WArray_lanes2_bytes.init8 ("_.[_]" _x)) (1 * (2 * spx_n) + 8 * k{hr}))
        (WArray_lanes2_bytes.get64_direct (WArray_lanes2_bytes.init8 ("_.[_]" _x)) (2 * (2 * spx_n) + 8 * k{hr}))
        (WArray_lanes2_bytes.get64_direct (WArray_lanes2_bytes.init8 ("_.[_]" _x)) (3 * (2 * spx_n) + 8 * k{hr})). (* ... with word k of lane l's input *)
      have : l = 0 \/ l = 1 \/ l = 2 \/ l = 3 by smt(). (* lane by lane *)
      move=> [|[|[|]]] ->.                              (* one goal per lane *)
      - rewrite h0.                                     (* lane 0 *)
        by have := x42_msg _ps _a _w _x k{hr} 0 _ _ _; 1..3: smt(). (* word k of M_0 is the loaded word *)
      - rewrite h1. (* lane 1 *)
        by have := x42_msg _ps _a _w _x k{hr} 1 _ _ _; 1..3: smt(). (* word k of M_1 is the loaded word *)
      - rewrite h2. (* lane 2 *)
        by have := x42_msg _ps _a _w _x k{hr} 2 _ _ _; 1..3: smt(). (* word k of M_2 is the loaded word *)
      rewrite h3. (* lane 3 *)
      by have := x42_msg _ps _a _w _x k{hr} 3 _ _ _; 1..3: smt(). (* word k of M_3 is the loaded word *)
    by apply x42_ok_set; smt(). (* an old word: kept *)
  wp.                           (* the ADRS words *)
  while (to_list pkseed = _ps /\ adrs = _a /\ w67 = _w /\ in_0 = _x /\ inc = spx_n %/ 8 /\ 0 <= k <= inc
         /\ forall i, 0 <= i < k => x42_ok _ps _a _w _x st i). (* the PK.seed words: words below k are right *)
  + auto.                                                      (* one word *)
    move=> &hr [#] hps -> -> -> -> hk0 hk1 hok hk /=.          (* the invariant, k < n/8 *)
    have hn := Wots.Hash.spx_n_cases.                          (* n is 16, 24 or 32 *)
    split; 1: smt().                                           (* the bounds ... *)
    split; 1: smt().                                           (* ... of k *)
    move=> i hi.                                               (* a word below k + 1 *)
    case: (i = k{hr}) => [->|hik].                             (* the new word ... *)
    * apply x42_ok_setE; 1: smt().                             (* ... is written ... *)
      move=> l hl.                                             (* ... in lane l ... *)
      have := x42_pkseed pkseed{hr} _a _w _x k{hr} l _ _; 1,2: smt(). (* ... with word k of PK.seed *)
      by rewrite hps => <-.         (* the broadcast word *)
    by apply x42_ok_set; smt().     (* an old word: kept *)
  auto.                             (* the start, and the straight-line code between the loops *)
  move=> &hr [#] hps -> -> -> /=.   (* the inputs *)
  have hn := Wots.Hash.spx_n_cases. (* n is 16, 24 or 32 *)
  have hsz : size _ps = spx_n by rewrite -hps Array_spx_n.size_to_list. (* PK.seed has n bytes *)
  split; 1: smt().                                            (* the PK.seed loop starts *)
  move=> k0 st0 hk [#] _ hk0 hk1 hok.                         (* it ends: PK.seed words right *)
  rewrite hsz /=.                                             (* PK.seed has n bytes *)
  split.                                                      (* the message loop starts ... *)
  + split; 1: smt().                                          (* ... at k = 0 ... *)
    move=> i hi.                                              (* ... with the words below n/8 + 4 right *)
    case: (i = spx_n %/ 8 + 3) => [->|h3].                    (* word n/8 + 3 ... *)
    * apply x42_ok_setE; 1: smt().                            (* ... is written ... *)
      move=> l hl.                                            (* ... in lane l ... *)
      have := x42_w67 _ps _a _w _x l hsz hl.                  (* ... with ADRS_l words 6, 7 *)
      by move=> <-.                                           (* the swapped w67 qword l *)
    apply x42_ok_set; 1: smt().                               (* other words: kept *)
    case: (i = spx_n %/ 8 + 2) => [->|h2].                    (* word n/8 + 2 ... *)
    * apply x42_ok_setE; 1: smt().                            (* ... is written ... *)
      move=> l hl.                                            (* ... in lane l ... *)
      rewrite VPERMQ_bcast2.                                  (* ... with ADRS qword 2, broadcast *)
      have := x42_adrs _ps _a _w _x 2 l hsz _ hl; 1: smt().   (* ADRS words 4, 5 *)
      by move=> <-.                                           (* the same word *)
    apply x42_ok_set; 1: smt().                               (* other words: kept *)
    case: (i = spx_n %/ 8 + 1) => [->|h1].                    (* word n/8 + 1 ... *)
    * apply x42_ok_setE; 1: smt().                            (* ... is written ... *)
      move=> l hl.                                            (* ... in lane l ... *)
      rewrite VPERMQ_bcast1.                                  (* ... with ADRS qword 1, broadcast *)
      have := x42_adrs _ps _a _w _x 1 l hsz _ hl; 1: smt().   (* ADRS words 2, 3 *)
      by move=> <-.                                           (* the same word *)
    apply x42_ok_set; 1: smt().                               (* other words: kept *)
    case: (i = spx_n %/ 8) => [->|h0].                        (* word n/8 ... *)
    * apply x42_ok_setE; 1: smt().                            (* ... is written ... *)
      move=> l hl.                                            (* ... in lane l ... *)
      rewrite (_ : W8.zero = W8.of_int 0) 1:// VPERMQ_bcast0. (* ... with ADRS qword 0, broadcast *)
      have := x42_adrs _ps _a _w _x 0 l hsz _ hl; 1: smt().   (* ADRS words 0, 1 *)
      by [].                                                  (* the same word *)
    apply x42_ok_set; 1: smt().                               (* other words: kept *)
    by apply hok; smt().                                      (* a PK.seed word: right *)
  have h80 : W256.of_int 57896044618658097714924043372037294308723028227884584459520880401941320957952
           = W256.of_int (-57896044618658097708646941636650613544546956437755979579936703605971808681984). (* PAD_80, as simplified *)
  + by rewrite -(W256.of_int_mod (-57896044618658097708646941636650613544546956437755979579936703605971808681984)). (* modulo 2^256 *)
  have h9F : W256.of_int 57896044618658097909514197169024397998181253721871335726630361076996201512991
           = W256.of_int (-57896044618658097514056787839663509855088730943769228312827222930916928126945). (* PAD_9F, as simplified *)
  + by rewrite -(W256.of_int_mod (-57896044618658097514056787839663509855088730943769228312827222930916928126945)). (* modulo 2^256 *)
  move=> k1 st1 hk' [hk0' hok'].                             (* the message loop ends: words below 3 n/8 + 4 right *)
  case: ((spx_n + 32 + 2 * spx_n) %/ 8 = 16) => hp /=.       (* the input ends at word 16 (n = 32) or before *)
  + rewrite h9F.                                             (* n = 32: PAD_9F *)
    split.                                                   (* the zero loop starts ... *)
    * split; 1: smt().                                       (* ... after the trail word ... *)
      move=> i hi.                                           (* ... with the words up to it and word 16 right *)
      case: (i = (spx_n + 32 + 2 * spx_n) %/ 8) => [->|hpi]. (* the trail word ... *)
      - apply x42_ok_setE; 1: smt().                         (* ... is written ... *)
        move=> l hl.                                         (* ... in lane l ... *)
        by have := x42_pad9F _ps _a _w _x l hsz hl hp.       (* ... with trail byte and rate bit at once *)
      apply x42_ok_set; 1: smt().                            (* other words: kept *)
      by apply hok'; smt().                                  (* a word below: right *)
    move=> k2 st2 hk2 [hk20 hok2] i hi.                      (* the zero loop ends at k = 25 *)
    by apply hok2; smt().                                    (* all 25 words are right *)
  rewrite h80.                                               (* n < 32: PAD_80 *)
  split.                                                     (* the zero loop starts ... *)
  + split; 1: smt().                                         (* ... after the trail word ... *)
    move=> i hi.                                             (* ... with the words up to it and word 16 right *)
    case: (i = 16) => [->|h16].                              (* word 16 ... *)
    * apply x42_ok_setE; 1: smt().                           (* ... is written ... *)
      move=> l hl.                                           (* ... in lane l ... *)
      by have := x42_pad80 _ps _a _w _x l hsz hl hp.         (* ... with the rate bit *)
    apply x42_ok_set; 1: smt().                              (* other words: kept *)
    case: (i = (spx_n + 32 + 2 * spx_n) %/ 8) => [->|hpi].   (* the trail word ... *)
    * apply x42_ok_setE; 1: smt().                           (* ... is written ... *)
      move=> l hl.                                           (* ... in lane l ... *)
      have := x42_pad1F _ps _a _w _x l hsz hl hp.            (* ... with the trail byte *)
      by move=> <-.                                          (* the same word *)
    apply x42_ok_set; 1: smt().                              (* other words: kept *)
    by apply hok'; smt().                                    (* a word below: right *)
  move=> k2 st2 hk2 [hk20 hok2] i hi.                        (* the zero loop ends at k = 25 *)
  by apply hok2; smt().                                      (* all 25 words are right *)
seq 1 : (forall l, 0 <= l < 4 =>
           Keccak1600_avx2x4.st4x_get st l = keccak_f1600_op (ABSORB1600 (W8.of_int 31) 136 (x42_in _ps _a _w _x l))).
- ecall (Wots.Hash.keccakf1600_avx2x4_h st).          (* the 4-way permutation (fips202) *)
  skip.                                               (* nothing before it *)
  move=> &hr hst st' -> l hl.                         (* the permuted state, lane l *)
  by rewrite Keccak1600_avx2x4.st4x_get_map 1:// hst. (* is the permuted absorb of lane l *)
while (0 <= l <= 4
  /\ (forall l, 0 <= l < 4 =>
        Keccak1600_avx2x4.st4x_get st l = keccak_f1600_op (ABSORB1600 (W8.of_int 31) 136 (x42_in _ps _a _w _x l)))
  /\ (forall l' i, 0 <= l' < l => 0 <= i < spx_n =>
        out.[l' * spx_n + i] = (keccak_f1600_op (ABSORB1600 (W8.of_int 31) 136 (x42_in _ps _a _w _x l'))).[i %/ 8] \bits8 (i %% 8))). (* lanes l' < l are copied out *)
- wp. (* the lane counter *)
  while (0 <= l < 4 /\ inc = spx_n %/ 8 /\ 0 <= k <= inc
    /\ (forall l, 0 <= l < 4 =>
          Keccak1600_avx2x4.st4x_get st l = keccak_f1600_op (ABSORB1600 (W8.of_int 31) 136 (x42_in _ps _a _w _x l)))
    /\ (forall l' i, 0 <= l' < l => 0 <= i < spx_n =>
          out.[l' * spx_n + i] = (keccak_f1600_op (ABSORB1600 (W8.of_int 31) 136 (x42_in _ps _a _w _x l'))).[i %/ 8] \bits8 (i %% 8))
    /\ (forall i, 0 <= i < 8 * k =>
          out.[l * spx_n + i] = (keccak_f1600_op (ABSORB1600 (W8.of_int 31) 136 (x42_in _ps _a _w _x l))).[i %/ 8] \bits8 (i %% 8))). (* and words k' < k of lane l *)
  + auto.                                                (* one word *)
    move=> &hr [#] hl0 hl1 -> hk0 hk1 hst hprev hcur hk. (* the invariant, k < n/8 *)
    have hn := Wots.Hash.spx_n_cases.                    (* n is 16, 24 or 32 *)
    have ht : WArray800.get64_direct (WArray800.init256 (fun i => st{hr}.[i])) (8 * (4 * k{hr} + l{hr}))
              = (keccak_f1600_op (ABSORB1600 (W8.of_int 31) 136 (x42_in _ps _a _w _x l{hr}))).[k{hr}]. (* the word read *)
    * rewrite (Keccak1600_avx2x4.get64_init256 st{hr} (4 * k{hr} + l{hr})) 1:/#. (* is lane l of word k *)
      rewrite (_ : (4 * k{hr} + l{hr}) %/ 4 = k{hr}) 1:/# (_ : (4 * k{hr} + l{hr}) %% 4 = l{hr}) 1:/#. (* of the state *)
      by rewrite -Keccak1600_avx2x4.st4x_getiE 1,2:/# hst. (* word k of the permuted lane l *)
    rewrite ht /=.                                         (* the stored word *)
    have hout : forall j, 0 <= j < 4 * spx_n =>
      (Array_sk_bytes.init (WArray_sk_bytes.get8 (WArray_sk_bytes.set64_direct (WArray_sk_bytes.init8 (fun i => out{hr}.[i])) (l{hr} * spx_n + 8 * k{hr})
         (keccak_f1600_op (ABSORB1600 (W8.of_int 31) 136 (x42_in _ps _a _w _x l{hr}))).[k{hr}]))).[j]
      = if l{hr} * spx_n + 8 * k{hr} <= j < l{hr} * spx_n + 8 * k{hr} + 8
        then (keccak_f1600_op (ABSORB1600 (W8.of_int 31) 136 (x42_in _ps _a _w _x l{hr}))).[k{hr}] \bits8 (j - (l{hr} * spx_n + 8 * k{hr}))
        else out{hr}.[j]. (* the store, bytewise *)
    * move=> j hj.        (* byte j *)
      rewrite Array_sk_bytes.initiE 1:/# /= WArray_sk_bytes.get8_set64_directE 1:/#. (* of the store *)
      - rewrite /sk_bytes. (* it fits in the buffer ... *)
        have : l{hr} = 0 \/ l{hr} = 1 \/ l{hr} = 2 \/ l{hr} = 3 by smt(). (* ... for each lane *)
        by move=> [|[|[|]]] -> /=; smt(). (* lane by lane *)
      case: (l{hr} * spx_n + 8 * k{hr} <= j < l{hr} * spx_n + 8 * k{hr} + 8) => // _. (* outside the word ... *)
      by rewrite /get8 WArray_sk_bytes.initiE 1:/#. (* ... the old byte *)
    split; 1: smt().                                (* the lane bound *)
    split; 1: smt().                                (* the word counter *)
    split; 1: by [].                                (* the permuted state *)
    split.                                          (* the lanes before ... *)
    - move=> l' i hl' hi.                           (* byte i of lane l' < l *)
      have hle : (l' + 1) * spx_n <= l{hr} * spx_n by apply StdOrder.IntOrder.ler_wpmul2r; smt(). (* lies before lane l *)
      have hl4 : (l{hr} + 1) * spx_n <= 4 * spx_n by apply StdOrder.IntOrder.ler_wpmul2r; smt(). (* lane l fits *)
      have h0 : 0 <= l' * spx_n by apply StdOrder.IntOrder.mulr_ge0; smt(). (* lane l' starts at 0 or later *)
      rewrite hout 1:/#. (* the store ... *)
      rewrite (_ : !(l{hr} * spx_n + 8 * k{hr} <= l' * spx_n + i < l{hr} * spx_n + 8 * k{hr} + 8)) 1:/# /=. (* ... misses it *)
      by rewrite hprev. (* as before *)
    move=> i hi.        (* byte i of lane l *)
    have hl4 : (l{hr} + 1) * spx_n <= 4 * spx_n by apply StdOrder.IntOrder.ler_wpmul2r; smt(). (* lane l fits *)
    have h0 : 0 <= l{hr} * spx_n by apply StdOrder.IntOrder.mulr_ge0; smt(). (* lane l starts at 0 or later *)
    rewrite hout 1:/#.             (* the store *)
    case: (8 * k{hr} <= i) => hik. (* the new word or an old one *)
    - rewrite (_ : l{hr} * spx_n + 8 * k{hr} <= l{hr} * spx_n + i < l{hr} * spx_n + 8 * k{hr} + 8) 1:/# /=. (* new: inside the store *)
      by rewrite (_ : i %/ 8 = k{hr}) 1:/# (_ : i %% 8 = l{hr} * spx_n + i - (l{hr} * spx_n + 8 * k{hr})) 1:/#. (* byte i mod 8 of word k *)
    rewrite (_ : !(l{hr} * spx_n + 8 * k{hr} <= l{hr} * spx_n + i < l{hr} * spx_n + 8 * k{hr} + 8)) 1:/# /=. (* old: outside the store *)
    by rewrite hcur 1:/#.                                    (* as before *)
  auto.                                                      (* the word counter starts at 0 *)
  move=> &hr [#] hl0 hl1 hst hprev hl4 /=.                   (* the invariant, l < 4 *)
  have hn := Wots.Hash.spx_n_cases.                          (* n is 16, 24 or 32 *)
  split; 1: smt().                                           (* the inner invariant holds at k = 0 *)
  move=> k0 out0 hk [#] _ _ _ hk1 _ hprev' hcur'.            (* the inner loop ends *)
  split; 1: smt().                                           (* the lane bound *)
  split; 1: by [].                                           (* the permuted state *)
  move=> l' i hl' hi.                                        (* byte i of lane l' <= l *)
  case: (l' < l{hr}) => hll.                                 (* an earlier lane ... *)
  - by rewrite hprev' 1:/#.                                  (* ... as before *)
  rewrite (_ : l' = l{hr}) 1:/#.                             (* ... or lane l *)
  by rewrite hcur' 1:/#.                                     (* all its n bytes *)
auto.                                                        (* the lane counter starts at 0 *)
move=> &hr hst /=.                                           (* the permuted state *)
have hn := Wots.Hash.spx_n_cases.                            (* n is 16, 24 or 32 *)
split; 1: smt().                                             (* the invariant holds at l = 0 *)
move=> l0 out0 hl0 [#] _ hl4 _ hout l1 hl1.                  (* the loop ends; lane l1 *)
rewrite /H Wots.Hash.p_shake /= -/spx_n Wots.Hash.shake_n.   (* F is the sponge *)
rewrite -/(x42_in _ps _a _w _x l1).                          (* of the lane input *)
apply (eq_from_nth W8.zero).                                 (* compare bytewise *)
- by rewrite /Wots.Hash.lane size_mkseq size_SQUEEZE1600 /#. (* both have n bytes *)
move=> i.                                                    (* byte i *)
rewrite /Wots.Hash.lane size_mkseq => hi.                    (* of the n bytes *)
rewrite nth_mkseq 1:/# /= hout 1,2:/#.                       (* the copied byte *)
rewrite squeeze_one_block 1,2:/#.                            (* the squeezed byte *)
by rewrite Keccak1600_updstate.stbytes_get 1:/#.             (* the same state byte *)
qed.

(* thash_x4 on four node pairs: lane l of the output is H of lane l. *)
lemma thash_x4_2n_correct (_ps : bytes) (_a _w : W32.t Array8.t) (_x : W8.t Array_lanes2_bytes.t) :
  hoare [ M.thash_x4_2n__thash_x4 :
    to_list pkseed = _ps /\ adrs = _a /\ w67 = _w /\ in_0 = _x ==>
    forall l, 0 <= l < 4 => Wots.Hash.lane res l = H R.p _ps (adrs_of (Wots.Hash.lane_adrs _a _w l)) (lane2 _x l) ].
proof.
proc.                                            (* replace the procedure by its body *)
by call (thash_x4_2n_body_correct _ps _a _w _x). (* the one call *)
qed.

(* The 4-way hash with key pairs (thash_x4_n_kp): as thash_x4_n, but word 5
   of the address of lane l (the key pair address) is w67.[8 + l]; w67 has
   12 words. THASH_X4_KP blends it into ADRS qword 2. Byte i of that blend:
   ADRS byte 16 + i mod 8 for the low half of each lane, else a byte-swapped
   byte of key pair word i / 8 of k. *)
lemma kp_blend_bits8 (A : W256.t) (k : W128.t) (i : int) : 0 <= i < 32 =>
  VPBLEND_8u32 (VPERMQ A (W8.of_int 170))
    (VPSHUFB_256 (VPBROADCAST_2u128 k) (W256.of_int 5450820237222206703062404783538972426548144931480131216557297728616096891008))
    (W8.of_int 170) \bits8 i
  = if i %% 8 < 4 then A \bits8 (16 + i %% 8) else k \bits8 (4 * (i %/ 8) + 7 - i %% 8).
proof.
move=> hi.                                (* i is a byte of the word *)
have : i \in iota_ 0 32 by smt(mem_iota). (* one of the 32 bytes *)
move: i hi => i _.                        (* forget the bounds *)
move: i.                                  (* for all i in the list *)
apply/List.allP.                          (* check every listed i *)
rewrite -iotaredE /=.                     (* the 32 values of i *)
by circuit.                               (* bit by bit *)
qed.

(* The address of lane l: ADRS with the key pair of lane l ... *)
op kp_adrs (a : W32.t Array8.t) (w : W32.t Array12.t) (l : int) : W32.t Array8.t = a.[5 <- w.[8 + l]].

(* ... the chain and hash words, the first 8 words of w67 ... *)
op kp_w8 (w : W32.t Array12.t) : W32.t Array8.t = Array8.init (fun i => w.[i]).

(* ... and the SHAKE input of lane l, that of thash_x4_n for that address. *)
op xk_in (ps : bytes) (a : W32.t Array8.t) (w : W32.t Array12.t) (x : W8.t Array_sk_bytes.t) (l : int) : bytes =
  Wots.Hash.x4_in ps (kp_adrs a w l) (kp_w8 w) x l.

(* The words of the state against the absorb, as in HashT: PK.seed ... *)
lemma xk_pkseed (pk : W8.t Array_spx_n.t) a w x i l :
  0 <= i < spx_n %/ 8 => 0 <= l < 4 =>
  VPBROADCAST_4u64 (WArray_spx_n.get64_direct (WArray_spx_n.init8 (fun j => pk.[j])) (8 * i)) \bits64 l
  = (ABSORB1600 (W8.of_int 31) 136 (xk_in (to_list pk) a w x l)).[i].
proof.
exact Wots.Hash.x4_pkseed. (* that of thash_x4_n *)
qed.

(* ... ADRS qwords 0 and 1 (words 0 .. 3, not the key pair) ... *)
lemma xk_adrs ps (a : W32.t Array8.t) w x j l :
  size ps = spx_n => 0 <= j < 2 => 0 <= l < 4 =>
  VPBROADCAST_4u64 (VPSHUFB_256 (WArray32.get256_direct (WArray32.init32 (fun i => a.[i])) 0)
    (W256.of_int 5450820224535587589046646557282624883716316803370763927244989279700374323715) \bits64 j) \bits64 l
  = (ABSORB1600 (W8.of_int 31) 136 (xk_in ps a w x l)).[spx_n %/ 8 + j].
proof.
move=> hps hj hl.                                       (* PK.seed has n bytes; an ADRS qword; a lane *)
have hn := Wots.Hash.spx_n_cases.                       (* n is 16, 24 or 32 *)
rewrite Keccak1600_avx2x4.VPBROADCAST_4u64_bits64 1://. (* every lane holds qword j *)
apply eq_sym.                                           (* the absorb word ... *)
apply absorb_word.                                      (* ... bytewise *)
- by rewrite /xk_in Wots.Hash.size_x4_in //; smt().     (* the input is short *)
- smt().                                                (* a state word *)
move=> b hb.                                            (* byte b *)
rewrite /xk_in Wots.Hash.size_x4_in // (_ : 8 * (spx_n %/ 8 + j) + b < 2 * spx_n + 32) 1:/# /=. (* an input byte *)
rewrite Wots.Hash.nth_x4_in // 1:/# (_ : !(8 * (spx_n %/ 8 + j) + b < spx_n)) 1:/#
        (_ : 8 * (spx_n %/ 8 + j) + b < spx_n + 32) 1:/# /=. (* of ADRS_l *)
rewrite bits64_bits8_256 1,2:/# vpshufb_bswap32_bits8 1:/# AdrsProps.get256_adrs_bits8 1:/#. (* the swapped byte of the load *)
have -> : (8 * (spx_n %/ 8 + j) + b - spx_n) = 8 * j + b by smt(). (* ADRS byte 8 j + b *)
rewrite /Wots.Hash.lane_adrs /kp_adrs !Array8.get_setE 1..3:/# (_ : (8 * j + b) %/ 4 <> 7) 1:/#
        (_ : (8 * j + b) %/ 4 <> 6) 1:/# (_ : (8 * j + b) %/ 4 <> 5) 1:/# /=. (* words 0 .. 3 are those of ADRS *)
by congr; smt(). (* the same byte *)
qed.

(* ... ADRS qword 2: word 4 and the key pair of lane l (the blend) ... *)
lemma xk_kp ps (a : W32.t Array8.t) (w : W32.t Array12.t) x l :
  size ps = spx_n => 0 <= l < 4 =>
  VPBLEND_8u32
    (VPERMQ (VPSHUFB_256 (WArray32.get256_direct (WArray32.init32 (fun i => a.[i])) 0)
      (W256.of_int 5450820224535587589046646557282624883716316803370763927244989279700374323715)) (W8.of_int 170))
    (VPSHUFB_256 (VPBROADCAST_2u128 (WArray48.get128_direct (WArray48.init32 (fun i => w.[i])) 32))
      (W256.of_int 5450820237222206703062404783538972426548144931480131216557297728616096891008))
    (W8.of_int 170) \bits64 l
  = (ABSORB1600 (W8.of_int 31) 136 (xk_in ps a w x l)).[spx_n %/ 8 + 2].
proof.
move=> hps hl.                                      (* PK.seed has n bytes; a lane *)
have hn := Wots.Hash.spx_n_cases.                   (* n is 16, 24 or 32 *)
apply eq_sym.                                       (* the absorb word ... *)
apply absorb_word.                                  (* ... bytewise *)
- by rewrite /xk_in Wots.Hash.size_x4_in //; smt(). (* the input is short *)
- smt().                                            (* a state word *)
move=> b hb.                                        (* byte b *)
rewrite /xk_in Wots.Hash.size_x4_in // (_ : 8 * (spx_n %/ 8 + 2) + b < 2 * spx_n + 32) 1:/# /=. (* an input byte *)
rewrite Wots.Hash.nth_x4_in // 1:/# (_ : !(8 * (spx_n %/ 8 + 2) + b < spx_n)) 1:/#
        (_ : 8 * (spx_n %/ 8 + 2) + b < spx_n + 32) 1:/# /=.    (* of ADRS_l *)
rewrite bits64_bits8_256 1,2:/# kp_blend_bits8 1:/#.            (* the byte of the blend *)
have -> : (8 * (spx_n %/ 8 + 2) + b - spx_n) = 16 + b by smt(). (* ADRS byte 16 + b *)
rewrite (_ : (8 * l + b) %% 8 = b) 1:/# (_ : (8 * l + b) %/ 8 = l) 1:/#. (* byte b of lane l *)
rewrite /Wots.Hash.lane_adrs /kp_adrs !Array8.get_setE 1..3:/#. (* the words of ADRS_l *)
case: (b < 4) => hb4 /=.                                        (* word 4 or word 5 *)
- rewrite (_ : (16 + b) %/ 4 = 4) 1:/# /=.                      (* word 4: that of ADRS *)
  rewrite vpshufb_bswap32_bits8 1:/# AdrsProps.get256_adrs_bits8 1:/#. (* the swapped byte of the load *)
  by congr; smt().                       (* the same byte *)
rewrite (_ : (16 + b) %/ 4 = 5) 1:/# /=. (* word 5: the key pair *)
rewrite /get128_direct W16u8.pack16bE 1:/# W16u8.Pack.initiE 1:/# /=. (* a byte of the 128-bit load *)
rewrite /init32 WArray48.initiE 1:/# /=. (* of w67.[8 + l] *)
by congr; smt().                         (* the same byte *)
qed.

(* ... ADRS qword 3: the chain and hash words of lane l ... *)
lemma xk_w67 ps (a : W32.t Array8.t) (w : W32.t Array12.t) x l :
  size ps = spx_n => 0 <= l < 4 =>
  VPSHUFB_256 (WArray48.get256_direct (WArray48.init32 (fun i => w.[i])) 0)
    (W256.of_int 5450820224535587589046646557282624883716316803370763927244989279700374323715) \bits64 l
  = (ABSORB1600 (W8.of_int 31) 136 (xk_in ps a w x l)).[spx_n %/ 8 + 3].
proof.
move=> hps hl.                                      (* PK.seed has n bytes; a lane *)
have hn := Wots.Hash.spx_n_cases.                   (* n is 16, 24 or 32 *)
apply eq_sym.                                       (* the absorb word ... *)
apply absorb_word.                                  (* ... bytewise *)
- by rewrite /xk_in Wots.Hash.size_x4_in //; smt(). (* the input is short *)
- smt().                                            (* a state word *)
move=> b hb.                                        (* byte b *)
rewrite /xk_in Wots.Hash.size_x4_in // (_ : 8 * (spx_n %/ 8 + 3) + b < 2 * spx_n + 32) 1:/# /=. (* an input byte *)
rewrite Wots.Hash.nth_x4_in // 1:/# (_ : !(8 * (spx_n %/ 8 + 3) + b < spx_n)) 1:/#
        (_ : 8 * (spx_n %/ 8 + 3) + b < spx_n + 32) 1:/# /=. (* of ADRS_l *)
rewrite bits64_bits8_256 1,2:/# vpshufb_bswap32_bits8 1:/#.  (* the swapped byte of the load *)
rewrite /get256_direct W32u8.pack32bE 1:/# W32u8.Pack.initiE 1:/# /=. (* a byte of the 256-bit load *)
rewrite /init32 WArray48.initiE 1:/# /=.                        (* of w67 *)
have -> : (8 * (spx_n %/ 8 + 3) + b - spx_n) = 24 + b by smt(). (* ADRS byte 24 + b *)
rewrite /Wots.Hash.lane_adrs /kp_adrs /kp_w8 !Array8.get_setE 1..3:/#. (* the words of ADRS_l *)
case: (b < 4) => hb4.                                            (* word 6 or word 7 *)
- rewrite (_ : (24 + b) %/ 4 = 6) 1:/# /= Array8.initiE 1:/# /=. (* word 6: w67.[2 l] *)
  by congr; smt().                                               (* the same byte *)
rewrite (_ : (24 + b) %/ 4 = 7) 1:/# /= Array8.initiE 1:/# /=.   (* word 7: w67.[2 l + 1] *)
by congr; smt().                                                 (* the same byte *)
qed.

(* ... the message words, the padding and the zero words. *)
lemma xk_msg ps a w (x : W8.t Array_sk_bytes.t) k l :
  size ps = spx_n => 0 <= k < spx_n %/ 8 => 0 <= l < 4 =>
  WArray_sk_bytes.get64_direct (WArray_sk_bytes.init8 (fun i => x.[i])) (l * spx_n + 8 * k)
  = (ABSORB1600 (W8.of_int 31) 136 (xk_in ps a w x l)).[spx_n %/ 8 + 4 + k].
proof.
exact Wots.Hash.x4_msg. (* that of thash_x4_n *)
qed.

lemma xk_pad1F ps a w x l :
  size ps = spx_n => 0 <= l < 4 =>
  W256.of_int 194590153796987103689458225493986751267109480675054880555039 \bits64 l
  = (ABSORB1600 (W8.of_int 31) 136 (xk_in ps a w x l)).[(spx_n + 32 + spx_n) %/ 8].
proof.
exact Wots.Hash.x4_pad1F. (* that of thash_x4_n *)
qed.

lemma xk_pad80 ps a w x l :
  size ps = spx_n => 0 <= l < 4 =>
  W256.of_int (-57896044618658097708646941636650613544546956437755979579936703605971808681984) \bits64 l
  = (ABSORB1600 (W8.of_int 31) 136 (xk_in ps a w x l)).[136 %/ 8 - 1].
proof.
exact Wots.Hash.x4_pad80. (* that of thash_x4_n *)
qed.

lemma xk_zero ps a w x i l :
  size ps = spx_n => (spx_n + 32 + spx_n) %/ 8 < i < 25 => i <> 16 => 0 <= l < 4 =>
  W64.zero = (ABSORB1600 (W8.of_int 31) 136 (xk_in ps a w x l)).[i].
proof.
exact Wots.Hash.x4_zero. (* that of thash_x4_n *)
qed.

(* xk_ok st i: word i of st is right in every lane ... *)
op xk_ok (ps : bytes) (a : W32.t Array8.t) (w : W32.t Array12.t) (x : W8.t Array_sk_bytes.t) (st : W256.t Array25.t) (i : int) =
  forall l, 0 <= l < 4 => st.[i] \bits64 l = (ABSORB1600 (W8.of_int 31) 136 (xk_in ps a w x l)).[i].

(* ... writing another word keeps it ... *)
lemma xk_ok_set ps a w x (st : W256.t Array25.t) i j v :
  i <> j => xk_ok ps a w x st i => xk_ok ps a w x st.[j <- v] i.
proof.
move=> hij hok l hl. (* another word; lane l *)
rewrite Array25.get_set_if (_ : !(0 <= j < 25 /\ i = j)) 1:/# /=. (* word i is unchanged *)
by rewrite hok. (* and was right *)
qed.

(* ... and writing the right word makes it. *)
lemma xk_ok_setE ps a w x (st : W256.t Array25.t) i v :
  0 <= i < 25 =>
  (forall l, 0 <= l < 4 => v \bits64 l = (ABSORB1600 (W8.of_int 31) 136 (xk_in ps a w x l)).[i]) =>
  xk_ok ps a w x st.[i <- v] i.
proof.
move=> hi hv l hl.                      (* a state word; lane l *)
by rewrite Array25.get_setE 1:// /= hv. (* the written word is right *)
qed.

(* Correctness: lane l of the output is F(PK.seed, ADRS_l, M_l), with the
   key pair of lane l in ADRS_l. *)
lemma thash_x4_kp_body_correct (_ps : bytes) (_a : W32.t Array8.t) (_w : W32.t Array12.t) (_x : W8.t Array_sk_bytes.t) :
  hoare [ M.thash_x4_n_kp____thash_x4 :
    to_list pkseed = _ps /\ adrs = _a /\ w67 = _w /\ in_0 = _x ==>
    forall l, 0 <= l < 4 =>
      Wots.Hash.lane res l = F R.p _ps (adrs_of (Wots.Hash.lane_adrs (kp_adrs _a _w l) (kp_w8 _w) l)) (Wots.Hash.lane _x l) ].
proof.
proc. (* replace the procedure by its body *)
seq 23 : (forall l, 0 <= l < 4 =>
           Keccak1600_avx2x4.st4x_get st l = ABSORB1600 (W8.of_int 31) 136 (xk_in _ps _a _w _x l)). (* lane l of the built state is the absorb of its input *)
- conseq (_ : _ ==> forall i, 0 <= i < 25 => xk_ok _ps _a _w _x st i). (* word by word *)
  + move=> &hr _ st' hst l hl.                          (* lane l *)
    apply Array25.tP => i hi.                           (* word i *)
    by rewrite Keccak1600_avx2x4.st4x_getiE 1,2:// hst. (* is right *)
  while (size _ps = spx_n /\ (spx_n + 32 + spx_n) %/ 8 + 1 <= k <= 25
         /\ v = W256.of_int 0
         /\ forall i, 0 <= i < k \/ i = 16 => xk_ok _ps _a _w _x st i). (* the zero words: words below k and 16 are right *)
  + wp.                                                  (* one word, written unless it is word 16 *)
    skip.                                                (* nothing before it *)
    move=> &hr [#] hps hk0 hk1 hv hok hk.                (* the invariant, k < 25 *)
    have hn := Wots.Hash.spx_n_cases.                              (* n is 16, 24 or 32 *)
    case: (k{hr} <> 136 %/ 8 - 1) => hk16 /=.            (* not word 16: written *)
    * rewrite hv /=.                                     (* with zero *)
      split; 1: smt().                                   (* the bounds ... *)
      split; 1: smt().                                   (* ... of k *)
      move=> i hi.                                       (* a word below k + 1 *)
      case: (i = k{hr}) => [->|hik].                     (* the new word ... *)
      - apply xk_ok_setE; 1: smt().                      (* ... is written ... *)
        move=> l hl.                                     (* ... in lane l ... *)
        rewrite -(xk_zero _ps _a _w _x k{hr} l) 1..4:/#. (* ... with the zero word of the absorb *)
        by rewrite zero256_bits64.                       (* zero *)
      by apply xk_ok_set; smt().                         (* an old word: kept *)
    rewrite hv /=.                                       (* word 16: skipped *)
    do 2! (split; 1: smt()).                             (* the bounds of k *)
    move=> i hi.                                         (* a word below k + 1 *)
    case: (i = k{hr}) => [->|hik].                       (* word 16 ... *)
    - smt().                                             (* ... was right *)
    by apply hok; smt().                                 (* an old word *)
  wp.                                                    (* the padding *)
  while (size _ps = spx_n /\ in_0 = _x /\ inc = spx_n %/ 8 /\ 0 <= k <= inc
         /\ forall i, 0 <= i < spx_n %/ 8 + 4 + k => xk_ok _ps _a _w _x st i). (* the message words: words below n/8 + 4 + k are right *)
  + auto.                                           (* one word *)
    move=> &hr [#] hps -> -> hk0 hk1 hok hk /=.     (* the invariant, k < n/8 *)
    have hn := Wots.Hash.spx_n_cases.                         (* n is 16, 24 or 32 *)
    split; 1: smt().                                (* the bounds ... *)
    split; 1: smt().                                (* ... of k *)
    move=> i hi.                                    (* a word below n/8 + 4 + k + 1 *)
    case: (i = spx_n %/ 8 + 4 + k{hr}) => [->|hik]. (* the new word ... *)
    * apply xk_ok_setE; 1: smt().                   (* ... is written ... *)
      move=> l hl.                                  (* ... in lane l ... *)
      have [h0 [h1 [h2 h3]]] := u256_insert4
        (WArray_sk_bytes.get64_direct (WArray_sk_bytes.init8 ("_.[_]" _x)) (8 * k{hr}))
        (WArray_sk_bytes.get64_direct (WArray_sk_bytes.init8 ("_.[_]" _x)) (spx_n + 8 * k{hr}))
        (WArray_sk_bytes.get64_direct (WArray_sk_bytes.init8 ("_.[_]" _x)) (2 * spx_n + 8 * k{hr}))
        (WArray_sk_bytes.get64_direct (WArray_sk_bytes.init8 ("_.[_]" _x)) (3 * spx_n + 8 * k{hr})). (* ... with word k of lane l's input *)
      have : l = 0 \/ l = 1 \/ l = 2 \/ l = 3 by smt().          (* lane by lane *)
      move=> [|[|[|]]] ->.                                       (* one goal per lane *)
      - rewrite h0.                                              (* lane 0 *)
        have := xk_msg _ps _a _w _x k{hr} 0 _ _ _; 1..3: smt().  (* word k of M_0 *)
        move=> <-.                                               (* is the loaded word *)
        by rewrite (_ : 0 * spx_n + 8 * k{hr} = 8 * k{hr}) 1:/#. (* at 8 k *)
      - rewrite h1.                                              (* lane 1 *)
        have := xk_msg _ps _a _w _x k{hr} 1 _ _ _; 1..3: smt().  (* word k of M_1 *)
        by move=> <-.                                            (* is the loaded word *)
      - rewrite h2.                                              (* lane 2 *)
        have := xk_msg _ps _a _w _x k{hr} 2 _ _ _; 1..3: smt().  (* word k of M_2 *)
        by move=> <-.                                            (* is the loaded word *)
      rewrite h3.                                                (* lane 3 *)
      have := xk_msg _ps _a _w _x k{hr} 3 _ _ _; 1..3: smt().    (* word k of M_3 *)
      by move=> <-.                                              (* is the loaded word *)
    by apply xk_ok_set; smt().                                   (* an old word: kept *)
  wp.                                                            (* the ADRS words *)
  while (to_list pkseed = _ps /\ adrs = _a /\ w67 = _w /\ in_0 = _x /\ inc = spx_n %/ 8 /\ 0 <= k <= inc
         /\ forall i, 0 <= i < k => xk_ok _ps _a _w _x st i). (* the PK.seed words: words below k are right *)
  + auto.                                                     (* one word *)
    move=> &hr [#] hps -> -> -> -> hk0 hk1 hok hk /=.         (* the invariant, k < n/8 *)
    have hn := Wots.Hash.spx_n_cases.                                   (* n is 16, 24 or 32 *)
    split; 1: smt().                                          (* the bounds ... *)
    split; 1: smt().                                          (* ... of k *)
    move=> i hi.                                              (* a word below k + 1 *)
    case: (i = k{hr}) => [->|hik].                            (* the new word ... *)
    * apply xk_ok_setE; 1: smt().                             (* ... is written ... *)
      move=> l hl.                                            (* ... in lane l ... *)
      have := xk_pkseed pkseed{hr} _a _w _x k{hr} l _ _; 1,2: smt(). (* ... with word k of PK.seed *)
      by rewrite hps => <-.       (* the broadcast word *)
    by apply xk_ok_set; smt().    (* an old word: kept *)
  auto.                           (* the start, and the straight-line code between the loops *)
  move=> &hr [#] hps -> -> -> /=. (* the inputs *)
  have hn := Wots.Hash.spx_n_cases.         (* n is 16, 24 or 32 *)
  have hsz : size _ps = spx_n by rewrite -hps Array_spx_n.size_to_list. (* PK.seed has n bytes *)
  split; 1: smt().                    (* the PK.seed loop starts *)
  move=> k0 st0 hk [#] _ hk0 hk1 hok. (* it ends: PK.seed words right *)
  rewrite (_ : (spx_n + 32 + spx_n) %/ 8 <> 136 %/ 8 - 1) 1:/# /=. (* the input never ends at word 16 *)
  rewrite hsz /=.                                             (* PK.seed has n bytes *)
  split.                                                      (* the message loop starts ... *)
  + split; 1: smt().                                          (* ... at k = 0 ... *)
    move=> i hi.                                              (* ... with the words below n/8 + 4 right *)
    case: (i = spx_n %/ 8 + 3) => [->|h3].                    (* word n/8 + 3 ... *)
    * apply xk_ok_setE; 1: smt().                             (* ... is written ... *)
      move=> l hl.                                            (* ... in lane l ... *)
      have := xk_w67 _ps _a _w _x l hsz hl.                   (* ... with ADRS_l words 6, 7 *)
      by move=> <-.                                           (* the swapped w67 qword l *)
    apply xk_ok_set; 1: smt().                                (* other words: kept *)
    case: (i = spx_n %/ 8 + 2) => [->|h2].                    (* word n/8 + 2 ... *)
    * apply xk_ok_setE; 1: smt().                             (* ... is written ... *)
      move=> l hl.                                            (* ... in lane l ... *)
      have := xk_kp _ps _a _w _x l hsz hl.         (* ADRS word 4 and the key pair of lane l (kp_blend_bits8) *)
      by move=> <-.                                           (* the same word *)
    apply xk_ok_set; 1: smt().                                (* other words: kept *)
    case: (i = spx_n %/ 8 + 1) => [->|h1].                    (* word n/8 + 1 ... *)
    * apply xk_ok_setE; 1: smt().                             (* ... is written ... *)
      move=> l hl.                                            (* ... in lane l ... *)
      rewrite VPERMQ_bcast1.                                  (* ... with ADRS qword 1, broadcast *)
      have := xk_adrs _ps _a _w _x 1 l hsz _ hl; 1: smt().    (* ADRS words 2, 3 *)
      by move=> <-.                                           (* the same word *)
    apply xk_ok_set; 1: smt().                                (* other words: kept *)
    case: (i = spx_n %/ 8) => [->|h0].                        (* word n/8 ... *)
    * apply xk_ok_setE; 1: smt().                             (* ... is written ... *)
      move=> l hl.                                            (* ... in lane l ... *)
      rewrite (_ : W8.zero = W8.of_int 0) 1:// VPERMQ_bcast0. (* ... with ADRS qword 0, broadcast *)
      have := xk_adrs _ps _a _w _x 0 l hsz _ hl; 1: smt().    (* ADRS words 0, 1 *)
      by [].                                                  (* the same word *)
    apply xk_ok_set; 1: smt().                                (* other words: kept *)
    by apply hok; smt().                                      (* a PK.seed word: right *)
  have h80 : W256.of_int 57896044618658097714924043372037294308723028227884584459520880401941320957952
           = W256.of_int (-57896044618658097708646941636650613544546956437755979579936703605971808681984). (* PAD_80, as simplified *)
  + by rewrite -(W256.of_int_mod (-57896044618658097708646941636650613544546956437755979579936703605971808681984)). (* modulo 2^256 *)
  move=> k1 st1 hk' [hk0' hok'].                      (* the message loop ends: words below 2 n/8 + 4 right *)
  rewrite h80.                                        (* PAD_80 *)
  split.                                              (* the zero loop starts ... *)
  + split; 1: smt().                                  (* ... after the trail word ... *)
    move=> i hi.                                      (* ... with the words up to it and word 16 right *)
    case: (i = 16) => [->|h16].                       (* word 16 ... *)
    * apply xk_ok_setE; 1: smt().                     (* ... is written ... *)
      move=> l hl.                                    (* ... in lane l ... *)
      have := xk_pad80 _ps _a _w _x l hsz hl.         (* ... with the rate bit *)
      by [].                                          (* the same word *)
    apply xk_ok_set; 1: smt().                        (* other words: kept *)
    case: (i = (spx_n + 32 + spx_n) %/ 8) => [->|hp]. (* the trail word ... *)
    * apply xk_ok_setE; 1: smt().                     (* ... is written ... *)
      move=> l hl.                                    (* ... in lane l ... *)
      have := xk_pad1F _ps _a _w _x l hsz hl.         (* ... with the trail byte *)
      by move=> <-.                                   (* the same word *)
    apply xk_ok_set; 1: smt().                        (* other words: kept *)
    by apply hok'; smt().                             (* a word below: right *)
  move=> k2 st2 hk2 [hk20 hok2] i hi.                 (* the zero loop ends at k = 25 *)
  by apply hok2; smt().                               (* all 25 words are right *)
seq 1 : (forall l, 0 <= l < 4 =>
           Keccak1600_avx2x4.st4x_get st l = keccak_f1600_op (ABSORB1600 (W8.of_int 31) 136 (xk_in _ps _a _w _x l))).
- ecall (Wots.Hash.keccakf1600_avx2x4_h st).                    (* the 4-way permutation (fips202) *)
  skip.                                               (* nothing before it *)
  move=> &hr hst st' -> l hl.                         (* the permuted state, lane l *)
  by rewrite Keccak1600_avx2x4.st4x_get_map 1:// hst. (* is the permuted absorb of lane l *)
while (0 <= l <= 4
  /\ (forall l, 0 <= l < 4 =>
        Keccak1600_avx2x4.st4x_get st l = keccak_f1600_op (ABSORB1600 (W8.of_int 31) 136 (xk_in _ps _a _w _x l)))
  /\ (forall l' i, 0 <= l' < l => 0 <= i < spx_n =>
        out.[l' * spx_n + i] = (keccak_f1600_op (ABSORB1600 (W8.of_int 31) 136 (xk_in _ps _a _w _x l'))).[i %/ 8] \bits8 (i %% 8))). (* lanes l' < l are copied out *)
- wp. (* the lane counter *)
  while (0 <= l < 4 /\ inc = spx_n %/ 8 /\ 0 <= k <= inc
    /\ (forall l, 0 <= l < 4 =>
          Keccak1600_avx2x4.st4x_get st l = keccak_f1600_op (ABSORB1600 (W8.of_int 31) 136 (xk_in _ps _a _w _x l)))
    /\ (forall l' i, 0 <= l' < l => 0 <= i < spx_n =>
          out.[l' * spx_n + i] = (keccak_f1600_op (ABSORB1600 (W8.of_int 31) 136 (xk_in _ps _a _w _x l'))).[i %/ 8] \bits8 (i %% 8))
    /\ (forall i, 0 <= i < 8 * k =>
          out.[l * spx_n + i] = (keccak_f1600_op (ABSORB1600 (W8.of_int 31) 136 (xk_in _ps _a _w _x l))).[i %/ 8] \bits8 (i %% 8))). (* and words k' < k of lane l *)
  + auto.                                                (* one word *)
    move=> &hr [#] hl0 hl1 -> hk0 hk1 hst hprev hcur hk. (* the invariant, k < n/8 *)
    have hn := Wots.Hash.spx_n_cases.                              (* n is 16, 24 or 32 *)
    have ht : WArray800.get64_direct (WArray800.init256 (fun i => st{hr}.[i])) (8 * (4 * k{hr} + l{hr}))
              = (keccak_f1600_op (ABSORB1600 (W8.of_int 31) 136 (xk_in _ps _a _w _x l{hr}))).[k{hr}]. (* the word read *)
    * rewrite (Keccak1600_avx2x4.get64_init256 st{hr} (4 * k{hr} + l{hr})) 1:/#. (* is lane l of word k *)
      rewrite (_ : (4 * k{hr} + l{hr}) %/ 4 = k{hr}) 1:/# (_ : (4 * k{hr} + l{hr}) %% 4 = l{hr}) 1:/#. (* of the state *)
      by rewrite -Keccak1600_avx2x4.st4x_getiE 1,2:/# hst. (* word k of the permuted lane l *)
    rewrite ht /=.                                         (* the stored word *)
    have hout : forall j, 0 <= j < 4 * spx_n =>
      (Array_sk_bytes.init (WArray_sk_bytes.get8 (WArray_sk_bytes.set64_direct (WArray_sk_bytes.init8 (fun i => out{hr}.[i])) (l{hr} * spx_n + 8 * k{hr})
         (keccak_f1600_op (ABSORB1600 (W8.of_int 31) 136 (xk_in _ps _a _w _x l{hr}))).[k{hr}]))).[j]
      = if l{hr} * spx_n + 8 * k{hr} <= j < l{hr} * spx_n + 8 * k{hr} + 8
        then (keccak_f1600_op (ABSORB1600 (W8.of_int 31) 136 (xk_in _ps _a _w _x l{hr}))).[k{hr}] \bits8 (j - (l{hr} * spx_n + 8 * k{hr}))
        else out{hr}.[j]. (* the store, bytewise *)
    * move=> j hj.        (* byte j *)
      rewrite Array_sk_bytes.initiE 1:/# /= WArray_sk_bytes.get8_set64_directE 1:/#. (* of the store *)
      - rewrite /sk_bytes. (* it fits in the buffer ... *)
        have : l{hr} = 0 \/ l{hr} = 1 \/ l{hr} = 2 \/ l{hr} = 3 by smt(). (* ... for each lane *)
        by move=> [|[|[|]]] -> /=; smt(). (* lane by lane *)
      case: (l{hr} * spx_n + 8 * k{hr} <= j < l{hr} * spx_n + 8 * k{hr} + 8) => // _. (* outside the word ... *)
      by rewrite /get8 WArray_sk_bytes.initiE 1:/#. (* ... the old byte *)
    split; 1: smt().                                (* the lane bound *)
    split; 1: smt().                                (* the word counter *)
    split; 1: by [].                                (* the permuted state *)
    split.                                          (* the lanes before ... *)
    - move=> l' i hl' hi.                           (* byte i of lane l' < l *)
      have hle : (l' + 1) * spx_n <= l{hr} * spx_n by apply StdOrder.IntOrder.ler_wpmul2r; smt(). (* lies before lane l *)
      have hl4 : (l{hr} + 1) * spx_n <= 4 * spx_n by apply StdOrder.IntOrder.ler_wpmul2r; smt(). (* lane l fits *)
      have h0 : 0 <= l' * spx_n by apply StdOrder.IntOrder.mulr_ge0; smt(). (* lane l' starts at 0 or later *)
      rewrite hout 1:/#. (* the store ... *)
      rewrite (_ : !(l{hr} * spx_n + 8 * k{hr} <= l' * spx_n + i < l{hr} * spx_n + 8 * k{hr} + 8)) 1:/# /=. (* ... misses it *)
      by rewrite hprev. (* as before *)
    move=> i hi.        (* byte i of lane l *)
    have hl4 : (l{hr} + 1) * spx_n <= 4 * spx_n by apply StdOrder.IntOrder.ler_wpmul2r; smt(). (* lane l fits *)
    have h0 : 0 <= l{hr} * spx_n by apply StdOrder.IntOrder.mulr_ge0; smt(). (* lane l starts at 0 or later *)
    rewrite hout 1:/#.             (* the store *)
    case: (8 * k{hr} <= i) => hik. (* the new word or an old one *)
    - rewrite (_ : l{hr} * spx_n + 8 * k{hr} <= l{hr} * spx_n + i < l{hr} * spx_n + 8 * k{hr} + 8) 1:/# /=. (* new: inside the store *)
      by rewrite (_ : i %/ 8 = k{hr}) 1:/# (_ : i %% 8 = l{hr} * spx_n + i - (l{hr} * spx_n + 8 * k{hr})) 1:/#. (* byte i mod 8 of word k *)
    rewrite (_ : !(l{hr} * spx_n + 8 * k{hr} <= l{hr} * spx_n + i < l{hr} * spx_n + 8 * k{hr} + 8)) 1:/# /=. (* old: outside the store *)
    by rewrite hcur 1:/#.                          (* as before *)
  auto.                                            (* the word counter starts at 0 *)
  move=> &hr [#] hl0 hl1 hst hprev hl4 /=.         (* the invariant, l < 4 *)
  have hn := Wots.Hash.spx_n_cases.                          (* n is 16, 24 or 32 *)
  split; 1: smt().                                 (* the inner invariant holds at k = 0 *)
  move=> k0 out0 hk [#] _ _ _ hk1 _ hprev' hcur'.  (* the inner loop ends *)
  split; 1: smt().                                 (* the lane bound *)
  split; 1: by [].                                 (* the permuted state *)
  move=> l' i hl' hi.                              (* byte i of lane l' <= l *)
  case: (l' < l{hr}) => hll.                       (* an earlier lane ... *)
  - by rewrite hprev' 1:/#.                        (* ... as before *)
  rewrite (_ : l' = l{hr}) 1:/#.                   (* ... or lane l *)
  by rewrite hcur' 1:/#.                           (* all its n bytes *)
auto.                                              (* the lane counter starts at 0 *)
move=> &hr hst /=.                                 (* the permuted state *)
have hn := Wots.Hash.spx_n_cases.                            (* n is 16, 24 or 32 *)
split; 1: smt().                                   (* the invariant holds at l = 0 *)
move=> l0 out0 hl0 [#] _ hl4 _ hout l1 hl1.        (* the loop ends; lane l1 *)
rewrite /F Wots.Hash.p_shake /= -/spx_n Wots.Hash.shake_n.          (* F is the sponge *)
rewrite -/(Wots.Hash.x4_in _ps (kp_adrs _a _w l1) (kp_w8 _w) _x l1) -/(xk_in _ps _a _w _x l1).                 (* of the lane input *)
apply (eq_from_nth W8.zero).                       (* compare bytewise *)
- by rewrite /Wots.Hash.lane size_mkseq size_SQUEEZE1600 /#. (* both have n bytes *)
move=> i.                                          (* byte i *)
rewrite /Wots.Hash.lane size_mkseq => hi.                    (* of the n bytes *)
rewrite nth_mkseq 1:/# /= hout 1,2:/#.             (* the copied byte *)
rewrite squeeze_one_block 1,2:/#.                  (* the squeezed byte *)
by rewrite Keccak1600_updstate.stbytes_get 1:/#.   (* the same state byte *)
qed.

(* Its wrapper. *)
lemma thash_x4_kp_correct (_ps : bytes) (_a : W32.t Array8.t) (_w : W32.t Array12.t) (_x : W8.t Array_sk_bytes.t) :
  hoare [ M.thash_x4_n_kp__thash_x4 :
    to_list pkseed = _ps /\ adrs = _a /\ w67 = _w /\ in_0 = _x ==>
    forall l, 0 <= l < 4 =>
      Wots.Hash.lane res l = F R.p _ps (adrs_of (Wots.Hash.lane_adrs (kp_adrs _a _w l) (kp_w8 _w) l)) (Wots.Hash.lane _x l) ].
proof.
proc.                                            (* replace the procedure by its body *)
by call (thash_x4_kp_body_correct _ps _a _w _x). (* the one call *)
qed.

(* T_len on four lanes (t_len_x4): lane l absorbs PK.seed || ADRS_l || M_l,
   with ADRS_l = ADRS with the key pair of lane l (word 5) and M_l the
   len n-byte chain ends of lane l, over several 136-byte blocks. *)

(* len = 2 n + 3. *)
lemma spx_len_n : spx_len = 2 * spx_n + 3.
proof.
have hn := Wots.Hash.spx_n_cases. (* n is 16, 24 or 32 *)
rewrite /spx_len /spx_len1.       (* len = 8 n / 4 + 3 *)
smt().                            (* = 2 n + 3 *)
qed.

(* The message of lane l: its len n bytes of the input ... *)
op tl_m (x : W8.t Array_wots_sig4.t) (l : int) : bytes = mkseq (fun i => x.[l * wots_sig + i]) wots_sig.

(* ... the address of lane l: the key pair of lane l in word 5 ... *)
op tl_adrs (a : W32.t Array8.t) (kp : W32.t Array4.t) (l : int) : W32.t Array8.t = a.[5 <- kp.[l]].

(* ... and the sponge input of lane l, for an address A. *)
op tl_in (ps : bytes) (A : W32.t Array8.t) (x : W8.t Array_wots_sig4.t) (l : int) : bytes =
  ps ++ adrs_of A ++ tl_m x l.

(* The input has n + 32 + len n bytes ... *)
lemma size_tl_in ps A x l : size ps = spx_n => size (tl_in ps A x l) = spx_n + 32 + wots_sig.
proof.
move=> hps. (* PK.seed has n bytes *)
rewrite /tl_in !size_cat hps AdrsProps.size_adrs_of /tl_m size_mkseq. (* n + 32 + len n *)
smt(spx_len_n Wots.Hash.spx_n_cases). (* len n is positive *)
qed.

(* ... and byte j is a byte of PK.seed, of ADRS or of M_l. *)
lemma nth_tl_in ps A x l j :
  size ps = spx_n => 0 <= l < 4 => 0 <= j < spx_n + 32 + wots_sig =>
  nth W8.zero (tl_in ps A x l) j
  = if j < spx_n then nth W8.zero ps j
    else if j < spx_n + 32 then A.[(j - spx_n) %/ 4] \bits8 (3 - (j - spx_n) %% 4)
    else x.[l * wots_sig + (j - spx_n - 32)].
proof.
move=> hps hl hj.                                           (* PK.seed has n bytes; a lane; a byte *)
rewrite /tl_in nth_cat size_cat hps AdrsProps.size_adrs_of. (* in PK.seed || ADRS or in M_l? *)
case: (j < spx_n + 32) => hj1.                              (* in PK.seed || ADRS ... *)
- rewrite nth_cat hps.                                      (* ... in PK.seed or in ADRS? *)
  case: (j < spx_n) => hj2 //.                              (* PK.seed: as it is *)
  by rewrite AdrsProps.nth_adrs_of 1:/#.                    (* ADRS: big-endian words *)
rewrite /tl_m nth_mkseq 1:/#.                               (* M_l: byte j - n - 32 of lane l *)
rewrite (_ : !(j < spx_n)) 1:/# /=.                         (* not in PK.seed *)
by congr; ring.                                             (* the same index *)
qed.

(* Word i of the state of a byte list, given its eight bytes. *)
lemma b2s_word (y : bytes) (i : int) (v : W64.t) :
  0 <= i < 25 =>
  (forall b, 0 <= b < 8 => v \bits8 b = nth W8.zero y (8 * i + b)) =>
  (bytes2state y).[i] = v.
proof.
move=> hi hv.             (* a state word; the bytes of v *)
apply W8u8.wordP => b hb. (* compare byte b *)
rewrite hv 1://.          (* byte b of v *)
have := Keccak1600_updstate.stbytes_get (bytes2state y) (8 * i + b) _. (* state byte 8 i + b ... *)
- smt(). (* ... is a state byte ... *)
rewrite (_ : (8 * i + b) %/ 8 = i) 1:/# (_ : (8 * i + b) %% 8 = b) 1:/# => <-. (* ... byte b of word i *)
by rewrite -bytes2stbytesP stwordsK WArray200.get_of_list 1:/#. (* byte 8 i + b of y *)
qed.

(* The words of the first block of lane l (absorbed with no padding). *)
op tl_V (ps : bytes) (A : W32.t Array8.t) (x : W8.t Array_wots_sig4.t) (l i : int) : W64.t =
  (bytes2state (take 136 (tl_in ps A x l))).[i].

(* Words 0 .. n/8 - 1: PK.seed ... *)
lemma tlV_pk (pk : W8.t Array_spx_n.t) A x l i :
  0 <= l < 4 => 0 <= i < spx_n %/ 8 =>
  tl_V (to_list pk) A x l i = WArray_spx_n.get64 (WArray_spx_n.init8 (fun j => pk.[j])) i.
proof.
move=> hl hi.                     (* a lane; a PK.seed word *)
have hn := Wots.Hash.spx_n_cases. (* n is 16, 24 or 32 *)
have hps : size (to_list pk) = spx_n by rewrite Array_spx_n.size_to_list. (* PK.seed has n bytes *)
apply b2s_word; 1: smt(). (* bytewise *)
move=> b hb.              (* byte b *)
rewrite nth_take 1,2:/# nth_tl_in // 1:/# (_ : 8 * i + b < spx_n) 1:/# /=. (* of PK.seed *)
rewrite Wots.Hash.nth_spx_n 1:/#. (* byte 8 i + b of pk *)
rewrite /get64 /get64_direct W8u8.pack8bE 1:// W8u8.Pack.initiE 1:// /=. (* byte b of the load *)
by rewrite WArray_spx_n.initiE 1:/#. (* is byte 8 i + b of pk *)
qed.

(* Byte b of two packed 32-bit words. *)
lemma pack2_bits8 (p q : W32.t) (b : int) : 0 <= b < 8 =>
  W2u32.pack2 [p; q] \bits8 b = if b < 4 then p \bits8 b else q \bits8 (b - 4).
proof.
move=> hb.                                  (* a byte *)
apply W8.wordP => t ht.                     (* bit t of it *)
rewrite W8u8.bits8iE // W2u32.pack2wE 1:/#. (* bit 8 b + t of the pack *)
case: (b < 4) => hb4.                       (* in p or in q *)
- rewrite (_ : (b * 8 + t) %/ 32 = 0) 1:/# (_ : (b * 8 + t) %% 32 = 8 * b + t) 1:/# /= W4u8.bits8iE 1://. (* bit 8 b + t of p *)
  by congr; ring. (* the same bit *)
rewrite (_ : (b * 8 + t) %/ 32 = 1) 1:/# (_ : (b * 8 + t) %% 32 = 8 * (b - 4) + t) 1:/# /= W4u8.bits8iE 1:/#. (* bit 8 (b - 4) + t of q *)
by congr; ring. (* the same bit *)
qed.

(* ... words n/8 .. n/8 + 3: ADRS, two byte-swapped words each ... *)
lemma tlV_adrs ps (A : W32.t Array8.t) x l k :
  size ps = spx_n => 0 <= l < 4 => 0 <= k < 4 =>
  tl_V ps A x l (spx_n %/ 8 + k) = W2u32.pack2 [BSWAP_32 A.[2 * k]; BSWAP_32 A.[2 * k + 1]].
proof.
move=> hps hl hk.                          (* PK.seed has n bytes; a lane; an ADRS qword *)
have hn := Wots.Hash.spx_n_cases.          (* n is 16, 24 or 32 *)
have hw := spx_len_n.                      (* len = 2 n + 3 *)
apply b2s_word; 1: smt().                  (* bytewise *)
move=> b hb.                               (* byte b *)
rewrite nth_take 1,2:/# nth_tl_in // 1:/#. (* a byte of the input *)
rewrite (_ : !(8 * (spx_n %/ 8 + k) + b < spx_n)) 1:/# (_ : 8 * (spx_n %/ 8 + k) + b < spx_n + 32) 1:/# /=. (* of ADRS *)
rewrite pack2_bits8 1://.     (* of word 2 k or 2 k + 1 *)
case: (b < 4) => hb4.         (* word 2 k ... *)
- rewrite bswap32_bits8 1:/#. (* ... byte-swapped *)
  by congr; smt().            (* the same byte *)
rewrite bswap32_bits8 1:/#.   (* word 2 k + 1, byte-swapped *)
by congr; smt().              (* the same byte *)
qed.

(* ... words n/8 + 4 .. 16: the first message bytes ... *)
lemma tlV_msg ps (A : W32.t Array8.t) x l k :
  size ps = spx_n => 0 <= l < 4 => 0 <= k < (136 - spx_n - 32) %/ 8 =>
  tl_V ps A x l (spx_n %/ 8 + 4 + k)
  = WArray_wots_sig4.get64_direct (WArray_wots_sig4.init8 (fun i => x.[i])) (l * (spx_len * spx_n) + 8 * k).
proof.
move=> hps hl hk.                          (* PK.seed has n bytes; a lane; a message word *)
have hn := Wots.Hash.spx_n_cases.          (* n is 16, 24 or 32 *)
have hw := spx_len_n.                      (* len = 2 n + 3 *)
apply b2s_word; 1: smt().                  (* bytewise *)
move=> b hb.                               (* byte b *)
rewrite nth_take 1,2:/# nth_tl_in // 1:/#. (* a byte of the input *)
rewrite (_ : !(8 * (spx_n %/ 8 + 4 + k) + b < spx_n)) 1:/# (_ : !(8 * (spx_n %/ 8 + 4 + k) + b < spx_n + 32)) 1:/# /=. (* of M_l *)
rewrite /get64_direct W8u8.pack8bE 1:// W8u8.Pack.initiE 1:// /=. (* byte b of the load *)
rewrite WArray_wots_sig4.initiE 1:/# /=. (* a byte of x *)
by congr; smt().                         (* the same byte *)
qed.

(* ... and words 17 .. 24 are zero. *)
lemma tlV_zero ps (A : W32.t Array8.t) x l i :
  size ps = spx_n => 0 <= l < 4 => 17 <= i < 25 =>
  tl_V ps A x l i = W64.zero.
proof.
move=> hps hl hi.                     (* PK.seed has n bytes; a lane; a word past the block *)
apply b2s_word; 1: smt().             (* bytewise *)
move=> b hb.                          (* byte b *)
rewrite W8u8.get_zero nth_default //. (* past the 136 bytes *)
smt(size_take size_ge0).              (* of the block *)
qed.

(* Writing 32 bits of the 4-way state: half q mod 2 of word q / 8 of
   lane q / 2 mod 4. *)
lemma st4x_get_set32 (st : W256.t Array25.t) (q : int) (v : W32.t) (k : int) :
  0 <= q < 200 => 0 <= k < 4 =>
  Keccak1600_avx2x4.st4x_get (Array25.init (WArray800.get256 (WArray800.set32 (WArray800.init256 (fun i => st.[i])) q v))) k
  = if (q %/ 2) %% 4 = k
    then (Keccak1600_avx2x4.st4x_get st k).[q %/ 8 <-
           if q %% 2 = 0 then W2u32.pack2 [v; (Keccak1600_avx2x4.st4x_get st k).[q %/ 8] \bits32 1]
           else W2u32.pack2 [(Keccak1600_avx2x4.st4x_get st k).[q %/ 8] \bits32 0; v]]
    else Keccak1600_avx2x4.st4x_get st k.
proof.
move=> hq hk.                                                    (* a 32-bit slot; a lane *)
rewrite Array25.tP => i hi.                                      (* word i *)
rewrite Keccak1600_avx2x4.st4x_getiE // Array25.initiE //=.      (* lane k of state word i *)
apply W64.wordP => b hb.                                         (* bit b *)
rewrite W4u64.bits64iE // WArray800.get256E W32u8.pack32wE 1:/#. (* a bit of the byte view *)
rewrite W32u8.Pack.initiE 1:/# /= WArray800.set32E.              (* the byte after the write *)
rewrite WArray800.initiE 1:/# /=.                                (* a byte of the 800 *)
case: ((q %/ 2) %% 4 = k /\ i = q %/ 8) => [[hqk ->]|C].         (* the written word or not *)
- rewrite hqk /= Array25.get_setE 1:/# /=.                       (* the written word *)
  case: (q %% 2 = 0) => hq2.                                     (* the low half ... *)
  + rewrite W2u32.pack2wE 1:/#.                                  (* ... a bit of the pack *)
    case: (b < 32) => hb32.                                      (* in the low half *)
    * rewrite (_ : 4 * q <= 32 * (q %/ 8) + (k * 64 + b) %/ 8 < 4 * q + 4) 1:/# /=. (* a written byte *)
      rewrite (_ : b %/ 32 = 0) 1:/# /= W4u8.bits8iE 1:/#. (* of v *)
      by congr; smt().                                     (* the same bit *)
    rewrite (_ : !(4 * q <= 32 * (q %/ 8) + (k * 64 + b) %/ 8 < 4 * q + 4)) 1:/# /=. (* the high half: kept *)
    rewrite (_ : b %/ 32 = 1) 1:/# /= W2u32.bits32iE 1:/# Keccak1600_avx2x4.st4x_getiE 1,2:/# W4u64.bits64iE 1:/#. (* the old bit *)
    rewrite WArray800.initiE 1:/# /= W32u8.bits8iE 1:/#. (* of the byte view *)
    by congr; smt().                                     (* the same bit *)
  rewrite W2u32.pack2wE 1:/#.                            (* the high half: a bit of the pack *)
  case: (b < 32) => hb32.                                (* in the low half *)
  * rewrite (_ : !(4 * q <= 32 * (q %/ 8) + (k * 64 + b) %/ 8 < 4 * q + 4)) 1:/# /=. (* kept *)
    rewrite (_ : b %/ 32 = 0) 1:/# /= W2u32.bits32iE 1:/# Keccak1600_avx2x4.st4x_getiE 1,2:/# W4u64.bits64iE 1:/#. (* the old bit *)
    rewrite WArray800.initiE 1:/# /= W32u8.bits8iE 1:/#. (* of the byte view *)
    by congr; smt().                                     (* the same bit *)
  rewrite (_ : 4 * q <= 32 * (q %/ 8) + (k * 64 + b) %/ 8 < 4 * q + 4) 1:/# /=. (* a written byte *)
  rewrite (_ : b %/ 32 = 1) 1:/# /= W4u8.bits8iE 1:/#. (* of v *)
  by congr; smt().                                     (* the same bit *)
rewrite (_ : !(4 * q <= 32 * i + (k * 64 + b) %/ 8 < 4 * q + 4)) 1:/# /=. (* another word: kept *)
rewrite WArray800.initiE 1:/# /= W32u8.bits8iE 1:/#.       (* the old byte *)
case: ((q %/ 2) %% 4 = k) => hqk /=.                       (* the written lane, another word ... *)
- rewrite Array25.get_setE 1:/# (_ : i <> q %/ 8) 1:/# /=. (* ... unchanged *)
  rewrite Keccak1600_avx2x4.st4x_getiE 1,2:/# W4u64.bits64iE 1:/#. (* the old bit *)
  by congr; smt().                                               (* the same bit *)
rewrite Keccak1600_avx2x4.st4x_getiE 1,2:/# W4u64.bits64iE 1:/#. (* another lane: the old bit *)
by congr; smt().                                                 (* the same bit *)
qed.

(* ... and writing 64 bits (set64 by word index). *)
lemma st4x_get_set64i (st : W256.t Array25.t) (q : int) (v : W64.t) (k : int) :
  0 <= q < 100 => 0 <= k < 4 =>
  Keccak1600_avx2x4.st4x_get (Array25.init (fun i => WArray800.get256 (WArray800.set64 (WArray800.init256 (fun i => st.[i])) q v) i)) k
  = if q %% 4 = k then (Keccak1600_avx2x4.st4x_get st k).[q %/ 4 <- v] else Keccak1600_avx2x4.st4x_get st k.
proof.
move=> hq hk.                                            (* a word slot; a lane *)
exact (Keccak1600_avx2x4.st4x_get_set64 st q v k hq hk). (* set64 at 8 q (fips202) *)
qed.

(* The first block, as it is built: word i of lane l is written (wr l i)
   with its value (tl_val), or still zero. Before the key pair of lane l is
   written (kd l), word n/8 + 2 holds ADRS words 4 and 5. *)
op tl_val (ps : bytes) (a : W32.t Array8.t) (kp : W32.t Array4.t) (x : W8.t Array_wots_sig4.t) (kd : bool) (l i : int) : W64.t =
  if i = spx_n %/ 8 + 2 /\ !kd then W2u32.pack2 [BSWAP_32 a.[4]; BSWAP_32 a.[5]] else tl_V ps (tl_adrs a kp l) x l i.

op tl_ok (ps : bytes) (a : W32.t Array8.t) (kp : W32.t Array4.t) (x : W8.t Array_wots_sig4.t) (st : W256.t Array25.t)
         (kd : int -> bool) (wr : int -> int -> bool) =
  forall l i, 0 <= l < 4 => 0 <= i < 25 =>
    (Keccak1600_avx2x4.st4x_get st l).[i] = if wr l i then tl_val ps a kp x (kd l) l i else W64.zero.

(* Writing a word with its value ... *)
lemma tl_ok_set64 ps a kp x (st : W256.t Array25.t) kd wr wr' (q : int) (v : W64.t) :
  0 <= q < 100 =>
  tl_ok ps a kp x st kd wr =>
  v = tl_val ps a kp x (kd (q %% 4)) (q %% 4) (q %/ 4) =>
  (forall l i, 0 <= l < 4 => 0 <= i < 25 => wr' l i = (wr l i \/ (l = q %% 4 /\ i = q %/ 4))) =>
  tl_ok ps a kp x (Array25.init (fun i => WArray800.get256 (WArray800.set64 (WArray800.init256 (fun i => st.[i])) q v) i)) kd wr'.
proof.
move=> hq hok hv hwr l i hl hi.            (* a lane, a word *)
rewrite st4x_get_set64i 1,2:// hwr 1,2://. (* after the write *)
case: (q %% 4 = l) => hql.                 (* the written lane ... *)
- rewrite Array25.get_setE 1:/#.           (* ... the written word or not *)
  case: (i = q %/ 4) => hiq.               (* the written word *)
  + by rewrite /= hv hql hiq.              (* has its value *)
  by rewrite /= hok 1,2:// /#.             (* another word: as before *)
by rewrite hok 1,2:// /#.                  (* another lane: as before *)
qed.

(* ... writing both halves of an ADRS word ... *)
lemma tl_ok_set32x2 ps a kp x (st : W256.t Array25.t) kd wr wr' (w l0 : int) (u v : W32.t) :
  0 <= w < 25 => 0 <= l0 < 4 =>
  tl_ok ps a kp x st kd wr =>
  W2u32.pack2 [u; v] = tl_val ps a kp x (kd l0) l0 w =>
  (forall l i, 0 <= l < 4 => 0 <= i < 25 => wr' l i = (wr l i \/ (l = l0 /\ i = w))) =>
  tl_ok ps a kp x
    (Array25.init (fun i => WArray800.get256 (WArray800.set32 (WArray800.init256 (fun i =>
      (Array25.init (fun i => WArray800.get256 (WArray800.set32 (WArray800.init256 (fun i => st.[i])) (2 * (4 * w + l0)) u) i)).[i]))
      (2 * (4 * w + l0) + 1) v) i)) kd wr'.
proof.
move=> hw hl0 hok hv hwr l i hl hi. (* a lane, a word *)
have := st4x_get_set32 (Array25.init (fun i => WArray800.get256 (WArray800.set32 (WArray800.init256 (fun i => st.[i])) (2 * (4 * w + l0)) u) i)) (2 * (4 * w + l0) + 1) v l _ hl; 1: smt(). (* the high half *)
move=> ->.                                                       (* after the second write *)
have := st4x_get_set32 st (2 * (4 * w + l0)) u l _ hl; 1: smt(). (* the low half *)
move=> h1.                                                       (* after the first write *)
rewrite hwr 1,2://.                                              (* the words written now *)
rewrite (_ : (2 * (4 * w + l0) + 1) %/ 2 %% 4 = l0) 1:/# (_ : (2 * (4 * w + l0) + 1) %/ 8 = w) 1:/# (_ : (2 * (4 * w + l0) + 1) %% 2 = 1) 1:/# /=. (* lane l0, word w, high half *)
rewrite (_ : (2 * (4 * w + l0)) %/ 2 %% 4 = l0) 1:/# (_ : (2 * (4 * w + l0)) %/ 8 = w) 1:/# (_ : (2 * (4 * w + l0)) %% 2 = 0) 1:/# /= in h1. (* lane l0, word w, low half *)
case: (l0 = l) => hll.                                   (* the written lane ... *)
- rewrite h1 hll /=.                                     (* ... after both writes *)
  case: (i = w) => hiw.                                  (* the written word *)
  + rewrite hiw !Array25.get_setE 1,2:// /=.             (* is pack2 [u; v] *)
    rewrite -hll -hv.                                    (* its value *)
    by congr; congr; rewrite W2u32.Pack.of_listK.        (* the low half is u *)
  rewrite !Array25.get_setE 1,2:// hiw /= hok 1,2:// /#. (* another word: as before *)
rewrite h1 hll /= hok 1,2:// /#.                         (* another lane: as before *)
qed.

(* ... and writing the key pair of lane l0 into the high half of word n/8 + 2. *)
lemma tl_ok_setkp ps a kp x (st : W256.t Array25.t) kd kd' wr (l0 : int) :
  size ps = spx_n => 0 <= l0 < 4 =>
  tl_ok ps a kp x st kd wr => wr l0 (spx_n %/ 8 + 2) => !kd l0 =>
  (forall l, kd' l = (kd l \/ l = l0)) =>
  tl_ok ps a kp x
    (Array25.init (fun i => WArray800.get256 (WArray800.set32 (WArray800.init256 (fun i => st.[i]))
      (2 * (4 * (spx_n %/ 8 + 2) + l0) + 1) (BSWAP_32 kp.[l0])) i)) kd' wr.
proof.
move=> hps hl0 hok hwr hkd hkd' l i hl hi. (* a lane, a word *)
have hn := Wots.Hash.spx_n_cases.          (* n is 16, 24 or 32 *)
rewrite st4x_get_set32 1:/# 1://.          (* after the write *)
rewrite (_ : (2 * (4 * (spx_n %/ 8 + 2) + l0) + 1) %/ 2 %% 4 = l0) 1:/# (_ : (2 * (4 * (spx_n %/ 8 + 2) + l0) + 1) %/ 8 = spx_n %/ 8 + 2) 1:/#
        (_ : (2 * (4 * (spx_n %/ 8 + 2) + l0) + 1) %% 2 = 1) 1:/# /=. (* lane l0, word n/8 + 2, high half *)
case: (l0 = l) => hll.                                       (* the written lane ... *)
- rewrite -hll /= Array25.get_setE 1:/#.                     (* ... the written word or not *)
  case: (i = spx_n %/ 8 + 2) => hi2.                         (* the written word *)
  + rewrite hi2 /= hwr /tl_val hkd' /= tlV_adrs 1,2:// 1:/#. (* is ADRS_l qword 2 *)
    rewrite hok 1,2:/# hwr /tl_val hkd /=.                   (* the low half was ADRS word 4 *)
    rewrite /tl_adrs !Array8.get_setE 1..2:/# /=.            (* word 5 of ADRS_l is the key pair *)
    by [].                                                   (* the same word *)
  rewrite /= hok 1,2:// /tl_val hkd' /=.                     (* another word ... *)
  by rewrite hi2 /=.                                         (* ... as before *)
rewrite hok 1,2:// /tl_val hkd'.                             (* another lane: as before *)
by rewrite (_ : (l = l0) = false) 1:/#.                      (* its key pair is not written now *)
qed.

(* With words 0 .. 16 written and every key pair, lane l is the first block. *)
lemma tl_ok_block ps a kp x (st : W256.t Array25.t) kd wr l :
  size ps = spx_n => 0 <= l < 4 =>
  tl_ok ps a kp x st kd wr => kd l => (forall i, 0 <= i < 17 => wr l i) =>
  Keccak1600_avx2x4.st4x_get st l = bytes2state (take 136 (tl_in ps (tl_adrs a kp l) x l)).
proof.
move=> hps hl hok hkd hwr.                                       (* lane l *)
rewrite Array25.tP => i hi.                                      (* word i *)
rewrite hok 1,2://.                                              (* as built *)
case: (i < 17) => hi17.                                          (* a block word ... *)
- by rewrite hwr 1:/# /tl_val hkd.                               (* ... has its value *)
rewrite -/(tl_V ps (tl_adrs a kp l) x l i) tlV_zero 1,2:// 1:/#. (* past the block: zero *)
by case: (wr l i) => // _; rewrite /tl_val hkd /= tlV_zero 1,2:// /#. (* written or not *)
qed.

(* The first permutation: the absorb of the first block. *)
lemma pabsorb_first (m : bytes) : 136 <= size m =>
  pabsorb_spec 136 (take 136 m) (keccak_f1600_op (bytes2state (take 136 m))).
proof.
move=> hm.                                       (* at least a block *)
have h0 : pabsorb_spec 136 ([] ++ take 0 m) st0. (* nothing absorbed: the zero state *)
- rewrite /pabsorb_spec /= take0.                (* the empty list *)
  rewrite chunk0 // chunkremains_small // /stateabsorb_iblocks /= bytes2state0 addstate_st0. (* no block, no rest *)
  done.                                                 (* the zero state *)
have := pabsorb_fill 136 [] m 0 st0 _ _ h0; 1,2: smt(). (* fill the first block (fips202) *)
rewrite /= drop0.                                       (* its 136 bytes *)
rewrite addstate_st0 (_ : u8zeros 0 = []) 1:nseq0 // /= -nseq1 bytes2state_zext. (* into the zero state *)
done. (* the same state *)
qed.

(* A partial absorb is PABSORB1600. *)
lemma pabsorbE (r8 : int) (m : bytes) (s : state) : pabsorb_spec r8 m s => s = PABSORB1600 r8 m.
proof.
by rewrite /pabsorb_spec /PABSORB1600 /stateabsorb => [[_ ->]]. (* by definition *)
qed.

(* Word k of the block at byte K of lane l's input: bytes of M_l. *)
lemma tl_blkword ps (A : W32.t Array8.t) x l K k :
  size ps = spx_n => 0 <= l < 4 => spx_n + 32 <= K => 0 <= k => K + 8 * k + 8 <= spx_n + 32 + wots_sig => 8 * k + 8 <= 136 =>
  (bytes2state (take 136 (drop K (tl_in ps A x l)))).[k]
  = WArray_wots_sig4.get64_direct (WArray_wots_sig4.init8 (fun i => x.[i])) (l * (spx_len * spx_n) + (K - spx_n - 32) + 8 * k).
proof.
move=> hps hl hK hk0 hk hk1.                               (* a lane; a block in M_l; a word of it *)
have hn := Wots.Hash.spx_n_cases.                          (* n is 16, 24 or 32 *)
have hw := spx_len_n.                                      (* len = 2 n + 3 *)
apply b2s_word; 1: smt().                                  (* bytewise *)
move=> b hb.                                               (* byte b *)
rewrite nth_take 1,2:/# nth_drop 1,2:/# nth_tl_in // 1:/#. (* a byte of the input *)
rewrite (_ : !(K + (8 * k + b) < spx_n)) 1:/# (_ : !(K + (8 * k + b) < spx_n + 32)) 1:/# /=. (* of M_l *)
rewrite /get64_direct W8u8.pack8bE 1:// W8u8.Pack.initiE 1:// /=. (* byte b of the load *)
rewrite WArray_wots_sig4.initiE 1:/# /=. (* a byte of x *)
by congr; smt().                         (* the same byte *)
qed.

(* A block XORed in: word i of lane l is (wr l i) P l XOR B l, or still P l. *)
op xo_ok (st : W256.t Array25.t) (P B : int -> state) (wr : int -> int -> bool) =
  forall l i, 0 <= l < 4 => 0 <= i < 25 =>
    (Keccak1600_avx2x4.st4x_get st l).[i] = if wr l i then (P l).[i] `^` (B l).[i] else (P l).[i].

(* Writing a word with its XOR ... *)
lemma xo_ok_set64 (st : W256.t Array25.t) P B wr wr' (q : int) (v : W64.t) :
  0 <= q < 100 =>
  xo_ok st P B wr =>
  v = (P (q %% 4)).[q %/ 4] `^` (B (q %% 4)).[q %/ 4] =>
  (forall l i, 0 <= l < 4 => 0 <= i < 25 => wr' l i = (wr l i \/ (l = q %% 4 /\ i = q %/ 4))) =>
  xo_ok (Array25.init (fun i => WArray800.get256 (WArray800.set64 (WArray800.init256 (fun i => st.[i])) q v) i)) P B wr'.
proof.
move=> hq hok hv hwr l i hl hi.            (* a lane, a word *)
rewrite st4x_get_set64i 1,2:// hwr 1,2://. (* after the write *)
case: (q %% 4 = l) => hql.                 (* the written lane ... *)
- rewrite Array25.get_setE 1:/#.           (* ... the written word or not *)
  case: (i = q %/ 4) => hiq.               (* the written word *)
  + by rewrite /= hv hql hiq.              (* has its XOR *)
  by rewrite /= hok 1,2:// /#.             (* another word: as before *)
by rewrite hok 1,2:// /#.                  (* another lane: as before *)
qed.

(* ... reading a word not yet written gives that of P ... *)
lemma xo_ok_get (st : W256.t Array25.t) P B wr l k :
  0 <= l < 4 => 0 <= k < 25 => xo_ok st P B wr => !wr l k =>
  WArray800.get64 (WArray800.init256 (fun i => st.[i])) (4 * k + l) = (P l).[k].
proof.
move=> hl hk hok hwr. (* a lane; a word not written *)
have := Keccak1600_avx2x4.get64_init256 st (4 * k + l) _; 1: smt(). (* the 64-bit read ... *)
move=> ->. (* ... is a lane of a state word *)
rewrite (_ : (4 * k + l) %/ 4 = k) 1:/# (_ : (4 * k + l) %% 4 = l) 1:/#. (* lane l of word k *)
by rewrite -Keccak1600_avx2x4.st4x_getiE 1,2:// hok 1,2:// hwr. (* that of P *)
qed.

(* ... words 17 .. 24 of a block are zero ... *)
lemma b2s_take136_hi (y : bytes) (i : int) : 17 <= i < 25 => (bytes2state (take 136 y)).[i] = W64.zero.
proof.
move=> hi.                            (* past the block *)
apply b2s_word; 1: smt().             (* bytewise *)
move=> b hb.                          (* byte b *)
rewrite W8u8.get_zero nth_default //. (* past the 136 bytes *)
smt(size_take size_ge0).              (* of the block *)
qed.

(* ... so with words 0 .. 16 written, lane l is P l with the block added. *)
lemma xo_ok_end (st : W256.t Array25.t) P (y : int -> bytes) wr l :
  0 <= l < 4 => xo_ok st P (fun l => bytes2state (take 136 (y l))) wr => (forall i, 0 <= i < 17 => wr l i) =>
  Keccak1600_avx2x4.st4x_get st l = addstate (P l) (bytes2state (take 136 (y l))).
proof.
move=> hl hok hwr.                                   (* lane l *)
rewrite Array25.tP => i hi.                          (* word i *)
rewrite hok 1,2:// /addstate Array25.initiE 1:// /=. (* as built *)
case: (i < 17) => hi17.                              (* a block word ... *)
- rewrite hwr 1:/# /= /init_25_64.                   (* ... written *)
  by rewrite Array25.initiE 1:// /= /bytes2state Array25.get_of_list. (* the same XOR *)
rewrite /init_25_64 Array25.initiE 1:// /= b2s_take136_hi 1:/# W64.xorw0. (* past the block: P l *)
have := b2s_take136_hi (y l) i _; 1: smt().          (* and zero in the block state *)
rewrite /bytes2state Array25.get_of_list 1:// => ->. (* in the block state *)
by rewrite W64.xorw0; case: (wr l i).                (* XOR zero *)
qed.

(* The last padding: flipping bit 63 is XOR with 2^63 ... *)
lemma xorbit63 (w : W64.t) : u64_xorbit 63 w = w `^` W64.of_int 9223372036854775808.
proof.
by circuit. (* bit by bit *)
qed.

(* ... the trail byte 0x1F is byte 0 of the word 31 ... *)
lemma of31_bits8 (b : int) : 0 <= b < 8 => W64.of_int 31 \bits8 b = if b = 0 then W8.of_int 31 else W8.zero.
proof.
move=> hb.                               (* a byte of the word *)
have : b \in iota_ 0 8 by smt(mem_iota). (* one of the 8 bytes *)
move: b hb => b _.                       (* forget the bounds *)
move: b.                                 (* for all b in the list *)
apply/List.allP.                         (* check every listed b *)
rewrite -iotaredE /=.                    (* the 8 values of b *)
by circuit.                              (* bit by bit *)
qed.

(* ... so the trail byte after R zero bytes (R a multiple of 8) is word R/8 = 31 ... *)
lemma b2s_trail (R : int) (i : int) : 0 <= R => R %% 8 = 0 => R < 128 => 0 <= i < 25 =>
  (bytes2state (u8zeros R ++ [W8.of_int 31])).[i] = if i = R %/ 8 then W64.of_int 31 else W64.zero.
proof.
move=> hR0 hR8 hR hi.                                     (* R bytes; a word *)
apply b2s_word; 1: smt().                                 (* bytewise *)
move=> b hb.                                              (* byte b *)
rewrite nth_cat size_nseq (_ : max 0 R = R) 1:/#.         (* in the zeros or the trail byte *)
case: (i = R %/ 8) => hiR.                                (* word R/8 ... *)
- rewrite (_ : !(8 * i + b < R)) 1:/# /= of31_bits8 1://. (* ... byte b of 31 *)
  case: (b = 0) => hb0.                                   (* byte 0 ... *)
  + by rewrite hb0 /= (_ : 8 * i - R = 0) 1:/#.           (* ... is the trail byte *)
  by rewrite (_ : 8 * i + b - R <> 0) 1:/#.               (* the others are zero *)
rewrite W8u8.get_zero.                                    (* another word: zero *)
case: (8 * i + b < R) => hlt.                             (* in the zeros ... *)
- by rewrite nth_nseq 1:/#.                               (* ... zero *)
by rewrite (_ : 8 * i + b - R <> 0) 1:/#.                 (* past the trail byte: zero *)
qed.

(* ... and the two XORs of the code are addratebit of the padded block. *)
lemma pad_lane (P : state) (d : bytes) : size d %% 8 = 0 => size d < 128 =>
  let s = addstate P (bytes2state d) in
  s.[size d %/ 8 <- s.[size d %/ 8] `^` W64.of_int 31].[16 <-
     s.[size d %/ 8 <- s.[size d %/ 8] `^` W64.of_int 31].[16] `^` W64.of_int 9223372036854775808]
  = addratebit 136 (addstate P (bytes2state (d ++ [W8.of_int 31]))).
proof.
move=> hd8 hd /=.                                  (* the last block d: whole words, before word 16 *)
rewrite bytes2state_cat.                           (* d, then the trail byte *)
rewrite /addratebit -addratebitE 1:// /= xorbit63. (* the rate bit: XOR into word 16 *)
rewrite Array25.tP => i hi.                        (* word i *)
rewrite !Array25.get_set_if.                       (* the two writes *)
have hA : forall (X Y : state) j, 0 <= j < 25 => (addstate X Y).[j] = X.[j] `^` Y.[j]. (* addstate wordwise *)
- by move=> X Y j hj; rewrite /addstate /init_25_64 Array25.initiE. (* by definition *)
have hR : 0 <= size d %/ 8 < 16 by smt(size_ge0). (* the trail word is before word 16 *)
case: (i = 16) => h16.                            (* word 16 ... *)
- rewrite h16 /= (_ : 16 <> size d %/ 8) 1:/# /=. (* ... gets the rate bit *)
  by rewrite !hA // b2s_trail 1:size_ge0 1..3:/# (_ : 16 <> size d %/ 8) 1:/# /=. (* and no trail byte *)
rewrite /=.                                                    (* not word 16 *)
case: (i = size d %/ 8) => hiR.                                (* the trail word ... *)
- rewrite hiR /= (_ : 0 <= size d %/ 8 < 25) 1:/# /=.          (* ... gets 31 *)
  rewrite !hA 1..3:/# b2s_trail 1:size_ge0 1..3:/# /=.         (* the trail byte *)
  by rewrite W64.xorwA.                                        (* the same XOR *)
by rewrite /= !hA 1..3:/# b2s_trail 1:size_ge0 1..3:/# hiR /=. (* other words: unchanged *)
qed.

(* PABSORB1600 is a partial absorb ... *)
lemma pabsorbI (m : bytes) : pabsorb_spec 136 m (PABSORB1600 136 m).
proof.
by rewrite /pabsorb_spec /PABSORB1600 /stateabsorb. (* by definition *)
qed.

(* ... absorbing one more whole block and permuting extends it ... *)
lemma blk_step (m : bytes) (K : int) : 0 <= K => K %% 136 = 0 => K + 136 <= size m =>
  keccak_f1600_op (addstate (PABSORB1600 136 (take K m)) (bytes2state (take 136 (drop K m))))
  = PABSORB1600 136 (take (K + 136) m).
proof.
move=> hK0 hK hKm. (* K bytes absorbed, a block boundary; a whole block follows *)
have h0 : pabsorb_spec 136 ([] ++ take K m) (PABSORB1600 136 (take K m)) by rewrite /= pabsorbI. (* the first K bytes *)
have := pabsorb_fill 136 [] m K _ _ _ h0; 1,2: smt(). (* fill the next block (fips202) *)
rewrite /= hK /= (_ : u8zeros 0 = []) 1:nseq0 // /= -nseq1 bytes2state_zext. (* at offset 0, no trailing zero *)
by move=> /pabsorbE. (* is PABSORB1600 of K + 136 bytes *)
qed.

(* ... and the padded rest closes the absorb. *)
lemma last_step (m : bytes) (K : int) : 0 <= K => K %% 136 = 0 => K <= size m => size m - K < 136 =>
  addratebit 136 (addstate (PABSORB1600 136 (take K m)) (bytes2state (drop K m ++ [W8.of_int 31])))
  = ABSORB1600 (W8.of_int 31) 136 m.
proof.
move=> hK0 hK hKm hrem. (* K bytes absorbed, a block boundary; less than a block left *)
have h0 : pabsorb_spec 136 ([] ++ take K m) (PABSORB1600 136 (take K m)) by rewrite /= pabsorbI. (* the first K bytes *)
have [h1 _] := pabsorb_last 136 [] m K (PABSORB1600 136 (take K m)) 31 _ _ h0; 1,2: smt(). (* the last block (fips202) *)
have := h1 _; 1: done.                            (* with the trail byte 0x1F *)
by rewrite /= hK /= (_ : u8zeros 0 = []) 1:nseq0. (* at offset 0 *)
qed.

(* The sizes for each n: len n is 560, 1224 or 2144 bytes ... *)
lemma tl_cases :
  (spx_n = 16 /\ spx_len * spx_n = 560) \/ (spx_n = 24 /\ spx_len * spx_n = 1224) \/ (spx_n = 32 /\ spx_len * spx_n = 2144).
proof.
have := Wots.Hash.spx_n_cases.          (* n is 16, 24 or 32 *)
by rewrite spx_len_n; move=> [|[|]] ->. (* len n for each *)
qed.

(* ... and wots_sig is len n. *)
lemma tl_wsig : wots_sig = spx_len * spx_n.
proof.
by rewrite /wots_sig. (* by definition *)
qed.

(* A state whose unwritten words of B are zero is P XOR B. *)
lemma xo_ok_end0 (st : W256.t Array25.t) P B wr l :
  0 <= l < 4 => xo_ok st P B wr => (forall i, 0 <= i < 25 => !wr l i => (B l).[i] = W64.zero) =>
  Keccak1600_avx2x4.st4x_get st l = addstate (P l) (B l).
proof.
move=> hl hok hz.                                                (* lane l *)
rewrite Array25.tP => i hi.                                      (* word i *)
rewrite hok 1,2:// /addstate /init_25_64 Array25.initiE 1:// /=. (* as built *)
case: (wr l i) => // hw.                                         (* written: the XOR *)
by rewrite hz // W64.xorw0.                                      (* unwritten: XOR zero *)
qed.

(* Words past the bytes of a short list are zero. *)
lemma b2s_short_hi (y : bytes) (i : int) : 0 <= i < 25 => size y <= 8 * i => (bytes2state y).[i] = W64.zero.
proof.
move=> hi hy.                                   (* past the list *)
apply b2s_word; 1: smt().                       (* bytewise *)
move=> b hb.                                    (* byte b *)
by rewrite W8u8.get_zero nth_default //; smt(). (* past the list *)
qed.

(* Correctness: lane l of the output is T_l(PK.seed, ADRS_l, M_l). *)
lemma t_len_x4_correct (_ps : bytes) (_a : W32.t Array8.t) (_kp : W32.t Array4.t) (_x : W8.t Array_wots_sig4.t) :
  hoare [ M.t_len_x4 :
    to_list pkseed = _ps /\ adrs = _a /\ kp = _kp /\ in_0 = _x ==>
    forall l, 0 <= l < 4 => Wots.Hash.lane res l = T_l R.p _ps (adrs_of (tl_adrs _a _kp l)) (tl_m _x l) ].
proof.
proc. (* replace the procedure by its body *)
seq 4 : (to_list pkseed = _ps /\ adrs = _a /\ kp = _kp /\ in_0 = _x /\ size _ps = spx_n
         /\ tl_ok _ps _a _kp _x st (fun _ => false) (fun _ _ => false)). (* the zero state: nothing written *)
- while (to_list pkseed = _ps /\ adrs = _a /\ kp = _kp /\ in_0 = _x /\ 0 <= k <= 25
         /\ zero = W256.of_int 0 /\ forall i, 0 <= i < k => st.[i] = W256.of_int 0). (* words below k are zero *)
  + auto => &hr [#] hps ha hkp hx hk0 hk1 hz hst hk /=. (* one word *)
    do 4! (split; 1: smt()).                            (* the frame *)
    do 2! (split; 1: smt()).                            (* the bounds of k, the zero vector *)
    move=> i hi.                                        (* a word below k + 1 *)
    rewrite Array25.get_setE 1:/#.                      (* the new word or an old one *)
    case: (i = k{hr}) => hik /=.                        (* the new word ... *)
    * by rewrite hz.                                    (* ... is zero *)
    by rewrite hst /#.                                  (* an old word: zero *)
  auto => &hr [#] hps ha hkp hx /=.                     (* the start *)
  split; 1: smt().                                      (* the invariant at k = 0 *)
  move=> k0 st0 hk [#] _ _ _ _ hk0 hk1 hst.             (* the loop ends *)
  do 4! (split; 1: smt()).                              (* the frame *)
  split; 1: by rewrite -hps Array_spx_n.size_to_list.   (* PK.seed has n bytes *)
  move=> l i hl hi /=.                                  (* a lane, a word *)
  by rewrite Keccak1600_avx2x4.st4x_getiE 1,2:// hst 1:/# zero256_bits64. (* is zero *)
seq 3 : (to_list pkseed = _ps /\ adrs = _a /\ kp = _kp /\ in_0 = _x /\ size _ps = spx_n
         /\ tl_ok _ps _a _kp _x st (fun _ => false) (fun _ i => i < spx_n %/ 8)). (* the PK.seed words *)
- while (to_list pkseed = _ps /\ adrs = _a /\ kp = _kp /\ in_0 = _x /\ size _ps = spx_n
         /\ inc = spx_n %/ 8 /\ 0 <= k <= inc
         /\ tl_ok _ps _a _kp _x st (fun _ => false) (fun _ i => i < k)). (* words below k written *)
  + wp. (* the word counter *)
    while (to_list pkseed = _ps /\ adrs = _a /\ kp = _kp /\ in_0 = _x /\ size _ps = spx_n
         /\ inc = spx_n %/ 8 /\ 0 <= k < inc /\ 0 <= l <= 4
         /\ t = WArray_spx_n.get64 (WArray_spx_n.init8 (fun i => pkseed.[i])) k
         /\ tl_ok _ps _a _kp _x st (fun _ => false) (fun l' i => i < k \/ i = k /\ l' < l)). (* and word k in lanes below l *)
    * auto => &hr [#] hps ha hkp hx hsz hinc hk0 hk1 hl0 hl1 ht hok hl /=. (* one lane *)
      have hn := Wots.Hash.spx_n_cases. (* n is 16, 24 or 32 *)
      do !(split; 1: smt()).            (* the frame and bounds *)
      apply (tl_ok_set64 _ _ _ _ _ _ (fun l' i => i < k{hr} \/ i = k{hr} /\ l' < l{hr})); 1: smt(). (* word k of lane l is written *)
      - exact hok. (* the words before *)
      - rewrite (_ : (4 * k{hr} + l{hr}) %% 4 = l{hr}) 1:/# (_ : (4 * k{hr} + l{hr}) %/ 4 = k{hr}) 1:/#. (* lane l, word k *)
        rewrite /tl_val (_ : k{hr} <> spx_n %/ 8 + 2) 1:/# /= ht -hps tlV_pk 1:/# 1:/#. (* word k of PK.seed *)
        done.                                                 (* the loaded word *)
      by move=> l' i hl' hi /=; smt().                        (* the written words *)
    auto => &hr [#] hps ha hkp hx hsz hinc hk0 hk1 hok hk /=. (* the lane loop starts *)
    split.                                                    (* its invariant ... *)
    * do !(split; 1: smt()).                                  (* ... the frame and bounds *)
      by move=> l' i hl' hi /=; rewrite hok 1,2:// /#.        (* ... no lane yet *)
    move=> l0 st0 hl [#] _ _ _ _ _ _ _ _ hl0 hl1 hok'.        (* it ends *)
    do !(split; 1: smt()).                                    (* the frame and bounds *)
    by move=> l' i hl' hi /=; rewrite hok' 1,2:// /#.         (* word k in every lane *)
  auto => &hr [#] hps ha hkp hx hsz hok /=.                   (* the loop starts *)
  split.                                                      (* its invariant ... *)
  + do !(split; 1: smt(Wots.Hash.spx_n_cases)).               (* ... the frame and bounds *)
    by move=> l' i hl' hi /=; rewrite hok 1,2:// /#.          (* ... nothing written *)
  move=> k0 st0 hk [#] _ _ _ _ _ hk0 hk1 hok'.                (* it ends *)
  do !(split; 1: smt()).                                      (* the frame *)
  by move=> l' i hl' hi /=; rewrite hok' 1,2:// /#.           (* the n/8 PK.seed words *)
seq 2 : (to_list pkseed = _ps /\ adrs = _a /\ kp = _kp /\ in_0 = _x /\ size _ps = spx_n
         /\ tl_ok _ps _a _kp _x st (fun _ => false) (fun _ i => i < spx_n %/ 8 + 4)). (* the ADRS words *)
- while (to_list pkseed = _ps /\ adrs = _a /\ kp = _kp /\ in_0 = _x /\ size _ps = spx_n
         /\ 0 <= k <= 4
         /\ tl_ok _ps _a _kp _x st (fun _ => false) (fun _ i => i < spx_n %/ 8 + k)). (* ADRS qwords below k written *)
  + wp. (* the qword counter *)
    while (to_list pkseed = _ps /\ adrs = _a /\ kp = _kp /\ in_0 = _x /\ size _ps = spx_n
         /\ 0 <= k < 4 /\ 0 <= l <= 4
         /\ a = BSWAP_32 _a.[2 * k] /\ b = BSWAP_32 _a.[2 * k + 1]
         /\ tl_ok _ps _a _kp _x st (fun _ => false) (fun l' i => i < spx_n %/ 8 + k \/ i = spx_n %/ 8 + k /\ l' < l)). (* and qword k in lanes below l *)
    * auto => &hr [#] hps ha hkp hx hsz hk0 hk1 hl0 hl1 hav hbv hok hl /=. (* one lane *)
      have hn := Wots.Hash.spx_n_cases. (* n is 16, 24 or 32 *)
      do !(split; 1: smt()).            (* the frame and bounds *)
      apply (tl_ok_set32x2 _ _ _ _ _ _ (fun l' i => i < spx_n %/ 8 + k{hr} \/ i = spx_n %/ 8 + k{hr} /\ l' < l{hr})); 1,2: smt(). (* both halves of qword k of lane l *)
      - exact hok.                  (* the words before *)
      - rewrite hav hbv /tl_val /=. (* the swapped ADRS words 2 k, 2 k + 1 *)
        case: (k{hr} = 2) => hk2.   (* qword 2: the key pair comes later *)
        + by rewrite hk2.           (* ADRS words 4 and 5 *)
        rewrite (_ : spx_n %/ 8 + k{hr} <> spx_n %/ 8 + 2) 1:/# /=. (* another qword ... *)
        rewrite tlV_adrs 1,2:// 1:/#. (* ... of ADRS_l *)
        by rewrite /tl_adrs !Array8.get_setE 1,2:/# (_ : 2 * k{hr} <> 5) 1:/# (_ : 2 * k{hr} + 1 <> 5) 1:/#. (* not the key pair *)
      by move=> l' i hl' hi /=; smt().                       (* the written words *)
    auto => &hr [#] hps ha hkp hx hsz hk0 hk1 hok hk /=.     (* the lane loop starts *)
    split.                                                   (* its invariant ... *)
    * do !(split; 1: smt()).                                 (* ... the frame and bounds *)
      by move=> l' i hl' hi /=; rewrite hok 1,2:// /#.       (* ... no lane yet *)
    move=> l0 st0 hl [#] _ _ _ _ _ _ _ hl0 hl1 hok' _ hok''. (* it ends *)
    do !(split; 1: smt()).                                   (* the frame and bounds *)
    by move=> l' i hl' hi /=; rewrite hok'' 1,2:// /#.       (* qword k in every lane *)
  auto => &hr [#] hps ha hkp hx hsz hok /=.                  (* the loop starts *)
  split.                                                     (* its invariant ... *)
  + do !(split; 1: smt(Wots.Hash.spx_n_cases)).              (* ... the frame and bounds *)
    by move=> l' i hl' hi /=; rewrite hok 1,2:// /#.         (* ... the PK.seed words *)
  move=> k0 st0 hk [#] _ _ _ _ _ hk0 hk1 hok'.               (* it ends *)
  do !(split; 1: smt()).                                     (* the frame *)
  by move=> l' i hl' hi /=; rewrite hok' 1,2:// /#.          (* the 4 ADRS qwords *)
seq 2 : (to_list pkseed = _ps /\ adrs = _a /\ kp = _kp /\ in_0 = _x /\ size _ps = spx_n
         /\ tl_ok _ps _a _kp _x st (fun _ => true) (fun _ i => i < spx_n %/ 8 + 4)). (* the key pairs *)
- while (to_list pkseed = _ps /\ adrs = _a /\ kp = _kp /\ in_0 = _x /\ size _ps = spx_n
         /\ 0 <= l <= 4
         /\ tl_ok _ps _a _kp _x st (fun l' => l' < l) (fun _ i => i < spx_n %/ 8 + 4)). (* key pairs of lanes below l written *)
  + auto => &hr [#] hps ha hkp hx hsz hl0 hl1 hok hl /=.        (* one lane *)
    do !(split; 1: smt()).                                      (* the frame and bounds *)
    rewrite hkp.                                                (* the key pair of lane l *)
    apply (tl_ok_setkp _ _ _ _ _ (fun l' => l' < l{hr})) => //. (* written into qword 2 *)
    * smt().                                                    (* a lane *)
    smt(Wots.Hash.spx_n_cases).                                 (* qword 2 is written *)
  auto => &hr [#] hps ha hkp hx hsz hok /=.                     (* the loop starts *)
  split.                                                        (* its invariant ... *)
  + do !(split; 1: smt()).                                      (* ... the frame and bounds *)
    by move=> l' i hl' hi /=; rewrite hok 1,2:// /#.            (* ... no key pair yet *)
  move=> l0 st0 hl [#] _ _ _ _ _ hl0 hl1 hok'.                  (* it ends *)
  do !(split; 1: smt()).                                        (* the frame *)
  by move=> l' i hl' hi /=; rewrite hok' 1,2:// /#.             (* every key pair *)
seq 3 : (to_list pkseed = _ps /\ adrs = _a /\ kp = _kp /\ in_0 = _x /\ size _ps = spx_n
         /\ tl_ok _ps _a _kp _x st (fun _ => true) (fun _ i => i < 17)). (* the message words: the first block *)
- while (to_list pkseed = _ps /\ adrs = _a /\ kp = _kp /\ in_0 = _x /\ size _ps = spx_n
         /\ inc = (136 - spx_n - 32) %/ 8 /\ 0 <= k <= inc
         /\ tl_ok _ps _a _kp _x st (fun _ => true) (fun _ i => i < spx_n %/ 8 + 4 + k)). (* message words below k written *)
  + wp. (* the word counter *)
    while (to_list pkseed = _ps /\ adrs = _a /\ kp = _kp /\ in_0 = _x /\ size _ps = spx_n
         /\ inc = (136 - spx_n - 32) %/ 8 /\ 0 <= k < inc /\ 0 <= l <= 4
         /\ tl_ok _ps _a _kp _x st (fun _ => true) (fun l' i => i < spx_n %/ 8 + 4 + k \/ i = spx_n %/ 8 + 4 + k /\ l' < l)). (* and word k in lanes below l *)
    * auto => &hr [#] hps ha hkp hx hsz hinc hk0 hk1 hl0 hl1 hok hl /=. (* one lane *)
      have hn := Wots.Hash.spx_n_cases. (* n is 16, 24 or 32 *)
      do !(split; 1: smt()).            (* the frame and bounds *)
      apply (tl_ok_set64 _ _ _ _ _ _ (fun l' i => i < spx_n %/ 8 + 4 + k{hr} \/ i = spx_n %/ 8 + 4 + k{hr} /\ l' < l{hr})); 1: smt(). (* word k of lane l is written *)
      - exact hok. (* the words before *)
      - rewrite (_ : (4 * (spx_n %/ 8 + 4 + k{hr}) + l{hr}) %% 4 = l{hr}) 1:/# (_ : (4 * (spx_n %/ 8 + 4 + k{hr}) + l{hr}) %/ 4 = spx_n %/ 8 + 4 + k{hr}) 1:/#. (* lane l, word n/8 + 4 + k *)
        rewrite /tl_val /= tlV_msg 1,2:// 1:/#.               (* word k of M_l *)
        by rewrite hx.                                        (* the loaded word *)
      by move=> l' i hl' hi /=; smt().                        (* the written words *)
    auto => &hr [#] hps ha hkp hx hsz hinc hk0 hk1 hok hk /=. (* the lane loop starts *)
    split.                                                    (* its invariant ... *)
    * do !(split; 1: smt()).                                  (* ... the frame and bounds *)
      by move=> l' i hl' hi /=; rewrite hok 1,2:// /#.        (* ... no lane yet *)
    move=> l0 st0 hl [#] _ _ _ _ _ _ _ _ hl0 hl1 hok'.        (* it ends *)
    do !(split; 1: smt()).                                    (* the frame and bounds *)
    by move=> l' i hl' hi /=; rewrite hok' 1,2:// /#.         (* word k in every lane *)
  auto => &hr [#] hps ha hkp hx hsz hok /=.                   (* the loop starts *)
  split.                                                      (* its invariant ... *)
  + do !(split; 1: smt(Wots.Hash.spx_n_cases)).               (* ... the frame and bounds *)
    by move=> l' i hl' hi /=; rewrite hok 1,2:// /#.          (* ... the ADRS words *)
  move=> k0 st0 hk [#] _ _ _ _ _ hk0 hk1 hok'.                (* it ends *)
  do !(split; 1: smt()).                                      (* the frame *)
  have hn := Wots.Hash.spx_n_cases.                           (* n is 16, 24 or 32 *)
  have h17 : spx_n %/ 8 + 4 + k0 = 17 by smt().               (* the block ends at word 17 *)
  move=> l' i hl' hi /=.                                      (* a lane, a word *)
  by rewrite hok' 1,2:// /= h17.                              (* words 0 .. 16 written *)
seq 1 : (to_list pkseed = _ps /\ adrs = _a /\ kp = _kp /\ in_0 = _x /\ size _ps = spx_n
         /\ forall l, 0 <= l < 4 => Keccak1600_avx2x4.st4x_get st l = PABSORB1600 136 (take 136 (tl_in _ps (tl_adrs _a _kp l) _x l))). (* the first block absorbed *)
- ecall (Wots.Hash.keccakf1600_avx2x4_h st).    (* the 4-way permutation (fips202) *)
  skip.                                         (* nothing before it *)
  move=> &hr [#] hps ha hkp hx hsz hok st' hst. (* the loaded block, the permuted state *)
  do !(split; 1: done).                         (* the frame *)
  move=> l hl.                                  (* lane l *)
  rewrite hst Keccak1600_avx2x4.st4x_get_map 1:// (tl_ok_block _ps _a _kp _x st{hr} (fun _ => true) (fun _ i => i < 17) l) //. (* the permuted first block *)
  apply pabsorbE; apply pabsorb_first.        (* is the absorb of the first 136 bytes *)
  rewrite size_tl_in // tl_wsig.              (* which exist *)
  by have := tl_cases; move=> [|[|]] [-> ->]. (* for each n *)
seq 3 : (to_list pkseed = _ps /\ adrs = _a /\ kp = _kp /\ in_0 = _x /\ size _ps = spx_n
         /\ forall l, 0 <= l < 4 => Keccak1600_avx2x4.st4x_get st l
              = PABSORB1600 136 (take (136 * ((spx_len * spx_n - (136 - spx_n - 32)) %/ 136 + 1)) (tl_in _ps (tl_adrs _a _kp l) _x l))). (* all whole blocks absorbed *)
- while (to_list pkseed = _ps /\ adrs = _a /\ kp = _kp /\ in_0 = _x /\ size _ps = spx_n
         /\ 0 <= to_uint blk <= (spx_len * spx_n - (136 - spx_n - 32)) %/ 136
         /\ to_uint off = 136 - spx_n - 32 + 136 * to_uint blk
         /\ forall l, 0 <= l < 4 => Keccak1600_avx2x4.st4x_get st l
              = PABSORB1600 136 (take (136 * (to_uint blk + 1)) (tl_in _ps (tl_adrs _a _kp l) _x l))). (* blk + 1 blocks absorbed *)
  + seq 4 : (to_list pkseed = _ps /\ adrs = _a /\ kp = _kp /\ in_0 = _x /\ size _ps = spx_n
             /\ 0 <= to_uint blk < (spx_len * spx_n - (136 - spx_n - 32)) %/ 136
             /\ to_uint off = 136 - spx_n - 32 + 136 * to_uint blk
             /\ xo_ok st (fun l => PABSORB1600 136 (take (136 * (to_uint blk + 1)) (tl_in _ps (tl_adrs _a _kp l) _x l)))
                         (fun l => bytes2state (take 136 (drop (136 * (to_uint blk + 1)) (tl_in _ps (tl_adrs _a _kp l) _x l))))
                         (fun _ i => i < 17)). (* the next block XORed in *)
    * while (to_list pkseed = _ps /\ adrs = _a /\ kp = _kp /\ in_0 = _x /\ size _ps = spx_n
             /\ 0 <= to_uint blk < (spx_len * spx_n - (136 - spx_n - 32)) %/ 136
             /\ to_uint off = 136 - spx_n - 32 + 136 * to_uint blk
             /\ inc = 17 /\ 0 <= k <= 17
             /\ xo_ok st (fun l => PABSORB1600 136 (take (136 * (to_uint blk + 1)) (tl_in _ps (tl_adrs _a _kp l) _x l)))
                         (fun l => bytes2state (take 136 (drop (136 * (to_uint blk + 1)) (tl_in _ps (tl_adrs _a _kp l) _x l))))
                         (fun _ i => i < k)). (* words k' < k XORed in *)
      - wp.                                   (* the word counter *)
        while (to_list pkseed = _ps /\ adrs = _a /\ kp = _kp /\ in_0 = _x /\ size _ps = spx_n
               /\ 0 <= to_uint blk < (spx_len * spx_n - (136 - spx_n - 32)) %/ 136
               /\ to_uint off = 136 - spx_n - 32 + 136 * to_uint blk
               /\ inc = 17 /\ 0 <= k < 17 /\ 0 <= l <= 4
               /\ xo_ok st (fun l => PABSORB1600 136 (take (136 * (to_uint blk + 1)) (tl_in _ps (tl_adrs _a _kp l) _x l)))
                           (fun l => bytes2state (take 136 (drop (136 * (to_uint blk + 1)) (tl_in _ps (tl_adrs _a _kp l) _x l))))
                           (fun l' i => i < k \/ (i = k /\ l' < l))). (* and word k of lanes l' < l *)
        + auto. (* one lane *)
          move=> &hr [#] hps ha hkp hx hsz hb0 hb1 hoff hinc hk0 hk1 hl0 hl1 hok hl /=. (* the invariant, l < 4 *)
          have hW := tl_cases.                          (* the sizes for each n *)
          have hb : to_uint blk{hr} + 1 <= 15 by smt(). (* at most 15 blocks *)
          have hu : to_uint (W64.of_int (l{hr} * (spx_len * spx_n)) + off{hr} + W64.of_int (8 * k{hr})) = l{hr} * (spx_len * spx_n) + to_uint off{hr} + 8 * k{hr}. (* the byte offset ... *)
          - have hlW : 0 <= l{hr} * (spx_len * spx_n) <= 3 * 2144 by case: hW => [[_ ->]|[[_ ->]|[_ ->]]]; smt(). (* ... of lane l ... *)
            rewrite W64.to_uintD_small W64.to_uintD_small ?W64.of_uintK; smt(W64.to_uint_cmp). (* ... does not overflow *)
          do !(split; 1: smt()).                             (* the frame and bounds *)
          apply (xo_ok_set64 _ _ _ _ _ _ _ _ hok); 1: smt(). (* word k of lane l written *)
          - rewrite (_ : (4 * k{hr} + l{hr}) %% 4 = l{hr}) 1:/# (_ : (4 * k{hr} + l{hr}) %/ 4 = k{hr}) 1:/# /=. (* lane l, word k *)
            rewrite (xo_ok_get _ _ _ _ _ _ _ _ hok) 1..3:/#. (* the state word read: P *)
            have hK : 136 * (to_uint blk{hr} + 1) + 136 <= spx_n + 32 + wots_sig by rewrite tl_wsig; smt(). (* the block lies in the input *)
            rewrite hu hx (tl_blkword _ps _ _x l{hr} (136 * (to_uint blk{hr} + 1)) k{hr}) 1..6:/#. (* the message word read: B *)
            congr; congr; smt().        (* at the same offset *)
          move=> l' i hl' hi /=; smt(). (* the written words *)
        auto => &hr [#] hps ha hkp hx hsz hb0 hb1 hoff hinc hk0 hk1 hok hk /=. (* the lane loop starts *)
        split.                   (* its invariant ... *)
        * do !(split; 1: smt()). (* ... the frame and bounds *)
          by move=> l' i hl' hi; have := hok l' i hl' hi => /= ->; smt(). (* ... no lane yet *)
        move=> l0 st0 hl [#] _ _ _ _ _ _ _ _ _ _ _ hl0 hl1 hok'. (* it ends *)
        do !(split; 1: smt()).                                   (* the frame and bounds *)
        by move=> l' i hl' hi; have := hok' l' i hl' hi => /= ->; smt(). (* word k in every lane *)
      auto => &hr [#] hps ha hkp hx hsz hb0 hb1 hoff hst hult /=. (* the word loop starts *)
      have hW := tl_cases. (* the sizes for each n *)
      have hE : to_uint blk{hr} < (spx_len * spx_n - (136 - spx_n - 32)) %/ 136. (* a block remains *)
      - move: hult; rewrite W64.ultE W64.of_uintK; smt(). (* by the loop test *)
      split.                                              (* its invariant ... *)
      - do !(split; 1: smt()).                            (* ... the frame and bounds *)
        move=> l' i hl' hi /=.                            (* ... nothing written: *)
        by rewrite (_ : !(i < 0)) 1:/# /= hst.            (* the absorbed state *)
      move=> k0 st0 hk [#] _ _ _ _ _ _ _ _ hk0 hk1 hok'.  (* it ends *)
      do !(split; 1: smt()).                              (* the frame and bounds *)
      by move=> l' i hl' hi; have := hok' l' i hl' hi => /= ->; smt(). (* all 17 words *)
    wp.                                                        (* the counters *)
    ecall (Wots.Hash.keccakf1600_avx2x4_h st).                 (* the 4-way permutation (fips202) *)
    skip.                                                      (* nothing before it *)
    move=> &hr [#] hps ha hkp hx hsz hb0 hb1 hoff hok st' hst. (* the XORed block, the permuted state *)
    have hW := tl_cases.                                       (* the sizes for each n *)
    have hb : to_uint (blk{hr} + W64.one) = to_uint blk{hr} + 1 by rewrite W64.to_uintD_small /=; smt(). (* the block counter ... *)
    have ho : to_uint (off{hr} + W64.of_int 136) = to_uint off{hr} + 136 by rewrite W64.to_uintD_small /=; smt(). (* ... and the offset do not overflow *)
    rewrite /= hb ho.                                (* one more block *)
    do !(split; 1: smt()).                           (* the frame and bounds *)
    move=> l hl.                                     (* lane l *)
    rewrite hst Keccak1600_avx2x4.st4x_get_map 1://. (* the permuted lane *)
    rewrite (xo_ok_end _ _ (fun l => drop (136 * (to_uint blk{hr} + 1)) (tl_in _ps (tl_adrs _a _kp l) _x l)) _ _ hl hok) //=. (* of the absorb XOR the block *)
    rewrite blk_step 1..2:/#.                                (* absorbs one more block *)
    - rewrite size_tl_in // tl_wsig; smt().                  (* which exists *)
    congr; congr; ring.                                      (* the same prefix *)
  auto => &hr [#] hps ha hkp hx hsz hst /=.                  (* the block loop starts *)
  have hW := tl_cases.                                       (* the sizes for each n *)
  split.                                                     (* its invariant ... *)
  - rewrite W64.of_uintK.                                    (* ... with the first offset *)
    do !(split; 1: smt()).                                   (* ... the frame and bounds *)
    by move=> l hl; rewrite hst.                             (* ... one block absorbed *)
  move=> blk0 off0 st0 hult [#] _ _ _ _ _ hb0 hb1 hoff hst0. (* it ends *)
  have hE : to_uint blk0 = (spx_len * spx_n - (136 - spx_n - 32)) %/ 136. (* after all whole blocks *)
  - move: hult; rewrite W64.ultE W64.of_uintK; smt(). (* by the loop test *)
  do !(split; 1: smt()).                              (* the frame *)
  by move=> l hl; rewrite hst0 // hE.                 (* all whole blocks absorbed *)
seq 4 : (to_list pkseed = _ps /\ adrs = _a /\ kp = _kp /\ in_0 = _x /\ size _ps = spx_n
         /\ forall l, 0 <= l < 4 => Keccak1600_avx2x4.st4x_get st l
              = addstate (PABSORB1600 136 (take (136 * ((spx_len * spx_n - (136 - spx_n - 32)) %/ 136 + 1)) (tl_in _ps (tl_adrs _a _kp l) _x l)))
                         (bytes2state (drop (136 * ((spx_len * spx_n - (136 - spx_n - 32)) %/ 136 + 1)) (tl_in _ps (tl_adrs _a _kp l) _x l)))). (* the rest XORed in *)
- while (to_list pkseed = _ps /\ adrs = _a /\ kp = _kp /\ in_0 = _x /\ size _ps = spx_n
         /\ inc = (spx_len * spx_n - (136 - spx_n - 32)) %% 136 %/ 8 /\ 0 <= k <= inc
         /\ xo_ok st (fun l => PABSORB1600 136 (take (136 * ((spx_len * spx_n - (136 - spx_n - 32)) %/ 136 + 1)) (tl_in _ps (tl_adrs _a _kp l) _x l)))
                     (fun l => bytes2state (take 136 (drop (136 * ((spx_len * spx_n - (136 - spx_n - 32)) %/ 136 + 1)) (tl_in _ps (tl_adrs _a _kp l) _x l))))
                     (fun _ i => i < k)). (* words k' < k of the rest XORed in *)
  + wp.                                   (* the word counter *)
    while (to_list pkseed = _ps /\ adrs = _a /\ kp = _kp /\ in_0 = _x /\ size _ps = spx_n
           /\ inc = (spx_len * spx_n - (136 - spx_n - 32)) %% 136 %/ 8 /\ 0 <= k < inc /\ 0 <= l <= 4
           /\ xo_ok st (fun l => PABSORB1600 136 (take (136 * ((spx_len * spx_n - (136 - spx_n - 32)) %/ 136 + 1)) (tl_in _ps (tl_adrs _a _kp l) _x l)))
                       (fun l => bytes2state (take 136 (drop (136 * ((spx_len * spx_n - (136 - spx_n - 32)) %/ 136 + 1)) (tl_in _ps (tl_adrs _a _kp l) _x l))))
                       (fun l' i => i < k \/ (i = k /\ l' < l))). (* and word k of lanes l' < l *)
    * auto. (* one lane *)
      move=> &hr [#] hps ha hkp hx hsz hinc hk0 hk1 hl0 hl1 hok hl /=. (* the invariant, l < 4 *)
      have hW := tl_cases.                               (* the sizes for each n *)
      do !(split; 1: smt()).                             (* the frame and bounds *)
      apply (xo_ok_set64 _ _ _ _ _ _ _ _ hok); 1: smt(). (* word k of lane l written *)
      - rewrite (_ : (4 * k{hr} + l{hr}) %% 4 = l{hr}) 1:/# (_ : (4 * k{hr} + l{hr}) %/ 4 = k{hr}) 1:/# /=. (* lane l, word k *)
        rewrite (xo_ok_get _ _ _ _ _ _ _ _ hok) 1..3:/#. (* the state word read: P *)
        rewrite hx (tl_blkword _ps _ _x l{hr} (136 * ((spx_len * spx_n - (136 - spx_n - 32)) %/ 136 + 1)) k{hr}) 1..4:/#. (* the message word read: B *)
        - rewrite tl_wsig; smt().                             (* it lies in the input *)
        - smt().                                              (* and in the block *)
        congr; congr; smt().                                  (* at the same offset *)
      move=> l' i hl' hi /=; smt().                           (* the written words *)
    auto => &hr [#] hps ha hkp hx hsz hinc hk0 hk1 hok hk /=. (* the lane loop starts *)
    split.                                                    (* its invariant ... *)
    * do !(split; 1: smt()).                                  (* ... the frame and bounds *)
      by move=> l' i hl' hi; have := hok l' i hl' hi => /= ->; smt(). (* ... no lane yet *)
    move=> l0 st0 hl [#] _ _ _ _ _ _ _ _ hl0 hl1 hok'. (* it ends *)
    do !(split; 1: smt()).                             (* the frame and bounds *)
    by move=> l' i hl' hi; have := hok' l' i hl' hi => /= ->; smt(). (* word k in every lane *)
  auto => &hr [#] hps ha hkp hx hsz hst /=.    (* the word loop starts *)
  have hW := tl_cases.                         (* the sizes for each n *)
  split.                                       (* its invariant ... *)
  - do !(split; 1: smt()).                     (* ... the frame and bounds *)
    move=> l' i hl' hi /=.                     (* ... nothing written: *)
    by rewrite (_ : !(i < 0)) 1:/# /= hst.     (* the absorbed state *)
  move=> k0 st0 hk [#] _ _ _ _ _ hk0 hk1 hok'. (* it ends *)
  do !(split; 1: smt()).                       (* the frame *)
  move=> l hl.                                 (* lane l *)
  have hD : size (drop (136 * ((spx_len * spx_n - (104 - spx_n)) %/ 136 + 1)) (tl_in _ps (tl_adrs _a _kp l) _x l))
            = (spx_len * spx_n - (104 - spx_n)) %% 136.  (* the rest has R bytes *)
  - rewrite size_drop 1:/# size_tl_in // tl_wsig; smt(). (* n + 32 + len n - 136 (NB + 1) *)
  rewrite (xo_ok_end0 _ _ _ _ _ hl hok') /=.             (* the words of the rest XORed in ... *)
  - move=> i hi hik.                                     (* ... and the others ... *)
    rewrite b2s_short_hi // size_take // hD; smt().      (* ... are zero in the rest *)
  by congr; congr; apply take_oversize; smt().           (* the rest is less than a block *)
seq 3 : (to_list pkseed = _ps /\ adrs = _a /\ kp = _kp /\ in_0 = _x /\ size _ps = spx_n
         /\ forall l, 0 <= l < 4 => Keccak1600_avx2x4.st4x_get st l
              = addratebit 136 (addstate (PABSORB1600 136 (take (136 * ((spx_len * spx_n - (136 - spx_n - 32)) %/ 136 + 1)) (tl_in _ps (tl_adrs _a _kp l) _x l)))
                                         (bytes2state (drop (136 * ((spx_len * spx_n - (136 - spx_n - 32)) %/ 136 + 1)) (tl_in _ps (tl_adrs _a _kp l) _x l) ++ [W8.of_int 31])))). (* padded *)
- while (to_list pkseed = _ps /\ adrs = _a /\ kp = _kp /\ in_0 = _x /\ size _ps = spx_n
         /\ c = W64.of_int 9223372036854775808 /\ 0 <= l <= 4
         /\ forall l', 0 <= l' < 4 => Keccak1600_avx2x4.st4x_get st l'
              = if l' < l
                then addratebit 136 (addstate (PABSORB1600 136 (take (136 * ((spx_len * spx_n - (136 - spx_n - 32)) %/ 136 + 1)) (tl_in _ps (tl_adrs _a _kp l') _x l')))
                                              (bytes2state (drop (136 * ((spx_len * spx_n - (136 - spx_n - 32)) %/ 136 + 1)) (tl_in _ps (tl_adrs _a _kp l') _x l') ++ [W8.of_int 31])))
                else addstate (PABSORB1600 136 (take (136 * ((spx_len * spx_n - (136 - spx_n - 32)) %/ 136 + 1)) (tl_in _ps (tl_adrs _a _kp l') _x l')))
                              (bytes2state (drop (136 * ((spx_len * spx_n - (136 - spx_n - 32)) %/ 136 + 1)) (tl_in _ps (tl_adrs _a _kp l') _x l')))). (* lanes l' < l padded *)
  + auto => &hr [#] hps ha hkp hx hsz hc hl0 hl1 hst hl /=. (* one lane *)
    have hW := tl_cases.                                    (* the sizes for each n *)
    have hg : forall (s : W256.t Array25.t) q, 0 <= q < 100 =>
      WArray800.get64 (WArray800.init256 (fun i => s.[i])) q = (Keccak1600_avx2x4.st4x_get s (q %% 4)).[q %/ 4]. (* a 64-bit read is a lane word *)
    - move=> s q hq.                                             (* word q *)
      have := Keccak1600_avx2x4.get64_init256 s q _; 1: done.    (* of the state words *)
      by move=> ->; rewrite Keccak1600_avx2x4.st4x_getiE 1,2:/#. (* lane q mod 4 *)
    do !(split; 1: smt()).                                       (* the frame and bounds *)
    move=> l' hl'.                                               (* lane l' *)
    pose r := (spx_len * spx_n - (104 - spx_n)) %% 136 %/ 8.     (* the word after the rest *)
    have hr : 0 <= r < 16 by smt().                              (* before word 16 *)
    rewrite st4x_get_set64i 1,2:/#.                              (* the write of word 16 ... *)
    rewrite (hg _ (64 + l{hr})) 1:/# !st4x_get_set64i 1..4:/# (hg _ (4 * r + l{hr})) 1:/#. (* ... after that of word r *)
    rewrite (_ : (64 + l{hr}) %% 4 = l{hr}) 1:/# (_ : (64 + l{hr}) %/ 4 = 16) 1:/#. (* word 16 of lane l *)
    rewrite (_ : (4 * r + l{hr}) %% 4 = l{hr}) 1:/# (_ : (4 * r + l{hr}) %/ 4 = r) 1:/# /=. (* word r of lane l *)
    case: (l{hr} = l') => [<- /=|hne]. (* lane l ... *)
    - have hD : size (drop (136 * ((spx_len * spx_n - (104 - spx_n)) %/ 136 + 1)) (tl_in _ps (tl_adrs _a _kp l{hr}) _x l{hr}))
                = (spx_len * spx_n - (104 - spx_n)) %% 136.  (* the rest has R bytes *)
      + rewrite size_drop 1:/# size_tl_in // tl_wsig; smt(). (* n + 32 + len n - 136 (NB + 1) *)
      rewrite hst 1:// /= hc.                                (* not yet padded *)
      have := pad_lane (PABSORB1600 136 (take (136 * ((spx_len * spx_n - (104 - spx_n)) %/ 136 + 1)) (tl_in _ps (tl_adrs _a _kp l{hr}) _x l{hr})))
                       (drop (136 * ((spx_len * spx_n - (104 - spx_n)) %/ 136 + 1)) (tl_in _ps (tl_adrs _a _kp l{hr}) _x l{hr})) _ _; 1,2: smt(). (* the two XORs pad the lane *)
      rewrite hD -/r (_ : l{hr} < l{hr} + 1) 1:/# /= => ->. (* at word r *)
      done.                                                 (* as padded *)
    by rewrite hst 1:// /#.                                 (* ... the other lanes are kept *)
  auto => &hr [#] hps ha hkp hx hsz hst /=.                 (* the pad loop starts *)
  split.                                                    (* its invariant ... *)
  - do !(split; 1: smt()).                                  (* ... the frame and bounds *)
    by move=> l' hl'; rewrite hst 1:// /#.                  (* ... no lane padded *)
  move=> l0 st0 hl [#] _ _ _ _ _ hl0 hl1 hst0.              (* it ends *)
  do !(split; 1: smt()).                                    (* the frame *)
  by move=> l' hl'; rewrite hst0 1:// /#.                   (* all lanes padded *)
seq 1 : (forall l, 0 <= l < 4 =>
           Keccak1600_avx2x4.st4x_get st l = keccak_f1600_op (ABSORB1600 (W8.of_int 31) 136 (tl_in _ps (tl_adrs _a _kp l) _x l))). (* the absorbed and permuted input *)
- ecall (Wots.Hash.keccakf1600_avx2x4_h st).        (* the 4-way permutation (fips202) *)
  skip.                                             (* nothing before it *)
  move=> &hr [#] hps ha hkp hx hsz hst st' -> l hl. (* the padded state, lane l *)
  have hW := tl_cases.                              (* the sizes for each n *)
  rewrite Keccak1600_avx2x4.st4x_get_map 1:// hst 1:// last_step //; 1..2: smt(). (* the padded last block is the sponge absorb *)
  + rewrite size_tl_in // tl_wsig; smt(). (* the whole blocks fit *)
  rewrite size_tl_in // tl_wsig; smt().   (* less than a block is left *)
while (0 <= l <= 4
  /\ (forall l, 0 <= l < 4 =>
        Keccak1600_avx2x4.st4x_get st l = keccak_f1600_op (ABSORB1600 (W8.of_int 31) 136 (tl_in _ps (tl_adrs _a _kp l) _x l)))
  /\ (forall l' i, 0 <= l' < l => 0 <= i < spx_n =>
        out.[l' * spx_n + i] = (keccak_f1600_op (ABSORB1600 (W8.of_int 31) 136 (tl_in _ps (tl_adrs _a _kp l') _x l'))).[i %/ 8] \bits8 (i %% 8))). (* lanes l' < l are copied out *)
- wp. (* the lane counter *)
  while (0 <= l < 4 /\ inc = spx_n %/ 8 /\ 0 <= k <= inc
    /\ (forall l, 0 <= l < 4 =>
          Keccak1600_avx2x4.st4x_get st l = keccak_f1600_op (ABSORB1600 (W8.of_int 31) 136 (tl_in _ps (tl_adrs _a _kp l) _x l)))
    /\ (forall l' i, 0 <= l' < l => 0 <= i < spx_n =>
          out.[l' * spx_n + i] = (keccak_f1600_op (ABSORB1600 (W8.of_int 31) 136 (tl_in _ps (tl_adrs _a _kp l') _x l'))).[i %/ 8] \bits8 (i %% 8))
    /\ (forall i, 0 <= i < 8 * k =>
          out.[l * spx_n + i] = (keccak_f1600_op (ABSORB1600 (W8.of_int 31) 136 (tl_in _ps (tl_adrs _a _kp l) _x l))).[i %/ 8] \bits8 (i %% 8))). (* and words k' < k of lane l *)
  + auto.                                                (* one word *)
    move=> &hr [#] hl0 hl1 -> hk0 hk1 hst hprev hcur hk. (* the invariant, k < n/8 *)
    have hn := Wots.Hash.spx_n_cases.                    (* n is 16, 24 or 32 *)
    have ht : WArray800.get64_direct (WArray800.init256 (fun i => st{hr}.[i])) (8 * (4 * k{hr} + l{hr}))
              = (keccak_f1600_op (ABSORB1600 (W8.of_int 31) 136 (tl_in _ps (tl_adrs _a _kp l{hr}) _x l{hr}))).[k{hr}]. (* the word read *)
    * rewrite (Keccak1600_avx2x4.get64_init256 st{hr} (4 * k{hr} + l{hr})) 1:/#. (* is lane l of word k *)
      rewrite (_ : (4 * k{hr} + l{hr}) %/ 4 = k{hr}) 1:/# (_ : (4 * k{hr} + l{hr}) %% 4 = l{hr}) 1:/#. (* of the state *)
      by rewrite -Keccak1600_avx2x4.st4x_getiE 1,2:/# hst. (* word k of the permuted lane l *)
    rewrite ht /=.                                         (* the stored word *)
    have hout : forall j, 0 <= j < 4 * spx_n =>
      (Array_sk_bytes.init (WArray_sk_bytes.get8 (WArray_sk_bytes.set64_direct (WArray_sk_bytes.init8 (fun i => out{hr}.[i])) (l{hr} * spx_n + 8 * k{hr})
         (keccak_f1600_op (ABSORB1600 (W8.of_int 31) 136 (tl_in _ps (tl_adrs _a _kp l{hr}) _x l{hr}))).[k{hr}]))).[j]
      = if l{hr} * spx_n + 8 * k{hr} <= j < l{hr} * spx_n + 8 * k{hr} + 8
        then (keccak_f1600_op (ABSORB1600 (W8.of_int 31) 136 (tl_in _ps (tl_adrs _a _kp l{hr}) _x l{hr}))).[k{hr}] \bits8 (j - (l{hr} * spx_n + 8 * k{hr}))
        else out{hr}.[j]. (* the store, bytewise *)
    * move=> j hj.        (* byte j *)
      rewrite Array_sk_bytes.initiE 1:/# /= WArray_sk_bytes.get8_set64_directE 1:/#. (* of the store *)
      - rewrite /sk_bytes. (* it fits in the buffer ... *)
        have : l{hr} = 0 \/ l{hr} = 1 \/ l{hr} = 2 \/ l{hr} = 3 by smt(). (* ... for each lane *)
        by move=> [|[|[|]]] -> /=; smt(). (* lane by lane *)
      case: (l{hr} * spx_n + 8 * k{hr} <= j < l{hr} * spx_n + 8 * k{hr} + 8) => // _. (* outside the word ... *)
      by rewrite /get8 WArray_sk_bytes.initiE 1:/#. (* ... the old byte *)
    split; 1: smt().                                (* the lane bound *)
    split; 1: smt().                                (* the word counter *)
    split; 1: by [].                                (* the permuted state *)
    split.                                          (* the lanes before ... *)
    - move=> l' i hl' hi.                           (* byte i of lane l' < l *)
      have hle : (l' + 1) * spx_n <= l{hr} * spx_n by apply StdOrder.IntOrder.ler_wpmul2r; smt(). (* lies before lane l *)
      have hl4 : (l{hr} + 1) * spx_n <= 4 * spx_n by apply StdOrder.IntOrder.ler_wpmul2r; smt(). (* lane l fits *)
      have h0 : 0 <= l' * spx_n by apply StdOrder.IntOrder.mulr_ge0; smt(). (* lane l' starts at 0 or later *)
      rewrite hout 1:/#. (* the store ... *)
      rewrite (_ : !(l{hr} * spx_n + 8 * k{hr} <= l' * spx_n + i < l{hr} * spx_n + 8 * k{hr} + 8)) 1:/# /=. (* ... misses it *)
      by rewrite hprev. (* as before *)
    move=> i hi.        (* byte i of lane l *)
    have hl4 : (l{hr} + 1) * spx_n <= 4 * spx_n by apply StdOrder.IntOrder.ler_wpmul2r; smt(). (* lane l fits *)
    have h0 : 0 <= l{hr} * spx_n by apply StdOrder.IntOrder.mulr_ge0; smt(). (* lane l starts at 0 or later *)
    rewrite hout 1:/#.             (* the store *)
    case: (8 * k{hr} <= i) => hik. (* the new word or an old one *)
    - rewrite (_ : l{hr} * spx_n + 8 * k{hr} <= l{hr} * spx_n + i < l{hr} * spx_n + 8 * k{hr} + 8) 1:/# /=. (* new: inside the store *)
      by rewrite (_ : i %/ 8 = k{hr}) 1:/# (_ : i %% 8 = l{hr} * spx_n + i - (l{hr} * spx_n + 8 * k{hr})) 1:/#. (* byte i mod 8 of word k *)
    rewrite (_ : !(l{hr} * spx_n + 8 * k{hr} <= l{hr} * spx_n + i < l{hr} * spx_n + 8 * k{hr} + 8)) 1:/# /=. (* old: outside the store *)
    by rewrite hcur 1:/#.                                    (* as before *)
  auto.                                                      (* the word counter starts at 0 *)
  move=> &hr [#] hl0 hl1 hst hprev hl4 /=.                   (* the invariant, l < 4 *)
  have hn := Wots.Hash.spx_n_cases.                          (* n is 16, 24 or 32 *)
  split; 1: smt().                                           (* the inner invariant holds at k = 0 *)
  move=> k0 out0 hk [#] _ _ _ hk1 _ hprev' hcur'.            (* the inner loop ends *)
  split; 1: smt().                                           (* the lane bound *)
  split; 1: by [].                                           (* the permuted state *)
  move=> l' i hl' hi.                                        (* byte i of lane l' <= l *)
  case: (l' < l{hr}) => hll.                                 (* an earlier lane ... *)
  - by rewrite hprev' 1:/#.                                  (* ... as before *)
  rewrite (_ : l' = l{hr}) 1:/#.                             (* ... or lane l *)
  by rewrite hcur' 1:/#.                                     (* all its n bytes *)
auto.                                                        (* the lane counter starts at 0 *)
move=> &hr hst /=.                                           (* the permuted state *)
have hn := Wots.Hash.spx_n_cases.                            (* n is 16, 24 or 32 *)
split; 1: smt().                                             (* the invariant holds at l = 0 *)
move=> l0 out0 hl0 [#] _ hl4 _ hout l1 hl1.                  (* the loop ends; lane l1 *)
rewrite /T_l Wots.Hash.p_shake /= -/spx_n Wots.Hash.shake_n. (* T_l is the sponge *)
rewrite -/(tl_in _ps (tl_adrs _a _kp l1) _x l1).             (* of the lane input *)
apply (eq_from_nth W8.zero).                                 (* compare bytewise *)
- by rewrite /Wots.Hash.lane size_mkseq size_SQUEEZE1600 /#. (* both have n bytes *)
move=> i.                                                    (* byte i *)
rewrite /Wots.Hash.lane size_mkseq => hi.                    (* of the n bytes *)
rewrite nth_mkseq 1:/# /= hout 1,2:/#.                       (* the copied byte *)
rewrite squeeze_one_block 1,2:/#.                            (* the squeezed byte *)
by rewrite Keccak1600_updstate.stbytes_get 1:/#.             (* the same state byte *)
qed.

(* Word 5 of an ADRS is its key pair address. *)
lemma adrs_of_kp (a : W32.t Array8.t) (k : W32.t) :
  adrs_of a.[5 <- k] = setKeyPairAddress (adrs_of a) (W32.to_uint k).
proof.
rewrite /adrs_of /setKeyPairAddress /to_list /mkseq -iotaredE /=. (* both sides as lists *)
rewrite !get_setE //=.                                           (* word 5 is k *)
rewrite /slice /flatten /=.                                      (* slices as take and drop *)
rewrite ?drop0 ?take_cat ?drop_cat ?size_toByte4 /=.             (* words 0 .. 4, then 6 and 7 *)
rewrite ?take0 ?drop0 ?take_oversize ?size_cat ?size_toByte4 //. (* the empty and whole parts *)
by rewrite ?cats0 -?catA.                                        (* the same list *)
qed.

(* The key pair address that was set is read back. *)
lemma getKP_setKP (a : adrs) (i : int) : size a = 32 => 0 <= i < 4294967296 =>
  getKeyPairAddress (setKeyPairAddress a i) = i.
proof.
move=> ha hi.                                                 (* a 32-byte ADRS, a 32-bit key pair address *)
have h20 : size (slice a 0 20) = 20 by rewrite size_slice /#. (* the first 20 bytes *)
rewrite /getKeyPairAddress /setKeyPairAddress /slice -catA drop_cat h20 /= drop0 take_cat size_toByte4 /= take0 cats0. (* bytes 20 .. 23: toByte i 4 *)
by rewrite toInt_toByte // modz_small /#. (* decode to i *)
qed.

(* The address of lane l of thash_x4_n_kp, as setters. *)
lemma xk_adrsE (A : W32.t Array8.t) (w : W32.t Array12.t) (l : int) : 0 <= l < 4 =>
  adrs_of (Wots.Hash.lane_adrs (kp_adrs A w l) (kp_w8 w) l)
  = setHashAddress (setChainAddress (setKeyPairAddress (adrs_of A) (W32.to_uint w.[8 + l])) (W32.to_uint w.[2 * l])) (W32.to_uint w.[2 * l + 1]).
proof.
move=> hl.                                                   (* a lane *)
rewrite /lane_adrs /kp_adrs /kp_w8 !Array8.initiE 1,2:/# /=. (* words 5, 6 and 7 *)
by rewrite AdrsProps.adrs_of_chain_hash adrs_of_kp.          (* chain, hash and key pair addresses *)
qed.

(* Chain c of key pair k after s steps (Algorithm 6, lines 5-8). *)
op wl_ch (sk ps : bytes) (a : adrs) (k c s : int) : bytes =
  chain R.p (PRF R.p ps sk (setChainAddress (setKeyPairAddress (setTypeAndClear a WOTS_PRF) k) c)) 0 s ps
        (setChainAddress (setKeyPairAddress (setTypeAndClear a WOTS_HASH) k) c).

(* wots_pkGen of key pair k is T_l of its len chain ends. *)
lemma wl_pkGen (sk ps : bytes) (a : adrs) (k : int) : size a = 32 => 0 <= k < 4294967296 =>
  wots_pkGen R.p sk ps (setKeyPairAddress (setTypeAndClear a WOTS_HASH) k)
  = T_l R.p ps (setKeyPairAddress (setTypeAndClear a WOTS_PK) k) (flatten (map (fun c => wl_ch sk ps a k c 15) (range 0 spx_len))).
proof.
move=> ha hk. (* a 32-byte ADRS, a 32-bit key pair *)
have hT : size (setTypeAndClear a WOTS_HASH) = 32 by rewrite /setTypeAndClear !size_cat size_slice 1:/# size_toByte4 size_toByte12. (* 32 bytes ... *)
have hK : size (setKeyPairAddress (setTypeAndClear a WOTS_HASH) k) = 32 by rewrite /setKeyPairAddress !size_cat !size_slice /#. (* ... and 32 bytes *)
rewrite /wots_pkGen /= getKP_setKP // !WotsT.clear_keypair // Wots.p_w1 Wots.p_len. (* the PRF and PK addresses, w - 1, len *)
by rewrite /wl_ch. (* the chains *)
qed.

(* One more step of chain c ... *)
lemma wl_chS (sk ps : bytes) (a : adrs) (k c s : int) : size a = 32 => 0 <= s =>
  wl_ch sk ps a k c (s + 1)
  = F R.p ps (setHashAddress (setChainAddress (setKeyPairAddress (setTypeAndClear a WOTS_HASH) k) c) s) (wl_ch sk ps a k c s).
proof.
move=> ha hs. (* a 32-byte ADRS, s steps *)
have hT : size (setTypeAndClear a WOTS_HASH) = 32 by rewrite /setTypeAndClear !size_cat size_slice 1:/# size_toByte4 size_toByte12. (* 32 bytes ... *)
have hK : size (setKeyPairAddress (setTypeAndClear a WOTS_HASH) k) = 32 by rewrite /setKeyPairAddress !size_cat !size_slice /#. (* ... and 32 bytes *)
by rewrite /wl_ch WotsT.chain_step // WotsT.size_setChainAddress. (* F with hash address s *)
qed.

(* ... and its start, PRF: F of SK.seed with the PRF address (SHAKE). *)
lemma wl_ch0 (sk ps : bytes) (a : adrs) (k c : int) : size a = 32 =>
  wl_ch sk ps a k c 0
  = F R.p ps (setHashAddress (setChainAddress (setKeyPairAddress (setTypeAndClear a WOTS_PRF) k) c) 0) sk.
proof.
move=> ha.                                                   (* a 32-byte ADRS *)
by rewrite /wl_ch WotsT.chain0 WotsT.keyed_hash0 // /PRF /F. (* PRF and F are the same SHAKE256 call *)
qed.

(* A chain value has n bytes. *)
lemma size_wl_ch (sk ps : bytes) (a : adrs) (k c s : int) : size a = 32 => 0 <= s => size (wl_ch sk ps a k c s) = spx_n.
proof.
move=> ha hs. (* a 32-byte ADRS, s steps *)
have hT : size (setTypeAndClear a WOTS_HASH) = 32 by rewrite /setTypeAndClear !size_cat size_slice 1:/# size_toByte4 size_toByte12. (* 32 bytes ... *)
have hK : size (setKeyPairAddress (setTypeAndClear a WOTS_HASH) k) = 32 by rewrite /setKeyPairAddress !size_cat !size_slice /#. (* ... and 32 bytes *)
by rewrite /wl_ch Wots.size_chain // ?Wots.size_PRF // WotsT.size_setChainAddress. (* a chain of the n-byte PRF *)
qed.

(* The message of lane l of t_len_x4 is its len blocks. *)
lemma tl_m_blocks (x : W8.t Array_wots_sig4.t) (l : int) (f : int -> bytes) :
  0 <= l < 4 =>
  (forall c, 0 <= c < spx_len => size (f c) = spx_n) =>
  (forall c t, 0 <= c < spx_len => 0 <= t < spx_n => x.[l * wots_sig + c * spx_n + t] = nth W8.zero (f c) t) =>
  tl_m x l = flatten (map f (range 0 spx_len)).
proof.
move=> hl hf hx. (* a lane, n-byte blocks, bytewise *)
have <- : to_list (Array_wots_sig.init (fun i => x.[l * wots_sig + i])) = tl_m x l. (* the lane as one signature-sized array *)
- by rewrite /tl_m /Array_wots_sig.to_list; apply eq_in_mkseq => i hi /=; rewrite Array_wots_sig.initiE. (* bytewise *)
apply Wots.to_list_blocks => // c t hc ht. (* block by block (WotsT) *)
rewrite Array_wots_sig.initiE /=; 1: smt(Wots.wots_sigE Wots.spx_len_bounds Wots.Hash.spx_n_bounds). (* byte c n + t of lane l *)
by rewrite -hx // addzA. (* by hx *)
qed.

(* The four leaves of key pairs idx .. idx + 3. *)
lemma wots_leaves_x4_correct (_sk _ps : bytes) (_a : adrs) (_k : int) :
  hoare [ M.__wots_leaves_x4 :
    to_list skseed = _sk /\ to_list pkseed = _ps /\ adrs_of adrs = _a /\ to_uint idx = _k
    /\ 0 <= _k /\ _k + 4 <= 2 ^ 32 ==>
    forall l, 0 <= l < 4 =>
      Wots.Hash.lane res l = wots_pkGen R.p _sk _ps (setKeyPairAddress (setTypeAndClear _a WOTS_HASH) (_k + l)) ].
proof.
proc.                                                   (* replace the procedure by its body *)
inline M.wots_leaves_x4.                                (* and the procedure it wraps *)
wp.                                                     (* the copy of the result *)
ecall (t_len_x4_correct (to_list seed) adrs_pk kp pks). (* the leaves: T_l of the chain ends (t_len_x4) *)
seq 32 : (size _a = 32 /\ 0 <= _k /\ _k + 4 <= 4294967296 /\ to_list seed = _ps
          /\ (forall l, 0 <= l < 4 => Wots.Hash.lane seeds l = _sk)
          /\ adrs_of adrs_hash = setTypeAndClear _a WOTS_HASH
          /\ adrs_of adrs_prf = setTypeAndClear _a WOTS_PRF
          /\ adrs_of adrs_pk = setTypeAndClear _a WOTS_PK
          /\ (forall l, 0 <= l < 4 => to_uint wh.[8 + l] = _k + l /\ to_uint kp.[l] = _k + l)
          /\ chain = W32.zero). (* the set-up: seeds, the three ADRS, the key pairs *)
- wp.                           (* the lane counter *)
  while (0 <= l <= 4 /\ size _a = 32 /\ 0 <= _k /\ _k + 4 <= 4294967296 /\ to_uint idx0 = _k
         /\ forall l', 0 <= l' < l => to_uint wh.[8 + l'] = _k + l' /\ to_uint kp.[l'] = _k + l'). (* key pairs idx + l' of lanes l' < l *)
  + auto => &hr [#] hl0 hl1 ha hk0 hk1 hidx hprev hl /=.         (* one lane *)
    do !(split; 1: smt()).                                       (* the counter and frame *)
    move=> l' hl'.                                               (* lane l' <= l *)
    rewrite !Array12.get_setE 1:/# !Array4.get_setE 1:/#.        (* the new words or old ones *)
    case: (l' = l{hr}) => [->|hne] /=.                           (* the new lane ... *)
    * by rewrite W32.to_uintD_small W32.of_uintK /=; smt().      (* ... has idx + l, without overflow *)
    rewrite (_ : 8 + l' <> 8 + l{hr}) 1:/# /=.                   (* ... an old one *)
    by apply hprev; smt().                                       (* is kept *)
  wp.                                                            (* the lane counter *)
  ecall (Wots.Adrs.setTypeAndClear_correct (adrs_of adrs_pk) 1). (* the PK address: type WOTS_PK (AdrsT) *)
  ecall (Wots.Adrs.adrs_clone_correct adrs0).                    (* a copy of ADRS (AdrsT) *)
  ecall (Wots.Adrs.setTypeAndClear_correct (adrs_of adrs_prf) 5). (* the PRF address: type WOTS_PRF (AdrsT) *)
  ecall (Wots.Adrs.adrs_clone_correct adrs0). (* a copy of ADRS (AdrsT) *)
  ecall (Wots.Adrs.setTypeAndClear_correct (adrs_of adrs_hash) 0). (* the chain address: type WOTS_HASH (AdrsT) *)
  ecall (Wots.Adrs.adrs_clone_correct adrs0). (* a copy of ADRS (AdrsT) *)
  while (0 <= l <= 4 /\ forall l', 0 <= l' < l => Wots.Hash.lane seeds l' = to_list skseed0). (* SK.seed in lanes l' < l *)
  + wp.                                            (* the lane counter *)
    ecall (Wots.Hash.copy_nbytes_correct skseed0). (* the copy is SK.seed (HashT) *)
    auto => &hr [#] hl0 hl1 hprev hl aux -> /=.    (* one lane *)
    have hn := Wots.Hash.spx_n_bounds.             (* n is 16 .. 32 *)
    split; 1: smt().                               (* the counter *)
    move=> l' hl'.                                 (* lane l' <= l *)
    have hl4 : (l' + 1) * spx_n <= 4 * spx_n by apply StdOrder.IntOrder.ler_wpmul2r; smt(). (* lies in the buffer *)
    have h0 : 0 <= l' * spx_n by apply StdOrder.IntOrder.mulr_ge0; smt(). (* from 0 *)
    case: (l' = l{hr}) => [->|hne]. (* the new lane ... *)
    * rewrite /lane /Array_spx_n.to_list; apply eq_in_mkseq => i hi /=. (* ... bytewise *)
      rewrite Array_sk_bytes.initiE /sk_bytes 1:/# /=. (* byte i *)
      by rewrite (_ : l{hr} * spx_n <= l{hr} * spx_n + i < l{hr} * spx_n + spx_n) 1:/# /= (_ : l{hr} * spx_n + i - l{hr} * spx_n = i) 1:/#. (* is copied *)
    rewrite -(hprev l') 1:/# /lane; apply eq_in_mkseq => i hi /=. (* an old lane, bytewise *)
    rewrite Array_sk_bytes.initiE /sk_bytes 1:/# /=. (* byte i *)
    have hle : (l' + 1) * spx_n <= l{hr} * spx_n \/ (l{hr} + 1) * spx_n <= l' * spx_n. (* lies outside lane l *)
    - case: (l' < l{hr}) => h; [left|right]; apply StdOrder.IntOrder.ler_wpmul2r; smt(). (* before or after it *)
    by rewrite (_ : !(l{hr} * spx_n <= l' * spx_n + i < l{hr} * spx_n + spx_n)) 1:/#. (* is kept *)
  wp.                                             (* the lane counter *)
  ecall (Wots.Hash.copy_nbytes_correct pkseed0).  (* the copy is PK.seed (HashT) *)
  auto => &hr [#] hsk hps ha hk hk0 hk1 sd -> /=. (* the arguments *)
  split; 1: smt().                                (* the seed loop starts *)
  move=> l0 seeds0 hl [#] hl0 hl1 hseeds a1 -> a2 ha2 a3 -> a4 ha4 a5 -> a6 ha6. (* it ends; the three ADRS *)
  have hsz : size _a = 32 by rewrite -ha AdrsProps.size_adrs_of. (* ADRS has 32 bytes *)
  do !(split; 1: smt()).                                         (* the frame *)
  move=> kp0 l1 wh0 hl' [#] hl10 hl11 _ _ _ _ hw.                (* the key pair loop ends *)
  do !(split; 1: smt()).                                         (* the frame *)
  by move=> l2 hl2; apply hw; smt().                             (* all four key pairs *)
wp.                                                              (* the msf *)
while (size _a = 32 /\ 0 <= _k /\ _k + 4 <= 4294967296 /\ to_list seed = _ps
       /\ (forall l, 0 <= l < 4 => Wots.Hash.lane seeds l = _sk)
       /\ adrs_of adrs_hash = setTypeAndClear _a WOTS_HASH
       /\ adrs_of adrs_prf = setTypeAndClear _a WOTS_PRF
       /\ adrs_of adrs_pk = setTypeAndClear _a WOTS_PK
       /\ (forall l, 0 <= l < 4 => to_uint wh.[8 + l] = _k + l /\ to_uint kp.[l] = _k + l)
       /\ 0 <= to_uint chain <= spx_len
       /\ forall l c t, 0 <= l < 4 => 0 <= c < to_uint chain => 0 <= t < spx_n =>
            pks.[l * wots_sig + c * spx_n + t] = nth W8.zero (wl_ch _sk _ps _a (_k + l) c 15) t). (* chains c < chain written, in every lane *)
- seq 3 : (size _a = 32 /\ 0 <= _k /\ _k + 4 <= 4294967296 /\ to_list seed = _ps
     /\ (forall l, 0 <= l < 4 => Wots.Hash.lane seeds l = _sk)
     /\ adrs_of adrs_hash = setTypeAndClear _a WOTS_HASH
     /\ adrs_of adrs_prf = setTypeAndClear _a WOTS_PRF
     /\ adrs_of adrs_pk = setTypeAndClear _a WOTS_PK
     /\ (forall l, 0 <= l < 4 => to_uint wh.[8 + l] = _k + l /\ to_uint kp.[l] = _k + l)
     /\ 0 <= to_uint chain < spx_len
     /\ (forall l c t, 0 <= l < 4 => 0 <= c < to_uint chain => 0 <= t < spx_n =>
          pks.[l * wots_sig + c * spx_n + t] = nth W8.zero (wl_ch _sk _ps _a (_k + l) c 15) t)
     /\ (forall l, 0 <= l < 4 => wh.[2 * l] = chain)
           /\ (forall l, 0 <= l < 4 => Wots.Hash.lane cur l = wl_ch _sk _ps _a (_k + l) (to_uint chain) 0)). (* the chain starts: PRF *)
  + ecall (thash_x4_kp_correct (to_list seed) adrs_prf wh seeds). (* PRF of SK.seed in the four lanes (thash_x4_kp) *)
    while (0 <= l <= 4 /\ (forall l, 0 <= l < 4 => to_uint wh.[8 + l] = _k + l /\ to_uint kp.[l] = _k + l)
           /\ forall l', 0 <= l' < l => wh.[2 * l'] = chain /\ wh.[2 * l' + 1] = W32.zero). (* chain c, hash 0 in lanes l' < l *)
    * auto => &hr [#] hl0 hl1 hw hprev hl /=.            (* one lane *)
      split; 1: smt().                                   (* the counter *)
      split.                                             (* the key pairs ... *)
      - move=> l' hl'; rewrite !Array12.get_setE 1,2:/#. (* ... words 8 .. 11 *)
        rewrite (_ : 8 + l' <> 2 * l{hr} + 1) 1:/# (_ : 8 + l' <> 2 * l{hr}) 1:/# /=. (* are not written *)
        exact hw.                                       (* so kept *)
      move=> l' hl'; rewrite !Array12.get_setE 1..4:/#. (* the chain and hash words *)
      case: (l' = l{hr}) => [-> /= | hne]; 1: smt().    (* of the new lane *)
      rewrite (_ : 2 * l' <> 2 * l{hr} + 1) 1:/# (_ : 2 * l' <> 2 * l{hr}) 1:/# (_ : 2 * l' + 1 <> 2 * l{hr} + 1) 1:/# (_ : 2 * l' + 1 <> 2 * l{hr}) 1:/# /=. (* of an old lane *)
      by apply hprev; smt(). (* are kept *)
    auto => &hr [#] ha hk0 hk1 hseed hseeds hah hapr hapk hw hc0 hc1 hpks hc /=. (* the chain loop invariant, chain < len *)
    have hlt : to_uint chain{hr} < spx_len. (* as integers *)
    * move: hc; rewrite W32.ultE W32.of_uintK; smt(Wots.spx_len_bounds). (* by the loop test *)
    split; 1: smt().                               (* the lane loop starts *)
    move=> l0 wh0 hl [#] hl0 hl1 hw0 hprev r0 hr0. (* it ends; the PRF outputs *)
    do !(split; 1: smt()).                         (* the frame *)
    move=> l1 hl1'.                                (* lane l1 *)
    have [hwl _] := hw0 l1 hl1'.                   (* its key pair *)
    have [h2 h3] := hprev l1 _; 1: smt().          (* its chain and hash words *)
    rewrite hr0 1:// xk_adrsE 1:// hapr hwl h2 h3 W32.to_uint0 hseeds 1:// hseed. (* PRF with the PRF address of chain c, key pair k + l1 *)
    by rewrite wl_ch0. (* is the chain start *)
  seq 6 : (size _a = 32 /\ 0 <= _k /\ _k + 4 <= 4294967296 /\ to_list seed = _ps
           /\ (forall l, 0 <= l < 4 => Wots.Hash.lane seeds l = _sk)
           /\ adrs_of adrs_hash = setTypeAndClear _a WOTS_HASH
           /\ adrs_of adrs_prf = setTypeAndClear _a WOTS_PRF
           /\ adrs_of adrs_pk = setTypeAndClear _a WOTS_PK
           /\ (forall l, 0 <= l < 4 => to_uint wh.[8 + l] = _k + l /\ to_uint kp.[l] = _k + l)
           /\ 0 <= to_uint chain < spx_len
           /\ (forall l c t, 0 <= l < 4 => 0 <= c < to_uint chain => 0 <= t < spx_n =>
           pks.[l * wots_sig + c * spx_n + t] = nth W8.zero (wl_ch _sk _ps _a (_k + l) c 15) t)
           /\ (forall l, 0 <= l < 4 => wh.[2 * l] = chain)
           /\ (forall l, 0 <= l < 4 => Wots.Hash.lane next l = wl_ch _sk _ps _a (_k + l) (to_uint chain) 15)). (* the chain ends: 15 steps *)
  + seq 2 : (size _a = 32 /\ 0 <= _k /\ _k + 4 <= 4294967296 /\ to_list seed = _ps
             /\ (forall l, 0 <= l < 4 => Wots.Hash.lane seeds l = _sk)
             /\ adrs_of adrs_hash = setTypeAndClear _a WOTS_HASH
             /\ adrs_of adrs_prf = setTypeAndClear _a WOTS_PRF
             /\ adrs_of adrs_pk = setTypeAndClear _a WOTS_PK
             /\ (forall l, 0 <= l < 4 => to_uint wh.[8 + l] = _k + l /\ to_uint kp.[l] = _k + l)
             /\ 0 <= to_uint chain < spx_len
             /\ (forall l c t, 0 <= l < 4 => 0 <= c < to_uint chain => 0 <= t < spx_n =>
             pks.[l * wots_sig + c * spx_n + t] = nth W8.zero (wl_ch _sk _ps _a (_k + l) c 15) t)
             /\ (forall l, 0 <= l < 4 => wh.[2 * l] = chain)
             /\ to_uint pos = 14 /\ (forall l, 0 <= l < 4 => Wots.Hash.lane cur l = wl_ch _sk _ps _a (_k + l) (to_uint chain) (to_uint pos))). (* 14 steps, two per round *)
    * while (size _a = 32 /\ 0 <= _k /\ _k + 4 <= 4294967296 /\ to_list seed = _ps
             /\ (forall l, 0 <= l < 4 => Wots.Hash.lane seeds l = _sk)
             /\ adrs_of adrs_hash = setTypeAndClear _a WOTS_HASH
             /\ adrs_of adrs_prf = setTypeAndClear _a WOTS_PRF
             /\ adrs_of adrs_pk = setTypeAndClear _a WOTS_PK
             /\ (forall l, 0 <= l < 4 => to_uint wh.[8 + l] = _k + l /\ to_uint kp.[l] = _k + l)
             /\ 0 <= to_uint chain < spx_len
             /\ (forall l c t, 0 <= l < 4 => 0 <= c < to_uint chain => 0 <= t < spx_n =>
             pks.[l * wots_sig + c * spx_n + t] = nth W8.zero (wl_ch _sk _ps _a (_k + l) c 15) t)
             /\ (forall l, 0 <= l < 4 => wh.[2 * l] = chain)
             /\ 0 <= to_uint pos <= 14 /\ to_uint pos %% 2 = 0 /\ (forall l, 0 <= l < 4 => Wots.Hash.lane cur l = wl_ch _sk _ps _a (_k + l) (to_uint chain) (to_uint pos))). (* pos steps in cur *)
      - seq 5 : (size _a = 32 /\ 0 <= _k /\ _k + 4 <= 4294967296 /\ to_list seed = _ps
                 /\ (forall l, 0 <= l < 4 => Wots.Hash.lane seeds l = _sk)
                 /\ adrs_of adrs_hash = setTypeAndClear _a WOTS_HASH
                 /\ adrs_of adrs_prf = setTypeAndClear _a WOTS_PRF
                 /\ adrs_of adrs_pk = setTypeAndClear _a WOTS_PK
                 /\ (forall l, 0 <= l < 4 => to_uint wh.[8 + l] = _k + l /\ to_uint kp.[l] = _k + l)
                 /\ 0 <= to_uint chain < spx_len
                 /\ (forall l c t, 0 <= l < 4 => 0 <= c < to_uint chain => 0 <= t < spx_n =>
                 pks.[l * wots_sig + c * spx_n + t] = nth W8.zero (wl_ch _sk _ps _a (_k + l) c 15) t)
                 /\ (forall l, 0 <= l < 4 => wh.[2 * l] = chain)
                 /\ 1 <= to_uint pos <= 14 /\ to_uint pos %% 2 = 1 /\ (forall l, 0 <= l < 4 => Wots.Hash.lane cur l = wl_ch _sk _ps _a (_k + l) (to_uint chain) (to_uint pos - 1))
                 /\ (forall l, 0 <= l < 4 => Wots.Hash.lane next l = wl_ch _sk _ps _a (_k + l) (to_uint chain) (to_uint pos))). (* one step more in next *)
        + wp. (* pos + 1 *)
          ecall (thash_x4_kp_correct (to_list seed) adrs_hash wh cur). (* F of the four lanes (thash_x4_kp) *)
          while (size _a = 32 /\ 0 <= _k /\ _k + 4 <= 4294967296 /\ to_list seed = _ps
                 /\ (forall l, 0 <= l < 4 => Wots.Hash.lane seeds l = _sk)
                 /\ adrs_of adrs_hash = setTypeAndClear _a WOTS_HASH
                 /\ adrs_of adrs_prf = setTypeAndClear _a WOTS_PRF
                 /\ adrs_of adrs_pk = setTypeAndClear _a WOTS_PK
                 /\ (forall l, 0 <= l < 4 => to_uint wh.[8 + l] = _k + l /\ to_uint kp.[l] = _k + l)
                 /\ 0 <= to_uint chain < spx_len
                 /\ (forall l c t, 0 <= l < 4 => 0 <= c < to_uint chain => 0 <= t < spx_n =>
                 pks.[l * wots_sig + c * spx_n + t] = nth W8.zero (wl_ch _sk _ps _a (_k + l) c 15) t)
                 /\ (forall l, 0 <= l < 4 => wh.[2 * l] = chain)
                 /\ 0 <= to_uint pos < 14 /\ to_uint pos %% 2 = 0 /\ (forall l, 0 <= l < 4 => Wots.Hash.lane cur l = wl_ch _sk _ps _a (_k + l) (to_uint chain) (to_uint pos))
                 /\ 0 <= l <= 4 /\ forall l', 0 <= l' < l => wh.[2 * l' + 1] = pos). (* hash address pos in lanes l' < l *)
          * auto => &hr [#] ha hk0 hk1 hseed hseeds hah hapr hapk hw hc0 hc1 hpks hw2 hp0 hp1 hpe hcur hl0 hl1 hprev hl /=. (* one lane *)
            auto => &hr [#] ha hk0 hk1 hseed hseeds hah hapr hapk hw hc0 hc1 hpks hw2 hp0 hp1 hpe hcur hl0 hl1 hprev hl /=. (* one lane *)
            do 8! (split; 1: done). (* the frame *)
            split; 1: by move=> l' hl'; rewrite Array12.get_setE 1:/# (_ : 8 + l' <> 2 * l{hr} + 1) 1:/# /=; apply hw. (* the key pairs are kept *)
            split; 1: smt(). (* the chain bounds *)
            split; 1: done.  (* the chain ends *)
            split; 1: by move=> l' hl'; rewrite Array12.get_setE 1:/# (_ : 2 * l' <> 2 * l{hr} + 1) 1:/# /=; apply hw2. (* the chain words are kept *)
            split; 1: smt().                              (* the pos bounds *)
            do 2! (split; 1: done).                       (* the parity and the chain values *)
            split; 1: smt().                              (* the counter *)
            move=> l' hl'; rewrite Array12.get_setE 1:/#. (* the hash words *)
            case: (l' = l{hr}) => [-> //|hne].            (* the new one is pos *)
            by rewrite (_ : 2 * l' + 1 <> 2 * l{hr} + 1) 1:/# /=; apply hprev; smt(). (* the old ones are kept *)
          auto => &hr [#] ha hk0 hk1 hseed hseeds hah hapr hapk hw hc0 hc1 hpks hw2 hp0 hp1 hpe hcur hlt /=. (* the pos loop invariant, pos < 14 *)
          have hp14 : to_uint pos{hr} < 14 by move: hlt; rewrite W32.ultE W32.of_uintK. (* as integers *)
          have hpS : to_uint (pos{hr} + W32.one) = to_uint pos{hr} + 1 by rewrite W32.to_uintD_small /=; smt(). (* pos + 1 does not overflow *)
          split; 1: smt(). (* the lane loop starts *)
          move=> l0 wh0 hl [#] _ _ _ _ _ _ _ _ hw0 _ _ _ hw20 _ _ _ _ hl0 hl1 hodd r0 hr0. (* it ends; the F outputs *)
          rewrite hpS.                 (* pos + 1 *)
          do !(split; 1: smt()).       (* the frame, bounds and cur *)
          move=> l1 hl1'.              (* lane l1 *)
          have [hwl _] := hw0 l1 hl1'. (* its key pair *)
          rewrite hr0 1:// xk_adrsE 1:// hah hwl hw20 1:// hodd 1:/# hcur 1:// hseed. (* F with hash address pos of chain c ... *)
          by rewrite wl_chS. (* ... is one more step *)
        wp.                  (* pos + 1 *)
        ecall (thash_x4_kp_correct (to_list seed) adrs_hash wh next). (* F of the four lanes (thash_x4_kp) *)
        while (size _a = 32 /\ 0 <= _k /\ _k + 4 <= 4294967296 /\ to_list seed = _ps
                 /\ (forall l, 0 <= l < 4 => Wots.Hash.lane seeds l = _sk)
                 /\ adrs_of adrs_hash = setTypeAndClear _a WOTS_HASH
                 /\ adrs_of adrs_prf = setTypeAndClear _a WOTS_PRF
                 /\ adrs_of adrs_pk = setTypeAndClear _a WOTS_PK
                 /\ (forall l, 0 <= l < 4 => to_uint wh.[8 + l] = _k + l /\ to_uint kp.[l] = _k + l)
                 /\ 0 <= to_uint chain < spx_len
                 /\ (forall l c t, 0 <= l < 4 => 0 <= c < to_uint chain => 0 <= t < spx_n =>
                 pks.[l * wots_sig + c * spx_n + t] = nth W8.zero (wl_ch _sk _ps _a (_k + l) c 15) t)
                 /\ (forall l, 0 <= l < 4 => wh.[2 * l] = chain)
                 /\ 1 <= to_uint pos <= 14 /\ to_uint pos %% 2 = 1 /\ (forall l, 0 <= l < 4 => Wots.Hash.lane next l = wl_ch _sk _ps _a (_k + l) (to_uint chain) (to_uint pos))
                 /\ 0 <= l <= 4 /\ forall l', 0 <= l' < l => wh.[2 * l' + 1] = pos). (* hash address pos in lanes l' < l *)
        - auto => &hr [#] ha hk0 hk1 hseed hseeds hah hapr hapk hw hc0 hc1 hpks hw2 hp0 hp1 hpo hnext hl0 hl1 hprev hl /=. (* one lane *)
          do 8! (split; 1: done). (* the frame *)
          split; 1: by move=> l' hl'; rewrite Array12.get_setE 1:/# (_ : 8 + l' <> 2 * l{hr} + 1) 1:/# /=; apply hw. (* the key pairs are kept *)
          split; 1: smt(). (* the chain bounds *)
          split; 1: done.  (* the chain ends *)
          split; 1: by move=> l' hl'; rewrite Array12.get_setE 1:/# (_ : 2 * l' <> 2 * l{hr} + 1) 1:/# /=; apply hw2. (* the chain words are kept *)
          split; 1: smt().                              (* the pos bounds *)
          do 2! (split; 1: done).                       (* the parity and the chain values *)
          split; 1: smt().                              (* the counter *)
          move=> l' hl'; rewrite Array12.get_setE 1:/#. (* the hash words *)
          case: (l' = l{hr}) => [-> //|hne].            (* the new one is pos *)
          by rewrite (_ : 2 * l' + 1 <> 2 * l{hr} + 1) 1:/# /=; apply hprev; smt(). (* the old ones are kept *)
        auto => &hr [#] ha hk0 hk1 hseed hseeds hah hapr hapk hw hc0 hc1 hpks hw2 hp0 hp1 hpo hcur hnext /=. (* the odd step, pos <= 14 *)
        have hpS : to_uint (pos{hr} + W32.one) = to_uint pos{hr} + 1 by rewrite W32.to_uintD_small /=; smt(). (* pos + 1 does not overflow *)
        split; 1: smt(). (* the lane loop starts *)
        move=> l0 wh0 hl [#] _ _ _ _ _ _ _ _ hw0 _ _ _ hw20 _ _ _ hnx hl0 hl1 hodd r0 hr0. (* it ends; the F outputs *)
        rewrite hpS.                 (* pos + 1 *)
        do !(split; 1: smt()).       (* the frame and bounds, now even *)
        move=> l1 hl1'.              (* lane l1 *)
        have [hwl _] := hw0 l1 hl1'. (* its key pair *)
        rewrite hr0 1:// xk_adrsE 1:// hah hwl hw20 1:// hodd 1:/# hnx 1:// hseed. (* F with hash address pos of chain c ... *)
        by rewrite wl_chS 1:// 1:/#. (* ... is one more step *)
      auto => &hr [#] ha hk0 hk1 hseed hseeds hah hapr hapk hw hc0 hc1 hpks hw2 hcur /=. (* the pos loop starts at 0 *)
      split; 1: by do !(split; 1: smt()); smt(). (* with cur the chain start *)
      move=> cur0 pos0 wh0 hlt [#] *.            (* it ends *)
      have hge : 14 <= to_uint pos0 by move: hlt; rewrite W32.ultE W32.of_uintK /= /#. (* by the loop test *)
      by do !(split; 1: smt()); smt().                           (* at pos 14 *)
    wp.                                                          (* the msf *)
    ecall (thash_x4_kp_correct (to_list seed) adrs_hash wh cur). (* the last F of the four lanes (thash_x4_kp) *)
    while (size _a = 32 /\ 0 <= _k /\ _k + 4 <= 4294967296 /\ to_list seed = _ps
             /\ (forall l, 0 <= l < 4 => Wots.Hash.lane seeds l = _sk)
             /\ adrs_of adrs_hash = setTypeAndClear _a WOTS_HASH
             /\ adrs_of adrs_prf = setTypeAndClear _a WOTS_PRF
             /\ adrs_of adrs_pk = setTypeAndClear _a WOTS_PK
             /\ (forall l, 0 <= l < 4 => to_uint wh.[8 + l] = _k + l /\ to_uint kp.[l] = _k + l)
             /\ 0 <= to_uint chain < spx_len
             /\ (forall l c t, 0 <= l < 4 => 0 <= c < to_uint chain => 0 <= t < spx_n =>
             pks.[l * wots_sig + c * spx_n + t] = nth W8.zero (wl_ch _sk _ps _a (_k + l) c 15) t)
             /\ (forall l, 0 <= l < 4 => wh.[2 * l] = chain)
             /\ to_uint pos = 14 /\ (forall l, 0 <= l < 4 => Wots.Hash.lane cur l = wl_ch _sk _ps _a (_k + l) (to_uint chain) (to_uint pos))
             /\ 0 <= l <= 4 /\ forall l', 0 <= l' < l => wh.[2 * l' + 1] = pos). (* hash address 14 in lanes l' < l *)
    - auto => &hr [#] ha hk0 hk1 hseed hseeds hah hapr hapk hw hc0 hc1 hpks hw2 hp hcur hl0 hl1 hprev hl /=. (* one lane *)
      do 8! (split; 1: done). (* the frame *)
      split; 1: by move=> l' hl'; rewrite Array12.get_setE 1:/# (_ : 8 + l' <> 2 * l{hr} + 1) 1:/# /=; apply hw. (* the key pairs are kept *)
      split; 1: smt(). (* the chain bounds *)
      split; 1: done.  (* the chain ends *)
      split; 1: by move=> l' hl'; rewrite Array12.get_setE 1:/# (_ : 2 * l' <> 2 * l{hr} + 1) 1:/# /=; apply hw2. (* the chain words are kept *)
      do 2! (split; 1: done).                       (* the parity and the chain values *)
      split; 1: smt().                              (* the counter *)
      move=> l' hl'; rewrite Array12.get_setE 1:/#. (* the hash words *)
      case: (l' = l{hr}) => [-> //|hne].            (* the new one is pos *)
      by rewrite (_ : 2 * l' + 1 <> 2 * l{hr} + 1) 1:/# /=; apply hprev; smt(). (* the old ones are kept *)
    auto => &hr [#] ha hk0 hk1 hseed hseeds hah hapr hapk hw hc0 hc1 hpks hw2 hp hcur /=. (* at pos 14 *)
    split; 1: smt(). (* the lane loop starts *)
    move=> l0 wh0 hl [#] _ _ _ _ _ _ _ _ hw0 _ _ _ hw20 _ hc hl0 hl1 hodd r0 hr0. (* it ends; the F outputs *)
    do !(split; 1: smt()).       (* the frame *)
    move=> l1 hl1'.              (* lane l1 *)
    have [hwl _] := hw0 l1 hl1'. (* its key pair *)
    rewrite hr0 1:// xk_adrsE 1:// hah hwl hw20 1:// hodd 1:/# hc 1:// hseed hp. (* F with hash address 14 of chain c ... *)
    by rewrite (wl_chS _ _ _ _ _ 14) 1:// 1:/#. (* ... is the chain end *)
  have hcs : (spx_n = 16 /\ spx_len = 35) \/ (spx_n = 24 /\ spx_len = 51) \/ (spx_n = 32 /\ spx_len = 67). (* the three parameter sets *)
  - by have := tl_cases; smt().                          (* from n and len * n *)
  seq 2 : (#pre /\ to_uint off = to_uint chain * spx_n). (* the offset of chain c *)
  - auto => &hr [#] *.                                   (* chain * n *)
    rewrite W64.to_uintM_small !W64.of_uintK /= ?to_uint_zeroextu64. (* as integers ... *)
    + by case: hcs => [|[|]] [-> ?] /=; smt().              (* ... without overflow *)
    split; 1: done.                                         (* the frame *)
    by case: hcs => [|[|]] [-> ?] /=; smt(W32.to_uint_cmp). (* the offset *)
  wp.                                                       (* chain + 1 *)
  while (size _a = 32 /\ 0 <= _k /\ _k + 4 <= 4294967296 /\ to_list seed = _ps
         /\ (forall l, 0 <= l < 4 => Wots.Hash.lane seeds l = _sk)
         /\ adrs_of adrs_hash = setTypeAndClear _a WOTS_HASH
         /\ adrs_of adrs_prf = setTypeAndClear _a WOTS_PRF
         /\ adrs_of adrs_pk = setTypeAndClear _a WOTS_PK
         /\ (forall l, 0 <= l < 4 => to_uint wh.[8 + l] = _k + l /\ to_uint kp.[l] = _k + l)
         /\ 0 <= to_uint chain < spx_len
         /\ (forall l, 0 <= l < 4 => Wots.Hash.lane next l = wl_ch _sk _ps _a (_k + l) (to_uint chain) 15)
         /\ to_uint off = to_uint chain * spx_n
         /\ (forall l c t, 0 <= l < 4 => 0 <= c < to_uint chain => 0 <= t < spx_n =>
               pks.[l * wots_sig + c * spx_n + t] = nth W8.zero (wl_ch _sk _ps _a (_k + l) c 15) t)
         /\ 0 <= l <= 4
         /\ (forall l' t, 0 <= l' < l => 0 <= t < spx_n =>
               pks.[l' * wots_sig + to_uint chain * spx_n + t] = nth W8.zero (wl_ch _sk _ps _a (_k + l') (to_uint chain) 15) t)). (* chain c is written in lanes l' < l *)
  - wp. (* the lane counter *)
    while (size _a = 32 /\ 0 <= _k /\ _k + 4 <= 4294967296 /\ to_list seed = _ps
           /\ (forall l, 0 <= l < 4 => Wots.Hash.lane seeds l = _sk)
           /\ adrs_of adrs_hash = setTypeAndClear _a WOTS_HASH
           /\ adrs_of adrs_prf = setTypeAndClear _a WOTS_PRF
           /\ adrs_of adrs_pk = setTypeAndClear _a WOTS_PK
           /\ (forall l, 0 <= l < 4 => to_uint wh.[8 + l] = _k + l /\ to_uint kp.[l] = _k + l)
           /\ 0 <= to_uint chain < spx_len
           /\ (forall l, 0 <= l < 4 => Wots.Hash.lane next l = wl_ch _sk _ps _a (_k + l) (to_uint chain) 15)
           /\ to_uint off = to_uint chain * spx_n
           /\ (forall l c t, 0 <= l < 4 => 0 <= c < to_uint chain => 0 <= t < spx_n =>
                 pks.[l * wots_sig + c * spx_n + t] = nth W8.zero (wl_ch _sk _ps _a (_k + l) c 15) t)
           /\ 0 <= l < 4
           /\ (forall l' t, 0 <= l' < l => 0 <= t < spx_n =>
                 pks.[l' * wots_sig + to_uint chain * spx_n + t] = nth W8.zero (wl_ch _sk _ps _a (_k + l') (to_uint chain) 15) t)
           /\ inc = spx_n %/ 8 /\ 0 <= w <= inc
           /\ (forall t, 0 <= t < 8 * w =>
                 pks.[l * wots_sig + to_uint chain * spx_n + t] = nth W8.zero (wl_ch _sk _ps _a (_k + l) (to_uint chain) 15) t)). (* and its words w' < w in lane l *)
    + auto => &hr [#] ha hk0 hk1 hseed hseeds hah hapr hapk hw hc0 hc1 hnx hoff hold hl0 hl1 hcur -> hw0 hw1 hwk hlt /=. (* one word *)
      have hidx : to_uint (W64.of_int (l{hr} * spx_len * spx_n) + off{hr} + W64.of_int (8 * w{hr})) = l{hr} * wots_sig + to_uint chain{hr} * spx_n + 8 * w{hr}. (* the store offset *)
      * rewrite /wots_sig !W64.to_uintD_small !W64.of_uintK hoff. (* as integers ... *)
        - by have := hcs; case=> [|[|]] [hn hlen]; rewrite hn hlen /= !modz_small; smt(). (* ... without overflow *)
        - by have := hcs; case=> [|[|]] [hn hlen]; rewrite hn hlen /= !modz_small; smt(). (* ... without overflow *)
        - by have := hcs; case=> [|[|]] [hn hlen]; rewrite hn hlen /= !modz_small; smt(). (* ... without overflow *)
        by have := hcs; case=> [|[|]] [hn hlen]; rewrite hn hlen /= !modz_small; smt(). (* is l * W + c * n + 8 * w *)
      have hout : forall j, 0 <= j < wots_sig4 =>
        (Array_wots_sig4.init (WArray_wots_sig4.get8 (WArray_wots_sig4.set64_direct (WArray_wots_sig4.init8 (fun i => pks{hr}.[i])) (to_uint (W64.of_int (l{hr} * spx_len * spx_n) + off{hr} + W64.of_int (8 * w{hr}))) (WArray_sk_bytes.get64_direct (WArray_sk_bytes.init8 (fun i => next{hr}.[i])) (l{hr} * spx_n + 8 * w{hr}))))).[j]
        = if l{hr} * wots_sig + to_uint chain{hr} * spx_n + 8 * w{hr} <= j < l{hr} * wots_sig + to_uint chain{hr} * spx_n + 8 * w{hr} + 8
          then nth W8.zero (wl_ch _sk _ps _a (_k + l{hr}) (to_uint chain{hr}) 15) (j - (l{hr} * wots_sig + to_uint chain{hr} * spx_n))
          else pks{hr}.[j]. (* the store, bytewise *)
      * move=> j hj.        (* byte j *)
        rewrite Array_wots_sig4.initiE 1:// /= hidx WArray_wots_sig4.get8_set64_directE. (* of the store *)
        - by have := hcs; case=> [|[|]] [hn hlen]; rewrite /wots_sig hn hlen /=; smt(). (* from 0 ... *)
        - by have := hcs; case=> [|[|]] [hn hlen]; rewrite /wots_sig4 /wots_sig hn hlen /=; smt(). (* ... in the buffer *)
        case: (l{hr} * wots_sig + to_uint chain{hr} * spx_n + 8 * w{hr} <= j < l{hr} * wots_sig + to_uint chain{hr} * spx_n + 8 * w{hr} + 8) => hin /=; last by rewrite /get8 WArray_wots_sig4.initiE. (* outside the word: the old byte *)
        rewrite /get64_direct W8u8.pack8bE 1:/# W8u8.Pack.initiE 1:/# /= WArray_sk_bytes.initiE. (* inside: a byte of next ... *)
        - by have := hcs; case=> [|[|]] [hn hlen]; rewrite /sk_bytes hn /=; smt(). (* ... in the buffer *)
        rewrite -hnx 1:// /Wots.Hash.lane nth_mkseq 1:/#. (* ... of lane l *)
        by beta; congr; ring.                             (* at the same position *)
      do 9! (split; 1: done).                             (* the frame *)
      split; 1: smt().                                    (* the chain bounds *)
      do 2! (split; 1: done).                             (* next and the offset *)
      split.                                              (* the chains c < chain ... *)
      * move=> l0 c t hl hc ht.                           (* byte t of chain c in lane l0 *)
        rewrite hout.                                     (* the store ... *)
        - by have := hcs; case=> [|[|]] [hn hlen]; rewrite /wots_sig4 /wots_sig hn hlen /=; smt(). (* (in the buffer) *)
        rewrite (_ : !(l{hr} * wots_sig + to_uint chain{hr} * spx_n + 8 * w{hr} <= l0 * wots_sig + c * spx_n + t < l{hr} * wots_sig + to_uint chain{hr} * spx_n + 8 * w{hr} + 8)) /=. (* ... misses it *)
        - by have := hcs; case=> [|[|]] [hn hlen]; rewrite /wots_sig hn hlen /=; smt(). (* (an earlier chain) *)
        by apply hold.     (* as before *)
      split; 1: smt().     (* the lane bounds *)
      split.               (* chain c in the lanes l' < l ... *)
      * move=> l' t hl ht. (* byte t of lane l' *)
        rewrite hout.      (* the store ... *)
        - by have := hcs; case=> [|[|]] [hn hlen]; rewrite /wots_sig4 /wots_sig hn hlen /=; smt(). (* (in the buffer) *)
        rewrite (_ : !(l{hr} * wots_sig + to_uint chain{hr} * spx_n + 8 * w{hr} <= l' * wots_sig + to_uint chain{hr} * spx_n + t < l{hr} * wots_sig + to_uint chain{hr} * spx_n + 8 * w{hr} + 8)) /=. (* ... misses it *)
        - by have := hcs; case=> [|[|]] [hn hlen]; rewrite /wots_sig hn hlen /=; smt(). (* (an earlier lane) *)
        by apply hcur. (* as before *)
      split; 1: smt(). (* the word counter *)
      move=> t ht.     (* byte t of chain c in lane l *)
      rewrite hout.    (* the store *)
      - by have := hcs; case=> [|[|]] [hn hlen]; rewrite /wots_sig4 /wots_sig hn hlen /=; smt(). (* (in the buffer) *)
      case: (8 * w{hr} <= t) => hwt. (* the new word or an old one *)
      - by rewrite (_ : l{hr} * wots_sig + to_uint chain{hr} * spx_n + 8 * w{hr} <= l{hr} * wots_sig + to_uint chain{hr} * spx_n + t < l{hr} * wots_sig + to_uint chain{hr} * spx_n + 8 * w{hr} + 8) 1:/# /=; congr; ring. (* new: inside the store *)
      rewrite (_ : !(l{hr} * wots_sig + to_uint chain{hr} * spx_n + 8 * w{hr} <= l{hr} * wots_sig + to_uint chain{hr} * spx_n + t < l{hr} * wots_sig + to_uint chain{hr} * spx_n + 8 * w{hr} + 8)) 1:/# /=. (* old: outside the store *)
      by apply hwk; smt(). (* as before *)
    auto => &hr [#] ha hk0 hk1 hseed hseeds hah hapr hapk hw hc0 hc1 hnx hoff hold hl0 hl1 hcur hlt /=. (* one lane *)
    split.                    (* the word loop starts *)
    - do 9! (split; 1: done). (* the frame *)
      split; 1: smt().        (* the chain bounds *)
      do 5! (split; 1: done). (* the lanes before *)
      split; 1: by have := hcs; case=> [|[|]] [hn hlen]; rewrite hn. (* n / 8 words *)
      smt(). (* none written yet *)
    move=> pks0 w0 hw0 [#] _ _ _ _ _ _ _ _ _ _ _ _ _ hold0 _ _ hcur0 _ _ hwk0. (* it ends *)
    do 9! (split; 1: done).                                     (* the frame *)
    split; 1: smt().                                            (* the chain bounds *)
    do 3! (split; 1: done).                                     (* next, the offset, the chains before *)
    split; 1: smt().                                            (* the lane counter *)
    move=> l' t hl' ht.                                         (* byte t of lane l' <= l *)
    case: (l' = l{hr}) => [->|hne]; last by apply hcur0; smt(). (* an old lane is kept *)
    by apply hwk0; have := hcs; case=> [|[|]] [hn hlen]; move: hw0 ht; rewrite hn /=; smt(). (* lane l: all n / 8 words *)
  auto => &hr [#] ha hk0 hk1 hseed hseeds hah hapr hapk hw hc0 hc1 hold hw2 hnx hoff /=. (* the chain end of c *)
  have hcS : to_uint (chain{hr} + W32.one) = to_uint chain{hr} + 1 by rewrite W32.to_uintD_small /=; smt(Wots.spx_len_bounds). (* chain + 1 does not overflow *)
  split; 1: by do !(split; 1: smt()); smt(). (* the lane loop starts *)
  move=> l0 pks0 hl [#] _ _ _ _ _ _ _ _ _ _ _ _ _ hold0 hl0 hl1 hcur0. (* it ends *)
  rewrite hcS.              (* chain + 1 *)
  do 9! (split; 1: done).   (* the frame *)
  split; 1: smt().          (* the chain bounds *)
  move=> l1 c t hl1' hc ht. (* byte t of chain c <= chain *)
  case: (c = to_uint chain{hr}) => [->|hne]; last by apply hold0; smt(). (* an earlier chain *)
  by apply hcur0; smt().                                        (* chain c, all four lanes *)
auto => &hr [#] ha hk0 hk1 hseed hseeds hah hapr hapk hw -> /=. (* the chain loop starts at 0 *)
split; 1: smt(Wots.spx_len_bounds).                             (* with no chain written *)
move=> chain0 pks0 wh0 hc [#] _ _ _ _ _ _ _ _ _ hc0 hc1 hpks.   (* it ends *)
have hlen : to_uint chain0 = spx_len.                           (* after len chains *)
- move: hc; rewrite W32.ultE W32.of_uintK; smt(Wots.spx_len_bounds). (* by the loop test *)
rewrite hseed => r0 hres l hl.             (* the leaves of t_len_x4, lane l *)
rewrite hres 1:// wl_pkGen // 1:/#.        (* wots_pkGen is T_l of the chain ends *)
have [_ hkp] := hw l hl.                   (* key pair k + l *)
congr.                                     (* the same T_l arguments: *)
- by rewrite /tl_adrs adrs_of_kp hapk hkp. (* the PK address with key pair k + l *)
apply tl_m_blocks => //.                   (* and the chain ends, block by block *)
- by move=> c hc'; rewrite size_wl_ch.     (* of n bytes each *)
move=> c t hc' ht.                         (* byte t of chain c *)
by rewrite hpks // hlen.                   (* as written *)
qed.

(* The tree of the procedure: after height layer, every node of the
   subtree of node i at the heights below layer is in the flat tree. *)
lemma xmss_node_body_correct (_sk _ps : bytes) (_i _z : int) (_a : adrs) :
  hoare [ M.xmss_node :
       to_list skseed = _sk /\ to_list pkseed = _ps /\ to_uint i = _i /\ to_uint z = _z
    /\ adrs_of adrs = _a /\ 0 <= _z <= spx_hp /\ 0 <= _i < 2 ^ (spx_hp - _z)
    ==>
       to_list res.`1 = xmss_node R.p _sk _i _z _ps _a /\ slice (adrs_of res.`2) 0 16 = slice _a 0 16 ].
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
move=> ad ft lay na hexit [#] _ _ _ _ _ _ _ _ _ hsl hlay hft hna r ->. (* after the heights *)
rewrite W32.uleE hz /= in hexit.                     (* layer > z *)
have hl : to_uint lay = _z + 1 by smt().             (* so layer = z + 1 *)
split; last by exact hsl.                            (* the address keeps its top *)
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

(* The sibling of a node index is the index xor 1 (formosa-xmss
   Utils.xor1_even / xor1_odd). *)
lemma sib_xor (x : W32.t) : to_uint (x `^` W32.one) = sibling (to_uint x).
proof.
have hx := W32.to_uint_cmp x. (* x is below 2^32 *)
have E0 : W32.one.[0] by rewrite /W32.one bits2wE initiE //= /int2bs nth_mkseq. (* bit 0 of one is set *)
have E1 : forall k, 0 < k < 32 => W32.one.[k] = false by move=> k hk; rewrite get_to_uint /= divz_small //; smt(StdOrder.IntOrder.exprn_egt1). (* the other bits are not *)
rewrite /sibling; case: (to_uint x %% 2 = 0) => hp.              (* x even or odd *)
- have -> : x `^` W32.one = x + W32.one.                         (* even: xor 1 adds 1 *)
  + have w0E : x.[0] = false by rewrite get_to_uint /= /#.       (* bit 0 of x is clear *)
    rewrite wordP => j hj.                                       (* bitwise *)
    rewrite xorwE.                                               (* the xor of the bits *)
    case: (j = 0) => [-> | hj0].                                 (* bit 0 or a higher bit *)
    * rewrite E0 w0E /= eq_sym get_to_uint /= to_uintD_small /=. (* bit 0: x + 1 is odd ... *)
      - smt(pow2_32).                                            (* (x + 1 does not wrap) *)
      smt().                                                     (* ... so bit 0 is set *)
    rewrite E1 1:/# /= eq_sym !get_to_uint hj /= to_uintD_small; 1: smt(pow2_32). (* a higher bit: as in x *)
    do 4! congr.                                              (* the same quotient *)
    have -> : 2 ^ j = 2 * 2 ^ (j - 1) by rewrite -exprS 1:/#. (* 2^j = 2 * 2^(j-1) *)
    rewrite !divzMr 1?StdOrder.IntOrder.expr_ge0 ~-1://.      (* divide by 2 first *)
    by congr; rewrite /= divzDl.                              (* (x + 1) / 2 = x / 2 for x even *)
  by rewrite to_uintD_small /=; smt(pow2_32).                 (* x + 1 does not wrap *)
have -> : x `^` W32.one = x - W32.one.                        (* odd: xor 1 subtracts 1 *)
- have w0E : x.[0] by rewrite get_to_uint /= /#.              (* bit 0 of x is set *)
  rewrite wordP => j hj.                                      (* bitwise *)
  rewrite xorwE.                                              (* the xor of the bits *)
  case: (j = 0) => [-> | hj0]; [rewrite E0 | rewrite E1 1:/#] => /=. (* bit 0 or a higher bit *)
  + by rewrite !get_to_uint /= to_uintB 2:/# uleE /#.            (* bit 0: x - 1 is even *)
  rewrite !get_to_uint hj /= to_uintB /=; 1: by rewrite uleE /#. (* a higher bit: as in x *)
  do 4! congr.                                                   (* the same quotient *)
  have -> : 2 ^ j = 2 * 2 ^ (j - 1) by rewrite -exprS 1:/#.      (* 2^j = 2 * 2^(j-1) *)
  rewrite !divzMr 1?StdOrder.IntOrder.expr_ge0 ~-1://.           (* divide by 2 first *)
  congr => /#.                                                   (* (x - 1) / 2 = x / 2 for x odd *)
by rewrite to_uintB 1:uleE /#.                                   (* x - 1 does not wrap *)
qed.

(* xmss_node only reads the first 16 bytes of ADRS (layer and tree
   address): every other field is set by setTypeAndClear. *)
lemma xmss_node_top (sk ps : bytes) (i z : int) (a b : adrs) : 0 <= z => slice a 0 16 = slice b 0 16 =>
  xmss_node R.p sk i z ps a = xmss_node R.p sk i z ps b.
proof.
move=> hz hab.                            (* the same top 16 bytes *)
elim: z hz i => [|z hz ih] i.             (* by induction on the height, for every node *)
- by rewrite !xmss_node0 (clear_top a b). (* a leaf: the same WOTS+ address *)
have hz1 : 0 < z + 1 by rewrite ltzS.     (* a parent *)
rewrite (xmss_nodeS _ _ _ _ a hz1) (xmss_nodeS _ _ _ _ b hz1) /=. (* one level (not `!`: it would unfold forever) *)
by rewrite (clear_top a b) // !ih. (* the same tree address and children *)
qed.

(* __xmss_node also keeps the first 16 bytes of ADRS. *)
lemma xmss_node_top_correct (_sk_seed _pk_seed : bytes) (_i _z : int) (_a : adrs) :
  hoare [ M.__xmss_node :
       to_list skseed = _sk_seed
    /\ to_list pkseed = _pk_seed
    /\ to_uint i = _i
    /\ to_uint z = _z
    /\ adrs_of adrs = _a
    /\ 0 <= _z <= R.p.`hp
    /\ 0 <= _i < 2 ^ (R.p.`hp - _z)
    ==>
       to_list res.`1 = xmss_node R.p _sk_seed _i _z _pk_seed _a
    /\ slice (adrs_of res.`2) 0 16 = slice _a 0 16 ].
proof.
proc.                                                     (* replace the procedure by its body *)
wp.                                                       (* the copies of the result *)
call (xmss_node_body_correct _sk_seed _pk_seed _i _z _a). (* the tree and its address (xmss_node_body_correct) *)
by auto => /> /#.                                         (* spx_hp is p.`hp *)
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
proof.
proc.               (* the body of __xmss_sign *)
inline M.xmss_sign. (* the inner xmss_sign *)
wp.                 (* the copy of the WOTS+ signature *)
ecall (Wots.wots_sign_correct (to_list m0) (to_list skseed0) (to_list pkseed0) (adrs_of adrs0)). (* the WOTS+ signature (WotsT) *)
wp. (* the WOTS+ buffer *)
ecall (Wots.Adrs.setKeyPairAddress_correct (adrs_of adrs0) (to_uint idx0)). (* key pair idx *)
ecall (Wots.Adrs.setTypeAndClear_correct (adrs_of adrs0) 0). (* type WOTS_HASH *)
wp.                                                          (* after the loop *)
while (to_list m0 = _m /\ to_list skseed0 = _sk_seed /\ to_list pkseed0 = _pk_seed /\ to_uint idx0 = _idx
       /\ 0 <= _idx < 2 ^ spx_hp /\ size _a = 32 /\ slice (adrs_of adrs0) 0 16 = slice _a 0 16
       /\ 0 <= to_uint j <= spx_hp /\ to_uint k = sibling (_idx %/ 2 ^ to_uint j)
       /\ to_uint offset = wots_sig + to_uint j * spx_n
       /\ (forall jj, 0 <= jj < to_uint j => size (xmss_node R.p _sk_seed (sibling (_idx %/ 2 ^ jj)) jj _pk_seed _a) = spx_n)
       /\ (forall jj t, 0 <= jj < to_uint j => 0 <= t < spx_n =>
             sig_xmss0.[wots_sig + jj * spx_n + t] = nth W8.zero (xmss_node R.p _sk_seed (sibling (_idx %/ 2 ^ jj)) jj _pk_seed _a) t)). (* auth nodes of heights jj < j at offset wots_sig + jj * n *)
- wp. (* the copy and the counters *)
  ecall (xmss_node_top_correct _sk_seed _pk_seed (to_uint k) (to_uint j) (adrs_of adrs0)). (* the sibling node at height j *)
  auto => &hr [#] hm hsk hps hidx hi0 hi1 ha htop hj0 hj1 hk hoff hsz hsig hlt /=. (* one height *)
  have hH := spx_hp_bounds.                       (* h' is 3 .. 9 *)
  have hhp : spx_hp = R.p.`hp by rewrite /spx_hp. (* h' of the parameters *)
  have hjl : to_uint j{hr} < spx_hp by move: hlt; rewrite W32.ultE W32.of_uintK modz_small //; smt(). (* j < h' *)
  have hjS : to_uint (j{hr} + W32.one) = to_uint j{hr} + 1 by rewrite W32.to_uintD_small /=; smt(). (* j + 1 does not wrap *)
  have hpw : 2 ^ (spx_hp - to_uint j{hr}) * 2 ^ to_uint j{hr} = 2 ^ spx_hp. (* 2^(h'-j) * 2^j = 2^h' *)
  - by rewrite -exprD_nneg 1,2:/# (_ : spx_hp - to_uint j{hr} + to_uint j{hr} = spx_hp) 1:/#. (* exponents add up *)
  have hx0 : 0 <= _idx %/ 2 ^ to_uint j{hr} by apply divz_ge0; [apply StdOrder.IntOrder.expr_gt0 | ]. (* the node index is >= 0 *)
  have hx1 : _idx %/ 2 ^ to_uint j{hr} < 2 ^ (spx_hp - to_uint j{hr}) by rewrite ltz_divLR 1:StdOrder.IntOrder.expr_gt0 // hpw. (* ... and < 2^(h'-j) *)
  have hev : 2 ^ (spx_hp - to_uint j{hr}) %% 2 = 0 by rewrite (_ : spx_hp - to_uint j{hr} = (spx_hp - to_uint j{hr} - 1) + 1) 1:/# exprS 1:/# modzMr. (* 2^(h'-j) is even *)
  split; 1: by rewrite -hhp hk hsk hps /sibling /=; smt(). (* the pre of __xmss_node: the sibling is in range *)
  move=> _ [r ad] /= [hr hra].                             (* the node and its address *)
  have hnode : to_list r = xmss_node R.p _sk_seed (sibling (_idx %/ 2 ^ to_uint j{hr})) (to_uint j{hr}) _pk_seed _a by rewrite hr hk (xmss_node_top _ _ _ _ _ _a) // htop. (* it is the spec node for _a *)
  do 4! (split; 1: done).                                     (* the inputs are unchanged *)
  split; 1: smt().                                            (* idx bounds *)
  split; 1: done.                                             (* size _a *)
  split; 1: by rewrite hra htop.                              (* the address keeps its top *)
  split; 1: smt().                                            (* j + 1 <= h' *)
  split.                                                      (* k *)
  - rewrite sib_xor hjS /(`>>`) /= W32.to_uint_shr // hk /=.  (* ((k >> 1) ^ 1) is sibling (idx / 2^(j+1)) *)
    congr.                                                    (* under sibling *)
    rewrite exprSr // divzMr 1:StdOrder.IntOrder.expr_ge0 //. (* idx / 2^(j+1) = idx / 2^j / 2 *)
    by move: (_idx %/ 2 ^ to_uint j{hr}) => x; rewrite /sibling; case: (x %% 2 = 0) => hx2 /=; smt(). (* sibling x / 2 = x / 2 *)
  have hws : wots_sig <= 2144 by rewrite tl_wsig; have := tl_cases; smt(). (* the WOTS+ signature is small *)
  have hjn : (to_uint j{hr} + 1) * spx_n <= 9 * 32 by have hn := Wots.Hash.spx_n_bounds; apply StdOrder.IntOrder.ler_pmul; smt(). (* so is the auth path *)
  have hn := Wots.Hash.spx_n_bounds. (* n is 16 .. 32 *)
  have hwp : 0 <= wots_sig by rewrite tl_wsig; smt(Wots.spx_len_bounds). (* wots_sig >= 0 *)
  rewrite hjS.                               (* j + 1 *)
  split.                                     (* offset *)
  - rewrite W64.to_uintD_small W64.of_uintK. (* offset + n does not wrap *)
    + rewrite modz_small; smt(pow2_64).      (* the bound *)
    rewrite modz_small; 1: smt(pow2_64).     (* n *)
    rewrite hoff; ring.                      (* wots_sig + (j + 1) * n *)
  split.                                     (* the node sizes *)
  - move=> jj hjj.                           (* height jj <= j *)
    case: (jj = to_uint j{hr}) => [->|hne]; 1: by rewrite -hnode Array_spx_n.size_to_list. (* the new node has n bytes *)
    by apply hsz; smt(). (* the older ones too *)
  move=> jj t hjj ht.    (* byte t of the node of height jj *)
  have hjn2 : (jj + 1) * spx_n <= spx_hp * spx_n by apply StdOrder.IntOrder.ler_wpmul2r; smt(). (* inside the auth path *)
  have hjn0 : 0 <= jj * spx_n by apply StdOrder.IntOrder.mulr_ge0; smt(). (* its offset is >= 0 *)
  rewrite Array_xmss_sig.initiE /=; 1: by rewrite /xmss_sig; smt(). (* the byte of the copy *)
  rewrite hoff.                           (* offset *)
  case: (jj = to_uint j{hr}) => [->|hne]. (* the new node or an older one *)
  - rewrite (_ : wots_sig + to_uint j{hr} * spx_n <= wots_sig + to_uint j{hr} * spx_n + t < wots_sig + to_uint j{hr} * spx_n + spx_n) 1:/# /=. (* inside the window *)
    rewrite (_ : wots_sig + to_uint j{hr} * spx_n + t - (wots_sig + to_uint j{hr} * spx_n) = t) 1:/#. (* byte t of the node *)
    by rewrite -hnode /Array_spx_n.to_list nth_mkseq. (* is byte t of the spec node *)
  have hjj2 : (jj + 1) * spx_n <= to_uint j{hr} * spx_n by apply StdOrder.IntOrder.ler_wpmul2r; smt(). (* an older node ends before the window *)
  rewrite (_ : !(wots_sig + to_uint j{hr} * spx_n <= wots_sig + jj * spx_n + t < wots_sig + to_uint j{hr} * spx_n + spx_n)) 1:/# /=. (* outside the window *)
  by apply hsig; smt().                            (* unchanged *)
wp; skip => &hr [#] hm hsk hps hidx ha hi0 hi1.    (* loop entry and exit *)
move: hm hsk hps hidx ha => /= hm hsk hps hidx ha. (* the inputs *)
have hhp : spx_hp = R.p.`hp by rewrite /spx_hp.    (* h' of the parameters *)
have hH := spx_hp_bounds.                          (* h' is 3 .. 9 *)
have hn := Wots.Hash.spx_n_bounds.                 (* n is 16 .. 32 *)
have hws : wots_sig <= 2144 by rewrite tl_wsig; have := tl_cases; smt(). (* the WOTS+ signature is small *)
have hwp : 0 <= wots_sig by rewrite tl_wsig; smt(Wots.spx_len_bounds). (* wots_sig >= 0 *)
split. (* entry, then exit *)
- rewrite hm hsk hps hidx -ha size_adrs_of sib_xor hidx hhp hi0 /=. (* j = 0, k = idx ^ 1 *)
  split; 1: smt().                                     (* idx < 2^h' *)
  split; 1: smt().                                     (* 0 <= h' *)
  split; 2: smt().                                     (* no node yet *)
  by rewrite W64.of_uintK modz_small //; smt(pow2_64). (* offset = wots_sig *)
move=> ad j0 k0 off sx hexit [#] _ _ _ _ _ _ _ htop hj0 hj1 _ _ hsz hsig r1 hr1 r2 hr2 [sw ad2] /= hsw. (* after the loop *)
have hjE : to_uint j0 = spx_hp by move: hexit; rewrite W32.ultE W32.of_uintK modz_small //; smt(pow2_32). (* all h' heights *)
have hwa : adrs_of r2 = setKeyPairAddress (setTypeAndClear _a WOTS_HASH) _idx by rewrite hr2 hr1 hidx (clear_top _ _a) //. (* the WOTS+ address of the spec *)
rewrite /xmss_sign /= -hwa -hm -hsk -hps -hsw. (* the spec signature *)
have hszw : size (to_list sw) = wots_sig by rewrite Array_wots_sig.size_to_list. (* the WOTS+ part has wots_sig bytes *)
rewrite hsk hps. (* the seeds *)
have hall : forall x, x \in map (fun (j1 : int) => xmss_node R.p _sk_seed (sibling (_idx %/ 2 ^ j1)) j1 _pk_seed _a) (range 0 R.p.`hp) => size x = spx_n. (* every auth node has n bytes *)
- move=> x /mapP [jj [hjj ->]].                       (* the node of height jj *)
  by apply hsz; move: hjj; rewrite mem_range hjE hhp. (* jj < h' *)
have hszf := size_flatten' spx_n _ hall.              (* the auth path has h' * n bytes *)
rewrite size_map size_range /= in hszf.               (* h' nodes *)
apply (eq_from_nth W8.zero).                          (* byte by byte *)
- rewrite Array_xmss_sig.size_to_list size_cat hszw hszf /xmss_sig. (* the sizes *)
  rewrite -hhp. (* h' *)
  have hp0 : 0 <= spx_hp * spx_n by apply StdOrder.IntOrder.mulr_ge0; smt(). (* the auth path size is >= 0 *)
  rewrite (_ : max 0 spx_hp = spx_hp) 1:/# (_ : max 0 (wots_sig + spx_hp * spx_n) = wots_sig + spx_hp * spx_n) 1:/#. (* no max *)
  by rewrite mulrC.                                  (* n * h' *)
move=> i; rewrite Array_xmss_sig.size_to_list => hi. (* byte i *)
rewrite {1}/Array_xmss_sig.to_list nth_mkseq 1:/# /= Array_xmss_sig.initiE 1:/# /= nth_cat hszw. (* the final copy, and the concatenation *)
case: (i < wots_sig) => hiw. (* the WOTS+ part or the auth path *)
- by rewrite (_ : 0 <= i) 1:/# /= /Array_wots_sig.to_list nth_mkseq 1:/#. (* the WOTS+ signature *)
rewrite (_ : (0 <= i && false) = false) 1:/# /=. (* the loop's bytes *)
rewrite (BitEncoding.BitChunking.nth_flatten _ spx_n); 1: by apply/List.allP. (* byte (i - wots_sig) mod n of node (i - wots_sig) / n *)
have hq0 : 0 <= (i - wots_sig) %/ spx_n by apply divz_ge0; smt(). (* the height is >= 0 *)
have hq1 : (i - wots_sig) %/ spx_n < spx_hp by rewrite ltz_divLR 1:/#; smt(). (* ... and < h' *)
have hr0 := modz_ge0 (i - wots_sig) spx_n _; 1: smt().   (* the byte is >= 0 *)
have hr1' := ltz_pmod (i - wots_sig) spx_n _; 1: smt().  (* ... and < n *)
rewrite (nth_map 0) 1:size_range 1:/# nth_range 1:/# /=. (* the node of that height *)
rewrite -hsig 1:/# 1:/#.                                 (* the loop invariant *)
congr; smt(divz_eq).                                     (* i = wots_sig + q * n + r *)
qed.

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

(* The tree index that was set is read back. *)
lemma getTI_setTI (a : adrs) (i : int) : size a = 32 => 0 <= i < 4294967296 =>
  getTreeIndex (setTreeIndex a i) = i.
proof.
move=> ha hi.                                                 (* a 32-byte ADRS, a 32-bit tree index *)
have h28 : size (slice a 0 28) = 28 by rewrite size_slice /#. (* the first 28 bytes *)
rewrite /getTreeIndex /setHashAddress /slice.                 (* bytes 28 .. 31 *)
rewrite drop_cat -/(slice a 0 28) h28 /= drop0 take_oversize 1:size_toByte4 //. (* are toByte i 4 *)
by rewrite toInt_toByte // modz_small /#. (* decode to i *)
qed.

(* Setting the tree height keeps the tree index. *)
lemma getTI_setTH (a : adrs) (z : int) : size a = 32 =>
  getTreeIndex (setTreeHeight a z) = getTreeIndex a.
proof.
move=> ha.                                                    (* a 32-byte ADRS *)
have h24 : size (slice a 0 24) = 24 by rewrite size_slice /#. (* the first 24 bytes *)
rewrite /getTreeIndex /setChainAddress.                       (* bytes 28 .. 31 of both *)
congr.                                                        (* the same bytes *)
rewrite /slice -catA drop_cat -/(slice a 0 24) h24 /=.        (* skip the first 24 bytes *)
rewrite drop_cat size_toByte4 /= drop0.                       (* and the 4 height bytes *)
by rewrite take_oversize // size_take // size_drop /#.        (* the last 4 bytes of a *)
qed.

(* One step of the authentication path loop of xmss_pkFromSig (lines 9 to
   17), on (node, ADRS) at height k. *)
op pfs_step (ps auth : bytes) (idx : int) (st : bytes * adrs) (k : int) : bytes * adrs =
  let node = st.`1 in
  let a = setTreeHeight st.`2 (k + 1) in
  let auth_k = slice auth (k * R.p.`n) ((k + 1) * R.p.`n) in
  if (idx %/ 2 ^ k) %% 2 = 0 then
    let a = setTreeIndex a (getTreeIndex a %/ 2) in (H R.p ps a (node ++ auth_k), a)
  else
    let a = setTreeIndex a ((getTreeIndex a - 1) %/ 2) in (H R.p ps a (auth_k ++ node), a).

(* The (node, ADRS) of xmss_pkFromSig after the first k steps. *)
op pfs_st (idx : int) (sig m ps : bytes) (a : adrs) (k : int) : bytes * adrs =
  foldl (pfs_step ps (slice sig (len R.p * R.p.`n) ((len R.p + R.p.`hp) * R.p.`n)) idx)
    (wots_pkFromSig R.p (slice sig 0 (len R.p * R.p.`n)) m ps (setKeyPairAddress (setTypeAndClear a WOTS_HASH) idx),
     setTreeIndex (setTypeAndClear (setKeyPairAddress (setTypeAndClear a WOTS_HASH) idx) TREE) idx)
    (range 0 k).

(* xmss_pkFromSig is the node after h' steps. *)
lemma pfs_stE (idx : int) (sig m ps : bytes) (a : adrs) :
  xmss_pkFromSig R.p idx sig m ps a = (pfs_st idx sig m ps a R.p.`hp).`1.
proof.
by rewrite /xmss_pkFromSig /pfs_st /pfs_step. (* the same fold *)
qed.

(* Before any step: the WOTS+ public key and the leaf ADRS. *)
lemma pfs_st0 (idx : int) (sig m ps : bytes) (a : adrs) :
  pfs_st idx sig m ps a 0
  = (wots_pkFromSig R.p (slice sig 0 (len R.p * R.p.`n)) m ps (setKeyPairAddress (setTypeAndClear a WOTS_HASH) idx),
     setTreeIndex (setTypeAndClear (setKeyPairAddress (setTypeAndClear a WOTS_HASH) idx) TREE) idx).
proof.
by rewrite /pfs_st range_geq. (* no step *)
qed.

(* Step k + 1 is pfs_step on the state after k steps. *)
lemma pfs_stS (idx : int) (sig m ps : bytes) (a : adrs) (k : int) : 0 <= k =>
  pfs_st idx sig m ps a (k + 1)
  = pfs_step ps (slice sig (len R.p * R.p.`n) ((len R.p + R.p.`hp) * R.p.`n)) idx (pfs_st idx sig m ps a k) k.
proof.
move=> hk.                                 (* k >= 0 *)
by rewrite /pfs_st rangeSr // foldl_rcons. (* the last step of the fold *)
qed.

(* The n bytes at offset wots_sig + k n of SIG_XMSS are AUTH[k]. *)
lemma pfs_auth (sx : W8.t Array_xmss_sig.t) (k : int) : 0 <= k < spx_hp =>
  to_list (Array_spx_n.init (fun i => sx.[wots_sig + k * spx_n + i]))
  = slice (slice (to_list sx) (len R.p * R.p.`n) ((len R.p + R.p.`hp) * R.p.`n)) (k * R.p.`n) ((k + 1) * R.p.`n).
proof.
move=> hk.                                      (* a height below h' *)
have hn := Wots.Hash.spx_n_bounds.              (* n is 16 .. 32 *)
have hhp : spx_hp = R.p.`hp by rewrite /spx_hp. (* h' of the parameters *)
have hwp : 0 <= wots_sig by rewrite tl_wsig; smt(Wots.spx_len_bounds). (* wots_sig >= 0 *)
have hxs : xmss_sig = wots_sig + spx_hp * spx_n by rewrite /xmss_sig. (* the signature size *)
have hk1 : (k + 1) * spx_n <= spx_hp * spx_n by apply StdOrder.IntOrder.ler_wpmul2r; smt(). (* AUTH[k] ends inside AUTH *)
have hk0 : 0 <= k * spx_n by apply StdOrder.IntOrder.mulr_ge0; smt(). (* and starts at >= 0 *)
rewrite Wots.p_n Wots.p_len -tl_wsig -hhp (_ : (spx_len + spx_hp) * spx_n = wots_sig + spx_hp * spx_n) 1:tl_wsig 1:/#. (* the spec sizes *)
rewrite /slice drop_take 1:/# take_take. (* take/drop of take/drop *)
rewrite ifT 1:/# drop_drop 1,2:/# (_ : (k + 1) * spx_n - k * spx_n = spx_n) 1:/#. (* n bytes from wots_sig + k n *)
apply (eq_from_nth W8.zero). (* byte by byte *)
- rewrite Array_spx_n.size_to_list size_take 1:/# size_drop 1:/# Array_xmss_sig.size_to_list; smt(). (* n bytes each *)
move=> i; rewrite Array_spx_n.size_to_list => hi. (* byte i *)
rewrite nth_take 1,2:/# nth_drop 1,2:/#.          (* of the slice *)
rewrite {1}/Array_spx_n.to_list nth_mkseq 1:/# /= Array_spx_n.initiE 1:/# /=. (* of the copy *)
rewrite /Array_xmss_sig.to_list nth_mkseq 1:/#. (* of SIG_XMSS *)
by rewrite /= (_ : k * spx_n + wots_sig + i = wots_sig + k * spx_n + i) 1:/#. (* the same index *)
qed.

(* The first wots_sig bytes of SIG_XMSS are the WOTS+ signature. *)
lemma pfs_wsig (sx : W8.t Array_xmss_sig.t) :
  to_list (Array_wots_sig.init (fun i => sx.[0 + i])) = slice (to_list sx) 0 (len R.p * R.p.`n).
proof.
have hwp : 0 <= wots_sig by rewrite tl_wsig; smt(Wots.spx_len_bounds). (* wots_sig >= 0 *)
have hxs : xmss_sig = wots_sig + spx_hp * spx_n by rewrite /xmss_sig. (* the signature size *)
have hH := spx_hp_bounds.                             (* h' is 3 .. 9 *)
have hn := Wots.Hash.spx_n_bounds.                    (* n is 16 .. 32 *)
rewrite Wots.p_n Wots.p_len -tl_wsig /slice drop0 /=. (* the first wots_sig bytes *)
apply (eq_from_nth W8.zero).                          (* byte by byte *)
- by rewrite Array_wots_sig.size_to_list size_take 1:/# Array_xmss_sig.size_to_list; smt(). (* wots_sig bytes each *)
move=> i; rewrite Array_wots_sig.size_to_list => hi. (* byte i *)
rewrite nth_take 1,2:/# {1}/Array_wots_sig.to_list nth_mkseq 1:/# /= Array_wots_sig.initiE 1:/# /=. (* of the copy *)
by rewrite /Array_xmss_sig.to_list nth_mkseq 1:/#. (* of SIG_XMSS *)
qed.

(* __wots_pkfromsig gives ADRS back unchanged. *)
lemma wots_pkFromSig_adrs (_s _m _ps : bytes) (_a : W32.t Array8.t) :
  hoare [ M.__wots_pkfromsig :
    to_list sig_wots = _s /\ to_list m = _m /\ to_list pkseed = _ps /\ adrs = _a ==>
    to_list res.`1 = wots_pkFromSig R.p _s _m _ps (adrs_of _a) /\ res.`2 = _a ].
proof.
conseq (Wots.wots_pkFromSig_correct _s _m _ps (adrs_of _a)) (_ : adrs = _a ==> res.`2 = _a) => //. (* the key (WotsT), and ADRS *)
proc; inline M.wots_pkfromsig.     (* the body *)
wp.                                (* the copies of the result *)
do 6! (wp; call (_ : true) => //). (* T_len, the ADRS calls and the chains do not touch ADRS *)
while (adrs0 = _a); 1: by auto.    (* nor does the stop loop ... *)
wp.                                (* its counter *)
while (adrs0 = _a); 1: by auto.    (* ... or the copy loop *)
wp; call (_ : true) => //.         (* nor the digits *)
by auto.                           (* ADRS is never assigned *)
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
proof.
proc.                                        (* the body of __xmss_pkfromsig *)
inline M.xmss_pkfromsig.                     (* the inner xmss_pkfromsig *)
wp.                                          (* the copies of the result *)
ecall (Wots.Hash.copy_nbytes_correct node0). (* line 19: the root is node[0] *)
wp.                                          (* after the path *)
while (to_list pkseed0 = _pk_seed /\ to_list sig_xmss0 = _sig /\ 0 <= _idx < 2 ^ spx_hp
       /\ 0 <= to_uint k <= spx_hp /\ to_uint idx_auth = _idx %/ 2 ^ to_uint k
       /\ to_uint offset = wots_sig + to_uint k * spx_n
       /\ getTreeIndex (adrs_of adrs0) = _idx %/ 2 ^ to_uint k
       /\ (to_list node0, adrs_of adrs0) = pfs_st _idx _sig _m _pk_seed _a (to_uint k)). (* (node, ADRS) after k steps; tree index idx / 2^k *)
- exists* (to_list node0), (adrs_of adrs0), k. (* the state before the step *)
  elim* => N A K.                              (* named N, A, K *)
  seq 5 : (to_list pkseed0 = _pk_seed /\ to_list sig_xmss0 = _sig /\ 0 <= _idx < 2 ^ spx_hp
           /\ k = K /\ 0 <= to_uint K < spx_hp /\ to_uint idx_auth = _idx %/ 2 ^ to_uint K
           /\ to_uint offset = wots_sig + to_uint K * spx_n
           /\ size A = 32 /\ getTreeIndex A = _idx %/ 2 ^ to_uint K
           /\ to_list node0 = N /\ (N, A) = pfs_st _idx _sig _m _pk_seed _a (to_uint K)
           /\ adrs_of adrs0 = setTreeHeight A (to_uint K + 1)
           /\ to_uint check_0 = (_idx %/ 2 ^ to_uint K) %% 2). (* line 9 and the parity of the node *)
  + wp.                                                        (* the parity *)
    ecall (Wots.Adrs.setTreeHeight_correct (adrs_of adrs0) (to_uint height)). (* line 9: tree height k + 1 (AdrsT) *)
    auto => &hr [#] -> -> -> hps hsg hi0 hi1 hk0 hk1 hia hoff hti hst hlt /=. (* one step *)
    move=> r hr.              (* the new ADRS *)
    have hH := spx_hp_bounds. (* h' is 3 .. 9 *)
    have hkl : to_uint k{hr} < spx_hp by move: hlt; rewrite W32.ultE W32.of_uintK modz_small //; smt(). (* k < h' *)
    have hkS : to_uint (k{hr} + W32.one) = to_uint k{hr} + 1 by rewrite W32.to_uintD_small /=; smt(). (* k + 1 does not wrap *)
    have hand : to_uint (idx_auth{hr} `&` W32.one) = to_uint idx_auth{hr} %% 2. (* x & 1 is x mod 2 *)
    - by rewrite (_ : W32.one = W32.of_int (2 ^ 1 - 1)) // W32.to_uint_and_mod. (* the low bit *)
    by rewrite hr hkS hand hia size_adrs_of /=; smt(). (* the facts hold *)
  wp.                                                  (* the counters *)
  ecall (Wots.Hash.copy_nbytes_correct node1).         (* line 17: node[0] <- node[1] *)
  wp.                                                  (* the msf *)
  ecall (Wots.Hash.H_correct (to_list pkseed0) (adrs_of adrs0) (to_list buf0) (to_list buf1)). (* lines 12 / 15: H (HashT) *)
  if. (* the node is a left or a right child *)
  + ecall (Wots.Hash.copy_nbytes_correct (Array_spx_n.init (fun i => sig_xmss0.[to_uint offset + i]))). (* the right input: AUTH[k] *)
    ecall (Wots.Hash.copy_nbytes_correct node0). (* the left input: node[0] *)
    ecall (Wots.Adrs.setTreeIndex_correct (adrs_of adrs0) (to_uint idx_tree)). (* line 11: the parent index (AdrsT) *)
    wp.                                                     (* its shift *)
    ecall (Wots.Adrs.getTreeIndex_correct (adrs_of adrs0)). (* of the tree index (AdrsT) *)
    skip => &hr [#] hps hsg hi0 hi1 -> hk0 hk1 hia hoff hsz hti hN hst had hc hc0 /=. (* a left child *)
    move=> t ht r0 hr0 b0 -> b1 -> h hh _ ->.       (* the call results *)
    have hH := spx_hp_bounds.                       (* h' is 3 .. 9 *)
    have hn := Wots.Hash.spx_n_bounds.              (* n is 16 .. 32 *)
    have hhp : spx_hp = R.p.`hp by rewrite /spx_hp. (* h' of the parameters *)
    have hwp : 0 <= wots_sig by rewrite tl_wsig; smt(Wots.spx_len_bounds). (* wots_sig >= 0 *)
    have hws : wots_sig <= 2144 by rewrite tl_wsig; have := tl_cases; smt(). (* the WOTS+ signature is small *)
    have hkS : to_uint (K + W32.one) = to_uint K + 1 by rewrite W32.to_uintD_small /=; smt(). (* k + 1 does not wrap *)
    have hx0 : 0 <= _idx %/ 2 ^ to_uint K by apply divz_ge0; [apply StdOrder.IntOrder.expr_gt0 | ]. (* the node index is >= 0 *)
    have hx1 : _idx %/ 2 ^ to_uint K < 4294967296 by rewrite -hia; have := W32.to_uint_cmp idx_auth{hr}; smt(). (* ... and fits in 32 bits *)
    have hpar : (_idx %/ 2 ^ to_uint K) %% 2 = 0 by rewrite -hc hc0. (* it is even *)
    have hdiv : _idx %/ 2 ^ (to_uint K + 1) = _idx %/ 2 ^ to_uint K %/ 2 by rewrite exprSr // divzMr 1:StdOrder.IntOrder.expr_ge0. (* idx / 2^(k+1) *)
    have htx : to_uint t = _idx %/ 2 ^ to_uint K by rewrite ht had getTI_setTH. (* the tree index read *)
    have hsh : to_uint (t `>>` W8.one) = _idx %/ 2 ^ to_uint K %/ 2 by rewrite /(`>>`) /= W32.to_uint_shr // htx. (* shifted *)
    have hra : adrs_of r0 = setTreeIndex (setTreeHeight A (to_uint K + 1)) (getTreeIndex (setTreeHeight A (to_uint K + 1)) %/ 2) by rewrite hr0 had hsh getTI_setTH // hti. (* the ADRS of line 11 *)
    have hg := getTI_setTI (setTreeHeight A (to_uint K + 1)) (_idx %/ 2 ^ to_uint K %/ 2) _ _; 1: by apply size_chain. (* its tree index ... *)
    * smt().         (* ... fits in 32 bits *)
    split; 1: done.  (* PK.seed *)
    split; 1: done.  (* SIG_XMSS *)
    split; 1: smt(). (* idx bounds *)
    split; 1: smt(). (* k + 1 <= h' *)
    split; 1: by rewrite /(`>>`) /= W32.to_uint_shr // hia hkS hdiv. (* idx >> 1 *)
    split. (* offset + n *)
    * rewrite W64.to_uintD_small W64.of_uintK modz_small; 1,3: smt(pow2_64). (* does not wrap *)
      - have : (to_uint K + 1) * spx_n <= 9 * 32 by apply StdOrder.IntOrder.ler_pmul; smt(). (* the path is small *)
        smt(pow2_64).                                        (* the bound *)
      by rewrite hoff hkS; ring.                             (* wots_sig + (k + 1) n *)
    split; 1: by rewrite hra getTI_setTH // hti hg hkS hdiv. (* the tree index is idx / 2^(k+1) *)
    rewrite hkS pfs_stS // -hst /pfs_step /= hpar /= -hra hh hps hN. (* the spec step, left child *)
    by rewrite hoff (pfs_auth _ (to_uint K)) 1:/# hsg. (* H(node[0] || AUTH[k]) *)
  ecall (Wots.Hash.copy_nbytes_correct node0).         (* the right input: node[0] *)
  ecall (Wots.Hash.copy_nbytes_correct (Array_spx_n.init (fun i => sig_xmss0.[to_uint offset + i]))). (* the left input: AUTH[k] *)
  ecall (Wots.Adrs.setTreeIndex_correct (adrs_of adrs0) (to_uint idx_tree)). (* line 14: the parent index (AdrsT) *)
  wp.                                                     (* its decrement and shift *)
  ecall (Wots.Adrs.getTreeIndex_correct (adrs_of adrs0)). (* of the tree index (AdrsT) *)
  skip => &hr [#] hps hsg hi0 hi1 -> hk0 hk1 hia hoff hsz hti hN hst had hc hc0 /=. (* a right child *)
  move=> t ht r0 hr0 b0 -> b1 -> h hh _ ->.       (* the call results *)
  have hH := spx_hp_bounds.                       (* h' is 3 .. 9 *)
  have hn := Wots.Hash.spx_n_bounds.              (* n is 16 .. 32 *)
  have hhp : spx_hp = R.p.`hp by rewrite /spx_hp. (* h' of the parameters *)
  have hwp : 0 <= wots_sig by rewrite tl_wsig; smt(Wots.spx_len_bounds). (* wots_sig >= 0 *)
  have hws : wots_sig <= 2144 by rewrite tl_wsig; have := tl_cases; smt(). (* the WOTS+ signature is small *)
  have hkS : to_uint (K + W32.one) = to_uint K + 1 by rewrite W32.to_uintD_small /=; smt(). (* k + 1 does not wrap *)
  have hx0 : 0 <= _idx %/ 2 ^ to_uint K by apply divz_ge0; [apply StdOrder.IntOrder.expr_gt0 | ]. (* the node index is >= 0 *)
  have hx1 : _idx %/ 2 ^ to_uint K < 4294967296 by rewrite -hia; have := W32.to_uint_cmp idx_auth{hr}; smt(). (* ... and fits in 32 bits *)
  have hpar : (_idx %/ 2 ^ to_uint K) %% 2 <> 0 by rewrite -hc; apply/negP => hc1; apply hc0; apply W32.to_uint_eq => /=; rewrite hc1. (* it is odd *)
  have hdiv : _idx %/ 2 ^ (to_uint K + 1) = _idx %/ 2 ^ to_uint K %/ 2 by rewrite exprSr // divzMr 1:StdOrder.IntOrder.expr_ge0. (* idx / 2^(k+1) *)
  have htx : to_uint t = _idx %/ 2 ^ to_uint K by rewrite ht had getTI_setTH. (* the tree index read *)
  have hsub : to_uint (t - W32.one) = _idx %/ 2 ^ to_uint K - 1 by rewrite W32.to_uintB 1:W32.uleE /=; smt(). (* minus 1 does not wrap (odd, so >= 1) *)
  have hsh : to_uint (t - W32.one `>>` W8.one) = (_idx %/ 2 ^ to_uint K - 1) %/ 2 by rewrite /(`>>`) /= W32.to_uint_shr // hsub. (* shifted *)
  have hra : adrs_of r0 = setTreeIndex (setTreeHeight A (to_uint K + 1)) ((getTreeIndex (setTreeHeight A (to_uint K + 1)) - 1) %/ 2) by rewrite hr0 had hsh getTI_setTH // hti. (* the ADRS of line 14 *)
  have hg := getTI_setTI (setTreeHeight A (to_uint K + 1)) ((_idx %/ 2 ^ to_uint K - 1) %/ 2) _ _; 1: by apply size_chain. (* its tree index ... *)
  + smt().         (* ... fits in 32 bits *)
  split; 1: done.  (* PK.seed *)
  split; 1: done.  (* SIG_XMSS *)
  split; 1: smt(). (* idx bounds *)
  split; 1: smt(). (* k + 1 <= h' *)
  split; 1: by rewrite /(`>>`) /= W32.to_uint_shr // hia hkS hdiv /#. (* idx >> 1 *)
  split. (* offset + n *)
  + rewrite W64.to_uintD_small W64.of_uintK modz_small; 1,3: smt(pow2_64). (* does not wrap *)
    * have : (to_uint K + 1) * spx_n <= 9 * 32 by apply StdOrder.IntOrder.ler_pmul; smt(). (* the path is small *)
      smt(pow2_64).                                           (* the bound *)
    by rewrite hoff hkS; ring.                                (* wots_sig + (k + 1) n *)
  split; 1: by rewrite hra getTI_setTH // hti hg hkS hdiv /#. (* the tree index is idx / 2^(k+1) *)
  rewrite hkS pfs_stS // -hst /pfs_step /= hpar /= -hra hh hps hN. (* the spec step, right child *)
  by rewrite hoff (pfs_auth _ (to_uint K)) 1:/# hsg. (* H(AUTH[k] || node[0]) *)
wp.                                                  (* the start values of the loop *)
ecall (Wots.Adrs.setTreeIndex_correct (adrs_of adrs0) (to_uint idx0)). (* line 7: tree index idx (AdrsT) *)
ecall (Wots.Adrs.setTypeAndClear_correct (adrs_of adrs0) 2). (* line 6: type TREE (AdrsT) *)
wp.                                                          (* the msf *)
ecall (wots_pkFromSig_adrs (to_list sig_wots) (to_list m0) (to_list pkseed0) adrs0). (* line 5: node[0], ADRS unchanged *)
wp. (* line 3: the WOTS+ signature *)
ecall (Wots.Adrs.setKeyPairAddress_correct (adrs_of adrs0) (to_uint idx0)). (* line 2: key pair idx (AdrsT) *)
ecall (Wots.Adrs.setTypeAndClear_correct (adrs_of adrs0) 0). (* line 1: type WOTS_HASH (AdrsT) *)
wp; skip => &hr [#] hidx hsg hm hps ha hi0 hi1 /=.           (* the arguments *)
move: hidx hsg hm hps ha => /= hidx hsg hm hps ha.           (* as the inputs *)
move=> r1 hr1 r2 hr2 [n0 a0] /= [hn0 ->] r3 hr3 r4 hr4.      (* the call results *)
have hH := spx_hp_bounds.                                    (* h' is 3 .. 9 *)
have hhp : spx_hp = R.p.`hp by rewrite /spx_hp.              (* h' of the parameters *)
have hwg : 0 <= wots_sig by rewrite tl_wsig; smt(Wots.spx_len_bounds). (* wots_sig >= 0 *)
have hws : wots_sig <= 2144 by rewrite tl_wsig; have := tl_cases; smt(). (* the WOTS+ signature is small *)
have hi2 : _idx < 4294967296 by rewrite -hidx; have := W32.to_uint_cmp idx{hr}; smt(). (* idx fits in 32 bits *)
have hA : adrs_of r4 = setTreeIndex (setTypeAndClear (setKeyPairAddress (setTypeAndClear _a WOTS_HASH) _idx) TREE) _idx by rewrite hr4 hr3 hr2 hr1 ha hidx. (* the leaf ADRS of lines 1-7 *)
split. (* loop entry, then exit *)
- rewrite hps hsg hidx hhp hi0 hi1 /= W64.of_uintK modz_small; 1: smt(pow2_64). (* k = 0, offset = wots_sig *)
  split; 1: smt(). (* 0 <= h' *)
  split; 1: done.  (* offset *)
  split; 1: by rewrite hr4 getTI_setTI 1:size_adrs_of // hidx /#. (* tree index idx *)
  have hw := pfs_wsig sig_xmss{hr}.                            (* the WOTS+ signature is SIG_XMSS[0 .. len n] *)
  rewrite /= in hw.                                            (* as the code reads it *)
  by rewrite pfs_st0 hA hn0 -hm -hps -hsg hw hr2 hr1 ha hidx.  (* the state before any step *)
move=> ad ia k0 nd off hexit [#] _ _ _ _ _ hk1 _ _ _ hst r ->. (* after the loop *)
have hkE : to_uint k0 = spx_hp by move: hexit; rewrite W32.ultE W32.of_uintK modz_small //; smt(pow2_32). (* all h' steps *)
by rewrite pfs_stE -hhp -hkE -hst. (* node[0] is the spec root *)
qed.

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
