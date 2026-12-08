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
require import SlhdsaRepr.
require BaseShakeT BaseSha2sT BaseSha2lT XmssT.

(* ==================================================================== *)
(* Fors, for the SHAKE parameter sets (SLH-DSA-SHAKE-128s/f, -192s/f,
   -256s/f). *)
abstract theory ForsShakeT.

clone import BaseShakeT.BaseShakeT as B.

(* The lemmas of XmssT (and through it WotsT, AdrsT, EncodingT, HashT),
   about this same model M. *)
clone XmssT.XmssShakeT as Xmss with theory B <- B.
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
(* The bounds of FORS, and the procedures FORS calls that no earlier file
   needs: they terminate. *)

(* a is between 6 and 14, so the heights fit in any word. *)
lemma spx_a_bounds : 6 <= spx_a <= 14.
proof.
rewrite /spx_a.                       (* unfold a to a field of p *)
case: p_family => [|[|[|[|[|]]]]] ->. (* one goal per parameter set *)
- by rewrite /slh_dsa_shake_128s.     (* shake128s: compute *)
- by rewrite /slh_dsa_shake_128f.     (* shake128f: compute *)
- by rewrite /slh_dsa_shake_192s.     (* shake192s: compute *)
- by rewrite /slh_dsa_shake_192f.     (* shake192f: compute *)
- by rewrite /slh_dsa_shake_256s.     (* shake256s: compute *)
- by rewrite /slh_dsa_shake_256f.     (* shake256f: compute *)
qed.

(* k is between 14 and 35. *)
lemma spx_k_bounds : 14 <= spx_k <= 35.
proof.
rewrite /spx_k.                       (* unfold k to a field of p *)
case: p_family => [|[|[|[|[|]]]]] ->. (* one goal per parameter set *)
- by rewrite /slh_dsa_shake_128s.     (* shake128s: compute *)
- by rewrite /slh_dsa_shake_128f.     (* shake128f: compute *)
- by rewrite /slh_dsa_shake_192s.     (* shake192s: compute *)
- by rewrite /slh_dsa_shake_192f.     (* shake192f: compute *)
- by rewrite /slh_dsa_shake_256s.     (* shake256s: compute *)
- by rewrite /slh_dsa_shake_256f.     (* shake256f: compute *)
qed.

(* The label of a forest node is straight-line code. *)
lemma forest_label_ll : islossless M.__forest_label.
proof.
by proc; auto. (* straight-line code *)
qed.

(* Four FORS leaves at once: two loops of 4, then two x4 hashes. *)
lemma fors_leaves_x4_ll : islossless M.__fors_leaves_x4.
proof.
proc; inline M.fors_leaves_x4; wp.                (* the body of fors_leaves_x4 *)
call Xmss.Wots.Hash.thash_x4_wrap_ll.             (* the four leaves (F) terminate *)
wp.                                               (* the secret values *)
call Xmss.Wots.Hash.thash_x4_wrap_ll.             (* the four secret values (PRF) terminate *)
call Xmss.Wots.Adrs.setKeyPairAddress_terminates. (* the key pair address terminates *)
call Xmss.Wots.Adrs.getKeyPairAddress_terminates. (* its read terminates *)
call Xmss.Wots.Adrs.setTypeAndClear_terminates.   (* the type terminates *)
call Xmss.Wots.Adrs.adrs_clone_ll.                (* the copy of ADRS terminates *)
while (true) (4 - j); 1: by auto => /#.           (* the four leaf indices: variant 4 - j *)
wp.                                               (* j starts at 0 *)
while (true) (4 - j).                             (* the four seeds: variant 4 - j *)
- by move=> z; wp; call Xmss.Wots.Hash.copy_nbytes_ll; auto => /#. (* one copy terminates *)
by auto => /#. (* j starts at 0 *)
qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 14: fors_skGen(SK.seed, PK.seed, ADRS, idx): the FORS secret
   value of leaf idx, a PRF output.

   formosa-xmss: Correctness_WOTS.expand_seed_correct derives the WOTS+
   secret values the same way (PRF of SK.seed under an address). *)

(* Termination: __fors_skgen always terminates. *)
lemma fors_skGen_terminates : islossless M.__fors_skgen.
proof.
proc; inline M.fors_skgen; wp.                    (* the body of fors_skgen *)
call Xmss.Wots.Hash.PRF_terminates.               (* the PRF terminates *)
call Xmss.Wots.Adrs.setTreeIndex_terminates.      (* the tree index terminates *)
call Xmss.Wots.Adrs.setKeyPairAddress_terminates. (* the key pair address terminates *)
call Xmss.Wots.Adrs.getKeyPairAddress_terminates. (* its read terminates *)
call Xmss.Wots.Adrs.setTypeAndClear_terminates.   (* the type terminates *)
call Xmss.Wots.Adrs.adrs_clone_ll.                (* the copy of ADRS terminates *)
by auto.                                          (* the arguments *)
qed.

(* Correctness: if __fors_skgen terminates, its result is the one of the
   specification (partial correctness). *)
lemma fors_skGen_correct (_sk_seed _pk_seed : bytes) (_a : adrs) (_idx : int) :
  hoare [ M.__fors_skgen :
       to_list skseed = _sk_seed
    /\ to_list pkseed = _pk_seed
    /\ adrs_of adrs = _a
    /\ to_uint idx = _idx
    ==>
       to_list res = fors_skGen R.p _sk_seed _pk_seed _a _idx ].
proof.
proc; inline M.fors_skgen; wp. (* the body of fors_skgen *)
ecall (Xmss.Wots.Hash.PRF_correct _pk_seed _sk_seed (adrs_of skadrs)). (* line 5: the PRF under skADRS *)
ecall (Xmss.Wots.Adrs.setTreeIndex_correct (adrs_of skadrs) _idx). (* line 4: its tree index idx *)
ecall (Xmss.Wots.Adrs.setKeyPairAddress_correct (adrs_of skadrs) (to_uint kpa)). (* line 3: the key pair address of ADRS *)
ecall (Xmss.Wots.Adrs.getKeyPairAddress_correct (adrs_of adrs0)). (* ... read from ADRS *)
ecall (Xmss.Wots.Adrs.setTypeAndClear_correct (adrs_of skadrs) 6). (* line 2: the type FORS_PRF *)
ecall (Xmss.Wots.Adrs.adrs_clone_correct adrs0). (* line 1: the copy of ADRS *)
auto => />.                                      (* the results of the calls *)
move=> &hr r0 h0 r1 h1 r2 h2 r3 h3 r4 ->.        (* name them *)
by rewrite h3 h2 h1 h0 /fors_skGen.              (* the specification's skADRS *)
qed.

(* Completeness: __fors_skgen always terminates, with the result of the
   specification (total correctness: fors_skGen_terminates and
   fors_skGen_correct together). *)
lemma fors_skGen_complete (_sk_seed _pk_seed : bytes) (_a : adrs) (_idx : int) :
  phoare [ M.__fors_skgen :
       to_list skseed = _sk_seed
    /\ to_list pkseed = _pk_seed
    /\ adrs_of adrs = _a
    /\ to_uint idx = _idx
    ==>
       to_list res = fors_skGen R.p _sk_seed _pk_seed _a _idx ] = 1%r.
proof. by conseq fors_skGen_terminates (fors_skGen_correct _sk_seed _pk_seed _a _idx). qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 15: fors_node(SK.seed, i, z, PK.seed, ADRS): the node at height
   z and index i of the FORS forest, from its 2^z leaves F(skGen(..)).

   formosa-xmss: TreeHashProof.treehash_correct: the same tree computation,
   with leaves F(PRF(..)) instead of WOTS+ public keys. *)

(* The forest of the procedure: for every height layer = 0 .. z, the nodes
   from node = 2^(z - layer) * i up to rightmost, four at a time while four
   are left. It terminates when z <= a (for z = 2^32 - 1 the 32-bit test
   layer <= z would always hold). *)
