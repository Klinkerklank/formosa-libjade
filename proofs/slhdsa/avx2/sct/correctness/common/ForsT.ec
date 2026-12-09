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

(* ------------------------------------------------------------------ *)
(* Supporting definitions and lemmas for the correctness of fors_node. *)

(* The recursive specification, one step at a time: a leaf is F of its
   secret value ... *)
lemma fors_node0 (sk ps : bytes) (j : int) (a : adrs) :
  fors_node R.p sk j 0 ps a = F R.p ps (setTreeIndex (setTreeHeight a 0) j) (fors_skGen R.p sk ps a j).
proof.
by rewrite /fors_node range_geq. (* no heights: the leaf *)
qed.

(* ... and an inner node is H of its two children. *)
lemma fors_nodeS (sk ps : bytes) (j l : int) (a : adrs) : 0 < l =>
  fors_node R.p sk j l ps a
  = H R.p ps (setTreeIndex (setTreeHeight a l) j)
      (fors_node R.p sk (2 * j) (l - 1) ps a ++ fors_node R.p sk (2 * j + 1) (l - 1) ps a).
proof.
move=> hl.                                       (* a positive height *)
by rewrite /fors_node /= rangeSr 1:/# rev_rcons. (* height l comes first *)
qed.

(* The tree height of a cleared ADRS is 0: setting it to 0 changes
   nothing. *)
lemma chain0_clear (a : adrs) (y k : int) : size a = 32 =>
  setChainAddress (setKeyPairAddress (setTypeAndClear a y) k) 0 = setKeyPairAddress (setTypeAndClear a y) k.
proof.
move=> ha. (* a 32-byte ADRS *)
rewrite /setChainAddress /setKeyPairAddress /setTypeAndClear !FIPS205_Address_Props.toByte0 //. (* the setters, with zero bytes *)
rewrite /slice !drop0 /=. (* slices as take and drop *)
have hT : size (take 16 a ++ toByte y 4) = 20 by rewrite size_cat size_take // ha FIPS205_Address_Props.size_toByte4. (* the kept bytes and the type *)
rewrite !take_cat !drop_cat hT /=. (* split at the type *)
rewrite take0 cats0 !size_cat size_take // ha !FIPS205_Address_Props.size_toByte4 /=. (* the sizes *)
rewrite take0 /=.            (* nothing of the zeros before the key pair *)
rewrite -!catA /=; do 3! congr. (* the same first 24 bytes *)
rewrite !EclibExtra.drop_nseq // !EclibExtra.take_nseq /=. (* the zero bytes ... *)
rewrite !EclibExtra.drop_nseq // !EclibExtra.take_nseq /=. (* ... after byte 24 *)
by apply (eq_from_nth W8.zero); rewrite ?size_cat ?size_nseq //= => i hi; rewrite nth_cat !nth_nseq_if size_nseq /#. (* 4 + 4 zero bytes are 8 *)
qed.

(* Four FORS leaves idx .. idx + 3: F of their secret values. *)
lemma fors_leaves_x4_correct (_sk _ps : bytes) (_A : W32.t Array8.t) (_k : int) :
  hoare [ M.__fors_leaves_x4 :
    to_list skseed = _sk /\ to_list pkseed = _ps /\ adrs = _A /\ to_uint idx = _k
    /\ 0 <= _k /\ _k + 4 < 2 ^ 32 ==>
    forall l, 0 <= l < 4 =>
      Xmss.Wots.Hash.lane res l
      = F R.p _ps (setTreeIndex (setTreeHeight (adrs_of _A) 0) (_k + l)) (fors_skGen R.p _sk _ps (adrs_of _A) (_k + l)) ].
proof.
proc; inline M.fors_leaves_x4; wp. (* the body of fors_leaves_x4 *)
ecall (Xmss.Wots.Hash.thash_x4_wrap_correct (to_list pkseed0) adrs0 w67 sks). (* the four leaves: F lanes *)
wp. (* after the secret values *)
ecall (Xmss.Wots.Hash.thash_x4_wrap_correct (to_list pkseed0) skadrs w67 seeds). (* the four secret values: PRF lanes *)
ecall (Xmss.Wots.Adrs.setKeyPairAddress_correct (adrs_of skadrs) (to_uint kpa)). (* the key pair address *)
ecall (Xmss.Wots.Adrs.getKeyPairAddress_correct (adrs_of adrs0)). (* read from ADRS *)
ecall (Xmss.Wots.Adrs.setTypeAndClear_correct (adrs_of skadrs) 6). (* type FORS_PRF *)
ecall (Xmss.Wots.Adrs.adrs_clone_correct adrs0). (* a copy of ADRS *)
have h32 : W32.modulus = 4294967296 by done. (* 2^32 *)
while (to_list skseed0 = _sk /\ to_list pkseed0 = _ps /\ adrs0 = _A /\ 0 <= _k /\ _k + 4 < 2 ^ 32 /\ zero = W32.zero
    /\ (forall l, 0 <= l < 4 => Xmss.Wots.Hash.lane seeds l = _sk)
    /\ 0 <= j <= 4 /\ to_uint idx0 = _k + j
    /\ (forall l, 0 <= l < j => w67.[2 * l] = W32.zero /\ to_uint w67.[2 * l + 1] = _k + l)). (* the lane words below j are set *)
- auto => &hr /> hk0 hk4 hseeds hj0 _ hidx hw hj4. (* one lane *)
  split; 1: smt(). (* j + 1 <= 4 *)
  split; 1: by rewrite W32.to_uintD_small W32.to_uint1 hidx // /#. (* idx + 1 does not wrap *)
  move=> l hl0 hl1. (* lane l *)
  rewrite !Array8.get_setE 1..4:/#. (* the words written *)
  case: (l = j{hr}) => [-> /=|hlj]; 1: smt(). (* the new lane *)
  rewrite ifF 1:/# ifF 1:/# ifF 1:/#. (* an old lane ... *)
  rewrite ifF 1:/#. (* ... is not written *)
  by apply hw => /#. (* the invariant *)
wp. (* zero and j *)
while (to_list skseed0 = _sk /\ to_list pkseed0 = _ps /\ adrs0 = _A /\ to_uint idx0 = _k /\ 0 <= _k /\ _k + 4 < 2 ^ 32
    /\ 0 <= j <= 4 /\ (forall l, 0 <= l < j => Xmss.Wots.Hash.lane seeds l = _sk)). (* the seeds below j are copied *)
- wp; ecall (Xmss.Wots.Hash.copy_nbytes_correct skseed0). (* one copy *)
  auto => &hr /> hk0 hk4 hj0 _ hs hj4. (* the state before *)
  split; 1: smt(). (* j + 1 <= 4 *)
  move=> l hl0 hl1. (* seed l *)
  have hn := Xmss.Wots.Hash.spx_n_bounds. (* 16 <= n <= 32 *)
  rewrite /Xmss.Wots.Hash.lane. (* bytewise *)
  case: (l = j{hr}) => [->|hlj]. (* the new seed, or an old one *)
  - rewrite /to_list; apply eq_in_mkseq => t ht /=. (* byte t *)
    by rewrite Array_sk_bytes.initiE 1:/# /= ifT 1:/# /#. (* is copied *)
  rewrite -(hs l) 1:/# /Xmss.Wots.Hash.lane; apply eq_in_mkseq => t ht /=. (* byte t *)
  rewrite Array_sk_bytes.initiE /=; 1: by rewrite /sk_bytes /#. (* of the buffer *)
  by rewrite ifF 1:/#. (* is kept *)
auto => &hr /> hk0 hk4. (* the state at the start *)
try (split; 1: smt()). (* the empty entry case, if auto kept it *)
move=> j0 seeds0 hj0 hj00 hj4 hs. (* the seeds are copied *)
split; 1: smt(). (* the lane loop starts *)
move=> idx1 j1 w hj1 _ hj10 hj14 hidx hw sk1 hsk1 kp hkp skA hskA sks0 hsks lv hlv l hl0 hl4. (* the lane words, the addresses, the two hashes; lane l *)
have [hw6 hw7] := hw l _; 1: smt(). (* words 2l and 2l + 1 *)
rewrite hlv 1:/# hsks 1:/# hs 1:/#. (* F of PRF of SK.seed *)
rewrite /Xmss.Wots.Hash.lane_adrs !AdrsProps.adrs_of_chain_hash hw6 hw7 W32.to_uint0. (* tree height 0, tree index idx + l *)
rewrite /fors_skGen /= hskA hsk1 hkp chain0_clear; 1: exact AdrsProps.size_adrs_of. (* the PRF address of the specification *)
by rewrite /FORS_PRF /PRF /F. (* PRF and F are the same SHAKE256 call *)
qed.

(* The flat tree stores the heights of one FORS tree one after the other,
   from the 2^a leaves up to the root: local node j at height l has label
   lbl j l, and its n bytes start at byte lbl j l * n. *)
op lbl (j l : int) : int = 2 ^ (spx_a + 1) - 2 ^ (spx_a + 1 - l) + j.

(* Node j (counted across the k trees) of height l is local node
   j - t 2^(a - l) of tree t. *)
op off (t l : int) : int = t * 2 ^ (spx_a - l).

(* The bytes of a local node, and of node j of tree t. *)
op lnode (ft : W8.t Array_fors_tree_bytes.t) (j l : int) : bytes =
  mkseq (fun k => ft.[lbl j l * spx_n + k]) spx_n.

op tnode (t : int) (ft : W8.t Array_fors_tree_bytes.t) (j l : int) : bytes =
  lnode ft (j - off t l) l.

(* 2^(k + 1) = 2 * 2^k. *)
lemma pow2S (k : int) : 0 <= k => 2 ^ (k + 1) = 2 * 2 ^ k.
proof.
by move=> hk; rewrite exprS. (* one more factor 2 *)
qed.

(* 2^(a + b) = 2^a * 2^b. *)
lemma pow2D (a b : int) : 0 <= a => 0 <= b => 2 ^ (a + b) = 2 ^ a * 2 ^ b.
proof.
by move=> ha hb; rewrite StdOrder.IntOrder.Domain.exprD_nneg. (* the exponents add *)
qed.

(* A lower height comes first: every node of height l is before every
   node of a greater height. *)
lemma lbl_lt (j l j' l' : int) :
  0 <= l < l' <= spx_a => 0 <= j < 2 ^ (spx_a - l) => 0 <= j' => lbl j l < lbl j' l'.
proof.
move=> hl hj hj'. (* the bounds *)
have h1 : 2 ^ (spx_a + 1 - l) = 2 * 2 ^ (spx_a - l) by rewrite (_ : spx_a + 1 - l = (spx_a - l) + 1) 1:/# pow2S /#. (* 2^(k + 1) *)
have h2 : 2 ^ (spx_a + 1 - l') <= 2 ^ (spx_a - l) by apply StdOrder.IntOrder.ler_weexpn2l => /#. (* a higher height starts later *)
rewrite /lbl /#. (* lbl j l < 2^(a + 1) - 2^(a - l) *)
qed.

(* Node byte addresses are small (below 2^20). *)
lemma lbl_small (j l : int) : 0 <= l <= spx_a => 0 <= j < 2 ^ (spx_a - l) =>
  0 <= lbl j l * spx_n /\ lbl j l * spx_n + 2 * spx_n <= 2 ^ 20.
proof.
move=> hl hj.                              (* the bounds *)
have hA := spx_a_bounds.                   (* 6 <= a <= 14 *)
have hn := Xmss.Wots.Hash.spx_n_bounds.    (* 16 <= n <= 32 *)
have h1 : 2 ^ (spx_a + 1 - l) = 2 * 2 ^ (spx_a - l) by rewrite (_ : spx_a + 1 - l = (spx_a - l) + 1) 1:/# pow2S /#. (* 2^(k + 1) *)
have h2 : 2 ^ (spx_a + 1 - l) <= 2 ^ (spx_a + 1) by apply StdOrder.IntOrder.ler_weexpn2l => /#. (* l >= 0 *)
have h3 : 1 <= 2 ^ (spx_a - l) by apply StdOrder.IntOrder.exprn_ege1 => /#. (* a height has a node *)
have h4 : 2 ^ (spx_a + 1) <= 2 ^ 15 by apply StdOrder.IntOrder.ler_weexpn2l => /#. (* a <= 14 *)
have h0 : 0 <= lbl j l by rewrite /lbl /#.                       (* the label is nonnegative *)
have hle : lbl j l + 2 <= 32768 by move: h4; rewrite /lbl /= /#. (* and below 2^15 - 1 *)
split; 1: by apply StdOrder.IntOrder.mulr_ge0 => /#.             (* the address is nonnegative *)
have := StdOrder.IntOrder.ler_pmul (lbl j l + 2) 32768 spx_n 32 _ _ _ _; 1..4: smt(). (* (lbl + 2) n <= 2^20 *)
by rewrite mulrDl /= /#. (* below 2^20 *)
qed.

(* The nodes of the tree are within the flat tree. *)
lemma lbl_bound (j l : int) :
  0 <= l <= spx_a => 0 <= j < 2 ^ (spx_a - l) => 0 <= lbl j l /\ (lbl j l + 1) * spx_n <= fors_tree_bytes.
proof.
move=> hl hj.                           (* the bounds *)
have hA := spx_a_bounds.                (* 6 <= a <= 14 *)
have hn := Xmss.Wots.Hash.spx_n_bounds. (* 16 <= n <= 32 *)
have h1 : 2 ^ (spx_a + 1 - l) = 2 * 2 ^ (spx_a - l) by rewrite (_ : spx_a + 1 - l = (spx_a - l) + 1) 1:/# pow2S /#. (* 2^(k + 1) *)
have h2 : 2 ^ (spx_a + 1 - l) <= 2 ^ (spx_a + 1) by apply StdOrder.IntOrder.ler_weexpn2l => /#. (* l >= 0 *)
have h3 : 1 <= 2 ^ (spx_a - l) by apply StdOrder.IntOrder.exprn_ege1 => /#. (* a height has a node *)
split; 1: by rewrite /lbl /#.                 (* the label is nonnegative *)
rewrite /fors_tree_bytes pow2E 1:/#.          (* 2^(a + 1) - 1 nodes *)
apply StdOrder.IntOrder.ler_pmul2r; 1: smt(). (* n bytes each *)
by rewrite /lbl /#.                           (* lbl j l < 2^(a + 1) - 1 *)
qed.

(* A node of a rewritten flat tree. *)
lemma lnode_init (f : int -> W8.t) (j l : int) :
  0 <= l <= spx_a => 0 <= j < 2 ^ (spx_a - l) =>
  lnode (Array_fors_tree_bytes.init f) j l = mkseq (fun k => f (lbl j l * spx_n + k)) spx_n.
proof.
move=> hl hj; have [h0 h1] := lbl_bound j l hl hj. (* the node is in the tree *)
have hn := Xmss.Wots.Hash.spx_n_bounds.            (* 16 <= n <= 32 *)
rewrite /lnode; apply eq_in_mkseq => k hk /=.      (* bytewise *)
rewrite Array_fors_tree_bytes.initiE //.           (* byte lbl j l * n + k *)
split; 1: smt(StdOrder.IntOrder.mulr_ge0).         (* is not negative *)
by move=> _; move: h1; rewrite mulrDl /#.          (* and in the tree *)
qed.

(* A node outside a rewritten range keeps its bytes. *)
lemma lnode_keep (ft : W8.t Array_fors_tree_bytes.t) (f : int -> W8.t) (lo hi j l : int) :
  (forall k, (k < lo \/ hi <= k) => f k = ft.[k]) =>
  0 <= l <= spx_a => 0 <= j < 2 ^ (spx_a - l) =>
  (lbl j l + 1) * spx_n <= lo \/ hi <= lbl j l * spx_n =>
  lnode (Array_fors_tree_bytes.init f) j l = lnode ft j l.
proof.
move=> hf hl hj hr; rewrite lnode_init //.    (* the bytes of the node *)
rewrite /lnode; apply eq_in_mkseq => k hk /=. (* bytewise *)
by apply hf; move: hr; rewrite mulrDl /#.     (* outside the rewritten range *)
qed.

(* A node inside a rewritten range has the new bytes. *)
lemma lnode_in (f g : int -> W8.t) (j l : int) :
  0 <= l <= spx_a => 0 <= j < 2 ^ (spx_a - l) =>
  (forall k, 0 <= k < spx_n => f (lbl j l * spx_n + k) = g k) =>
  lnode (Array_fors_tree_bytes.init f) j l = mkseq g spx_n.
proof.
move=> hl hj hf.              (* the bounds and the bytes *)
rewrite lnode_init //.        (* the bytes of the node *)
apply eq_in_mkseq => k hk /=. (* bytewise *)
exact hf.                     (* the new bytes *)
qed.

(* The leaves are the first nodes of the flat tree. *)
lemma lbl0 (j : int) : lbl j 0 = j.
proof.
by rewrite /lbl. (* 2^(a + 1) - 2^(a + 1) + j *)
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

(* The byte address of a node does not wrap. *)
lemma lbl_addr (r : W64.t) (j l : int) :
  0 <= l <= spx_a => 0 <= j < 2 ^ (spx_a - l) => to_uint r = lbl j l =>
  to_uint (r * W64.of_int spx_n) = lbl j l * spx_n.
proof.
move=> hl hj hr.                        (* the label in r *)
have hn := Xmss.Wots.Hash.spx_n_bounds. (* 16 <= n <= 32 *)
have [h0 h1] := lbl_small j l hl hj.    (* the address is below 2^20 *)
have hn64 : to_uint (W64.of_int spx_n) = spx_n by rewrite W64.of_uintK modz_small /#. (* n as a word *)
rewrite W64.to_uintM_small hn64 hr //. (* no wrap ... *)
apply (StdOrder.IntOrder.ler_lt_trans (2 ^ 20)) => //. (* ... below 2^20 < 2^64 *)
by apply (StdOrder.IntOrder.ler_trans (lbl j l * spx_n + 2 * spx_n)) => //; apply StdOrder.IntOrder.ler_addl; smt(). (* lbl_small *)
qed.

(* The subtree of node i at height z: the local nodes of height l under it.
   With t = i / 2^(a - z) and i' = i mod 2^(a - z), node j of height l is
   in it iff 2^(z - l) i <= j < 2^(z - l) (i + 1); then its local index
   j - off t l is in 2^(z - l) i' .. 2^(z - l) (i' + 1), within the tree. *)
lemma off_split (t z l : int) : 0 <= l <= z => z <= spx_a =>
  off t l = 2 ^ (z - l) * (t * 2 ^ (spx_a - z)).
proof.
move=> hl hz.                                    (* the bounds *)
rewrite /off (_ : spx_a - l = (z - l) + (spx_a - z)) 1:/# (pow2D (z - l) (spx_a - z)) 1,2:/#. (* split the exponent *)
by ring.                                         (* reorder *)
qed.

lemma loc_range (i z l j : int) : 0 <= l <= z => z <= spx_a => 0 <= i =>
  2 ^ (z - l) * i <= j < 2 ^ (z - l) * (i + 1) =>
  2 ^ (z - l) * (i %% 2 ^ (spx_a - z)) <= j - off (i %/ 2 ^ (spx_a - z)) l < 2 ^ (z - l) * (i %% 2 ^ (spx_a - z) + 1)
  /\ 2 ^ (z - l) * (i %% 2 ^ (spx_a - z) + 1) <= 2 ^ (spx_a - l).