lemma fors_node_body_ll : phoare [M.fors_node : to_uint z <= spx_a ==> true] = 1%r.
proof.
proc.                               (* replace the procedure by its body *)
have hA := spx_a_bounds.            (* 6 <= a <= 14 *)
call Xmss.Wots.Hash.copy_nbytes_ll. (* the copy of the root terminates *)
wp.                                 (* after the heights *)
while (to_uint z <= spx_a /\ to_uint layer <= to_uint z + 1) (to_uint z + 1 - to_uint layer). (* the heights: variant z + 1 - layer *)
- move=> v. (* one height; v is the variant before it *)
  wp.       (* the height counter *)
  while (to_uint z <= spx_a /\ to_uint layer <= to_uint z /\ to_uint z + 1 - to_uint layer = v) (to_uint rightmost - to_uint node). (* its nodes: variant rightmost - node *)
  + move=> v'. (* one step; v' is the variant before it *)
    wp.        (* the node counter *)
    if.        (* leaves (height 0) or inner nodes *)
    * seq 7 : ((to_uint z <= spx_a /\ to_uint layer <= to_uint z /\ to_uint z + 1 - to_uint layer = v) /\ node \ult rightmost /\ to_uint rightmost - to_uint node = v' /\ avail_nodes = rightmost - node). (* leaves: up to the branch on four *)
      - wp; call (: true); 1: by auto.                (* no fact needed: the label *)
        call (: true); 1: by auto.                    (* the tree index *)
        call (: true); 1: by auto.                    (* the tree height *)
        by auto.                                      (* the counts *)
      - wp; call forest_label_ll.                     (* the label terminates *)
        call Xmss.Wots.Adrs.setTreeIndex_terminates.  (* the tree index terminates *)
        call Xmss.Wots.Adrs.setTreeHeight_terminates. (* the tree height terminates *)
        by auto.                                      (* the facts hold *)
      - if.                                           (* four leaves at once, or one *)
        + wp; call fors_leaves_x4_ll.                 (* the four leaves terminate *)
          auto => &hr /> hz hl hn ha.                 (* ha: four nodes are left *)
          rewrite W32.ultE in hn.                     (* node < rightmost *)
          rewrite W32.uleE /= W32.to_uintB 1:W32.uleE 1:/# in ha. (* 4 <= rightmost - node *)
          rewrite W32.to_uintD_small. (* node + 4 does not wrap ... *)
          - by have := W32.to_uint_cmp rightmost{hr}; rewrite W32.of_uintK /=; smt(). (* ... as it is at most rightmost *)
          by rewrite W32.of_uintK /= /#.      (* the variant decreases by 4 *)
        wp; call Xmss.Wots.Hash.F_terminates. (* the leaf (F) terminates *)
        wp; call fors_skGen_terminates.       (* its secret value terminates *)
        auto => &hr /> hz hl hn _.            (* hn: node < rightmost *)
        rewrite W32.ultE in hn.               (* as integers *)
        rewrite W32.to_uintD_small.           (* node + 1 does not wrap ... *)
        - by have := W32.to_uint_cmp rightmost{hr}; rewrite W32.to_uint1 /=; smt(). (* ... as it is at most rightmost *)
        by rewrite W32.to_uint1 /#.    (* the variant decreases by 1 *)
      - hoare.                         (* the facts hold surely *)
        wp; call (: true); 1: by auto. (* the label *)
        call (: true); 1: by auto.     (* the tree index *)
        call (: true); 1: by auto.     (* the tree height *)
        by auto.                       (* the facts hold *)
      by [].                           (* probability 1 *)
    seq 14 : ((to_uint z <= spx_a /\ to_uint layer <= to_uint z /\ to_uint z + 1 - to_uint layer = v) /\ node \ult rightmost /\ to_uint rightmost - to_uint node = v' /\ avail_nodes = rightmost - node). (* inner nodes: up to the branch on four *)
    - wp; call (: true); 1: by auto.                (* no fact needed: the label of the node *)
      call (: true); 1: by auto.                    (* its tree index *)
      call (: true); 1: by auto.                    (* its tree height *)
      wp; call (: true); 1: by auto.                (* the label of the left child *)
      by auto.                                      (* the copies *)
    - wp; call forest_label_ll.                     (* the label of the node terminates *)
      call Xmss.Wots.Adrs.setTreeIndex_terminates.  (* its tree index terminates *)
      call Xmss.Wots.Adrs.setTreeHeight_terminates. (* its tree height terminates *)
      wp; call forest_label_ll.                     (* the label of the left child terminates *)
      by auto.                                      (* the facts hold *)
    - if.                                           (* four parents at once, or one *)
      + wp.                                         (* node + 3, then + 1 *)
        while ((to_uint z <= spx_a /\ to_uint layer <= to_uint z /\ to_uint z + 1 - to_uint layer = v) /\ node \ult rightmost /\ to_uint rightmost - to_uint node = v' /\ W32.of_int 4 \ule rightmost - node) (4 - j). (* the copy of the four parents: variant 4 - j *)
        * move=> v''; wp; call Xmss.Wots.Hash.copy_nbytes_ll; by auto => /#. (* one copy terminates *)
        wp; call Xmss.thash_x4_2n_ll. (* the four parents (H) terminate *)
        wp.                           (* the children *)
        while ((to_uint z <= spx_a /\ to_uint layer <= to_uint z /\ to_uint z + 1 - to_uint layer = v) /\ node \ult rightmost /\ to_uint rightmost - to_uint node = v' /\ W32.of_int 4 \ule rightmost - node) (4 - j). (* their addresses: variant 4 - j *)
        * by move=> v''; auto => /#.                            (* one parent: the variant decreases *)
        auto => &hr /> hz hl hn ha.                             (* ha: four nodes are left *)
        rewrite W32.ultE in hn.                                 (* node < rightmost *)
        rewrite W32.uleE /= W32.to_uintB 1:W32.uleE 1:/# in ha. (* 4 <= rightmost - node *)
        move=> j0; split => [/# | _ j1]; split => [/# | _].     (* the address and copy loops end *)
        rewrite W32.to_uintD_small.                             (* node + 4 does not wrap ... *)
        - by have := W32.to_uint_cmp rightmost{hr}; rewrite W32.of_uintK /=; smt(). (* ... as it is at most rightmost *)
        by rewrite W32.of_uintK /= /#.      (* the variant decreases by 4 *)
      wp; call Xmss.Wots.Hash.H_terminates. (* the one parent (H) terminates *)
      call Xmss.Wots.Hash.copy_nbytes_ll.   (* the right child copy terminates *)
      call Xmss.Wots.Hash.copy_nbytes_ll.   (* the left child copy terminates *)
      auto => &hr /> hz hl hn _.            (* hn: node < rightmost *)
      rewrite W32.ultE in hn.               (* as integers *)
      rewrite W32.to_uintD_small.           (* node + 1 does not wrap ... *)
      - by have := W32.to_uint_cmp rightmost{hr}; rewrite W32.to_uint1 /=; smt(). (* ... as it is at most rightmost *)
      by rewrite W32.to_uint1 /#.    (* the variant decreases by 1 *)
    - hoare.                         (* the facts hold surely *)
      wp; call (: true); 1: by auto. (* the label of the node *)
      call (: true); 1: by auto.     (* its tree index *)
      call (: true); 1: by auto.     (* its tree height *)
      wp; call (: true); 1: by auto. (* the label of the left child *)
      by auto.                       (* the facts hold *)
    by [].                           (* probability 1 *)
  auto => &hr /> hz _ hl.            (* the first and last node of the height *)
  rewrite W32.uleE in hl.            (* layer <= z *)
  have hl1 : to_uint (layer{hr} + W32.one) = to_uint layer{hr} + 1. (* layer + 1 does not wrap ... *)
  - by rewrite W32.to_uintD_small W32.to_uint1 //=; smt(). (* ... as z <= 14 *)
  rewrite hl1 /=.                                          (* the variant decreases *)
  split; 1: smt().                                         (* the invariant at the first node *)
  move=> n; split; 2: smt().                               (* the next height *)
  by rewrite W32.ultE /#.                                  (* the nodes end at rightmost *)
by auto => &hr /> hz; split; [smt(W32.to_uint_cmp) | move=> l _ hl; rewrite W32.uleE /#]. (* the heights start at 0 and end after z *)
qed.

(* Termination: __fors_node terminates for the heights FORS uses, z <= a. *)
lemma fors_node_terminates : phoare [M.__fors_node : to_uint z <= spx_a ==> true] = 1%r.
proof.
proc.                   (* replace the procedure by its body *)
wp.                     (* the copies of the results *)
call fors_node_body_ll. (* the one call terminates *)
by auto.                (* z is passed on *)
qed.

(* Correctness: if __fors_node terminates, its result is the one of the
   specification (partial correctness). *)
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

(* Completeness: __fors_node always terminates, with the result of the
   specification (total correctness: fors_node_terminates and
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
proof. by conseq fors_node_terminates (fors_node_correct _sk_seed _pk_seed _i _z _a). qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 16: fors_sign(md, SK.seed, PK.seed, ADRS): for each of the k
   trees, the secret value of the leaf md selects and its authentication
   path.

   formosa-xmss: TreeSigAuthPathProof.build_auth_path_correct, for the
   authentication path of each tree. *)

(* Termination: __fors_sign always terminates. *)
lemma fors_sign_body_ll : islossless M.fors_sign.
proof.
proc.                                             (* replace the procedure by its body *)
have hA := spx_a_bounds; have hK := spx_k_bounds. (* the bounds *)
while (to_uint i <= spx_k) (spx_k - to_uint i).   (* the k trees: variant k - i *)
- move=> v.                                       (* one tree; v is the variant before it *)
  wp.                                             (* the tree counter *)
  while (to_uint i < spx_k /\ spx_k - to_uint i = v /\ to_uint j <= spx_a) (spx_a - to_uint j). (* its path: variant a - j *)
  + move=> v'.                                            (* one height; v' is the variant before it *)
    wp.                                                   (* the height counter *)
    call fors_node_terminates.                            (* the sibling (height j < a) terminates *)
    auto => &hr /> hi hj hlt.                             (* j < a *)
    rewrite W32.ultE W32.of_uintK modz_small 1:/# in hlt. (* as integers *)
    rewrite W32.to_uintD_small W32.to_uint1 /=; smt().    (* j + 1 does not wrap *)
  wp; call fors_skGen_terminates.                         (* the secret value terminates *)
  auto => &hr /> hi hlt.                                  (* i < k *)
  rewrite W64.ultE W64.of_uintK modz_small 1:/# in hlt.   (* as integers *)
  split; 1: smt().                                        (* the path starts at 0 *)
  move=> j0; split => [hj _|_ _ _]; 1: by rewrite W32.ultE W32.of_uintK modz_small /#. (* and ends at a *)
  rewrite W64.to_uintD_small W64.to_uint1 /=; smt(). (* i + 1 does not wrap *)
wp; call Xmss.Wots.Enc.base_2b_fors_terminates.      (* the indices terminate *)
auto => /> i0 hi hn; rewrite W64.ultE W64.of_uintK modz_small /#. (* the trees start at 0 and end at k *)
qed.

lemma fors_sign_terminates : islossless M.__fors_sign.
proof.
proc.                   (* replace the procedure by its body *)
wp.                     (* the copies of the results *)
call fors_sign_body_ll. (* the one call terminates *)
by auto.                (* the copies of the arguments *)
qed.

(* Correctness: if __fors_sign terminates, its result is the one of the
   specification (partial correctness). *)
lemma fors_sign_correct (_md _sk_seed _pk_seed : bytes) (_a : adrs) :
  hoare [ M.__fors_sign :
       to_list md = _md
    /\ to_list skseed = _sk_seed
    /\ to_list pkseed = _pk_seed
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = fors_sign R.p _md _sk_seed _pk_seed _a ].
proof. admit. qed.

(* Completeness: __fors_sign always terminates, with the result of the
   specification (total correctness: fors_sign_terminates and
   fors_sign_correct together). *)
lemma fors_sign_complete (_md _sk_seed _pk_seed : bytes) (_a : adrs) :
  phoare [ M.__fors_sign :
       to_list md = _md
    /\ to_list skseed = _sk_seed
    /\ to_list pkseed = _pk_seed
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = fors_sign R.p _md _sk_seed _pk_seed _a ] = 1%r.
proof. by conseq fors_sign_terminates (fors_sign_correct _md _sk_seed _pk_seed _a). qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 17: fors_pkFromSig(SIG_FORS, md, PK.seed, ADRS): the FORS
   public key, T_k of the k roots computed from the signature.

   formosa-xmss: RootFromSigProof.compute_root_equiv, for the authentication
   path loop of each tree. *)

(* Termination: __fors_pkfromsig always terminates. *)
lemma fors_pkFromSig_body_ll : islossless M.fors_pkfromsig.
proof.
proc. (* replace the procedure by its body *)
have hA := spx_a_bounds; have hK := spx_k_bounds; have hn := Xmss.Wots.Hash.spx_n_bounds. (* the bounds *)
wp; call Xmss.Wots.Hash.T_k_terminates.               (* the public key (T_k) terminates *)
wp; call Xmss.Wots.Adrs.setKeyPairAddress_terminates. (* its key pair address terminates *)
call Xmss.Wots.Adrs.getKeyPairAddress_terminates.     (* its read terminates *)
call Xmss.Wots.Adrs.setTypeAndClear_terminates.       (* its type terminates *)
call Xmss.Wots.Adrs.adrs_clone_ll.                    (* its copy of ADRS terminates *)
while (to_uint batch <= (spx_k + 4 - 1) %/ 4 * 4 %/ 4) ((spx_k + 4 - 1) %/ 4 * 4 %/ 4 - to_uint batch). (* the batches of four trees: variant *)
- move=> z.                                                 (* one batch; z is the variant before it *)
  wp.                                                       (* the batch counter *)
  while (true) (4 - l).                                     (* the roots are stored: variant 4 - l *)
  + move=> v; wp.                                           (* one root *)
    while (true) (inc - w); 1: by move=> v'; auto => /#.    (* its words: variant inc - w *)
    by auto => /#.                                          (* the variant decreases *)
  wp.                                                       (* the offset of the roots *)
  while (true) (spx_a - to_uint j).                         (* the heights: variant a - j *)
  + move=> v; wp.                                           (* one height *)
    call Xmss.thash_x4_2n_ll.                               (* the four parents (H) terminate *)
    wp.                                                     (* the addresses *)
    while (true) (4 - l).                                   (* the four children pairs: variant 4 - l *)
    * move=> v'; wp.                                        (* one pair *)
      while (true) (inc - w); 1: by move=> v''; auto => /#. (* the swap: variant inc - w *)
      wp.                                                   (* the swap starts *)
      while (true) (inc - w); 1: by move=> v''; auto => /#. (* the copy: variant inc - w *)
      by auto => /#.                                        (* the variant decreases *)
    auto => &hr hlt; rewrite W32.ultE W32.of_uintK modz_small 1:/# in hlt. (* j < a *)
    move=> l0; split; 1: smt(). (* the pairs end *)
    by move=> _; rewrite W32.to_uintD_small W32.to_uint1 /=; smt(). (* j + 1 does not wrap *)
  wp.                                                    (* the heights start at 0 *)
  while (true) (4 - l).                                  (* the leaves are copied to the nodes: variant 4 - l *)
  + move=> v; wp.                                        (* one leaf *)
    while (true) (inc - w); 1: by move=> v'; auto => /#. (* its words: variant inc - w *)
    by auto => /#.                                       (* the variant decreases *)
  wp; call Xmss.Wots.Hash.thash_x4_wrap_ll.              (* the four leaves (F) terminate *)
  wp.                                                    (* the secret values *)
  while (true) (4 - l).                                  (* the four secret values are read: variant 4 - l *)
  + move=> v; wp.                                        (* one value *)
    while (true) (inc - w); 1: by move=> v'; auto => /#. (* its words: variant inc - w *)
    by auto => /#.                                       (* the variant decreases *)
  auto => &hr [[hb hlt] <-].                             (* batch < ceil(k / 4) *)
  rewrite W64.ultE W64.of_uintK modz_small 1:/# in hlt.  (* as integers *)
  have hb1 : to_uint (batch{hr} + W64.one) = to_uint batch{hr} + 1 by rewrite W64.to_uintD_small W64.to_uint1 /=; smt(). (* batch + 1 does not wrap *)
  rewrite hb1 /=.               (* the variant decreases *)
  move=> l0; split; 1: smt().   (* the reads end *)
  move=> _ l1; split; 1: smt(). (* the copies end *)
  move=> _ j0; split; 1: by rewrite W32.ultE W32.of_uintK modz_small /#. (* the heights end *)
  move=> _ l2; split; 1: smt().             (* the stores end *)
  smt().                                    (* the next batch *)
wp; call Xmss.Wots.Adrs.adrs_clone_ll.      (* the copy of ADRS terminates *)
call Xmss.Wots.Hash.copy_nbytes_ll.         (* the copy of PK.seed terminates *)
call Xmss.Wots.Enc.base_2b_fors_terminates. (* the indices terminate *)
auto => />; split; 1: smt().                (* the batches start at 0 *)
by move=> b0 hb hn'; rewrite W64.ultE W64.of_uintK modz_small /#. (* and end at ceil(k / 4) *)
qed.

lemma fors_pkFromSig_terminates : islossless M.__fors_pkfromsig.
proof.
proc.                        (* replace the procedure by its body *)
wp.                          (* the copies of the results *)
call fors_pkFromSig_body_ll. (* the one call terminates *)
by auto.                     (* the copies of the arguments *)
qed.

(* Correctness: if __fors_pkfromsig terminates, its result is the one of the
   specification (partial correctness). *)
lemma fors_pkFromSig_correct (_sig _md _pk_seed : bytes) (_a : adrs) :
  hoare [ M.__fors_pkfromsig :
       to_list sig_fors = _sig
    /\ to_list md = _md
    /\ to_list pkseed = _pk_seed
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = fors_pkFromSig R.p _sig _md _pk_seed _a ].
proof. admit. qed.

(* Completeness: __fors_pkfromsig always terminates, with the result of the
   specification (total correctness: fors_pkFromSig_terminates and
   fors_pkFromSig_correct together). *)
lemma fors_pkFromSig_complete (_sig _md _pk_seed : bytes) (_a : adrs) :
  phoare [ M.__fors_pkfromsig :
       to_list sig_fors = _sig
    /\ to_list md = _md
    /\ to_list pkseed = _pk_seed
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = fors_pkFromSig R.p _sig _md _pk_seed _a ] = 1%r.
proof. by conseq fors_pkFromSig_terminates (fors_pkFromSig_correct _sig _md _pk_seed _a). qed.

end ForsShakeT.

(* ==================================================================== *)
(* Fors, for the SHA2 parameter sets with n = 16 (SLH-DSA-SHA2-128s/f). *)
abstract theory ForsSha2sT.

clone import BaseSha2sT.BaseSha2sT as B.

(* The lemmas of XmssT (and through it WotsT, AdrsT, EncodingT, HashT),
   about this same model M. *)
clone XmssT.XmssSha2sT as Xmss with theory B <- B.
import R.
import Array_adrsc_fors WArray_adrsc_fors Array_fors_kpad8_bytes
 WArray_fors_kpad8_bytes Array_fors_roots Array_fors_sig WArray_fors_sig
 Array_fors_tree_bytes Array_ht_sig Array_idx_leaf_len Array_idx_tree_len
 Array_md_len Array_mgf1_out256 Array_spx_k Array_spx_m Array_spx_sig
 Array_xmss_sig WArray_xmss_sig Array_xmss_stack_bytes WArray_xmss_stack_bytes
 Array_xmss_tree_bytes WArray_xmss_tree_bytes.

(* ------------------------------------------------------------------ *)
(* The bounds of FORS, and the procedures FORS calls that no earlier file
   needs: they terminate. *)

(* a is between 6 and 14, so the heights fit in any word. *)
lemma spx_a_bounds : 6 <= spx_a <= 14.
proof.
rewrite /spx_a.                  (* unfold a to a field of p *)
case: p_family => [|] ->.        (* one goal per parameter set *)
- by rewrite /slh_dsa_sha2_128s. (* sha2128s: compute *)
- by rewrite /slh_dsa_sha2_128f. (* sha2128f: compute *)
qed.

(* k is between 14 and 35. *)
lemma spx_k_bounds : 14 <= spx_k <= 35.
proof.
rewrite /spx_k.                  (* unfold k to a field of p *)
case: p_family => [|] ->.        (* one goal per parameter set *)
- by rewrite /slh_dsa_sha2_128s. (* sha2128s: compute *)
- by rewrite /slh_dsa_sha2_128f. (* sha2128f: compute *)
qed.

(* The label of a forest node is straight-line code. *)
lemma forest_label_ll : islossless M.__forest_label.
proof.
by proc; auto. (* straight-line code *)
qed.

(* Eight FORS leaves at once: two x8 hashes (PRF, then F) under eight
   compressed addresses. *)
lemma fors_leaves_x8_ll : islossless M.__fors_leaves_x8.
proof.
proc; inline M.fors_leaves_x8; wp.                (* the body of fors_leaves_x8 *)
call Xmss.Wots.Hash.f_x8_ll.                      (* the eight leaves (F) terminate *)
wp; call Xmss.Wots.Adrs.adrsc_x8_set_tree_index_ll. (* their tree indices terminate *)
call Xmss.Wots.Adrs.adrsc_x8_ll.                  (* their addresses terminate *)
wp; call Xmss.Wots.Hash.f_x8_ll.                  (* the eight secret values (PRF) terminate *)
call Xmss.Wots.Adrs.adrsc_x8_set_tree_index_ll.   (* their tree indices terminate *)
call Xmss.Wots.Adrs.adrsc_x8_ll.                  (* their addresses terminate *)
call Xmss.Wots.Adrs.setTreeHeight_terminates.     (* the leaf height terminates *)
wp; call Xmss.Wots.Adrs.adrs_clone_ll.            (* the leaf copy of ADRS terminates *)
call Xmss.Wots.Adrs.setKeyPairAddress_terminates. (* the key pair address terminates *)
call Xmss.Wots.Adrs.getKeyPairAddress_terminates. (* its read terminates *)
call Xmss.Wots.Adrs.setTypeAndClear_terminates.   (* the type terminates *)
call Xmss.Wots.Adrs.adrs_clone_ll.                (* the copy of ADRS terminates *)
by auto.                                          (* the arguments *)
qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 14: fors_skGen(SK.seed, PK.seed, ADRS, idx): the FORS secret
   value of leaf idx, a PRF output.

   formosa-xmss: Correctness_WOTS.expand_seed_correct derives the WOTS+
   secret values the same way (PRF of SK.seed under an address). *)

(* Termination: __fors_skgen always terminates. *)
lemma fors_skGen_terminates : islossless M.__fors_skgen.
proof.
proc; inline M.fors_skgen; wp.                    (* the body of fors_skgen *)
call Xmss.Wots.Hash.PRF_terminates.               (* the PRF terminates *)
call Xmss.Wots.Adrs.setTreeIndex_terminates.      (* the tree index terminates *)
call Xmss.Wots.Adrs.setKeyPairAddress_terminates. (* the key pair address terminates *)
call Xmss.Wots.Adrs.getKeyPairAddress_terminates. (* its read terminates *)
call Xmss.Wots.Adrs.setTypeAndClear_terminates.   (* the type terminates *)
call Xmss.Wots.Adrs.adrs_clone_ll.                (* the copy of ADRS terminates *)
by auto.                                          (* the arguments *)
qed.

(* Correctness: if __fors_skgen terminates, its result is the one of the
   specification (partial correctness). *)
lemma fors_skGen_correct (_sk_seed _pk_seed : bytes) (_a : adrs) (_idx : int) :
  hoare [ M.__fors_skgen :
       to_list skseed = _sk_seed
    /\ cache_ok _pk_seed sha2_state_caches
    /\ adrs_of adrs = _a
    /\ to_uint idx = _idx
    ==>
       to_list res = fors_skGen R.p _sk_seed _pk_seed _a _idx ].
proof. admit. qed.

(* Completeness: __fors_skgen always terminates, with the result of the
   specification (total correctness: fors_skGen_terminates and
   fors_skGen_correct together). *)
lemma fors_skGen_complete (_sk_seed _pk_seed : bytes) (_a : adrs) (_idx : int) :
  phoare [ M.__fors_skgen :
       to_list skseed = _sk_seed
    /\ cache_ok _pk_seed sha2_state_caches
    /\ adrs_of adrs = _a
    /\ to_uint idx = _idx
    ==>
       to_list res = fors_skGen R.p _sk_seed _pk_seed _a _idx ] = 1%r.
proof. by conseq fors_skGen_terminates (fors_skGen_correct _sk_seed _pk_seed _a _idx). qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 15: fors_node(SK.seed, i, z, PK.seed, ADRS): the node at height
   z and index i of the FORS forest, from its 2^z leaves F(skGen(..)).

   formosa-xmss: TreeHashProof.treehash_correct: the same tree computation,
   with leaves F(PRF(..)) instead of WOTS+ public keys. *)

(* The forest of the procedure: for every height layer = 0 .. z, the nodes
   from node = 2^(z - layer) * i up to rightmost, eight at a time while
   eight are left. It terminates when z <= a (for z = 2^32 - 1 the 32-bit
   test layer <= z would always hold). *)
lemma fors_node_body_ll : phoare [M.fors_node : to_uint z <= spx_a ==> true] = 1%r.
proof.
proc.                               (* replace the procedure by its body *)
have hA := spx_a_bounds.            (* 6 <= a <= 14 *)
call Xmss.Wots.Hash.copy_nbytes_ll. (* the copy of the root terminates *)
wp.                                 (* after the heights *)
while (to_uint z <= spx_a /\ to_uint layer <= to_uint z + 1) (to_uint z + 1 - to_uint layer). (* the heights: variant z + 1 - layer *)
- move=> v. (* one height; v is the variant before it *)
  wp.       (* the height counter *)
  while (to_uint z <= spx_a /\ to_uint layer <= to_uint z /\ to_uint z + 1 - to_uint layer = v) (to_uint rightmost - to_uint node). (* its nodes: variant rightmost - node *)
  + move=> v'. (* one step; v' is the variant before it *)
    if.        (* leaves (height 0) or inner nodes *)
    * seq 7 : ((to_uint z <= spx_a /\ to_uint layer <= to_uint z /\ to_uint z + 1 - to_uint layer = v) /\ node \ult rightmost /\ to_uint rightmost - to_uint node = v' /\ avail_nodes = rightmost - node). (* leaves: up to the branch on eight *)
      - wp; call (: true); 1: by auto.                (* no fact needed: the label *)
        call (: true); 1: by auto.                    (* the tree index *)
        call (: true); 1: by auto.                    (* the tree height *)
        by auto.                                      (* the counts *)
      - wp; call forest_label_ll.                     (* the label terminates *)
        call Xmss.Wots.Adrs.setTreeIndex_terminates.  (* the tree index terminates *)
        call Xmss.Wots.Adrs.setTreeHeight_terminates. (* the tree height terminates *)
        by auto.                                      (* the facts hold *)
      - if.                                           (* eight leaves at once, or one *)
        + wp; call fors_leaves_x8_ll.                 (* the eight leaves terminate *)
          auto => &hr /> hz hl hn ha.                 (* ha: eight nodes are left *)
          rewrite W32.ultE in hn.                     (* node < rightmost *)
          rewrite W32.uleE /= W32.to_uintB 1:W32.uleE 1:/# in ha. (* 8 <= rightmost - node *)
          rewrite W32.to_uintD_small. (* node + 8 does not wrap ... *)
          - by have := W32.to_uint_cmp rightmost{hr}; rewrite W32.of_uintK /=; smt(). (* ... as it is at most rightmost *)
          by rewrite W32.of_uintK /= /#.      (* the variant decreases by 8 *)
        wp; call Xmss.Wots.Hash.F_terminates. (* the leaf (F) terminates *)
        wp; call fors_skGen_terminates.       (* its secret value terminates *)
        auto => &hr /> hz hl hn _.            (* hn: node < rightmost *)
        rewrite W32.ultE in hn.               (* as integers *)
        rewrite W32.to_uintD_small.           (* node + 1 does not wrap ... *)
        - by have := W32.to_uint_cmp rightmost{hr}; rewrite W32.to_uint1 /=; smt(). (* ... as it is at most rightmost *)
        by rewrite W32.to_uint1 /#.    (* the variant decreases by 1 *)
      - hoare.                         (* the facts hold surely *)
        wp; call (: true); 1: by auto. (* the label *)
        call (: true); 1: by auto.     (* the tree index *)
        call (: true); 1: by auto.     (* the tree height *)
        by auto.                       (* the facts hold *)
      by [].                           (* probability 1 *)
    seq 14 : ((to_uint z <= spx_a /\ to_uint layer <= to_uint z /\ to_uint z + 1 - to_uint layer = v) /\ node \ult rightmost /\ to_uint rightmost - to_uint node = v' /\ avail_nodes = rightmost - node). (* inner nodes: up to the branch on eight *)
    - wp; call (: true); 1: by auto.                            (* no fact needed: the label of the node *)
      call (: true); 1: by auto.                                (* its tree index *)
      call (: true); 1: by auto.                                (* its tree height *)
      wp; call (: true); 1: by auto.                            (* the label of the left child *)
      by auto.                                                  (* the copies *)
    - wp; call forest_label_ll.                                 (* the label of the node terminates *)
      call Xmss.Wots.Adrs.setTreeIndex_terminates.              (* its tree index terminates *)
      call Xmss.Wots.Adrs.setTreeHeight_terminates.             (* its tree height terminates *)
      wp; call forest_label_ll.                                 (* the label of the left child terminates *)
      by auto.                                                  (* the facts hold *)
    - if.                                                       (* eight parents at once (8-way H), or one *)
      + wp; call Xmss.Wots.Hash.H_digests_ll.                   (* the digests terminate *)
        wp; call Xmss.Wots.Hash.H_children_ll.                  (* the children blocks terminate *)
        wp; call Xmss.Wots.Hash.H_adrs_ll.                      (* the ADRS blocks terminate *)
        auto => &hr /> hz hl hn ha.                             (* ha: eight nodes are left *)
        rewrite W32.ultE in hn.                                 (* node < rightmost *)
        rewrite W32.uleE /= W32.to_uintB 1:W32.uleE 1:/# in ha. (* 8 <= rightmost - node *)
        rewrite W32.to_uintD_small.                             (* node + 8 does not wrap ... *)
        - by have := W32.to_uint_cmp rightmost{hr}; rewrite W32.of_uintK /=; smt(). (* ... as it is at most rightmost *)
        by rewrite W32.of_uintK /= /#.        (* the variant decreases by 8 *)
      wp; call Xmss.Wots.Hash.H_terminates.   (* the one parent (H) terminates *)
      wp; call Xmss.Wots.Hash.copy_nbytes_ll. (* the right child copy terminates *)
      call Xmss.Wots.Hash.copy_nbytes_ll.     (* the left child copy terminates *)
      auto => &hr /> hz hl hn _.              (* hn: node < rightmost *)
      rewrite W32.ultE in hn.                 (* as integers *)
      rewrite W32.to_uintD_small.             (* node + 1 does not wrap ... *)
      - by have := W32.to_uint_cmp rightmost{hr}; rewrite W32.to_uint1 /=; smt(). (* ... as it is at most rightmost *)
      by rewrite W32.to_uint1 /#.    (* the variant decreases by 1 *)
    - hoare.                         (* the facts hold surely *)
      wp; call (: true); 1: by auto. (* the label of the node *)
      call (: true); 1: by auto.     (* its tree index *)
      call (: true); 1: by auto.     (* its tree height *)
      wp; call (: true); 1: by auto. (* the label of the left child *)
      by auto.                       (* the facts hold *)
    by [].                           (* probability 1 *)
  auto => &hr /> hz _ hl.            (* the first and last node of the height *)
  rewrite W32.uleE in hl.            (* layer <= z *)
  have hl1 : to_uint (layer{hr} + W32.one) = to_uint layer{hr} + 1. (* layer + 1 does not wrap ... *)
  - by rewrite W32.to_uintD_small W32.to_uint1 //=; smt(). (* ... as z <= 14 *)
  rewrite hl1 /=.                                          (* the variant decreases *)
  split; 1: smt().                                         (* the invariant at the first node *)
  move=> n; split; 2: smt().                               (* the next height *)
  by rewrite W32.ultE /#.                                  (* the nodes end at rightmost *)
wp.                                                        (* layer = 0 *)
sp.                                                        (* the initial assignments *)
if.                                                        (* the cached states, when the forest has eight nodes *)
- while (to_uint z <= spx_a) (8 - j).                      (* SK.seed in eight lanes: variant 8 - j *)
  + by move=> v; wp; call Xmss.Wots.Hash.copy_nbytes_ll; auto => /#. (* one copy terminates *)
  wp; call Xmss.Wots.Hash.sha256_x8_state_cache_ll. (* the cached state of F terminates *)
  call Xmss.H_state_cache_ll.                       (* the cached state of H terminates *)
  auto => &hr /> hz _.                              (* the cached states and the lanes: z <= a *)
  move=> j0; split => [/# | _]; split; [smt(W32.to_uint_cmp) | move=> l _ hl; rewrite W32.uleE /#]. (* the lanes end at 8; the heights start at 0 and end after z *)
by auto => &hr /> hz _; split; [smt(W32.to_uint_cmp) | move=> l _ hl; rewrite W32.uleE /#]. (* no cached states: the heights start at 0 and end after z *)
qed.

(* Termination: __fors_node terminates for the heights FORS uses, z <= a. *)
lemma fors_node_terminates : phoare [M.__fors_node : to_uint z <= spx_a ==> true] = 1%r.
proof.
proc.                   (* replace the procedure by its body *)
wp.                     (* the copies of the results *)
call fors_node_body_ll. (* the one call terminates *)
by auto.                (* z is passed on *)
qed.

(* Correctness: if __fors_node terminates, its result is the one of the
   specification (partial correctness). *)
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

(* Completeness: __fors_node always terminates, with the result of the
   specification (total correctness: fors_node_terminates and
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
proof. by conseq fors_node_terminates (fors_node_correct _sk_seed _pk_seed _i _z _a). qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 16: fors_sign(md, SK.seed, PK.seed, ADRS): for each of the k
   trees, the secret value of the leaf md selects and its authentication
   path.

   formosa-xmss: TreeSigAuthPathProof.build_auth_path_correct, for the
   authentication path of each tree. *)

(* Termination: __fors_sign always terminates. *)
lemma fors_sign_body_ll : islossless M.fors_sign.
proof.
proc.                                             (* replace the procedure by its body *)
have hA := spx_a_bounds; have hK := spx_k_bounds. (* the bounds *)
while (to_uint i <= spx_k) (spx_k - to_uint i).   (* the k trees: variant k - i *)
- move=> v.                                       (* one tree; v is the variant before it *)
  wp.                                             (* the tree counter *)
  while (to_uint i < spx_k /\ spx_k - to_uint i = v /\ to_uint j <= spx_a) (spx_a - to_uint j). (* its path: variant a - j *)
  + move=> v'.                                            (* one height; v' is the variant before it *)
    wp.                                                   (* the height counter *)
    call fors_node_terminates.                            (* the sibling (height j < a) terminates *)
    auto => &hr /> hi hj hlt.                             (* j < a *)
    rewrite W32.ultE W32.of_uintK modz_small 1:/# in hlt. (* as integers *)
    rewrite W32.to_uintD_small W32.to_uint1 /=; smt().    (* j + 1 does not wrap *)
  wp; call fors_skGen_terminates.                         (* the secret value terminates *)
  auto => &hr /> hi hlt.                                  (* i < k *)
  rewrite W64.ultE W64.of_uintK modz_small 1:/# in hlt.   (* as integers *)
  split; 1: smt().                                        (* the path starts at 0 *)
  move=> j0; split => [hj _|_ _ _]; 1: by rewrite W32.ultE W32.of_uintK modz_small /#. (* and ends at a *)
  rewrite W64.to_uintD_small W64.to_uint1 /=; smt(). (* i + 1 does not wrap *)
wp; call Xmss.Wots.Enc.base_2b_fors_terminates.      (* the indices terminate *)
auto => /> i0 hi hn; rewrite W64.ultE W64.of_uintK modz_small /#. (* the trees start at 0 and end at k *)
qed.

lemma fors_sign_terminates : islossless M.__fors_sign.
proof.
proc.                   (* replace the procedure by its body *)
wp.                     (* the copies of the results *)
call fors_sign_body_ll. (* the one call terminates *)
by auto.                (* the copies of the arguments *)
qed.

(* Correctness: if __fors_sign terminates, its result is the one of the
   specification (partial correctness). *)
lemma fors_sign_correct (_md _sk_seed _pk_seed : bytes) (_a : adrs) :
  hoare [ M.__fors_sign :
       to_list md = _md
    /\ to_list skseed = _sk_seed
    /\ cache_ok _pk_seed sha2_state_caches
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = fors_sign R.p _md _sk_seed _pk_seed _a ].
proof. admit. qed.

(* Completeness: __fors_sign always terminates, with the result of the
   specification (total correctness: fors_sign_terminates and
   fors_sign_correct together). *)
lemma fors_sign_complete (_md _sk_seed _pk_seed : bytes) (_a : adrs) :
  phoare [ M.__fors_sign :
       to_list md = _md
    /\ to_list skseed = _sk_seed
    /\ cache_ok _pk_seed sha2_state_caches
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = fors_sign R.p _md _sk_seed _pk_seed _a ] = 1%r.
proof. by conseq fors_sign_terminates (fors_sign_correct _md _sk_seed _pk_seed _a). qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 17: fors_pkFromSig(SIG_FORS, md, PK.seed, ADRS): the FORS
   public key, T_k of the k roots computed from the signature.

   formosa-xmss: RootFromSigProof.compute_root_equiv, for the authentication
   path loop of each tree. *)

(* Termination: __fors_pkfromsig always terminates. The trees go in batches
   of eight (8-way F for the leaves, 8-way H for each height). *)
lemma fors_pkFromSig_body_ll : islossless M.fors_pkfromsig.
proof.
proc.                                                 (* replace the procedure by its body *)
have hA := spx_a_bounds; have hK := spx_k_bounds.     (* the bounds *)
wp; call Xmss.Wots.Hash.T_k_terminates.               (* the public key (T_k) terminates *)
wp; call Xmss.Wots.Adrs.setKeyPairAddress_terminates. (* its key pair address terminates *)
call Xmss.Wots.Adrs.getKeyPairAddress_terminates.     (* its read terminates *)
call Xmss.Wots.Adrs.setTypeAndClear_terminates.       (* its type terminates *)
call Xmss.Wots.Adrs.adrs_clone_ll.                    (* its copy of ADRS terminates *)
wp.                                                   (* after the batches *)
while (to_uint batch <= (spx_k + 8 - 1) %/ 8 * 8 %/ 8) ((spx_k + 8 - 1) %/ 8 * 8 %/ 8 - to_uint batch). (* the batches of eight trees: variant *)
- move=> z.                                                 (* one batch; z is the variant before it *)
  wp.                                                       (* the batch counter *)
  while (true) (8 - l).                                     (* the roots are stored: variant 8 - l *)
  + move=> v; wp.                                           (* one root *)
    while (true) (inc - w); 1: by move=> v'; auto => /#.    (* its words: variant inc - w *)
    by auto => /#.                                          (* the variant decreases *)
  wp.                                                       (* the offset of the roots *)
  while (true) (spx_a - to_uint j).                         (* the heights: variant a - j *)
  + move=> v; wp.                                           (* one height *)
    call Xmss.Wots.Hash.H_lanes_ll.                         (* the eight parents (H) terminate *)
    wp.                                                     (* the addresses *)
    while (true) (8 - l).                                   (* the eight children pairs: variant 8 - l *)
    * move=> v'; wp.                                        (* one pair *)
      while (true) (inc - w); 1: by move=> v''; auto => /#. (* the swap: variant inc - w *)
      wp.                                                   (* the swap starts *)
      while (true) (inc - w); 1: by move=> v''; auto => /#. (* the copy: variant inc - w *)
      by auto => /#.                                        (* the variant decreases *)
    auto => &hr hlt; rewrite W32.ultE W32.of_uintK modz_small 1:/# in hlt. (* j < a *)
    move=> l0; split; 1: smt(). (* the pairs end *)
    by move=> _; rewrite W32.to_uintD_small W32.to_uint1 /=; smt(). (* j + 1 does not wrap *)
  wp.                                                    (* the heights start at 0 *)
  while (true) (8 - l).                                  (* the leaves are copied to the nodes: variant 8 - l *)
  + move=> v; wp.                                        (* one leaf *)
    while (true) (inc - w); 1: by move=> v'; auto => /#. (* its words: variant inc - w *)
    by auto => /#.                                       (* the variant decreases *)
  wp; call Xmss.Wots.Hash.f_x8_ll.                       (* the eight leaves (F) terminate *)
  while (true) (8 - l).                                  (* the eight secret values are read: variant 8 - l *)
  + move=> v; wp.                                        (* one value *)
    while (true) (inc - w); 1: by move=> v'; auto => /#. (* its words: variant inc - w *)
    by auto => /#.                                       (* the variant decreases *)
  auto => &hr [[hb hlt] <-].                             (* batch < ceil(k / 8) *)
  rewrite W64.ultE W64.of_uintK modz_small 1:/# in hlt.  (* as integers *)
  have hb1 : to_uint (batch{hr} + W64.one) = to_uint batch{hr} + 1 by rewrite W64.to_uintD_small W64.to_uint1 /=; smt(). (* batch + 1 does not wrap *)
  rewrite hb1 /=.               (* the variant decreases *)
  move=> l0; split; 1: smt().   (* the reads end *)
  move=> _ l1; split; 1: smt(). (* the copies end *)
  move=> _ j0; split; 1: by rewrite W32.ultE W32.of_uintK modz_small /#. (* the heights end *)
  move=> _ l2; split; 1: smt().               (* the stores end *)
  smt().                                      (* the next batch *)
wp; call Xmss.Wots.Adrs.adrsc_x8_ll.          (* the eight compressed addresses terminate *)
call Xmss.Wots.Hash.sha256_x8_state_cache_ll. (* the cached state of F terminates *)
call Xmss.Wots.Enc.base_2b_fors_terminates.   (* the indices terminate *)
auto => />; split; 1: smt().                  (* the batches start at 0 *)
by move=> b0 hb hn'; rewrite W64.ultE W64.of_uintK modz_small /#. (* and end at ceil(k / 8) *)
qed.

lemma fors_pkFromSig_terminates : islossless M.__fors_pkfromsig.
proof.
proc.                        (* replace the procedure by its body *)
wp.                          (* the copies of the results *)
call fors_pkFromSig_body_ll. (* the one call terminates *)
by auto.                     (* the copies of the arguments *)
qed.

(* Correctness: if __fors_pkfromsig terminates, its result is the one of the
   specification (partial correctness). *)
lemma fors_pkFromSig_correct (_sig _md _pk_seed : bytes) (_a : adrs) :
  hoare [ M.__fors_pkfromsig :
       to_list sig_fors = _sig
    /\ to_list md = _md
    /\ cache_ok _pk_seed sha2_state_caches
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = fors_pkFromSig R.p _sig _md _pk_seed _a ].
proof. admit. qed.

(* Completeness: __fors_pkfromsig always terminates, with the result of the
   specification (total correctness: fors_pkFromSig_terminates and
   fors_pkFromSig_correct together). *)
lemma fors_pkFromSig_complete (_sig _md _pk_seed : bytes) (_a : adrs) :
  phoare [ M.__fors_pkfromsig :
       to_list sig_fors = _sig
    /\ to_list md = _md
    /\ cache_ok _pk_seed sha2_state_caches
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = fors_pkFromSig R.p _sig _md _pk_seed _a ] = 1%r.
proof. by conseq fors_pkFromSig_terminates (fors_pkFromSig_correct _sig _md _pk_seed _a). qed.

end ForsSha2sT.

(* ==================================================================== *)
(* Fors, for the SHA2 parameter sets with n = 24 and 32 (SLH-DSA-
   SHA2-192s/f, -256s/f). *)
abstract theory ForsSha2lT.

clone import BaseSha2lT.BaseSha2lT as B.

(* The lemmas of XmssT (and through it WotsT, AdrsT, EncodingT, HashT),
   about this same model M. *)
clone XmssT.XmssSha2lT as Xmss with theory B <- B.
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
(* The bounds of FORS, and the procedures FORS calls that no earlier file
   needs: they terminate. *)

(* a is between 6 and 14, so the heights fit in any word. *)
lemma spx_a_bounds : 6 <= spx_a <= 14.
proof.
rewrite /spx_a.                  (* unfold a to a field of p *)
case: p_family => [|[|[|]]] ->.  (* one goal per parameter set *)
- by rewrite /slh_dsa_sha2_192s. (* sha2192s: compute *)
- by rewrite /slh_dsa_sha2_192f. (* sha2192f: compute *)
- by rewrite /slh_dsa_sha2_256s. (* sha2256s: compute *)
- by rewrite /slh_dsa_sha2_256f. (* sha2256f: compute *)
qed.

(* k is between 14 and 35. *)
lemma spx_k_bounds : 14 <= spx_k <= 35.
proof.
rewrite /spx_k.                  (* unfold k to a field of p *)
case: p_family => [|[|[|]]] ->.  (* one goal per parameter set *)
- by rewrite /slh_dsa_sha2_192s. (* sha2192s: compute *)
- by rewrite /slh_dsa_sha2_192f. (* sha2192f: compute *)
- by rewrite /slh_dsa_sha2_256s. (* sha2256s: compute *)
- by rewrite /slh_dsa_sha2_256f. (* sha2256f: compute *)
qed.

(* The label of a forest node is straight-line code. *)
lemma forest_label_ll : islossless M.__forest_label.
proof.
by proc; auto. (* straight-line code *)
qed.

(* Eight FORS leaves at once: two x8 hashes (PRF, then F) under eight
   compressed addresses. *)
lemma fors_leaves_x8_ll : islossless M.__fors_leaves_x8.
proof.
proc; inline M.fors_leaves_x8; wp.                (* the body of fors_leaves_x8 *)
call Xmss.Wots.Hash.f_x8_ll.                      (* the eight leaves (F) terminate *)
wp; call Xmss.Wots.Adrs.adrsc_x8_set_tree_index_ll. (* their tree indices terminate *)
call Xmss.Wots.Adrs.adrsc_x8_ll.                  (* their addresses terminate *)
wp; call Xmss.Wots.Hash.f_x8_ll.                  (* the eight secret values (PRF) terminate *)
call Xmss.Wots.Adrs.adrsc_x8_set_tree_index_ll.   (* their tree indices terminate *)
call Xmss.Wots.Adrs.adrsc_x8_ll.                  (* their addresses terminate *)
call Xmss.Wots.Adrs.setTreeHeight_terminates.     (* the leaf height terminates *)
wp; call Xmss.Wots.Adrs.adrs_clone_ll.            (* the leaf copy of ADRS terminates *)
call Xmss.Wots.Adrs.setKeyPairAddress_terminates. (* the key pair address terminates *)
call Xmss.Wots.Adrs.getKeyPairAddress_terminates. (* its read terminates *)
call Xmss.Wots.Adrs.setTypeAndClear_terminates.   (* the type terminates *)
call Xmss.Wots.Adrs.adrs_clone_ll.                (* the copy of ADRS terminates *)
by auto.                                          (* the arguments *)
qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 14: fors_skGen(SK.seed, PK.seed, ADRS, idx): the FORS secret
   value of leaf idx, a PRF output.

   formosa-xmss: Correctness_WOTS.expand_seed_correct derives the WOTS+
   secret values the same way (PRF of SK.seed under an address). *)

(* Termination: __fors_skgen always terminates. *)
lemma fors_skGen_terminates : islossless M.__fors_skgen.
proof.
proc; inline M.fors_skgen; wp.                    (* the body of fors_skgen *)
call Xmss.Wots.Hash.PRF_terminates.               (* the PRF terminates *)
call Xmss.Wots.Adrs.setTreeIndex_terminates.      (* the tree index terminates *)
call Xmss.Wots.Adrs.setKeyPairAddress_terminates. (* the key pair address terminates *)
call Xmss.Wots.Adrs.getKeyPairAddress_terminates. (* its read terminates *)
call Xmss.Wots.Adrs.setTypeAndClear_terminates.   (* the type terminates *)
call Xmss.Wots.Adrs.adrs_clone_ll.                (* the copy of ADRS terminates *)
by auto.                                          (* the arguments *)
qed.

(* Correctness: if __fors_skgen terminates, its result is the one of the
   specification (partial correctness). *)
lemma fors_skGen_correct (_sk_seed _pk_seed : bytes) (_a : adrs) (_idx : int) :
  hoare [ M.__fors_skgen :
       to_list skseed = _sk_seed
    /\ cache_ok _pk_seed sha2_state_caches
    /\ adrs_of adrs = _a
    /\ to_uint idx = _idx
    ==>
       to_list res = fors_skGen R.p _sk_seed _pk_seed _a _idx ].
proof. admit. qed.

(* Completeness: __fors_skgen always terminates, with the result of the
   specification (total correctness: fors_skGen_terminates and
   fors_skGen_correct together). *)
lemma fors_skGen_complete (_sk_seed _pk_seed : bytes) (_a : adrs) (_idx : int) :
  phoare [ M.__fors_skgen :
       to_list skseed = _sk_seed
    /\ cache_ok _pk_seed sha2_state_caches
    /\ adrs_of adrs = _a
    /\ to_uint idx = _idx
    ==>
       to_list res = fors_skGen R.p _sk_seed _pk_seed _a _idx ] = 1%r.
proof. by conseq fors_skGen_terminates (fors_skGen_correct _sk_seed _pk_seed _a _idx). qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 15: fors_node(SK.seed, i, z, PK.seed, ADRS): the node at height
   z and index i of the FORS forest, from its 2^z leaves F(skGen(..)).

   formosa-xmss: TreeHashProof.treehash_correct: the same tree computation,
   with leaves F(PRF(..)) instead of WOTS+ public keys. *)

(* The forest of the procedure: for every height layer = 0 .. z, the nodes
   from node = 2^(z - layer) * i up to rightmost, eight at a time while
   eight are left. It terminates when z <= a (for z = 2^32 - 1 the 32-bit
   test layer <= z would always hold). *)
lemma fors_node_body_ll : phoare [M.fors_node : to_uint z <= spx_a ==> true] = 1%r.
proof.
proc.                               (* replace the procedure by its body *)
have hA := spx_a_bounds.            (* 6 <= a <= 14 *)
call Xmss.Wots.Hash.copy_nbytes_ll. (* the copy of the root terminates *)
wp.                                 (* after the heights *)
while (to_uint z <= spx_a /\ to_uint layer <= to_uint z + 1) (to_uint z + 1 - to_uint layer). (* the heights: variant z + 1 - layer *)
- move=> v. (* one height; v is the variant before it *)
  wp.       (* the height counter *)
  while (to_uint z <= spx_a /\ to_uint layer <= to_uint z /\ to_uint z + 1 - to_uint layer = v) (to_uint rightmost - to_uint node). (* its nodes: variant rightmost - node *)
  + move=> v'. (* one step; v' is the variant before it *)
    if.        (* leaves (height 0) or inner nodes *)
    * seq 7 : ((to_uint z <= spx_a /\ to_uint layer <= to_uint z /\ to_uint z + 1 - to_uint layer = v) /\ node \ult rightmost /\ to_uint rightmost - to_uint node = v' /\ avail_nodes = rightmost - node). (* leaves: up to the branch on eight *)
      - wp; call (: true); 1: by auto.                (* no fact needed: the label *)
        call (: true); 1: by auto.                    (* the tree index *)
        call (: true); 1: by auto.                    (* the tree height *)
        by auto.                                      (* the counts *)
      - wp; call forest_label_ll.                     (* the label terminates *)
        call Xmss.Wots.Adrs.setTreeIndex_terminates.  (* the tree index terminates *)
        call Xmss.Wots.Adrs.setTreeHeight_terminates. (* the tree height terminates *)
        by auto.                                      (* the facts hold *)
      - if.                                           (* eight leaves at once, or one *)
        + wp; call fors_leaves_x8_ll.                 (* the eight leaves terminate *)
          auto => &hr /> hz hl hn ha.                 (* ha: eight nodes are left *)
          rewrite W32.ultE in hn.                     (* node < rightmost *)
          rewrite W32.uleE /= W32.to_uintB 1:W32.uleE 1:/# in ha. (* 8 <= rightmost - node *)
          rewrite W32.to_uintD_small. (* node + 8 does not wrap ... *)
          - by have := W32.to_uint_cmp rightmost{hr}; rewrite W32.of_uintK /=; smt(). (* ... as it is at most rightmost *)
          by rewrite W32.of_uintK /= /#.      (* the variant decreases by 8 *)
        wp; call Xmss.Wots.Hash.F_terminates. (* the leaf (F) terminates *)
        wp; call fors_skGen_terminates.       (* its secret value terminates *)
        auto => &hr /> hz hl hn _.            (* hn: node < rightmost *)
        rewrite W32.ultE in hn.               (* as integers *)
        rewrite W32.to_uintD_small.           (* node + 1 does not wrap ... *)
        - by have := W32.to_uint_cmp rightmost{hr}; rewrite W32.to_uint1 /=; smt(). (* ... as it is at most rightmost *)
        by rewrite W32.to_uint1 /#.    (* the variant decreases by 1 *)
      - hoare.                         (* the facts hold surely *)
        wp; call (: true); 1: by auto. (* the label *)
        call (: true); 1: by auto.     (* the tree index *)
        call (: true); 1: by auto.     (* the tree height *)
        by auto.                       (* the facts hold *)
      by [].                           (* probability 1 *)
    seq 14 : ((to_uint z <= spx_a /\ to_uint layer <= to_uint z /\ to_uint z + 1 - to_uint layer = v) /\ node \ult rightmost /\ to_uint rightmost - to_uint node = v' /\ avail_nodes = rightmost - node). (* inner nodes: up to the branch on eight *)
    - wp; call (: true); 1: by auto.                            (* no fact needed: the label of the node *)
      call (: true); 1: by auto.                                (* its tree index *)
      call (: true); 1: by auto.                                (* its tree height *)
      wp; call (: true); 1: by auto.                            (* the label of the left child *)
      by auto.                                                  (* the copies *)
    - wp; call forest_label_ll.                                 (* the label of the node terminates *)
      call Xmss.Wots.Adrs.setTreeIndex_terminates.              (* its tree index terminates *)
      call Xmss.Wots.Adrs.setTreeHeight_terminates.             (* its tree height terminates *)
      wp; call forest_label_ll.                                 (* the label of the left child terminates *)
      by auto.                                                  (* the facts hold *)
    - if.                                                       (* eight parents at once (8-way H), or one *)
      + wp; call Xmss.Wots.Hash.H_digests_ll.                   (* the digests terminate *)
        wp; call Xmss.Wots.Hash.H_children_ll.                  (* the children blocks terminate *)
        wp; call Xmss.Wots.Hash.H_adrs_ll.                      (* the ADRS blocks terminate *)
        auto => &hr /> hz hl hn ha.                             (* ha: eight nodes are left *)
        rewrite W32.ultE in hn.                                 (* node < rightmost *)
        rewrite W32.uleE /= W32.to_uintB 1:W32.uleE 1:/# in ha. (* 8 <= rightmost - node *)
        rewrite W32.to_uintD_small.                             (* node + 8 does not wrap ... *)
        - by have := W32.to_uint_cmp rightmost{hr}; rewrite W32.of_uintK /=; smt(). (* ... as it is at most rightmost *)
        by rewrite W32.of_uintK /= /#.        (* the variant decreases by 8 *)
      wp; call Xmss.Wots.Hash.H_terminates.   (* the one parent (H) terminates *)
      wp; call Xmss.Wots.Hash.copy_nbytes_ll. (* the right child copy terminates *)
      call Xmss.Wots.Hash.copy_nbytes_ll.     (* the left child copy terminates *)
      auto => &hr /> hz hl hn _.              (* hn: node < rightmost *)
      rewrite W32.ultE in hn.                 (* as integers *)
      rewrite W32.to_uintD_small.             (* node + 1 does not wrap ... *)
      - by have := W32.to_uint_cmp rightmost{hr}; rewrite W32.to_uint1 /=; smt(). (* ... as it is at most rightmost *)
      by rewrite W32.to_uint1 /#.    (* the variant decreases by 1 *)
    - hoare.                         (* the facts hold surely *)
      wp; call (: true); 1: by auto. (* the label of the node *)
      call (: true); 1: by auto.     (* its tree index *)
      call (: true); 1: by auto.     (* its tree height *)
      wp; call (: true); 1: by auto. (* the label of the left child *)
      by auto.                       (* the facts hold *)
    by [].                           (* probability 1 *)
  auto => &hr /> hz _ hl.            (* the first and last node of the height *)
  rewrite W32.uleE in hl.            (* layer <= z *)
  have hl1 : to_uint (layer{hr} + W32.one) = to_uint layer{hr} + 1. (* layer + 1 does not wrap ... *)
  - by rewrite W32.to_uintD_small W32.to_uint1 //=; smt(). (* ... as z <= 14 *)
  rewrite hl1 /=.                                          (* the variant decreases *)
  split; 1: smt().                                         (* the invariant at the first node *)
  move=> n; split; 2: smt().                               (* the next height *)
  by rewrite W32.ultE /#.                                  (* the nodes end at rightmost *)
wp.                                                        (* layer = 0 *)
sp.                                                        (* the initial assignments *)
if.                                                        (* the cached states, when the forest has eight nodes *)
- while (to_uint z <= spx_a) (8 - j).                      (* SK.seed in eight lanes: variant 8 - j *)
  + by move=> v; wp; call Xmss.Wots.Hash.copy_nbytes_ll; auto => /#. (* one copy terminates *)
  wp; call Xmss.Wots.Hash.sha256_x8_state_cache_ll. (* the cached state of F terminates *)
  call Xmss.H_state_cache_ll.                       (* the cached state of H terminates *)
  auto => &hr /> hz _.                              (* the cached states and the lanes: z <= a *)
  move=> j0; split => [/# | _]; split; [smt(W32.to_uint_cmp) | move=> l _ hl; rewrite W32.uleE /#]. (* the lanes end at 8; the heights start at 0 and end after z *)
by auto => &hr /> hz _; split; [smt(W32.to_uint_cmp) | move=> l _ hl; rewrite W32.uleE /#]. (* no cached states: the heights start at 0 and end after z *)
qed.

(* Termination: __fors_node terminates for the heights FORS uses, z <= a. *)
lemma fors_node_terminates : phoare [M.__fors_node : to_uint z <= spx_a ==> true] = 1%r.
proof.
proc.                   (* replace the procedure by its body *)
wp.                     (* the copies of the results *)
call fors_node_body_ll. (* the one call terminates *)
by auto.                (* z is passed on *)
qed.

(* Correctness: if __fors_node terminates, its result is the one of the
   specification (partial correctness). *)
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

(* Completeness: __fors_node always terminates, with the result of the
   specification (total correctness: fors_node_terminates and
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
proof. by conseq fors_node_terminates (fors_node_correct _sk_seed _pk_seed _i _z _a). qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 16: fors_sign(md, SK.seed, PK.seed, ADRS): for each of the k
   trees, the secret value of the leaf md selects and its authentication
   path.

   formosa-xmss: TreeSigAuthPathProof.build_auth_path_correct, for the
   authentication path of each tree. *)

(* Termination: __fors_sign always terminates. *)
lemma fors_sign_body_ll : islossless M.fors_sign.
proof.
proc.                                             (* replace the procedure by its body *)
have hA := spx_a_bounds; have hK := spx_k_bounds. (* the bounds *)
while (to_uint i <= spx_k) (spx_k - to_uint i).   (* the k trees: variant k - i *)
- move=> v.                                       (* one tree; v is the variant before it *)
  wp.                                             (* the tree counter *)
  while (to_uint i < spx_k /\ spx_k - to_uint i = v /\ to_uint j <= spx_a) (spx_a - to_uint j). (* its path: variant a - j *)
  + move=> v'.                                            (* one height; v' is the variant before it *)
    wp.                                                   (* the height counter *)
    call fors_node_terminates.                            (* the sibling (height j < a) terminates *)
    auto => &hr /> hi hj hlt.                             (* j < a *)
    rewrite W32.ultE W32.of_uintK modz_small 1:/# in hlt. (* as integers *)
    rewrite W32.to_uintD_small W32.to_uint1 /=; smt().    (* j + 1 does not wrap *)
  wp; call fors_skGen_terminates.                         (* the secret value terminates *)
  auto => &hr /> hi hlt.                                  (* i < k *)
  rewrite W64.ultE W64.of_uintK modz_small 1:/# in hlt.   (* as integers *)
  split; 1: smt().                                        (* the path starts at 0 *)
  move=> j0; split => [hj _|_ _ _]; 1: by rewrite W32.ultE W32.of_uintK modz_small /#. (* and ends at a *)
  rewrite W64.to_uintD_small W64.to_uint1 /=; smt(). (* i + 1 does not wrap *)
wp; call Xmss.Wots.Enc.base_2b_fors_terminates.      (* the indices terminate *)
auto => /> i0 hi hn; rewrite W64.ultE W64.of_uintK modz_small /#. (* the trees start at 0 and end at k *)
qed.

lemma fors_sign_terminates : islossless M.__fors_sign.
proof.
proc.                   (* replace the procedure by its body *)
wp.                     (* the copies of the results *)
call fors_sign_body_ll. (* the one call terminates *)
by auto.                (* the copies of the arguments *)
qed.

(* Correctness: if __fors_sign terminates, its result is the one of the
   specification (partial correctness). *)
lemma fors_sign_correct (_md _sk_seed _pk_seed : bytes) (_a : adrs) :
  hoare [ M.__fors_sign :
       to_list md = _md
    /\ to_list skseed = _sk_seed
    /\ cache_ok _pk_seed sha2_state_caches
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = fors_sign R.p _md _sk_seed _pk_seed _a ].
proof. admit. qed.

(* Completeness: __fors_sign always terminates, with the result of the
   specification (total correctness: fors_sign_terminates and
   fors_sign_correct together). *)
lemma fors_sign_complete (_md _sk_seed _pk_seed : bytes) (_a : adrs) :
  phoare [ M.__fors_sign :
       to_list md = _md
    /\ to_list skseed = _sk_seed
    /\ cache_ok _pk_seed sha2_state_caches
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = fors_sign R.p _md _sk_seed _pk_seed _a ] = 1%r.
proof. by conseq fors_sign_terminates (fors_sign_correct _md _sk_seed _pk_seed _a). qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 17: fors_pkFromSig(SIG_FORS, md, PK.seed, ADRS): the FORS
   public key, T_k of the k roots computed from the signature.

   formosa-xmss: RootFromSigProof.compute_root_equiv, for the authentication
   path loop of each tree. *)

(* Termination: __fors_pkfromsig always terminates. The trees go in batches
   of four (for n = 24 or 32 bytes, unlike the batches of eight for n = 16). *)
lemma fors_pkFromSig_body_ll : islossless M.fors_pkfromsig.
proof.
proc.                                                 (* replace the procedure by its body *)
have hA := spx_a_bounds; have hK := spx_k_bounds.     (* the bounds *)
wp; call Xmss.Wots.Hash.T_k_terminates.               (* the public key (T_k) terminates *)
wp; call Xmss.Wots.Adrs.setKeyPairAddress_terminates. (* its key pair address terminates *)
call Xmss.Wots.Adrs.getKeyPairAddress_terminates.     (* its read terminates *)
call Xmss.Wots.Adrs.setTypeAndClear_terminates.       (* its type terminates *)
call Xmss.Wots.Adrs.adrs_clone_ll.                    (* its copy of ADRS terminates *)
wp.                                                   (* after the batches *)
while (to_uint batch <= (spx_k + 4 - 1) %/ 4 * 4 %/ 4) ((spx_k + 4 - 1) %/ 4 * 4 %/ 4 - to_uint batch). (* the batches of four trees: variant *)
- move=> z.                                                 (* one batch; z is the variant before it *)
  wp.                                                       (* the batch counter *)
  while (true) (4 - l).                                     (* the roots are stored: variant 4 - l *)
  + move=> v; wp.                                           (* one root *)
    while (true) (inc - w); 1: by move=> v'; auto => /#.    (* its words: variant inc - w *)
    by auto => /#.                                          (* the variant decreases *)
  wp.                                                       (* the offset of the roots *)
  while (true) (spx_a - to_uint j).                         (* the heights: variant a - j *)
  + move=> v; wp.                                           (* one height *)
    call Xmss.Wots.Hash.H_lanes_ll.                         (* the four parents (H) terminate *)
    wp.                                                     (* the addresses *)
    while (true) (4 - l).                                   (* the four children pairs: variant 4 - l *)
    * move=> v'; wp.                                        (* one pair *)
      while (true) (inc - w); 1: by move=> v''; auto => /#. (* the swap: variant inc - w *)
      wp.                                                   (* the swap starts *)
      while (true) (inc - w); 1: by move=> v''; auto => /#. (* the copy: variant inc - w *)
      by auto => /#.                                        (* the variant decreases *)
    auto => &hr hlt; rewrite W32.ultE W32.of_uintK modz_small 1:/# in hlt. (* j < a *)
    move=> l0; split; 1: smt(). (* the pairs end *)
    by move=> _; rewrite W32.to_uintD_small W32.to_uint1 /=; smt(). (* j + 1 does not wrap *)
  wp.                                                    (* the heights start at 0 *)
  while (true) (4 - l).                                  (* the leaves are copied to the nodes: variant 4 - l *)
  + move=> v; wp.                                        (* one leaf *)
    while (true) (inc - w); 1: by move=> v'; auto => /#. (* its words: variant inc - w *)
    by auto => /#.                                       (* the variant decreases *)
  wp; call Xmss.Wots.Hash.f_x8_ll.                       (* the four leaves (F) terminate *)
  while (true) (4 - l).                                  (* the four secret values are read: variant 4 - l *)
  + move=> v; wp.                                        (* one value *)
    while (true) (inc - w); 1: by move=> v'; auto => /#. (* its words: variant inc - w *)
    by auto => /#.                                       (* the variant decreases *)
  auto => &hr [[hb hlt] <-].                             (* batch < ceil(k / 4) *)
  rewrite W64.ultE W64.of_uintK modz_small 1:/# in hlt.  (* as integers *)
  have hb1 : to_uint (batch{hr} + W64.one) = to_uint batch{hr} + 1 by rewrite W64.to_uintD_small W64.to_uint1 /=; smt(). (* batch + 1 does not wrap *)
  rewrite hb1 /=.               (* the variant decreases *)
  move=> l0; split; 1: smt().   (* the reads end *)
  move=> _ l1; split; 1: smt(). (* the copies end *)
  move=> _ j0; split; 1: by rewrite W32.ultE W32.of_uintK modz_small /#. (* the heights end *)
  move=> _ l2; split; 1: smt().               (* the stores end *)
  smt().                                      (* the next batch *)
wp; call Xmss.Wots.Adrs.adrsc_x8_ll.          (* the eight compressed addresses terminate *)
call Xmss.Wots.Hash.sha256_x8_state_cache_ll. (* the cached state of F terminates *)
call Xmss.Wots.Enc.base_2b_fors_terminates.   (* the indices terminate *)
auto => />; split; 1: smt().                  (* the batches start at 0 *)
by move=> b0 hb hn'; rewrite W64.ultE W64.of_uintK modz_small /#. (* and end at ceil(k / 4) *)
qed.

lemma fors_pkFromSig_terminates : islossless M.__fors_pkfromsig.
proof.
proc.                        (* replace the procedure by its body *)
wp.                          (* the copies of the results *)
call fors_pkFromSig_body_ll. (* the one call terminates *)
by auto.                     (* the copies of the arguments *)
qed.

(* Correctness: if __fors_pkfromsig terminates, its result is the one of the
   specification (partial correctness). *)
lemma fors_pkFromSig_correct (_sig _md _pk_seed : bytes) (_a : adrs) :
  hoare [ M.__fors_pkfromsig :
       to_list sig_fors = _sig
    /\ to_list md = _md
    /\ cache_ok _pk_seed sha2_state_caches
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = fors_pkFromSig R.p _sig _md _pk_seed _a ].
proof. admit. qed.

(* Completeness: __fors_pkfromsig always terminates, with the result of the
   specification (total correctness: fors_pkFromSig_terminates and
   fors_pkFromSig_correct together). *)
lemma fors_pkFromSig_complete (_sig _md _pk_seed : bytes) (_a : adrs) :
  phoare [ M.__fors_pkfromsig :
       to_list sig_fors = _sig
    /\ to_list md = _md
    /\ cache_ok _pk_seed sha2_state_caches
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = fors_pkFromSig R.p _sig _md _pk_seed _a ] = 1%r.
proof. by conseq fors_pkFromSig_terminates (fors_pkFromSig_correct _sig _md _pk_seed _a). qed.

end ForsSha2lT.