proof.
move=> hl hz hi hj.                              (* the bounds *)
have hp : 0 < 2 ^ (spx_a - z) by apply StdOrder.IntOrder.expr_gt0. (* a positive modulus *)
have hq : 0 < 2 ^ (z - l) by apply StdOrder.IntOrder.expr_gt0.     (* a positive factor *)
have hd := divz_eq i (2 ^ (spx_a - z)).          (* i = t 2^(a - z) + i' *)
have hm : 0 <= i %% 2 ^ (spx_a - z) < 2 ^ (spx_a - z) by smt(modz_ge0 ltz_pmod). (* 0 <= i' < 2^(a - z) *)
rewrite (off_split _ z) //.                      (* off as 2^(z - l) (t 2^(a - z)) *)
split; 1: smt().                                 (* the local range *)
rewrite (_ : spx_a - l = (z - l) + (spx_a - z)) 1:/# (pow2D (z - l) (spx_a - z)) 1,2:/#. (* split the exponent *)
apply StdOrder.IntOrder.ler_pmul2l => /#.        (* i' + 1 <= 2^(a - z) *)
qed.

(* The label of node j, from the forest label (j mod 2^(a - l)). *)
lemma loc_mod (i z l j : int) : 0 <= l <= z => z <= spx_a => 0 <= i =>
  2 ^ (z - l) * i <= j < 2 ^ (z - l) * (i + 1) =>
  j %% 2 ^ (spx_a - l) = j - off (i %/ 2 ^ (spx_a - z)) l.
proof.
move=> hl hz hi hj.                      (* the bounds *)
have [h1 h2] := loc_range i z l j hl hz hi hj. (* the local index is in the tree *)
have -> : j = (j - off (i %/ 2 ^ (spx_a - z)) l) + (i %/ 2 ^ (spx_a - z)) * 2 ^ (spx_a - l) by rewrite /off; ring. (* local index plus t 2^(a - l) *)
rewrite modzMDr modz_small; 1: smt(StdOrder.IntOrder.expr_gt0). (* the local index *)
by rewrite /off; ring.                   (* j - off *)
qed.

(* The label of a node (forest_label): 2^(a + 1) - 2^(a + 1 - z) + i mod 2^(a - z). *)
lemma forest_label_correct (_j _l : int) :
  hoare [ M.__forest_label :
    to_uint i = _j /\ to_uint z = _l /\ 0 <= _l <= spx_a ==>
    to_uint res = lbl (_j %% 2 ^ (spx_a - _l)) _l ].
proof.
proc.                             (* replace the procedure by its body *)
have hA := spx_a_bounds.          (* 6 <= a <= 14 *)
auto => &hr [#] hj hl hl0 hl1 /=. (* the straight-line code *)
have he1 : to_uint (W32.of_int (spx_a + 1)) = spx_a + 1 by rewrite W32.of_uintK modz_small /#. (* a + 1 as a word *)
have he2 : to_uint (W32.of_int (spx_a + 1) - z{hr}) = spx_a + 1 - _l by rewrite W32.to_uintB 1:W32.uleE /#. (* a + 1 - z does not wrap *)
have hp1 := Xmss.shl1 (W32.of_int (spx_a + 1)) _; 1: by rewrite he1 /#. (* 2^(a + 1) (shl1) *)
have hp2 := Xmss.shl1 (W32.of_int (spx_a + 1) - z{hr}) _; 1: by rewrite he2 /#. (* 2^(a + 1 - z) (shl1) *)
rewrite he1 in hp1; rewrite he2 in hp2. (* the exponents *)
have hsr : to_uint ((SHL_64 W64.one (truncateu8 (W32.of_int (spx_a + 1) - z{hr}))).`6 `>>` W8.one) = 2 ^ (spx_a - _l). (* 2^(a + 1 - z) / 2 *)
- rewrite /(`>>`) W8.to_uint1 /=. (* a shift by 1 ... *)
  rewrite W64.to_uint_shr 1:// hp2 (_ : spx_a + 1 - _l = (spx_a - _l) + 1) 1:/# pow2S 1:/# /= mulKz //. (* ... halves *)
have hM : 1 <= 2 ^ (spx_a - _l) <= 2 ^ 14 by split; [apply StdOrder.IntOrder.exprn_ege1 => /# | move=> _; apply StdOrder.IntOrder.ler_weexpn2l => /#]. (* the modulus *)
have hum : to_uint (zeroextu64 i{hr} \umod ((SHL_64 W64.one (truncateu8 (W32.of_int (spx_a + 1) - z{hr}))).`6 `>>` W8.one)) = _j %% 2 ^ (spx_a - _l). (* i mod 2^(a - z) *)
- rewrite W64.umodE /ulift2 hsr W2u32.to_uint_zeroextu64 hj W64.of_uintK modz_small //. (* as integers *)
  have h64 : 2 ^ 14 < W64.modulus by done. (* 2^14 < 2^64 *)
  have hm0 : 0 <= _j %% 2 ^ (spx_a - _l) by apply modz_ge0 => /#. (* the remainder is nonnegative *)
  have hm1 : _j %% 2 ^ (spx_a - _l) < 2 ^ (spx_a - _l) by apply ltz_pmod => /#. (* and below the modulus *)
  rewrite StdOrder.IntOrder.ger0_norm 1:/#. (* a positive modulus *)
  split => // _.                             (* no wrap *)
  apply (StdOrder.IntOrder.ltr_le_trans (2 ^ (spx_a - _l))) => //. (* below 2^(a - z) ... *)
  apply (StdOrder.IntOrder.ler_trans (2 ^ 14)); 1: by case: hM.      (* ... <= 2^14 ... *)
  by apply StdOrder.IntOrder.ltrW.                                   (* ... < 2^64 *)
have h2 : 2 ^ (spx_a + 1 - _l) <= 2 ^ (spx_a + 1) by apply StdOrder.IntOrder.ler_weexpn2l => /#. (* z >= 0 *)
have h4 : 2 ^ (spx_a + 1) <= 2 ^ 15 by apply StdOrder.IntOrder.ler_weexpn2l => /#. (* a <= 14 *)
have hsub : to_uint ((SHL_64 W64.one (truncateu8 (W32.of_int (spx_a + 1)))).`6 - (SHL_64 W64.one (truncateu8 (W32.of_int (spx_a + 1) - z{hr}))).`6) = 2 ^ (spx_a + 1) - 2 ^ (spx_a + 1 - _l). (* the difference *)
- by rewrite W64.to_uintB 1:W64.uleE hp1 hp2. (* does not wrap *)
rewrite W64.to_uintD_small hsub hum /lbl //. (* the sum ... *)
have hm1 : _j %% 2 ^ (spx_a - _l) < 2 ^ (spx_a - _l) by apply ltz_pmod => /#. (* the remainder *)
have hp0 : 0 < 2 ^ (spx_a + 1 - _l) by apply StdOrder.IntOrder.expr_gt0. (* a positive power *)
have hc : 2 ^ 15 + 2 ^ 14 < W64.modulus by done. (* 2^15 + 2^14 < 2^64 *)
apply (StdOrder.IntOrder.ler_lt_trans (2 ^ 15 + 2 ^ 14)) => //. (* ... is below 2^15 + 2^14 *)
move: hM h4 hm1 hp0; pose A := 2 ^ (spx_a + 1); pose B := 2 ^ (spx_a + 1 - _l); pose D := 2 ^ (spx_a - _l). (* the powers as atoms *)
pose C := _j %% D; pose P := 2 ^ 15; pose Q := 2 ^ 14. (* for smt *)
smt().                                                 (* linear arithmetic *)
qed.

(* The tree height and index (words 6 and 7) keep the first 24 bytes ... *)
lemma top24_tree (a : adrs) (l j : int) : size a = 32 =>
  slice (setTreeIndex (setTreeHeight a l) j) 0 24 = slice a 0 24.
proof.
move=> ha. (* 32 bytes *)
rewrite /setHashAddress Xmss.slice0_cat; 1: by rewrite /slice drop0 size_take // Xmss.size_chain. (* before the tree index *)
rewrite Xmss.slice0_slice0 // /setChainAddress -catA Xmss.slice0_cat; 1: by rewrite /slice drop0 size_take // ha. (* before the tree height *)
by rewrite Xmss.slice0_slice0. (* bytes 0 .. 23 *)
qed.

(* ... and 32 bytes. *)
lemma size_tree (a : adrs) (l j : int) : size a = 32 => size (setTreeIndex (setTreeHeight a l) j) = 32.
proof.
by move=> ha; rewrite Xmss.size_hash // Xmss.size_chain. (* each setter keeps 32 bytes *)
qed.

(* fors_skGen reads only the first 24 bytes of ADRS: the layer and tree
   addresses (setTypeAndClear) and the key pair address. *)
lemma skGen_top24 (sk ps : bytes) (a b : adrs) (i : int) : size a = 32 => size b = 32 => slice a 0 24 = slice b 0 24 =>
  fors_skGen R.p sk ps a i = fors_skGen R.p sk ps b i.
proof.
move=> ha hb h. (* the same first 24 bytes *)
have h16 : slice a 0 16 = slice b 0 16 by rewrite -(Xmss.slice0_slice0 a 16 24) // h Xmss.slice0_slice0. (* so the same first 16 *)
have hk : slice a 20 24 = slice b 20 24. (* and the same key pair address *)
- have e : forall (x : adrs), slice x 20 24 = drop 20 (slice x 0 24) by move=> x; rewrite /slice drop0 /= drop_take. (* bytes 20 .. 23 are in the first 24 *)
  by rewrite !e h. (* of the same bytes *)
rewrite /fors_skGen /= /getKeyPairAddress hk. (* the key pair address *)
by rewrite (Xmss.clear_top a b).              (* and the cleared ADRS *)
qed.

(* The nodes under node i of height z fit 2^20: there are k 2^(a - l)
   nodes of height l in the forest. *)
lemma glob_bound (z i l : int) : 0 <= l <= z => z <= spx_a => 0 <= i < spx_k * 2 ^ (spx_a - z) =>
  2 ^ (z - l) * (i + 1) <= spx_k * 2 ^ (spx_a - l) /\ spx_k * 2 ^ (spx_a - l) <= 2 ^ 20.
proof.
move=> hl hz hi.                                                   (* the bounds *)
have hA := spx_a_bounds.                                           (* 6 <= a <= 14 *)
have hK := spx_k_bounds.                                           (* 14 <= k <= 35 *)
have hq : 0 < 2 ^ (z - l) by apply StdOrder.IntOrder.expr_gt0.     (* a positive factor *)
split.                                                             (* the subtree, and the forest *)
- rewrite (_ : spx_a - l = (z - l) + (spx_a - z)) 1:/# (pow2D (z - l) (spx_a - z)) 1,2:/#. (* split the exponent *)
  rewrite mulrCA; apply StdOrder.IntOrder.ler_pmul2l => /#.        (* i + 1 <= k 2^(a - z) *)
have h14 : 2 ^ (spx_a - l) <= 2 ^ 14 by apply StdOrder.IntOrder.ler_weexpn2l => /#. (* a <= 14 *)
have := StdOrder.IntOrder.ler_pmul spx_k 64 (2 ^ (spx_a - l)) (2 ^ 14) _ _ _ _; 1..3: smt(StdOrder.IntOrder.expr_ge0). (* k 2^(a - l) <= 64 2^14 *)
- done.                                    (* 2^(a - l) <= 2^14 *)
by rewrite (_ : 2 ^ 20 = 64 * 2 ^ 14).     (* = 2^20 *)
qed.

(* The local index of a node of the subtree of node i is in its tree. *)
lemma loc_in (i z l j : int) : 0 <= l <= z => z <= spx_a => 0 <= i =>
  2 ^ (z - l) * i <= j < 2 ^ (z - l) * (i + 1) =>
  0 <= j - off (i %/ 2 ^ (spx_a - z)) l < 2 ^ (spx_a - l).
proof.
move=> hl hz hi hj.                           (* the bounds *)
have [h1 h2] := loc_range i z l j hl hz hi hj. (* the local range *)
have : 0 <= 2 ^ (z - l) * (i %% 2 ^ (spx_a - z)).            (* its start *)
- apply StdOrder.IntOrder.mulr_ge0; 1: smt(StdOrder.IntOrder.expr_ge0). (* a power ... *)
  smt(modz_ge0 StdOrder.IntOrder.expr_gt0).                   (* ... times a remainder *)
move: h1 h2; pose P := 2 ^ (z - l); pose M := i %% 2 ^ (spx_a - z); pose Q := 2 ^ (spx_a - l). (* the powers as atoms *)
smt().                                                        (* linear arithmetic *)
qed.

(* One height down a tree starts at twice the offset. *)
lemma off_down (t l : int) : 1 <= l <= spx_a => off t (l - 1) = 2 * off t l.
proof.
move=> hl; rewrite /off (_ : spx_a - (l - 1) = (spx_a - l) + 1) 1:/#. (* one more *)
by rewrite pow2S 1:/#; ring.                                           (* 2^(k + 1) *)
qed.

(* The forest of the procedure: after height layer, every node of the
   subtree of node i at the heights below layer is in the flat tree, at
   the place of its local index in tree t = i / 2^(a - z). *)
lemma fors_node_body_correct (_sk _ps : bytes) (_i _z _t : int) (_a : adrs) :
  hoare [ M.fors_node :
       to_list skseed = _sk /\ to_list pkseed = _ps /\ to_uint i = _i /\ to_uint z = _z
    /\ adrs_of adrs = _a /\ 0 <= _z <= spx_a /\ 0 <= _i < spx_k * 2 ^ (spx_a - _z)
    /\ _t = _i %/ 2 ^ (spx_a - _z)
    ==>
       to_list res.`1 = fors_node R.p _sk _i _z _ps _a /\ slice (adrs_of res.`2) 0 24 = slice _a 0 24 ].
proof.
proc.                                   (* replace the procedure by its body *)
have hA := spx_a_bounds.                (* 6 <= a <= 14 *)
have hn := Xmss.Wots.Hash.spx_n_bounds. (* 16 <= n <= 32 *)
wp.                                     (* the copies of the result *)
ecall (Xmss.Wots.Hash.copy_nbytes_correct (Array_spx_n.init (fun i_0 => flat_tree.[to_uint node_addr + i_0]))). (* the root is copied *)
wp. (* after the heights *)
while (to_list skseed = _sk /\ to_list pkseed = _ps /\ to_uint i = _i /\ to_uint z = _z
    /\ 0 <= _z <= spx_a /\ 0 <= _i < spx_k * 2 ^ (spx_a - _z) /\ _t = _i %/ 2 ^ (spx_a - _z)
    /\ size _a = 32 /\ slice (adrs_of adrs) 0 24 = slice _a 0 24
    /\ to_uint layer <= _z + 1
    /\ (forall l j, 0 <= l < to_uint layer => 2 ^ (_z - l) * _i <= j < 2 ^ (_z - l) * (_i + 1) =>
          tnode _t flat_tree j l = fors_node R.p _sk j l _ps _a)
    /\ (to_uint layer = _z + 1 => to_uint node_addr = lbl (_i - off _t _z) _z * spx_n)). (* the heights below layer are done *)
- wp. (* after the nodes of height layer *)
  while (to_list skseed = _sk /\ to_list pkseed = _ps /\ to_uint i = _i /\ to_uint z = _z
      /\ 0 <= _z <= spx_a /\ 0 <= _i < spx_k * 2 ^ (spx_a - _z) /\ _t = _i %/ 2 ^ (spx_a - _z)
      /\ size _a = 32 /\ slice (adrs_of adrs) 0 24 = slice _a 0 24
      /\ to_uint layer <= _z
      /\ (forall l j, 0 <= l < to_uint layer => 2 ^ (_z - l) * _i <= j < 2 ^ (_z - l) * (_i + 1) =>
            tnode _t flat_tree j l = fors_node R.p _sk j l _ps _a)
      /\ to_uint rightmost = 2 ^ (_z - to_uint layer) * (_i + 1)
      /\ 2 ^ (_z - to_uint layer) * _i <= to_uint node <= 2 ^ (_z - to_uint layer) * (_i + 1)
      /\ (forall j, 2 ^ (_z - to_uint layer) * _i <= j < to_uint node =>
            tnode _t flat_tree j (to_uint layer) = fors_node R.p _sk j (to_uint layer) _ps _a)
      /\ (to_uint layer = _z => to_uint node = _i + 1 => to_uint node_addr = lbl (_i - off _t _z) _z * spx_n)). (* the nodes of height layer left of node are done *)
  + wp. (* the step to the next node *)
    have hK := spx_k_bounds. (* 14 <= k <= 35 *)
    if. (* a leaf, or a parent *)
    * seq 7 : (to_list skseed = _sk /\ to_list pkseed = _ps /\ to_uint i = _i /\ to_uint z = _z
          /\ 0 <= _z <= spx_a /\ 0 <= _i < spx_k * 2 ^ (spx_a - _z) /\ _t = _i %/ 2 ^ (spx_a - _z) /\ size _a = 32 /\ layer = W32.zero
          /\ to_uint rightmost = 2 ^ _z * (_i + 1) /\ 2 ^ _z * _i <= to_uint node < 2 ^ _z * (_i + 1)
          /\ (forall j0, 2 ^ _z * _i <= j0 < to_uint node => tnode _t flat_tree j0 0 = fors_node R.p _sk j0 0 _ps _a)
          /\ adrs_of adrs = setTreeIndex (setTreeHeight _a 0) (to_uint node)
          /\ to_uint node_addr = (to_uint node - off _t 0) * spx_n
          /\ to_uint avail_nodes = to_uint rightmost - to_uint node
          /\ 2 ^ _z * (_i + 1) <= spx_k * 2 ^ spx_a /\ spx_k * 2 ^ spx_a <= 2 ^ 20). (* the leaf address and its place *)
      - wp. (* node_addr and avail_nodes *)
        ecall (forest_label_correct (to_uint node) (to_uint layer)). (* the label of node *)
        ecall (Xmss.Wots.Adrs.setTreeIndex_correct (adrs_of adrs) (to_uint node)). (* tree index node *)
        ecall (Xmss.Wots.Adrs.setTreeHeight_correct (adrs_of adrs) (to_uint layer)). (* tree height 0 *)
        skip => &hr [#] hsk hps hi hz hz0 hz1 hi0 hi1 ht ha hadr hlay hlow hrt hn0 hn1 hcur hna hult hl0. (* the state before *)
        have hL0 : to_uint layer{hr} = 0 by rewrite hl0. (* the leaves *)
        move: hrt hn0 hn1 hcur; rewrite hL0 /= => hrt hn0 hn1 hcur. (* at height 0 *)
        rewrite W32.ultE in hult. (* node < rightmost *)
        have [hG hG20] := glob_bound _z _i 0 _ _ _; 1..3: smt(). (* the leaves fit 2^20 *)
        split; 1: done. (* the tree height is 0 *)
        move=> _ a1 ha1 a2 ha2; split; 1: smt(). (* the two addresses *)
        move=> _ r. (* the label *)
        have hs1 : size (adrs_of adrs{hr}) = 32 by apply AdrsProps.size_adrs_of. (* 32 bytes *)
        rewrite ha2 ha1 (Xmss.hash_chain_top _ _a) // /=. (* the leaf address of the specification *)
        move=> hlb. (* the label is node mod 2^a *)
        have hm := loc_mod _i _z 0 (to_uint node{hr}) _ _ _ _; 1..4: smt(). (* which is node - off t 0 *)
        have [hl1 hl2] := loc_range _i _z 0 (to_uint node{hr}) _ _ _ _; 1..4: smt(). (* within the tree *)
        rewrite -ht in hm. (* tree t *)
        rewrite -ht in hl1. (* tree t *)
        have hz0' : _z - 0 = _z by ring. (* z - 0 *)
        have ha0' : spx_a - 0 = spx_a by ring. (* a - 0 *)
        move: hl1 hl2 hm hG hG20; rewrite hz0' ha0' => hl1 hl2 hm hG hG20. (* without the - 0 *)
        do 12! (split; 1: smt()). (* the unchanged facts *)
        split. (* node_addr *)
        + have hlb' : to_uint r = lbl (to_uint node{hr} - off _t 0) 0 by rewrite hlb hm. (* the local label *)
          have hloc : 0 <= to_uint node{hr} - off _t 0 < 2 ^ (spx_a - 0). (* the local index is in the tree *)
          * rewrite ha0'; move: hl1 hl2; pose P := 2 ^ _z; pose M := _i %% 2 ^ (spx_a - _z); pose Q := 2 ^ spx_a. (* the powers as atoms *)
            have : 0 <= P * M by apply StdOrder.IntOrder.mulr_ge0; [smt(StdOrder.IntOrder.expr_ge0) | smt(modz_ge0 StdOrder.IntOrder.expr_gt0)]. (* the subtree start *)
            smt(). (* linear arithmetic *)
          rewrite (lbl_addr _ (to_uint node{hr} - off _t 0) 0) //. (* the label times n does not wrap *)
          smt(). (* height 0 *)
        have e20 : 2 ^ 20 = 1048576 by done. (* 2^20 *)
        split; 1: by rewrite W32.to_uintB 1:W32.uleE /#. (* rightmost - node does not wrap *)
        by split => //; rewrite -e20. (* the bounds *)
      if. (* four leaves, or one *)
      - wp. (* the writes *)
        ecall (fors_leaves_x4_correct _sk _ps adrs (to_uint node)). (* four leaves (fors_leaves_x4_correct) *)
        wp; skip => &hr [#] hsk hps hi hz hz0 hz1 hi0 hi1 ht ha hl0 hrt hn0 hn1 hcur hadn hna hav hG hG20 h4. (* the state before *)
        rewrite W32.uleE /= hav in h4. (* node + 4 <= rightmost *)
        have e20 : 2 ^ 20 = 1048576 by done. (* 2^20 *)
        split. (* the precondition *)
        + split; 1: smt(W32.to_uint_cmp). (* SK.seed *)
          do 3! (split; 1: done). (* PK.seed, ADRS, node *)
          split; 1: smt(W32.to_uint_cmp). (* node >= 0 *)
          have h32 : 1048576 < W32.modulus by done. (* 2^20 < 2^32 *)
          move: hG hG20 h32 h4; rewrite e20 hrt; pose P := 2 ^ _z * (_i + 1); pose R := spx_k * 2 ^ spx_a; smt(). (* node + 4 < 2^32 *)
        move=> _ lv hlanes /=. (* the four leaves *)
        have hL0 : to_uint layer{hr} = 0 by rewrite hl0. (* height 0 *)
        have hs : size (adrs_of adrs{hr}) = 32 by apply AdrsProps.size_adrs_of. (* 32 bytes *)
        have htop : slice (adrs_of adrs{hr}) 0 24 = slice _a 0 24 by rewrite hadn top24_tree. (* the first 24 bytes are kept *)
        have hb : to_uint node{hr} + 4 <= 1048576. (* the leaves fit 2^20 *)
        + move: hG hG20 h4; rewrite e20 hrt; pose P := 2 ^ _z * (_i + 1); pose R := spx_k * 2 ^ spx_a; smt(). (* node + 4 <= rightmost *)
        have hN4 : to_uint (node{hr} + W32.of_int 4) = to_uint node{hr} + 4. (* node + 4 ... *)
        + by rewrite W32.to_uintD_small W32.of_uintK /=; smt(W32.to_uint_cmp). (* ... does not wrap *)
        rewrite hL0 hN4 /=. (* height 0, node + 4 *)
        do 8! (split; 1: smt()). (* the unchanged facts *)
        split; 1: exact htop. (* the first 24 bytes *)
        do 4! (split; 1: smt()). (* the bounds *)
        split; 2: by move=> h0; move: hn0 h4; rewrite hrt -h0 expr0 /#. (* z = 0 has one leaf, not four *)
        move=> j0 hj0. (* a leaf left of node + 4 *)
        have [hl1 hl2] := loc_range _i _z 0 j0 _ _ _ _; 1..4: smt(). (* its local index *)
        rewrite -ht in hl1. (* in tree t *)
        have hloc : 0 <= j0 - off _t 0 < 2 ^ (spx_a - 0). (* is in the tree *)
        + move: hl1 hl2; pose P := 2 ^ (_z - 0); pose M := _i %% 2 ^ (spx_a - _z); pose Q := 2 ^ (spx_a - 0). (* the powers as atoms *)
          have : 0 <= P * M by apply StdOrder.IntOrder.mulr_ge0; [smt(StdOrder.IntOrder.expr_ge0) | smt(modz_ge0 StdOrder.IntOrder.expr_gt0)]. (* the subtree start *)
          smt(). (* linear arithmetic *)
        case: (j0 < to_uint node{hr}) => hjl. (* an old leaf, or a new one *)
        + rewrite /tnode (lnode_keep flat_tree{hr} _ (to_uint node_addr{hr}) (to_uint node_addr{hr} + sk_bytes)). (* an old leaf keeps its bytes *)
          * by move=> k hk /=; rewrite ifF /#. (* outside the write *)
          * smt(). (* height 0 *)
          * exact hloc. (* in the tree *)
          * rewrite lbl0 hna; left; apply StdOrder.IntOrder.ler_pmul2r => /#. (* left of the write *)
          by rewrite -/(tnode _t flat_tree{hr} j0 0); apply hcur => /#. (* the invariant *)
        rewrite /tnode (lnode_in _ (fun k => lv.[(j0 - to_uint node{hr}) * spx_n + k])). (* a new leaf is lane j0 - node *)
        + smt(). (* height 0 *)
        + exact hloc. (* in the tree *)
        + move=> k hk /=. (* byte k *)
          have h1 : (to_uint node{hr} - off _t 0) * spx_n <= (j0 - off _t 0) * spx_n by apply StdOrder.IntOrder.ler_pmul2r => /#. (* after the start ... *)
          have h2 : (j0 - off _t 0 + 1) * spx_n <= (to_uint node{hr} - off _t 0 + 4) * spx_n by apply StdOrder.IntOrder.ler_pmul2r => /#. (* ... and before the end *)
          rewrite lbl0 hna /sk_bytes ifT 1:/#. (* inside the write *)
          congr; ring. (* the offset *)
        have := hlanes (j0 - to_uint node{hr}) _; 1: smt(). (* the lane *)
        rewrite /Xmss.Wots.Hash.lane => ->. (* is F of the secret value ... *)
        rewrite fors_node0 hadn Xmss.tree_again // (skGen_top24 _ _ (setTreeIndex (setTreeHeight _a 0) (to_uint node{hr})) _a) ?size_tree ?top24_tree //. (* ... of leaf j0 *)
        by congr; congr; ring. (* the index *)
      wp. (* the second write *)
      ecall (Xmss.Wots.Hash.F_correct _ps (adrs_of adrs) (to_list (Array_spx_n.init (fun i_0 => flat_tree.[to_uint node_addr + i_0])))). (* F (F_correct) *)
      wp. (* the first write *)
      ecall (fors_skGen_correct _sk _ps (adrs_of adrs) (to_uint node)). (* the secret value (fors_skGen_correct) *)
      skip => &hr [#] hsk hps hi hz hz0 hz1 hi0 hi1 ht ha hl0 hrt hn0 hn1 hcur hadn hna hav hG hG20 h4. (* the state before *)
      split; 1: done. (* the arguments of skGen *)
      move=> _ sk hskv /=. (* the secret value *)
      have hL0 : to_uint layer{hr} = 0 by rewrite hl0. (* height 0 *)
      have hs : size (adrs_of adrs{hr}) = 32 by apply AdrsProps.size_adrs_of. (* 32 bytes *)
      have htop : slice (adrs_of adrs{hr}) 0 24 = slice _a 0 24 by rewrite hadn top24_tree. (* the first 24 bytes are kept *)
      have [hl1 hl2] := loc_range _i _z 0 (to_uint node{hr}) _ _ _ _; 1..4: smt(). (* the local index of node *)
      rewrite -ht in hl1. (* in tree t *)
      have hloc : 0 <= to_uint node{hr} - off _t 0 < 2 ^ (spx_a - 0). (* is in the tree *)
      - move: hl1 hl2; pose P := 2 ^ (_z - 0); pose M := _i %% 2 ^ (spx_a - _z); pose Q := 2 ^ (spx_a - 0). (* the powers as atoms *)
        have : 0 <= P * M by apply StdOrder.IntOrder.mulr_ge0; [smt(StdOrder.IntOrder.expr_ge0) | smt(modz_ge0 StdOrder.IntOrder.expr_gt0)]. (* the subtree start *)
        smt(). (* linear arithmetic *)
      have [hb0 hb1] := lbl_bound (to_uint node{hr} - off _t 0) 0 _ hloc; 1: smt(). (* the node fits the flat tree *)
      rewrite lbl0 in hb0. (* the local index *)
      rewrite lbl0 in hb1. (* the local index *)
      have hrb : forall (x : W8.t Array_spx_n.t) (ft : W8.t Array_fors_tree_bytes.t),
        to_list (Array_spx_n.init (fun i_0 => (Array_fors_tree_bytes.init (fun i_1 => if to_uint node_addr{hr} <= i_1 < to_uint node_addr{hr} + spx_n then x.[i_1 - to_uint node_addr{hr}] else ft.[i_1])).[to_uint node_addr{hr} + i_0])) = to_list x. (* a written node reads back *)
      - move=> x ft; rewrite /Array_spx_n.to_list; apply eq_in_mkseq => k hk /=. (* bytewise *)
        rewrite Array_spx_n.initiE 1:// /= Array_fors_tree_bytes.initiE /=. (* the reads *)
        + rewrite hna; move: hb0 hb1; pose N := to_uint node{hr} - off _t 0; move=> hb0 hb1. (* the local index as an atom *)
          have : 0 <= N * spx_n by apply StdOrder.IntOrder.mulr_ge0 => /#. (* the start *)
          move: hb1; rewrite mulrDl /=; smt(). (* in bounds *)
        by rewrite ifT 1:/#; congr; ring. (* inside the write *)
      split; 1: done. (* the arguments of F *)
      move=> _ r hF. (* the leaf *)
      rewrite hrb hskv in hF. (* is F of the secret value *)
      have hN1 : to_uint (node{hr} + W32.one) = to_uint node{hr} + 1. (* node + 1 ... *)
      - have e20 : 2 ^ 20 = 1048576 by done. (* 2^20 *)
        have h32 : 1048576 < W32.modulus by done. (* 2^20 < 2^32 *)
        rewrite W32.to_uintD_small /=; move: hn1 hG hG20 h32; rewrite e20; pose P := 2 ^ _z * (_i + 1); pose R := spx_k * 2 ^ spx_a; smt(W32.to_uint_cmp). (* ... does not wrap *)
      rewrite hL0 hN1 /=. (* height 0, node + 1 *)
      do 8! (split; 1: smt()). (* the unchanged facts *)
      split; 1: exact htop. (* the first 24 bytes *)
      do 4! (split; 1: smt()). (* the bounds *)
      split; 2: by move=> h0 h1; rewrite hna -h0 lbl0 /#. (* z = 0: the root address *)
      move=> j0 hj0. (* a leaf left of node + 1 *)
      have [hl1' hl2'] := loc_range _i _z 0 j0 _ _ _ _; 1..4: smt(). (* its local index *)
      rewrite -ht in hl1'. (* in tree t *)
      have hlocj : 0 <= j0 - off _t 0 < 2 ^ (spx_a - 0). (* is in the tree *)
      - move: hl1' hl2'; pose P := 2 ^ (_z - 0); pose M := _i %% 2 ^ (spx_a - _z); pose Q := 2 ^ (spx_a - 0). (* the powers as atoms *)
        have : 0 <= P * M by apply StdOrder.IntOrder.mulr_ge0; [smt(StdOrder.IntOrder.expr_ge0) | smt(modz_ge0 StdOrder.IntOrder.expr_gt0)]. (* the subtree start *)
        smt(). (* linear arithmetic *)
      case: (j0 < to_uint node{hr}) => hjl. (* an old leaf, or the new one *)
      - have hout : (lbl (j0 - off _t 0) 0 + 1) * spx_n <= to_uint node_addr{hr} \/ to_uint node_addr{hr} + spx_n <= lbl (j0 - off _t 0) 0 * spx_n. (* the old leaf is left of the writes *)
        + rewrite lbl0 hna; left; apply StdOrder.IntOrder.ler_pmul2r => /#. (* by its index *)
        pose ft1 := Array_fors_tree_bytes.init (fun i_0 => if to_uint node_addr{hr} <= i_0 < to_uint node_addr{hr} + spx_n then sk.[i_0 - to_uint node_addr{hr}] else flat_tree{hr}.[i_0]). (* the tree after the first write *)
        rewrite /tnode (lnode_keep ft1 _ (to_uint node_addr{hr}) (to_uint node_addr{hr} + spx_n)) //. (* the second write keeps it *)
        + by move=> k hk /=; rewrite ifF /#. (* outside the write *)
        + smt(). (* height 0 *)
        rewrite /ft1 (lnode_keep flat_tree{hr} _ (to_uint node_addr{hr}) (to_uint node_addr{hr} + spx_n)) //. (* the first write keeps it *)
        + by move=> k hk /=; rewrite ifF /#. (* outside the write *)
        + smt(). (* height 0 *)
        by rewrite -/(tnode _t flat_tree{hr} j0 0); apply hcur => /#. (* the invariant *)
      have -> : j0 = to_uint node{hr} by smt(). (* the new leaf *)
      rewrite /tnode (lnode_in _ (fun k => r.[k])) //. (* is the F output *)
      - smt(). (* height 0 *)
      - by move=> k hk /=; rewrite lbl0 hna ifT 1:/#; congr; ring. (* inside the second write *)
      rewrite -/(Array_spx_n.to_list r) hF. (* F of the secret value *)
      by rewrite fors_node0 hadn (skGen_top24 _ _ (setTreeIndex (setTreeHeight _a 0) (to_uint node{hr})) _a) ?size_tree ?top24_tree. (* is leaf node *)
    * seq 14 : (to_list skseed = _sk /\ to_list pkseed = _ps /\ to_uint i = _i /\ to_uint z = _z
          /\ 0 <= _z <= spx_a /\ 0 <= _i < spx_k * 2 ^ (spx_a - _z) /\ _t = _i %/ 2 ^ (spx_a - _z) /\ size _a = 32
          /\ 1 <= to_uint layer <= _z
          /\ (forall l j0, 0 <= l < to_uint layer => 2 ^ (_z - l) * _i <= j0 < 2 ^ (_z - l) * (_i + 1) =>
                tnode _t flat_tree j0 l = fors_node R.p _sk j0 l _ps _a)
          /\ to_uint rightmost = 2 ^ (_z - to_uint layer) * (_i + 1)
          /\ 2 ^ (_z - to_uint layer) * _i <= to_uint node < 2 ^ (_z - to_uint layer) * (_i + 1)
          /\ (forall j0, 2 ^ (_z - to_uint layer) * _i <= j0 < to_uint node =>
                tnode _t flat_tree j0 (to_uint layer) = fors_node R.p _sk j0 (to_uint layer) _ps _a)
          /\ adrs_of adrs = setTreeIndex (setTreeHeight _a (to_uint layer)) (to_uint node)
          /\ to_uint lnode = lbl (2 * (to_uint node - off _t (to_uint layer))) (to_uint layer - 1) * spx_n
          /\ to_uint node_addr = lbl (to_uint node - off _t (to_uint layer)) (to_uint layer) * spx_n
          /\ to_uint avail_nodes = to_uint rightmost - to_uint node
          /\ 2 ^ (_z - to_uint layer) * (_i + 1) <= spx_k * 2 ^ (spx_a - to_uint layer) /\ spx_k * 2 ^ (spx_a - to_uint layer) <= 2 ^ 20). (* the node address, and the places of the node and its left child *)
      - wp. (* avail_nodes and the products *)
        ecall (forest_label_correct (to_uint node) (to_uint layer)). (* the label of node *)
        ecall (Xmss.Wots.Adrs.setTreeIndex_correct (adrs_of adrs) (to_uint node)). (* tree index node *)
        ecall (Xmss.Wots.Adrs.setTreeHeight_correct (adrs_of adrs) (to_uint layer)). (* tree height layer *)
        wp. (* lnode *)
        ecall (forest_label_correct (to_uint lnode_i) (to_uint lnode_z)). (* the label of the left child *)
        wp; skip => &hr [#] hsk hps hi hz hz0 hz1 hi0 hi1 ht ha hadr hlay hlow hrt hn0 hn1 hcur hna hult hl0 /=. (* the state before *)
        have hL1 : 1 <= to_uint layer{hr}. (* layer is not 0 *)
        + case: (to_uint layer{hr} = 0) => h; 2: smt(W32.to_uint_cmp). (* 0 would be ... *)
          have : layer{hr} = W32.zero by rewrite -(W32.to_uintK layer{hr}) h. (* ... the zero word *)
          by rewrite hl0. (* which it is not *)
        rewrite W32.ultE hrt in hult. (* node < rightmost *)
        have [hG hG20] := glob_bound _z _i (to_uint layer{hr}) _ _ _; 1..3: smt(). (* the nodes fit 2^20 *)
        have e20 : 2 ^ 20 = 1048576 by done. (* 2^20 *)
        have h32 : 2 * 1048576 < W32.modulus by done. (* 2^21 < 2^32 *)
        have hlz : to_uint (layer{hr} - W32.one) = to_uint layer{hr} - 1 by rewrite W32.to_uintB 1:W32.uleE /#. (* layer - 1 does not wrap *)
        have h2n : to_uint (node{hr} * W32.of_int 2) = 2 * to_uint node{hr}. (* nor 2 * node *)
        + rewrite W32.to_uintM_small /=; 2: ring. (* the product *)
          move: hult hG hG20 h32; rewrite e20; pose P := 2 ^ (_z - to_uint layer{hr}) * (_i + 1); pose R := spx_k * 2 ^ (spx_a - to_uint layer{hr}); smt(W32.to_uint_cmp). (* is below 2^21 *)
        have hx : 2 ^ (_z - (to_uint layer{hr} - 1)) = 2 * 2 ^ (_z - to_uint layer{hr}). (* one height down there are twice the nodes *)
        + by rewrite (_ : _z - (to_uint layer{hr} - 1) = (_z - to_uint layer{hr}) + 1) 1:/# pow2S /#. (* 2^(k + 1) *)
        have hc0 : 2 ^ (_z - (to_uint layer{hr} - 1)) * _i <= 2 * to_uint node{hr} < 2 ^ (_z - (to_uint layer{hr} - 1)) * (_i + 1). (* the left child is in the subtree *)
        + rewrite hx -!mulrA; smt(). (* twice the range *)
        have hm := loc_mod _i _z (to_uint layer{hr}) (to_uint node{hr}) _ _ _ _; 1..4: smt(). (* the local index of node *)
        have hmc := loc_mod _i _z (to_uint layer{hr} - 1) (2 * to_uint node{hr}) _ _ _ hc0; 1..3: smt(). (* and of its left child *)
        have hloc := loc_in _i _z (to_uint layer{hr}) (to_uint node{hr}) _ _ _ _; 1..4: smt(). (* node is in its tree *)
        have hlocc := loc_in _i _z (to_uint layer{hr} - 1) (2 * to_uint node{hr}) _ _ _ hc0; 1..3: smt(). (* and so is its left child *)
        move: hm hmc hloc hlocc; rewrite -ht off_down 1:/# => hm hmc hloc hlocc. (* in tree t *)
        have hcl : 2 * to_uint node{hr} - 2 * off _t (to_uint layer{hr}) = 2 * (to_uint node{hr} - off _t (to_uint layer{hr})) by ring. (* the child's local index *)
        move: hmc hlocc; rewrite hcl => hmc hlocc. (* is twice node's *)
        rewrite hlz h2n. (* the child label arguments *)
        split; 1: smt(). (* the child height *)
        move=> _ r1 hr1 a1 ha1 a2 ha2. (* its label, and the two addresses *)
        split; 1: smt(). (* the height *)
        move=> _ r3 hr3. (* the label of node *)
        have hs1 : size (adrs_of adrs{hr}) = 32 by apply AdrsProps.size_adrs_of. (* 32 bytes *)
        rewrite ha2 ha1 (Xmss.hash_chain_top _ _a) //. (* the node address of the specification *)
        do 9! (split; 1: smt()). (* the unchanged facts *)
        split; 1: exact hlow. (* the lower heights *)
        split; 1: exact hrt. (* rightmost *)
        split; 1: smt(). (* node in range *)
        split; 1: exact hcur. (* the nodes left of node *)
        split; 1: done. (* the address *)
        split. (* lnode *)
        + rewrite (lbl_addr _ (2 * (to_uint node{hr} - off _t (to_uint layer{hr}))) (to_uint layer{hr} - 1)) //; 1: smt(). (* does not wrap *)
          by rewrite hr1 hmc. (* the local label *)
        split. (* node_addr *)
        + rewrite (lbl_addr _ (to_uint node{hr} - off _t (to_uint layer{hr})) (to_uint layer{hr})) //; 1: smt(). (* does not wrap *)
          by rewrite hr3 hm. (* the local label *)
        split; 1: by rewrite W32.to_uintB 1:W32.uleE /#. (* rightmost - node does not wrap *)
        by rewrite -e20. (* the bounds *)
      have tl : forall (ft : W8.t Array_fors_tree_bytes.t) (a j l : int), a = lbl j l * spx_n => to_list (Array_spx_n.init (fun k => ft.[a + k])) = lnode ft j l. (* reading a node out of the flat tree *)
      - move=> ft a j l ->. (* the node's offset *)
        rewrite /lnode /Array_spx_n.to_list; apply eq_in_mkseq => k hk /=. (* per byte *)
        by rewrite Array_spx_n.initiE. (* the same byte *)
      if. (* four parents at once, or one *)
      - seq 2 : ((forall k, 0 <= k < 4 => w67.[2 * k] = layer /\ w67.[2 * k + 1] = node + W32.of_int k) /\ #pre). (* the lane addresses *)
        + while ((0 <= j <= 4 /\ forall k, 0 <= k < j => w67.[2 * k] = layer /\ w67.[2 * k + 1] = node + W32.of_int k) /\ #pre). (* lanes below j are set *)
          * wp; skip => &hr [[[hj hw] hp] hlt] /=; split; 2: done. (* one lane *)
            split; 1: smt(). (* the counter *)
            move=> k hk; rewrite !Array8.get_setE 1..4:/#. (* lane k *)
            case: (k = j{hr}) => [-> /= | hkj]; 1: smt(). (* the new lane *)
            have [h1 h2] : 2 * k <> 2 * j{hr} + 1 /\ 2 * k <> 2 * j{hr} by smt(). (* an older lane ... *)
            have [h3 h4] : 2 * k + 1 <> 2 * j{hr} + 1 /\ 2 * k + 1 <> 2 * j{hr} by smt(). (* ... is not overwritten *)
            by rewrite h1 h2 h3 h4 /=; apply hw => /#. (* the invariant *)
          wp; skip => &hr hp /=; split. (* no lane is set yet *)
          * split; 1: smt(). (* the counter *)
            have e20 : 2 ^ 20 = 1048576 by done. (* 2^20 *)
            by rewrite -e20. (* the invariant *)
          move=> j0 w0 hj [[hj0 hw] hp']; split; 2: done. (* after the loop *)
          by move=> k hk; apply hw => /#. (* all four lanes *)
        seq 3 : ((forall l, 0 <= l < 4 => Xmss.Wots.Hash.lane parents l = fors_node R.p _sk (to_uint node + l) (to_uint layer) _ps _a) /\ #pre). (* the four parents *)
        + wp. (* the write-back of the children *)
          ecall (Xmss.thash_x4_2n_correct _ps adrs w67 children). (* the four hashes (thash_x4_2n_correct) *)
          wp; skip => &hr [hw [#] hsk hps hi hz hz0 hz1 hi0 hi1 ht ha hL0 hL1 hlow hrt hn0 hn1 hcur hadn hln hna hav hG hG20 h4] /=. (* the state before *)
          split; 1: done. (* the precondition *)
          move=> _ par hpar. (* the parents *)
          have hid : Array_fors_tree_bytes.init (fun i_0 => if to_uint lnode{hr} <= i_0 < to_uint lnode{hr} + lanes2_bytes then (Array_lanes2_bytes.init (fun i_1 => flat_tree{hr}.[to_uint lnode{hr} + i_1])).[i_0 - to_uint lnode{hr}] else flat_tree{hr}.[i_0]) = flat_tree{hr}. (* the children are written back unchanged *)
          * apply Array_fors_tree_bytes.tP => k hk; rewrite Array_fors_tree_bytes.initiE //=. (* per byte *)
            case: (to_uint lnode{hr} <= k < to_uint lnode{hr} + lanes2_bytes) => h //. (* a child byte *)
            by rewrite Array_lanes2_bytes.initiE /#. (* is copied back *)
          rewrite hid /=. (* the same tree *)
          split; 2: by do! split => //. (* the rest is unchanged *)
          rewrite W32.uleE /= hav in h4. (* node + 4 <= rightmost *)
          have e20 : 2 ^ 20 = 1048576 by done. (* 2^20 *)
          have hb : to_uint node{hr} + 4 <= 1048576. (* the parents fit 2^20 *)
          * move: hG hG20 h4; rewrite e20 hrt; pose P := 2 ^ (_z - to_uint layer{hr}) * (_i + 1); pose R := spx_k * 2 ^ (spx_a - to_uint layer{hr}); smt(). (* node + 4 <= rightmost *)
          have hx : 2 ^ (_z - (to_uint layer{hr} - 1)) = 2 * 2 ^ (_z - to_uint layer{hr}). (* one height down there are twice the nodes *)
          * by rewrite (_ : _z - (to_uint layer{hr} - 1) = (_z - to_uint layer{hr}) + 1) 1:/# pow2S /#. (* 2^(k + 1) *)
          move=> l hl. (* lane l *)
          have hN : to_uint (node{hr} + W32.of_int l) = to_uint node{hr} + l by rewrite W32.to_uintD_small W32.of_uintK modz_small /#. (* node + l does not wrap *)
          rewrite hpar // /Xmss.Wots.Hash.lane_adrs. (* the hash of lane l *)
          have [-> ->] := hw l hl. (* its height and index *)
          rewrite AdrsProps.adrs_of_chain_hash hadn Xmss.tree_again // hN. (* the address of node + l *)
          rewrite fors_nodeS 1:/#; congr. (* the spec recursion *)
          rewrite -(hlow (to_uint layer{hr} - 1) (2 * (to_uint node{hr} + l))) 1:/#; 1: by rewrite hx -!mulrA; smt(). (* the left child *)
          rewrite -(hlow (to_uint layer{hr} - 1) (2 * (to_uint node{hr} + l) + 1)) 1:/#; 1: by rewrite hx -!mulrA; smt(). (* the right child *)
          rewrite /Xmss.lane2 /tnode /lnode off_down 1:/#. (* as byte sequences *)
          have -> : 2 * spx_n = spx_n + spx_n by ring. (* two nodes *)
          rewrite mkseq_add 1,2:/#. (* one after the other *)
          have hl4 : l = 0 \/ l = 1 \/ l = 2 \/ l = 3 by smt(). (* the lane *)
          congr; apply eq_in_mkseq => k hk /=. (* per byte *)
          * rewrite Array_lanes2_bytes.initiE; 1: by rewrite /lanes2_bytes; smt(). (* a left child byte *)
            by rewrite /= hln /lbl; congr; ring. (* its offset *)
          rewrite Array_lanes2_bytes.initiE; 1: by rewrite /lanes2_bytes; smt(). (* a right child byte *)
          by rewrite /= hln /lbl; congr; ring. (* its offset *)
        exists* flat_tree; elim* => ft0. (* the tree before the copies *)
        wp. (* node + 3 *)
        while ((0 <= j <= 4 /\ flat_tree = Array_fors_tree_bytes.init (fun k => if to_uint node_addr <= k < to_uint node_addr + j * spx_n then parents.[k - to_uint node_addr] else ft0.[k])) /\ (forall l, 0 <= l < 4 => Xmss.Wots.Hash.lane parents l = fors_node R.p _sk (to_uint node + l) (to_uint layer) _ps _a) /\ to_list skseed = _sk /\ to_list pkseed = _ps /\ to_uint i = _i /\ to_uint z = _z /\ 0 <= _z <= spx_a /\ 0 <= _i < spx_k * 2 ^ (spx_a - _z) /\ _t = _i %/ 2 ^ (spx_a - _z) /\ size _a = 32 /\ 1 <= to_uint layer <= _z /\ (forall l j0, 0 <= l < to_uint layer => 2 ^ (_z - l) * _i <= j0 < 2 ^ (_z - l) * (_i + 1) => tnode _t ft0 j0 l = fors_node R.p _sk j0 l _ps _a) /\ to_uint rightmost = 2 ^ (_z - to_uint layer) * (_i + 1) /\ 2 ^ (_z - to_uint layer) * _i <= to_uint node /\ to_uint node + 4 <= to_uint rightmost /\ (forall j0, 2 ^ (_z - to_uint layer) * _i <= j0 < to_uint node => tnode _t ft0 j0 (to_uint layer) = fors_node R.p _sk j0 (to_uint layer) _ps _a) /\ adrs_of adrs = setTreeIndex (setTreeHeight _a (to_uint layer)) (to_uint node) /\ to_uint node_addr = lbl (to_uint node - off _t (to_uint layer)) (to_uint layer) * spx_n /\ 2 ^ (_z - to_uint layer) * (_i + 1) <= spx_k * 2 ^ (spx_a - to_uint layer) /\ spx_k * 2 ^ (spx_a - to_uint layer) <= 2 ^ 20). (* the first j parents are copied *)
        + wp. (* the write *)
          ecall (Xmss.Wots.Hash.copy_nbytes_correct (Array_spx_n.init (fun i0 => parents.[j * spx_n + i0]))). (* the copy of parent j *)
          wp; skip => &hr [] [] [hj hft] [#] hpar hsk hps hi hz hz0 hz1 hi0 hi1 ht ha hL0 hL1 hlow hrt hn0 hn4 hcur hadn hna hG hG20 hj4 /=. (* one parent *)
          move=> r ->. (* the copy *)
          split; 2: by do! split => //. (* the rest is unchanged *)
          split; 1: smt(). (* the counter *)
          have hj3 : j{hr} = 0 \/ j{hr} = 1 \/ j{hr} = 2 \/ j{hr} = 3 by smt(). (* the lane *)
          have hjn : 0 <= j{hr} * spx_n <= 3 * spx_n by smt(). (* its offset *)
          have hloc3 := loc_in _i _z (to_uint layer{hr}) (to_uint node{hr} + 3) _ _ _ _; 1..4: smt(). (* the last parent is in the tree *)
          rewrite -ht in hloc3. (* tree t *)
          have hsm := lbl_small (to_uint node{hr} + 3 - off _t (to_uint layer{hr})) (to_uint layer{hr}) _ hloc3; 1: smt(). (* and fits 2^20 *)
          have hl3 : lbl (to_uint node{hr} + 3 - off _t (to_uint layer{hr})) (to_uint layer{hr}) = lbl (to_uint node{hr} - off _t (to_uint layer{hr})) (to_uint layer{hr}) + 3 by rewrite /lbl; ring. (* three nodes on *)
          have e20 : 2 ^ 20 = 1048576 by done. (* 2^20 *)
          have haj : to_uint (node_addr{hr} + W64.of_int (j{hr} * spx_n)) = to_uint node_addr{hr} + j{hr} * spx_n. (* the address of parent j *)
          * have hb : to_uint node_addr{hr} + 5 * spx_n <= 1048576. (* the parents are small *)
            - by move: hsm; rewrite hl3 e20 hna; smt(). (* lbl_small *)
            have hn64 : to_uint (W64.of_int (j{hr} * spx_n)) = j{hr} * spx_n by rewrite W64.of_uintK modz_small /#. (* j n as a word *)
            by rewrite W64.to_uintD_small hn64 //; smt(W64.to_uint_cmp). (* no wrap *)
          rewrite haj hft; apply Array_fors_tree_bytes.tP => k hk. (* per byte *)
          rewrite !Array_fors_tree_bytes.initiE //=. (* the two trees *)
          rewrite Array_fors_tree_bytes.initiE //=. (* the tree before *)
          case: (to_uint node_addr{hr} + j{hr} * spx_n <= k < to_uint node_addr{hr} + j{hr} * spx_n + spx_n) => hin. (* in parent j or not *)
          * rewrite Array_spx_n.initiE 1:/# /= ifT 1:/#. (* a byte of parent j *)
            by congr; ring. (* its offset *)
          by congr; smt(). (* the other bytes *)
        wp; skip => &hr [#] <- hpar hw hsk hps hi hz hz0 hz1 hi0 hi1 ht ha hL0 hL1 hlow hrt hn0 hn1 hcur hadn hln hna hav hG hG20 h4 /=. (* the state before *)
        rewrite W32.uleE /= hav in h4. (* node + 4 <= rightmost *)
        have e20 : 2 ^ 20 = 1048576 by done. (* 2^20 *)
        split. (* the invariant at entry, and the exit *)
        - split; 2: by rewrite -e20; smt(). (* nothing is copied yet *)
          by apply Array_fors_tree_bytes.tP => k hk; rewrite Array_fors_tree_bytes.initiE //= /#. (* the same tree *)
        move=> ft j0 hj [[hj0 ->]] _ /=. (* after the copies *)
        have -> : j0 = 4 by smt(). (* all four *)
        have hb : to_uint node{hr} + 4 <= 1048576. (* the parents fit 2^20 *)
        - move: hG hG20 h4; rewrite e20 hrt; pose P := 2 ^ (_z - to_uint layer{hr}) * (_i + 1); pose R := spx_k * 2 ^ (spx_a - to_uint layer{hr}); smt(). (* node + 4 <= rightmost *)
        have hN4 : to_uint (node{hr} + W32.of_int 4) = to_uint node{hr} + 4. (* node + 4 ... *)
        - by rewrite W32.to_uintD_small W32.of_uintK /=; smt(W32.to_uint_cmp). (* ... does not wrap *)
        have hlocn := loc_in _i _z (to_uint layer{hr}) (to_uint node{hr}) _ _ _ _; 1..4: smt(). (* node is in its tree *)
        rewrite -ht in hlocn. (* tree t *)
        rewrite hN4. (* node + 4 *)
        do 8! (split; 1: smt()). (* the unchanged facts *)
        split; 1: by rewrite hadn top24_tree. (* the first 24 bytes *)
        split; 1: smt(). (* layer <= z *)
        split. (* the lower heights *)
        - move=> l j1 hl hj1. (* a node below *)
          have hloc1 := loc_in _i _z l j1 _ _ _ hj1; 1..3: smt(). (* in its tree *)
          rewrite -ht in hloc1. (* tree t *)
          have hlt := lbl_lt (j1 - off _t l) l (to_uint node{hr} - off _t (to_uint layer{hr})) (to_uint layer{hr}) _ hloc1 _; 1,2: smt(). (* it is stored before node *)
          rewrite /tnode (lnode_keep ft0 _ (to_uint node_addr{hr}) (to_uint node_addr{hr} + 4 * spx_n)). (* untouched *)
          + by move=> k hk /=; rewrite ifF /#. (* outside the writes *)
          + smt(). (* the height *)
          + exact hloc1. (* the index *)
          + left; rewrite hna; apply StdOrder.IntOrder.ler_pmul2r; smt(). (* before node_addr *)
          by rewrite -/(tnode _t ft0 j1 l); apply hlow. (* the invariant *)
        split; 1: done. (* rightmost *)
        split; 1: smt(). (* node + 4 in range *)
        split; 2: by move=> hLz; move: hn0 h4; rewrite hrt hLz (_ : _z - _z = 0) 1:/# expr0 /#. (* the top height has one node, not four *)
        move=> j1 hj1. (* a node left of node + 4 *)
        have hloc1 := loc_in _i _z (to_uint layer{hr}) j1 _ _ _ _; 1..4: smt(). (* in its tree *)
        rewrite -ht in hloc1. (* tree t *)
        case: (j1 < to_uint node{hr}) => hjn. (* an older node, or a new one *)
        - have hm := lbl_mono (j1 - off _t (to_uint layer{hr})) (to_uint node{hr} - off _t (to_uint layer{hr})) (to_uint layer{hr}) _; 1: smt(). (* stored before node *)
          rewrite /tnode (lnode_keep ft0 _ (to_uint node_addr{hr}) (to_uint node_addr{hr} + 4 * spx_n)). (* untouched *)
          + by move=> k hk /=; rewrite ifF /#. (* outside the writes *)
          + smt(). (* the height *)
          + exact hloc1. (* the index *)
          + left; rewrite hna; apply StdOrder.IntOrder.ler_pmul2r; smt(). (* before node_addr *)
          by rewrite -/(tnode _t ft0 j1 (to_uint layer{hr})); apply hcur => /#. (* the invariant *)
        have hl4 : 0 <= j1 - to_uint node{hr} < 4 by smt(). (* its lane *)
        have hlj : lbl (j1 - off _t (to_uint layer{hr})) (to_uint layer{hr}) = lbl (to_uint node{hr} - off _t (to_uint layer{hr})) (to_uint layer{hr}) + (j1 - to_uint node{hr}) by rewrite /lbl; ring. (* its label *)
        rewrite /tnode (lnode_in _ (fun k => parents{hr}.[(j1 - to_uint node{hr}) * spx_n + k])). (* a new node is a lane of parents *)
        - smt(). (* the height *)
        - exact hloc1. (* the index *)
        - move=> k hk /=. (* byte k *)
          have h1 : 0 <= (j1 - to_uint node{hr}) * spx_n by apply StdOrder.IntOrder.mulr_ge0 => /#. (* after the start ... *)
          have h2 : (j1 - to_uint node{hr}) * spx_n + spx_n <= 4 * spx_n by smt(). (* ... and before the end *)
          rewrite hlj hna ifT; 1: smt(). (* inside the writes *)
          by congr; ring. (* the offset *)
        have := hpar (j1 - to_uint node{hr}) hl4. (* the lane *)
        by rewrite /Xmss.Wots.Hash.lane => ->; congr; ring. (* is the spec node *)
      wp. (* the write-back of the parent *)
      ecall (Xmss.Wots.Hash.H_correct _ps (adrs_of adrs) (to_list buf_l) (to_list buf_r)). (* the hash of the two children *)
      ecall (Xmss.Wots.Hash.copy_nbytes_correct (Array_spx_n.init (fun i0 => flat_tree.[to_uint rnode + i0]))). (* the right child *)
      ecall (Xmss.Wots.Hash.copy_nbytes_correct (Array_spx_n.init (fun i0 => flat_tree.[to_uint lnode + i0]))). (* the left child *)
      wp; skip => &hr [#] hsk hps hi hz hz0 hz1 hi0 hi1 ht ha hL0 hL1 hlow hrt hn0 hn1 hcur hadn hln hna hav hG hG20 h4 /=. (* the invariant *)
      move=> bl -> br ->; split; 1: done. (* the children, and the address *)
      move=> _ r hr. (* the parent *)
      have e20 : 2 ^ 20 = 1048576 by done. (* 2^20 *)
      have hN1 : to_uint (node{hr} + W32.one) = to_uint node{hr} + 1. (* node + 1 ... *)
      - have h32 : 1048576 < W32.modulus by done. (* 2^20 < 2^32 *)
        rewrite W32.to_uintD_small /=; move: hn1 hG hG20 h32; rewrite e20; pose P := 2 ^ (_z - to_uint layer{hr}) * (_i + 1); pose R := spx_k * 2 ^ (spx_a - to_uint layer{hr}); smt(W32.to_uint_cmp). (* ... does not wrap *)
      have hx : 2 ^ (_z - (to_uint layer{hr} - 1)) = 2 * 2 ^ (_z - to_uint layer{hr}). (* one height down there are twice the nodes *)
      - by rewrite (_ : _z - (to_uint layer{hr} - 1) = (_z - to_uint layer{hr}) + 1) 1:/# pow2S /#. (* 2^(k + 1) *)
      have hc0 : 2 ^ (_z - (to_uint layer{hr} - 1)) * _i <= 2 * to_uint node{hr} < 2 ^ (_z - (to_uint layer{hr} - 1)) * (_i + 1). (* the left child is in the subtree *)
      - rewrite hx -!mulrA; smt(). (* twice the range *)
      have hlocn := loc_in _i _z (to_uint layer{hr}) (to_uint node{hr}) _ _ _ _; 1..4: smt(). (* node is in its tree *)
      have hlocc := loc_in _i _z (to_uint layer{hr} - 1) (2 * to_uint node{hr}) _ _ _ hc0; 1..3: smt(). (* and so is its left child *)
      move: hlocn hlocc; rewrite -ht off_down 1:/# => hlocn hlocc. (* in tree t *)
      have hcl : 2 * to_uint node{hr} - 2 * off _t (to_uint layer{hr}) = 2 * (to_uint node{hr} - off _t (to_uint layer{hr})) by ring. (* the child's local index *)
      move: hlocc; rewrite hcl => hlocc. (* is twice node's *)
      have hsm := lbl_small (2 * (to_uint node{hr} - off _t (to_uint layer{hr}))) (to_uint layer{hr} - 1) _ hlocc; 1: smt(). (* the children fit 2^20 *)
      have hrn : to_uint (lnode{hr} + W64.of_int spx_n) = lbl (2 * (to_uint node{hr} - off _t (to_uint layer{hr})) + 1) (to_uint layer{hr} - 1) * spx_n. (* rnode *)
      - have hn64 : to_uint (W64.of_int spx_n) = spx_n by rewrite W64.of_uintK modz_small /#. (* n as a word *)
        rewrite W64.to_uintD_small hn64; 1: by move: hsm; rewrite e20 -hln; smt(W64.to_uint_cmp). (* no wrap *)
        by rewrite hln lblS; ring. (* the next label *)
      have hc1 : to_list (Array_spx_n.init (fun i0 => flat_tree{hr}.[to_uint lnode{hr} + i0])) = fors_node R.p _sk (2 * to_uint node{hr}) (to_uint layer{hr} - 1) _ps _a. (* the left child *)
      - rewrite (tl _ _ _ _ hln) -(hlow (to_uint layer{hr} - 1) (2 * to_uint node{hr})) 1:/# 1:// /tnode off_down 1:/#. (* a node of the tree *)
        by congr; ring. (* its local index *)
      have hc2 : to_list (Array_spx_n.init (fun i0 => flat_tree{hr}.[to_uint (lnode{hr} + W64.of_int spx_n) + i0])) = fors_node R.p _sk (2 * to_uint node{hr} + 1) (to_uint layer{hr} - 1) _ps _a. (* the right child *)
      - rewrite (tl _ _ _ _ hrn) -(hlow (to_uint layer{hr} - 1) (2 * to_uint node{hr} + 1)) 1:/#; 1: by rewrite hx -!mulrA; smt(). (* a node of the tree *)
        by rewrite /tnode off_down 1:/#; congr; ring. (* its local index *)
      have hspec : to_list r = fors_node R.p _sk (to_uint node{hr}) (to_uint layer{hr}) _ps _a. (* the parent is the spec node *)
      - rewrite (fors_nodeS _sk _ps (to_uint node{hr}) (to_uint layer{hr}) _a) 1:/#. (* the spec recursion *)
        by rewrite hr hc1 hc2 hadn. (* the same hash *)
      rewrite hN1 /=. (* node + 1 *)
      do 7! (split; 1: smt()). (* the unchanged facts *)
      split; 1: by rewrite hadn top24_tree. (* the first 24 bytes *)
      split; 1: smt(). (* layer <= z *)
      split. (* the lower heights *)
      - move=> l j0 hl hj. (* a node below *)
        have hloc1 := loc_in _i _z l j0 _ _ _ hj; 1..3: smt(). (* in its tree *)
        rewrite -ht in hloc1. (* tree t *)
        have hlt := lbl_lt (j0 - off _t l) l (to_uint node{hr} - off _t (to_uint layer{hr})) (to_uint layer{hr}) _ hloc1 _; 1,2: smt(). (* it is stored before node *)
        rewrite /tnode (lnode_keep flat_tree{hr} _ (to_uint node_addr{hr}) (to_uint node_addr{hr} + spx_n)). (* untouched *)
        + by move=> k hk /=; rewrite ifF /#. (* outside the write *)
        + smt(). (* the height *)
        + exact hloc1. (* the index *)
        + left; rewrite hna; apply StdOrder.IntOrder.ler_pmul2r; smt(). (* before node_addr *)
        by rewrite -/(tnode _t flat_tree{hr} j0 l); apply hlow. (* the invariant *)
      split; 1: done. (* rightmost *)
      split; 1: smt(). (* node + 1 in range *)
      split. (* the current height *)
      - move=> j0 hj. (* a node left of node + 1 *)
        have hloc1 := loc_in _i _z (to_uint layer{hr}) j0 _ _ _ _; 1..4: smt(). (* in its tree *)
        rewrite -ht in hloc1. (* tree t *)
        case: (j0 < to_uint node{hr}) => hjn. (* an older node, or node itself *)
        + have hm := lbl_mono (j0 - off _t (to_uint layer{hr})) (to_uint node{hr} - off _t (to_uint layer{hr})) (to_uint layer{hr}) _; 1: smt(). (* stored before node *)
          rewrite /tnode (lnode_keep flat_tree{hr} _ (to_uint node_addr{hr}) (to_uint node_addr{hr} + spx_n)). (* untouched *)
          * by move=> k hk /=; rewrite ifF /#. (* outside the write *)
          * smt(). (* the height *)
          * exact hloc1. (* the index *)
          * left; rewrite hna; apply StdOrder.IntOrder.ler_pmul2r; smt(). (* before node_addr *)
          by rewrite -/(tnode _t flat_tree{hr} j0 (to_uint layer{hr})); apply hcur => /#. (* the invariant *)
        have -> : j0 = to_uint node{hr} by smt(). (* node itself *)
        rewrite /tnode (lnode_in _ (fun k => r.[k])). (* the written node *)
        + smt(). (* the height *)
        + exact hlocn. (* the index *)
        + by move=> k hk /=; rewrite ifT 1:/# hna; congr; ring. (* inside the write *)
        by rewrite -hspec /Array_spx_n.to_list. (* the parent *)
      by move=> hLz hNi; rewrite hna (_ : to_uint node{hr} = _i) 1:/# hLz. (* the root's address *)
  auto => &hr [#] hsk hps hi hz hz0 hz1 hi0 hi1 ht ha hadr hlay hft hna hle /=. (* the code before the nodes *)
  rewrite W32.uleE hz in hle.               (* layer <= z *)
  pose L := to_uint layer{hr}.              (* the height *)
  have hL : 0 <= L by smt(W32.to_uint_cmp). (* a height is not negative *)
  have he : to_uint (z{hr} - layer{hr}) = _z - L by rewrite W32.to_uintB 1:W32.uleE /#. (* z - layer does not wrap *)
  have hp2 : 1 <= 2 ^ (_z - L) <= 2 ^ 14. (* the bounds of pow *)
  + by split; [smt(StdOrder.IntOrder.exprn_ege1) | move=> _; apply StdOrder.IntOrder.ler_weexpn2l => /#]. (* monotone in the exponent *)
  have [hG hG20] := glob_bound _z _i L _ _ _; 1..3: smt(). (* the nodes fit 2^20 *)
  have hpw : to_uint (truncateu32 (SHL_64 W64.one (truncateu8 (z{hr} - layer{hr}))).`6) = 2 ^ (_z - L). (* pow = 2^(z - layer) *)
  + rewrite W2u32.to_uint_truncateu32 Xmss.shl1 he 1:/# modz_small //. (* the shift (shl1) *)
    have h32 : 2 ^ 14 < W32.modulus by done.                           (* and it fits 32 bits *)
    move: hp2 h32; pose P := 2 ^ (_z - L); pose Q := 2 ^ 14; smt().   (* the powers as atoms *)
  have h20 : 2 ^ 20 < W32.modulus by done. (* 2^20 < 2^32 *)
  have hK := spx_k_bounds.                 (* 14 <= k <= 35 *)
  have hnd : to_uint (truncateu32 (SHL_64 W64.one (truncateu8 (z{hr} - layer{hr}))).`6 * i{hr}) = 2 ^ (_z - L) * _i. (* node = 2^(z - layer) * i *)
  + rewrite W32.to_uintM_small hpw hi //. (* no wrap ... *)
    have hb : 2 ^ (_z - L) * _i <= 2 ^ (_z - L) * (_i + 1) by apply StdOrder.IntOrder.ler_pmul2l => /#. (* ... below the subtree end ... *)
    move: hb hG hG20 h20; pose P := 2 ^ (_z - L) * _i; pose Q := 2 ^ (_z - L) * (_i + 1); pose R := spx_k * 2 ^ (spx_a - L); pose S := 2 ^ 20; smt(). (* ... below 2^20 *)
  have hrt : to_uint (truncateu32 (SHL_64 W64.one (truncateu8 (z{hr} - layer{hr}))).`6 + truncateu32 (SHL_64 W64.one (truncateu8 (z{hr} - layer{hr}))).`6 * i{hr}) = 2 ^ (_z - L) * (_i + 1). (* rightmost = 2^(z - layer) * (i + 1) *)
  + rewrite W32.to_uintD_small hpw hnd //; 2: ring. (* no wrap *)
    move: hG hG20 h20; rewrite (_ : 2 ^ (_z - L) + 2 ^ (_z - L) * _i = 2 ^ (_z - L) * (_i + 1)) 1:/#. (* the subtree end *)
    pose Q := 2 ^ (_z - L) * (_i + 1); pose R := spx_k * 2 ^ (spx_a - L); pose S := 2 ^ 20; smt(). (* below 2^20 *)
  rewrite hnd hrt /=.                                (* node and rightmost *)
  split.                                             (* the invariant on entry, and the exit *)
  + do ! split => //.                                (* the facts that are not hypotheses *)
    * by apply StdOrder.IntOrder.ler_pmul2l => /#.   (* node <= rightmost *)
    * smt().                                         (* no node of this height is done yet *)
    move=> hLz; have -> : _z - L = 0 by smt().       (* at the top height node is i ... *)
    by rewrite expr0 /#.                             (* ... not i + 1 *)
  move=> ad ft nd na hexit [#] _ _ _ _ _ _ _ _ _ hsl hlz hlow hnd0 hnd1 hcur hna' hna2. (* after the nodes of this height *)
  rewrite W32.ultE hrt in hexit. (* node = rightmost *)
  have hL1 : to_uint (layer{hr} + W32.one) = L + 1 by rewrite W32.to_uintD_small /= /#. (* layer + 1 does not wrap *)
  rewrite hL1 /=.                                      (* the next height *)
  do 9! (split; 1: smt()).                             (* the unchanged facts *)
  split; 1: smt().                                     (* layer + 1 <= z + 1 *)
  split.                                               (* the heights up to layer, and the root address *)
  + move=> l j0 hl hj.                                 (* a node of height l <= layer *)
    case: (l < L) => hlt; 1: by apply hnd0 => /#.      (* below layer: unchanged *)
    have hlL : l = L by smt().                         (* l = layer *)
    rewrite hlL; apply hna'.                           (* height layer: just done *)
    by move: hj; rewrite hlL /#.                       (* in range *)
  move=> hLz; apply hna2 => //; 1: smt().              (* the top height ... *)
  move: hexit hnd1; have -> : _z - L = 0 by smt().     (* ... has one node ... *)
  have h0 : _z - L = 0 by smt().                       (* ... as z - layer = 0 ... *)
  move: hcur; rewrite h0 expr0 /=; smt().              (* ... so node = i + 1 *)
auto => &hr [#] hsk hps hi hz ha hz0 hz1 hi0 hi1 ht /=. (* the precondition *)
split.                                                  (* the invariant at layer 0, and the exit *)
- rewrite hsk hps hi hz ht -ha AdrsProps.size_adrs_of /=. (* nothing is done yet *)
  smt().                                                  (* the bounds *)
move=> ad ft lay na hexit [#] _ _ _ _ _ _ _ _ _ _ hsl hlay hft hna r ->. (* after the heights *)
rewrite W32.uleE hz /= in hexit.                     (* layer > z *)
have hl : to_uint lay = _z + 1 by smt().             (* so layer = z + 1 *)
split; last by exact hsl.                            (* the address keeps its top *)
rewrite -(hft _z _i) 1,2:/#.                         (* the root is node i of height z ... *)
rewrite /tnode /lnode -hna 1://.                     (* ... at node_addr *)
apply (eq_from_nth W8.zero).                         (* bytewise *)
- by rewrite Array_spx_n.size_to_list size_mkseq /#. (* n bytes *)
move=> k; rewrite Array_spx_n.size_to_list => hk.    (* byte k *)
rewrite /Array_spx_n.to_list !nth_mkseq 1,2:/# /= Array_spx_n.initiE /#. (* the copied byte *)
qed.

(* __fors_node computes the node of the specification, and keeps the first
   24 bytes of ADRS (the layer, tree and key pair addresses). *)
lemma fors_node_top_correct (_sk_seed _pk_seed : bytes) (_i _z : int) (_a : adrs) :
  hoare [ M.__fors_node :
       to_list skseed = _sk_seed
    /\ to_list pkseed = _pk_seed
    /\ to_uint i = _i
    /\ to_uint z = _z
    /\ adrs_of adrs = _a
    /\ 0 <= _z <= R.p.`a
    /\ 0 <= _i < R.p.`k * 2 ^ (R.p.`a - _z)
    ==>
       to_list res.`1 = fors_node R.p _sk_seed _i _z _pk_seed _a
    /\ slice (adrs_of res.`2) 0 24 = slice _a 0 24 ].
proof.
proc. (* replace the procedure by its body *)
wp. (* the copies of the results *)
ecall (fors_node_body_correct _sk_seed _pk_seed _i _z (_i %/ 2 ^ (spx_a - _z)) _a). (* the forest (fors_node_body_correct), in tree i / 2^(a - z) *)
by auto => &hr /> hsk hps hi hz ha hz0 hz1 hi0 hi1. (* the arguments are passed on *)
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
proof.
by conseq (fors_node_top_correct _sk_seed _pk_seed _i _z _a). (* the node part of fors_node_top_correct *)
qed.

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

(* fors_node only reads the first 24 bytes of ADRS (layer, tree and key
   pair address): the type, height and index are set before each use. *)
lemma fors_node_top24 (sk ps : bytes) (j z : int) (a b : adrs) : size a = 32 => size b = 32 => slice a 0 24 = slice b 0 24 =>
  fors_node R.p sk j z ps a = fors_node R.p sk j z ps b.
proof.
move=> ha hb h; rewrite /fors_node. (* the same first 24 bytes; the fold over the heights *)
elim: (rev (range 1 (z + 1))) j => [|z0 zs ih] j /=. (* by induction on the heights left *)
- by rewrite (skGen_top24 _ _ a b) // (Xmss.hash_chain_top a b). (* the leaf: the same secret value and hash *)
by rewrite !ih (Xmss.hash_chain_top a b). (* a parent: the same children and hash *)
qed.

(* A list of k m blocks, as k groups of m blocks. *)
lemma flatten_range_mul (f : int -> bytes) (k m : int) : 0 <= k => 0 <= m =>
  flatten (map f (range 0 (k * m))) = flatten (map (fun i => flatten (map (fun q => f (i * m + q)) (range 0 m))) (range 0 k)).
proof.
move=> hk hm; elim: k hk => [|k hk ih].                 (* by induction on k *)
- rewrite (range_geq 0 (0 * m)) 1:/# (range_geq 0 0) //. (* no block *)
rewrite (range_cat (k * m)) 1:/#; 1: smt().             (* the first k m blocks, then m more *)
rewrite map_cat flatten_cat ih rangeSr // map_rcons -cats1 flatten_cat flatten_seq1 /=. (* the first k groups, then group k *)
congr; rewrite (_ : (k + 1) * m = m + k * m) 1:/# (_ : k * m = 0 + k * m) 1:// range_add -map_comp. (* shift the last range by k m *)
congr; apply eq_map => q.                               (* block by block *)
rewrite /(\o) /=.                                       (* the same block *)
done.                                                   (* k m + q *)
qed.

(* The FORS signature as k (a + 1) blocks of n bytes: block c is, in tree
   i = c / (a + 1), the secret value (c mod (a + 1) = 0) or the
   authentication node of height c mod (a + 1) - 1. *)
op fidx (md : bytes) (i : int) : int = nth 0 (base_2b md spx_a spx_k) i.
op fpiece (md sk ps : bytes) (a : adrs) (c : int) : bytes =
  let i = c %/ (spx_a + 1) in
  let q = c %% (spx_a + 1) in
  if q = 0 then fors_skGen R.p sk ps a (i * 2 ^ spx_a + fidx md i)
  else fors_node R.p sk (i * 2 ^ (spx_a - (q - 1)) + sibling (fidx md i %/ 2 ^ (q - 1))) (q - 1) ps a.

lemma fors_sign_pieces (md sk ps : bytes) (a : adrs) :
  fors_sign R.p md sk ps a = flatten (map (fpiece md sk ps a) (range 0 (spx_k * (spx_a + 1)))).
proof.
have hA := spx_a_bounds; have hK := spx_k_bounds. (* the bounds *)
rewrite flatten_range_mul 1,2:/# /fors_sign /=.  (* k groups of a + 1 blocks *)
rewrite -/spx_a -/spx_k; congr; apply eq_map => i /=. (* tree i *)
rewrite (range_ltn 0 (spx_a + 1)) 1:/# map_cons flatten_cons. (* its first block, then a more *)
have hd : forall q, 0 <= q <= spx_a => (i * (spx_a + 1) + q) %/ (spx_a + 1) = i /\ (i * (spx_a + 1) + q) %% (spx_a + 1) = q. (* block i (a + 1) + q *)
- move=> q hq; split; [rewrite divzMDl 1:/# divz_small /# | rewrite modzMDl modz_small /#]. (* is in tree i, at q *)
congr.                                           (* the secret value, then the path *)
- have [h1 h2] := hd 0 _; 1: smt().              (* block i (a + 1) *)
  by rewrite /= /fpiece /= h1 h2 /fidx.          (* is the secret value *)
rewrite range_add -map_comp.                     (* the heights q + 1 *)
congr; apply eq_in_map => q /mem_range hq.       (* height q *)
have [h1 h2] := hd (q + 1) _; 1: smt().          (* block i (a + 1) + q + 1 *)
by rewrite /(\o) /fpiece /= (_ : 1 + q = q + 1) 1:/# h1 h2 /= (_ : q + 1 <> 0) 1:/# /= /fidx. (* is the node of height q *)
qed.

(* The signature array, read as k (a + 1) blocks of n bytes. *)
lemma fors_to_list_blocks (r : W8.t Array_fors_sig.t) (f : int -> bytes) :
  (forall c, 0 <= c < spx_k * (spx_a + 1) => size (f c) = spx_n) =>
  (forall c t, 0 <= c < spx_k * (spx_a + 1) => 0 <= t < spx_n => r.[c * spx_n + t] = nth W8.zero (f c) t) =>
  to_list r = flatten (map f (range 0 (spx_k * (spx_a + 1)))).
proof.
move=> hf hr. (* n bytes per block, byte by byte *)
have hn := Xmss.Wots.Hash.spx_n_bounds; have hA := spx_a_bounds; have hK := spx_k_bounds. (* the bounds *)
have hc0 : 0 <= spx_k * (spx_a + 1) by apply StdOrder.IntOrder.mulr_ge0 => /#. (* the number of blocks *)
have hsz : forall x, x \in map f (range 0 (spx_k * (spx_a + 1))) => size x = spx_n. (* every block has n bytes *)
- by move=> x /mapP [c [/mem_range hc ->]]; apply hf. (* by hf *)
have hfs : fors_sig = spx_k * (spx_a + 1) * spx_n by rewrite /fors_sig; ring. (* the signature size *)
apply (eq_from_nth W8.zero). (* byte by byte *)
- rewrite Array_fors_sig.size_to_list (EclibExtra.size_flatten' spx_n) // size_map size_range hfs. (* k (a + 1) n bytes *)
  smt().                                                     (* on both sides *)
move=> i; rewrite Array_fors_sig.size_to_list hfs => hi.     (* byte i *)
have hc : 0 <= i %/ spx_n < spx_k * (spx_a + 1) by split; [smt(divz_ge0) | move=> _; rewrite ltz_divLR /#]. (* is in block i div n *)
rewrite (BitEncoding.BitChunking.nth_flatten W8.zero spx_n); 1: by apply/List.allP. (* byte i mod n of it *)
rewrite (nth_map 0 []) 1:size_range 1:/# nth_range 1:/# /=. (* block i div n is f (i div n) *)
rewrite -hr 1,2:/#.                                         (* by hr *)
by rewrite /Array_fors_sig.to_list nth_mkseq /= -?divz_eq //; smt(). (* at (i div n) n + i mod n = i *)
qed.

(* x shifted left by e, without overflow. *)
lemma shl64_small (x : W64.t) (e : W32.t) : to_uint e < 64 => to_uint x * 2 ^ to_uint e < W64.modulus =>
  to_uint (SHL_64 x (truncateu8 e)).`6 = to_uint x * 2 ^ to_uint e.
proof.
move=> he hb.                   (* a shift below 64, no overflow *)
rewrite /SHL_64 /shift_mask /=. (* the x86 semantics *)
have ht : to_uint (truncateu8 e) = to_uint e by rewrite W4u8.to_uint_truncateu8 modz_small; smt(W32.to_uint_cmp). (* e fits a byte *)
rewrite ht (modz_small (to_uint e)); 1: smt(W32.to_uint_cmp). (* the count is e *)
case: (to_uint e = 0) => h0.                                  (* no shift, or a shift *)
- by rewrite h0 expr0 /= /flags_w /rflags_undefined /=.       (* x is unchanged *)
rewrite /rflags_OF /= W64.to_uint_shl; 1: smt(W32.to_uint_cmp). (* x 2^e ... *)
rewrite modz_small //.                                        (* ... does not wrap *)
have := W64.to_uint_cmp x; have := StdOrder.IntOrder.expr_ge0 2 (to_uint e) _ => //. (* the bounds *)
- smt(W32.to_uint_cmp).                                       (* e >= 0 *)
move=> _ hx; have hP : 0 <= 2 ^ to_uint e by apply StdOrder.IntOrder.expr_ge0. (* 2^e >= 0 *)
move: hb hP hx; pose P := 2 ^ to_uint e; move=> hb hP hx.     (* the power as an atom *)
rewrite StdOrder.IntOrder.ger0_norm //.                       (* the modulus is positive *)
split; [by apply StdOrder.IntOrder.mulr_ge0; smt() | move=> _; exact hb]. (* x 2^e is in range *)
qed.

(* The leaf index of tree i: (i << a) + idx. *)
lemma leaf_idx (i : W64.t) (x : W32.t) : to_uint i < spx_k => to_uint x < 2 ^ spx_a =>
  to_uint ((truncateu32 i `<<` W8.of_int spx_a) + x) = to_uint i * 2 ^ spx_a + to_uint x.
proof.
move=> hi hx. (* a tree, a leaf of it *)
have hA := spx_a_bounds; have hK := spx_k_bounds. (* the bounds *)
have hp : 2 ^ spx_a <= 2 ^ 14 by apply StdOrder.IntOrder.ler_weexpn2l => /#. (* 2^a <= 2^14 *)
have hti : to_uint (truncateu32 i) = to_uint i by rewrite W2u32.to_uint_truncateu32 modz_small; smt(W64.to_uint_cmp). (* i fits 32 bits *)
have hb : to_uint i * 2 ^ spx_a + to_uint x < 2 ^ 20.       (* the index is below 2^20 *)
- have h0 : 0 <= 2 ^ spx_a by apply StdOrder.IntOrder.expr_ge0. (* 2^a >= 0 *)
  have hi0 := W64.to_uint_cmp i.                            (* i >= 0 *)
  have e14 : 2 ^ 14 = 16384 by done.                        (* 2^14 *)
  have e20 : 2 ^ 20 = 1048576 by done.                      (* 2^20 *)
  rewrite e20; move: hp hx h0; rewrite e14; pose P := 2 ^ spx_a; move=> hp hx h0. (* the power as an atom *)
  have : to_uint i * P <= 34 * 16384 by apply StdOrder.IntOrder.ler_pmul => /#. (* i 2^a <= 34 2^14 *)
  smt().                                                    (* so the sum is small *)
rewrite /(`<<`) W8.of_uintK /=.                             (* the shift count *)
rewrite (modz_small spx_a) 1:/#.                            (* is a *)
have hs : to_uint (truncateu32 i `<<<` spx_a) = to_uint i * 2 ^ spx_a. (* i << a is i 2^a *)
- rewrite W32.to_uint_shl 1:/# hti modz_small //.          (* no wrap *)
  rewrite StdOrder.IntOrder.ger0_norm //.                   (* the modulus is positive *)
  split; [apply StdOrder.IntOrder.mulr_ge0; smt(W64.to_uint_cmp StdOrder.IntOrder.expr_ge0) | move=> _]. (* i 2^a >= 0 *)
  move: hb; have := W32.to_uint_cmp x; pose P := to_uint i * 2 ^ spx_a; smt(). (* and below 2^20 *)
rewrite W32.to_uintD_small hs //.                           (* the sum does not wrap *)
move: hb; have := W32.to_uint_cmp x; have := W32.to_uint_cmp (truncateu32 i `<<<` spx_a); rewrite hs; pose P := to_uint i * 2 ^ spx_a; smt(). (* below 2^20 *)
qed.

(* The index of a sibling in tree i at height j: (i << (a - j)) + s. *)
lemma sib_idx (i : W64.t) (j s : W32.t) : to_uint i < spx_k => to_uint j < spx_a => to_uint s < 2 ^ (spx_a - to_uint j) =>
  to_uint (truncateu32 (SHL_64 i (truncateu8 (W32.of_int spx_a - j))).`6 + s) = to_uint i * 2 ^ (spx_a - to_uint j) + to_uint s.
proof.
move=> hi hj hs. (* a tree, a height, a node of that height *)
have hA := spx_a_bounds; have hK := spx_k_bounds. (* the bounds *)
have hj0 := W32.to_uint_cmp j; have hi0 := W64.to_uint_cmp i; have hs0 := W32.to_uint_cmp s. (* the words are >= 0 *)
have he : to_uint (W32.of_int spx_a - j) = spx_a - to_uint j by rewrite W32.to_uintB 1:W32.uleE W32.of_uintK modz_small /#. (* a - j does not wrap *)
have hp : 1 <= 2 ^ (spx_a - to_uint j) <= 2 ^ 14.                          (* 2^(a - j) is 1 .. 2^14 *)
- by split; [smt(StdOrder.IntOrder.exprn_ege1) | move=> _; apply StdOrder.IntOrder.ler_weexpn2l => /#]. (* monotone in the exponent *)
have e14 : 2 ^ 14 = 16384 by done.                                          (* 2^14 *)
have hb : to_uint i * 2 ^ (spx_a - to_uint j) <= 34 * 16384.                (* i 2^(a - j) is small *)
- move: hp; rewrite e14; pose P := 2 ^ (spx_a - to_uint j); move=> hp.      (* the power as an atom *)
  by apply StdOrder.IntOrder.ler_pmul => /#.                                (* i <= 34 *)
have hsh := shl64_small i (W32.of_int spx_a - j) _ _; 1: by rewrite he /#.  (* the shift *)
- rewrite he; move: hb; pose P := to_uint i * 2 ^ (spx_a - to_uint j); smt(). (* does not overflow *)
rewrite he in hsh.                                                          (* i 2^(a - j) *)
rewrite W32.to_uintD_small W2u32.to_uint_truncateu32 hsh modz_small //.    (* the sum does not wrap *)
- move: hb; pose P := to_uint i * 2 ^ (spx_a - to_uint j); smt().          (* the bound *)
move: hb hs hp; rewrite e14; pose P := 2 ^ (spx_a - to_uint j); move=> hb hs hp. (* the power as an atom *)
smt().                                                                      (* the sum is below 2^32 *)
rewrite StdOrder.IntOrder.ger0_norm //.                                     (* the modulus is positive *)
split; [apply StdOrder.IntOrder.mulr_ge0; smt(StdOrder.IntOrder.expr_ge0) | move=> _]. (* i 2^(a - j) >= 0 *)
move: hb; pose P := to_uint i * 2 ^ (spx_a - to_uint j); smt().            (* and below 2^32 *)
qed.

(* The FORS indices are below 2^a. *)
lemma fidx_range (md : bytes) (k : int) : size md = md_len => 0 <= k < spx_k => 0 <= fidx md k < 2 ^ spx_a.
proof.
move=> hs hk; have hA := spx_a_bounds; have hK := spx_k_bounds. (* md has md_len bytes; tree k *)
apply EncodingProps.base_2b_range => //; 1: smt().           (* a digit of a bits *)
by rewrite hs /md_len /cdiv.                                 (* md holds k a bits *)
qed.

(* Index k of the words of base_2b. *)
lemma idx_word (ind : W32.t Array_spx_k.t) (md : bytes) (k : int) :
  map W32.to_uint (to_list ind) = base_2b md spx_a spx_k => 0 <= k < spx_k => to_uint ind.[k] = fidx md k.
proof.
move=> h hk; rewrite /fidx -h (nth_map W32.zero) 1:Array_spx_k.size_to_list //. (* word k *)
by rewrite /Array_spx_k.to_list nth_mkseq.                                    (* of the array *)
qed.

(* Writing block C of the signature keeps blocks c < C. *)
lemma sig_step (sig : W8.t Array_fors_sig.t) (node : W8.t Array_spx_n.t) (f : int -> bytes) (C : int) :
  0 <= C < spx_k * (spx_a + 1) =>
  (forall c t, 0 <= c < C => 0 <= t < spx_n => sig.[c * spx_n + t] = nth W8.zero (f c) t) =>
  to_list node = f C =>
  forall c t, 0 <= c < C + 1 => 0 <= t < spx_n =>
    (Array_fors_sig.init (fun x => if C * spx_n <= x < C * spx_n + spx_n then node.[x - C * spx_n] else sig.[x])).[c * spx_n + t]
    = nth W8.zero (f c) t.
proof.
move=> hC hs hn c t hc ht. (* block c <= C, byte t *)
have hA := spx_a_bounds; have hK := spx_k_bounds; have hN := Xmss.Wots.Hash.spx_n_bounds. (* the bounds *)
have hc2 : (c + 1) * spx_n <= spx_k * (spx_a + 1) * spx_n by apply StdOrder.IntOrder.ler_wpmul2r; smt(). (* inside the signature *)
have hc0 : 0 <= c * spx_n by apply StdOrder.IntOrder.mulr_ge0; smt(). (* its offset is >= 0 *)
rewrite Array_fors_sig.initiE /=; 1: by rewrite /fors_sig; smt().   (* the byte of the copy *)
case: (c = C) => [->|hne].                                           (* the new block or an older one *)
- rewrite (_ : C * spx_n <= C * spx_n + t < C * spx_n + spx_n) 1:/# /= (_ : C * spx_n + t - C * spx_n = t) 1:/#. (* inside the window *)
  by rewrite -hn /Array_spx_n.to_list nth_mkseq.                   (* byte t of the node *)
have hcC : (c + 1) * spx_n <= C * spx_n by apply StdOrder.IntOrder.ler_wpmul2r; smt(). (* an older block ends before the window *)
rewrite (_ : !(C * spx_n <= c * spx_n + t < C * spx_n + spx_n)) 1:/# /=. (* outside the window *)
by apply hs; smt().                                                  (* unchanged *)
qed.

(* The next sibling: ((s >> 1) ^ 1). *)
lemma sib_next (s : W32.t) (x j : int) : 0 <= j => 0 <= x => to_uint s = sibling (x %/ 2 ^ j) =>
  to_uint ((s `>>` W8.one) `^` W32.one) = sibling (x %/ 2 ^ (j + 1)).
proof.
move=> hj hx hs. (* the sibling at height j *)
rewrite Xmss.sib_xor /(`>>`) /= W32.to_uint_shr // hs /=. (* xor 1 is sibling, >> 1 is / 2 *)
congr.                                                    (* under sibling *)
rewrite exprSr // divzMr 1:StdOrder.IntOrder.expr_ge0 //. (* x / 2^(j+1) = x / 2^j / 2 *)
have : 0 <= x %/ 2 ^ j by apply divz_ge0; [apply StdOrder.IntOrder.expr_gt0 | ]. (* the node is >= 0 *)
by move: (x %/ 2 ^ j) => y hy; rewrite /sibling; case: (y %% 2 = 0) => hy2 /=; smt(). (* sibling y / 2 = y / 2 *)
qed.

(* The sibling at height j is a node of that height. *)
lemma sib_bound (x j : int) : 0 <= j < spx_a => 0 <= x < 2 ^ spx_a =>
  0 <= sibling (x %/ 2 ^ j) < 2 ^ (spx_a - j).
proof.
move=> hj hx. (* a height, a leaf *)
have hpw : 2 ^ (spx_a - j) * 2 ^ j = 2 ^ spx_a by rewrite -exprD_nneg 1,2:/#; congr; ring. (* 2^(a-j) 2^j = 2^a *)
have hx0 : 0 <= x %/ 2 ^ j by apply divz_ge0; [apply StdOrder.IntOrder.expr_gt0 | smt()]. (* the node is >= 0 *)
have hx1 : x %/ 2 ^ j < 2 ^ (spx_a - j) by rewrite ltz_divLR 1:StdOrder.IntOrder.expr_gt0 // hpw /#. (* ... and < 2^(a-j) *)
have hev : 2 ^ (spx_a - j) %% 2 = 0 by rewrite (_ : spx_a - j = (spx_a - j - 1) + 1) 1:/# exprS 1:/# modzMr. (* 2^(a-j) is even *)
move: hx0 hx1 hev; pose y := x %/ 2 ^ j; pose P := 2 ^ (spx_a - j); move=> hx0 hx1 hev. (* as atoms *)
rewrite /sibling; smt(). (* so its sibling is in range too *)
qed.

(* The loops of fors_sign: tree i of the k trees, then height j of its
   path; block c of the signature is fpiece c. *)
lemma fors_sign_body_correct (_md _sk _ps : bytes) (_a : adrs) :
  hoare [ M.fors_sign :
       to_list md = _md
    /\ to_list skseed = _sk
    /\ to_list pkseed = _ps
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = fors_sign R.p _md _sk _ps _a
    /\ slice (adrs_of res.`2) 0 24 = slice _a 0 24 ].
proof.
proc. (* replace the procedure by its body *)
have hA := spx_a_bounds; have hK := spx_k_bounds; have hn := Xmss.Wots.Hash.spx_n_bounds. (* the bounds *)
while (to_list skseed = _sk /\ to_list pkseed = _ps /\ size _a = 32 /\ slice (adrs_of adrs) 0 24 = slice _a 0 24
    /\ size _md = md_len
    /\ map W32.to_uint (to_list indices) = base_2b _md spx_a spx_k
    /\ 0 <= to_uint i <= spx_k
    /\ to_uint offset = to_uint i * (spx_a + 1) * spx_n
    /\ (forall c, 0 <= c < to_uint i * (spx_a + 1) => size (fpiece _md _sk _ps _a c) = spx_n)
    /\ (forall c t, 0 <= c < to_uint i * (spx_a + 1) => 0 <= t < spx_n => sig_fors.[c * spx_n + t] = nth W8.zero (fpiece _md _sk _ps _a c) t)). (* the trees: blocks c < i (a + 1) are written *)
- wp. (* the tree counter *)
  while (to_list skseed = _sk /\ to_list pkseed = _ps /\ size _a = 32 /\ slice (adrs_of adrs) 0 24 = slice _a 0 24
      /\ size _md = md_len
      /\ map W32.to_uint (to_list indices) = base_2b _md spx_a spx_k
      /\ 0 <= to_uint i < spx_k
      /\ 0 <= to_uint j <= spx_a
      /\ to_uint s = sibling (fidx _md (to_uint i) %/ 2 ^ to_uint j)
      /\ to_uint offset = (to_uint i * (spx_a + 1) + 1 + to_uint j) * spx_n
      /\ (forall c, 0 <= c < to_uint i * (spx_a + 1) + 1 + to_uint j => size (fpiece _md _sk _ps _a c) = spx_n)
      /\ (forall c t, 0 <= c < to_uint i * (spx_a + 1) + 1 + to_uint j => 0 <= t < spx_n => sig_fors.[c * spx_n + t] = nth W8.zero (fpiece _md _sk _ps _a c) t)). (* the path: the secret value and heights < j are written; s is the sibling at height j *)
  + wp. (* the copy and the counters *)
    ecall (fors_node_top_correct _sk _ps (to_uint idx_sib) (to_uint j) (adrs_of adrs)). (* the sibling node at height j *)
    auto => &hr [#] hsk hps ha htop hmd hind hi0 hi1 hj0 hj1 hs hoff hsz hsig hlt /=. (* one height *)
    have hjl : to_uint j{hr} < spx_a by move: hlt; rewrite W32.ultE W32.of_uintK modz_small /#. (* j < a *)
    have hjS : to_uint (j{hr} + W32.one) = to_uint j{hr} + 1 by apply WotsT.w32_incS; smt(). (* j + 1 does not wrap *)
    have hfx := fidx_range _md (to_uint i{hr}) hmd _; 1: smt().              (* the leaf index is below 2^a *)
    have hsb := sib_bound (fidx _md (to_uint i{hr})) (to_uint j{hr}) _ hfx; 1: smt(). (* so the sibling is below 2^(a - j) *)
    have hsib := sib_idx i{hr} j{hr} s{hr} hi1 hjl _; 1: by rewrite hs; smt(). (* idx_sib = i 2^(a - j) + s *)
    rewrite hsib hs.                                                         (* as integers *)
    pose S := sibling (fidx _md (to_uint i{hr}) %/ 2 ^ to_uint j{hr}).      (* the sibling *)
    pose J := to_uint j{hr}.                                                 (* the height *)
    split.                                                                   (* the pre of __fors_node, then the step *)
    - rewrite hsk hps -/spx_a -/spx_k /=; split; 1: smt().                   (* the height is below a *)
      have hP : 0 <= 2 ^ (spx_a - J) by apply StdOrder.IntOrder.expr_ge0.    (* 2^(a - j) >= 0 *)
      have hle : (to_uint i{hr} + 1) * 2 ^ (spx_a - J) <= spx_k * 2 ^ (spx_a - J) by apply StdOrder.IntOrder.ler_wpmul2r => /#. (* tree i < k *)
      have h0 : 0 <= to_uint i{hr} * 2 ^ (spx_a - J) by apply StdOrder.IntOrder.mulr_ge0. (* its first node is >= 0 *)
      move: hsb hle h0 hP; rewrite -/S; pose P := 2 ^ (spx_a - J); move=> hsb hle h0 hP. (* the power as an atom *)
      smt().                                                                 (* the sibling is in the forest *)
    move=> _ [r ad] /= [hr hra].                                             (* the node and its address *)
    pose C := to_uint i{hr} * (spx_a + 1) + 1 + J.                           (* its block *)
    have hC : 0 <= C < spx_k * (spx_a + 1).                                  (* is in the signature *)
    - have : (to_uint i{hr} + 1) * (spx_a + 1) <= spx_k * (spx_a + 1) by apply StdOrder.IntOrder.ler_wpmul2r => /#. (* tree i < k *)
      have : 0 <= to_uint i{hr} * (spx_a + 1) by apply StdOrder.IntOrder.mulr_ge0 => /#. (* its first block is >= 0 *)
      smt().                                                                 (* so C is in range *)
    have hnode : to_list r = fpiece _md _sk _ps _a C.                        (* the node is block C *)
    - have hd : C %/ (spx_a + 1) = to_uint i{hr} /\ C %% (spx_a + 1) = J + 1. (* tree i, position j + 1 *)
      + rewrite /C -addrA; split; [rewrite divzMDl 1:/# divz_small /# | rewrite modzMDl modz_small /#]. (* i (a + 1) + (1 + j) *)
      case: hd => hd1 hd2.                                                   (* the two parts *)
      rewrite /fpiece /= hd1 hd2 /=.                                         (* the node of height j *)
      rewrite (_ : (J + 1 = 0) = false) 1:/# /= -/S.                         (* not the secret value *)
      by rewrite hr (fors_node_top24 _ _ _ _ _ _a) // AdrsProps.size_adrs_of. (* the node for _a *)
    have hCn : (C + 1) * spx_n <= spx_k * (spx_a + 1) * spx_n by apply StdOrder.IntOrder.ler_wpmul2r; smt(). (* inside the signature *)
    have hkan : spx_k * (spx_a + 1) * spx_n <= 35 * 15 * 32.                 (* which is small *)
    - have hka : spx_k * (spx_a + 1) <= 35 * 15 by apply StdOrder.IntOrder.ler_pmul => /#. (* k (a + 1) *)
      have hka0 : 0 <= spx_k * (spx_a + 1) by apply StdOrder.IntOrder.mulr_ge0 => /#. (* is >= 0 *)
      by apply StdOrder.IntOrder.ler_pmul => /#.                             (* times n *)
    have hoffS : to_uint (offset{hr} + W64.of_int spx_n) = (C + 1) * spx_n.  (* offset + n *)
    - have hnw : to_uint (W64.of_int spx_n) = spx_n by rewrite W64.of_uintK modz_small /#. (* n *)
      rewrite W64.to_uintD_small hnw.                                        (* does not wrap *)
      + rewrite hoff; move: hCn hkan; rewrite /C /J; smt().                  (* the bound *)
      by rewrite hoff /C /J; ring.                                           (* (C + 1) n *)
    rewrite hjS hoffS (_ : to_uint i{hr} * (spx_a + 1) + 1 + (to_uint j{hr} + 1) = C + 1) 1:/#. (* block C + 1 next *)
    do 3! (split; 1: done).                     (* the inputs are unchanged *)
    split; 1: by rewrite hra htop.              (* the address keeps its top *)
    do 2! (split; 1: done).                     (* md, the indices *)
    split; 1: smt().                            (* i < k *)
    split; 1: smt().                            (* j + 1 <= a *)
    split; 1: by apply sib_next; smt().         (* the next sibling *)
    split; 1: done.                             (* offset *)
    split.                                      (* the block sizes *)
    - move=> c hc; case: (c = C) => [->|hne]; 1: by rewrite -hnode Array_spx_n.size_to_list. (* the new block has n bytes *)
      by apply hsz; smt().                      (* the older ones too *)
    rewrite hoff (_ : (to_uint i{hr} * (spx_a + 1) + 1 + to_uint j{hr}) = C) 1:/#. (* the copy at C n *)
    by apply sig_step.                          (* writes block C *)
  wp. (* the start of the path *)
  ecall (fors_skGen_correct _sk _ps (adrs_of adrs) (to_uint idx_leaf)). (* the secret value of the leaf *)
  auto => &hr [#] hsk hps ha htop hmd hind hi0 hi1 hoff hsz hsig hlt /=. (* one tree *)
  have hil : to_uint i{hr} < spx_k by move: hlt; rewrite W64.ultE W64.of_uintK modz_small /#. (* i < k *)
  have hfx := fidx_range _md (to_uint i{hr}) hmd _; 1: smt().              (* the leaf index is below 2^a *)
  have hiw := idx_word indices{hr} _md (to_uint i{hr}) hind _; 1: smt().  (* indices[i] is it *)
  have hiS : to_uint (i{hr} + W64.one) = to_uint i{hr} + 1 by rewrite W64.to_uintD_small /#. (* i + 1 does not wrap *)
  rewrite hsk hps /= leaf_idx // hiw //.                                   (* idx_leaf = i 2^a + indices[i] *)
  - smt().                                                                 (* indices[i] < 2^a *)
  move=> r hr.                                                             (* the secret value *)
  pose C := to_uint i{hr} * (spx_a + 1).                                   (* its block *)
  have hC : 0 <= C < spx_k * (spx_a + 1).                                  (* is in the signature *)
  - have : (to_uint i{hr} + 1) * (spx_a + 1) <= spx_k * (spx_a + 1) by apply StdOrder.IntOrder.ler_wpmul2r => /#. (* tree i < k *)
    have : 0 <= C by apply StdOrder.IntOrder.mulr_ge0 => /#.               (* C >= 0 *)
    smt().                                                                 (* so C is in range *)
  have hnode : to_list r = fpiece _md _sk _ps _a C.                        (* the secret value is block C *)
  - have hd1 : C %/ (spx_a + 1) = to_uint i{hr} by rewrite /C mulzK /#.    (* tree i *)
    have hd2 : C %% (spx_a + 1) = 0 by rewrite /C modzMl.                  (* position 0 *)
    rewrite /fpiece /= hd1 hd2 /=.                                         (* the secret value *)
    by rewrite hr (skGen_top24 _ _ _ _a) // AdrsProps.size_adrs_of.        (* for _a *)
  have hCn : (C + 1) * spx_n <= spx_k * (spx_a + 1) * spx_n by apply StdOrder.IntOrder.ler_wpmul2r; smt(). (* inside the signature *)
  have hka : spx_k * (spx_a + 1) <= 35 * 15 by apply StdOrder.IntOrder.ler_pmul => /#. (* k (a + 1) *)
  have hka0 : 0 <= spx_k * (spx_a + 1) by apply StdOrder.IntOrder.mulr_ge0 => /#. (* is >= 0 *)
  have hkan : spx_k * (spx_a + 1) * spx_n <= 35 * 15 * 32 by apply StdOrder.IntOrder.ler_pmul => /#. (* the signature is small *)
  have hnw : to_uint (W64.of_int spx_n) = spx_n by rewrite W64.of_uintK modz_small /#. (* n *)
  have hoffS : to_uint (offset{hr} + W64.of_int spx_n) = (C + 1) * spx_n. (* offset + n *)
  - rewrite W64.to_uintD_small hnw.                                        (* does not wrap *)
    + rewrite hoff; move: hCn hkan; rewrite /C; smt().                     (* the bound *)
    by rewrite hoff /C; ring.                                              (* (C + 1) n *)
  split.                                                                   (* the path starts, then the tree ends *)
  - do 4! (split; 1: done).                                                (* the inputs *)
    split; 1: smt().                                                       (* i < k *)
    split; 1: smt().                                                       (* 0 <= a *)
    split; 1: by rewrite Xmss.sib_xor hiw.                                 (* s = sibling (indices[i]) *)
    split; 1: exact hoffS.                                                 (* offset *)
    split.                                                                 (* the block sizes *)
    + move=> c hc; case: (c = C) => [->|hne]; 1: by rewrite -hnode Array_spx_n.size_to_list. (* the new block has n bytes *)
      by apply hsz; smt().                                                 (* the older ones too *)
    rewrite hoff -/C.                                                      (* the copy at C n *)
    by apply sig_step.                                                     (* writes block C *)
  move=> ad j0 off s0 sg hexit [#] _ htop' _ _ _ _ hj0 hj1 _ hoff' hsz' hsig'. (* after the path *)
  have hjE : to_uint j0 = spx_a by move: hexit; rewrite W32.ultE W32.of_uintK modz_small /#. (* all a heights *)
  rewrite hiS (_ : (to_uint i{hr} + 1) * (spx_a + 1) = C + 1 + to_uint j0) 1:/#. (* blocks c < (i + 1) (a + 1) *)
  do 4! (split; 1: done).                                                  (* the inputs *)
  split; 1: smt().                                                         (* i + 1 <= k *)
  split; 1: by rewrite hoff' hjE /C; ring.                                 (* offset *)
  by split.                                                                (* the blocks *)
wp. (* the counters *)
ecall (Xmss.Wots.Enc.base_2b_fors_correct (to_list md)). (* the indices (EncodingT) *)
auto => &hr /> ind hind.                                 (* the precondition *)
split.                                                   (* the loop entry, then its exit *)
- by rewrite AdrsProps.size_adrs_of Array_md_len.size_to_list /= => /#. (* no block yet *)
move=> ad i0 off sg hexit _ _ _ _ hi0 hi1 _ hsz hsig.    (* after the trees *)
have hiE : to_uint i0 = spx_k by move: hexit; rewrite W64.ultE W64.of_uintK modz_small /#. (* all k trees *)
rewrite fors_sign_pieces.                                (* the spec, as blocks *)
apply fors_to_list_blocks.                               (* block by block *)
- by move=> c hc; apply hsz; rewrite hiE.                (* n bytes each *)
by move=> c t hc ht; apply hsig; rewrite ?hiE.           (* the same bytes *)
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
       to_list res.`1 = fors_sign R.p _md _sk_seed _pk_seed _a
    /\ slice (adrs_of res.`2) 0 24 = slice _a 0 24 ].
proof.
proc. (* replace the procedure by its body *)
wp. (* the copies of the results *)
ecall (fors_sign_body_correct _md _sk_seed _pk_seed _a). (* the loops (fors_sign_body_correct) *)
by auto. (* the arguments are passed on *)
qed.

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

(* The spec of fors_pkFromSig, tree by tree: in tree i, the leaf index is
   fx i, the secret value fsk i and the authentication node of height k
   fauth i k; fnode i k is the node of height k on the path to the root,
   with the addresses of the original ADRS (only its first 24 bytes
   matter). *)
op fx (md : bytes) (i : int) : int = i * 2 ^ spx_a + fidx md i.
op fsk (sig : bytes) (i : int) : bytes = slice sig (i * (spx_a + 1) * spx_n) ((i * (spx_a + 1) + 1) * spx_n).
op fauth (sig : bytes) (i k : int) : bytes = slice sig ((i * (spx_a + 1) + 1 + k) * spx_n) ((i * (spx_a + 1) + 2 + k) * spx_n).
op fstep (sig md ps : bytes) (a : adrs) (i : int) (node : bytes) (k : int) : bytes =
  H R.p ps (setTreeIndex (setTreeHeight a (k + 1)) (fx md i %/ 2 ^ (k + 1)))
    (if (fidx md i %/ 2 ^ k) %% 2 = 0 then node ++ fauth sig i k else fauth sig i k ++ node).
op fnode (sig md ps : bytes) (a : adrs) (i k : int) : bytes =
  foldl (fstep sig md ps a i) (F R.p ps (setTreeIndex (setTreeHeight a 0) (fx md i)) (fsk sig i)) (range 0 k).

(* One more height. *)
lemma fnodeS (sig md ps : bytes) (a : adrs) (i k : int) : 0 <= k =>
  fnode sig md ps a i (k + 1) = fstep sig md ps a i (fnode sig md ps a i k) k.
proof.
by move=> hk; rewrite /fnode rangeSr // foldl_rcons. (* the last step of the fold *)
qed.

(* The node index at height k: tree i holds 2^(a - k) of them. *)
lemma fx_div (md : bytes) (i k : int) : 0 <= k <= spx_a =>
  fx md i %/ 2 ^ k = i * 2 ^ (spx_a - k) + fidx md i %/ 2 ^ k.
proof.
move=> hk. (* a height *)
have hpw : 2 ^ spx_a = 2 ^ (spx_a - k) * 2 ^ k by rewrite -exprD_nneg 1,2:/#; congr; ring. (* 2^a = 2^(a-k) 2^k *)
rewrite /fx hpw mulrA divzMDl //.                                    (* the tree part divides *)
by apply StdOrder.IntOrder.lt0r_neq0; apply StdOrder.IntOrder.expr_gt0. (* 2^k <> 0 *)
qed.

(* Below the root, its parity is the one of the index in the tree. *)
lemma fx_par (md : bytes) (i k : int) : 0 <= k < spx_a =>
  (fx md i %/ 2 ^ k) %% 2 = (fidx md i %/ 2 ^ k) %% 2.
proof.
move=> hk; rewrite fx_div 1:/#. (* i 2^(a-k) + idx / 2^k *)
rewrite (_ : spx_a - k = (spx_a - k - 1) + 1) 1:/# exprS 1:/#. (* 2^(a-k) is even *)
by rewrite (_ : i * (2 * 2 ^ (spx_a - k - 1)) = (i * 2 ^ (spx_a - k - 1)) * 2) 1:/# modzMDl. (* so it does not change the parity *)
qed.

(* A slice of a slice. *)
lemma slice_slice (s : bytes) (a b c d : int) : 0 <= a => 0 <= c <= d => d <= b - a =>
  slice (slice s a b) c d = slice s (a + c) (a + d).
proof.
move=> ha hc hd; rewrite /slice drop_take 1:/#. (* drop c of take *)
- smt().                                       (* b - a >= 0 *)
rewrite take_take drop_drop 1,2:/#.            (* one take of one drop *)
by rewrite ifT 1:/# (_ : c + a = a + c) 1:/# (_ : a + d - (a + c) = d - c) 1:/#. (* from a + c, d - c bytes *)
qed.

(* The fold of tree i of the spec, from any ADRS a' with the first 24 bytes
   of a, after k heights: fnode, and the address of height k. *)
lemma ftree (sig md ps : bytes) (a a' : adrs) (i k : int) :
  size a = 32 => size a' = 32 => slice a' 0 24 = slice a 0 24 => 0 <= i < spx_k => size md = md_len => 0 <= k <= spx_a =>
  foldl (Xmss.pfs_step ps (slice sig ((i * (spx_a + 1) + 1) * spx_n) ((i + 1) * (spx_a + 1) * spx_n)) (fidx md i))
    (F R.p ps (setTreeIndex (setTreeHeight a' 0) (fx md i)) (fsk sig i), setTreeIndex (setTreeHeight a' 0) (fx md i)) (range 0 k)
  = (fnode sig md ps a i k, setTreeIndex (setTreeHeight a' k) (fx md i %/ 2 ^ k)).
proof.
move=> ha ha' htop hi hmd [hk0 hk]. (* the addresses, tree i, height k *)
have hA := spx_a_bounds; have hK := spx_k_bounds; have hn := Xmss.Wots.Hash.spx_n_bounds. (* the bounds *)
have hfx := fidx_range md i hmd hi. (* the leaf index is below 2^a *)
have hxb : 0 <= fx md i < 2 ^ 20.   (* the leaf is below 2^20 *)
- have e20 : 2 ^ 20 = 1048576 by done.                                       (* 2^20 *)
  have hp : 2 ^ spx_a <= 2 ^ 14 by apply StdOrder.IntOrder.ler_weexpn2l => /#. (* 2^a <= 2^14 *)
  have e14 : 2 ^ 14 = 16384 by done.                                         (* 2^14 *)
  have h0 : 0 <= 2 ^ spx_a by apply StdOrder.IntOrder.expr_ge0.             (* 2^a >= 0 *)
  rewrite /fx e20; move: hp hfx h0; rewrite e14; pose P := 2 ^ spx_a; move=> hp hfx h0. (* the power as an atom *)
  have : i * P <= 34 * 16384 by apply StdOrder.IntOrder.ler_pmul => /#.     (* i 2^a *)
  have : 0 <= i * P by apply StdOrder.IntOrder.mulr_ge0 => /#.             (* is >= 0 *)
  smt().                                                                     (* so the leaf is small *)
elim: k hk0 hk => [|k hk0 ih] hk. (* by induction on the height *)
- rewrite /fnode !range_geq //=.  (* the leaf *)
  by rewrite (Xmss.hash_chain_top a' a). (* its address reads the first 24 bytes *)
rewrite rangeSr // foldl_rcons ih 1:/# /= /Xmss.pfs_step /= -/spx_n. (* one more step *)
pose y := fx md i %/ 2 ^ k.          (* the node index at height k *)
have hy : 0 <= y < 4294967296.       (* is a 32-bit word *)
- have : y <= fx md i by apply leq_div; smt(StdOrder.IntOrder.expr_gt0). (* y <= fx *)
  have : 0 <= y by apply divz_ge0; smt(StdOrder.IntOrder.expr_gt0).      (* y >= 0 *)
  have e20 : 2 ^ 20 = 1048576 by done. (* 2^20 *)
  move: hxb; rewrite e20; smt().       (* so y < 2^32 *)
have hsz1 : size (setTreeIndex (setTreeHeight a' k) y) = 32 by rewrite Xmss.size_hash // Xmss.size_chain. (* the address has 32 bytes *)
rewrite Xmss.getTI_setTH // Xmss.getTI_setTI //; 1: by rewrite Xmss.size_chain. (* getTreeIndex reads y back *)
have hy2 : y %/ 2 = fx md i %/ 2 ^ (k + 1) by rewrite /y exprSr // divzMr 1:StdOrder.IntOrder.expr_ge0. (* the parent index *)
have hpar := fx_par md i k _; 1: smt(). (* the parity of y *)
have hauth : slice (slice sig ((i * (spx_a + 1) + 1) * spx_n) ((i + 1) * (spx_a + 1) * spx_n)) (k * spx_n) ((k + 1) * spx_n) = fauth sig i k. (* AUTH[k] *)
- have hia : 0 <= i * (spx_a + 1) by apply StdOrder.IntOrder.mulr_ge0; smt(). (* the offsets are >= 0 *)
  have h0 : 0 <= (i * (spx_a + 1) + 1) * spx_n by apply StdOrder.IntOrder.mulr_ge0; smt(). (* of AUTH *)
  have h1 : 0 <= k * spx_n by apply StdOrder.IntOrder.mulr_ge0; smt().    (* and of AUTH[k] in it *)
  rewrite slice_slice //.                                                 (* one slice *)
  - split; 1: done.                                                       (* k n >= 0 *)
    move=> _; apply StdOrder.IntOrder.ler_wpmul2r; smt().                 (* k n <= (k + 1) n *)
  - have -> : (i + 1) * (spx_a + 1) * spx_n - (i * (spx_a + 1) + 1) * spx_n = spx_a * spx_n by ring. (* AUTH has a n bytes *)
    by apply StdOrder.IntOrder.ler_wpmul2r; smt().                        (* k + 1 <= a *)
  by rewrite /fauth; congr; ring.                                         (* the same bounds *)
rewrite hauth fnodeS // /fstep -hpar -/y. (* the spec step *)
case: (y %% 2 = 0) => hp /=.             (* a left or a right child *)
- by rewrite Xmss.tree_again // hy2 (Xmss.hash_chain_top a' a) // ?Xmss.size_hash ?Xmss.size_chain //. (* the parent address *)
by rewrite (_ : (y - 1) %/ 2 = y %/ 2) 1:/# Xmss.tree_again // hy2 (Xmss.hash_chain_top a' a) // ?Xmss.size_hash ?Xmss.size_chain //. (* (y - 1) / 2 = y / 2 *)
qed.

(* The same, for any step function equal to the one of the spec. *)
lemma ftree_gen (f : bytes * adrs -> int -> bytes * adrs) (sig md ps : bytes) (a a' : adrs) (i : int) :
  size a = 32 => size a' = 32 => slice a' 0 24 = slice a 0 24 => 0 <= i < spx_k => size md = md_len =>
  (forall nd ad j, f (nd, ad) j = Xmss.pfs_step ps (slice sig ((i * (spx_a + 1) + 1) * spx_n) ((i + 1) * (spx_a + 1) * spx_n)) (nth 0 (base_2b md spx_a spx_k) i) (nd, ad) j) =>
  foldl f
    (F R.p ps (setTreeIndex (setTreeHeight a' 0) (i * 2 ^ spx_a + nth 0 (base_2b md spx_a spx_k) i)) (slice sig (i * (spx_a + 1) * spx_n) ((i * (spx_a + 1) + 1) * spx_n)),
     setTreeIndex (setTreeHeight a' 0) (i * 2 ^ spx_a + nth 0 (base_2b md spx_a spx_k) i)) (range 0 spx_a)
  = (fnode sig md ps a i spx_a, setTreeIndex (setTreeHeight a' spx_a) (fx md i %/ 2 ^ spx_a)).
proof.
move=> ha ha' htop hi hmd hf. (* f is the step of the spec *)
have -> : f = Xmss.pfs_step ps (slice sig ((i * (spx_a + 1) + 1) * spx_n) ((i + 1) * (spx_a + 1) * spx_n)) (fidx md i). (* as a function *)
- by apply fun_ext => st; apply fun_ext => j; case: st => nd ad; exact hf. (* pointwise *)
have := ftree sig md ps a a' i spx_a ha ha' htop hi hmd _; 1: smt(spx_a_bounds). (* all a heights *)
by rewrite /fx /fsk. (* the same terms *)
qed.

(* The outer fold of fors_pkFromSig: one root per tree, and an address
   with the first 24 bytes of a. *)
lemma outer_fold (f : bytes list * adrs -> int -> bytes list * adrs) (g : int -> bytes) (a : adrs) (n : int) (roots : bytes list) (a0 : adrs) :
  0 <= n => size a = 32 =>
  (forall (st : bytes list * adrs) i, 0 <= i < n => size st.`2 = 32 => slice st.`2 0 24 = slice a 0 24 =>
     (f st i).`1 = rcons st.`1 (g i) /\ size (f st i).`2 = 32 /\ slice (f st i).`2 0 24 = slice a 0 24) =>
  foldl f ([], a) (range 0 n) = (roots, a0) =>
  roots = map g (range 0 n) /\ size a0 = 32 /\ slice a0 0 24 = slice a 0 24.
proof.
move=> hn ha hf h. (* the step adds g i *)
have : forall m, 0 <= m <= n => let r = foldl f ([], a) (range 0 m) in r.`1 = map g (range 0 m) /\ size r.`2 = 32 /\ slice r.`2 0 24 = slice a 0 24. (* after m steps *)
- move=> m [hm0]; elim: m hm0 => [|m hm ih] hmn /=; 1: by rewrite range_geq. (* by induction on m *)
  rewrite rangeSr // foldl_rcons.                                          (* one more step *)
  have [h1 [h2 h3]] := ih _; 1: smt().                                     (* after m steps *)
  have [e1 [e2 e3]] := hf (foldl f ([], a) (range 0 m)) m _ h2 h3; 1: smt(). (* step m *)
  by rewrite e1 e2 e3 h1 map_rcons.                                        (* adds g m *)
move=> /(_ n _) /=; 1: smt(). (* after n steps *)
by rewrite h.                 (* roots and a0 *)
qed.

(* fors_pkFromSig is T_k of the k roots fnode i a. *)
lemma fors_pkFromSig_roots (sig md ps : bytes) (a : adrs) : size a = 32 => size md = md_len =>
  fors_pkFromSig R.p sig md ps a
  = T_l R.p ps (setKeyPairAddress (setTypeAndClear a FORS_ROOTS) (getKeyPairAddress a))
      (flatten (map (fun i => fnode sig md ps a i spx_a) (range 0 spx_k))).
proof.
move=> ha hmd. (* a 32-byte ADRS, md_len bytes of md *)
have hA := spx_a_bounds; have hK := spx_k_bounds. (* the bounds *)
rewrite /fors_pkFromSig /= -/spx_a -/spx_k -/spx_n. (* the spec *)
pose st := foldl _ ([], a) (range 0 spx_k).        (* its outer fold *)
have hst : st = (st.`1, st.`2) by case: st.        (* is a pair *)
rewrite hst /=.                                    (* its two parts *)
have [hr [hs ht]] := outer_fold _ (fun i => fnode sig md ps a i spx_a) a spx_k st.`1 st.`2 _ ha _ hst; 1: smt(). (* the roots, and the last address *)
- move=> [rs a1] i hi hs1 ht1 /=.                  (* tree i *)
  rewrite (ftree_gen _ sig md ps a a1 i) //.       (* its fold (ftree) *)
  move: hs1 ht1 => /= hs1 ht1.                     (* the address before it *)
  by rewrite /= Xmss.size_hash 1:Xmss.size_chain // top24_tree. (* keeps its first 24 bytes *)
rewrite hr; congr; congr. (* the roots; the FORS_ROOTS address *)
- apply Xmss.clear_top.   (* the type and clear read the first 16 bytes *)
  by rewrite -(Xmss.slice0_slice0 _ 16 24) // ht Xmss.slice0_slice0. (* which are those of a *)
rewrite /getKeyPairAddress; congr. (* the key pair address: bytes 20 .. 23 *)
by rewrite -(slice_slice _ 0 24 20 24) // ht slice_slice. (* also those of a *)
qed.

(* Bytes of the 64-bit copies: a write of x at byte o ... *)
lemma wr_sk (d : W8.t Array_sk_bytes.t) (o : int) (x : W64.t) (k : int) : 0 <= o => o + 8 <= sk_bytes => 0 <= k < sk_bytes =>
  (Array_sk_bytes.init (WArray_sk_bytes.get8 (WArray_sk_bytes.set64_direct (WArray_sk_bytes.init8 (fun i => d.[i])) o x))).[k]
  = if o <= k < o + 8 then x \bits8 (k - o) else d.[k].
proof.
move=> ho ho8 hk; rewrite Array_sk_bytes.initiE //= WArray_sk_bytes.get8_set64_directE //. (* byte k of the write *)
by case: (o <= k < o + 8) => // _; rewrite /init8 /get8 WArray_sk_bytes.initiE. (* outside it, the old byte *)
qed.

lemma wr_l2 (d : W8.t Array_lanes2_bytes.t) (o : int) (x : W64.t) (k : int) : 0 <= o => o + 8 <= lanes2_bytes => 0 <= k < lanes2_bytes =>
  (Array_lanes2_bytes.init (WArray_lanes2_bytes.get8 (WArray_lanes2_bytes.set64_direct (WArray_lanes2_bytes.init8 (fun i => d.[i])) o x))).[k]
  = if o <= k < o + 8 then x \bits8 (k - o) else d.[k].
proof.
move=> ho ho8 hk; rewrite Array_lanes2_bytes.initiE //= WArray_lanes2_bytes.get8_set64_directE //. (* byte k of the write *)
by case: (o <= k < o + 8) => // _; rewrite /init8 /get8 WArray_lanes2_bytes.initiE. (* outside it, the old byte *)
qed.

lemma wr_kp (d : W8.t Array_fors_kpad_bytes.t) (o : int) (x : W64.t) (k : int) : 0 <= o => o + 8 <= fors_kpad_bytes => 0 <= k < fors_kpad_bytes =>
  (Array_fors_kpad_bytes.init (WArray_fors_kpad_bytes.get8 (WArray_fors_kpad_bytes.set64_direct (WArray_fors_kpad_bytes.init8 (fun i => d.[i])) o x))).[k]
  = if o <= k < o + 8 then x \bits8 (k - o) else d.[k].
proof.
move=> ho ho8 hk; rewrite Array_fors_kpad_bytes.initiE //= WArray_fors_kpad_bytes.get8_set64_directE //. (* byte k of the write *)
by case: (o <= k < o + 8) => // _; rewrite /init8 /get8 WArray_fors_kpad_bytes.initiE. (* outside it, the old byte *)
qed.

(* ... and a read of 8 bytes at byte o. *)
lemma rd_sk (s : W8.t Array_sk_bytes.t) (o b : int) : 0 <= b < 8 => 0 <= o => o + 8 <= sk_bytes =>
  get64_direct (WArray_sk_bytes.init8 (fun i => s.[i])) o \bits8 b = s.[o + b].
proof.
move=> hb ho ho8. (* byte b of the word *)
by rewrite WArray_sk_bytes.get64E W8u8.pack8bE // W8u8.Pack.initiE //= /init8 WArray_sk_bytes.initiE /#. (* is byte o + b *)
qed.

lemma rd_l2 (s : W8.t Array_lanes2_bytes.t) (o b : int) : 0 <= b < 8 => 0 <= o => o + 8 <= lanes2_bytes =>
  get64_direct (WArray_lanes2_bytes.init8 (fun i => s.[i])) o \bits8 b = s.[o + b].
proof.
move=> hb ho ho8. (* byte b of the word *)
by rewrite WArray_lanes2_bytes.get64E W8u8.pack8bE // W8u8.Pack.initiE //= /init8 WArray_lanes2_bytes.initiE /#. (* is byte o + b *)
qed.

lemma rd_sig (s : W8.t Array_fors_sig.t) (o b : int) : 0 <= b < 8 => 0 <= o => o + 8 <= fors_sig =>
  get64_direct (WArray_fors_sig.init8 (fun i => s.[i])) o \bits8 b = s.[o + b].
proof.
move=> hb ho ho8. (* byte b of the word *)
by rewrite WArray_fors_sig.get64E W8u8.pack8bE // W8u8.Pack.initiE //= /init8 WArray_fors_sig.initiE /#. (* is byte o + b *)
qed.

(* The x86 32-bit shift right. *)
lemma shr32_res (v : W32.t) (i : W8.t) :
  (SHR_32 v i).`6 = v `>>>` (W8.to_uint i %% 32).
proof.
rewrite /SHR_32 /W32.shift_mask /flags_w /rflags_OF /=. (* unfold the shift and its flags *)
case: (to_uint i %% 32 = 0) => h /=.                    (* a zero count, or not *)
- rewrite h.                                            (* shifting by 0 ... *)
  apply W32.wordP => j hj.                              (* ... compared bit by bit ... *)
  by rewrite W32.shrwE /= hj.                           (* ... leaves v unchanged *)
- by [].                                                (* otherwise the result is v >>> count *)
qed.

(* Bit j of g. *)
lemma bit_word (g : W32.t) (j : W32.t) : to_uint j < 32 =>
  to_uint ((SHR_32 g (truncateu8 j)).`6 `&` W32.of_int 1) = to_uint g %/ 2 ^ to_uint j %% 2.
proof.
move=> hj; have hj0 := W32.to_uint_cmp j. (* a shift below 32 *)
have ht : to_uint (truncateu8 j) = to_uint j by rewrite W4u8.to_uint_truncateu8 modz_small; smt(). (* j fits a byte *)
rewrite shr32_res ht modz_small 1:/#.     (* g >>> j *)
rewrite (_ : W32.of_int 1 = W32.of_int (2 ^ 1 - 1)) 1:// W32.to_uint_and_mod // W32.to_uint_shr //; smt(). (* and 1 is mod 2 *)
qed.

(* g shifted right by j + 1. *)
lemma shr_next (g : W32.t) (j : W32.t) : to_uint j < 32 =>
  to_uint ((SHR_32 g (truncateu8 j)).`6 `>>` W8.of_int 1) = to_uint g %/ 2 ^ (to_uint j + 1).
proof.
move=> hj; have hj0 := W32.to_uint_cmp j. (* a shift below 32 *)
have ht : to_uint (truncateu8 j) = to_uint j by rewrite W4u8.to_uint_truncateu8 modz_small; smt(). (* j fits a byte *)
rewrite shr32_res ht modz_small 1:/# /(`>>`) W8.of_uintK /= W32.to_uint_shr // W32.to_uint_shr 1:/#. (* g / 2^j / 2 *)
by rewrite exprSr 1:/# divzMr 1:StdOrder.IntOrder.expr_ge0. (* = g / 2^(j + 1) *)
qed.

(* Lane l of batch b is tree 4 b + l, or tree k - 1 past the last tree. *)
op tl (b l : int) : int = if spx_k - 1 < 4 * b + l then spx_k - 1 else 4 * b + l.

lemma tl_range (b l : int) : 0 <= b => 0 <= l => 0 <= tl b l < spx_k.
proof.
by move=> hb hl; have := spx_k_bounds; rewrite /tl /#. (* k - 1 at most *)
qed.

lemma tl_word (b : W64.t) (l : int) : to_uint b < 9 => 0 <= l < 4 =>
  to_uint (if W64.of_int (spx_k - 1) \ult b * W64.of_int 4 + W64.of_int l then W64.of_int (spx_k - 1) else b * W64.of_int 4 + W64.of_int l) = tl (to_uint b) l.
proof.
move=> hb hl; have hK := spx_k_bounds; have hb0 := W64.to_uint_cmp b. (* a batch, a lane *)
have hbl : to_uint (b * W64.of_int 4 + W64.of_int l) = 4 * to_uint b + l. (* 4 b + l does not wrap *)
- rewrite W64.to_uintD_small W64.to_uintM_small !W64.of_uintK !modz_small //; smt(). (* small *)
have hk1 : to_uint (W64.of_int (spx_k - 1)) = spx_k - 1 by rewrite W64.of_uintK modz_small /#. (* k - 1 *)
rewrite W64.ultE hbl hk1 /tl.                 (* the min *)
by case: (spx_k - 1 < 4 * to_uint b + l).     (* either way *)
qed.

(* The signature is small. *)
lemma fors_sig_small : fors_sig <= 35 * 15 * 32 /\ spx_k * (spx_a + 1) * spx_n = fors_sig.
proof.
have hA := spx_a_bounds; have hK := spx_k_bounds; have hn := Xmss.Wots.Hash.spx_n_bounds. (* the bounds *)
have hka : spx_k * (spx_a + 1) <= 35 * 15 by apply StdOrder.IntOrder.ler_pmul => /#.        (* k (a + 1) *)
have hka0 : 0 <= spx_k * (spx_a + 1) by apply StdOrder.IntOrder.mulr_ge0 => /#.           (* is >= 0 *)
split; last by rewrite /fors_sig; ring. (* the size *)
rewrite /fors_sig (_ : spx_k * (1 + spx_a) = spx_k * (spx_a + 1)) 1:/#. (* k (a + 1) n *)
by apply StdOrder.IntOrder.ler_pmul => /#. (* times n <= 32 *)
qed.

(* The offset of the secret value of tree t, word w. *)
lemma off_leaf (t : W64.t) (w : int) : to_uint t < spx_k => 0 <= w < spx_n %/ 8 =>
  to_uint (t * W64.of_int ((spx_a + 1) * spx_n) + W64.of_int (8 * w)) = to_uint t * (spx_a + 1) * spx_n + 8 * w.
proof.
move=> ht hw; have hA := spx_a_bounds; have hK := spx_k_bounds; have hn := Xmss.Wots.Hash.spx_n_bounds. (* the bounds *)
have ht0 := W64.to_uint_cmp t; have [hs hse] := fors_sig_small. (* the signature is small *)
have h1 : to_uint t * ((spx_a + 1) * spx_n) <= spx_k * (spx_a + 1) * spx_n. (* inside the signature *)
- rewrite -mulrA; apply StdOrder.IntOrder.ler_wpmul2r; [apply StdOrder.IntOrder.mulr_ge0 | ]; smt(). (* t < k *)
have h0 : 0 <= to_uint t * ((spx_a + 1) * spx_n) by apply StdOrder.IntOrder.mulr_ge0; [smt() | apply StdOrder.IntOrder.mulr_ge0; smt()]. (* >= 0 *)
have hm : to_uint (W64.of_int ((spx_a + 1) * spx_n)) = (spx_a + 1) * spx_n. (* (a + 1) n *)
- rewrite W64.of_uintK modz_small //; split; [apply StdOrder.IntOrder.mulr_ge0; smt() | move=> _]. (* is small *)
  have : (spx_a + 1) * spx_n <= 15 * 32 by apply StdOrder.IntOrder.ler_pmul => /#. (* <= 15 32 *)
  smt().                                                                            (* < 2^64 *)
have hM : to_uint (t * W64.of_int ((spx_a + 1) * spx_n)) = to_uint t * ((spx_a + 1) * spx_n) by rewrite W64.to_uintM_small hm //; smt(). (* the product does not wrap *)
have hW : to_uint (W64.of_int (8 * w)) = 8 * w by rewrite W64.of_uintK modz_small; smt(). (* 8 w *)
rewrite W64.to_uintD_small hM hW; [smt() | ring]. (* the sum does not wrap *)
qed.

(* The offset of authentication node j of tree t, word w. *)
lemma off_auth (t : W64.t) (j : W32.t) (w : int) : to_uint t < spx_k => to_uint j < spx_a => 0 <= w < spx_n %/ 8 =>
  to_uint (t * W64.of_int ((spx_a + 1) * spx_n) + W64.of_int spx_n + zeroextu64 j * W64.of_int spx_n + W64.of_int (8 * w))
  = (to_uint t * (spx_a + 1) + 1 + to_uint j) * spx_n + 8 * w.
proof.
move=> ht hj hw; have hA := spx_a_bounds; have hK := spx_k_bounds; have hn := Xmss.Wots.Hash.spx_n_bounds. (* the bounds *)
have ht0 := W64.to_uint_cmp t; have hj0 := W32.to_uint_cmp j; have [hs hse] := fors_sig_small. (* the signature is small *)
have h1 : (to_uint t + 1) * ((spx_a + 1) * spx_n) <= spx_k * (spx_a + 1) * spx_n. (* tree t is inside it *)
- rewrite -mulrA; apply StdOrder.IntOrder.ler_wpmul2r; [apply StdOrder.IntOrder.mulr_ge0 | ]; smt(). (* t < k *)
have h0 : 0 <= to_uint t * ((spx_a + 1) * spx_n) by apply StdOrder.IntOrder.mulr_ge0; [smt() | apply StdOrder.IntOrder.mulr_ge0; smt()]. (* >= 0 *)
have hjn : to_uint j * spx_n <= spx_a * spx_n by apply StdOrder.IntOrder.ler_wpmul2r; smt(). (* j n <= a n *)
have hjn0 : 0 <= to_uint j * spx_n by apply StdOrder.IntOrder.mulr_ge0; smt().            (* >= 0 *)
have hm : to_uint (W64.of_int ((spx_a + 1) * spx_n)) = (spx_a + 1) * spx_n. (* (a + 1) n *)
- rewrite W64.of_uintK modz_small //; split; [apply StdOrder.IntOrder.mulr_ge0; smt() | move=> _]. (* is small *)
  have : (spx_a + 1) * spx_n <= 15 * 32 by apply StdOrder.IntOrder.ler_pmul => /#. (* <= 15 32 *)
  smt().                                                                            (* < 2^64 *)
have hN : to_uint (W64.of_int spx_n) = spx_n by rewrite W64.of_uintK modz_small; smt(). (* n *)
have hM : to_uint (t * W64.of_int ((spx_a + 1) * spx_n)) = to_uint t * ((spx_a + 1) * spx_n) by rewrite W64.to_uintM_small hm //; smt(). (* t (a + 1) n *)
have hz : to_uint (zeroextu64 j) = to_uint j by rewrite W2u32.to_uint_zeroextu64. (* j *)
have hJ : to_uint (zeroextu64 j * W64.of_int spx_n) = to_uint j * spx_n by rewrite W64.to_uintM_small hz hN //; smt(). (* j n *)
have hW : to_uint (W64.of_int (8 * w)) = 8 * w by rewrite W64.of_uintK modz_small; smt(). (* 8 w *)
have hs1 : to_uint (t * W64.of_int ((spx_a + 1) * spx_n) + W64.of_int spx_n) = to_uint t * ((spx_a + 1) * spx_n) + spx_n by rewrite W64.to_uintD_small hM hN //; smt(). (* + n *)
have hs2 : to_uint (t * W64.of_int ((spx_a + 1) * spx_n) + W64.of_int spx_n + zeroextu64 j * W64.of_int spx_n) = to_uint t * ((spx_a + 1) * spx_n) + spx_n + to_uint j * spx_n by rewrite W64.to_uintD_small hs1 hJ //; smt(). (* + j n *)
rewrite W64.to_uintD_small hs2 hW; [smt() | ring]. (* + 8 w *)
qed.

(* The offset of root l of batch b, word w. *)
lemma off_root (b : W64.t) (l w : int) : to_uint b < (spx_k + 3) %/ 4 => 0 <= l < 4 => 0 <= w < spx_n %/ 8 =>
  to_uint (b * W64.of_int (4 * spx_n) + W64.of_int (l * spx_n) + W64.of_int (8 * w)) = (4 * to_uint b + l) * spx_n + 8 * w.
proof.
move=> hb hl hw; have hK := spx_k_bounds; have hn := Xmss.Wots.Hash.spx_n_bounds; have hb0 := W64.to_uint_cmp b. (* the bounds *)
have hb9 : to_uint b < 10 by smt().                                                 (* at most 9 batches *)
have h4n : to_uint (W64.of_int (4 * spx_n)) = 4 * spx_n by rewrite W64.of_uintK modz_small; smt(). (* 4 n *)
have hln0 : 0 <= l * spx_n by apply StdOrder.IntOrder.mulr_ge0; smt().              (* l n >= 0 *)
have hln : l * spx_n <= 3 * 32 by apply StdOrder.IntOrder.ler_pmul => /#.           (* l n <= 3 32 *)
have hL : to_uint (W64.of_int (l * spx_n)) = l * spx_n by rewrite W64.of_uintK modz_small; smt(). (* l n *)
have hbn0 : 0 <= to_uint b * (4 * spx_n) by apply StdOrder.IntOrder.mulr_ge0; smt(). (* b 4 n >= 0 *)
have hbn : to_uint b * (4 * spx_n) <= 10 * 128 by apply StdOrder.IntOrder.ler_pmul => /#. (* b 4 n is small *)
have hM : to_uint (b * W64.of_int (4 * spx_n)) = to_uint b * (4 * spx_n) by rewrite W64.to_uintM_small h4n //; smt(). (* does not wrap *)
have hW : to_uint (W64.of_int (8 * w)) = 8 * w by rewrite W64.of_uintK modz_small; smt(). (* 8 w *)
have hs1 : to_uint (b * W64.of_int (4 * spx_n) + W64.of_int (l * spx_n)) = to_uint b * (4 * spx_n) + l * spx_n by rewrite W64.to_uintD_small hM hL //; smt(). (* + l n *)
rewrite W64.to_uintD_small hs1 hW; [smt() | ring]. (* + 8 w *)
qed.

(* The k roots in the padded buffer, as a list. *)
lemma roots_blocks (r : W8.t Array_fors_kpad_bytes.t) (f : int -> bytes) :
  (forall c, 0 <= c < spx_k => size (f c) = spx_n) =>
  (forall c t, 0 <= c < spx_k => 0 <= t < spx_n => r.[c * spx_n + t] = nth W8.zero (f c) t) =>
  to_list (Array_fors_roots.init (fun i => r.[0 + i])) = flatten (map f (range 0 spx_k)).
proof.
move=> hf hr. (* n bytes per root *)
have hn := Xmss.Wots.Hash.spx_n_bounds; have hK := spx_k_bounds. (* the bounds *)
have hsz : forall x, x \in map f (range 0 spx_k) => size x = spx_n. (* every root has n bytes *)
- by move=> x /mapP [c [/mem_range hc ->]]; apply hf. (* by hf *)
have hfr : fors_roots = spx_k * spx_n by rewrite /fors_roots. (* k n bytes *)
apply (eq_from_nth W8.zero). (* byte by byte *)
- rewrite Array_fors_roots.size_to_list (EclibExtra.size_flatten' spx_n) // size_map size_range hfr. (* k n bytes *)
  smt().                                                     (* on both sides *)
move=> i; rewrite Array_fors_roots.size_to_list hfr => hi.   (* byte i *)
have hc : 0 <= i %/ spx_n < spx_k by split; [smt(divz_ge0) | move=> _; rewrite ltz_divLR /#]. (* is in root i div n *)
rewrite (BitEncoding.BitChunking.nth_flatten W8.zero spx_n); 1: by apply/List.allP. (* byte i mod n of it *)
rewrite (nth_map 0 []) 1:size_range 1:/# nth_range 1:/# /=. (* root i div n is f (i div n) *)
rewrite -hr 1,2:/#.                                         (* by hr *)
rewrite /Array_fors_roots.to_list nth_mkseq /=; 1: smt().   (* byte i of the copy *)
rewrite Array_fors_roots.initiE /=; 1: smt().               (* of the buffer *)
by rewrite -divz_eq.                                        (* at (i div n) n + i mod n = i *)
qed.

(* The nodes have n bytes. *)
lemma size_fnode (sig md ps : bytes) (a : adrs) (i k : int) : 0 <= k => size (fnode sig md ps a i k) = spx_n.
proof.
move=> hk; elim: k hk => [|k hk ih]. (* by induction on the height *)
- rewrite /fnode range_geq // /= /F Xmss.Wots.Hash.p_shake /= FIPS202_Bytes.size_shake256; smt(Xmss.Wots.p_n Xmss.Wots.Hash.spx_n_bounds). (* the leaf: SHAKE256 to n bytes *)
rewrite fnodeS // /fstep /H Xmss.Wots.Hash.p_shake /= FIPS202_Bytes.size_shake256; smt(Xmss.Wots.p_n Xmss.Wots.Hash.spx_n_bounds). (* a parent: also *)
qed.

(* Byte k of the nodes of height j of batch b: byte k mod n of the node of
   the tree of lane k / n. *)
op nd (sig md ps : bytes) (a : adrs) (b j k : int) : W8.t = nth W8.zero (fnode sig md ps a (tl b (k %/ spx_n)) j) (k %% spx_n).

(* The two children hashed at height j + 1 in lane l of batch b: the node of
   height j and its authentication node, in the order of the index. *)
op chl (sig md ps : bytes) (a : adrs) (b j l : int) : bytes =
  if (fidx md (tl b l) %/ 2 ^ j) %% 2 = 0
  then fnode sig md ps a (tl b l) j ++ fauth sig (tl b l) j
  else fauth sig (tl b l) j ++ fnode sig md ps a (tl b l) j.

(* Byte k of the leaf inputs of batch b: byte k mod n of the secret value of
   the tree of lane k / n. *)
op lf (sig : bytes) (b k : int) : W8.t = nth W8.zero sig (tl b (k %/ spx_n) * (spx_a + 1) * spx_n + k %% spx_n).

(* The batches of fors_pkfromsig: four trees at a time, a 4-way hash for the
   leaves, then one for each height. Lane l of batch b is tree tl b l. *)
lemma fors_pkfromsig_body_correct (_sig _md _ps : bytes) (_A : W32.t Array8.t) :
  hoare [ M.fors_pkfromsig :
       to_list sig_fors = _sig
    /\ to_list md = _md
    /\ to_list pkseed = _ps
    /\ adrs = _A
    ==>
       to_list res.`1 = fors_pkFromSig R.p _sig _md _ps (adrs_of _A) ].
proof.
proc. (* replace the procedure by its body *)
have hA := spx_a_bounds; have hK := spx_k_bounds; have hn := Xmss.Wots.Hash.spx_n_bounds. (* the bounds *)
seq 16 : (to_list sig_fors = _sig /\ to_list md = _md /\ to_list seed = _ps /\ adrs_s = _A
    /\ map W32.to_uint (to_list indices) = base_2b _md spx_a spx_k
    /\ (forall t q, 0 <= t < spx_k => 0 <= q < spx_n => roots.[t * spx_n + q] = nth W8.zero (fnode _sig _md _ps (adrs_of _A) t spx_a) q)
    /\ (forall t, 0 <= t < spx_k => size (fnode _sig _md _ps (adrs_of _A) t spx_a) = spx_n)). (* the k roots *)
- while (to_list sig_fors = _sig /\ to_list md = _md /\ to_list seed = _ps /\ adrs_s = _A
      /\ map W32.to_uint (to_list indices) = base_2b _md spx_a spx_k
      /\ 0 <= to_uint batch <= (spx_k + 3) %/ 4
      /\ (forall t q, 0 <= t < 4 * to_uint batch => 0 <= q < spx_n => roots.[t * spx_n + q] = nth W8.zero (fnode _sig _md _ps (adrs_of _A) (tl 0 t) spx_a) q)
      /\ (forall t, 0 <= t < 4 * to_uint batch => size (fnode _sig _md _ps (adrs_of _A) (tl 0 t) spx_a) = spx_n)). (* the batches: the roots of lanes t < 4 batch *)
  + exists* batch; elim* => bt. (* batch bt *)
    seq 3 : (to_list sig_fors = _sig /\ to_list md = _md /\ to_list seed = _ps /\ adrs_s = _A
        /\ map W32.to_uint (to_list indices) = base_2b _md spx_a spx_k
        /\ batch = bt /\ 0 <= to_uint bt < (spx_k + 3) %/ 4
        /\ (forall t q, 0 <= t < 4 * to_uint bt => 0 <= q < spx_n => roots.[t * spx_n + q] = nth W8.zero (fnode _sig _md _ps (adrs_of _A) (tl 0 t) spx_a) q)
        /\ (forall t, 0 <= t < 4 * to_uint bt => size (fnode _sig _md _ps (adrs_of _A) (tl 0 t) spx_a) = spx_n)
        /\ (forall l, 0 <= l < 4 => to_uint gidx.[l] = fx _md (tl (to_uint bt) l) /\ w67.[2 * l] = W32.zero /\ w67.[2 * l + 1] = gidx.[l])
        /\ (forall k, 0 <= k < 4 * spx_n => leaves_in.[k] = lf _sig (to_uint bt) k)). (* the leaf inputs and lane addresses *)
    * while (to_list sig_fors = _sig /\ to_list md = _md /\ to_list seed = _ps /\ adrs_s = _A
          /\ map W32.to_uint (to_list indices) = base_2b _md spx_a spx_k
          /\ batch = bt /\ 0 <= to_uint bt < (spx_k + 3) %/ 4
          /\ (forall t q, 0 <= t < 4 * to_uint bt => 0 <= q < spx_n => roots.[t * spx_n + q] = nth W8.zero (fnode _sig _md _ps (adrs_of _A) (tl 0 t) spx_a) q)
          /\ (forall t, 0 <= t < 4 * to_uint bt => size (fnode _sig _md _ps (adrs_of _A) (tl 0 t) spx_a) = spx_n)
          /\ 0 <= l <= 4
          /\ (forall l', 0 <= l' < l => to_uint gidx.[l'] = fx _md (tl (to_uint bt) l') /\ w67.[2 * l'] = W32.zero /\ w67.[2 * l' + 1] = gidx.[l'])
          /\ (forall k, 0 <= k < l * spx_n => leaves_in.[k] = lf _sig (to_uint bt) k)). (* lanes < l done *)
      - wp. (* the lane addresses *)
        while (to_list sig_fors = _sig /\ to_list md = _md /\ to_list seed = _ps /\ adrs_s = _A
            /\ map W32.to_uint (to_list indices) = base_2b _md spx_a spx_k
            /\ batch = bt /\ 0 <= to_uint bt < (spx_k + 3) %/ 4
            /\ (forall t q, 0 <= t < 4 * to_uint bt => 0 <= q < spx_n => roots.[t * spx_n + q] = nth W8.zero (fnode _sig _md _ps (adrs_of _A) (tl 0 t) spx_a) q)
            /\ (forall t, 0 <= t < 4 * to_uint bt => size (fnode _sig _md _ps (adrs_of _A) (tl 0 t) spx_a) = spx_n)
            /\ 0 <= l < 4
            /\ (forall l', 0 <= l' < l => to_uint gidx.[l'] = fx _md (tl (to_uint bt) l') /\ w67.[2 * l'] = W32.zero /\ w67.[2 * l' + 1] = gidx.[l'])
            /\ to_uint gidx.[l] = fx _md (tl (to_uint bt) l) /\ g = gidx.[l]
            /\ to_uint t = tl (to_uint bt) l /\ off = t * W64.of_int ((spx_a + 1) * spx_n)
            /\ inc = spx_n %/ 8 /\ 0 <= w <= inc
            /\ (forall k, 0 <= k < l * spx_n + 8 * w => leaves_in.[k] = lf _sig (to_uint bt) k)). (* words < w of lane l copied *)
        + auto => &hr [#] hsig hmd hseed hA_ hind hbt hb0 hb1 hroot hsz hl0 hl1 hprev hg hgE ht hoff hinc hw0 _ hlf hw /=. (* one word *)
          have h8 : 8 * (spx_n %/ 8) = spx_n by case: Xmss.Wots.Hash.spx_n_cases => [|[|]] ->. (* n is a multiple of 8 *)
          have htk : 0 <= to_uint t{hr} < spx_k by rewrite ht; apply tl_range; smt(). (* the tree index is in range *)
          do ! (split; 1: by smt()). (* the unchanged invariant parts *)
          move=> k [hk0 hk1]. (* a byte k *)
          have hlw : l{hr} * spx_n + 8 * w{hr} + 8 <= l{hr} * spx_n + spx_n by smt(). (* word w fits the lane *)
          have hl4 : l{hr} * spx_n + spx_n <= sk_bytes by rewrite /sk_bytes; smt(). (* lane l fits nodes *)
          rewrite (wr_sk leaves_in{hr}); 1..3: smt(). (* the written bytes *)
          case: (l{hr} * spx_n + 8 * w{hr} <= k < l{hr} * spx_n + 8 * w{hr} + 8) => hin; last by apply hlf; smt(). (* inside the word or not *)
          have [hs hse] := fors_sig_small. (* the signature size *)
          have hfit : (to_uint t{hr} + 1) * (spx_a + 1) * spx_n <= spx_k * (spx_a + 1) * spx_n by apply StdOrder.IntOrder.ler_wpmul2r; [smt() | apply StdOrder.IntOrder.ler_wpmul2r; smt()]. (* tree t fits the signature *)
          have hpos : 0 <= to_uint t{hr} * (spx_a + 1) * spx_n by apply StdOrder.IntOrder.mulr_ge0; [apply StdOrder.IntOrder.mulr_ge0 |]; smt(). (* its offset is >= 0 *)
          rewrite hoff off_leaf; 1,2: smt(). (* the offset value *)
          rewrite (rd_sig sig_fors{hr}); 1..3: smt(). (* the read bytes *)
          have e : k = l{hr} * spx_n + (k - l{hr} * spx_n) by ring. (* index arithmetic *)
          have hkd : k %/ spx_n = l{hr} by rewrite {1}e divzMDl 1:/# divz_small; smt(). (* the lane of the byte *)
          have hkm : k %% spx_n = k - l{hr} * spx_n by rewrite {1}e modzMDl modz_small; smt(). (* its offset in the lane *)
          rewrite /lf hkd hkm -ht -hsig /Array_fors_sig.to_list nth_mkseq /=; smt(). (* the byte *)
        auto => &hr [#] hsig hmd hseed hA_ hind -> hb0 hb1 hroot hsz hl0 _ hprev hlf hl4 /=. (* name the invariant *)
        have hb9 : to_uint bt < 9 by smt(). (* a bound *)
        rewrite tl_word //. (* simplify *)
        have htl := tl_range (to_uint bt) l{hr} _ _; 1,2: smt(). (* the tree index is in range *)
        pose T := if W64.of_int (spx_k - 1) \ult bt * W64.of_int 4 + W64.of_int l{hr} then W64.of_int (spx_k - 1) else bt * W64.of_int 4 + W64.of_int l{hr}. (* an abbreviation *)
        pose G := (truncateu32 T `<<` W8.of_int spx_a) + indices{hr}.[tl (to_uint bt) l{hr}]. (* the leaf index word *)
        have hT : to_uint T = tl (to_uint bt) l{hr} by rewrite /T tl_word. (* the tree index word *)
        have hmds : size _md = md_len by rewrite -hmd Array_md_len.size_to_list. (* the digest length *)
        have hix : to_uint indices{hr}.[tl (to_uint bt) l{hr}] = fidx _md (tl (to_uint bt) l{hr}) by apply idx_word. (* a bound *)
        have hfr := fidx_range _md (tl (to_uint bt) l{hr}) hmds htl. (* a fact *)
        have hG : to_uint G = fx _md (tl (to_uint bt) l{hr}) by rewrite /G leaf_idx 1:/# 1:/# hix hT /fx. (* the leaf index *)
        have hpg : forall l', 0 <= l' < 4 => gidx{hr}.[l{hr} <- G].[l'] = if l' = l{hr} then G else gidx{hr}.[l'] by move=> l' hl'; rewrite Array4.get_setE 1:/#. (* the updated entries *)
        split; 1: by do ! (split; 1: by smt()); exact hlf. (* the unchanged invariant parts *)
        move=> li w0 hw [#] _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ hw0 hw1 hli. (* the loop exit *)
        have h8 : 8 * (spx_n %/ 8) = spx_n by case: Xmss.Wots.Hash.spx_n_cases => [|[|]] ->. (* n is a multiple of 8 *)
        do 5! (split; 1: done). (* the unchanged invariant parts *)
        split; 1: smt(). (* the easy part *)
        split; 1: exact hroot. (* the invariant parts *)
        split; 1: exact hsz. (* the invariant parts *)
        split; 1: smt(). (* the easy part *)
        split; last by move=> k hk; apply hli; smt(). (* the invariant parts *)
        move=> l' hl'; rewrite hpg 1:/#. (* a lane l' *)
        rewrite !Array8.get_setE 1..4:/#. (* the updated entries *)
        case: (l' = l{hr}) => hll; 1: smt(). (* the new lane or an old one *)
        have := hprev l' _; 1: smt(). (* earlier lanes *)
        smt(). (* arithmetic *)
      auto => &hr [#] -> hsig hmd hseed hA_ hind hb0 _ hroot hsz hlt /=. (* name the invariant *)
      have hnb : (spx_k + 4 - 1) %/ 4 * 4 %/ 4 = (spx_k + 3) %/ 4 by rewrite mulzK. (* a bound *)
      move: hlt; rewrite hnb W64.ultE W64.of_uintK modz_small; 1: smt(). (* simplify the hypothesis *)
      move=> hlt. (* introduce *)
      split; 1: smt(). (* the easy part *)
      move=> gi l0 li w6 hl0 [#] _ _ _ _ _ _ _ _ _ _ hl4 hgi hli. (* introduce *)
      do 9! (split; 1: smt()). (* the unchanged invariant parts *)
      move=> k hk; apply hli; smt(). (* by the invariant *)
    seq 1 : (to_list sig_fors = _sig /\ to_list md = _md /\ to_list seed = _ps /\ adrs_s = _A
        /\ map W32.to_uint (to_list indices) = base_2b _md spx_a spx_k
        /\ batch = bt /\ 0 <= to_uint bt < (spx_k + 3) %/ 4
        /\ (forall t q, 0 <= t < 4 * to_uint bt => 0 <= q < spx_n => roots.[t * spx_n + q] = nth W8.zero (fnode _sig _md _ps (adrs_of _A) (tl 0 t) spx_a) q)
        /\ (forall t, 0 <= t < 4 * to_uint bt => size (fnode _sig _md _ps (adrs_of _A) (tl 0 t) spx_a) = spx_n)
        /\ (forall l, 0 <= l < 4 => to_uint gidx.[l] = fx _md (tl (to_uint bt) l))
        /\ (forall k, 0 <= k < 4 * spx_n => leaves.[k] = nd _sig _md _ps (adrs_of _A) (to_uint bt) 0 k)). (* the leaves *)
    * ecall (Xmss.Wots.Hash.thash_x4_wrap_correct _ps _A w67 leaves_in). (* the 4-way F (HashT) *)
      auto => &hr [#] hsig hmd hseed hA_ hind hbt hb0 hb1 hroot hsz hgw hlf. (* name the invariant *)
      rewrite hseed hA_ /=. (* simplify *)
      move=> lv hlv. (* introduce *)
      do ! (split; 1: by smt()). (* the unchanged invariant parts *)
      move=> k hk. (* a byte k *)
      have hl : 0 <= k %/ spx_n < 4 by split; [smt(divz_ge0) | move=> _; rewrite ltz_divLR /#]. (* the lane of byte k *)
      have hq : 0 <= k %% spx_n < spx_n by smt(). (* a bound *)
      have [hg [hw6 hw7]] := hgw (k %/ spx_n) hl. (* the lane address *)
      have := hlv (k %/ spx_n) hl. (* the lane hash *)
      rewrite /Xmss.Wots.Hash.lane_adrs hw6 hw7 AdrsProps.adrs_of_chain_hash hg /= => hlane. (* simplify *)
      have -> : lv.[k] = nth W8.zero (Xmss.Wots.Hash.lane lv (k %/ spx_n)) (k %% spx_n) by rewrite /Xmss.Wots.Hash.lane nth_mkseq // /= -divz_eq. (* the byte *)
      rewrite hlane /nd /fnode range_geq //=. (* simplify *)
      congr; congr. (* the same hash inputs *)
      have hss : size _sig = fors_sig by rewrite -hsig Array_fors_sig.size_to_list. (* the signature length *)
      have [hs hse] := fors_sig_small. (* the signature size *)
      have htk := tl_range (to_uint bt) (k %/ spx_n) _ _; 1,2: smt(). (* the tree index is in range *)
      pose tt := tl (to_uint bt) (k %/ spx_n). (* an abbreviation *)
      have hfit : (tt + 1) * (spx_a + 1) * spx_n <= spx_k * (spx_a + 1) * spx_n by apply StdOrder.IntOrder.ler_wpmul2r; [smt() | apply StdOrder.IntOrder.ler_wpmul2r; smt()]. (* tree t fits the signature *)
      have hpos : 0 <= tt * (spx_a + 1) * spx_n by apply StdOrder.IntOrder.mulr_ge0; [apply StdOrder.IntOrder.mulr_ge0 |]; smt(). (* its offset is >= 0 *)
      apply (eq_from_nth W8.zero). (* bytewise *)
      - rewrite /Xmss.Wots.Hash.lane size_mkseq /fsk /slice size_take 1:/# size_drop 1:/#; smt(). (* the sizes *)
      move=> i; rewrite /Xmss.Wots.Hash.lane size_mkseq => hi. (* the sizes *)
      rewrite nth_mkseq 1:/# /= hlf; 1: smt(). (* the byte *)
      rewrite /lf divzMDl 1:/# (divz_small i) 1:/# modzMDl (modz_small i) 1:/# /=. (* simplify *)
      by rewrite /fsk /slice nth_take 1,2:/# nth_drop 1,2:/#. (* the byte *)
    seq 3 : (to_list sig_fors = _sig /\ to_list md = _md /\ to_list seed = _ps /\ adrs_s = _A
        /\ map W32.to_uint (to_list indices) = base_2b _md spx_a spx_k
        /\ batch = bt /\ 0 <= to_uint bt < (spx_k + 3) %/ 4
        /\ (forall t q, 0 <= t < 4 * to_uint bt => 0 <= q < spx_n => roots.[t * spx_n + q] = nth W8.zero (fnode _sig _md _ps (adrs_of _A) (tl 0 t) spx_a) q)
        /\ (forall t, 0 <= t < 4 * to_uint bt => size (fnode _sig _md _ps (adrs_of _A) (tl 0 t) spx_a) = spx_n)
        /\ (forall l, 0 <= l < 4 => to_uint gidx.[l] = fx _md (tl (to_uint bt) l))
        /\ (forall k, 0 <= k < 4 * spx_n => nodes.[k] = nd _sig _md _ps (adrs_of _A) (to_uint bt) 0 k)). (* the leaves copied to the nodes *)
    * while (to_list sig_fors = _sig /\ to_list md = _md /\ to_list seed = _ps /\ adrs_s = _A
          /\ map W32.to_uint (to_list indices) = base_2b _md spx_a spx_k
          /\ batch = bt /\ 0 <= to_uint bt < (spx_k + 3) %/ 4
          /\ (forall t q, 0 <= t < 4 * to_uint bt => 0 <= q < spx_n => roots.[t * spx_n + q] = nth W8.zero (fnode _sig _md _ps (adrs_of _A) (tl 0 t) spx_a) q)
          /\ (forall t, 0 <= t < 4 * to_uint bt => size (fnode _sig _md _ps (adrs_of _A) (tl 0 t) spx_a) = spx_n)
          /\ (forall l, 0 <= l < 4 => to_uint gidx.[l] = fx _md (tl (to_uint bt) l))
          /\ (forall k, 0 <= k < 4 * spx_n => leaves.[k] = nd _sig _md _ps (adrs_of _A) (to_uint bt) 0 k)
          /\ 0 <= l <= 4
          /\ (forall k, 0 <= k < l * spx_n => nodes.[k] = nd _sig _md _ps (adrs_of _A) (to_uint bt) 0 k)). (* lanes < l copied *)
      - wp. (* the straight-line code *)
        while (to_list sig_fors = _sig /\ to_list md = _md /\ to_list seed = _ps /\ adrs_s = _A
            /\ map W32.to_uint (to_list indices) = base_2b _md spx_a spx_k
            /\ batch = bt /\ 0 <= to_uint bt < (spx_k + 3) %/ 4
            /\ (forall t q, 0 <= t < 4 * to_uint bt => 0 <= q < spx_n => roots.[t * spx_n + q] = nth W8.zero (fnode _sig _md _ps (adrs_of _A) (tl 0 t) spx_a) q)
            /\ (forall t, 0 <= t < 4 * to_uint bt => size (fnode _sig _md _ps (adrs_of _A) (tl 0 t) spx_a) = spx_n)
            /\ (forall l, 0 <= l < 4 => to_uint gidx.[l] = fx _md (tl (to_uint bt) l))
            /\ (forall k, 0 <= k < 4 * spx_n => leaves.[k] = nd _sig _md _ps (adrs_of _A) (to_uint bt) 0 k)
            /\ 0 <= l < 4 /\ inc = spx_n %/ 8 /\ 0 <= w <= inc
            /\ (forall k, 0 <= k < l * spx_n + 8 * w => nodes.[k] = nd _sig _md _ps (adrs_of _A) (to_uint bt) 0 k)). (* words < w copied *)
        + auto => &hr [#] hsig hmd hseed hA_ hind hbt hb0 hb1 hroot hsz hgi hlv hl0 hl1 hinc hw0 _ hnd hw /=. (* name the invariant *)
          have h8 : 8 * (spx_n %/ 8) = spx_n by case: Xmss.Wots.Hash.spx_n_cases => [|[|]] ->. (* n is a multiple of 8 *)
          do ! (split; 1: by smt()). (* the unchanged invariant parts *)
          move=> k [hk0 hk1]. (* a byte k *)
          have hl4 : l{hr} * spx_n + spx_n <= sk_bytes by rewrite /sk_bytes; smt(). (* lane l fits nodes *)
          rewrite (wr_sk nodes{hr}); 1..3: smt(). (* the written bytes *)
          case: (l{hr} * spx_n + 8 * w{hr} <= k < l{hr} * spx_n + 8 * w{hr} + 8) => hin; last by apply hnd; smt(). (* inside the word or not *)
          by rewrite (rd_sk leaves{hr}) 1..3:/# hlv /#. (* the read bytes *)
        auto => &hr [#] hsig hmd hseed hA_ hind hbt hb0 hb1 hroot hsz hgi hlv hl0 _ hnd hl4 /=. (* name the invariant *)
        have h8 : 8 * (spx_n %/ 8) = spx_n by case: Xmss.Wots.Hash.spx_n_cases => [|[|]] ->. (* n is a multiple of 8 *)
        split; 1: smt(). (* the easy part *)
        move=> nn w0 hw [#] _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ hw1 hnn. (* the loop exit *)
        do ! (split; 1: by smt()). (* the unchanged invariant parts *)
        move=> k hk; apply hnn; smt(). (* by the invariant *)
      auto => &hr [#] hsig hmd hseed hA_ hind hbt hb0 hb1 hroot hsz hgi hlv /=. (* name the invariant *)
      split; 1: smt(). (* the easy part *)
      move=> l0 nn hl [#] _ _ _ _ _ _ _ _ _ _ _ _ hl0 hl4 hnd. (* the loop exit *)
      do ! (split; 1: by smt()). (* the unchanged invariant parts *)
      move=> k hk; apply hnd; smt(). (* by the invariant *)
    seq 2 : (to_list sig_fors = _sig /\ to_list md = _md /\ to_list seed = _ps /\ adrs_s = _A
        /\ map W32.to_uint (to_list indices) = base_2b _md spx_a spx_k
        /\ batch = bt /\ 0 <= to_uint bt < (spx_k + 3) %/ 4
        /\ (forall t q, 0 <= t < 4 * to_uint bt => 0 <= q < spx_n => roots.[t * spx_n + q] = nth W8.zero (fnode _sig _md _ps (adrs_of _A) (tl 0 t) spx_a) q)
        /\ (forall t, 0 <= t < 4 * to_uint bt => size (fnode _sig _md _ps (adrs_of _A) (tl 0 t) spx_a) = spx_n)
        /\ (forall k, 0 <= k < 4 * spx_n => nodes.[k] = nd _sig _md _ps (adrs_of _A) (to_uint bt) spx_a k)). (* the roots of the batch *)
    * while (to_list sig_fors = _sig /\ to_list md = _md /\ to_list seed = _ps /\ adrs_s = _A
          /\ map W32.to_uint (to_list indices) = base_2b _md spx_a spx_k
          /\ batch = bt /\ 0 <= to_uint bt < (spx_k + 3) %/ 4
          /\ (forall t q, 0 <= t < 4 * to_uint bt => 0 <= q < spx_n => roots.[t * spx_n + q] = nth W8.zero (fnode _sig _md _ps (adrs_of _A) (tl 0 t) spx_a) q)
          /\ (forall t, 0 <= t < 4 * to_uint bt => size (fnode _sig _md _ps (adrs_of _A) (tl 0 t) spx_a) = spx_n)
          /\ (forall l, 0 <= l < 4 => to_uint gidx.[l] = fx _md (tl (to_uint bt) l))
          /\ 0 <= to_uint j <= spx_a
          /\ (forall k, 0 <= k < 4 * spx_n => nodes.[k] = nd _sig _md _ps (adrs_of _A) (to_uint bt) (to_uint j) k)). (* heights < j done *)
      - exists* j; elim* => jj. (* height jj *)
        seq 5 : (to_list sig_fors = _sig /\ to_list md = _md /\ to_list seed = _ps /\ adrs_s = _A
            /\ map W32.to_uint (to_list indices) = base_2b _md spx_a spx_k
            /\ batch = bt /\ 0 <= to_uint bt < (spx_k + 3) %/ 4
            /\ (forall t q, 0 <= t < 4 * to_uint bt => 0 <= q < spx_n => roots.[t * spx_n + q] = nth W8.zero (fnode _sig _md _ps (adrs_of _A) (tl 0 t) spx_a) q)
            /\ (forall t, 0 <= t < 4 * to_uint bt => size (fnode _sig _md _ps (adrs_of _A) (tl 0 t) spx_a) = spx_n)
            /\ (forall l, 0 <= l < 4 => to_uint gidx.[l] = fx _md (tl (to_uint bt) l))
            /\ j = jj /\ to_uint jj < spx_a
            /\ (forall k, 0 <= k < 4 * spx_n => nodes.[k] = nd _sig _md _ps (adrs_of _A) (to_uint bt) (to_uint jj) k)
            /\ (forall c, 0 <= c < 8 * spx_n => children.[c] = nth W8.zero (chl _sig _md _ps (adrs_of _A) (to_uint bt) (to_uint jj) (c %/ (2 * spx_n))) (c %% (2 * spx_n)))
            /\ (forall l, 0 <= l < 4 => w67.[2 * l] = jj + W32.one /\ to_uint w67.[2 * l + 1] = fx _md (tl (to_uint bt) l) %/ 2 ^ (to_uint jj + 1))). (* the children and lane addresses of height jj + 1 *)
        + while (to_list sig_fors = _sig /\ to_list md = _md /\ to_list seed = _ps /\ adrs_s = _A
            /\ map W32.to_uint (to_list indices) = base_2b _md spx_a spx_k
            /\ batch = bt /\ 0 <= to_uint bt < (spx_k + 3) %/ 4
            /\ (forall t q, 0 <= t < 4 * to_uint bt => 0 <= q < spx_n => roots.[t * spx_n + q] = nth W8.zero (fnode _sig _md _ps (adrs_of _A) (tl 0 t) spx_a) q)
            /\ (forall t, 0 <= t < 4 * to_uint bt => size (fnode _sig _md _ps (adrs_of _A) (tl 0 t) spx_a) = spx_n)
            /\ (forall l, 0 <= l < 4 => to_uint gidx.[l] = fx _md (tl (to_uint bt) l))
            /\ j = jj /\ to_uint jj < spx_a
            /\ (forall k, 0 <= k < 4 * spx_n => nodes.[k] = nd _sig _md _ps (adrs_of _A) (to_uint bt) (to_uint jj) k)
            /\ h_0 = jj + W32.one
            /\ 0 <= l <= 4
            /\ (forall c, 0 <= c < l * (2 * spx_n) => children.[c] = nth W8.zero (chl _sig _md _ps (adrs_of _A) (to_uint bt) (to_uint jj) (c %/ (2 * spx_n))) (c %% (2 * spx_n)))
            /\ (forall l', 0 <= l' < l => w67.[2 * l'] = jj + W32.one /\ to_uint w67.[2 * l' + 1] = fx _md (tl (to_uint bt) l') %/ 2 ^ (to_uint jj + 1))). (* the lane loop: lanes < l done *)
          - wp. (* the straight-line code *)
            while (to_list sig_fors = _sig /\ to_list md = _md /\ to_list seed = _ps /\ adrs_s = _A
              /\ map W32.to_uint (to_list indices) = base_2b _md spx_a spx_k
              /\ batch = bt /\ 0 <= to_uint bt < (spx_k + 3) %/ 4
              /\ (forall t q, 0 <= t < 4 * to_uint bt => 0 <= q < spx_n => roots.[t * spx_n + q] = nth W8.zero (fnode _sig _md _ps (adrs_of _A) (tl 0 t) spx_a) q)
              /\ (forall t, 0 <= t < 4 * to_uint bt => size (fnode _sig _md _ps (adrs_of _A) (tl 0 t) spx_a) = spx_n)
              /\ (forall l, 0 <= l < 4 => to_uint gidx.[l] = fx _md (tl (to_uint bt) l))
              /\ j = jj /\ to_uint jj < spx_a
              /\ (forall k, 0 <= k < 4 * spx_n => nodes.[k] = nd _sig _md _ps (adrs_of _A) (to_uint bt) (to_uint jj) k)
              /\ h_0 = jj + W32.one
              /\ 0 <= l < 4
              /\ (forall c, 0 <= c < l * (2 * spx_n) => children.[c] = nth W8.zero (chl _sig _md _ps (adrs_of _A) (to_uint bt) (to_uint jj) (c %/ (2 * spx_n))) (c %% (2 * spx_n)))
              /\ (forall l', 0 <= l' < l => w67.[2 * l'] = jj + W32.one /\ to_uint w67.[2 * l' + 1] = fx _md (tl (to_uint bt) l') %/ 2 ^ (to_uint jj + 1))
              /\ to_uint t = tl (to_uint bt) l /\ off = t * W64.of_int ((spx_a + 1) * spx_n) + W64.of_int spx_n + zeroextu64 jj * W64.of_int spx_n
              /\ g = gidx.[l] /\ js = truncateu8 jj /\ to_uint bit = fidx _md (tl (to_uint bt) l) %/ 2 ^ to_uint jj %% 2
              /\ inc = spx_n %/ 8 /\ 0 <= w <= inc
              /\ (forall q, 0 <= q < spx_n => children.[2 * l * spx_n + q] = (if q < 8 * w /\ bit <> W32.zero then nth W8.zero _sig ((to_uint t * (spx_a + 1) + 1 + to_uint jj) * spx_n + q) else nd _sig _md _ps (adrs_of _A) (to_uint bt) (to_uint jj) (l * spx_n + q)) /\ children.[(2 * l + 1) * spx_n + q] = (if q < 8 * w /\ bit <> W32.zero then nd _sig _md _ps (adrs_of _A) (to_uint bt) (to_uint jj) (l * spx_n + q) else nth W8.zero _sig ((to_uint t * (spx_a + 1) + 1 + to_uint jj) * spx_n + q)))). (* the select loop: lane l swapped up to word w *)
            * auto => &hr [#] hsig hmd hseed hA_ hind hbt hb0 hb1 hroot hsz hgi hj hja hnd hh hl0 hl1 hch hw67 ht hoff hg hjs hbit hinc hw0 _ hcw hw /=. (* name the invariant *)
              have h8 : 8 * (spx_n %/ 8) = spx_n by case: Xmss.Wots.Hash.spx_n_cases => [|[|]] ->. (* n is a multiple of 8 *)
              have hL2 : (2 * l{hr} + 2) * spx_n <= lanes2_bytes by rewrite /lanes2_bytes; apply StdOrder.IntOrder.ler_wpmul2r; smt(). (* lane l fits children *)
              have hL1 : (l{hr} + 1) * spx_n <= sk_bytes by rewrite /sk_bytes; apply StdOrder.IntOrder.ler_wpmul2r; smt(). (* lane l fits nodes *)
              have hl0n : 0 <= l{hr} * spx_n by apply StdOrder.IntOrder.mulr_ge0; smt(). (* the lane offset is >= 0 *)
              pose C1 := Array_lanes2_bytes.init (WArray_lanes2_bytes.get8 (WArray_lanes2_bytes.set64_direct (WArray_lanes2_bytes.init8 (Array_lanes2_bytes."_.[_]" children{hr})) (2 * l{hr} * spx_n + 8 * w{hr}) _)). (* the first store *)
              pose C2 := Array_lanes2_bytes.init (WArray_lanes2_bytes.get8 (WArray_lanes2_bytes.set64_direct (WArray_lanes2_bytes.init8 (Array_lanes2_bytes."_.[_]" C1)) ((2 * l{hr} + 1) * spx_n + 8 * w{hr}) _)). (* the second store *)
              have hw8 : 8 * w{hr} + 8 <= spx_n by smt(). (* word w fits the lane *)
              have hC1 : forall k, 0 <= k < lanes2_bytes => C1.[k] = if 2 * l{hr} * spx_n + 8 * w{hr} <= k < 2 * l{hr} * spx_n + 8 * w{hr} + 8 then (if bit{hr} <> W32.zero then children{hr}.[(2 * l{hr} + 1) * spx_n + 8 * w{hr} + (k - (2 * l{hr} * spx_n + 8 * w{hr}))] else children{hr}.[k]) else children{hr}.[k]. (* the bytes after the first store *)
              - move=> k hk; rewrite /C1 (wr_l2 children{hr}) 1..3:/#. (* the written bytes *)
                case: (2 * l{hr} * spx_n + 8 * w{hr} <= k < 2 * l{hr} * spx_n + 8 * w{hr} + 8) => // hk8. (* inside the word or not *)
                case: (bit{hr} <> W32.zero) => hb /=. (* swapped or not *)
                + by rewrite (rd_l2 children{hr}) 1..3:/#. (* the read bytes *)
                by rewrite (rd_l2 children{hr}) 1..3:/#; congr; ring. (* the read bytes *)
              have hC2 : forall k, 0 <= k < lanes2_bytes => C2.[k] = if (2 * l{hr} + 1) * spx_n + 8 * w{hr} <= k < (2 * l{hr} + 1) * spx_n + 8 * w{hr} + 8 then (if bit{hr} <> W32.zero then nodes{hr}.[l{hr} * spx_n + 8 * w{hr} + (k - ((2 * l{hr} + 1) * spx_n + 8 * w{hr}))] else C1.[k]) else C1.[k]. (* the bytes after the second store *)
              - move=> k hk; rewrite /C2 (wr_l2 C1) 1..3:/#. (* the written bytes *)
                case: ((2 * l{hr} + 1) * spx_n + 8 * w{hr} <= k < (2 * l{hr} + 1) * spx_n + 8 * w{hr} + 8) => // hk8. (* inside the word or not *)
                case: (bit{hr} <> W32.zero) => hb /=. (* swapped or not *)
                + by rewrite (rd_sk nodes{hr}) 1..3:/#. (* the read bytes *)
                by rewrite (rd_l2 C1) 1..3:/#; congr; ring. (* the read bytes *)
              do 15! (split; 1: by smt()). (* the unchanged invariant parts *)
              split. (* two parts *)
              - move=> c hc; rewrite hC2 1:/# hC1 1:/#; smt(). (* unfold both stores *)
              do 8! (split; 1: by smt()). (* the unchanged invariant parts *)
              move=> q hq; have [h1 h2] := hcw q hq; have hn1 := hnd (l{hr} * spx_n + q) _; 1: smt(). (* the invariant at q *)
              rewrite hC2 1:/# hC1 1:/# hC2 1:/# hC1 1:/#. (* unfold both stores *)
              smt(). (* arithmetic *)
            wp. (* the straight-line code *)
            while (to_list sig_fors = _sig /\ to_list md = _md /\ to_list seed = _ps /\ adrs_s = _A
              /\ map W32.to_uint (to_list indices) = base_2b _md spx_a spx_k
              /\ batch = bt /\ 0 <= to_uint bt < (spx_k + 3) %/ 4
              /\ (forall t q, 0 <= t < 4 * to_uint bt => 0 <= q < spx_n => roots.[t * spx_n + q] = nth W8.zero (fnode _sig _md _ps (adrs_of _A) (tl 0 t) spx_a) q)
              /\ (forall t, 0 <= t < 4 * to_uint bt => size (fnode _sig _md _ps (adrs_of _A) (tl 0 t) spx_a) = spx_n)
              /\ (forall l, 0 <= l < 4 => to_uint gidx.[l] = fx _md (tl (to_uint bt) l))
              /\ j = jj /\ to_uint jj < spx_a
              /\ (forall k, 0 <= k < 4 * spx_n => nodes.[k] = nd _sig _md _ps (adrs_of _A) (to_uint bt) (to_uint jj) k)
              /\ h_0 = jj + W32.one
              /\ 0 <= l < 4
              /\ (forall c, 0 <= c < l * (2 * spx_n) => children.[c] = nth W8.zero (chl _sig _md _ps (adrs_of _A) (to_uint bt) (to_uint jj) (c %/ (2 * spx_n))) (c %% (2 * spx_n)))
              /\ (forall l', 0 <= l' < l => w67.[2 * l'] = jj + W32.one /\ to_uint w67.[2 * l' + 1] = fx _md (tl (to_uint bt) l') %/ 2 ^ (to_uint jj + 1))
              /\ to_uint t = tl (to_uint bt) l /\ off = t * W64.of_int ((spx_a + 1) * spx_n) + W64.of_int spx_n + zeroextu64 jj * W64.of_int spx_n
              /\ g = gidx.[l] /\ js = truncateu8 jj /\ to_uint bit = fidx _md (tl (to_uint bt) l) %/ 2 ^ to_uint jj %% 2
              /\ inc = spx_n %/ 8 /\ 0 <= w <= inc
              /\ (forall q, 0 <= q < 8 * w => children.[2 * l * spx_n + q] = nd _sig _md _ps (adrs_of _A) (to_uint bt) (to_uint jj) (l * spx_n + q) /\ children.[(2 * l + 1) * spx_n + q] = nth W8.zero _sig ((to_uint t * (spx_a + 1) + 1 + to_uint jj) * spx_n + q))). (* the copy loop: words < w copied *)
            * auto => &hr [#] hsig hmd hseed hA_ hind hbt hb0 hb1 hroot hsz hgi hj hja hnd hh hl0 hl1 hch hw67 ht hoff hg hjs hbit hinc hw0 _ hcw hw /=. (* name the invariant *)
              have h8 : 8 * (spx_n %/ 8) = spx_n by case: Xmss.Wots.Hash.spx_n_cases => [|[|]] ->. (* n is a multiple of 8 *)
              have htk : 0 <= to_uint t{hr} < spx_k by rewrite ht; apply tl_range; smt(). (* the tree index is in range *)
              have hL2 : (2 * l{hr} + 2) * spx_n <= lanes2_bytes by rewrite /lanes2_bytes; apply StdOrder.IntOrder.ler_wpmul2r; smt(). (* lane l fits children *)
              have hL1 : (l{hr} + 1) * spx_n <= sk_bytes by rewrite /sk_bytes; apply StdOrder.IntOrder.ler_wpmul2r; smt(). (* lane l fits nodes *)
              have hl0n : 0 <= l{hr} * spx_n by apply StdOrder.IntOrder.mulr_ge0; smt(). (* the lane offset is >= 0 *)
              have hw8 : 8 * w{hr} + 8 <= spx_n by smt(). (* word w fits the lane *)
              have [hs hse] := fors_sig_small. (* the signature size *)
              have hfit : (to_uint t{hr} + 1) * (spx_a + 1) * spx_n <= spx_k * (spx_a + 1) * spx_n by apply StdOrder.IntOrder.ler_wpmul2r; [smt() | apply StdOrder.IntOrder.ler_wpmul2r; smt()]. (* tree t fits the signature *)
              have hpos : 0 <= to_uint t{hr} * (spx_a + 1) * spx_n by apply StdOrder.IntOrder.mulr_ge0; [apply StdOrder.IntOrder.mulr_ge0 |]; smt(). (* its offset is >= 0 *)
              have hjn : (to_uint jj + 2) * spx_n <= (spx_a + 1) * spx_n by apply StdOrder.IntOrder.ler_wpmul2r; smt(). (* auth node jj fits the tree *)
              have hj0 := W32.to_uint_cmp jj. (* jj is a word *)
              have hj1n : 0 <= (to_uint jj + 1) * spx_n by apply StdOrder.IntOrder.mulr_ge0; smt(). (* its offset is >= 0 *)
              have eA : (to_uint t{hr} * (spx_a + 1) + 1 + to_uint jj) * spx_n = to_uint t{hr} * (spx_a + 1) * spx_n + (to_uint jj + 1) * spx_n by ring. (* index arithmetic *)
              have eF : (to_uint t{hr} + 1) * (spx_a + 1) * spx_n = to_uint t{hr} * (spx_a + 1) * spx_n + (spx_a + 1) * spx_n by ring. (* index arithmetic *)
              have eJ : (to_uint jj + 2) * spx_n = (to_uint jj + 1) * spx_n + spx_n by ring. (* index arithmetic *)
              have hsg : forall i, 0 <= i < fors_sig => nth W8.zero _sig i = sig_fors{hr}.[i] by move=> i hi; rewrite -hsig /Array_fors_sig.to_list nth_mkseq. (* signature bytes *)
              rewrite hoff off_auth; 1..3: smt(). (* the offset value *)
              pose D1 := Array_lanes2_bytes.init (WArray_lanes2_bytes.get8 (WArray_lanes2_bytes.set64_direct (WArray_lanes2_bytes.init8 (Array_lanes2_bytes."_.[_]" children{hr})) (2 * l{hr} * spx_n + 8 * w{hr}) _)). (* the first store *)
              pose D2 := Array_lanes2_bytes.init (WArray_lanes2_bytes.get8 (WArray_lanes2_bytes.set64_direct (WArray_lanes2_bytes.init8 (Array_lanes2_bytes."_.[_]" D1)) ((2 * l{hr} + 1) * spx_n + 8 * w{hr}) _)). (* the second store *)
              have hD1 : forall k, 0 <= k < lanes2_bytes => D1.[k] = if 2 * l{hr} * spx_n + 8 * w{hr} <= k < 2 * l{hr} * spx_n + 8 * w{hr} + 8 then nodes{hr}.[l{hr} * spx_n + 8 * w{hr} + (k - (2 * l{hr} * spx_n + 8 * w{hr}))] else children{hr}.[k]. (* the bytes after the first store *)
              - move=> k hk; rewrite /D1 (wr_l2 children{hr}) 1..3:/#. (* the written bytes *)
                case: (2 * l{hr} * spx_n + 8 * w{hr} <= k < 2 * l{hr} * spx_n + 8 * w{hr} + 8) => // hk8. (* inside the word or not *)
                by rewrite (rd_sk nodes{hr}) 1..3:/#. (* the read bytes *)
              have hD2 : forall k, 0 <= k < lanes2_bytes => D2.[k] = if (2 * l{hr} + 1) * spx_n + 8 * w{hr} <= k < (2 * l{hr} + 1) * spx_n + 8 * w{hr} + 8 then nth W8.zero _sig ((to_uint t{hr} * (spx_a + 1) + 1 + to_uint jj) * spx_n + 8 * w{hr} + (k - ((2 * l{hr} + 1) * spx_n + 8 * w{hr}))) else D1.[k]. (* the bytes after the second store *)
              - move=> k hk; rewrite /D2 (wr_l2 D1) 1..3:/#. (* the written bytes *)
                case: ((2 * l{hr} + 1) * spx_n + 8 * w{hr} <= k < (2 * l{hr} + 1) * spx_n + 8 * w{hr} + 8) => // hk8. (* inside the word or not *)
                rewrite (rd_sig sig_fors{hr}) 1..3:/# hsg //. (* the read bytes *)
                smt(). (* arithmetic *)
              do 15! (split; 1: by smt()). (* the unchanged invariant parts *)
              split. (* two parts *)
              - move=> c hc; rewrite hD2 1:/# hD1 1:/#; smt(). (* unfold both stores *)
              do 8! (split; 1: by smt()). (* the unchanged invariant parts *)
              move=> q hq. (* a byte q *)
              case: (q < 8 * w{hr}) => hqw. (* copied already or not *)
              - have [h1 h2] := hcw q _; 1: smt(). (* the invariant at q *)
                rewrite hD2 1:/# hD1 1:/# hD2 1:/# hD1 1:/#. (* unfold both stores *)
                smt(). (* arithmetic *)
              have hn1 := hnd (l{hr} * spx_n + q) _; 1: smt(). (* the node byte *)
              rewrite hD2 1:/# hD1 1:/# hD2 1:/# hD1 1:/#. (* unfold both stores *)
              smt(). (* arithmetic *)
            auto => &hr [#] hsig hmd hseed hA_ hind hbt hb0 hb1 hroot hsz hgi hj hja hnd hh hl0 hl1 hch hw67 hl4 /=. (* name the invariant *)
            rewrite hj. (* simplify *)
            have hj0 := W32.to_uint_cmp jj. (* jj is a word *)
            have h8 : 8 * (spx_n %/ 8) = spx_n by case: Xmss.Wots.Hash.spx_n_cases => [|[|]] ->. (* n is a multiple of 8 *)
            have hT := tl_word batch{hr} l{hr} _ _; 1,2: smt(). (* the tree index word *)
            have hB : to_uint ((SHR_32 gidx{hr}.[l{hr}] (truncateu8 jj)).`6 `&` W32.one) = fidx _md (tl (to_uint bt) l{hr}) %/ 2 ^ to_uint jj %% 2. (* the path bit *)
            - have := bit_word gidx{hr}.[l{hr}] jj _; 1: smt(). (* the shift *)
              by rewrite hgi 1:/# fx_par 1:/# => <-. (* close *)
            have hG : to_uint ((SHR_32 gidx{hr}.[l{hr}] (truncateu8 jj)).`6 `>>` W8.one) = fx _md (tl (to_uint bt) l{hr}) %/ 2 ^ (to_uint jj + 1). (* the next node index *)
            - have := shr_next gidx{hr}.[l{hr}] jj _; 1: smt(). (* the shift *)
              by rewrite hgi 1:/# => <-. (* close *)
            move: hT; rewrite hbt => hT. (* simplify the hypothesis *)
            pose B := (SHR_32 gidx{hr}.[l{hr}] (truncateu8 jj)).`6 `&` W32.one. (* an abbreviation *)
            split; 1: smt(). (* the easy part *)
            move=> ch0 w0 hnw0 [#] _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ hch0 _ _ _ _ _ _ hw0 hcw0. (* the loop exit *)
            have hw0e : w0 = spx_n %/ 8 by smt(). (* the loop ran to the end *)
            split. (* two parts *)
            - do 21! (split; 1: by smt()). (* the unchanged invariant parts *)
              split; 1: smt(). (* the easy part *)
              move=> q hq; have -> /= : (q < 0) = false by smt(). (* nothing selected yet *)
              apply hcw0; smt(). (* by the invariant *)
            move=> ch1 w1 hnw1 [#] _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ hch1 _ _ _ _ _ _ hw1 hcw1. (* the loop exit *)
            do 15! (split; 1: by smt()). (* the unchanged invariant parts *)
            pose TT := tl (to_uint bt) l{hr}. (* an abbreviation *)
            have htk : 0 <= TT < spx_k by apply tl_range; smt(). (* the tree index is in range *)
            have hss : size _sig = fors_sig by rewrite -hsig Array_fors_sig.size_to_list. (* the signature length *)
            have [hs hse] := fors_sig_small. (* the signature size *)
            have hfit : (TT + 1) * (spx_a + 1) * spx_n <= spx_k * (spx_a + 1) * spx_n by apply StdOrder.IntOrder.ler_wpmul2r; [smt() | apply StdOrder.IntOrder.ler_wpmul2r; smt()]. (* tree t fits the signature *)
            have hpos : 0 <= TT * (spx_a + 1) * spx_n by apply StdOrder.IntOrder.mulr_ge0; [apply StdOrder.IntOrder.mulr_ge0 |]; smt(). (* its offset is >= 0 *)
            have hjn : (to_uint jj + 2) * spx_n <= (spx_a + 1) * spx_n by apply StdOrder.IntOrder.ler_wpmul2r; smt(). (* auth node jj fits the tree *)
            have hj1n : 0 <= (to_uint jj + 1) * spx_n by apply StdOrder.IntOrder.mulr_ge0; smt(). (* its offset is >= 0 *)
            have e1 : (TT * (spx_a + 1) + 1 + to_uint jj) * spx_n = TT * (spx_a + 1) * spx_n + (to_uint jj + 1) * spx_n by ring. (* index arithmetic *)
            have e2 : (TT * (spx_a + 1) + 2 + to_uint jj) * spx_n = TT * (spx_a + 1) * spx_n + (to_uint jj + 2) * spx_n by ring. (* index arithmetic *)
            have e3 : (TT + 1) * (spx_a + 1) * spx_n = TT * (spx_a + 1) * spx_n + (spx_a + 1) * spx_n by ring. (* index arithmetic *)
            have hau : forall q, 0 <= q < spx_n => nth W8.zero _sig ((TT * (spx_a + 1) + 1 + to_uint jj) * spx_n + q) = nth W8.zero (fauth _sig TT (to_uint jj)) q. (* auth bytes come from the signature *)
            - move=> q hq; rewrite /fauth /slice nth_take; 1,2: smt(). (* the byte *)
              by rewrite nth_drop; smt(). (* the byte *)
            have hsa : size (fauth _sig TT (to_uint jj)) = spx_n. (* an auth node has n bytes *)
            - rewrite /fauth /slice size_take; 1: smt(). (* the sizes *)
              rewrite e1 e2 size_drop; 1: smt(). (* the sizes *)
              smt(). (* arithmetic *)
            have hsn := size_fnode _sig _md _ps (adrs_of _A) TT (to_uint jj) _; 1: smt(). (* a node has n bytes *)
            have hnd' : forall q, 0 <= q < spx_n => nd _sig _md _ps (adrs_of _A) (to_uint bt) (to_uint jj) (l{hr} * spx_n + q) = nth W8.zero (fnode _sig _md _ps (adrs_of _A) TT (to_uint jj)) q. (* node bytes of lane l *)
            - by move=> q hq; rewrite /nd divzMDl 1:/# (divz_small q) 1:/# modzMDl (modz_small q) 1:/#. (* close *)
            have hBz : (B <> W32.zero) = (fidx _md TT %/ 2 ^ to_uint jj %% 2 <> 0). (* the bit is set iff the node is odd *)
            - rewrite /B /TT -hB eq_iff; split; apply contraLR => /= h. (* words are equal by value *)
              + by apply W32.to_uint_eq; rewrite h. (* words are equal by value *)
              by rewrite h. (* words are equal by value *)
            have hw1e : 8 * w1 = spx_n by smt(). (* the loop ran to the end *)
            have hTT : to_uint (if W64.of_int (spx_k - 1) \ult bt * W64.of_int 4 + W64.of_int l{hr} then W64.of_int (spx_k - 1) else bt * W64.of_int 4 + W64.of_int l{hr}) = TT by rewrite hT. (* the tree index word *)
            split. (* two parts *)
            - move=> c hc. (* a child byte c *)
              case: (c < l{hr} * (2 * spx_n)) => hcl; 1: by apply hch1; smt(). (* earlier lanes *)
              have el : (l{hr} + 1) * (2 * spx_n) = l{hr} * (2 * spx_n) + 2 * spx_n by ring. (* index arithmetic *)
              have e2l : 2 * l{hr} * spx_n = l{hr} * (2 * spx_n) by ring. (* index arithmetic *)
              have ec : c = l{hr} * (2 * spx_n) + (c - l{hr} * (2 * spx_n)) by ring. (* index arithmetic *)
              have hr0 : 0 <= c - l{hr} * (2 * spx_n) < 2 * spx_n by smt(). (* a bound *)
              have hcd : c %/ (2 * spx_n) = l{hr} by rewrite {1}ec divzMDl 1:/# (divz_small (c - l{hr} * (2 * spx_n))) 1:/#. (* the lane of the byte *)
              have hcm : c %% (2 * spx_n) = c - l{hr} * (2 * spx_n) by rewrite {1}ec modzMDl (modz_small (c - l{hr} * (2 * spx_n))) 1:/#. (* its offset in the lane *)
              rewrite hcd hcm /chl -/TT. (* simplify *)
              case: (c - l{hr} * (2 * spx_n) < spx_n) => hlo. (* left or right child *)
              + have [h1 _] := hcw1 (c - l{hr} * (2 * spx_n)) _; 1: smt(). (* the invariant at q *)
                move: h1; rewrite e2l -ec hw1e hlo hBz hTT /= => ->. (* simplify the hypothesis *)
                case: (fidx _md TT %/ 2 ^ to_uint jj %% 2 = 0) => hp /=. (* by the path bit *)
                * by rewrite nth_cat hsn hlo /= hnd'; 1: smt(). (* the node half *)
                by rewrite nth_cat hsa hlo /= hau; 1: smt(). (* the auth half *)
              have [_ h2] := hcw1 (c - l{hr} * (2 * spx_n) - spx_n) _; 1: smt(). (* the invariant at q *)
              have ec2 : (2 * l{hr} + 1) * spx_n + (c - l{hr} * (2 * spx_n) - spx_n) = c by ring. (* index arithmetic *)
              move: h2; rewrite ec2 hw1e hBz hTT. (* simplify the hypothesis *)
              have -> /= : c - l{hr} * (2 * spx_n) - spx_n < spx_n by smt(). (* in range *)
              move=> ->. (* the invariant byte *)
              case: (fidx _md TT %/ 2 ^ to_uint jj %% 2 = 0) => hp /=. (* by the path bit *)
              + by rewrite nth_cat hsn hlo /= hau; 1: smt(). (* the auth half *)
              by rewrite nth_cat hsa hlo /= hnd'; 1: smt(). (* the node half *)
            move=> l' hl'. (* a lane l' *)
            rewrite !Array8.get_setE 1..4:/#. (* the updated entries *)
            case: (l' = l{hr}) => hll. (* the new lane or an old one *)
            - by rewrite hll /= (_ : 2 * l{hr} <> 2 * l{hr} + 1) 1:/# /= hh hG. (* close *)
            rewrite (_ : 2 * l' <> 2 * l{hr} + 1) 1:/# (_ : 2 * l' <> 2 * l{hr}) 1:/# (_ : 2 * l' + 1 <> 2 * l{hr} + 1) 1:/# (_ : 2 * l' + 1 <> 2 * l{hr}) 1:/# /=. (* simplify *)
            by apply hw67; smt(). (* by the invariant *)
          auto => &hr [#] <- hsig hmd hseed hA_ hind hbt hb0 hb1 hroot hsz hgi hj0 hj1 hnd hlt /=. (* the lane loop entry *)
          have hja : to_uint jj < spx_a by move: hlt; rewrite W32.ultE W32.of_uintK; smt(). (* simplify the hypothesis *)
          split; 1: smt(). (* the easy part *)
          move=> ch l0 w hnl [#] _ _ _ _ _ _ _ _ _ _ _ _ _ _ hl1 hch hw67. (* the loop exit *)
          have hl4 : l0 = 4 by smt(). (* the loop ran to the end *)
          do 12! (split; 1: by smt()). (* the unchanged invariant parts *)
          split. (* two parts *)
          - by move=> c hc; apply hch; smt(). (* by the invariant *)
          by move=> l' hl'; apply hw67; smt(). (* by the invariant *)
        wp. (* the straight-line code *)
        ecall (Xmss.thash_x4_2n_correct _ps _A w67 children). (* the four parent hashes *)
        auto => &hr [#] hsig hmd hseed hA_ hind hbt hb0 hb1 hroot hsz hgi -> hj hnd hch hw67 /=. (* name the invariant *)
        rewrite hseed hA_ /=; move=> nv hnv. (* simplify *)
        have hj1 : to_uint (jj + W32.one) = to_uint jj + 1 by rewrite W32.to_uintD_small /= /#. (* a bound *)
        rewrite hj1. (* simplify *)
        have hj0 := W32.to_uint_cmp jj. (* jj is a word *)
        do 9! (split; 1: by smt()). (* the unchanged invariant parts *)
        move=> k hk. (* a byte k *)
        have hl : 0 <= k %/ spx_n < 4 by split; [smt(divz_ge0) | move=> _; rewrite ltz_divLR /#]. (* the lane of byte k *)
        have hq : 0 <= k %% spx_n < spx_n by smt(). (* a bound *)
        have [hw6 hw7] := hw67 (k %/ spx_n) hl. (* the lane address *)
        have := hnv (k %/ spx_n) hl. (* the lane hash *)
        rewrite /Xmss.Wots.Hash.lane_adrs hw6 AdrsProps.adrs_of_chain_hash hw7 hj1 => hlane. (* simplify *)
        have -> : nv.[k] = nth W8.zero (Xmss.Wots.Hash.lane nv (k %/ spx_n)) (k %% spx_n) by rewrite /Xmss.Wots.Hash.lane nth_mkseq // /= -divz_eq. (* the byte *)
        rewrite hlane /nd fnodeS 1:/# /fstep. (* simplify *)
        congr; congr. (* the same hash inputs *)
        pose l0 := k %/ spx_n. (* an abbreviation *)
        have htk := tl_range (to_uint bt) l0 _ _; 1,2: smt(). (* the tree index is in range *)
        have hss : size _sig = fors_sig by rewrite -hsig Array_fors_sig.size_to_list. (* the signature length *)
        have [hs hse] := fors_sig_small. (* the signature size *)
        have hfit : (tl (to_uint bt) l0 + 1) * (spx_a + 1) * spx_n <= spx_k * (spx_a + 1) * spx_n by apply StdOrder.IntOrder.ler_wpmul2r; [smt() | apply StdOrder.IntOrder.ler_wpmul2r; smt()]. (* tree t fits the signature *)
        have hpos : 0 <= tl (to_uint bt) l0 * (spx_a + 1) * spx_n by apply StdOrder.IntOrder.mulr_ge0; [apply StdOrder.IntOrder.mulr_ge0 |]; smt(). (* its offset is >= 0 *)
        have hjn : (to_uint jj + 2) * spx_n <= (spx_a + 1) * spx_n by apply StdOrder.IntOrder.ler_wpmul2r; smt(). (* auth node jj fits the tree *)
        have hsa : size (fauth _sig (tl (to_uint bt) l0) (to_uint jj)) = spx_n. (* an auth node has n bytes *)
        - rewrite /fauth /slice size_take; 1: smt(). (* the sizes *)
          have e1 : (tl (to_uint bt) l0 * (spx_a + 1) + 1 + to_uint jj) * spx_n = tl (to_uint bt) l0 * (spx_a + 1) * spx_n + (to_uint jj + 1) * spx_n by ring. (* index arithmetic *)
          have e2 : (tl (to_uint bt) l0 * (spx_a + 1) + 2 + to_uint jj) * spx_n = tl (to_uint bt) l0 * (spx_a + 1) * spx_n + (to_uint jj + 2) * spx_n by ring. (* index arithmetic *)
          have e3 : (tl (to_uint bt) l0 + 1) * (spx_a + 1) * spx_n = tl (to_uint bt) l0 * (spx_a + 1) * spx_n + (spx_a + 1) * spx_n by ring. (* index arithmetic *)
          have hj1n : 0 <= (to_uint jj + 1) * spx_n by apply StdOrder.IntOrder.mulr_ge0; smt(). (* its offset is >= 0 *)
          rewrite e1 e2 size_drop; 1: smt(). (* the sizes *)
          smt(). (* arithmetic *)
        have hsn := size_fnode _sig _md _ps (adrs_of _A) (tl (to_uint bt) l0) (to_uint jj) _; 1: smt(). (* a node has n bytes *)
        have -> : (if fidx _md (tl (to_uint bt) l0) %/ 2 ^ to_uint jj %% 2 = 0 then fnode _sig _md _ps (adrs_of _A) (tl (to_uint bt) l0) (to_uint jj) ++ fauth _sig (tl (to_uint bt) l0) (to_uint jj) else fauth _sig (tl (to_uint bt) l0) (to_uint jj) ++ fnode _sig _md _ps (adrs_of _A) (tl (to_uint bt) l0) (to_uint jj)) = chl _sig _md _ps (adrs_of _A) (to_uint bt) (to_uint jj) l0 by rewrite /chl. (* fold chl *)
        apply (eq_from_nth W8.zero). (* bytewise *)
        - rewrite /chl; case: (fidx _md (tl (to_uint bt) l0) %/ 2 ^ to_uint jj %% 2 = 0) => _; rewrite size_cat /Xmss.lane2 size_mkseq; smt(). (* by the path bit *)
        move=> i; rewrite /Xmss.lane2 size_mkseq => hi. (* the sizes *)
        rewrite nth_mkseq 1:/# /= hch. (* the byte *)
        - have : (l0 + 1) * (2 * spx_n) <= 4 * (2 * spx_n) by apply StdOrder.IntOrder.ler_wpmul2r; smt(). (* a fact *)
          move=> hle; have : 0 <= l0 * (2 * spx_n) by apply StdOrder.IntOrder.mulr_ge0; smt(). (* introduce *)
          smt(). (* arithmetic *)
        by rewrite divzMDl 1:/# (divz_small i) 1:/# modzMDl (modz_small i) 1:/#. (* close *)
      auto => &hr [#] hsig hmd hseed hA_ hind hbt hb0 hb1 hroot hsz hgi hnd /=. (* j = 0 *)
      split; 1: smt().                                                          (* the leaves *)
      move=> j0 nn; rewrite W32.ultE W32.of_uintK modz_small; 1: smt().          (* after the heights *)
      move=> hj [#] _ _ _ _ _ _ _ _ _ _ _ hj0 hj1 hnn.                          (* j = a *)
      have hja : to_uint j0 = spx_a by smt().                                   (* height a *)
      do ! (split; 1: by smt()).                                                (* the frame *)
      by move=> k hk; rewrite -hja hnn.                                         (* the roots of the trees *)
    wp. (* the next batch *)
    while (to_list sig_fors = _sig /\ to_list md = _md /\ to_list seed = _ps /\ adrs_s = _A
        /\ map W32.to_uint (to_list indices) = base_2b _md spx_a spx_k
        /\ batch = bt /\ 0 <= to_uint bt < (spx_k + 3) %/ 4
        /\ off = bt * W64.of_int (4 * spx_n) /\ 0 <= l <= 4
        /\ (forall t q, 0 <= t < 4 * to_uint bt + l => 0 <= q < spx_n => roots.[t * spx_n + q] = nth W8.zero (fnode _sig _md _ps (adrs_of _A) (tl 0 t) spx_a) q)
        /\ (forall k, 0 <= k < 4 * spx_n => nodes.[k] = nd _sig _md _ps (adrs_of _A) (to_uint bt) spx_a k)). (* roots of lanes < l stored *)
    * wp. (* the next lane *)
      while (to_list sig_fors = _sig /\ to_list md = _md /\ to_list seed = _ps /\ adrs_s = _A
          /\ map W32.to_uint (to_list indices) = base_2b _md spx_a spx_k
          /\ batch = bt /\ 0 <= to_uint bt < (spx_k + 3) %/ 4
          /\ off = bt * W64.of_int (4 * spx_n) /\ 0 <= l < 4
          /\ (forall t q, 0 <= t < 4 * to_uint bt + l => 0 <= q < spx_n => roots.[t * spx_n + q] = nth W8.zero (fnode _sig _md _ps (adrs_of _A) (tl 0 t) spx_a) q)
          /\ (forall k, 0 <= k < 4 * spx_n => nodes.[k] = nd _sig _md _ps (adrs_of _A) (to_uint bt) spx_a k)
          /\ inc = spx_n %/ 8 /\ 0 <= w <= inc
          /\ (forall q, 0 <= q < 8 * w => roots.[(4 * to_uint bt + l) * spx_n + q] = nth W8.zero (fnode _sig _md _ps (adrs_of _A) (tl 0 (4 * to_uint bt + l)) spx_a) q)). (* words < w stored *)
      - auto => &hr [#] hsig hmd hseed hA_ hind hbt hb0 hb1 hoff hl0 hl1 hroot hnd hinc hw0 _ hcur hw /=. (* one word *)
        have h8 : 8 * (spx_n %/ 8) = spx_n by case: Xmss.Wots.Hash.spx_n_cases => [|[|]] ->. (* n is a multiple of 8 *)
        have hb9 : to_uint bt < 9 by smt(). (* a bound *)
        have hkp : (4 * to_uint bt + l{hr} + 1) * spx_n <= fors_kpad_bytes by rewrite /fors_kpad_bytes; apply StdOrder.IntOrder.ler_wpmul2r; smt(). (* a bound *)
        have hbn : to_uint bt * (4 * spx_n) <= 8 * 128 by apply StdOrder.IntOrder.ler_pmul; smt(). (* a bound *)
        have hbn0 : 0 <= to_uint bt * (4 * spx_n) by apply StdOrder.IntOrder.mulr_ge0; smt(). (* a bound *)
        have hln : l{hr} * spx_n <= 3 * 32 by apply StdOrder.IntOrder.ler_pmul; smt(). (* a bound *)
        have hln0 : 0 <= l{hr} * spx_n by apply StdOrder.IntOrder.mulr_ge0; smt(). (* the lane offset is >= 0 *)
        have hO : to_uint (off{hr} + W64.of_int (l{hr} * spx_n + 8 * w{hr})) = (4 * to_uint bt + l{hr}) * spx_n + 8 * w{hr}. (* a fact *)
        - have h4n : to_uint (W64.of_int (4 * spx_n)) = 4 * spx_n by rewrite W64.of_uintK modz_small; smt(). (* a bound *)
          have hL : to_uint (W64.of_int (l{hr} * spx_n + 8 * w{hr})) = l{hr} * spx_n + 8 * w{hr} by rewrite W64.of_uintK modz_small; smt(). (* a bound *)
          have hM : to_uint (bt * W64.of_int (4 * spx_n)) = to_uint bt * (4 * spx_n) by rewrite W64.to_uintM_small h4n //; smt(). (* a bound *)
          rewrite hoff W64.to_uintD_small hM hL; [smt() | ring]. (* the offset value *)
        do 9! (split; 1: by smt()). (* the unchanged invariant parts *)
        have htl : tl (to_uint bt) l{hr} = tl 0 (4 * to_uint bt + l{hr}) by rewrite /tl. (* the tree index is in range *)
        have hl4n : (l{hr} + 1) * spx_n <= 4 * spx_n by apply StdOrder.IntOrder.ler_wpmul2r; smt(). (* a bound *)
        have hndl : forall q, 0 <= q < spx_n => nodes{hr}.[l{hr} * spx_n + q] = nth W8.zero (fnode _sig _md _ps (adrs_of _A) (tl 0 (4 * to_uint bt + l{hr})) spx_a) q. (* node bytes of lane l *)
        - move=> q hq; rewrite hnd 1:/# /nd divzMDl 1:/# (divz_small q) 1:/# modzMDl (modz_small q) 1:/# /=. (* a byte q *)
          by rewrite htl. (* close *)
        split. (* two parts *)
        - move=> t0 q [ht0 ht1] hq. (* a root byte *)
          have hle : (t0 + 1) * spx_n <= (4 * to_uint bt + l{hr}) * spx_n by apply StdOrder.IntOrder.ler_wpmul2r; smt(). (* a bound *)
          have htn : 0 <= t0 * spx_n by apply StdOrder.IntOrder.mulr_ge0; smt(). (* a bound *)
          rewrite hO (wr_kp roots{hr}); 1..3: smt(). (* the written bytes *)
          rewrite ifF 1:/#. (* simplify *)
          by apply hroot. (* by the invariant *)
        do 3! (split; 1: by smt()). (* the unchanged invariant parts *)
        move=> q hq. (* a byte q *)
        have htn : 0 <= (4 * to_uint bt + l{hr}) * spx_n by apply StdOrder.IntOrder.mulr_ge0; smt(). (* a bound *)
        rewrite hO (wr_kp roots{hr}); 1..3: smt(). (* the written bytes *)
        case: (8 * w{hr} <= q) => hq8. (* copied already or not *)
        - rewrite ifT 1:/# (rd_sk nodes{hr}) 1..3:/#. (* the read bytes *)
          by rewrite (_ : l{hr} * spx_n + 8 * w{hr} + ((4 * to_uint bt + l{hr}) * spx_n + q - ((4 * to_uint bt + l{hr}) * spx_n + 8 * w{hr})) = l{hr} * spx_n + q) 1:/# hndl /#. (* close *)
        by rewrite ifF 1:/# hcur /#. (* close *)
      auto => &hr [#] hsig hmd hseed hA_ hind hbt hb0 hb1 hoff hl0 _ hroot hnd hl4 /=. (* the words of lane l *)
      have h8 : 8 * (spx_n %/ 8) = spx_n by case: Xmss.Wots.Hash.spx_n_cases => [|[|]] ->. (* n is a multiple of 8 *)
      split; 1: smt(). (* the easy part *)
      move=> rr w0 hw [#] _ _ _ _ _ _ _ _ _ _ _ hrr _ _ hw1 hcur. (* the loop exit *)
      do 9! (split; 1: by smt()). (* the unchanged invariant parts *)
      split; last by exact hnd. (* the invariant parts *)
      move=> t0 q ht hq. (* a root byte *)
      case: (t0 < 4 * to_uint bt + l{hr}) => hlt; 1: by apply hrr => /#. (* earlier roots *)
      have -> : t0 = 4 * to_uint bt + l{hr} by smt(). (* the current root *)
      by apply hcur; smt(). (* by the invariant *)
    auto => &hr [#] hsig hmd hseed hA_ hind hbt hb0 hb1 hroot hsz hnd /=. (* the four lanes *)
    split; 1: smt(). (* the easy part *)
    move=> l0 rr hl [#] _ _ _ _ _ _ _ _ _ hl0 hl4 hrr _. (* the loop exit *)
    have hb1' : to_uint (bt + W64.one) = to_uint bt + 1 by rewrite W64.to_uintD_small /= /#. (* a fact *)
    rewrite hbt hb1' hsig hmd hseed hA_ hind /=. (* simplify *)
    split; 1: smt(). (* the easy part *)
    split; [move=> t0 q ht hq; apply hrr | move=> t0 ht; apply size_fnode]; smt(). (* the invariant parts *)
  wp. (* the batch counter *)
  ecall (Xmss.Wots.Adrs.adrs_clone_correct adrs).                  (* the copy of ADRS *)
  ecall (Xmss.Wots.Hash.copy_nbytes_correct pkseed).               (* the copy of PK.seed *)
  ecall (Xmss.Wots.Enc.base_2b_fors_correct (to_list md)).         (* the indices (EncodingT) *)
  auto => &hr /> ind hind.                                         (* the precondition *)
  split; 1: smt().                                                 (* no root yet *)
  move=> b r hexit _ hb0 hb1 hr hs.                                (* after the batches *)
  have hnb : (spx_k + 3) %/ 4 * 4 %/ 4 = (spx_k + 3) %/ 4 by rewrite mulzK. (* ceil(k / 4) batches *)
  move: hexit; rewrite hnb W64.ultE W64.of_uintK modz_small; 1: smt(). (* as integers *)
  move=> hexit.                                                    (* batch >= ceil(k / 4) *)
  have hbE : to_uint b = (spx_k + 3) %/ 4 by smt().                (* all of them *)
  have h4 : spx_k <= 4 * to_uint b by rewrite hbE; smt().          (* which cover the k trees *)
  have htl : forall t0, 0 <= t0 < spx_k => tl 0 t0 = t0 by move=> t0 ht; rewrite /tl /#. (* tree t is lane t *)
  split => [t0 q ht0 ht1 hq0 hq1 | t0 ht0 ht1].                    (* the roots and their sizes *)
  - by rewrite -{2}(htl t0) 1:/#; apply hr; smt().                 (* root t *)
  by rewrite -(htl t0) 1:/#; apply hs; smt().                      (* has n bytes *)
ecall (Xmss.Wots.Hash.T_k_correct _ps (setKeyPairAddress (setTypeAndClear (adrs_of _A) FORS_ROOTS) (getKeyPairAddress (adrs_of _A))) (flatten (map (fun i => fnode _sig _md _ps (adrs_of _A) i spx_a) (range 0 spx_k)))). (* T_k of the roots (HashT) *)
wp.                                                                                (* the copy of the roots *)
ecall (Xmss.Wots.Adrs.setKeyPairAddress_correct (adrs_of forspkadrs) (to_uint kpa)). (* its key pair address *)
ecall (Xmss.Wots.Adrs.getKeyPairAddress_correct (adrs_of adrs_s)).                  (* ... read from ADRS *)
ecall (Xmss.Wots.Adrs.setTypeAndClear_correct (adrs_of forspkadrs) 4).              (* the type FORS_ROOTS *)
ecall (Xmss.Wots.Adrs.adrs_clone_correct adrs_s).                                   (* a copy of ADRS *)
auto => &hr [#] hsig hmd hseed -> hind hroot hsz /=.                                (* after the batches *)
move=> _ -> a1 ha1 kp hkp a2 ha2.                                                   (* the addresses *)
split.                                                                              (* the pre of T_k, then the result *)
- rewrite hseed ha2 ha1 hkp /FORS_ROOTS /=.                                         (* forspkADRS *)
  have := roots_blocks roots{hr} (fun i => fnode _sig _md _ps (adrs_of _A) i spx_a) hsz hroot. (* the roots as a list *)
  by rewrite /=.                                                                    (* are the spec roots *)
move=> _ r ->.                                                                      (* the result of T_k *)
rewrite fors_pkFromSig_roots // 1:AdrsProps.size_adrs_of.                           (* is the spec (fors_pkFromSig_roots) *)
- done.                                                                             (* ADRS has 32 bytes *)
by rewrite -hmd Array_md_len.size_to_list.                                          (* md has md_len bytes *)
qed.

(* The tree height and index setters read only the first 24 bytes of ADRS. *)
lemma tree_top24 (a b : adrs) (l j : int) : size a = 32 => size b = 32 => slice a 0 24 = slice b 0 24 =>
  setTreeIndex (setTreeHeight a l) j = setTreeIndex (setTreeHeight b l) j.
proof.
move=> ha hb h. (* the same first 24 bytes *)
have e : forall (x : adrs), size x = 32 => slice (setChainAddress x l) 0 28 = slice x 0 24 ++ toByte l 4. (* the first 28 bytes after the height *)
- move=> x hx; rewrite /setChainAddress -catA catA Xmss.slice0_cat. (* are in the first two parts *)
  + by rewrite size_cat /slice size_take // size_drop // hx. (* of 28 bytes *)
  rewrite {1}/slice drop0 take_oversize //. (* all of them *)
  by rewrite size_cat /slice size_take // size_drop // hx. (* 28 bytes *)
by rewrite /setHashAddress !e // h. (* the same 28 bytes, then the index *)
qed.

(* fors_pkFromSig reads only the first 24 bytes of ADRS: __fors_sign changes
   the rest, and slh_sign_internal_ passes its ADRS on (InternalT). *)
lemma fors_pkFromSig_top24 (sig md ps : bytes) (a b : adrs) : size a = 32 => size b = 32 => slice a 0 24 = slice b 0 24 => size md = md_len =>
  fors_pkFromSig R.p sig md ps a = fors_pkFromSig R.p sig md ps b.
proof.
move=> ha hb h hmd. (* the same first 24 bytes *)
rewrite !fors_pkFromSig_roots //. (* T_k of the roots *)
have h16 : slice a 0 16 = slice b 0 16 by rewrite -(Xmss.slice0_slice0 a 16 24) // h Xmss.slice0_slice0. (* the same first 16 bytes *)
have hk : slice a 20 24 = slice b 20 24. (* and the same key pair address *)
- have e : forall (x : adrs), slice x 20 24 = drop 20 (slice x 0 24) by move=> x; rewrite /slice drop0 /= drop_take. (* bytes 20 .. 23 are in the first 24 *)
  by rewrite !e h. (* of the same bytes *)
rewrite /getKeyPairAddress hk (Xmss.clear_top a b) //. (* the ADRS of T_k *)
congr; congr; congr; apply fun_ext => i /=. (* root by root *)
rewrite /fnode /fstep (tree_top24 a b) //. (* the leaf *)
congr; apply fun_ext => x; apply fun_ext => k. (* height by height *)
by rewrite (tree_top24 a b). (* the same ADRS *)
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
proof.
proc.                                                    (* the wrapper *)
wp.                                                      (* the result copy *)
exists* adrs; elim* => A.                                (* fix the address *)
ecall (fors_pkfromsig_body_correct _sig _md _pk_seed A). (* the body lemma *)
auto.                                                    (* the inputs match *)
qed.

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
