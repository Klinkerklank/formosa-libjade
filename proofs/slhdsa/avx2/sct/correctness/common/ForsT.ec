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
require import FIPS205_Address_Props SlhdsaRepr SlhdsaSupport AdrsProps.
require BaseShakeT BaseSha2sT BaseSha2lT AdrsT MiscT HashT EncodingT XmssT.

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
clone XmssT.XmssShakeT         as Xmss     with theory B <- B.
(* ------------------------------------------------------------------ *)
(* Algorithm 14: fors_skGen(SK.seed, PK.seed, ADRS, idx): the FORS secret
   value of leaf idx, a PRF output. *)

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

(* (SHAKE) Correctness: if __fors_skgen terminates, its result is the one of
   the specification (partial correctness).

   Implementation: M.__fors_skgen (Jasmin).
   Specification:  fors_skGen (FIPS205_FORS). *)
lemma fors_skgen_correct (_sk_seed _pk_seed : bytes) (_a : adrs) (_idx : int) :
  hoare [ M.__fors_skgen :
       to_list skseed = _sk_seed
    /\ to_list pkseed = _pk_seed
    /\ adrs_of adrs = _a
    /\ to_uint idx = _idx
    ==>
       to_list res = fors_skGen R.p _sk_seed _pk_seed _a _idx ].
proof.
  proc.                                                             (* the body of fors_skgen *)
  inline M.fors_skgen.
  wp.
  ecall (Xmss.Hash.PRF_correct _pk_seed _sk_seed (adrs_of skadrs)). (* line 5: the PRF under skADRS *)
  ecall (Adrs.adrs_set_tree_index_correct (adrs_of skadrs) _idx).   (* line 4: its tree index idx *)
  ecall (Adrs.adrs_set_key_pair_addr_correct (adrs_of skadrs) (to_uint kpa)). (* line 3: the key pair address of ADRS *)
  ecall (Adrs.adrs_get_key_pair_addr_correct (adrs_of adrs0)).      (* ... read from ADRS *)
  ecall (Adrs.adrs_set_type_and_clear_correct (adrs_of skadrs) 6).  (* line 2: the type FORS_PRF *)
  ecall (Xmss.Wots.adrs_clone_eq adrs0).                            (* line 1: the copy of ADRS *)
  auto => />.                                                       (* the results of the calls *)
  move=> &hr r0 h0 r1 h1 r2 h2 r3 h3 r4 ->.                         (* name them *)
  by rewrite h3 h2 h1 h0 /fors_skGen.                               (* the specification's skADRS *)
qed.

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
  move=> ha.                                                 (* a 32-byte ADRS *)
  rewrite /setChainAddress /setKeyPairAddress /setTypeAndClear !FIPS205_Address_Props.toByte0 //. (* the setters, with zero bytes *)
  rewrite /slice !drop0 /=.                                  (* slices as take and drop *)
  have hT : size (take 16 a ++ toByte y 4) = 20.             (* the kept bytes and the type *)
  - by rewrite size_cat size_take // ha FIPS205_Address_Props.size_toByte4.
  rewrite !take_cat !drop_cat hT /=.                         (* split at the type *)
  rewrite take0 cats0 !size_cat size_take // ha !FIPS205_Address_Props.size_toByte4 /=. (* the sizes *)
  rewrite take0 /=.                                          (* nothing of the zeros before the key pair *)
  rewrite -!catA /=.                                         (* the same first 24 bytes *)
  do 3! congr.
  rewrite !EclibExtra.drop_nseq // !EclibExtra.take_nseq /=. (* the zero bytes ... *)
  rewrite !EclibExtra.drop_nseq // !EclibExtra.take_nseq /=. (* ... after byte 24 *)
  apply (eq_from_nth W8.zero).                               (* 4 + 4 zero bytes are 8 *)
  - by rewrite ?size_cat ?size_nseq.                         (* the same size *)
  - move=> i hi.                                             (* byte i *)
    by rewrite nth_cat !nth_nseq_if size_nseq.
qed.

(* Four FORS leaves idx .. idx + 3: F of their secret values. *)
lemma fors_leaves_x4_lanes (_sk _ps : bytes) (_A : W32.t Array8.t) (_k : int) :
  hoare [ M.__fors_leaves_x4 :
    to_list skseed = _sk /\ to_list pkseed = _ps /\ adrs = _A /\ to_uint idx = _k
    /\ 0 <= _k /\ _k + 4 < 2 ^ 32 ==>
    forall l, 0 <= l < 4 =>
      Xmss.Hash.lane res l
      = F R.p _ps (setTreeIndex (setTreeHeight (adrs_of _A) 0) (_k + l)) (fors_skGen R.p _sk _ps (adrs_of _A) (_k + l)) ].
proof.
  proc.                                                                 (* the body of fors_leaves_x4 *)
  inline M.fors_leaves_x4.
  wp.
  ecall (Xmss.Hash.thash_x4_n_correct (to_list pkseed0) adrs0 w67 sks). (* the four leaves: F lanes *)
  wp.                                                                   (* after the secret values *)
  ecall (Xmss.Hash.thash_x4_n_correct (to_list pkseed0) skadrs w67 seeds). (* the four secret values: PRF lanes *)
  ecall (Adrs.adrs_set_key_pair_addr_correct (adrs_of skadrs) (to_uint kpa)). (* the key pair address *)
  ecall (Adrs.adrs_get_key_pair_addr_correct (adrs_of adrs0)).          (* read from ADRS *)
  ecall (Adrs.adrs_set_type_and_clear_correct (adrs_of skadrs) 6).      (* type FORS_PRF *)
  ecall (Xmss.Wots.adrs_clone_eq adrs0).                                (* a copy of ADRS *)
  have h32 : W32.modulus = 4294967296.                                  (* 2^32 *)
  - done.

  while (to_list skseed0 = _sk /\ to_list pkseed0 = _ps /\ adrs0 = _A /\ 0 <= _k /\ _k + 4 < 2 ^ 32 /\ zero = W32.zero
      /\ (forall l, 0 <= l < 4 => Xmss.Hash.lane seeds l = _sk)
      /\ 0 <= j <= 4 /\ to_uint idx0 = _k + j
      /\ (forall l, 0 <= l < j => w67.[2 * l] = W32.zero /\ to_uint w67.[2 * l + 1] = _k + l)). (* the lane words below j are set *)

  (* while: code in the lane loop *)
  - auto => &hr /> hk0 hk4 hseeds hj0 _ hidx hw hj4. (* one lane *)
    split.                                           (* j + 1 <= 4 *)
    - by smt().
    - split.                                         (* idx + 1 does not wrap *)
      - by rewrite W32.to_uintD_small W32.to_uint1 hidx // /#.
      - move=> l hl0 hl1.                            (* lane l *)
        rewrite !Array8.get_setE 1..4:/#.            (* the words written *)
        case: (l = j{hr}) => [-> /=|hlj].            (* the new lane *)
        - by smt().
        - rewrite ifF 1:/# ifF 1:/# ifF 1:/#.        (* an old lane ... *)
          rewrite ifF 1:/#.                          (* ... is not written *)
          by apply hw => /#.                         (* the invariant *)

  (* while: code before the lane loop *)
  - wp. (* zero and j *)

    while (to_list skseed0 = _sk /\ to_list pkseed0 = _ps /\ adrs0 = _A /\ to_uint idx0 = _k /\ 0 <= _k /\ _k + 4 < 2 ^ 32
        /\ 0 <= j <= 4 /\ (forall l, 0 <= l < j => Xmss.Hash.lane seeds l = _sk)). (* the seeds below j are copied *)

    (* while: code in the copy loop *)
    - wp.                                                       (* one copy *)
      ecall (Xmss.Wots.copy_nbytes_eq skseed0).
      auto => &hr /> hk0 hk4 hj0 _ hs hj4.                      (* the state before *)
      split.                                                    (* j + 1 <= 4 *)
      - by smt().
      - move=> l hl0 hl1.                                       (* seed l *)
        have hn := Xmss.Hash.spx_n_bounds.                      (* 16 <= n <= 32 *)
        rewrite /Xmss.Hash.lane.                                (* bytewise *)
        case: (l = j{hr}) => [->|hlj].                          (* the new seed, or an old one *)
        - rewrite /to_list.                                     (* byte t *)
          apply eq_in_mkseq => t ht /=.
          by rewrite Array_sk_bytes.initiE 1:/# /= ifT 1:/# /#. (* is copied *)
        - rewrite -(hs l) 1:/# /Xmss.Hash.lane.                 (* byte t *)
          apply eq_in_mkseq => t ht /=.
          rewrite Array_sk_bytes.initiE /=.                     (* of the buffer *)
          - by rewrite /sk_bytes /#.
          - by rewrite ifF 1:/#.                                (* is kept *)

    (* while: code before the copy loop *)
    - auto => &hr /> hk0 hk4.                                (* the state at the start *)
      split.                                                 (* the empty entry case *)
      - by smt().
      - move=> j0 seeds0 hj0 hj00 hj4 hs.                    (* the seeds are copied *)
        split.                                               (* the lane loop starts *)
        - by smt().
        - move=> idx1 j1 w hj1 _ hj10 hj14 hidx hw sk1 hsk1 kp hkp skA hskA sks0 hsks lv hlv l hl0 hl4. (* the lane words, the addresses, the two hashes; lane l *)
          have [hw6 hw7] := hw l _.                          (* words 2l and 2l + 1 *)
          - by smt().
          rewrite hlv 1:/# hsks 1:/# hs 1:/#.                (* F of PRF of SK.seed *)
          rewrite /Xmss.Hash.lane_adrs !AdrsProps.adrs_of_chain_hash hw6 hw7 W32.to_uint0. (* tree height 0, tree index idx + l *)
          rewrite /fors_skGen /= hskA hsk1 hkp chain0_clear. (* the PRF address of the specification *)
          - by exact AdrsProps.size_adrs_of.
          - by rewrite /FORS_PRF /PRF /F.                    (* PRF and F are the same SHAKE256 call *)
qed.

(* (SHAKE) Correctness: if __fors_leaves_x4 terminates, its result is the
   four leaves idx .. idx + 3 of the specification (partial correctness).

   Implementation: M.__fors_leaves_x4 (Jasmin).
   Specification:  fors_node (FIPS205_FORS). *)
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
proof.
    exists* adrs.                                                        (* name the ADRS words _A *)
    elim* => _A.
    conseq (fors_leaves_x4_lanes _sk_seed _pk_seed _A _idx).             (* the four lanes *)
    - move=> &hr [#] hA hsk hps hidx ha hi0 hi1.                         (* the arguments *)
      rewrite hsk hps -hA hidx /= hi0 /=.                                (* only idx + 4 < 2^32 is left *)
      have h14 : 2 ^ spx_a <= 2 ^ 14.                                    (* a <= 14 *)
      - apply StdOrder.IntOrder.ler_weexpn2l => //.
        by smt(spx_a_bounds).
      have hk : p.`k * 2 ^ p.`a <= 35 * 2 ^ 14.                          (* k <= 35 *)
      - apply StdOrder.IntOrder.ler_pmul => //.
        - by smt(spx_k_bounds).
        - by apply StdOrder.IntOrder.expr_ge0.
        - by smt(spx_k_bounds).
      have e14 : 2 ^ 14 = 16384.                                         (* 2^14 *)
      - done.
      smt().                                                             (* idx + 4 <= 35 * 2^14 < 2^32 *)
    - move=> &hr [#] hA _ _ _ ha _ _ r hl.                               (* the lanes of the result *)
      rewrite -ha -hA.                                                   (* ADRS is _A *)
      have hall : forall x, x \in map (fun j => fors_node p _sk_seed (_idx + j) 0 _pk_seed (adrs_of _A)) (range 0 4) => size x = spx_n. (* each leaf has n bytes *)
      - move=> x /mapP [j [hj ->]] /=.                                   (* leaf j *)
        rewrite mem_range in hj.
        by rewrite fors_node0 -hl // /Xmss.Hash.lane size_mkseq.         (* lane j *)
      have hszf := EclibExtra.size_flatten' spx_n _ hall.                (* the leaves have 4 n bytes *)
      rewrite size_map size_range /= in hszf.
      apply (eq_from_nth W8.zero).                                       (* byte by byte *)
      - rewrite Array_sk_bytes.size_to_list hszf /sk_bytes.              (* the sizes *)
        by smt(Xmss.Hash.spx_n_bounds).
      - move=> i.                                                        (* byte i *)
        rewrite Array_sk_bytes.size_to_list => hi.
        rewrite (BitEncoding.BitChunking.nth_flatten _ spx_n).           (* byte i mod n of leaf i / n *)
        - by apply/List.allP.
        - have hn := Xmss.Hash.spx_n_bounds.                             (* 16 <= n <= 32 *)
          have hi' : 0 <= i < 4 * spx_n.                                 (* i < 4 n *)
          - move: hi.
            rewrite /sk_bytes /#.
          have hq0 : 0 <= i %/ spx_n < 4.                                (* the leaf is one of four *)
          - by rewrite divz_ge0 1:/# ltz_divLR /#.
          have hr0 : 0 <= i %% spx_n < spx_n.                            (* the byte is one of n *)
          - by rewrite modz_ge0 1:/# ltz_pmod /#.
          rewrite (nth_map 0 []) 1:size_range 1:/# nth_range 1:/# /=.    (* leaf i / n *)
          rewrite fors_node0 -hl 1:/# /Xmss.Hash.lane nth_mkseq 1:/# /=. (* is lane i / n *)
          rewrite /Array_sk_bytes.to_list nth_mkseq 1:/# /=.             (* the byte of the result *)
          by rewrite {1}(divz_eq i spx_n) mulrC addrC.                   (* i = (i / n) n + i mod n *)
qed.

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

(* 2^(a + b) = 2^a * 2^b. *)
lemma pow2D (a b : int) : 0 <= a => 0 <= b => 2 ^ (a + b) = 2 ^ a * 2 ^ b.
proof.
  move=> ha hb. (* the exponents add *)
  by rewrite StdOrder.IntOrder.Domain.exprD_nneg.
qed.

(* A lower height comes first: every node of height l is before every
   node of a greater height. *)
lemma lbl_lt (j l j' l' : int) :
  0 <= l < l' <= spx_a => 0 <= j < 2 ^ (spx_a - l) => 0 <= j' => lbl j l < lbl j' l'.
proof.
  move=> hl hj hj'.                                    (* the bounds *)
  have h1 : 2 ^ (spx_a + 1 - l) = 2 * 2 ^ (spx_a - l). (* 2^(k + 1) *)
  - rewrite (_ : spx_a + 1 - l = (spx_a - l) + 1) 1:/# exprS /#.
  have h2 : 2 ^ (spx_a + 1 - l') <= 2 ^ (spx_a - l).   (* a higher height starts later *)
  - apply StdOrder.IntOrder.ler_weexpn2l => /#.
  rewrite /lbl /#.                                     (* lbl j l < 2^(a + 1) - 2^(a - l) *)
qed.

(* Node byte addresses are small (below 2^20). *)
lemma lbl_small (j l : int) : 0 <= l <= spx_a => 0 <= j < 2 ^ (spx_a - l) =>
  0 <= lbl j l * spx_n /\ lbl j l * spx_n + 2 * spx_n <= 2 ^ 20.
proof.
  move=> hl hj.                                        (* the bounds *)
  have hA := spx_a_bounds.                             (* 6 <= a <= 14 *)
  have hn := Xmss.Hash.spx_n_bounds.                   (* 16 <= n <= 32 *)
  have h1 : 2 ^ (spx_a + 1 - l) = 2 * 2 ^ (spx_a - l). (* 2^(k + 1) *)
  - rewrite (_ : spx_a + 1 - l = (spx_a - l) + 1) 1:/# exprS /#.
  have h2 : 2 ^ (spx_a + 1 - l) <= 2 ^ (spx_a + 1).    (* l >= 0 *)
  - apply StdOrder.IntOrder.ler_weexpn2l => /#.
  have h3 : 1 <= 2 ^ (spx_a - l).                      (* a height has a node *)
  - apply StdOrder.IntOrder.exprn_ege1 => /#.
  have h4 : 2 ^ (spx_a + 1) <= 2 ^ 15.                 (* a <= 14 *)
  - apply StdOrder.IntOrder.ler_weexpn2l => /#.
  have h0 : 0 <= lbl j l.                              (* the label is nonnegative *)
  - rewrite /lbl /#.
  have hle : lbl j l + 2 <= 32768.                     (* and below 2^15 - 1 *)
  - move: h4.
    rewrite /lbl /= /#.
  split.                                               (* the address is nonnegative *)
  - by apply StdOrder.IntOrder.mulr_ge0 => /#.
  - have := StdOrder.IntOrder.ler_pmul (lbl j l + 2) 32768 spx_n 32 _ _ _ _. (* (lbl + 2) n <= 2^20 *)
    - by smt().
    - by done.
    - by done.
    - by smt().
    by rewrite mulrDl /= /#.                           (* below 2^20 *)
qed.

(* The nodes of the tree are within the flat tree. *)
lemma lbl_bound (j l : int) :
  0 <= l <= spx_a => 0 <= j < 2 ^ (spx_a - l) => 0 <= lbl j l /\ (lbl j l + 1) * spx_n <= fors_tree_bytes.
proof.
  move=> hl hj.                                        (* the bounds *)
  have hA := spx_a_bounds.                             (* 6 <= a <= 14 *)
  have hn := Xmss.Hash.spx_n_bounds.                   (* 16 <= n <= 32 *)
  have h1 : 2 ^ (spx_a + 1 - l) = 2 * 2 ^ (spx_a - l). (* 2^(k + 1) *)
  - rewrite (_ : spx_a + 1 - l = (spx_a - l) + 1) 1:/# exprS /#.
  have h2 : 2 ^ (spx_a + 1 - l) <= 2 ^ (spx_a + 1).    (* l >= 0 *)
  - apply StdOrder.IntOrder.ler_weexpn2l => /#.
  have h3 : 1 <= 2 ^ (spx_a - l).                      (* a height has a node *)
  - apply StdOrder.IntOrder.exprn_ege1 => /#.
  split.                                               (* the label is nonnegative *)
  - by rewrite /lbl /#.
  - rewrite /fors_tree_bytes pow2E 1:/#.               (* 2^(a + 1) - 1 nodes *)
    apply StdOrder.IntOrder.ler_pmul2r.                (* n bytes each *)
    - by smt().
    - by rewrite /lbl /#.                              (* lbl j l < 2^(a + 1) - 1 *)
qed.

(* A node of a rewritten flat tree. *)
lemma lnode_init (f : int -> W8.t) (j l : int) :
  0 <= l <= spx_a => 0 <= j < 2 ^ (spx_a - l) =>
  lnode (Array_fors_tree_bytes.init f) j l = mkseq (fun k => f (lbl j l * spx_n + k)) spx_n.
proof.
  move=> hl hj.                            (* the node is in the tree *)
  have [h0 h1] := lbl_bound j l hl hj.
  have hn := Xmss.Hash.spx_n_bounds.       (* 16 <= n <= 32 *)
  rewrite /lnode.                          (* bytewise *)
  apply eq_in_mkseq => k hk /=.
  rewrite Array_fors_tree_bytes.initiE //. (* byte lbl j l * n + k *)
  split.                                   (* is not negative *)
  - by smt(StdOrder.IntOrder.mulr_ge0).
  - move=> _.                              (* and in the tree *)
    move: h1.
    rewrite mulrDl /#.
qed.

(* A node outside a rewritten range keeps its bytes. *)
lemma lnode_keep (ft : W8.t Array_fors_tree_bytes.t) (f : int -> W8.t) (lo hi j l : int) :
  (forall k, (k < lo \/ hi <= k) => f k = ft.[k]) =>
  0 <= l <= spx_a => 0 <= j < 2 ^ (spx_a - l) =>
  (lbl j l + 1) * spx_n <= lo \/ hi <= lbl j l * spx_n =>
  lnode (Array_fors_tree_bytes.init f) j l = lnode ft j l.
proof.
  move=> hf hl hj hr. (* the bytes of the node *)
  rewrite lnode_init //.
  rewrite /lnode.     (* bytewise *)
  apply eq_in_mkseq => k hk /=.
  apply hf.           (* outside the rewritten range *)
  move: hr.
  rewrite mulrDl /#.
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
  rewrite /lbl. (* lbl is linear in j *)
  by ring.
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
  move=> hl hj hr.                                       (* the label in r *)
  have hn := Xmss.Hash.spx_n_bounds.                     (* 16 <= n <= 32 *)
  have [h0 h1] := lbl_small j l hl hj.                   (* the address is below 2^20 *)
  have hn64 : to_uint (W64.of_int spx_n) = spx_n.        (* n as a word *)
  - rewrite W64.of_uintK modz_small /#.
  rewrite W64.to_uintM_small hn64 hr //.                 (* no wrap ... *)
  apply (StdOrder.IntOrder.ler_lt_trans (2 ^ 20)) => //. (* ... below 2^20 < 2^64 *)
  apply (StdOrder.IntOrder.ler_trans (lbl j l * spx_n + 2 * spx_n)) => //. (* lbl_small *)
  apply StdOrder.IntOrder.ler_addl => /#.
qed.

(* The subtree of node i at height z: the local nodes of height l under it.
   With t = i / 2^(a - z) and i' = i mod 2^(a - z), node j of height l is
   in it iff 2^(z - l) i <= j < 2^(z - l) (i + 1); then its local index
   j - off t l is in 2^(z - l) i' .. 2^(z - l) (i' + 1), within the tree. *)
lemma off_split (t z l : int) : 0 <= l <= z => z <= spx_a =>
  off t l = 2 ^ (z - l) * (t * 2 ^ (spx_a - z)).
proof.
  move=> hl hz. (* the bounds *)
  rewrite /off (_ : spx_a - l = (z - l) + (spx_a - z)) 1:/# (pow2D (z - l) (spx_a - z)) 1,2:/#. (* split the exponent *)
  by ring.      (* reorder *)
qed.

lemma loc_range (i z l j : int) : 0 <= l <= z => z <= spx_a => 0 <= i =>
  2 ^ (z - l) * i <= j < 2 ^ (z - l) * (i + 1) =>
  2 ^ (z - l) * (i %% 2 ^ (spx_a - z)) <= j - off (i %/ 2 ^ (spx_a - z)) l < 2 ^ (z - l) * (i %% 2 ^ (spx_a - z) + 1)
  /\ 2 ^ (z - l) * (i %% 2 ^ (spx_a - z) + 1) <= 2 ^ (spx_a - l).
proof.
  move=> hl hz hi hj.                                    (* the bounds *)
  have hp : 0 < 2 ^ (spx_a - z).                         (* a positive modulus *)
  - by apply StdOrder.IntOrder.expr_gt0.
  have hq : 0 < 2 ^ (z - l).                             (* a positive factor *)
  - by apply StdOrder.IntOrder.expr_gt0.
  have hd := divz_eq i (2 ^ (spx_a - z)).                (* i = t 2^(a - z) + i' *)
  have hm : 0 <= i %% 2 ^ (spx_a - z) < 2 ^ (spx_a - z). (* 0 <= i' < 2^(a - z) *)
  - by smt(modz_ge0 ltz_pmod).
  rewrite (off_split _ z) //.                            (* off as 2^(z - l) (t 2^(a - z)) *)
  split.                                                 (* the local range *)
  - by smt().
  - rewrite (_ : spx_a - l = (z - l) + (spx_a - z)) 1:/# (pow2D (z - l) (spx_a - z)) 1,2:/#. (* split the exponent *)
    apply StdOrder.IntOrder.ler_pmul2l => /#.            (* i' + 1 <= 2^(a - z) *)
qed.

(* The label of node j, from the forest label (j mod 2^(a - l)). *)
lemma loc_mod (i z l j : int) : 0 <= l <= z => z <= spx_a => 0 <= i =>
  2 ^ (z - l) * i <= j < 2 ^ (z - l) * (i + 1) =>
  j %% 2 ^ (spx_a - l) = j - off (i %/ 2 ^ (spx_a - z)) l.
proof.
  move=> hl hz hi hj.                            (* the bounds *)
  have [h1 h2] := loc_range i z l j hl hz hi hj. (* the local index is in the tree *)
  have -> : j = (j - off (i %/ 2 ^ (spx_a - z)) l) + (i %/ 2 ^ (spx_a - z)) * 2 ^ (spx_a - l). (* local index plus t 2^(a - l) *)
  - rewrite /off.
    by ring.
  rewrite modzMDr modz_small.                    (* the local index *)
  - by smt(StdOrder.IntOrder.expr_gt0).
  - rewrite /off.                                (* j - off *)
    by ring.
qed.

(* The label of a node (forest_label): 2^(a + 1) - 2^(a + 1 - z) + i mod 2^(a - z). *)
lemma forest_label_lbl (_j _l : int) :
  hoare [ M.__forest_label :
    to_uint i = _j /\ to_uint z = _l /\ 0 <= _l <= spx_a ==>
    to_uint res = lbl (_j %% 2 ^ (spx_a - _l)) _l ].
proof.
  proc.                                                                 (* replace the procedure by its body *)
  have hA := spx_a_bounds.                                              (* 6 <= a <= 14 *)
  auto => &hr [#] hj hl hl0 hl1 /=.                                     (* the straight-line code *)
  have he1 : to_uint (W32.of_int (spx_a + 1)) = spx_a + 1.              (* a + 1 as a word *)
  - rewrite W32.of_uintK modz_small /#.
  have he2 : to_uint (W32.of_int (spx_a + 1) - z{hr}) = spx_a + 1 - _l. (* a + 1 - z does not wrap *)
  - rewrite W32.to_uintB 1:W32.uleE /#.
  have hp1 := XmssT.shl1 (W32.of_int (spx_a + 1)) _.                    (* 2^(a + 1) (XmssT.shl1) *)
  - by rewrite he1 /#.
  have hp2 := XmssT.shl1 (W32.of_int (spx_a + 1) - z{hr}) _.            (* 2^(a + 1 - z) (XmssT.shl1) *)
  - by rewrite he2 /#.
  rewrite he1 in hp1.                                                   (* the exponents *)
  rewrite he2 in hp2.
  have hsr : to_uint ((SHL_64 W64.one (truncateu8 (W32.of_int (spx_a + 1) - z{hr}))).`6 `>>` W8.one) = 2 ^ (spx_a - _l). (* 2^(a + 1 - z) / 2 *)
  - rewrite /(`>>`) W8.to_uint1 /=.                                     (* a shift by 1 ... *)
    rewrite W64.to_uint_shr 1:// hp2 (_ : spx_a + 1 - _l = (spx_a - _l) + 1) 1:/# exprS 1:/# /= mulKz //. (* ... halves *)
  have hM : 1 <= 2 ^ (spx_a - _l) <= 2 ^ 14.                            (* the modulus *)
  - split.                                                              (* both bounds *)
    - apply StdOrder.IntOrder.exprn_ege1 => /#.                         (* a power of 2 is >= 1 *)
    - move=> _.
      apply StdOrder.IntOrder.ler_weexpn2l => /#.                       (* a - l <= 14 *)
  have hum : to_uint (zeroextu64 i{hr} \umod ((SHL_64 W64.one (truncateu8 (W32.of_int (spx_a + 1) - z{hr}))).`6 `>>` W8.one)) = _j %% 2 ^ (spx_a - _l). (* i mod 2^(a - z) *)
  - rewrite W64.umodE /ulift2 hsr W2u32.to_uint_zeroextu64 hj W64.of_uintK modz_small //. (* as integers *)
    have h64 : 2 ^ 14 < W64.modulus.                                    (* 2^14 < 2^64 *)
    - done.
    have hm0 : 0 <= _j %% 2 ^ (spx_a - _l).                             (* the remainder is nonnegative *)
    - apply modz_ge0 => /#.
    have hm1 : _j %% 2 ^ (spx_a - _l) < 2 ^ (spx_a - _l).               (* and below the modulus *)
    - apply ltz_pmod => /#.
    rewrite StdOrder.IntOrder.ger0_norm 1:/#.                           (* a positive modulus *)
    split => // _.                                                      (* no wrap *)
    apply (StdOrder.IntOrder.ltr_le_trans (2 ^ (spx_a - _l))) => //.    (* below 2^(a - z) ... *)
    apply (StdOrder.IntOrder.ler_trans (2 ^ 14)).                       (* ... <= 2^14 ... *)
    - by case: hM.
    - by apply StdOrder.IntOrder.ltrW.                                  (* ... < 2^64 *)
  have h2 : 2 ^ (spx_a + 1 - _l) <= 2 ^ (spx_a + 1).                    (* z >= 0 *)
  - apply StdOrder.IntOrder.ler_weexpn2l => /#.
  have h4 : 2 ^ (spx_a + 1) <= 2 ^ 15.                                  (* a <= 14 *)
  - apply StdOrder.IntOrder.ler_weexpn2l => /#.
  have hsub : to_uint ((SHL_64 W64.one (truncateu8 (W32.of_int (spx_a + 1)))).`6 - (SHL_64 W64.one (truncateu8 (W32.of_int (spx_a + 1) - z{hr}))).`6) = 2 ^ (spx_a + 1) - 2 ^ (spx_a + 1 - _l). (* the difference *)
  - by rewrite W64.to_uintB 1:W64.uleE hp1 hp2.                         (* does not wrap *)
  rewrite W64.to_uintD_small hsub hum /lbl //.                          (* the sum ... *)
  have hm1 : _j %% 2 ^ (spx_a - _l) < 2 ^ (spx_a - _l).                 (* the remainder *)
  - apply ltz_pmod => /#.
  have hp0 : 0 < 2 ^ (spx_a + 1 - _l).                                  (* a positive power *)
  - by apply StdOrder.IntOrder.expr_gt0.
  have hc : 2 ^ 15 + 2 ^ 14 < W64.modulus.                              (* 2^15 + 2^14 < 2^64 *)
  - done.
  apply (StdOrder.IntOrder.ler_lt_trans (2 ^ 15 + 2 ^ 14)) => //.       (* ... is below 2^15 + 2^14 *)
  move: hM h4 hm1 hp0.                                                  (* the powers as atoms *)
  pose A := 2 ^ (spx_a + 1). pose B := 2 ^ (spx_a + 1 - _l). pose D := 2 ^ (spx_a - _l). (* the powers as atoms *)
  pose C := _j %% D.                                                    (* for smt *)
  pose P := 2 ^ 15.
  pose Q := 2 ^ 14.
  smt().                                                                (* linear arithmetic *)
qed.

(* (SHAKE) Correctness: if __forest_label terminates, its result is the
   position of node (i, z) (partial correctness).

   Implementation: M.__forest_label (Jasmin).
   Specification:  none: the position of node (i, z) in the flat forest array. *)
lemma forest_label_correct (_i _z : int) :
  hoare [ M.__forest_label :
       to_uint i = _i
    /\ to_uint z = _z
    /\ _z <= spx_a
    ==>
       to_uint res = 2 ^ (spx_a + 1) - 2 ^ (spx_a + 1 - _z) + _i %% 2 ^ (spx_a - _z) ].
proof.
    conseq (forest_label_lbl _i _z).  (* the label, as lbl (its definition is our formula) *)
    move=> &hr [hi [hz hle]].         (* the arguments *)
    rewrite hi hz hle /= -hz.         (* only 0 <= z is left ... *)
    by case: (W32.to_uint_cmp z{hr}). (* ... as z is a word *)
qed.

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
   z and index i of the FORS forest, from its 2^z leaves F(skGen(..)). *)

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
      - exact ult_stop32.                      (* the node loop stops once its variant is <= 0 *)
      - move=> _. split.
        - exact hz.                            (* z is not written, so z <= a still holds *)
        - apply (ule_incr32 _ _ hle).          (* layer grows by one, so the variant shrinks ... *)
          move: hz le14_spx_a => /=. by smt(). (* ... as z <= a <= 14 < 2^32 - 1, so layer + 1 does not wrap *)

  (* while: code before the layer loop *)
  - auto. move=> &hr /= hz. split.
    - exact hz.                          (* z <= a holds initially *)
    - move=> layer0 _. exact ule_stop32. (* the layer loop stops once its variant is <= 0 *)
qed.

(* (SHAKE) Termination: __fors_node always terminates. *)
lemma fors_node_terminates : phoare [M.__fors_node : to_uint z <= spx_a ==> true] = 1%r.
proof.
  proc.                                       (* replace M.__fors_node by its body *)
  wp. call fors_node_inner_terminates. by wp. (* FORS: fors_node terminates*)
qed.

(* The tree height and index (words 6 and 7) keep the first 24 bytes ... *)
lemma top24_tree (a : adrs) (l j : int) : size a = 32 =>
  slice (setTreeIndex (setTreeHeight a l) j) 0 24 = slice a 0 24.
proof.
  move=> ha.                               (* 32 bytes *)
  rewrite /setHashAddress Xmss.slice0_cat. (* before the tree index *)
  - by rewrite /slice drop0 size_take // Xmss.size_chain.
  - rewrite Xmss.slice0_slice0 // /setChainAddress -catA Xmss.slice0_cat. (* before the tree height *)
    - by rewrite /slice drop0 size_take // ha.
    - by rewrite Xmss.slice0_slice0.       (* bytes 0 .. 23 *)
qed.

(* ... and 32 bytes. *)
lemma size_tree (a : adrs) (l j : int) : size a = 32 => size (setTreeIndex (setTreeHeight a l) j) = 32.
proof.
  move=> ha. (* each setter keeps 32 bytes *)
  by rewrite Xmss.size_hash // Xmss.size_chain.
qed.

(* fors_skGen reads only the first 24 bytes of ADRS: the layer and tree
   addresses (setTypeAndClear) and the key pair address. *)
lemma skGen_top24 (sk ps : bytes) (a b : adrs) (i : int) : size a = 32 => size b = 32 => slice a 0 24 = slice b 0 24 =>
  fors_skGen R.p sk ps a i = fors_skGen R.p sk ps b i.
proof.
  move=> ha hb h.                                                       (* the same first 24 bytes *)
  have h16 : slice a 0 16 = slice b 0 16.                               (* so the same first 16 *)
  - by rewrite -(Xmss.slice0_slice0 a 16 24) // h Xmss.slice0_slice0.
  have hk : slice a 20 24 = slice b 20 24.                              (* and the same key pair address *)
  - have e : forall (x : adrs), slice x 20 24 = drop 20 (slice x 0 24). (* bytes 20 .. 23 are in the first 24 *)
    - move=> x.
      by rewrite /slice drop0 /= drop_take.
    by rewrite !e h.                                                    (* of the same bytes *)
  rewrite /fors_skGen /= /getKeyPairAddress hk.                         (* the key pair address *)
  by rewrite (Xmss.clear_top a b).                                      (* and the cleared ADRS *)
qed.

(* The nodes under node i of height z fit 2^20: there are k 2^(a - l)
   nodes of height l in the forest. *)
lemma glob_bound (z i l : int) : 0 <= l <= z => z <= spx_a => 0 <= i < spx_k * 2 ^ (spx_a - z) =>
  2 ^ (z - l) * (i + 1) <= spx_k * 2 ^ (spx_a - l) /\ spx_k * 2 ^ (spx_a - l) <= 2 ^ 20.
proof.
  move=> hl hz hi.                         (* the bounds *)
  have hA := spx_a_bounds.                 (* 6 <= a <= 14 *)
  have hK := spx_k_bounds.                 (* 14 <= k <= 35 *)
  have hq : 0 < 2 ^ (z - l).               (* a positive factor *)
  - by apply StdOrder.IntOrder.expr_gt0.
  split.                                   (* the subtree, and the forest *)
  - rewrite (_ : spx_a - l = (z - l) + (spx_a - z)) 1:/# (pow2D (z - l) (spx_a - z)) 1,2:/#. (* split the exponent *)
    rewrite mulrCA.                        (* i + 1 <= k 2^(a - z) *)
    apply StdOrder.IntOrder.ler_pmul2l => /#.
  - have h14 : 2 ^ (spx_a - l) <= 2 ^ 14.  (* a <= 14 *)
    - apply StdOrder.IntOrder.ler_weexpn2l => /#.
    have := StdOrder.IntOrder.ler_pmul spx_k 64 (2 ^ (spx_a - l)) (2 ^ 14) _ _ _ _. (* k 2^(a - l) <= 64 2^14 *)
    - by done.
    - by smt(StdOrder.IntOrder.expr_ge0).
    - by smt(StdOrder.IntOrder.expr_ge0).
    - done.                                (* 2^(a - l) <= 2^14 *)
    by rewrite (_ : 2 ^ 20 = 64 * 2 ^ 14). (* = 2^20 *)
qed.

(* The local index of a node of the subtree of node i is in its tree. *)
lemma loc_in (i z l j : int) : 0 <= l <= z => z <= spx_a => 0 <= i =>
  2 ^ (z - l) * i <= j < 2 ^ (z - l) * (i + 1) =>
  0 <= j - off (i %/ 2 ^ (spx_a - z)) l < 2 ^ (spx_a - l).
proof.
  move=> hl hz hi hj.                               (* the bounds *)
  have [h1 h2] := loc_range i z l j hl hz hi hj.    (* the local range *)
  have : 0 <= 2 ^ (z - l) * (i %% 2 ^ (spx_a - z)). (* its start *)
  - apply StdOrder.IntOrder.mulr_ge0.               (* a power ... *)
    - by smt(StdOrder.IntOrder.expr_ge0).
    - smt(modz_ge0 StdOrder.IntOrder.expr_gt0).     (* ... times a remainder *)
  move: h1 h2.                                      (* the powers as atoms *)
  pose P := 2 ^ (z - l). pose M := i %% 2 ^ (spx_a - z). pose Q := 2 ^ (spx_a - l). (* as atoms *)
  smt().                                            (* linear arithmetic *)
qed.

(* One height down a tree starts at twice the offset. *)
lemma off_down (t l : int) : 1 <= l <= spx_a => off t (l - 1) = 2 * off t l.
proof.
  move=> hl.          (* one more *)
  rewrite /off (_ : spx_a - (l - 1) = (spx_a - l) + 1) 1:/#.
  rewrite exprS 1:/#. (* 2^(k + 1) *)
  by ring.
qed.

(* The two children of a node of the subtree of node i are in it too. *)
lemma child_rng (z l i j : int) : 1 <= l <= z => 2 ^ (z - l) * i <= j < 2 ^ (z - l) * (i + 1) =>
  2 ^ (z - (l - 1)) * i <= 2 * j /\ 2 * j + 1 < 2 ^ (z - (l - 1)) * (i + 1).
proof.
  move=> hl hj.                                                    (* a height above the leaves, a node of the subtree *)
  rewrite (_ : z - (l - 1) = (z - l) + 1) 1:/# exprS 1:/# -!mulrA. (* twice the nodes *)
  smt().                                                           (* twice the range *)
qed.

(* A node index plus k does not wrap: the forest has at most 2^20 nodes
   of a height. *)
lemma node_add (n : W32.t) (k P Q : int) : 0 <= k => to_uint n + k <= P => P <= Q => Q <= 2 ^ 20 =>
  to_uint (n + W32.of_int k) = to_uint n + k.
proof.
  move=> hk hP hQ h20.                                (* the bounds *)
  have e20 : 2 ^ 20 = 1048576.                        (* 2^20 *)
  - done.
  rewrite W32.to_uintD_small W32.of_uintK modz_small. (* small *)
  - by smt(W32.to_uint_cmp).
  - by smt(W32.to_uint_cmp).
  - by smt(W32.to_uint_cmp).
  - by done.
qed.

(* The forest of the procedure: after height layer, every node of the
   subtree of node i at the heights below layer is in the flat tree, at
   the place of its local index in tree t = i / 2^(a - z).

   Implementation: M.fors_node (Jasmin).
   Specification:  fors_node (FIPS205_FORS). *)
lemma fors_node_body_correct (_sk _ps : bytes) (_i _z _t : int) (_a : adrs) :
  hoare [ M.fors_node :
       to_list skseed = _sk /\ to_list pkseed = _ps /\ to_uint i = _i /\ to_uint z = _z
    /\ adrs_of adrs = _a /\ 0 <= _z <= spx_a /\ 0 <= _i < spx_k * 2 ^ (spx_a - _z)
    /\ _t = _i %/ 2 ^ (spx_a - _z)
    ==>
       to_list res.`1 = fors_node R.p _sk _i _z _ps _a /\ slice (adrs_of res.`2) 0 24 = slice _a 0 24 ].
proof.
  proc.                              (* replace the procedure by its body *)
  have e20 : 2 ^ 20 = 1048576.       (* 2^20 *)
  - done.
  have h32 : 1048576 < W32.modulus.  (* 2^20 < 2^32 *)
  - done.
  have hA := spx_a_bounds.           (* 6 <= a <= 14 *)
  have hn := Xmss.Hash.spx_n_bounds. (* 16 <= n <= 32 *)
  wp.                                (* the copies of the result *)
  ecall (Xmss.Wots.copy_nbytes_eq (Array_spx_n.init (fun i_0 => flat_tree.[to_uint node_addr + i_0]))). (* the root is copied *)
  wp.                                (* after the heights *)

  while (to_list skseed = _sk /\ to_list pkseed = _ps /\ to_uint i = _i /\ to_uint z = _z
      /\ 0 <= _z <= spx_a /\ 0 <= _i < spx_k * 2 ^ (spx_a - _z) /\ _t = _i %/ 2 ^ (spx_a - _z)
      /\ size _a = 32 /\ slice (adrs_of adrs) 0 24 = slice _a 0 24
      /\ to_uint layer <= _z + 1
      /\ (forall l j, 0 <= l < to_uint layer => 2 ^ (_z - l) * _i <= j < 2 ^ (_z - l) * (_i + 1) =>
            tnode _t flat_tree j l = fors_node R.p _sk j l _ps _a)
      /\ (to_uint layer = _z + 1 => to_uint node_addr = lbl (_i - off _t _z) _z * spx_n)). (* the heights below layer are done *)

  (* while: code in the layer loop *)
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

    (* while: code in the node loop *)
    - wp.                      (* the step to the next node *)
      have hK := spx_k_bounds. (* 14 <= k <= 35 *)

      if. (* a leaf, or a parent *)

      (* if: layer = 0 *)
      - seq 7 : (to_list skseed = _sk /\ to_list pkseed = _ps /\ to_uint i = _i /\ to_uint z = _z
            /\ 0 <= _z <= spx_a /\ 0 <= _i < spx_k * 2 ^ (spx_a - _z) /\ _t = _i %/ 2 ^ (spx_a - _z) /\ size _a = 32 /\ layer = W32.zero
            /\ to_uint rightmost = 2 ^ _z * (_i + 1) /\ 2 ^ _z * _i <= to_uint node < 2 ^ _z * (_i + 1)
            /\ (forall j0, 2 ^ _z * _i <= j0 < to_uint node => tnode _t flat_tree j0 0 = fors_node R.p _sk j0 0 _ps _a)
            /\ adrs_of adrs = setTreeIndex (setTreeHeight _a 0) (to_uint node)
            /\ to_uint node_addr = (to_uint node - off _t 0) * spx_n
            /\ to_uint avail_nodes = to_uint rightmost - to_uint node
            /\ 2 ^ _z * (_i + 1) <= spx_k * 2 ^ spx_a /\ spx_k * 2 ^ spx_a <= 2 ^ 20). (* the leaf address and its place *)
        - wp.                                                        (* node_addr and avail_nodes *)
          ecall (forest_label_lbl (to_uint node) (to_uint layer)).   (* the label of node *)
          ecall (Adrs.adrs_set_tree_index_correct (adrs_of adrs) (to_uint node)). (* tree index node *)
          ecall (Adrs.adrs_set_tree_height_correct (adrs_of adrs) (to_uint layer)). (* tree height 0 *)
          skip => &hr [#] hsk hps hi hz hz0 hz1 hi0 hi1 ht ha hadr hlay hlow hrt hn0 hn1 hcur hna hult hl0. (* the state before *)
          have hL0 : to_uint layer{hr} = 0.                          (* the leaves *)
          - by rewrite hl0.
          move: hrt hn0 hn1 hcur.                                    (* at height 0 *)
          rewrite hL0 /= => hrt hn0 hn1 hcur.
          rewrite W32.ultE in hult.                                  (* node < rightmost *)
          have [hG hG20] := glob_bound _z _i 0 _ _ _.                (* the leaves fit 2^20 *)
          - by done.
          - by done.
          - by done.
          split.                                                     (* the tree height is 0 *)
          - done.
          - move=> _ a1 ha1 a2 ha2.                                  (* the two addresses *)
            split.
            - by smt().
            - move=> _ r.                                            (* the label *)
              have hs1 : size (adrs_of adrs{hr}) = 32.               (* 32 bytes *)
              - by apply AdrsProps.size_adrs_of.
              rewrite ha2 ha1 (Xmss.hash_chain_top _ _a) // /=.      (* the leaf address of the specification *)
              move=> hlb.                                            (* the label is node mod 2^a *)
              have hm := loc_mod _i _z 0 (to_uint node{hr}) _ _ _ _. (* which is node - off t 0 *)
              - by done.
              - by done.
              - by done.
              - by smt().
              have [hl1 hl2] := loc_range _i _z 0 (to_uint node{hr}) _ _ _ _. (* within the tree *)
              - by done.
              - by done.
              - by done.
              - by smt().
              rewrite -ht in hm.                                     (* tree t *)
              rewrite -ht in hl1.                                    (* tree t *)
              have hz0' : _z - 0 = _z.                               (* z - 0 *)
              - by ring.
              have ha0' : spx_a - 0 = spx_a.                         (* a - 0 *)
              - by ring.
              move: hl1 hl2 hm hG hG20.                              (* without the - 0 *)
              rewrite hz0' ha0' => hl1 hl2 hm hG hG20.
              split.                                                 (* the unchanged facts *)
              - by done.
              - split.
                - by done.
                - split.
                  - by done.
                  - split.
                    - by done.
                    - split.
                      - by done.
                      - split.
                        - by done.
                        - split.
                          - by done.
                          - split.
                            - by done.
                            - split.
                              - by done.
                              - split.
                                - by done.
                                - split.
                                  - by smt().
                                  - split.
                                    - by done.
                                    - split.                         (* node_addr *)
                                      - have hlb' : to_uint r = lbl (to_uint node{hr} - off _t 0) 0. (* the local label *)
                                        - by rewrite hlb hm.
                                        have hloc := loc_in _i _z 0 (to_uint node{hr}) _ _ _ _. (* the local index is in the tree *)
                                        - by done.
                                        - by done.
                                        - by done.
                                        - by smt().
                                        rewrite -ht in hloc.         (* of tree t *)
                                        rewrite (lbl_addr _ (to_uint node{hr} - off _t 0) 0) //. (* the label times n does not wrap *)
                                        smt().                       (* height 0 *)
                                      - split.                       (* rightmost - node does not wrap *)
                                        - by rewrite W32.to_uintB 1:W32.uleE /#.
                                        - by split => //.            (* the bounds *)

        - if. (* four leaves, or one *)

          (* if: 4 <= avail_nodes *)
          - wp.                                                          (* the writes *)
            ecall (fors_leaves_x4_lanes _sk _ps adrs (to_uint node)).    (* four leaves (fors_leaves_x4_lanes) *)
            wp.                                                          (* the state before *)
            skip => &hr [#] hsk hps hi hz hz0 hz1 hi0 hi1 ht ha hl0 hrt hn0 hn1 hcur hadn hna hav hG hG20 h4.
            rewrite W32.uleE /= hav in h4.                               (* node + 4 <= rightmost *)
            split.                                                       (* the precondition *)
            - split.                                                     (* SK.seed *)
              - by done.
              - split.                                                   (* PK.seed, ADRS, node *)
                - done.
                - split.
                  - done.
                  - split.
                    - done.
                    - split.                                             (* node >= 0 *)
                      - by smt(W32.to_uint_cmp).
                      - move: hG hG20 h32 h4.                            (* node + 4 < 2^32 *)
                        rewrite e20 hrt. pose P := 2 ^ _z * (_i + 1). pose R := spx_k * 2 ^ spx_a. (* the products as atoms *)
                        smt().
            - move=> _ lv hlanes /=.                                     (* the four leaves *)
              have hL0 : to_uint layer{hr} = 0.                          (* height 0 *)
              - by rewrite hl0.
              have hs : size (adrs_of adrs{hr}) = 32.                    (* 32 bytes *)
              - by apply AdrsProps.size_adrs_of.
              have htop : slice (adrs_of adrs{hr}) 0 24 = slice _a 0 24. (* the first 24 bytes are kept *)
              - by rewrite hadn top24_tree.
              have hN4 := node_add node{hr} 4 _ _ _ _ hG hG20.           (* node + 4 does not wrap *)
              - by done.
              - by smt().
              rewrite hL0 hN4 /=.                                        (* height 0, node + 4 *)
              split.                                                     (* the unchanged facts *)
              - by done.
              - split.
                - by done.
                - split.
                  - by done.
                  - split.
                    - by done.
                    - split.
                      - by done.
                      - split.
                        - by done.
                        - split.
                          - by done.
                          - split.
                            - by done.
                            - split.                                     (* the first 24 bytes *)
                              - by exact htop.
                              - split.                                   (* the bounds *)
                                - by done.
                                - split.
                                  - by smt().
                                  - split.
                                    - by done.
                                    - split.
                                      - by smt().
                                      - split.                           (* z = 0 has one leaf, not four *)
                                        - move=> j0 hj0.                 (* a leaf left of node + 4 *)
                                          have hloc := loc_in _i _z 0 j0 _ _ _ _. (* the local index is in the tree *)
                                          - by done.
                                          - by done.
                                          - by done.
                                          - by smt().
                                          rewrite -ht in hloc.           (* of tree t *)
                                          case: (j0 < to_uint node{hr}) => hjl. (* an old leaf, or a new one *)
                                          - rewrite /tnode (lnode_keep flat_tree{hr} _ (to_uint node_addr{hr}) (to_uint node_addr{hr} + sk_bytes)). (* an old leaf keeps its bytes *)
                                            - move=> k hk /=.            (* outside the write *)
                                              rewrite ifF /#.
                                            - smt().                     (* height 0 *)
                                            - exact hloc.                (* in the tree *)
                                            - rewrite lbl0 hna.          (* left of the write *)
                                              left.
                                              apply StdOrder.IntOrder.ler_pmul2r => /#.
                                            - rewrite -/(tnode _t flat_tree{hr} j0 0). (* the invariant *)
                                              apply hcur => /#.
                                          - rewrite /tnode (lnode_in _ (fun k => lv.[(j0 - to_uint node{hr}) * spx_n + k])). (* a new leaf is lane j0 - node *)
                                            - smt().                     (* height 0 *)
                                            - exact hloc.                (* in the tree *)
                                            - move=> k hk /=.            (* byte k *)
                                              have h1 : (to_uint node{hr} - off _t 0) * spx_n <= (j0 - off _t 0) * spx_n. (* after the start ... *)
                                              - apply StdOrder.IntOrder.ler_pmul2r => /#.
                                              have h2 : (j0 - off _t 0 + 1) * spx_n <= (to_uint node{hr} - off _t 0 + 4) * spx_n. (* ... and before the end *)
                                              - apply StdOrder.IntOrder.ler_pmul2r => /#.
                                              rewrite lbl0 hna /sk_bytes ifT 1:/#. (* inside the write *)
                                              congr.                     (* the offset *)
                                              ring.
                                            - have := hlanes (j0 - to_uint node{hr}) _. (* the lane *)
                                              - by smt().
                                              rewrite /Xmss.Hash.lane => ->. (* is F of the secret value ... *)
                                              rewrite fors_node0 hadn Xmss.tree_again // (skGen_top24 _ _ (setTreeIndex (setTreeHeight _a 0) (to_uint node{hr})) _a) ?size_tree ?top24_tree //. (* ... of leaf j0 *)
                                              have -> : to_uint node{hr} + (j0 - to_uint node{hr}) = j0. (* the index *)
                                              - by ring.
                                              done.
                                        - move=> h0.
                                          move: hn0 h4.
                                          by rewrite hrt -h0 expr0 /#.

          (* if: avail_nodes < 4 *)
          - wp.                                                          (* the second write *)
            ecall (Xmss.Hash.F_correct _ps (adrs_of adrs) (to_list (Array_spx_n.init (fun i_0 => flat_tree.[to_uint node_addr + i_0])))). (* F (F_correct) *)
            wp.                                                          (* the first write *)
            ecall (fors_skgen_correct _sk _ps (adrs_of adrs) (to_uint node)). (* the secret value (fors_skgen_correct) *)
            skip => &hr [#] hsk hps hi hz hz0 hz1 hi0 hi1 ht ha hl0 hrt hn0 hn1 hcur hadn hna hav hG hG20 h4. (* the state before *)
            split.                                                       (* the arguments of skGen *)
            - done.
            - move=> _ sk hskv /=.                                       (* the secret value *)
              have hL0 : to_uint layer{hr} = 0.                          (* height 0 *)
              - by rewrite hl0.
              have hs : size (adrs_of adrs{hr}) = 32.                    (* 32 bytes *)
              - by apply AdrsProps.size_adrs_of.
              have htop : slice (adrs_of adrs{hr}) 0 24 = slice _a 0 24. (* the first 24 bytes are kept *)
              - by rewrite hadn top24_tree.
              have hloc := loc_in _i _z 0 (to_uint node{hr}) _ _ _ _.    (* the local index is in the tree *)
              - by done.
              - by done.
              - by done.
              - by done.
              rewrite -ht in hloc.                                       (* of tree t *)
              have [hb0 hb1] := lbl_bound (to_uint node{hr} - off _t 0) 0 _ hloc. (* the node fits the flat tree *)
              - by smt().
              rewrite lbl0 in hb0.                                       (* the local index *)
              rewrite lbl0 in hb1.                                       (* the local index *)
              have hrb : forall (x : W8.t Array_spx_n.t) (ft : W8.t Array_fors_tree_bytes.t),
                to_list (Array_spx_n.init (fun i_0 => (Array_fors_tree_bytes.init (fun i_1 => if to_uint node_addr{hr} <= i_1 < to_uint node_addr{hr} + spx_n then x.[i_1 - to_uint node_addr{hr}] else ft.[i_1])).[to_uint node_addr{hr} + i_0])) = to_list x. (* a written node reads back *)
              - move=> x ft.                                             (* bytewise *)
                rewrite /Array_spx_n.to_list.
                apply eq_in_mkseq => k hk /=.
                rewrite Array_spx_n.initiE 1:// /= Array_fors_tree_bytes.initiE /=. (* the reads *)
                - rewrite hna.                                           (* the local index as an atom *)
                  move: hb0 hb1. pose N := to_uint node{hr} - off _t 0. move=> hb0 hb1. (* N: the local index *)
                  have : 0 <= N * spx_n.                                 (* the start *)
                  - apply StdOrder.IntOrder.mulr_ge0 => //.
                  move: hb1.                                             (* in bounds *)
                  rewrite mulrDl /= => /#.
                - rewrite ifT 1:/#.                                      (* inside the write *)
                  congr.
                  by ring.
              split.                                                     (* the arguments of F *)
              - done.
              - move=> _ r hF.                                           (* the leaf *)
                rewrite hrb hskv in hF.                                  (* is F of the secret value *)
                have hN1 : to_uint (node{hr} + W32.one) = to_uint node{hr} + 1. (* node + 1 does not wrap *)
                - apply (node_add _ 1 _ _ _ _ hG hG20) => /#.
                rewrite hL0 hN1 /=.                                      (* height 0, node + 1 *)
                split.                                                   (* the unchanged facts *)
                - by done.
                - split.
                  - by done.
                  - split.
                    - by done.
                    - split.
                      - by done.
                      - split.
                        - by done.
                        - split.
                          - by done.
                          - split.
                            - by done.
                            - split.
                              - by done.
                              - split.                                   (* the first 24 bytes *)
                                - by exact htop.
                                - split.                                 (* the bounds *)
                                  - by done.
                                  - split.
                                    - by smt().
                                    - split.
                                      - by done.
                                      - split.
                                        - by smt().
                                        - split.                         (* z = 0: the root address *)
                                          - move=> j0 hj0.               (* a leaf left of node + 1 *)
                                            have hlocj := loc_in _i _z 0 j0 _ _ _ _. (* the local index is in the tree *)
                                            - by done.
                                            - by done.
                                            - by done.
                                            - by smt().
                                            rewrite -ht in hlocj.        (* of tree t *)
                                            case: (j0 < to_uint node{hr}) => hjl. (* an old leaf, or the new one *)
                                            - have hout : (lbl (j0 - off _t 0) 0 + 1) * spx_n <= to_uint node_addr{hr} \/ to_uint node_addr{hr} + spx_n <= lbl (j0 - off _t 0) 0 * spx_n. (* the old leaf is left of the writes *)
                                              - rewrite lbl0 hna.        (* by its index *)
                                                left.
                                                apply StdOrder.IntOrder.ler_pmul2r => /#.
                                              pose ft1 := Array_fors_tree_bytes.init (fun i_0 => if to_uint node_addr{hr} <= i_0 < to_uint node_addr{hr} + spx_n then sk.[i_0 - to_uint node_addr{hr}] else flat_tree{hr}.[i_0]). (* the tree after the first write *)
                                              rewrite /tnode (lnode_keep ft1 _ (to_uint node_addr{hr}) (to_uint node_addr{hr} + spx_n)) //. (* the second write keeps it *)
                                              - move=> k hk /=.          (* outside the write *)
                                                rewrite ifF /#.
                                              - smt().                   (* height 0 *)
                                              - rewrite /ft1 (lnode_keep flat_tree{hr} _ (to_uint node_addr{hr}) (to_uint node_addr{hr} + spx_n)) //. (* the first write keeps it *)
                                                - move=> k hk /=.        (* outside the write *)
                                                  rewrite ifF /#.
                                                - smt().                 (* height 0 *)
                                                - rewrite -/(tnode _t flat_tree{hr} j0 0). (* the invariant *)
                                                  apply hcur => /#.
                                            - have -> : j0 = to_uint node{hr}. (* the new leaf *)
                                              - by smt().
                                              rewrite /tnode (lnode_in _ (fun k => r.[k])) //. (* is the F output *)
                                              - smt().                   (* height 0 *)
                                              - move=> k hk /=.          (* inside the second write *)
                                                rewrite lbl0 hna ifT 1:/#.
                                                congr.
                                                by ring.
                                              - rewrite -/(Array_spx_n.to_list r) hF. (* F of the secret value *)
                                                by rewrite fors_node0 hadn (skGen_top24 _ _ (setTreeIndex (setTreeHeight _a 0) (to_uint node{hr})) _a) ?size_tree ?top24_tree. (* is leaf node *)
                                          - move=> h0 h1.
                                            by rewrite hna -h0 lbl0 /#.

      (* if: layer <> 0 *)
      - seq 14 : (to_list skseed = _sk /\ to_list pkseed = _ps /\ to_uint i = _i /\ to_uint z = _z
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
        - wp.                                                           (* avail_nodes and the products *)
          ecall (forest_label_lbl (to_uint node) (to_uint layer)).      (* the label of node *)
          ecall (Adrs.adrs_set_tree_index_correct (adrs_of adrs) (to_uint node)). (* tree index node *)
          ecall (Adrs.adrs_set_tree_height_correct (adrs_of adrs) (to_uint layer)). (* tree height layer *)
          wp.                                                           (* lnode *)
          ecall (forest_label_lbl (to_uint lnode_i) (to_uint lnode_z)). (* the label of the left child *)
          wp.                                                           (* the state before *)
          skip => &hr [#] hsk hps hi hz hz0 hz1 hi0 hi1 ht ha hadr hlay hlow hrt hn0 hn1 hcur hna hult hl0 /=.
          have hL1 : 1 <= to_uint layer{hr}.                            (* layer is not 0 *)
          - case: (to_uint layer{hr} = 0) => h.                         (* 0 would be ... *)
            - have : layer{hr} = W32.zero.                              (* ... the zero word *)
              - by rewrite -(W32.to_uintK layer{hr}) h.
              by rewrite hl0.                                           (* which it is not *)
            - by smt(W32.to_uint_cmp).
          rewrite W32.ultE hrt in hult.                                 (* node < rightmost *)
          have [hG hG20] := glob_bound _z _i (to_uint layer{hr}) _ _ _. (* the nodes fit 2^20 *)
          - by smt().
          - by done.
          - by done.
          have h21 : 2 * 1048576 < W32.modulus.                         (* 2^21 < 2^32 *)
          - done.
          have hlz : to_uint (layer{hr} - W32.one) = to_uint layer{hr} - 1. (* layer - 1 does not wrap *)
          - rewrite W32.to_uintB 1:W32.uleE //.
          have h2n : to_uint (node{hr} * W32.of_int 2) = 2 * to_uint node{hr}. (* nor 2 * node *)
          - rewrite W32.to_uintM_small /=.                              (* the product *)
            - move: hult hG hG20 h21.                                   (* is below 2^21 *)
              rewrite e20. pose P := 2 ^ (_z - to_uint layer{hr}) * (_i + 1). pose R := spx_k * 2 ^ (spx_a - to_uint layer{hr}). (* the products as atoms *)
              smt(W32.to_uint_cmp).
            - by ring.
          have hc0 : 2 ^ (_z - (to_uint layer{hr} - 1)) * _i <= 2 * to_uint node{hr} < 2 ^ (_z - (to_uint layer{hr} - 1)) * (_i + 1). (* the left child is in the subtree *)
          - have := child_rng _z (to_uint layer{hr}) _i (to_uint node{hr}) _ _ => /#.
          have hm := loc_mod _i _z (to_uint layer{hr}) (to_uint node{hr}) _ _ _ _. (* the local index of node *)
          - by smt().
          - by done.
          - by done.
          - by done.
          have hmc := loc_mod _i _z (to_uint layer{hr} - 1) (2 * to_uint node{hr}) _ _ _ hc0. (* and of its left child *)
          - by smt().
          - by done.
          - by done.
          have hloc := loc_in _i _z (to_uint layer{hr}) (to_uint node{hr}) _ _ _ _. (* node is in its tree *)
          - by smt().
          - by done.
          - by done.
          - by done.
          have hlocc := loc_in _i _z (to_uint layer{hr} - 1) (2 * to_uint node{hr}) _ _ _ hc0. (* and so is its left child *)
          - by smt().
          - by done.
          - by done.
          move: hm hmc hloc hlocc.                                      (* in tree t *)
          rewrite -ht off_down 1:/# => hm hmc hloc hlocc.
          have hcl : 2 * to_uint node{hr} - 2 * off _t (to_uint layer{hr}) = 2 * (to_uint node{hr} - off _t (to_uint layer{hr})). (* the child's local index *)
          - by ring.
          move: hmc hlocc.                                              (* is twice node's *)
          rewrite hcl => hmc hlocc.
          rewrite hlz h2n.                                              (* the child label arguments *)
          split.                                                        (* the child height *)
          - by smt().
          - move=> _ r1 hr1 a1 ha1 a2 ha2.                              (* its label, and the two addresses *)
            split.                                                      (* the height *)
            - by smt().
            - move=> _ r3 hr3.                                          (* the label of node *)
              have hs1 : size (adrs_of adrs{hr}) = 32.                  (* 32 bytes *)
              - by apply AdrsProps.size_adrs_of.
              rewrite ha2 ha1 (Xmss.hash_chain_top _ _a) //.            (* the node address of the specification *)
              split.                                                    (* the unchanged facts *)
              - by done.
              - split.
                - by done.
                - split.
                  - by done.
                  - split.
                    - by done.
                    - split.
                      - by done.
                      - split.
                        - by done.
                        - split.
                          - by done.
                          - split.
                            - by done.
                            - split.
                              - by done.
                              - split.                                  (* the lower heights *)
                                - by exact hlow.
                                - split.                                (* rightmost *)
                                  - by exact hrt.
                                  - split.                              (* node in range *)
                                    - by done.
                                    - split.                            (* the nodes left of node *)
                                      - by exact hcur.
                                      - split.                          (* the address *)
                                        - done.
                                        - split.                        (* lnode *)
                                          - rewrite (lbl_addr _ (2 * (to_uint node{hr} - off _t (to_uint layer{hr}))) (to_uint layer{hr} - 1)) //. (* does not wrap *)
                                            - by smt().
                                            - by rewrite hr1 hmc.       (* the local label *)
                                          - split.                      (* node_addr *)
                                            - rewrite (lbl_addr _ (to_uint node{hr} - off _t (to_uint layer{hr})) (to_uint layer{hr})) //. (* does not wrap *)
                                              - by smt().
                                              - by rewrite hr3 hm.      (* the local label *)
                                            - split.                    (* rightmost - node does not wrap *)
                                              - by rewrite W32.to_uintB 1:W32.uleE /#.
                                              - by rewrite -e20.        (* the bounds *)
        - have tl : forall (ft : W8.t Array_fors_tree_bytes.t) (a j l : int), a = lbl j l * spx_n => to_list (Array_spx_n.init (fun k => ft.[a + k])) = lnode ft j l. (* reading a node out of the flat tree *)
          - move=> ft a j l ->.                                         (* the node's offset *)
            rewrite /lnode /Array_spx_n.to_list.                        (* per byte *)
            apply eq_in_mkseq => k hk /=.
            by rewrite Array_spx_n.initiE.                              (* the same byte *)

          if. (* four parents at once, or one *)

          (* if: 4 <= avail_nodes *)
          - seq 2 : ((forall k, 0 <= k < 4 => w67.[2 * k] = layer /\ w67.[2 * k + 1] = node + W32.of_int k) /\ #pre). (* the lane addresses *)
            - while ((0 <= j <= 4 /\ forall k, 0 <= k < j => w67.[2 * k] = layer /\ w67.[2 * k + 1] = node + W32.of_int k) /\ #pre). (* lanes below j are set *)

              (* while: code in the lane loop *)
              - wp.                                     (* one lane *)
                skip => &hr [[[hj hw] hp] hlt] /=.
                split.
                - split.                                (* the counter *)
                  - by smt().
                  - move=> k hk.                        (* lane k *)
                    rewrite !Array8.get_setE 1..4:/#.
                    case: (k = j{hr}) => [-> /= | hkj]. (* the new lane *)
                    - by smt().
                    - have [h1 h2] : 2 * k <> 2 * j{hr} + 1 /\ 2 * k <> 2 * j{hr}. (* an older lane ... *)
                      - by smt().
                      have [h3 h4] : 2 * k + 1 <> 2 * j{hr} + 1 /\ 2 * k + 1 <> 2 * j{hr}. (* ... is not overwritten *)
                      - by smt().
                      rewrite h1 h2 h3 h4 /=.           (* the invariant *)
                      apply hw => /#.
                - done.

              (* while: code before the lane loop *)
              - wp.                                                      (* no lane is set yet *)
                skip => &hr hp /=.
                split.
                - split.                                                 (* the counter *)
                  - by smt().
                  - by rewrite -e20.                                     (* the invariant *)
                - move=> j0 w0 hj [[hj0 hw] hp'].                        (* after the loop *)
                  split.
                  - move=> k hk.                                         (* all four lanes *)
                    apply hw => /#.
                  - done.
            - seq 3 : ((forall l, 0 <= l < 4 => Xmss.Hash.lane parents l = fors_node R.p _sk (to_uint node + l) (to_uint layer) _ps _a) /\ #pre). (* the four parents *)
              - wp.                                                      (* the write-back of the children *)
                ecall (Xmss.thash_x4_2n_correct _ps adrs w67 children).  (* the four hashes (thash_x4_2n_correct) *)
                wp.                                                      (* the state before *)
                skip => &hr [hw [#] hsk hps hi hz hz0 hz1 hi0 hi1 ht ha hL0 hL1 hlow hrt hn0 hn1 hcur hadn hln hna hav hG hG20 h4] /=.
                split.                                                   (* the precondition *)
                - done.
                - move=> _ par hpar.                                     (* the parents *)
                  have hid : Array_fors_tree_bytes.init (fun i_0 => if to_uint lnode{hr} <= i_0 < to_uint lnode{hr} + lanes2_bytes then (Array_lanes2_bytes.init (fun i_1 => flat_tree{hr}.[to_uint lnode{hr} + i_1])).[i_0 - to_uint lnode{hr}] else flat_tree{hr}.[i_0]) = flat_tree{hr}. (* the children are written back unchanged *)
                  - apply Array_fors_tree_bytes.tP => k hk.              (* per byte *)
                    rewrite Array_fors_tree_bytes.initiE //=.
                    case: (to_uint lnode{hr} <= k < to_uint lnode{hr} + lanes2_bytes) => h //. (* a child byte *)
                    by rewrite Array_lanes2_bytes.initiE /#.             (* is copied back *)
                  rewrite hid /=.                                        (* the same tree *)
                  split.                                                 (* the rest is unchanged *)
                  - rewrite W32.uleE /= hav in h4.                       (* node + 4 <= rightmost *)
                    have hb : to_uint node{hr} + 4 <= 1048576.           (* the parents fit 2^20 *)
                    - move: hG hG20 h4.                                  (* node + 4 <= rightmost *)
                      rewrite e20 hrt. pose P := 2 ^ (_z - to_uint layer{hr}) * (_i + 1). pose R := spx_k * 2 ^ (spx_a - to_uint layer{hr}). (* the products as atoms *)
                      smt().
                    move=> l hl.                                         (* lane l *)
                    have hN : to_uint (node{hr} + W32.of_int l) = to_uint node{hr} + l. (* node + l does not wrap *)
                    - rewrite W32.to_uintD_small W32.of_uintK modz_small /#.
                    rewrite hpar // /Xmss.Hash.lane_adrs.                (* the hash of lane l *)
                    have [-> ->] := hw l hl.                             (* its height and index *)
                    rewrite AdrsProps.adrs_of_chain_hash hadn Xmss.tree_again // hN. (* the address of node + l *)
                    rewrite fors_nodeS 1:/#.                             (* the spec recursion *)
                    congr.
                    rewrite -(hlow (to_uint layer{hr} - 1) (2 * (to_uint node{hr} + l))) 1:/#. (* the left child *)
                    - have := child_rng _z (to_uint layer{hr}) _i (to_uint node{hr} + l) _ _ => /#.
                    - rewrite -(hlow (to_uint layer{hr} - 1) (2 * (to_uint node{hr} + l) + 1)) 1:/#. (* the right child *)
                      - have := child_rng _z (to_uint layer{hr}) _i (to_uint node{hr} + l) _ _ => /#.
                      - rewrite /Xmss.lane2 /tnode /lnode off_down 1:/#. (* as byte sequences *)
                        have -> : 2 * spx_n = spx_n + spx_n.             (* two nodes *)
                        - by ring.
                        rewrite mkseq_add 1,2:/#.                        (* one after the other *)
                        have hl4 : l = 0 \/ l = 1 \/ l = 2 \/ l = 3.     (* the lane *)
                        - by smt().
                        congr.                                           (* the two children *)
                        - apply eq_in_mkseq => k hk /=.                  (* a left child byte *)
                          rewrite Array_lanes2_bytes.initiE.             (* read from children *)
                          - by rewrite /lanes2_bytes /#.
                          - rewrite /= hln /lbl.                         (* its offset *)
                            congr.
                            by ring.
                        - apply eq_in_mkseq => k hk /=.                  (* a right child byte *)
                          rewrite Array_lanes2_bytes.initiE.             (* read from children *)
                          - by rewrite /lanes2_bytes /#.
                          - rewrite /= hln /lbl.                         (* its offset *)
                            congr.
                            by ring.
                  - by do! split => //.
              - exists* flat_tree.                                       (* the tree before the copies *)
                elim* => ft0.
                wp.                                                      (* node + 3 *)

                while ((0 <= j <= 4 /\ flat_tree = Array_fors_tree_bytes.init (fun k => if to_uint node_addr <= k < to_uint node_addr + j * spx_n then parents.[k - to_uint node_addr] else ft0.[k])) /\ (forall l, 0 <= l < 4 => Xmss.Hash.lane parents l = fors_node R.p _sk (to_uint node + l) (to_uint layer) _ps _a) /\ to_list skseed = _sk /\ to_list pkseed = _ps /\ to_uint i = _i /\ to_uint z = _z /\ 0 <= _z <= spx_a /\ 0 <= _i < spx_k * 2 ^ (spx_a - _z) /\ _t = _i %/ 2 ^ (spx_a - _z) /\ size _a = 32 /\ 1 <= to_uint layer <= _z /\ (forall l j0, 0 <= l < to_uint layer => 2 ^ (_z - l) * _i <= j0 < 2 ^ (_z - l) * (_i + 1) => tnode _t ft0 j0 l = fors_node R.p _sk j0 l _ps _a) /\ to_uint rightmost = 2 ^ (_z - to_uint layer) * (_i + 1) /\ 2 ^ (_z - to_uint layer) * _i <= to_uint node /\ to_uint node + 4 <= to_uint rightmost /\ (forall j0, 2 ^ (_z - to_uint layer) * _i <= j0 < to_uint node => tnode _t ft0 j0 (to_uint layer) = fors_node R.p _sk j0 (to_uint layer) _ps _a) /\ adrs_of adrs = setTreeIndex (setTreeHeight _a (to_uint layer)) (to_uint node) /\ to_uint node_addr = lbl (to_uint node - off _t (to_uint layer)) (to_uint layer) * spx_n /\ 2 ^ (_z - to_uint layer) * (_i + 1) <= spx_k * 2 ^ (spx_a - to_uint layer) /\ spx_k * 2 ^ (spx_a - to_uint layer) <= 2 ^ 20). (* the first j parents are copied *)

                (* while: code in the copy loop *)
                - wp.                                                (* the write *)
                  ecall (Xmss.Wots.copy_nbytes_eq (Array_spx_n.init (fun i0 => parents.[j * spx_n + i0]))). (* the copy of parent j *)
                  wp.                                                (* one parent *)
                  skip => &hr [] [] [hj hft] [#] hpar hsk hps hi hz hz0 hz1 hi0 hi1 ht ha hL0 hL1 hlow hrt hn0 hn4 hcur hadn hna hG hG20 hj4 /=.
                  move=> r ->.                                       (* the copy *)
                  split.                                             (* the rest is unchanged *)
                  - split.                                           (* the counter *)
                    - by smt().
                    - have hj3 : j{hr} = 0 \/ j{hr} = 1 \/ j{hr} = 2 \/ j{hr} = 3. (* the lane *)
                      - by smt().
                      have hjn : 0 <= j{hr} * spx_n <= 3 * spx_n.    (* its offset *)
                      - by smt().
                      have hloc3 := loc_in _i _z (to_uint layer{hr}) (to_uint node{hr} + 3) _ _ _ _. (* the last parent is in the tree *)
                      - by smt().
                      - by done.
                      - by done.
                      - by smt().
                      rewrite -ht in hloc3.                          (* tree t *)
                      have hsm := lbl_small (to_uint node{hr} + 3 - off _t (to_uint layer{hr})) (to_uint layer{hr}) _ hloc3. (* and fits 2^20 *)
                      - by smt().
                      have hl3 : lbl (to_uint node{hr} + 3 - off _t (to_uint layer{hr})) (to_uint layer{hr}) = lbl (to_uint node{hr} - off _t (to_uint layer{hr})) (to_uint layer{hr}) + 3. (* three nodes on *)
                      - rewrite /lbl.
                        by ring.
                      have haj : to_uint (node_addr{hr} + W64.of_int (j{hr} * spx_n)) = to_uint node_addr{hr} + j{hr} * spx_n. (* the address of parent j *)
                      - have hb : to_uint node_addr{hr} + 5 * spx_n <= 1048576. (* the parents are small *)
                        - move: hsm.                                 (* lbl_small *)
                          rewrite hl3 e20 hna => /#.
                        have hn64 : to_uint (W64.of_int (j{hr} * spx_n)) = j{hr} * spx_n. (* j n as a word *)
                        - rewrite W64.of_uintK modz_small /#.
                        rewrite W64.to_uintD_small hn64 //.          (* no wrap *)
                        by smt(W64.to_uint_cmp).
                      rewrite haj hft.                               (* per byte *)
                      apply Array_fors_tree_bytes.tP => k hk.
                      rewrite !Array_fors_tree_bytes.initiE //=.     (* the two trees *)
                      rewrite Array_fors_tree_bytes.initiE //=.      (* the tree before *)
                      case: (to_uint node_addr{hr} + j{hr} * spx_n <= k < to_uint node_addr{hr} + j{hr} * spx_n + spx_n) => hin. (* in parent j or not *)
                      - rewrite Array_spx_n.initiE 1:/# /= ifT 1:/#. (* a byte of parent j *)
                        congr.                                       (* its offset *)
                        by ring.
                      - congr => /#.                                 (* the other bytes *)
                  - by do! split => //.

                (* while: code before the copy loop *)
                - wp.                                                    (* the state before *)
                  skip => &hr [#] <- hpar hw hsk hps hi hz hz0 hz1 hi0 hi1 ht ha hL0 hL1 hlow hrt hn0 hn1 hcur hadn hln hna hav hG hG20 h4 /=.
                  rewrite W32.uleE /= hav in h4.                         (* node + 4 <= rightmost *)
                  split.                                                 (* the invariant at entry, and the exit *)
                  - split.                                               (* nothing is copied yet *)
                    - apply Array_fors_tree_bytes.tP => k hk.            (* the same tree *)
                      rewrite Array_fors_tree_bytes.initiE //= /#.
                    - rewrite -e20.
                      by smt().
                  - move=> ft j0 hj [[hj0 ->]] _ /=.                     (* after the copies *)
                    have -> : j0 = 4.                                    (* all four *)
                    - by smt().
                    have hN4 := node_add node{hr} 4 _ _ _ _ hG hG20.     (* node + 4 does not wrap *)
                    - by done.
                    - by smt().
                    have hlocn := loc_in _i _z (to_uint layer{hr}) (to_uint node{hr}) _ _ _ _. (* node is in its tree *)
                    - by smt().
                    - by done.
                    - by done.
                    - by done.
                    rewrite -ht in hlocn.                                (* tree t *)
                    rewrite hN4.                                         (* node + 4 *)
                    split.                                               (* the unchanged facts *)
                    - by done.
                    - split.
                      - by done.
                      - split.
                        - by done.
                        - split.
                          - by done.
                          - split.
                            - by done.
                            - split.
                              - by done.
                              - split.
                                - by done.
                                - split.
                                  - by done.
                                  - split.                               (* the first 24 bytes *)
                                    - by rewrite hadn top24_tree.
                                    - split.                             (* layer <= z *)
                                      - by done.
                                      - split.                           (* the lower heights *)
                                        - move=> l j1 hl hj1.            (* a node below *)
                                          have hloc1 := loc_in _i _z l j1 _ _ _ hj1. (* in its tree *)
                                          - by smt().
                                          - by done.
                                          - by done.
                                          rewrite -ht in hloc1.          (* tree t *)
                                          have hlt := lbl_lt (j1 - off _t l) l (to_uint node{hr} - off _t (to_uint layer{hr})) (to_uint layer{hr}) _ hloc1 _. (* it is stored before node *)
                                          - by smt().
                                          - by smt().
                                          rewrite /tnode (lnode_keep ft0 _ (to_uint node_addr{hr}) (to_uint node_addr{hr} + 4 * spx_n)). (* untouched *)
                                          - move=> k hk /=.              (* outside the writes *)
                                            rewrite ifF /#.
                                          - smt().                       (* the height *)
                                          - exact hloc1.                 (* the index *)
                                          - left.                        (* before node_addr *)
                                            rewrite hna.
                                            apply StdOrder.IntOrder.ler_pmul2r => /#.
                                          - rewrite -/(tnode _t ft0 j1 l). (* the invariant *)
                                            by apply hlow.
                                        - split.                         (* rightmost *)
                                          - done.
                                          - split.                       (* node + 4 in range *)
                                            - by smt().
                                            - split.                     (* the top height has one node, not four *)
                                              - move=> j1 hj1.           (* a node left of node + 4 *)
                                                have hloc1 := loc_in _i _z (to_uint layer{hr}) j1 _ _ _ _. (* in its tree *)
                                                - by smt().
                                                - by done.
                                                - by done.
                                                - by smt().
                                                rewrite -ht in hloc1.    (* tree t *)
                                                case: (j1 < to_uint node{hr}) => hjn. (* an older node, or a new one *)
                                                - have hm := lbl_mono (j1 - off _t (to_uint layer{hr})) (to_uint node{hr} - off _t (to_uint layer{hr})) (to_uint layer{hr}) _. (* stored before node *)
                                                  - by smt().
                                                  rewrite /tnode (lnode_keep ft0 _ (to_uint node_addr{hr}) (to_uint node_addr{hr} + 4 * spx_n)). (* untouched *)
                                                  - move=> k hk /=.      (* outside the writes *)
                                                    rewrite ifF /#.
                                                  - smt().               (* the height *)
                                                  - exact hloc1.         (* the index *)
                                                  - left.                (* before node_addr *)
                                                    rewrite hna.
                                                    apply StdOrder.IntOrder.ler_pmul2r => /#.
                                                  - rewrite -/(tnode _t ft0 j1 (to_uint layer{hr})). (* the invariant *)
                                                    apply hcur => /#.
                                                - have hl4 : 0 <= j1 - to_uint node{hr} < 4. (* its lane *)
                                                  - by smt().
                                                  have hlj : lbl (j1 - off _t (to_uint layer{hr})) (to_uint layer{hr}) = lbl (to_uint node{hr} - off _t (to_uint layer{hr})) (to_uint layer{hr}) + (j1 - to_uint node{hr}). (* its label *)
                                                  - rewrite /lbl.
                                                    by ring.
                                                  rewrite /tnode (lnode_in _ (fun k => parents{hr}.[(j1 - to_uint node{hr}) * spx_n + k])). (* a new node is a lane of parents *)
                                                  - smt().               (* the height *)
                                                  - exact hloc1.         (* the index *)
                                                  - move=> k hk /=.      (* byte k *)
                                                    have h1 : 0 <= (j1 - to_uint node{hr}) * spx_n. (* after the start ... *)
                                                    - apply StdOrder.IntOrder.mulr_ge0 => /#.
                                                    have h2 : (j1 - to_uint node{hr}) * spx_n + spx_n <= 4 * spx_n. (* ... and before the end *)
                                                    - by smt().
                                                    rewrite hlj hna ifT. (* inside the writes *)
                                                    - by smt().
                                                    - congr.             (* the offset *)
                                                      by ring.
                                                  - have := hpar (j1 - to_uint node{hr}) hl4. (* the lane *)
                                                    rewrite /Xmss.Hash.lane => ->. (* is the spec node *)
                                                    congr.               (* the same index *)
                                                    by ring.
                                              - move=> hLz.              (* the top layer: layer = z *)
                                                move: hn0 h4.
                                                by rewrite hrt hLz (_ : _z - _z = 0) 1:/# expr0 /#.

          (* if: avail_nodes < 4 *)
          - wp.                                                 (* the write-back of the parent *)
            ecall (Xmss.Hash.H_correct _ps (adrs_of adrs) (to_list buf_l) (to_list buf_r)). (* the hash of the two children *)
            ecall (Xmss.Wots.copy_nbytes_eq (Array_spx_n.init (fun i0 => flat_tree.[to_uint rnode + i0]))). (* the right child *)
            ecall (Xmss.Wots.copy_nbytes_eq (Array_spx_n.init (fun i0 => flat_tree.[to_uint lnode + i0]))). (* the left child *)
            wp.                                                 (* the invariant *)
            skip => &hr [#] hsk hps hi hz hz0 hz1 hi0 hi1 ht ha hL0 hL1 hlow hrt hn0 hn1 hcur hadn hln hna hav hG hG20 h4 /=.
            move=> bl -> br ->.                                 (* the children, and the address *)
            split.
            - done.
            - move=> _ r hr.                                    (* the parent *)
              have hN1 : to_uint (node{hr} + W32.one) = to_uint node{hr} + 1. (* node + 1 does not wrap *)
              - apply (node_add _ 1 _ _ _ _ hG hG20) => /#.
              have hc0 : 2 ^ (_z - (to_uint layer{hr} - 1)) * _i <= 2 * to_uint node{hr} < 2 ^ (_z - (to_uint layer{hr} - 1)) * (_i + 1). (* the left child is in the subtree *)
              - have := child_rng _z (to_uint layer{hr}) _i (to_uint node{hr}) _ _ => /#.
              have hlocn := loc_in _i _z (to_uint layer{hr}) (to_uint node{hr}) _ _ _ _. (* node is in its tree *)
              - by smt().
              - by done.
              - by done.
              - by done.
              have hlocc := loc_in _i _z (to_uint layer{hr} - 1) (2 * to_uint node{hr}) _ _ _ hc0. (* and so is its left child *)
              - by smt().
              - by done.
              - by done.
              move: hlocn hlocc.                                (* in tree t *)
              rewrite -ht off_down 1:/# => hlocn hlocc.
              have hcl : 2 * to_uint node{hr} - 2 * off _t (to_uint layer{hr}) = 2 * (to_uint node{hr} - off _t (to_uint layer{hr})). (* the child's local index *)
              - by ring.
              move: hlocc.                                      (* is twice node's *)
              rewrite hcl => hlocc.
              have hsm := lbl_small (2 * (to_uint node{hr} - off _t (to_uint layer{hr}))) (to_uint layer{hr} - 1) _ hlocc. (* the children fit 2^20 *)
              - by smt().
              have hrn : to_uint (lnode{hr} + W64.of_int spx_n) = lbl (2 * (to_uint node{hr} - off _t (to_uint layer{hr})) + 1) (to_uint layer{hr} - 1) * spx_n. (* rnode *)
              - have hn64 : to_uint (W64.of_int spx_n) = spx_n. (* n as a word *)
                - rewrite W64.of_uintK modz_small /#.
                rewrite W64.to_uintD_small hn64.                (* no wrap *)
                - move: hsm.
                  rewrite e20 -hln.
                  by smt(W64.to_uint_cmp).
                - rewrite hln lblS.                             (* the next label *)
                  by ring.
              have hc1 : to_list (Array_spx_n.init (fun i0 => flat_tree{hr}.[to_uint lnode{hr} + i0])) = fors_node R.p _sk (2 * to_uint node{hr}) (to_uint layer{hr} - 1) _ps _a. (* the left child *)
              - rewrite (tl _ _ _ _ hln) -(hlow (to_uint layer{hr} - 1) (2 * to_uint node{hr})) 1:/# 1:// /tnode off_down 1:/#. (* a node of the tree *)
                congr.                                          (* its local index *)
                by ring.
              have hc2 : to_list (Array_spx_n.init (fun i0 => flat_tree{hr}.[to_uint (lnode{hr} + W64.of_int spx_n) + i0])) = fors_node R.p _sk (2 * to_uint node{hr} + 1) (to_uint layer{hr} - 1) _ps _a. (* the right child *)
              - rewrite (tl _ _ _ _ hrn) -(hlow (to_uint layer{hr} - 1) (2 * to_uint node{hr} + 1)) 1:/#. (* a node of the tree *)
                - have := child_rng _z (to_uint layer{hr}) _i (to_uint node{hr}) _ _ => /#.
                - rewrite /tnode off_down 1:/#.                 (* its local index *)
                  congr.
                  by ring.
              have hspec : to_list r = fors_node R.p _sk (to_uint node{hr}) (to_uint layer{hr}) _ps _a. (* the parent is the spec node *)
              - rewrite (fors_nodeS _sk _ps (to_uint node{hr}) (to_uint layer{hr}) _a) 1:/#. (* the spec recursion *)
                by rewrite hr hc1 hc2 hadn.                     (* the same hash *)
              rewrite hN1 /=.                                   (* node + 1 *)
              split.                                            (* the unchanged facts *)
              - by done.
              - split.
                - by done.
                - split.
                  - by done.
                  - split.
                    - by done.
                    - split.
                      - by done.
                      - split.
                        - by done.
                        - split.
                          - by done.
                          - split.                              (* the first 24 bytes *)
                            - by rewrite hadn top24_tree.
                            - split.                            (* layer <= z *)
                              - by done.
                              - split.                          (* the lower heights *)
                                - move=> l j0 hl hj.            (* a node below *)
                                  have hloc1 := loc_in _i _z l j0 _ _ _ hj. (* in its tree *)
                                  - by smt().
                                  - by done.
                                  - by done.
                                  rewrite -ht in hloc1.         (* tree t *)
                                  have hlt := lbl_lt (j0 - off _t l) l (to_uint node{hr} - off _t (to_uint layer{hr})) (to_uint layer{hr}) _ hloc1 _. (* it is stored before node *)
                                  - by smt().
                                  - by smt().
                                  rewrite /tnode (lnode_keep flat_tree{hr} _ (to_uint node_addr{hr}) (to_uint node_addr{hr} + spx_n)). (* untouched *)
                                  - move=> k hk /=.             (* outside the write *)
                                    rewrite ifF /#.
                                  - smt().                      (* the height *)
                                  - exact hloc1.                (* the index *)
                                  - left.                       (* before node_addr *)
                                    rewrite hna.
                                    apply StdOrder.IntOrder.ler_pmul2r => /#.
                                  - rewrite -/(tnode _t flat_tree{hr} j0 l). (* the invariant *)
                                    by apply hlow.
                                - split.                        (* rightmost *)
                                  - done.
                                  - split.                      (* node + 1 in range *)
                                    - by smt().
                                    - split.                    (* the current height *)
                                      - move=> j0 hj.           (* a node left of node + 1 *)
                                        have hloc1 := loc_in _i _z (to_uint layer{hr}) j0 _ _ _ _. (* in its tree *)
                                        - by smt().
                                        - by done.
                                        - by done.
                                        - by smt().
                                        rewrite -ht in hloc1.   (* tree t *)
                                        case: (j0 < to_uint node{hr}) => hjn. (* an older node, or node itself *)
                                        - have hm := lbl_mono (j0 - off _t (to_uint layer{hr})) (to_uint node{hr} - off _t (to_uint layer{hr})) (to_uint layer{hr}) _. (* stored before node *)
                                          - by smt().
                                          rewrite /tnode (lnode_keep flat_tree{hr} _ (to_uint node_addr{hr}) (to_uint node_addr{hr} + spx_n)). (* untouched *)
                                          - move=> k hk /=.     (* outside the write *)
                                            rewrite ifF /#.
                                          - smt().              (* the height *)
                                          - exact hloc1.        (* the index *)
                                          - left.               (* before node_addr *)
                                            rewrite hna.
                                            apply StdOrder.IntOrder.ler_pmul2r => /#.
                                          - rewrite -/(tnode _t flat_tree{hr} j0 (to_uint layer{hr})). (* the invariant *)
                                            apply hcur => /#.
                                        - have -> : j0 = to_uint node{hr}. (* node itself *)
                                          - by smt().
                                          rewrite /tnode (lnode_in _ (fun k => r.[k])). (* the written node *)
                                          - smt().              (* the height *)
                                          - exact hlocn.        (* the index *)
                                          - move=> k hk /=.     (* inside the write *)
                                            rewrite ifT 1:/# hna.
                                            congr.
                                            by ring.
                                          - by rewrite -hspec /Array_spx_n.to_list. (* the parent *)
                                      - move=> hLz hNi.         (* the root's address *)
                                        by rewrite hna (_ : to_uint node{hr} = _i) 1:/# hLz.

    (* while: code before the node loop *)
    - auto => &hr [#] hsk hps hi hz hz0 hz1 hi0 hi1 ht ha hadr hlay hft hna hle /=. (* the code before the nodes *)
      rewrite W32.uleE hz in hle.                                       (* layer <= z *)
      pose L := to_uint layer{hr}.                                      (* the height *)
      have hL : 0 <= L.                                                 (* a height is not negative *)
      - by smt(W32.to_uint_cmp).
      have he : to_uint (z{hr} - layer{hr}) = _z - L.                   (* z - layer does not wrap *)
      - rewrite W32.to_uintB 1:W32.uleE /#.
      have hp2 : 1 <= 2 ^ (_z - L) <= 2 ^ 14.                           (* the bounds of pow *)
      - split.                                                          (* monotone in the exponent *)
        - by smt(StdOrder.IntOrder.exprn_ege1).
        - move=> _.
          apply StdOrder.IntOrder.ler_weexpn2l => /#.
      have [hG hG20] := glob_bound _z _i L _ _ _.                       (* the nodes fit 2^20 *)
      - by done.
      - by done.
      - by done.
      have hpw : to_uint (truncateu32 (SHL_64 W64.one (truncateu8 (z{hr} - layer{hr}))).`6) = 2 ^ (_z - L). (* pow = 2^(z - layer) *)
      - rewrite W2u32.to_uint_truncateu32 XmssT.shl1 he 1:/# modz_small //. (* the shift (XmssT.shl1) *)
        have h14 : 2 ^ 14 < W32.modulus.                                (* and it fits 32 bits *)
        - done.
        move: hp2 h14.                                                  (* the powers as atoms *)
        pose P := 2 ^ (_z - L).
        pose Q := 2 ^ 14.
        smt().
      have h20 : 2 ^ 20 < W32.modulus.                                  (* 2^20 < 2^32 *)
      - done.
      have hK := spx_k_bounds.                                          (* 14 <= k <= 35 *)
      have hnd : to_uint (truncateu32 (SHL_64 W64.one (truncateu8 (z{hr} - layer{hr}))).`6 * i{hr}) = 2 ^ (_z - L) * _i. (* node = 2^(z - layer) * i *)
      - rewrite W32.to_uintM_small hpw hi //.                           (* no wrap ... *)
        have hb : 2 ^ (_z - L) * _i <= 2 ^ (_z - L) * (_i + 1).         (* ... below the subtree end ... *)
        - apply StdOrder.IntOrder.ler_pmul2l => /#.
        move: hb hG hG20 h20.                                           (* ... below 2^20 *)
        pose P := 2 ^ (_z - L) * _i. pose Q := 2 ^ (_z - L) * (_i + 1). (* as atoms ... *)
        pose R := spx_k * 2 ^ (spx_a - L). pose S := 2 ^ 20.            (* ... for smt *)
        smt().
      have hrt : to_uint (truncateu32 (SHL_64 W64.one (truncateu8 (z{hr} - layer{hr}))).`6 + truncateu32 (SHL_64 W64.one (truncateu8 (z{hr} - layer{hr}))).`6 * i{hr}) = 2 ^ (_z - L) * (_i + 1). (* rightmost = 2^(z - layer) * (i + 1) *)
      - rewrite W32.to_uintD_small hpw hnd //.                          (* no wrap *)
        - move: hG hG20 h20.                                            (* the subtree end *)
          rewrite (_ : 2 ^ (_z - L) + 2 ^ (_z - L) * _i = 2 ^ (_z - L) * (_i + 1)) 1:/#.
          pose Q := 2 ^ (_z - L) * (_i + 1).                            (* below 2^20 *)
          pose R := spx_k * 2 ^ (spx_a - L).
          pose S := 2 ^ 20.
          smt().
        - by ring.
      rewrite hnd hrt /=.                                               (* node and rightmost *)
      split.                                                            (* the invariant on entry, and the exit *)
      - do ! split => //.                                               (* the facts that are not hypotheses *)
        - by apply StdOrder.IntOrder.ler_pmul2l => /#.                  (* node <= rightmost *)
        - smt().                                                        (* no node of this height is done yet *)
        - move=> hLz.                                                   (* at the top height node is i ... *)
          have -> : _z - L = 0.
          - by smt().
          by rewrite expr0 /#.                                          (* ... not i + 1 *)
      - move=> ad ft nd na hexit [#] _ _ _ _ _ _ _ _ _ hsl hlz hlow hnd0 hnd1 hcur hna' hna2. (* after the nodes of this height *)
        rewrite W32.ultE hrt in hexit.                                  (* node = rightmost *)
        have hL1 : to_uint (layer{hr} + W32.one) = L + 1.               (* layer + 1 does not wrap *)
        - rewrite W32.to_uintD_small /= /#.
        rewrite hL1 /=.                                                 (* the next height *)
        split.                                                          (* the unchanged facts *)
        - by done.
        - split.
          - by done.
          - split.
            - by done.
            - split.
              - by done.
              - split.
                - by done.
                - split.
                  - by smt().
                  - split.
                    - by done.
                    - split.
                      - by done.
                      - split.
                        - by done.
                        - split.                                        (* layer + 1 <= z + 1 *)
                          - by smt().
                          - split.                                      (* the heights up to layer, and the root address *)
                            - move=> l j0 hl hj.                        (* a node of height l <= layer *)
                              case: (l < L) => hlt.                     (* below layer: unchanged *)
                              - by apply hnd0 => /#.
                              - have hlL : l = L.                       (* l = layer *)
                                - by smt().
                                rewrite hlL.                            (* height layer: just done *)
                                apply hna'.
                                move: hj.                               (* in range *)
                                rewrite hlL /#.
                            - move=> hLz.                               (* the top height ... *)
                              apply hna2 => //.
                              - by smt().
                              - move: hexit hnd1.                       (* ... has one node ... *)
                                have -> : _z - L = 0.
                                - by smt().
                                have h0 : _z - L = 0.                   (* ... as z - layer = 0 ... *)
                                - by smt().
                                move: hcur.                             (* ... so node = i + 1 *)
                                rewrite h0 expr0 /= => /#.

  (* while: code before the layer loop *)
  - auto => &hr [#] hsk hps hi hz ha hz0 hz1 hi0 hi1 ht /=.   (* the precondition *)
    split.                                                    (* the invariant at layer 0, and the exit *)
    - rewrite hsk hps hi hz ht -ha AdrsProps.size_adrs_of /=. (* nothing is done yet *)
      smt().                                                  (* the bounds *)
    - move=> ad ft lay na hexit [#] _ _ _ _ _ _ _ _ _ _ hsl hlay hft hna r ->. (* after the heights *)
      rewrite W32.uleE hz /= in hexit.                        (* layer > z *)
      have hl : to_uint lay = _z + 1.                         (* so layer = z + 1 *)
      - by smt().
      split.                                                  (* the address keeps its top *)
      - rewrite -(hft _z _i) 1,2:/#.                          (* the root is node i of height z ... *)
        rewrite /tnode /lnode -hna 1://.                      (* ... at node_addr *)
        apply (eq_from_nth W8.zero).                          (* bytewise *)
        - by rewrite Array_spx_n.size_to_list size_mkseq.     (* n bytes *)
        - move=> k.                                           (* byte k *)
          rewrite Array_spx_n.size_to_list => hk.
          rewrite /Array_spx_n.to_list !nth_mkseq 1,2:/# /= Array_spx_n.initiE /#. (* the copied byte *)
      - by exact hsl.
qed.

(* __fors_node computes the node of the specification, and keeps the first
   24 bytes of ADRS (the layer, tree and key pair addresses).

   Implementation: M.__fors_node (Jasmin).
   Specification:  fors_node (FIPS205_FORS). *)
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
  proc.                                               (* replace the procedure by its body *)
  wp.                                                 (* the copies of the results *)
  ecall (fors_node_body_correct _sk_seed _pk_seed _i _z (_i %/ 2 ^ (spx_a - _z)) _a). (* the forest (fors_node_body_correct), in tree i / 2^(a - z) *)
  by auto => &hr /> hsk hps hi hz ha hz0 hz1 hi0 hi1. (* the arguments are passed on *)
qed.

(* (SHAKE) Correctness: if __fors_node terminates, its result is the one of
   the specification (partial correctness).

   Implementation: M.__fors_node (Jasmin).
   Specification:  fors_node (FIPS205_FORS). *)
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
   path. *)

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
      - move=> _. exact (ult_incr32 _ _ h).   (* j grows by one, so the variant shrinks *)

    (* while: code before the height loop *)
    - wp. call fors_skgen_terminates. auto. (* FORS: fors_skgen always terminates *)
      move=> &hr [h <-] j0. split.
      - exact ult_stop32.                   (* the height loop stops once its variant is <= 0 *)
      - move=> _. exact (ult_incr _ _ h).   (* i grows by one, so the tree variant shrinks *)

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

(* fors_node only reads the first 24 bytes of ADRS (layer, tree and key
   pair address): the type, height and index are set before each use. *)
lemma fors_node_top24 (sk ps : bytes) (j z : int) (a b : adrs) : size a = 32 => size b = 32 => slice a 0 24 = slice b 0 24 =>
  fors_node R.p sk j z ps a = fors_node R.p sk j z ps b.
proof.
  move=> ha hb h.                                                  (* the same first 24 bytes; the fold over the heights *)
  rewrite /fors_node.
  elim: (rev (range 1 (z + 1))) j => [|z0 zs ih] j /=.             (* by induction on the heights left *)
  - by rewrite (skGen_top24 _ _ a b) // (Xmss.hash_chain_top a b). (* the leaf: the same secret value and hash *)
  - by rewrite !ih (Xmss.hash_chain_top a b).                      (* a parent: the same children and hash *)
qed.

(* A list of k m blocks, as k groups of m blocks. *)
lemma flatten_range_mul (f : int -> bytes) (k m : int) : 0 <= k => 0 <= m =>
  flatten (map f (range 0 (k * m))) = flatten (map (fun i => flatten (map (fun q => f (i * m + q)) (range 0 m))) (range 0 k)).
proof.
  move=> hk hm.                                            (* by induction on k *)
  elim: k hk => [|k hk ih].
  - rewrite (range_geq 0 (0 * m)) 1:/# (range_geq 0 0) //. (* no block *)
  - rewrite (range_cat (k * m)) 1:/#.                      (* the first k m blocks, then m more *)
    - by smt().
    - rewrite map_cat flatten_cat ih rangeSr // map_rcons -cats1 flatten_cat flatten_seq1 /=. (* the first k groups, then group k *)
      congr.                                               (* shift the last range by k m *)
      rewrite (_ : (k + 1) * m = m + k * m) 1:/# (_ : k * m = 0 + k * m) 1:// range_add -map_comp.
      congr.                                               (* block by block *)
      apply eq_map => q.
      rewrite /(\o) /=.                                    (* the same block *)
      done.                                                (* k m + q *)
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
  have hA := spx_a_bounds.                                      (* the bounds *)
  have hK := spx_k_bounds.
  rewrite flatten_range_mul 1,2:/# /fors_sign /=.               (* k groups of a + 1 blocks *)
  rewrite -/spx_a -/spx_k.                                      (* tree i *)
  congr.
  apply eq_map => i /=.
  rewrite (range_ltn 0 (spx_a + 1)) 1:/# map_cons flatten_cons. (* its first block, then a more *)
  have hd : forall q, 0 <= q <= spx_a => (i * (spx_a + 1) + q) %/ (spx_a + 1) = i /\ (i * (spx_a + 1) + q) %% (spx_a + 1) = q. (* block i (a + 1) + q *)
  - move=> q hq.                                                (* is in tree i, at q *)
    split.                                                      (* the quotient, then the remainder *)
    - rewrite divzMDl 1:/# divz_small /#.
    - rewrite modzMDl modz_small /#.
  congr.                                                        (* the secret value, then the path *)
  - have [h1 h2] := hd 0 _.                                     (* block i (a + 1) *)
    - by smt().
    by rewrite /= /fpiece /= h1 h2 /fidx.                       (* is the secret value *)
  - rewrite range_add -map_comp.                                (* the heights q + 1 *)
    congr.                                                      (* height q *)
    apply eq_in_map => q /mem_range hq.
    have [h1 h2] := hd (q + 1) _.                               (* block i (a + 1) + q + 1 *)
    - by smt().
    by rewrite /(\o) /fpiece /= (_ : 1 + q = q + 1) 1:/# h1 h2 /= (_ : q + 1 <> 0) 1:/# /= /fidx. (* is the node of height q *)
qed.

(* The signature array, read as k (a + 1) blocks of n bytes. *)
lemma fors_to_list_blocks (r : W8.t Array_fors_sig.t) (f : int -> bytes) :
  (forall c, 0 <= c < spx_k * (spx_a + 1) => size (f c) = spx_n) =>
  (forall c t, 0 <= c < spx_k * (spx_a + 1) => 0 <= t < spx_n => r.[c * spx_n + t] = nth W8.zero (f c) t) =>
  to_list r = flatten (map f (range 0 (spx_k * (spx_a + 1)))).
proof.
  move=> hf hr.                                                        (* n bytes per block, byte by byte *)
  have hn := Xmss.Hash.spx_n_bounds.                                   (* the bounds *)
  have hA := spx_a_bounds.
  have hK := spx_k_bounds.
  have hc0 : 0 <= spx_k * (spx_a + 1).                                 (* the number of blocks *)
  - apply StdOrder.IntOrder.mulr_ge0 => /#.
  have hsz : forall x, x \in map f (range 0 (spx_k * (spx_a + 1))) => size x = spx_n. (* every block has n bytes *)
  - move=> x /mapP [c [/mem_range hc ->]].                             (* by hf *)
    by apply hf.
  have hfs : fors_sig = spx_k * (spx_a + 1) * spx_n.                   (* the signature size *)
  - rewrite /fors_sig.
    by ring.
  apply (eq_from_nth W8.zero).                                         (* byte by byte *)
  - rewrite Array_fors_sig.size_to_list (EclibExtra.size_flatten' spx_n) // size_map size_range hfs. (* k (a + 1) n bytes *)
    smt().                                                             (* on both sides *)
  - move=> i.                                                          (* byte i *)
    rewrite Array_fors_sig.size_to_list hfs => hi.
    have hc : 0 <= i %/ spx_n < spx_k * (spx_a + 1).                   (* is in block i div n *)
    - split.                                                           (* both bounds *)
      - by smt(divz_ge0).
      - move=> _.
        rewrite ltz_divLR /#.
    rewrite (BitEncoding.BitChunking.nth_flatten W8.zero spx_n).       (* byte i mod n of it *)
    - by apply/List.allP.
    - rewrite (nth_map 0 []) 1:size_range 1:/# nth_range 1:/# /=.      (* block i div n is f (i div n) *)
      rewrite -hr 1,2:/#.                                              (* by hr *)
      rewrite /Array_fors_sig.to_list nth_mkseq /= -?divz_eq // => /#. (* at (i div n) n + i mod n = i *)
qed.

(* x shifted left by e, without overflow. *)
lemma shl64_small (x : W64.t) (e : W32.t) : to_uint e < 64 => to_uint x * 2 ^ to_uint e < W64.modulus =>
  to_uint (SHL_64 x (truncateu8 e)).`6 = to_uint x * 2 ^ to_uint e.
proof.
  move=> he hb.                                             (* a shift below 64, no overflow *)
  rewrite /SHL_64 /shift_mask /=.                           (* the x86 semantics *)
  have ht : to_uint (truncateu8 e) = to_uint e.             (* e fits a byte *)
  - rewrite W4u8.to_uint_truncateu8 modz_small.
    - by smt(W32.to_uint_cmp).
    - by done.
  rewrite ht (modz_small (to_uint e)).                      (* the count is e *)
  - by smt(W32.to_uint_cmp).
  - case: (to_uint e = 0) => h0.                            (* no shift, or a shift *)
    - by rewrite h0 expr0 /= /flags_w /rflags_undefined /=. (* x is unchanged *)
    - rewrite /rflags_OF /= W64.to_uint_shl.                (* x 2^e ... *)
      - by smt(W32.to_uint_cmp).
      - rewrite modz_small //.                              (* ... does not wrap *)
        have := W64.to_uint_cmp x.                          (* the bounds *)
        have := StdOrder.IntOrder.expr_ge0 2 (to_uint e) _ => //.
        - smt(W32.to_uint_cmp).                             (* e >= 0 *)
        move=> _ hx.                                        (* 2^e >= 0 *)
        have hP : 0 <= 2 ^ to_uint e.
        - by apply StdOrder.IntOrder.expr_ge0.
        move: hb hP hx.                                     (* the power as an atom *)
        pose P := 2 ^ to_uint e.
        move=> hb hP hx.
        rewrite StdOrder.IntOrder.ger0_norm //.             (* the modulus is positive *)
        split.                                              (* x 2^e is in range *)
        - by apply StdOrder.IntOrder.mulr_ge0 => /#.
        - move=> _.
          exact hb.
qed.

(* The leaf index of tree i: (i << a) + idx. *)
lemma leaf_idx (i : W64.t) (x : W32.t) : to_uint i < spx_k => to_uint x < 2 ^ spx_a =>
  to_uint ((truncateu32 i `<<` W8.of_int spx_a) + x) = to_uint i * 2 ^ spx_a + to_uint x.
proof.
  move=> hi hx.                                                          (* a tree, a leaf of it *)
  have hA := spx_a_bounds.                                               (* the bounds *)
  have hK := spx_k_bounds.
  have hp : 2 ^ spx_a <= 2 ^ 14.                                         (* 2^a <= 2^14 *)
  - apply StdOrder.IntOrder.ler_weexpn2l => /#.
  have hti : to_uint (truncateu32 i) = to_uint i.                        (* i fits 32 bits *)
  - rewrite W2u32.to_uint_truncateu32 modz_small.
    - by smt(W64.to_uint_cmp).
    - by done.
  have hb : to_uint i * 2 ^ spx_a + to_uint x < 2 ^ 20.                  (* the index is below 2^20 *)
  - have h0 : 0 <= 2 ^ spx_a.                                            (* 2^a >= 0 *)
    - by apply StdOrder.IntOrder.expr_ge0.
    have hi0 := W64.to_uint_cmp i.                                       (* i >= 0 *)
    have e14 : 2 ^ 14 = 16384.                                           (* 2^14 *)
    - done.
    have e20 : 2 ^ 20 = 1048576.                                         (* 2^20 *)
    - done.
    rewrite e20.                                                         (* the power as an atom *)
    move: hp hx h0. rewrite e14. pose P := 2 ^ spx_a. move=> hp hx h0.   (* 2^a as an atom *)
    have : to_uint i * P <= 34 * 16384.                                  (* i 2^a <= 34 2^14 *)
    - apply StdOrder.IntOrder.ler_pmul => /#.
    smt().                                                               (* so the sum is small *)
  rewrite /(`<<`) W8.of_uintK /=.                                        (* the shift count *)
  rewrite (modz_small spx_a) 1:/#.                                       (* is a *)
  have hs : to_uint (truncateu32 i `<<<` spx_a) = to_uint i * 2 ^ spx_a. (* i << a is i 2^a *)
  - rewrite W32.to_uint_shl 1:/# hti modz_small //.                      (* no wrap *)
    rewrite StdOrder.IntOrder.ger0_norm //.                              (* the modulus is positive *)
    split.                                                               (* i 2^a >= 0 *)
    - apply StdOrder.IntOrder.mulr_ge0.
      - by smt(W64.to_uint_cmp StdOrder.IntOrder.expr_ge0).
      - by smt(W64.to_uint_cmp StdOrder.IntOrder.expr_ge0).
    - move=> _.
      move: hb.                                                          (* and below 2^20 *)
      have := W32.to_uint_cmp x.
      pose P := to_uint i * 2 ^ spx_a.
      smt().
  rewrite W32.to_uintD_small hs //.                                      (* the sum does not wrap *)
  move: hb.                                                              (* below 2^20 *)
  have := W32.to_uint_cmp x. have := W32.to_uint_cmp (truncateu32 i `<<<` spx_a). (* both are below 2^32 *)
  rewrite hs. pose P := to_uint i * 2 ^ spx_a.                           (* the shift as a product *)
  smt().
qed.

(* The index of a sibling in tree i at height j: (i << (a - j)) + s. *)
lemma sib_idx (i : W64.t) (j s : W32.t) : to_uint i < spx_k => to_uint j < spx_a => to_uint s < 2 ^ (spx_a - to_uint j) =>
  to_uint (truncateu32 (SHL_64 i (truncateu8 (W32.of_int spx_a - j))).`6 + s) = to_uint i * 2 ^ (spx_a - to_uint j) + to_uint s.
proof.
  move=> hi hj hs.                                                       (* a tree, a height, a node of that height *)
  have hA := spx_a_bounds.                                               (* the bounds *)
  have hK := spx_k_bounds.
  have hj0 := W32.to_uint_cmp j.                                         (* the words are >= 0 *)
  have hi0 := W64.to_uint_cmp i.
  have hs0 := W32.to_uint_cmp s.
  have he : to_uint (W32.of_int spx_a - j) = spx_a - to_uint j.          (* a - j does not wrap *)
  - rewrite W32.to_uintB 1:W32.uleE W32.of_uintK modz_small /#.
  have hp : 1 <= 2 ^ (spx_a - to_uint j) <= 2 ^ 14.                      (* 2^(a - j) is 1 .. 2^14 *)
  - split.                                                               (* monotone in the exponent *)
    - by smt(StdOrder.IntOrder.exprn_ege1).
    - move=> _.
      apply StdOrder.IntOrder.ler_weexpn2l => /#.
  have e14 : 2 ^ 14 = 16384.                                             (* 2^14 *)
  - done.
  have hb : to_uint i * 2 ^ (spx_a - to_uint j) <= 34 * 16384.           (* i 2^(a - j) is small *)
  - move: hp. rewrite e14. pose P := 2 ^ (spx_a - to_uint j). move=> hp. (* the power as an atom *)
    by apply StdOrder.IntOrder.ler_pmul => /#.                           (* i <= 34 *)
  have hsh := shl64_small i (W32.of_int spx_a - j) _ _.                  (* the shift *)
  - by rewrite he /#.
  - rewrite he.                                                          (* does not overflow *)
    move: hb.
    pose P := to_uint i * 2 ^ (spx_a - to_uint j).
    smt().
  rewrite he in hsh.                                                     (* i 2^(a - j) *)
  rewrite W32.to_uintD_small W2u32.to_uint_truncateu32 hsh modz_small //. (* the sum does not wrap *)
  - move: hb.                                                            (* the bound *)
    pose P := to_uint i * 2 ^ (spx_a - to_uint j).
    smt().
  - move: hb hs hp. rewrite e14. pose P := 2 ^ (spx_a - to_uint j). move=> hb hs hp. (* the power as an atom *)
    smt().                                                               (* the sum is below 2^32 *)
    rewrite StdOrder.IntOrder.ger0_norm //.                              (* the modulus is positive *)
    split.                                                               (* i 2^(a - j) >= 0 *)
    - apply StdOrder.IntOrder.mulr_ge0.
      - by smt(StdOrder.IntOrder.expr_ge0).
      - by smt(StdOrder.IntOrder.expr_ge0).
    - move=> _.
      move: hb.                                                          (* and below 2^32 *)
      pose P := to_uint i * 2 ^ (spx_a - to_uint j).
      smt().
qed.

(* The FORS indices are below 2^a. *)
lemma fidx_range (md : bytes) (k : int) : size md = md_len => 0 <= k < spx_k => 0 <= fidx md k < 2 ^ spx_a.
proof.
  move=> hs hk.                            (* md has md_len bytes; tree k *)
  have hA := spx_a_bounds.
  have hK := spx_k_bounds.
  apply EncodingProps.base_2b_range => //. (* a digit of a bits *)
  - by smt().
  - by rewrite hs /md_len /cdiv.           (* md holds k a bits *)
qed.

(* Index k of the words of base_2b. *)
lemma idx_word (ind : W32.t Array_spx_k.t) (md : bytes) (k : int) :
  map W32.to_uint (to_list ind) = base_2b md spx_a spx_k => 0 <= k < spx_k => to_uint ind.[k] = fidx md k.
proof.
  move=> h hk.                               (* word k *)
  rewrite /fidx -h (nth_map W32.zero) 1:Array_spx_k.size_to_list //.
  by rewrite /Array_spx_k.to_list nth_mkseq. (* of the array *)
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
  move=> hC hs hn c t hc ht.                                 (* block c <= C, byte t *)
  have hA := spx_a_bounds.                                   (* the bounds *)
  have hK := spx_k_bounds.
  have hN := Xmss.Hash.spx_n_bounds.
  have hc2 : (c + 1) * spx_n <= spx_k * (spx_a + 1) * spx_n. (* inside the signature *)
  - apply StdOrder.IntOrder.ler_wpmul2r => /#.
  have hc0 : 0 <= c * spx_n.                                 (* its offset is >= 0 *)
  - apply StdOrder.IntOrder.mulr_ge0 => /#.
  rewrite Array_fors_sig.initiE /=.                          (* the byte of the copy *)
  - rewrite /fors_sig => /#.
  - case: (c = C) => [->|hne].                               (* the new block or an older one *)
    - rewrite (_ : C * spx_n <= C * spx_n + t < C * spx_n + spx_n) 1:/# /= (_ : C * spx_n + t - C * spx_n = t) 1:/#. (* inside the window *)
      by rewrite -hn /Array_spx_n.to_list nth_mkseq.         (* byte t of the node *)
    - have hcC : (c + 1) * spx_n <= C * spx_n.               (* an older block ends before the window *)
      - apply StdOrder.IntOrder.ler_wpmul2r => /#.
      rewrite (_ : !(C * spx_n <= c * spx_n + t < C * spx_n + spx_n)) 1:/# /=. (* outside the window *)
      apply hs => /#.                                        (* unchanged *)
qed.

(* The next sibling: ((s >> 1) ^ 1). *)
lemma sib_next (s : W32.t) (x j : int) : 0 <= j => 0 <= x => to_uint s = sibling (x %/ 2 ^ j) =>
  to_uint ((s `>>` W8.one) `^` W32.one) = sibling (x %/ 2 ^ (j + 1)).
proof.
  move=> hj hx hs.                                          (* the sibling at height j *)
  rewrite Xmss.sib_xor /(`>>`) /= W32.to_uint_shr // hs /=. (* xor 1 is sibling, >> 1 is / 2 *)
  congr.                                                    (* under sibling *)
  rewrite exprSr // divzMr 1:StdOrder.IntOrder.expr_ge0 //. (* x / 2^(j+1) = x / 2^j / 2 *)
  have : 0 <= x %/ 2 ^ j.                                   (* the node is >= 0 *)
  - apply divz_ge0.
    - by apply StdOrder.IntOrder.expr_gt0.
    - done.
  move: (x %/ 2 ^ j) => y hy.                               (* sibling y / 2 = y / 2 *)
  rewrite /sibling.
  case: (y %% 2 = 0) => hy2 /= /#.
qed.

(* The sibling at height j is a node of that height. *)
lemma sib_bound (x j : int) : 0 <= j < spx_a => 0 <= x < 2 ^ spx_a =>
  0 <= sibling (x %/ 2 ^ j) < 2 ^ (spx_a - j).
proof.
  move=> hj hx.                                   (* a height, a leaf *)
  have hpw : 2 ^ (spx_a - j) * 2 ^ j = 2 ^ spx_a. (* 2^(a-j) 2^j = 2^a *)
  - rewrite -exprD_nneg 1,2:/#.
    congr.
    by ring.
  have hx0 : 0 <= x %/ 2 ^ j.                     (* the node is >= 0 *)
  - apply divz_ge0.
    - by apply StdOrder.IntOrder.expr_gt0.
    - by smt().
  have hx1 : x %/ 2 ^ j < 2 ^ (spx_a - j).        (* ... and < 2^(a-j) *)
  - rewrite ltz_divLR 1:StdOrder.IntOrder.expr_gt0 // hpw /#.
  have hev : 2 ^ (spx_a - j) %% 2 = 0.            (* 2^(a-j) is even *)
  - by rewrite (_ : spx_a - j = (spx_a - j - 1) + 1) 1:/# exprS 1:/# modzMr.
  move: hx0 hx1 hev. pose y := x %/ 2 ^ j. pose P := 2 ^ (spx_a - j). move=> hx0 hx1 hev. (* as atoms *)
  rewrite /sibling => /#.                         (* so its sibling is in range too *)
qed.

(* The signature is small. *)
lemma fors_sig_small : fors_sig <= 35 * 15 * 32 /\ spx_k * (spx_a + 1) * spx_n = fors_sig.
proof.
  have hA := spx_a_bounds.                     (* the bounds *)
  have hK := spx_k_bounds.
  have hn := Xmss.Hash.spx_n_bounds.
  have hka : spx_k * (spx_a + 1) <= 35 * 15.   (* k (a + 1) *)
  - apply StdOrder.IntOrder.ler_pmul => /#.
  have hka0 : 0 <= spx_k * (spx_a + 1).        (* is >= 0 *)
  - apply StdOrder.IntOrder.mulr_ge0 => /#.
  split.                                       (* the size *)
  - rewrite /fors_sig (_ : spx_k * (1 + spx_a) = spx_k * (spx_a + 1)) 1:/#. (* k (a + 1) n *)
    by apply StdOrder.IntOrder.ler_pmul => /#. (* times n <= 32 *)
  - rewrite /fors_sig.
    by ring.
qed.

(* The offset of block C + 1 of the signature does not wrap. *)
lemma off_next (o : W64.t) (C : int) : 0 <= C < spx_k * (spx_a + 1) => to_uint o = C * spx_n =>
  to_uint (o + W64.of_int spx_n) = (C + 1) * spx_n.
proof.
  move=> hC ho.                                              (* block C, at C n *)
  have hn := Xmss.Hash.spx_n_bounds.                         (* the bounds *)
  have [hs hse] := fors_sig_small.
  have hCn : (C + 1) * spx_n <= spx_k * (spx_a + 1) * spx_n. (* inside the signature *)
  - apply StdOrder.IntOrder.ler_wpmul2r => /#.
  have hnw : to_uint (W64.of_int spx_n) = spx_n.             (* n *)
  - rewrite W64.of_uintK modz_small /#.
  rewrite W64.to_uintD_small hnw ho.                         (* the sum ... *)
  - smt().                                                   (* ... does not wrap *)
  - by ring.                                                 (* (C + 1) n *)
qed.

(* Tree t is inside the signature. *)
lemma tree_fit (t : int) : 0 <= t < spx_k =>
  0 <= t * (spx_a + 1) * spx_n /\ (t + 1) * (spx_a + 1) * spx_n <= spx_k * (spx_a + 1) * spx_n.
proof.
  move=> ht.                             (* a tree; the bounds *)
  have hA := spx_a_bounds.
  have hn := Xmss.Hash.spx_n_bounds.
  split.                                 (* its start *)
  - apply StdOrder.IntOrder.mulr_ge0.
    - apply StdOrder.IntOrder.mulr_ge0 => /#.
    - by done.
  - apply StdOrder.IntOrder.ler_wpmul2r. (* its end *)
    - by done.
    - apply StdOrder.IntOrder.ler_wpmul2r => /#.
qed.

(* The loops of fors_sign: tree i of the k trees, then height j of its
   path; block c of the signature is fpiece c.

   Implementation: M.fors_sign (Jasmin).
   Specification:  fors_sign (FIPS205_FORS). *)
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
  proc.                    (* replace the procedure by its body *)
  have hA := spx_a_bounds. (* the bounds *)
  have hK := spx_k_bounds.
  have hn := Xmss.Hash.spx_n_bounds.

  while (to_list skseed = _sk /\ to_list pkseed = _ps /\ size _a = 32 /\ slice (adrs_of adrs) 0 24 = slice _a 0 24
      /\ size _md = md_len
      /\ map W32.to_uint (to_list indices) = base_2b _md spx_a spx_k
      /\ 0 <= to_uint i <= spx_k
      /\ to_uint offset = to_uint i * (spx_a + 1) * spx_n
      /\ (forall c, 0 <= c < to_uint i * (spx_a + 1) => size (fpiece _md _sk _ps _a c) = spx_n)
      /\ (forall c t, 0 <= c < to_uint i * (spx_a + 1) => 0 <= t < spx_n => sig_fors.[c * spx_n + t] = nth W8.zero (fpiece _md _sk _ps _a c) t)). (* the trees: blocks c < i (a + 1) are written *)

  (* while: code in the tree loop *)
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

    (* while: code in the height loop *)
    - wp.                                                                (* the copy and the counters *)
      ecall (fors_node_top_correct _sk _ps (to_uint idx_sib) (to_uint j) (adrs_of adrs)). (* the sibling node at height j *)
      auto => &hr [#] hsk hps ha htop hmd hind hi0 hi1 hj0 hj1 hs hoff hsz hsig hlt /=. (* one height *)
      have hjl : to_uint j{hr} < spx_a.                                  (* j < a *)
      - move: hlt.
        rewrite W32.ultE W32.of_uintK modz_small /#.
      have hjS : to_uint (j{hr} + W32.one) = to_uint j{hr} + 1.          (* j + 1 does not wrap *)
      - apply WotsT.w32_incS => /#.
      have hfx := fidx_range _md (to_uint i{hr}) hmd _.                  (* the leaf index is below 2^a *)
      - by done.
      have hsb := sib_bound (fidx _md (to_uint i{hr})) (to_uint j{hr}) _ hfx. (* so the sibling is below 2^(a - j) *)
      - by done.
      have hsib := sib_idx i{hr} j{hr} s{hr} hi1 hjl _.                  (* idx_sib = i 2^(a - j) + s *)
      - rewrite hs => /#.
      rewrite hsib hs.                                                   (* as integers *)
      pose S := sibling (fidx _md (to_uint i{hr}) %/ 2 ^ to_uint j{hr}). (* the sibling *)
      pose J := to_uint j{hr}.                                           (* the height *)
      split.                                                             (* the pre of __fors_node, then the step *)
      - rewrite hsk hps -/spx_a -/spx_k /=.                              (* the height is below a *)
        split.
        - by smt().
        - have hP : 0 <= 2 ^ (spx_a - J).                                (* 2^(a - j) >= 0 *)
          - by apply StdOrder.IntOrder.expr_ge0.
          have hle : (to_uint i{hr} + 1) * 2 ^ (spx_a - J) <= spx_k * 2 ^ (spx_a - J). (* tree i < k *)
          - apply StdOrder.IntOrder.ler_wpmul2r => /#.
          have h0 : 0 <= to_uint i{hr} * 2 ^ (spx_a - J).                (* its first node is >= 0 *)
          - by apply StdOrder.IntOrder.mulr_ge0.
          move: hsb hle h0 hP. rewrite -/S. pose P := 2 ^ (spx_a - J). move=> hsb hle h0 hP. (* the power as an atom *)
          smt().                                                         (* the sibling is in the forest *)
      - move=> _ [r ad] /= [hr hra].                                     (* the node and its address *)
        pose C := to_uint i{hr} * (spx_a + 1) + 1 + J.                   (* its block *)
        have hC : 0 <= C < spx_k * (spx_a + 1).                          (* is in the signature *)
        - have : (to_uint i{hr} + 1) * (spx_a + 1) <= spx_k * (spx_a + 1). (* tree i < k *)
          - apply StdOrder.IntOrder.ler_wpmul2r => /#.
          have : 0 <= to_uint i{hr} * (spx_a + 1).                       (* its first block is >= 0 *)
          - apply StdOrder.IntOrder.mulr_ge0 => /#.
          smt().                                                         (* so C is in range *)
        have hnode : to_list r = fpiece _md _sk _ps _a C.                (* the node is block C *)
        - have hd : C %/ (spx_a + 1) = to_uint i{hr} /\ C %% (spx_a + 1) = J + 1. (* tree i, position j + 1 *)
          - rewrite /C -addrA.                                           (* i (a + 1) + (1 + j) *)
            split.                                                       (* the quotient, then the remainder *)
            - rewrite divzMDl 1:/# divz_small /#.
            - rewrite modzMDl modz_small /#.
          case: hd => hd1 hd2.                                           (* the two parts *)
          rewrite /fpiece /= hd1 hd2 /=.                                 (* the node of height j *)
          rewrite (_ : (J + 1 = 0) = false) 1:/# /= -/S.                 (* not the secret value *)
          by rewrite hr (fors_node_top24 _ _ _ _ _ _a) // AdrsProps.size_adrs_of. (* the node for _a *)
        have hoffS : to_uint (offset{hr} + W64.of_int spx_n) = (C + 1) * spx_n. (* offset + n *)
        - by apply off_next => //.
        rewrite hjS hoffS (_ : to_uint i{hr} * (spx_a + 1) + 1 + (to_uint j{hr} + 1) = C + 1) 1:/#. (* block C + 1 next *)
        split.                                                           (* the inputs are unchanged *)
        - done.
        - split.
          - done.
          - split.
            - done.
            - split.                                                     (* the address keeps its top *)
              - by rewrite hra htop.
              - split.                                                   (* md, the indices *)
                - done.
                - split.
                  - done.
                  - split.                                               (* i < k *)
                    - by done.
                    - split.                                             (* j + 1 <= a *)
                      - by smt().
                      - split.                                           (* the next sibling *)
                        - apply sib_next => /#.
                        - split.                                         (* offset *)
                          - done.
                          - split.                                       (* the block sizes *)
                            - move=> c hc.                               (* the new block has n bytes *)
                              case: (c = C) => [->|hne].
                              - by rewrite -hnode Array_spx_n.size_to_list.
                              - apply hsz => /#.                         (* the older ones too *)
                            - rewrite hoff (_ : (to_uint i{hr} * (spx_a + 1) + 1 + to_uint j{hr}) = C) 1:/#. (* the copy at C n *)
                              by apply sig_step.                         (* writes block C *)

    (* while: code before the height loop *)
    - wp.                                                          (* the start of the path *)
      ecall (fors_skgen_correct _sk _ps (adrs_of adrs) (to_uint idx_leaf)). (* the secret value of the leaf *)
      auto => &hr [#] hsk hps ha htop hmd hind hi0 hi1 hoff hsz hsig hlt /=. (* one tree *)
      have hil : to_uint i{hr} < spx_k.                            (* i < k *)
      - move: hlt.
        rewrite W64.ultE W64.of_uintK modz_small /#.
      have hfx := fidx_range _md (to_uint i{hr}) hmd _.            (* the leaf index is below 2^a *)
      - by done.
      have hiw := idx_word indices{hr} _md (to_uint i{hr}) hind _. (* indices[i] is it *)
      - by done.
      have hiS : to_uint (i{hr} + W64.one) = to_uint i{hr} + 1.    (* i + 1 does not wrap *)
      - rewrite W64.to_uintD_small /#.
      rewrite hsk hps /= leaf_idx // hiw //.                       (* idx_leaf = i 2^a + indices[i] *)
      - smt().                                                     (* indices[i] < 2^a *)
      - move=> r hr.                                               (* the secret value *)
        pose C := to_uint i{hr} * (spx_a + 1).                     (* its block *)
        have hC : 0 <= C < spx_k * (spx_a + 1).                    (* is in the signature *)
        - have : (to_uint i{hr} + 1) * (spx_a + 1) <= spx_k * (spx_a + 1). (* tree i < k *)
          - apply StdOrder.IntOrder.ler_wpmul2r => /#.
          have : 0 <= C.                                           (* C >= 0 *)
          - apply StdOrder.IntOrder.mulr_ge0 => /#.
          smt().                                                   (* so C is in range *)
        have hnode : to_list r = fpiece _md _sk _ps _a C.          (* the secret value is block C *)
        - have hd1 : C %/ (spx_a + 1) = to_uint i{hr}.             (* tree i *)
          - rewrite /C mulzK /#.
          have hd2 : C %% (spx_a + 1) = 0.                         (* position 0 *)
          - by rewrite /C modzMl.
          rewrite /fpiece /= hd1 hd2 /=.                           (* the secret value *)
          by rewrite hr (skGen_top24 _ _ _ _a) // AdrsProps.size_adrs_of. (* for _a *)
        have hoffS : to_uint (offset{hr} + W64.of_int spx_n) = (C + 1) * spx_n. (* offset + n *)
        - by apply off_next => //.
        split.                                                     (* the path starts, then the tree ends *)
        - split.                                                   (* the inputs *)
          - done.
          - split.
            - done.
            - split.
              - done.
              - split.
                - done.
                - split.                                           (* i < k *)
                  - by done.
                  - split.                                         (* 0 <= a *)
                    - by smt().
                    - split.                                       (* s = sibling (indices[i]) *)
                      - by rewrite Xmss.sib_xor hiw.
                      - split.                                     (* offset *)
                        - by exact hoffS.
                        - split.                                   (* the block sizes *)
                          - move=> c hc.                           (* the new block has n bytes *)
                            case: (c = C) => [->|hne].
                            - by rewrite -hnode Array_spx_n.size_to_list.
                            - apply hsz => /#.                     (* the older ones too *)
                          - rewrite hoff -/C.                      (* the copy at C n *)
                            by apply sig_step.                     (* writes block C *)
        - move=> ad j0 off s0 sg hexit [#] _ htop' _ _ _ _ hj0 hj1 _ hoff' hsz' hsig'. (* after the path *)
          have hjE : to_uint j0 = spx_a.                           (* all a heights *)
          - move: hexit.
            rewrite W32.ultE W32.of_uintK modz_small /#.
          rewrite hiS (_ : (to_uint i{hr} + 1) * (spx_a + 1) = C + 1 + to_uint j0) 1:/#. (* blocks c < (i + 1) (a + 1) *)
          split.                                                   (* the inputs *)
          - done.
          - split.
            - done.
            - split.
              - done.
              - split.
                - done.
                - split.                                           (* i + 1 <= k *)
                  - by smt().
                  - split.                                         (* offset *)
                    - rewrite hoff' hjE /C.
                      by ring.
                    - by split.                                    (* the blocks *)

  (* while: code before the tree loop *)
  - wp.                                                     (* the counters *)
    ecall (Encoding.base_2b_fors_correct (to_list md)).     (* the indices (EncodingT) *)
    auto => &hr /> ind hind.                                (* the precondition *)
    split.                                                  (* the loop entry, then its exit *)
    - by rewrite AdrsProps.size_adrs_of Array_md_len.size_to_list /= => /#. (* no block yet *)
    - move=> ad i0 off sg hexit _ _ _ _ hi0 hi1 _ hsz hsig. (* after the trees *)
      have hiE : to_uint i0 = spx_k.                        (* all k trees *)
      - move: hexit.
        rewrite W64.ultE W64.of_uintK modz_small /#.
      rewrite fors_sign_pieces.                             (* the spec, as blocks *)
      apply fors_to_list_blocks.                            (* block by block *)
      - move=> c hc.                                        (* n bytes each *)
        apply hsz.
        by rewrite hiE.
      - move=> c t hc ht.                                   (* the same bytes *)
        apply hsig.                                         (* the written blocks *)
        - by rewrite hiE.                                   (* all k trees *)
        - done.                                             (* byte t of the block *)
qed.

(* (SHAKE) Correctness: if __fors_sign terminates, its result is the one of
   the specification (partial correctness).

   Implementation: M.__fors_sign (Jasmin).
   Specification:  fors_sign (FIPS205_FORS). *)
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
  proc.                                                    (* replace the procedure by its body *)
  wp.                                                      (* the copies of the results *)
  ecall (fors_sign_body_correct _md _sk_seed _pk_seed _a). (* the loops (fors_sign_body_correct) *)
  by auto.                                                 (* the arguments are passed on *)
qed.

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
   public key, T_k of the k roots computed from the signature. *)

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
        - exact lt_stop.           (* the root word loop stops once its variant is <= 0 *)
        - move=> _. exact lt_incr. (* l grows by one, so the root variant shrinks *)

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
              - exact lt_stop.             (* the copy loop stops once its variant is <= 0 *)
              - move=> _ w1. split.
                - exact lt_stop.           (* the swap loop stops once its variant is <= 0 *)
                - move=> _. exact lt_incr. (* l grows by one, so the child pair variant shrinks *)

        (* while: code before the child pair loop *)
        - auto. move=> &hr [h <-] l0. split.
          - exact lt_stop.                      (* the child pair loop stops once its variant is <= 0 *)
          - move=> _. exact (ult_incr32 _ _ h). (* j grows by one, so the height variant shrinks *)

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
            - exact lt_stop.           (* the leaf word loop stops once its variant is <= 0 *)
            - move=> _. exact lt_incr. (* l grows by one, so the leaf copy variant shrinks *)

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
              - exact lt_stop.           (* the read word loop stops once its variant is <= 0 *)
              - move=> _. exact lt_incr. (* l grows by one, so the read variant shrinks *)

          (* while: code before the read loop *)
          - auto. move=> &hr [h <-] l0. split.
            - exact lt_stop.                          (* the read loop stops once its variant is <= 0 *)
            - move=> _ l1. split.
              - exact lt_stop.                        (* the leaf copy loop stops once its variant is <= 0 *)
              - move=> _ j0. split.
                - exact ult_stop32.                   (* the height loop stops once its variant is <= 0 *)
                - move=> _ l2. split.
                  - exact lt_stop.                    (* the root loop stops once its variant is <= 0 *)
                  - move=> _. exact (ult_incr _ _ h). (* batch grows by one, so the batch variant shrinks *)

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
  move=> hk. (* the last step of the fold *)
  by rewrite /fnode rangeSr // foldl_rcons.
qed.

(* The node index at height k: tree i holds 2^(a - k) of them. *)
lemma fx_div (md : bytes) (i k : int) : 0 <= k <= spx_a =>
  fx md i %/ 2 ^ k = i * 2 ^ (spx_a - k) + fidx md i %/ 2 ^ k.
proof.
  move=> hk.                                      (* a height *)
  have hpw : 2 ^ spx_a = 2 ^ (spx_a - k) * 2 ^ k. (* 2^a = 2^(a-k) 2^k *)
  - rewrite -exprD_nneg 1,2:/#.
    congr.
    by ring.
  rewrite /fx hpw mulrA divzMDl //.               (* the tree part divides *)
  apply StdOrder.IntOrder.lt0r_neq0.              (* 2^k <> 0 *)
  by apply StdOrder.IntOrder.expr_gt0.
qed.

(* Below the root, its parity is the one of the index in the tree. *)
lemma fx_par (md : bytes) (i k : int) : 0 <= k < spx_a =>
  (fx md i %/ 2 ^ k) %% 2 = (fidx md i %/ 2 ^ k) %% 2.
proof.
  move=> hk.                                                     (* i 2^(a-k) + idx / 2^k *)
  rewrite fx_div 1:/#.
  rewrite (_ : spx_a - k = (spx_a - k - 1) + 1) 1:/# exprS 1:/#. (* 2^(a-k) is even *)
  by rewrite (_ : i * (2 * 2 ^ (spx_a - k - 1)) = (i * 2 ^ (spx_a - k - 1)) * 2) 1:/# modzMDl. (* so it does not change the parity *)
qed.

(* A slice of a slice. *)
lemma slice_slice (s : bytes) (a b c d : int) : 0 <= a => 0 <= c <= d => d <= b - a =>
  slice (slice s a b) c d = slice s (a + c) (a + d).
proof.
  move=> ha hc hd.                      (* drop c of take *)
  rewrite /slice drop_take 1:/#.
  - smt().                              (* b - a >= 0 *)
  - rewrite take_take drop_drop 1,2:/#. (* one take of one drop *)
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
  move=> ha ha' htop hi hmd [hk0 hk].                                    (* the addresses, tree i, height k *)
  have hA := spx_a_bounds.                                               (* the bounds *)
  have hK := spx_k_bounds.
  have hn := Xmss.Hash.spx_n_bounds.
  have hfx := fidx_range md i hmd hi.                                    (* the leaf index is below 2^a *)
  have hxb : 0 <= fx md i < 2 ^ 20.                                      (* the leaf is below 2^20 *)
  - have e20 : 2 ^ 20 = 1048576.                                         (* 2^20 *)
    - done.
    have hp : 2 ^ spx_a <= 2 ^ 14.                                       (* 2^a <= 2^14 *)
    - apply StdOrder.IntOrder.ler_weexpn2l => /#.
    have e14 : 2 ^ 14 = 16384.                                           (* 2^14 *)
    - done.
    have h0 : 0 <= 2 ^ spx_a.                                            (* 2^a >= 0 *)
    - by apply StdOrder.IntOrder.expr_ge0.
    rewrite /fx e20.                                                     (* the power as an atom *)
    move: hp hfx h0. rewrite e14. pose P := 2 ^ spx_a. move=> hp hfx h0. (* 2^a as an atom *)
    have : i * P <= 34 * 16384.                                          (* i 2^a *)
    - apply StdOrder.IntOrder.ler_pmul => /#.
    have : 0 <= i * P.                                                   (* is >= 0 *)
    - apply StdOrder.IntOrder.mulr_ge0 => /#.
    smt().                                                               (* so the leaf is small *)
  elim: k hk0 hk => [|k hk0 ih] hk.                                      (* by induction on the height *)
  - rewrite /fnode !range_geq //=.                                       (* the leaf *)
    by rewrite (Xmss.hash_chain_top a' a).                               (* its address reads the first 24 bytes *)
  - rewrite rangeSr // foldl_rcons ih 1:/# /= /Xmss.pfs_step /= -/spx_n. (* one more step *)
    pose y := fx md i %/ 2 ^ k.                                          (* the node index at height k *)
    have hy : 0 <= y < 4294967296.                                       (* is a 32-bit word *)
    - have : y <= fx md i.                                               (* y <= fx *)
      - apply leq_div.
        - by smt(StdOrder.IntOrder.expr_gt0).
        - by smt(StdOrder.IntOrder.expr_gt0).
      have : 0 <= y.                                                     (* y >= 0 *)
      - apply divz_ge0.
        - by smt(StdOrder.IntOrder.expr_gt0).
        - by smt(StdOrder.IntOrder.expr_gt0).
      have e20 : 2 ^ 20 = 1048576.                                       (* 2^20 *)
      - done.
      move: hxb.                                                         (* so y < 2^32 *)
      rewrite e20 => /#.
    have hsz1 : size (setTreeIndex (setTreeHeight a' k) y) = 32.         (* the address has 32 bytes *)
    - by rewrite Xmss.size_hash // Xmss.size_chain.
    rewrite Xmss.getTI_setTH // Xmss.getTI_setTI //.                     (* getTreeIndex reads y back *)
    - by rewrite Xmss.size_chain.
    - have hy2 : y %/ 2 = fx md i %/ 2 ^ (k + 1).                        (* the parent index *)
      - by rewrite /y exprSr // divzMr 1:StdOrder.IntOrder.expr_ge0.
      have hpar := fx_par md i k _.                                      (* the parity of y *)
      - by smt().
      have hauth : slice (slice sig ((i * (spx_a + 1) + 1) * spx_n) ((i + 1) * (spx_a + 1) * spx_n)) (k * spx_n) ((k + 1) * spx_n) = fauth sig i k. (* AUTH[k] *)
      - have hia : 0 <= i * (spx_a + 1).                                 (* the offsets are >= 0 *)
        - apply StdOrder.IntOrder.mulr_ge0 => /#.
        have h0 : 0 <= (i * (spx_a + 1) + 1) * spx_n.                    (* of AUTH *)
        - apply StdOrder.IntOrder.mulr_ge0 => /#.
        have h1 : 0 <= k * spx_n.                                        (* and of AUTH[k] in it *)
        - apply StdOrder.IntOrder.mulr_ge0 => //.
        rewrite slice_slice //.                                          (* one slice *)
        - split.                                                         (* k n >= 0 *)
          - done.
          - move=> _.                                                    (* k n <= (k + 1) n *)
            apply StdOrder.IntOrder.ler_wpmul2r => /#.
        - have -> : (i + 1) * (spx_a + 1) * spx_n - (i * (spx_a + 1) + 1) * spx_n = spx_a * spx_n. (* AUTH has a n bytes *)
          - by ring.
          apply StdOrder.IntOrder.ler_wpmul2r => //.                     (* k + 1 <= a *)
        - rewrite /fauth.                                                (* the same bounds *)
          congr.
          - by ring.                                                     (* the start *)
          - by ring.                                                     (* the end *)
      rewrite hauth fnodeS // /fstep -hpar -/y.                          (* the spec step *)
      case: (y %% 2 = 0) => hp /=.                                       (* a left or a right child *)
      - by rewrite Xmss.tree_again // hy2 (Xmss.hash_chain_top a' a) // ?Xmss.size_hash ?Xmss.size_chain //. (* the parent address *)
      - by rewrite (_ : (y - 1) %/ 2 = y %/ 2) 1:/# Xmss.tree_again // hy2 (Xmss.hash_chain_top a' a) // ?Xmss.size_hash ?Xmss.size_chain //. (* (y - 1) / 2 = y / 2 *)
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
  move=> ha ha' htop hi hmd hf.                              (* f is the step of the spec *)
  have -> : f = Xmss.pfs_step ps (slice sig ((i * (spx_a + 1) + 1) * spx_n) ((i + 1) * (spx_a + 1) * spx_n)) (fidx md i). (* as a function *)
  - apply fun_ext => st.                                     (* pointwise *)
    apply fun_ext => j.
    case: st => nd ad.
    exact hf.
  have := ftree sig md ps a a' i spx_a ha ha' htop hi hmd _. (* all a heights *)
  - by smt(spx_a_bounds).
  by rewrite /fx /fsk.                                       (* the same terms *)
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
  move=> hn ha hf h.                                                   (* the step adds g i *)
  have : forall m, 0 <= m <= n => let r = foldl f ([], a) (range 0 m) in r.`1 = map g (range 0 m) /\ size r.`2 = 32 /\ slice r.`2 0 24 = slice a 0 24. (* after m steps *)
  - move=> m [hm0].                                                    (* by induction on m *)
    elim: m hm0 => [|m hm ih] hmn /=.
    - by rewrite range_geq.
    - rewrite rangeSr // foldl_rcons.                                  (* one more step *)
      have [h1 [h2 h3]] := ih _.                                       (* after m steps *)
      - by smt().
      have [e1 [e2 e3]] := hf (foldl f ([], a) (range 0 m)) m _ h2 h3. (* step m *)
      - by smt().
      by rewrite e1 e2 e3 h1 map_rcons.                                (* adds g m *)
  move=> /(_ n _) /=.                                                  (* after n steps *)
  - by done.
  - by rewrite h.                                                      (* roots and a0 *)
qed.

(* fors_pkFromSig is T_k of the k roots fnode i a. *)
lemma fors_pkFromSig_roots (sig md ps : bytes) (a : adrs) : size a = 32 => size md = md_len =>
  fors_pkFromSig R.p sig md ps a
  = T_l R.p ps (setKeyPairAddress (setTypeAndClear a FORS_ROOTS) (getKeyPairAddress a))
      (flatten (map (fun i => fnode sig md ps a i spx_a) (range 0 spx_k))).
proof.
  move=> ha hmd.                                                       (* a 32-byte ADRS, md_len bytes of md *)
  have hA := spx_a_bounds.                                             (* the bounds *)
  have hK := spx_k_bounds.
  rewrite /fors_pkFromSig /= -/spx_a -/spx_k -/spx_n.                  (* the spec *)
  pose st := foldl _ ([], a) (range 0 spx_k).                          (* its outer fold *)
  have hst : st = (st.`1, st.`2).                                      (* is a pair *)
  - by case: st.
  rewrite hst /=.                                                      (* its two parts *)
  have [hr [hs ht]] := outer_fold _ (fun i => fnode sig md ps a i spx_a) a spx_k st.`1 st.`2 _ ha _ hst. (* the roots, and the last address *)
  - by done.
  - move=> [rs a1] i hi hs1 ht1 /=.                                    (* tree i *)
    rewrite (ftree_gen _ sig md ps a a1 i) //.                         (* its fold (ftree) *)
    move: hs1 ht1 => /= hs1 ht1.                                       (* the address before it *)
    by rewrite /= Xmss.size_hash 1:Xmss.size_chain // top24_tree.      (* keeps its first 24 bytes *)
  rewrite hr.                                                          (* the roots; the FORS_ROOTS address *)
  congr.
  congr.
  - apply Xmss.clear_top.                                              (* the type and clear read the first 16 bytes *)
    by rewrite -(Xmss.slice0_slice0 _ 16 24) // ht Xmss.slice0_slice0. (* which are those of a *)
  - rewrite /getKeyPairAddress.                                        (* the key pair address: bytes 20 .. 23 *)
    congr.
    by rewrite -(slice_slice _ 0 24 20 24) // ht slice_slice.          (* also those of a *)
qed.

(* Bytes of the 64-bit copies: a write of x at byte o ... *)
lemma wr_sk (d : W8.t Array_sk_bytes.t) (o : int) (x : W64.t) (k : int) : 0 <= o => o + 8 <= sk_bytes => 0 <= k < sk_bytes =>
  (Array_sk_bytes.init (WArray_sk_bytes.get8 (WArray_sk_bytes.set64_direct (WArray_sk_bytes.init8 (fun i => d.[i])) o x))).[k]
  = if o <= k < o + 8 then x \bits8 (k - o) else d.[k].
proof.
  move=> ho ho8 hk.               (* byte k of the write *)
  rewrite Array_sk_bytes.initiE //= WArray_sk_bytes.get8_set64_directE //.
  case: (o <= k < o + 8) => // _. (* outside it, the old byte *)
  by rewrite /init8 /get8 WArray_sk_bytes.initiE.
qed.

lemma wr_l2 (d : W8.t Array_lanes2_bytes.t) (o : int) (x : W64.t) (k : int) : 0 <= o => o + 8 <= lanes2_bytes => 0 <= k < lanes2_bytes =>
  (Array_lanes2_bytes.init (WArray_lanes2_bytes.get8 (WArray_lanes2_bytes.set64_direct (WArray_lanes2_bytes.init8 (fun i => d.[i])) o x))).[k]
  = if o <= k < o + 8 then x \bits8 (k - o) else d.[k].
proof.
  move=> ho ho8 hk.               (* byte k of the write *)
  rewrite Array_lanes2_bytes.initiE //= WArray_lanes2_bytes.get8_set64_directE //.
  case: (o <= k < o + 8) => // _. (* outside it, the old byte *)
  by rewrite /init8 /get8 WArray_lanes2_bytes.initiE.
qed.

lemma wr_kp (d : W8.t Array_fors_kpad_bytes.t) (o : int) (x : W64.t) (k : int) : 0 <= o => o + 8 <= fors_kpad_bytes => 0 <= k < fors_kpad_bytes =>
  (Array_fors_kpad_bytes.init (WArray_fors_kpad_bytes.get8 (WArray_fors_kpad_bytes.set64_direct (WArray_fors_kpad_bytes.init8 (fun i => d.[i])) o x))).[k]
  = if o <= k < o + 8 then x \bits8 (k - o) else d.[k].
proof.
  move=> ho ho8 hk.               (* byte k of the write *)
  rewrite Array_fors_kpad_bytes.initiE //= WArray_fors_kpad_bytes.get8_set64_directE //.
  case: (o <= k < o + 8) => // _. (* outside it, the old byte *)
  by rewrite /init8 /get8 WArray_fors_kpad_bytes.initiE.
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
  move=> hj.                                    (* a shift below 32 *)
  have hj0 := W32.to_uint_cmp j.
  have ht : to_uint (truncateu8 j) = to_uint j. (* j fits a byte *)
  - rewrite W4u8.to_uint_truncateu8 modz_small => /#.
  rewrite shr32_res ht modz_small 1:/#.         (* g >>> j *)
  rewrite (_ : W32.of_int 1 = W32.of_int (2 ^ 1 - 1)) 1:// W32.to_uint_and_mod // W32.to_uint_shr // => /#. (* and 1 is mod 2 *)
qed.

(* g shifted right by j + 1. *)
lemma shr_next (g : W32.t) (j : W32.t) : to_uint j < 32 =>
  to_uint ((SHR_32 g (truncateu8 j)).`6 `>>` W8.of_int 1) = to_uint g %/ 2 ^ (to_uint j + 1).
proof.
  move=> hj.                                                  (* a shift below 32 *)
  have hj0 := W32.to_uint_cmp j.
  have ht : to_uint (truncateu8 j) = to_uint j.               (* j fits a byte *)
  - rewrite W4u8.to_uint_truncateu8 modz_small => /#.
  rewrite shr32_res ht modz_small 1:/# /(`>>`) W8.of_uintK /= W32.to_uint_shr // W32.to_uint_shr 1:/#. (* g / 2^j / 2 *)
  by rewrite exprSr 1:/# divzMr 1:StdOrder.IntOrder.expr_ge0. (* = g / 2^(j + 1) *)
qed.

(* Lane l of batch b is tree 4 b + l, or tree k - 1 past the last tree. *)
op tl (b l : int) : int = if spx_k - 1 < 4 * b + l then spx_k - 1 else 4 * b + l.

lemma tl_range (b l : int) : 0 <= b => 0 <= l => 0 <= tl b l < spx_k.
proof.
  move=> hb hl. (* k - 1 at most *)
  have := spx_k_bounds.
  rewrite /tl /#.
qed.

lemma tl_word (b : W64.t) (l : int) : to_uint b < 9 => 0 <= l < 4 =>
  to_uint (if W64.of_int (spx_k - 1) \ult b * W64.of_int 4 + W64.of_int l then W64.of_int (spx_k - 1) else b * W64.of_int 4 + W64.of_int l) = tl (to_uint b) l.
proof.
  move=> hb hl.                                            (* a batch, a lane *)
  have hK := spx_k_bounds.
  have hb0 := W64.to_uint_cmp b.
  have hbl : to_uint (b * W64.of_int 4 + W64.of_int l) = 4 * to_uint b + l. (* 4 b + l does not wrap *)
  - rewrite W64.to_uintD_small W64.to_uintM_small !W64.of_uintK !modz_small // => /#. (* small *)
  have hk1 : to_uint (W64.of_int (spx_k - 1)) = spx_k - 1. (* k - 1 *)
  - rewrite W64.of_uintK modz_small /#.
  rewrite W64.ultE hbl hk1 /tl.                            (* the min *)
  by case: (spx_k - 1 < 4 * to_uint b + l).                (* either way *)
qed.

(* The offset of the secret value of tree t, word w. *)
lemma off_leaf (t : W64.t) (w : int) : to_uint t < spx_k => 0 <= w < spx_n %/ 8 =>
  to_uint (t * W64.of_int ((spx_a + 1) * spx_n) + W64.of_int (8 * w)) = to_uint t * (spx_a + 1) * spx_n + 8 * w.
proof.
  move=> ht hw.                                     (* the bounds *)
  have hA := spx_a_bounds. have hK := spx_k_bounds. have hn := Xmss.Hash.spx_n_bounds. (* the parameter bounds *)
  have ht0 := W64.to_uint_cmp t.                    (* the signature is small *)
  have [hs hse] := fors_sig_small.
  have h1 : to_uint t * ((spx_a + 1) * spx_n) <= spx_k * (spx_a + 1) * spx_n. (* inside the signature *)
  - rewrite -mulrA.                                 (* t < k *)
    apply StdOrder.IntOrder.ler_wpmul2r.
    - apply StdOrder.IntOrder.mulr_ge0 => /#.
    - by smt().
  have h0 : 0 <= to_uint t * ((spx_a + 1) * spx_n). (* >= 0 *)
  - apply StdOrder.IntOrder.mulr_ge0.
    - by smt().
    - apply StdOrder.IntOrder.mulr_ge0 => /#.
  have hm : to_uint (W64.of_int ((spx_a + 1) * spx_n)) = (spx_a + 1) * spx_n. (* (a + 1) n *)
  - rewrite W64.of_uintK modz_small //.             (* is small *)
    split.                                          (* both bounds *)
    - apply StdOrder.IntOrder.mulr_ge0 => /#.
    - move=> _.
      have : (spx_a + 1) * spx_n <= 15 * 32.        (* <= 15 32 *)
      - apply StdOrder.IntOrder.ler_pmul => /#.
      smt().                                        (* < 2^64 *)
  have hM : to_uint (t * W64.of_int ((spx_a + 1) * spx_n)) = to_uint t * ((spx_a + 1) * spx_n). (* the product does not wrap *)
  - rewrite W64.to_uintM_small hm // => /#.
  have hW : to_uint (W64.of_int (8 * w)) = 8 * w.   (* 8 w *)
  - rewrite W64.of_uintK modz_small => /#.
  rewrite W64.to_uintD_small hM hW.                 (* the sum does not wrap *)
  - by smt().
  - by ring.
qed.

(* The offset of authentication node j of tree t, word w. *)
lemma off_auth (t : W64.t) (j : W32.t) (w : int) : to_uint t < spx_k => to_uint j < spx_a => 0 <= w < spx_n %/ 8 =>
  to_uint (t * W64.of_int ((spx_a + 1) * spx_n) + W64.of_int spx_n + zeroextu64 j * W64.of_int spx_n + W64.of_int (8 * w))
  = (to_uint t * (spx_a + 1) + 1 + to_uint j) * spx_n + 8 * w.
proof.
  move=> ht hj hw.                                  (* the bounds *)
  have hA := spx_a_bounds. have hK := spx_k_bounds. have hn := Xmss.Hash.spx_n_bounds. (* the parameter bounds *)
  have ht0 := W64.to_uint_cmp t.                    (* the signature is small *)
  have hj0 := W32.to_uint_cmp j.
  have [hs hse] := fors_sig_small.
  have h1 : (to_uint t + 1) * ((spx_a + 1) * spx_n) <= spx_k * (spx_a + 1) * spx_n. (* tree t is inside it *)
  - rewrite -mulrA.                                 (* t < k *)
    apply StdOrder.IntOrder.ler_wpmul2r.
    - apply StdOrder.IntOrder.mulr_ge0 => /#.
    - by smt().
  have h0 : 0 <= to_uint t * ((spx_a + 1) * spx_n). (* >= 0 *)
  - apply StdOrder.IntOrder.mulr_ge0.
    - by smt().
    - apply StdOrder.IntOrder.mulr_ge0 => /#.
  have hjn : to_uint j * spx_n <= spx_a * spx_n.    (* j n <= a n *)
  - apply StdOrder.IntOrder.ler_wpmul2r => /#.
  have hjn0 : 0 <= to_uint j * spx_n.               (* >= 0 *)
  - apply StdOrder.IntOrder.mulr_ge0 => /#.
  have hm : to_uint (W64.of_int ((spx_a + 1) * spx_n)) = (spx_a + 1) * spx_n. (* (a + 1) n *)
  - rewrite W64.of_uintK modz_small //.             (* is small *)
    split.                                          (* both bounds *)
    - apply StdOrder.IntOrder.mulr_ge0 => /#.
    - move=> _.
      have : (spx_a + 1) * spx_n <= 15 * 32.        (* <= 15 32 *)
      - apply StdOrder.IntOrder.ler_pmul => /#.
      smt().                                        (* < 2^64 *)
  have hN : to_uint (W64.of_int spx_n) = spx_n.     (* n *)
  - rewrite W64.of_uintK modz_small => /#.
  have hM : to_uint (t * W64.of_int ((spx_a + 1) * spx_n)) = to_uint t * ((spx_a + 1) * spx_n). (* t (a + 1) n *)
  - rewrite W64.to_uintM_small hm // => /#.
  have hz : to_uint (zeroextu64 j) = to_uint j.     (* j *)
  - by rewrite W2u32.to_uint_zeroextu64.
  have hJ : to_uint (zeroextu64 j * W64.of_int spx_n) = to_uint j * spx_n. (* j n *)
  - rewrite W64.to_uintM_small hz hN // => /#.
  have hW : to_uint (W64.of_int (8 * w)) = 8 * w.   (* 8 w *)
  - rewrite W64.of_uintK modz_small => /#.
  have hs1 : to_uint (t * W64.of_int ((spx_a + 1) * spx_n) + W64.of_int spx_n) = to_uint t * ((spx_a + 1) * spx_n) + spx_n. (* + n *)
  - rewrite W64.to_uintD_small hM hN // => /#.
  have hs2 : to_uint (t * W64.of_int ((spx_a + 1) * spx_n) + W64.of_int spx_n + zeroextu64 j * W64.of_int spx_n) = to_uint t * ((spx_a + 1) * spx_n) + spx_n + to_uint j * spx_n. (* + j n *)
  - rewrite W64.to_uintD_small hs1 hJ // => /#.
  rewrite W64.to_uintD_small hs2 hW.                (* + 8 w *)
  - by smt().
  - by ring.
qed.

(* The k roots in the padded buffer, as a list. *)
lemma roots_blocks (r : W8.t Array_fors_kpad_bytes.t) (f : int -> bytes) :
  (forall c, 0 <= c < spx_k => size (f c) = spx_n) =>
  (forall c t, 0 <= c < spx_k => 0 <= t < spx_n => r.[c * spx_n + t] = nth W8.zero (f c) t) =>
  to_list (Array_fors_roots.init (fun i => r.[0 + i])) = flatten (map f (range 0 spx_k)).
proof.
  move=> hf hr.                                                       (* n bytes per root *)
  have hn := Xmss.Hash.spx_n_bounds.                                  (* the bounds *)
  have hK := spx_k_bounds.
  have hsz : forall x, x \in map f (range 0 spx_k) => size x = spx_n. (* every root has n bytes *)
  - move=> x /mapP [c [/mem_range hc ->]].                            (* by hf *)
    by apply hf.
  have hfr : fors_roots = spx_k * spx_n.                              (* k n bytes *)
  - by rewrite /fors_roots.
  apply (eq_from_nth W8.zero).                                        (* byte by byte *)
  - rewrite Array_fors_roots.size_to_list (EclibExtra.size_flatten' spx_n) // size_map size_range hfr. (* k n bytes *)
    smt().                                                            (* on both sides *)
  - move=> i.                                                         (* byte i *)
    rewrite Array_fors_roots.size_to_list hfr => hi.
    have hc : 0 <= i %/ spx_n < spx_k.                                (* is in root i div n *)
    - split.                                                          (* both bounds *)
      - by smt(divz_ge0).
      - move=> _.
        rewrite ltz_divLR /#.
    rewrite (BitEncoding.BitChunking.nth_flatten W8.zero spx_n).      (* byte i mod n of it *)
    - by apply/List.allP.
    - rewrite (nth_map 0 []) 1:size_range 1:/# nth_range 1:/# /=.     (* root i div n is f (i div n) *)
      rewrite -hr 1,2:/#.                                             (* by hr *)
      rewrite /Array_fors_roots.to_list nth_mkseq /=.                 (* byte i of the copy *)
      - by smt().
      - rewrite Array_fors_roots.initiE /=.                           (* of the buffer *)
        - by smt().
        - by rewrite -divz_eq.                                        (* at (i div n) n + i mod n = i *)
qed.

(* The nodes have n bytes. *)
lemma size_fnode (sig md ps : bytes) (a : adrs) (i k : int) : 0 <= k => size (fnode sig md ps a i k) = spx_n.
proof.
  move=> hk. (* by induction on the height *)
  elim: k hk => [|k hk ih].
  - rewrite /fnode range_geq // /= /F Xmss.Hash.p_shake /= FIPS202_Bytes.size_shake256. (* the leaf: SHAKE256 to n bytes *)
    - by smt(Xmss.Wots.p_n Xmss.Hash.spx_n_bounds).
    - by done.
  - rewrite fnodeS // /fstep /H Xmss.Hash.p_shake /= FIPS202_Bytes.size_shake256. (* a parent: also *)
    - by smt(Xmss.Wots.p_n Xmss.Hash.spx_n_bounds).
    - by done.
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
   leaves, then one for each height. Lane l of batch b is tree tl b l.

   Implementation: M.fors_pkfromsig (Jasmin).
   Specification:  fors_pkFromSig (FIPS205_FORS). *)
lemma fors_pkfromsig_body_correct (_sig _md _ps : bytes) (_A : W32.t Array8.t) :
  hoare [ M.fors_pkfromsig :
       to_list sig_fors = _sig
    /\ to_list md = _md
    /\ to_list pkseed = _ps
    /\ adrs = _A
    ==>
       to_list res.`1 = fors_pkFromSig R.p _sig _md _ps (adrs_of _A) ].
proof.
  proc.                               (* replace the procedure by its body *)
  have hA := spx_a_bounds.            (* the bounds *)
  have hK := spx_k_bounds.
  have hn := Xmss.Hash.spx_n_bounds.
  have h8 : 8 * (spx_n %/ 8) = spx_n. (* n is a multiple of 8 *)
  - by case: Xmss.Hash.spx_n_cases => [|[|]] ->.
  seq 16 : (to_list sig_fors = _sig /\ to_list md = _md /\ to_list seed = _ps /\ adrs_s = _A
      /\ map W32.to_uint (to_list indices) = base_2b _md spx_a spx_k
      /\ (forall t q, 0 <= t < spx_k => 0 <= q < spx_n => roots.[t * spx_n + q] = nth W8.zero (fnode _sig _md _ps (adrs_of _A) t spx_a) q)
      /\ (forall t, 0 <= t < spx_k => size (fnode _sig _md _ps (adrs_of _A) t spx_a) = spx_n)). (* the k roots *)
  - while (to_list sig_fors = _sig /\ to_list md = _md /\ to_list seed = _ps /\ adrs_s = _A
        /\ map W32.to_uint (to_list indices) = base_2b _md spx_a spx_k
        /\ 0 <= to_uint batch <= (spx_k + 3) %/ 4
        /\ (forall t q, 0 <= t < 4 * to_uint batch => 0 <= q < spx_n => roots.[t * spx_n + q] = nth W8.zero (fnode _sig _md _ps (adrs_of _A) (tl 0 t) spx_a) q)
        /\ (forall t, 0 <= t < 4 * to_uint batch => size (fnode _sig _md _ps (adrs_of _A) (tl 0 t) spx_a) = spx_n)). (* the batches: the roots of lanes t < 4 batch *)

    (* while: code in the batch loop *)
    - exists* batch. (* batch bt *)
      elim* => bt.
      seq 3 : (to_list sig_fors = _sig /\ to_list md = _md /\ to_list seed = _ps /\ adrs_s = _A
          /\ map W32.to_uint (to_list indices) = base_2b _md spx_a spx_k
          /\ batch = bt /\ 0 <= to_uint bt < (spx_k + 3) %/ 4
          /\ (forall t q, 0 <= t < 4 * to_uint bt => 0 <= q < spx_n => roots.[t * spx_n + q] = nth W8.zero (fnode _sig _md _ps (adrs_of _A) (tl 0 t) spx_a) q)
          /\ (forall t, 0 <= t < 4 * to_uint bt => size (fnode _sig _md _ps (adrs_of _A) (tl 0 t) spx_a) = spx_n)
          /\ (forall l, 0 <= l < 4 => to_uint gidx.[l] = fx _md (tl (to_uint bt) l) /\ w67.[2 * l] = W32.zero /\ w67.[2 * l + 1] = gidx.[l])
          /\ (forall k, 0 <= k < 4 * spx_n => leaves_in.[k] = lf _sig (to_uint bt) k)). (* the leaf inputs and lane addresses *)
      - while (to_list sig_fors = _sig /\ to_list md = _md /\ to_list seed = _ps /\ adrs_s = _A
            /\ map W32.to_uint (to_list indices) = base_2b _md spx_a spx_k
            /\ batch = bt /\ 0 <= to_uint bt < (spx_k + 3) %/ 4
            /\ (forall t q, 0 <= t < 4 * to_uint bt => 0 <= q < spx_n => roots.[t * spx_n + q] = nth W8.zero (fnode _sig _md _ps (adrs_of _A) (tl 0 t) spx_a) q)
            /\ (forall t, 0 <= t < 4 * to_uint bt => size (fnode _sig _md _ps (adrs_of _A) (tl 0 t) spx_a) = spx_n)
            /\ 0 <= l <= 4
            /\ (forall l', 0 <= l' < l => to_uint gidx.[l'] = fx _md (tl (to_uint bt) l') /\ w67.[2 * l'] = W32.zero /\ w67.[2 * l' + 1] = gidx.[l'])
            /\ (forall k, 0 <= k < l * spx_n => leaves_in.[k] = lf _sig (to_uint bt) k)). (* lanes < l done *)

        (* while: code in the lane loop *)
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

          (* while: code in the word loop *)
          - auto => &hr [#] hsig hmd hseed hA_ hind hbt hb0 hb1 hroot hsz hl0 hl1 hprev hg hgE ht hoff hinc hw0 _ hlf hw /=. (* one word *)
            have htk : 0 <= to_uint t{hr} < spx_k.                    (* the tree index is in range *)
            - rewrite ht.
              apply tl_range => //.
            do ! (split; 1: by smt()).                                (* the unchanged invariant parts *)
            move=> k [hk0 hk1].                                       (* a byte k *)
            have hlw : l{hr} * spx_n + 8 * w{hr} + 8 <= l{hr} * spx_n + spx_n. (* word w fits the lane *)
            - by smt().
            have hl4 : l{hr} * spx_n + spx_n <= sk_bytes.             (* lane l fits nodes *)
            - rewrite /sk_bytes => /#.
            rewrite (wr_sk leaves_in{hr}).                            (* the written bytes *)
            - by smt().
            - by smt().
            - by smt().
            - case: (l{hr} * spx_n + 8 * w{hr} <= k < l{hr} * spx_n + 8 * w{hr} + 8) => hin. (* inside the word or not *)
              - have [hs hse] := fors_sig_small.                      (* the signature size *)
                have [hpos hfit] := tree_fit (to_uint t{hr}) _.       (* tree to_uint t{hr} is inside the signature *)
                - by done.
                rewrite hoff off_leaf.                                (* the offset value *)
                - by smt().
                - by smt().
                - rewrite (rd_sig sig_fors{hr}).                      (* the read bytes *)
                  - by smt().
                  - by smt().
                  - by smt().
                  - have e : k = l{hr} * spx_n + (k - l{hr} * spx_n). (* index arithmetic *)
                    - by ring.
                    have hkd : k %/ spx_n = l{hr}.                    (* the lane of the byte *)
                    - rewrite {1}e divzMDl 1:/# divz_small => /#.
                    have hkm : k %% spx_n = k - l{hr} * spx_n.        (* its offset in the lane *)
                    - rewrite {1}e modzMDl modz_small => /#.
                    rewrite /lf hkd hkm -ht -hsig /Array_fors_sig.to_list nth_mkseq /= => /#. (* the byte *)
              - by apply hlf => /#.

          (* while: code before the word loop *)
          - auto => &hr [#] hsig hmd hseed hA_ hind -> hb0 hb1 hroot hsz hl0 _ hprev hlf hl4 /=. (* name the invariant *)
            have hb9 : to_uint bt < 9.                                   (* a bound *)
            - by smt().
            rewrite tl_word //.                                          (* simplify *)
            have htl := tl_range (to_uint bt) l{hr} _ _.                 (* the tree index is in range *)
            - by done.
            - by done.
            pose T := if W64.of_int (spx_k - 1) \ult bt * W64.of_int 4 + W64.of_int l{hr} then W64.of_int (spx_k - 1) else bt * W64.of_int 4 + W64.of_int l{hr}. (* an abbreviation *)
            pose G := (truncateu32 T `<<` W8.of_int spx_a) + indices{hr}.[tl (to_uint bt) l{hr}]. (* the leaf index word *)
            have hT : to_uint T = tl (to_uint bt) l{hr}.                 (* the tree index word *)
            - by rewrite /T tl_word.
            have hmds : size _md = md_len.                               (* the digest length *)
            - by rewrite -hmd Array_md_len.size_to_list.
            have hix : to_uint indices{hr}.[tl (to_uint bt) l{hr}] = fidx _md (tl (to_uint bt) l{hr}). (* a bound *)
            - by apply idx_word.
            have hfr := fidx_range _md (tl (to_uint bt) l{hr}) hmds htl. (* a fact *)
            have hG : to_uint G = fx _md (tl (to_uint bt) l{hr}).        (* the leaf index *)
            - by rewrite /G leaf_idx 1:/# 1:/# hix hT /fx.
            have hpg : forall l', 0 <= l' < 4 => gidx{hr}.[l{hr} <- G].[l'] = if l' = l{hr} then G else gidx{hr}.[l']. (* the updated entries *)
            - move=> l' hl'.
              by rewrite Array4.get_setE 1:/#.
            split.                                                       (* the unchanged invariant parts *)
            - do ! (split; 1: by smt()).
              exact hlf.
            - move=> li w0 hw [#] _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ hw0 hw1 hli. (* the loop exit *)
              split.                                                     (* the unchanged invariant parts *)
              - done.
              - split.
                - done.
                - split.
                  - done.
                  - split.
                    - done.
                    - split.
                      - done.
                      - split.                                           (* the easy part *)
                        - by done.
                        - split.                                         (* the invariant parts *)
                          - by exact hroot.
                          - split.                                       (* the invariant parts *)
                            - by exact hsz.
                            - split.                                     (* the easy part *)
                              - by smt().
                              - split.                                   (* the invariant parts *)
                                - move=> l' hl'.                         (* a lane l' *)
                                  rewrite hpg 1:/#.
                                  rewrite !Array8.get_setE 1..4:/#.      (* the updated entries *)
                                  case: (l' = l{hr}) => hll.             (* the new lane or an old one *)
                                  - by smt().
                                  - have := hprev l' _.                  (* earlier lanes *)
                                    - by smt().
                                    smt().                               (* arithmetic *)
                                - move=> k hk.
                                  by apply hli => /#.

        (* while: code before the lane loop *)
        - auto => &hr [#] -> hsig hmd hseed hA_ hind hb0 _ hroot hsz hlt /=. (* name the invariant *)
          have hnb : (spx_k + 4 - 1) %/ 4 * 4 %/ 4 = (spx_k + 3) %/ 4. (* a bound *)
          - by rewrite mulzK.
          move: hlt.                                                   (* simplify the hypothesis *)
          rewrite hnb W64.ultE W64.of_uintK modz_small.
          - by smt().
          - move=> hlt.                                                (* introduce *)
            split.                                                     (* the easy part *)
            - by smt().
            - move=> gi l0 li w6 hl0 [#] _ _ _ _ _ _ _ _ _ _ hl4 hgi hli. (* introduce *)
              split.                                                   (* the unchanged invariant parts *)
              - by done.
              - split.
                - by done.
                - split.
                  - by done.
                  - split.
                    - by done.
                    - split.
                      - by done.
                      - split.
                        - by done.
                        - split.
                          - by done.
                          - split.
                            - by done.
                            - split.
                              - by smt().
                              - move=> k hk.                           (* by the invariant *)
                                apply hli => /#.
      - seq 1 : (to_list sig_fors = _sig /\ to_list md = _md /\ to_list seed = _ps /\ adrs_s = _A
            /\ map W32.to_uint (to_list indices) = base_2b _md spx_a spx_k
            /\ batch = bt /\ 0 <= to_uint bt < (spx_k + 3) %/ 4
            /\ (forall t q, 0 <= t < 4 * to_uint bt => 0 <= q < spx_n => roots.[t * spx_n + q] = nth W8.zero (fnode _sig _md _ps (adrs_of _A) (tl 0 t) spx_a) q)
            /\ (forall t, 0 <= t < 4 * to_uint bt => size (fnode _sig _md _ps (adrs_of _A) (tl 0 t) spx_a) = spx_n)
            /\ (forall l, 0 <= l < 4 => to_uint gidx.[l] = fx _md (tl (to_uint bt) l))
            /\ (forall k, 0 <= k < 4 * spx_n => leaves.[k] = nd _sig _md _ps (adrs_of _A) (to_uint bt) 0 k)). (* the leaves *)
        - ecall (Xmss.Hash.thash_x4_n_correct _ps _A w67 leaves_in).   (* the 4-way F (HashT) *)
          auto => &hr [#] hsig hmd hseed hA_ hind hbt hb0 hb1 hroot hsz hgw hlf. (* name the invariant *)
          rewrite hseed hA_ /=.                                        (* simplify *)
          move=> lv hlv.                                               (* introduce *)
          do ! (split; 1: by smt()).                                   (* the unchanged invariant parts *)
          move=> k hk.                                                 (* a byte k *)
          have hl : 0 <= k %/ spx_n < 4.                               (* the lane of byte k *)
          - split.                                                     (* both bounds *)
            - by smt(divz_ge0).
            - move=> _.
              rewrite ltz_divLR /#.
          have hq : 0 <= k %% spx_n < spx_n.                           (* a bound *)
          - by smt().
          have [hg [hw6 hw7]] := hgw (k %/ spx_n) hl.                  (* the lane address *)
          have := hlv (k %/ spx_n) hl.                                 (* the lane hash *)
          rewrite /Xmss.Hash.lane_adrs hw6 hw7 AdrsProps.adrs_of_chain_hash hg /= => hlane. (* simplify *)
          have -> : lv.[k] = nth W8.zero (Xmss.Hash.lane lv (k %/ spx_n)) (k %% spx_n). (* the byte *)
          - by rewrite /Xmss.Hash.lane nth_mkseq // /= -divz_eq.
          rewrite hlane /nd /fnode range_geq //=.                      (* simplify *)
          congr.                                                       (* the same hash inputs *)
          congr.
          have hss : size _sig = fors_sig.                             (* the signature length *)
          - by rewrite -hsig Array_fors_sig.size_to_list.
          have [hs hse] := fors_sig_small.                             (* the signature size *)
          have htk := tl_range (to_uint bt) (k %/ spx_n) _ _.          (* the tree index is in range *)
          - by done.
          - by smt().
          pose tt := tl (to_uint bt) (k %/ spx_n).                     (* an abbreviation *)
          have [hpos hfit] := tree_fit (tt) _.                         (* tree tt is inside the signature *)
          - by done.
          apply (eq_from_nth W8.zero).                                 (* bytewise *)
          - rewrite /Xmss.Hash.lane size_mkseq /fsk /slice size_take 1:/# size_drop 1:/# => /#. (* the sizes *)
          - move=> i.                                                  (* the sizes *)
            rewrite /Xmss.Hash.lane size_mkseq => hi.
            rewrite nth_mkseq 1:/# /= hlf.                             (* the byte *)
            - by smt().
            - rewrite /lf divzMDl 1:/# (divz_small i) 1:/# modzMDl (modz_small i) 1:/# /=. (* simplify *)
              by rewrite /fsk /slice nth_take 1,2:/# nth_drop 1,2:/#.  (* the byte *)
        - seq 3 : (to_list sig_fors = _sig /\ to_list md = _md /\ to_list seed = _ps /\ adrs_s = _A
              /\ map W32.to_uint (to_list indices) = base_2b _md spx_a spx_k
              /\ batch = bt /\ 0 <= to_uint bt < (spx_k + 3) %/ 4
              /\ (forall t q, 0 <= t < 4 * to_uint bt => 0 <= q < spx_n => roots.[t * spx_n + q] = nth W8.zero (fnode _sig _md _ps (adrs_of _A) (tl 0 t) spx_a) q)
              /\ (forall t, 0 <= t < 4 * to_uint bt => size (fnode _sig _md _ps (adrs_of _A) (tl 0 t) spx_a) = spx_n)
              /\ (forall l, 0 <= l < 4 => to_uint gidx.[l] = fx _md (tl (to_uint bt) l))
              /\ (forall k, 0 <= k < 4 * spx_n => nodes.[k] = nd _sig _md _ps (adrs_of _A) (to_uint bt) 0 k)). (* the leaves copied to the nodes *)
          - while (to_list sig_fors = _sig /\ to_list md = _md /\ to_list seed = _ps /\ adrs_s = _A
                /\ map W32.to_uint (to_list indices) = base_2b _md spx_a spx_k
                /\ batch = bt /\ 0 <= to_uint bt < (spx_k + 3) %/ 4
                /\ (forall t q, 0 <= t < 4 * to_uint bt => 0 <= q < spx_n => roots.[t * spx_n + q] = nth W8.zero (fnode _sig _md _ps (adrs_of _A) (tl 0 t) spx_a) q)
                /\ (forall t, 0 <= t < 4 * to_uint bt => size (fnode _sig _md _ps (adrs_of _A) (tl 0 t) spx_a) = spx_n)
                /\ (forall l, 0 <= l < 4 => to_uint gidx.[l] = fx _md (tl (to_uint bt) l))
                /\ (forall k, 0 <= k < 4 * spx_n => leaves.[k] = nd _sig _md _ps (adrs_of _A) (to_uint bt) 0 k)
                /\ 0 <= l <= 4
                /\ (forall k, 0 <= k < l * spx_n => nodes.[k] = nd _sig _md _ps (adrs_of _A) (to_uint bt) 0 k)). (* lanes < l copied *)

            (* while: code in the lane loop *)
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

              (* while: code in the word loop *)
              - auto => &hr [#] hsig hmd hseed hA_ hind hbt hb0 hb1 hroot hsz hgi hlv hl0 hl1 hinc hw0 _ hnd hw /=. (* name the invariant *)
                do ! (split; 1: by smt()).                        (* the unchanged invariant parts *)
                move=> k [hk0 hk1].                               (* a byte k *)
                have hl4 : l{hr} * spx_n + spx_n <= sk_bytes.     (* lane l fits nodes *)
                - rewrite /sk_bytes => /#.
                rewrite (wr_sk nodes{hr}).                        (* the written bytes *)
                - by smt().
                - by smt().
                - by smt().
                - case: (l{hr} * spx_n + 8 * w{hr} <= k < l{hr} * spx_n + 8 * w{hr} + 8) => hin. (* inside the word or not *)
                  - by rewrite (rd_sk leaves{hr}) 1..3:/# hlv /#. (* the read bytes *)
                  - by apply hnd => /#.

              (* while: code before the word loop *)
              - auto => &hr [#] hsig hmd hseed hA_ hind hbt hb0 hb1 hroot hsz hgi hlv hl0 _ hnd hl4 /=. (* name the invariant *)
                split.                       (* the easy part *)
                - by smt().
                - move=> nn w0 hw [#] _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ hw1 hnn. (* the loop exit *)
                  do ! (split; 1: by smt()). (* the unchanged invariant parts *)
                  move=> k hk.               (* by the invariant *)
                  apply hnn => /#.

            (* while: code before the lane loop *)
            - auto => &hr [#] hsig hmd hseed hA_ hind hbt hb0 hb1 hroot hsz hgi hlv /=. (* name the invariant *)
              split.                                                     (* the easy part *)
              - by smt().
              - move=> l0 nn hl [#] _ _ _ _ _ _ _ _ _ _ _ _ hl0 hl4 hnd. (* the loop exit *)
                do ! (split; 1: by smt()).                               (* the unchanged invariant parts *)
                move=> k hk.                                             (* by the invariant *)
                apply hnd => /#.
          - seq 2 : (to_list sig_fors = _sig /\ to_list md = _md /\ to_list seed = _ps /\ adrs_s = _A
                /\ map W32.to_uint (to_list indices) = base_2b _md spx_a spx_k
                /\ batch = bt /\ 0 <= to_uint bt < (spx_k + 3) %/ 4
                /\ (forall t q, 0 <= t < 4 * to_uint bt => 0 <= q < spx_n => roots.[t * spx_n + q] = nth W8.zero (fnode _sig _md _ps (adrs_of _A) (tl 0 t) spx_a) q)
                /\ (forall t, 0 <= t < 4 * to_uint bt => size (fnode _sig _md _ps (adrs_of _A) (tl 0 t) spx_a) = spx_n)
                /\ (forall k, 0 <= k < 4 * spx_n => nodes.[k] = nd _sig _md _ps (adrs_of _A) (to_uint bt) spx_a k)). (* the roots of the batch *)
            - while (to_list sig_fors = _sig /\ to_list md = _md /\ to_list seed = _ps /\ adrs_s = _A
                  /\ map W32.to_uint (to_list indices) = base_2b _md spx_a spx_k
                  /\ batch = bt /\ 0 <= to_uint bt < (spx_k + 3) %/ 4
                  /\ (forall t q, 0 <= t < 4 * to_uint bt => 0 <= q < spx_n => roots.[t * spx_n + q] = nth W8.zero (fnode _sig _md _ps (adrs_of _A) (tl 0 t) spx_a) q)
                  /\ (forall t, 0 <= t < 4 * to_uint bt => size (fnode _sig _md _ps (adrs_of _A) (tl 0 t) spx_a) = spx_n)
                  /\ (forall l, 0 <= l < 4 => to_uint gidx.[l] = fx _md (tl (to_uint bt) l))
                  /\ 0 <= to_uint j <= spx_a
                  /\ (forall k, 0 <= k < 4 * spx_n => nodes.[k] = nd _sig _md _ps (adrs_of _A) (to_uint bt) (to_uint j) k)). (* heights < j done *)

              (* while: code in the height loop *)
              - exists* j. (* height jj *)
                elim* => jj.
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
                - while (to_list sig_fors = _sig /\ to_list md = _md /\ to_list seed = _ps /\ adrs_s = _A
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

                  (* while: code in the lane loop *)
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

                    (* while: code in the select loop *)
                    - auto => &hr [#] hsig hmd hseed hA_ hind hbt hb0 hb1 hroot hsz hgi hj hja hnd hh hl0 hl1 hch hw67 ht hoff hg hjs hbit hinc hw0 _ hcw hw /=. (* name the invariant *)
                      have hL2 : (2 * l{hr} + 2) * spx_n <= lanes2_bytes. (* lane l fits children *)
                      - rewrite /lanes2_bytes.
                        apply StdOrder.IntOrder.ler_wpmul2r => /#.
                      have hL1 : (l{hr} + 1) * spx_n <= sk_bytes.  (* lane l fits nodes *)
                      - rewrite /sk_bytes.
                        apply StdOrder.IntOrder.ler_wpmul2r => /#.
                      have hl0n : 0 <= l{hr} * spx_n.              (* the lane offset is >= 0 *)
                      - apply StdOrder.IntOrder.mulr_ge0 => //.
                      pose C1 := Array_lanes2_bytes.init (WArray_lanes2_bytes.get8 (WArray_lanes2_bytes.set64_direct (WArray_lanes2_bytes.init8 (Array_lanes2_bytes."_.[_]" children{hr})) (2 * l{hr} * spx_n + 8 * w{hr}) _)). (* the first store *)
                      pose C2 := Array_lanes2_bytes.init (WArray_lanes2_bytes.get8 (WArray_lanes2_bytes.set64_direct (WArray_lanes2_bytes.init8 (Array_lanes2_bytes."_.[_]" C1)) ((2 * l{hr} + 1) * spx_n + 8 * w{hr}) _)). (* the second store *)
                      have hw8 : 8 * w{hr} + 8 <= spx_n.           (* word w fits the lane *)
                      - by smt().
                      have hC1 : forall k, 0 <= k < lanes2_bytes => C1.[k] = if 2 * l{hr} * spx_n + 8 * w{hr} <= k < 2 * l{hr} * spx_n + 8 * w{hr} + 8 then (if bit{hr} <> W32.zero then children{hr}.[(2 * l{hr} + 1) * spx_n + 8 * w{hr} + (k - (2 * l{hr} * spx_n + 8 * w{hr}))] else children{hr}.[k]) else children{hr}.[k]. (* the bytes after the first store *)
                      - move=> k hk.                               (* the written bytes *)
                        rewrite /C1 (wr_l2 children{hr}) 1..3:/#.
                        case: (2 * l{hr} * spx_n + 8 * w{hr} <= k < 2 * l{hr} * spx_n + 8 * w{hr} + 8) => // hk8. (* inside the word or not *)
                        case: (bit{hr} <> W32.zero) => hb /=.      (* swapped or not *)
                        - by rewrite (rd_l2 children{hr}) 1..3:/#. (* the read bytes *)
                        - rewrite (rd_l2 children{hr}) 1..3:/#.    (* the read bytes *)
                          congr.
                          by ring.
                      have hC2 : forall k, 0 <= k < lanes2_bytes => C2.[k] = if (2 * l{hr} + 1) * spx_n + 8 * w{hr} <= k < (2 * l{hr} + 1) * spx_n + 8 * w{hr} + 8 then (if bit{hr} <> W32.zero then nodes{hr}.[l{hr} * spx_n + 8 * w{hr} + (k - ((2 * l{hr} + 1) * spx_n + 8 * w{hr}))] else C1.[k]) else C1.[k]. (* the bytes after the second store *)
                      - move=> k hk.                               (* the written bytes *)
                        rewrite /C2 (wr_l2 C1) 1..3:/#.
                        case: ((2 * l{hr} + 1) * spx_n + 8 * w{hr} <= k < (2 * l{hr} + 1) * spx_n + 8 * w{hr} + 8) => // hk8. (* inside the word or not *)
                        case: (bit{hr} <> W32.zero) => hb /=.      (* swapped or not *)
                        - by rewrite (rd_sk nodes{hr}) 1..3:/#.    (* the read bytes *)
                        - rewrite (rd_l2 C1) 1..3:/#.              (* the read bytes *)
                          congr.
                          by ring.
                      split.                                       (* the unchanged invariant parts *)
                      - by done.
                      - split.
                        - by done.
                        - split.
                          - by done.
                          - split.
                            - by done.
                            - split.
                              - by done.
                              - split.
                                - by done.
                                - split.
                                  - by done.
                                  - split.
                                    - by done.
                                    - split.
                                      - by done.
                                      - split.
                                        - by done.
                                        - split.
                                          - by done.
                                          - split.
                                            - by done.
                                            - split.
                                              - by done.
                                              - split.
                                                - by done.
                                                - split.
                                                  - by done.
                                                  - split.         (* two parts *)
                                                    - move=> c hc. (* unfold both stores *)
                                                      rewrite hC2 1:/# hC1 1:/# => /#.
                                                    - split.       (* the unchanged invariant parts *)
                                                      - by done.
                                                      - split.
                                                        - by done.
                                                        - split.
                                                          - by done.
                                                          - split.
                                                            - by done.
                                                            - split.
                                                              - by done.
                                                              - split.
                                                                - by done.
                                                                - split.
                                                                  - by done.
                                                                  - split.
                                                                    - by smt().
                                                                    - move=> q hq. (* the invariant at q *)
                                                                      have [h1 h2] := hcw q hq.
                                                                      have hn1 := hnd (l{hr} * spx_n + q) _.
                                                                      - by smt().
                                                                      rewrite hC2 1:/# hC1 1:/# hC2 1:/# hC1 1:/#. (* unfold both stores *)
                                                                      smt(). (* arithmetic *)

                    (* while: code before the select loop *)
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
                        /\ (forall q, 0 <= q < 8 * w => children.[2 * l * spx_n + q] = nd _sig _md _ps (adrs_of _A) (to_uint bt) (to_uint jj) (l * spx_n + q) /\ children.[(2 * l + 1) * spx_n + q] = nth W8.zero _sig ((to_uint t * (spx_a + 1) + 1 + to_uint jj) * spx_n + q))). (* the copy loop: words < w copied *)

                      (* while: code in the copy loop *)
                      - auto => &hr [#] hsig hmd hseed hA_ hind hbt hb0 hb1 hroot hsz hgi hj hja hnd hh hl0 hl1 hch hw67 ht hoff hg hjs hbit hinc hw0 _ hcw hw /=. (* name the invariant *)
                        have htk : 0 <= to_uint t{hr} < spx_k.          (* the tree index is in range *)
                        - rewrite ht.
                          apply tl_range => //.
                        have hL2 : (2 * l{hr} + 2) * spx_n <= lanes2_bytes. (* lane l fits children *)
                        - rewrite /lanes2_bytes.
                          apply StdOrder.IntOrder.ler_wpmul2r => /#.
                        have hL1 : (l{hr} + 1) * spx_n <= sk_bytes.     (* lane l fits nodes *)
                        - rewrite /sk_bytes.
                          apply StdOrder.IntOrder.ler_wpmul2r => /#.
                        have hl0n : 0 <= l{hr} * spx_n.                 (* the lane offset is >= 0 *)
                        - apply StdOrder.IntOrder.mulr_ge0 => //.
                        have hw8 : 8 * w{hr} + 8 <= spx_n.              (* word w fits the lane *)
                        - by smt().
                        have [hs hse] := fors_sig_small.                (* the signature size *)
                        have [hpos hfit] := tree_fit (to_uint t{hr}) _. (* tree to_uint t{hr} is inside the signature *)
                        - by done.
                        have hjn : (to_uint jj + 2) * spx_n <= (spx_a + 1) * spx_n. (* auth node jj fits the tree *)
                        - apply StdOrder.IntOrder.ler_wpmul2r => /#.
                        have hj0 := W32.to_uint_cmp jj.                 (* jj is a word *)
                        have hj1n : 0 <= (to_uint jj + 1) * spx_n.      (* its offset is >= 0 *)
                        - apply StdOrder.IntOrder.mulr_ge0 => /#.
                        have eA : (to_uint t{hr} * (spx_a + 1) + 1 + to_uint jj) * spx_n = to_uint t{hr} * (spx_a + 1) * spx_n + (to_uint jj + 1) * spx_n. (* index arithmetic *)
                        - by ring.
                        have eF : (to_uint t{hr} + 1) * (spx_a + 1) * spx_n = to_uint t{hr} * (spx_a + 1) * spx_n + (spx_a + 1) * spx_n. (* index arithmetic *)
                        - by ring.
                        have eJ : (to_uint jj + 2) * spx_n = (to_uint jj + 1) * spx_n + spx_n. (* index arithmetic *)
                        - by ring.
                        have hsg : forall i, 0 <= i < fors_sig => nth W8.zero _sig i = sig_fors{hr}.[i]. (* signature bytes *)
                        - move=> i hi.
                          by rewrite -hsig /Array_fors_sig.to_list nth_mkseq.
                        rewrite hoff off_auth.                          (* the offset value *)
                        - by smt().
                        - by done.
                        - by smt().
                        - pose D1 := Array_lanes2_bytes.init (WArray_lanes2_bytes.get8 (WArray_lanes2_bytes.set64_direct (WArray_lanes2_bytes.init8 (Array_lanes2_bytes."_.[_]" children{hr})) (2 * l{hr} * spx_n + 8 * w{hr}) _)). (* the first store *)
                          pose D2 := Array_lanes2_bytes.init (WArray_lanes2_bytes.get8 (WArray_lanes2_bytes.set64_direct (WArray_lanes2_bytes.init8 (Array_lanes2_bytes."_.[_]" D1)) ((2 * l{hr} + 1) * spx_n + 8 * w{hr}) _)). (* the second store *)
                          have hD1 : forall k, 0 <= k < lanes2_bytes => D1.[k] = if 2 * l{hr} * spx_n + 8 * w{hr} <= k < 2 * l{hr} * spx_n + 8 * w{hr} + 8 then nodes{hr}.[l{hr} * spx_n + 8 * w{hr} + (k - (2 * l{hr} * spx_n + 8 * w{hr}))] else children{hr}.[k]. (* the bytes after the first store *)
                          - move=> k hk.                                (* the written bytes *)
                            rewrite /D1 (wr_l2 children{hr}) 1..3:/#.
                            case: (2 * l{hr} * spx_n + 8 * w{hr} <= k < 2 * l{hr} * spx_n + 8 * w{hr} + 8) => // hk8. (* inside the word or not *)
                            by rewrite (rd_sk nodes{hr}) 1..3:/#.       (* the read bytes *)
                          have hD2 : forall k, 0 <= k < lanes2_bytes => D2.[k] = if (2 * l{hr} + 1) * spx_n + 8 * w{hr} <= k < (2 * l{hr} + 1) * spx_n + 8 * w{hr} + 8 then nth W8.zero _sig ((to_uint t{hr} * (spx_a + 1) + 1 + to_uint jj) * spx_n + 8 * w{hr} + (k - ((2 * l{hr} + 1) * spx_n + 8 * w{hr}))) else D1.[k]. (* the bytes after the second store *)
                          - move=> k hk.                                (* the written bytes *)
                            rewrite /D2 (wr_l2 D1) 1..3:/#.
                            case: ((2 * l{hr} + 1) * spx_n + 8 * w{hr} <= k < (2 * l{hr} + 1) * spx_n + 8 * w{hr} + 8) => // hk8. (* inside the word or not *)
                            rewrite (rd_sig sig_fors{hr}) 1..3:/# hsg //. (* the read bytes *)
                            smt().                                      (* arithmetic *)
                          split.                                        (* the unchanged invariant parts *)
                          - by done.
                          - split.
                            - by done.
                            - split.
                              - by done.
                              - split.
                                - by done.
                                - split.
                                  - by done.
                                  - split.
                                    - by done.
                                    - split.
                                      - by done.
                                      - split.
                                        - by done.
                                        - split.
                                          - by done.
                                          - split.
                                            - by done.
                                            - split.
                                              - by done.
                                              - split.
                                                - by done.
                                                - split.
                                                  - by done.
                                                  - split.
                                                    - by done.
                                                    - split.
                                                      - by done.
                                                      - split.          (* two parts *)
                                                        - move=> c hc.  (* unfold both stores *)
                                                          rewrite hD2 1:/# hD1 1:/# => /#.
                                                        - split.        (* the unchanged invariant parts *)
                                                          - by done.
                                                          - split.
                                                            - by done.
                                                            - split.
                                                              - by done.
                                                              - split.
                                                                - by done.
                                                                - split.
                                                                  - by done.
                                                                  - split.
                                                                    - by done.
                                                                    - split.
                                                                      - by done.
                                                                      - split.
                                                                        - by smt().
                                                                        - move=> q hq. (* a byte q *)
                                                                          case: (q < 8 * w{hr}) => hqw. (* copied already or not *)
                                                                          - have [h1 h2] := hcw q _. (* the invariant at q *)
                                                                            - by smt().
                                                                            rewrite hD2 1:/# hD1 1:/# hD2 1:/# hD1 1:/#. (* unfold both stores *)
                                                                            smt(). (* arithmetic *)
                                                                          - have hn1 := hnd (l{hr} * spx_n + q) _. (* the node byte *)
                                                                            - by smt().
                                                                            rewrite hD2 1:/# hD1 1:/# hD2 1:/# hD1 1:/#. (* unfold both stores *)
                                                                            smt(). (* arithmetic *)

                      (* while: code before the copy loop *)
                      - auto => &hr [#] hsig hmd hseed hA_ hind hbt hb0 hb1 hroot hsz hgi hj hja hnd hh hl0 hl1 hch hw67 hl4 /=. (* name the invariant *)
                        rewrite hj.                                      (* simplify *)
                        have hj0 := W32.to_uint_cmp jj.                  (* jj is a word *)
                        have hT := tl_word batch{hr} l{hr} _ _.          (* the tree index word *)
                        - by smt().
                        - by done.
                        have hB : to_uint ((SHR_32 gidx{hr}.[l{hr}] (truncateu8 jj)).`6 `&` W32.one) = fidx _md (tl (to_uint bt) l{hr}) %/ 2 ^ to_uint jj %% 2. (* the path bit *)
                        - have := bit_word gidx{hr}.[l{hr}] jj _.        (* the shift *)
                          - by smt().
                          by rewrite hgi 1:/# fx_par 1:/# => <-.         (* close *)
                        have hG : to_uint ((SHR_32 gidx{hr}.[l{hr}] (truncateu8 jj)).`6 `>>` W8.one) = fx _md (tl (to_uint bt) l{hr}) %/ 2 ^ (to_uint jj + 1). (* the next node index *)
                        - have := shr_next gidx{hr}.[l{hr}] jj _.        (* the shift *)
                          - by smt().
                          by rewrite hgi 1:/# => <-.                     (* close *)
                        move: hT.                                        (* simplify the hypothesis *)
                        rewrite hbt => hT.
                        pose B := (SHR_32 gidx{hr}.[l{hr}] (truncateu8 jj)).`6 `&` W32.one. (* an abbreviation *)
                        split.                                           (* the easy part *)
                        - by smt().
                        - move=> ch0 w0 hnw0 [#] _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ hch0 _ _ _ _ _ _ hw0 hcw0. (* the loop exit *)
                          have hw0e : w0 = spx_n %/ 8.                   (* the loop ran to the end *)
                          - by smt().
                          split.                                         (* two parts *)
                          - split.                                       (* the unchanged invariant parts *)
                            - by done.
                            - split.
                              - by done.
                              - split.
                                - by done.
                                - split.
                                  - by done.
                                  - split.
                                    - by done.
                                    - split.
                                      - by done.
                                      - split.
                                        - by done.
                                        - split.
                                          - by done.
                                          - split.
                                            - by done.
                                            - split.
                                              - by done.
                                              - split.
                                                - by done.
                                                - split.
                                                  - by done.
                                                  - split.
                                                    - by done.
                                                    - split.
                                                      - by done.
                                                      - split.
                                                        - by done.
                                                        - split.
                                                          - by done.
                                                          - split.
                                                            - by done.
                                                            - split.
                                                              - by done.
                                                              - split.
                                                                - by done.
                                                                - split.
                                                                  - by done.
                                                                  - split.
                                                                    - by done.
                                                                    - split. (* the easy part *)
                                                                      - by smt().
                                                                      - move=> q hq. (* nothing selected yet *)
                                                                        have -> /= : (q < 0) = false.
                                                                        - by smt().
                                                                        apply hcw0 => /#. (* by the invariant *)
                          - move=> ch1 w1 hnw1 [#] _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ hch1 _ _ _ _ _ _ hw1 hcw1. (* the loop exit *)
                            split.                                       (* the unchanged invariant parts *)
                            - by done.
                            - split.
                              - by done.
                              - split.
                                - by done.
                                - split.
                                  - by done.
                                  - split.
                                    - by done.
                                    - split.
                                      - by done.
                                      - split.
                                        - by done.
                                        - split.
                                          - by done.
                                          - split.
                                            - by done.
                                            - split.
                                              - by done.
                                              - split.
                                                - by done.
                                                - split.
                                                  - by done.
                                                  - split.
                                                    - by done.
                                                    - split.
                                                      - by done.
                                                      - split.
                                                        - by smt().
                                                        - pose TT := tl (to_uint bt) l{hr}. (* an abbreviation *)
                                                          have htk : 0 <= TT < spx_k. (* the tree index is in range *)
                                                          - apply tl_range => //.
                                                          have hss : size _sig = fors_sig. (* the signature length *)
                                                          - by rewrite -hsig Array_fors_sig.size_to_list.
                                                          have [hs hse] := fors_sig_small. (* the signature size *)
                                                          have [hpos hfit] := tree_fit (TT) _. (* tree TT is inside the signature *)
                                                          - by done.
                                                          have hjn : (to_uint jj + 2) * spx_n <= (spx_a + 1) * spx_n. (* auth node jj fits the tree *)
                                                          - apply StdOrder.IntOrder.ler_wpmul2r => /#.
                                                          have hj1n : 0 <= (to_uint jj + 1) * spx_n. (* its offset is >= 0 *)
                                                          - apply StdOrder.IntOrder.mulr_ge0 => /#.
                                                          have e1 : (TT * (spx_a + 1) + 1 + to_uint jj) * spx_n = TT * (spx_a + 1) * spx_n + (to_uint jj + 1) * spx_n. (* index arithmetic *)
                                                          - by ring.
                                                          have e2 : (TT * (spx_a + 1) + 2 + to_uint jj) * spx_n = TT * (spx_a + 1) * spx_n + (to_uint jj + 2) * spx_n. (* index arithmetic *)
                                                          - by ring.
                                                          have e3 : (TT + 1) * (spx_a + 1) * spx_n = TT * (spx_a + 1) * spx_n + (spx_a + 1) * spx_n. (* index arithmetic *)
                                                          - by ring.
                                                          have hau : forall q, 0 <= q < spx_n => nth W8.zero _sig ((TT * (spx_a + 1) + 1 + to_uint jj) * spx_n + q) = nth W8.zero (fauth _sig TT (to_uint jj)) q. (* auth bytes come from the signature *)
                                                          - move=> q hq. (* the byte *)
                                                            rewrite /fauth /slice nth_take.
                                                            - by smt().
                                                            - by smt().
                                                            - rewrite nth_drop => /#. (* the byte *)
                                                          have hsa : size (fauth _sig TT (to_uint jj)) = spx_n. (* an auth node has n bytes *)
                                                          - rewrite /fauth /slice size_take. (* the sizes *)
                                                            - by smt().
                                                            - rewrite e1 e2 size_drop. (* the sizes *)
                                                              - by smt().
                                                              - smt().   (* arithmetic *)
                                                          have hsn := size_fnode _sig _md _ps (adrs_of _A) TT (to_uint jj) _. (* a node has n bytes *)
                                                          - by smt().
                                                          have hnd' : forall q, 0 <= q < spx_n => nd _sig _md _ps (adrs_of _A) (to_uint bt) (to_uint jj) (l{hr} * spx_n + q) = nth W8.zero (fnode _sig _md _ps (adrs_of _A) TT (to_uint jj)) q. (* node bytes of lane l *)
                                                          - move=> q hq. (* close *)
                                                            by rewrite /nd divzMDl 1:/# (divz_small q) 1:/# modzMDl (modz_small q) 1:/#.
                                                          have hBz : (B <> W32.zero) = (fidx _md TT %/ 2 ^ to_uint jj %% 2 <> 0). (* the bit is set iff the node is odd *)
                                                          - rewrite /B /TT -hB eq_iff. (* words are equal by value *)
                                                            split.       (* both directions *)
                                                            - apply contraLR => /= h. (* a zero value is the zero word *)
                                                              apply W32.to_uint_eq. (* words are equal by value *)
                                                              by rewrite h.
                                                            - apply contraLR => /= h. (* the zero word has value 0 *)
                                                              by rewrite h.
                                                          have hw1e : 8 * w1 = spx_n. (* the loop ran to the end *)
                                                          - by smt().
                                                          have hTT : to_uint (if W64.of_int (spx_k - 1) \ult bt * W64.of_int 4 + W64.of_int l{hr} then W64.of_int (spx_k - 1) else bt * W64.of_int 4 + W64.of_int l{hr}) = TT. (* the tree index word *)
                                                          - by rewrite hT.
                                                          split.         (* two parts *)
                                                          - move=> c hc. (* a child byte c *)
                                                            case: (c < l{hr} * (2 * spx_n)) => hcl. (* earlier lanes *)
                                                            - apply hch1 => /#.
                                                            - have el : (l{hr} + 1) * (2 * spx_n) = l{hr} * (2 * spx_n) + 2 * spx_n. (* index arithmetic *)
                                                              - by ring.
                                                              have e2l : 2 * l{hr} * spx_n = l{hr} * (2 * spx_n). (* index arithmetic *)
                                                              - by ring.
                                                              have ec : c = l{hr} * (2 * spx_n) + (c - l{hr} * (2 * spx_n)). (* index arithmetic *)
                                                              - by ring.
                                                              have hr0 : 0 <= c - l{hr} * (2 * spx_n) < 2 * spx_n. (* a bound *)
                                                              - by smt().
                                                              have hcd : c %/ (2 * spx_n) = l{hr}. (* the lane of the byte *)
                                                              - by rewrite {1}ec divzMDl 1:/# (divz_small (c - l{hr} * (2 * spx_n))) 1:/#.
                                                              have hcm : c %% (2 * spx_n) = c - l{hr} * (2 * spx_n). (* its offset in the lane *)
                                                              - by rewrite {1}ec modzMDl (modz_small (c - l{hr} * (2 * spx_n))) 1:/#.
                                                              rewrite hcd hcm /chl -/TT. (* simplify *)
                                                              case: (c - l{hr} * (2 * spx_n) < spx_n) => hlo. (* left or right child *)
                                                              - have [h1 _] := hcw1 (c - l{hr} * (2 * spx_n)) _. (* the invariant at q *)
                                                                - by smt().
                                                                move: h1. (* simplify the hypothesis *)
                                                                rewrite e2l -ec hw1e hlo hBz hTT /= => ->.
                                                                case: (fidx _md TT %/ 2 ^ to_uint jj %% 2 = 0) => hp /=. (* by the path bit *)
                                                                - rewrite nth_cat hsn hlo /= hnd'. (* the node half *)
                                                                  - by smt().
                                                                  - done.
                                                                - rewrite nth_cat hsa hlo /= hau. (* the auth half *)
                                                                  - by smt().
                                                                  - done.
                                                              - have [_ h2] := hcw1 (c - l{hr} * (2 * spx_n) - spx_n) _. (* the invariant at q *)
                                                                - by smt().
                                                                have ec2 : (2 * l{hr} + 1) * spx_n + (c - l{hr} * (2 * spx_n) - spx_n) = c. (* index arithmetic *)
                                                                - by ring.
                                                                move: h2. (* simplify the hypothesis *)
                                                                rewrite ec2 hw1e hBz hTT.
                                                                have -> /= : c - l{hr} * (2 * spx_n) - spx_n < spx_n. (* in range *)
                                                                - by smt().
                                                                move=> ->. (* the invariant byte *)
                                                                case: (fidx _md TT %/ 2 ^ to_uint jj %% 2 = 0) => hp /=. (* by the path bit *)
                                                                - rewrite nth_cat hsn hlo /= hau. (* the auth half *)
                                                                  - by smt().
                                                                  - done.
                                                                - rewrite nth_cat hsa hlo /= hnd'. (* the node half *)
                                                                  - by smt().
                                                                  - done.
                                                          - move=> l' hl'. (* a lane l' *)
                                                            rewrite !Array8.get_setE 1..4:/#. (* the updated entries *)
                                                            case: (l' = l{hr}) => hll. (* the new lane or an old one *)
                                                            - by rewrite hll /= (_ : 2 * l{hr} <> 2 * l{hr} + 1) 1:/# /= hh hG. (* close *)
                                                            - rewrite (_ : 2 * l' <> 2 * l{hr} + 1) 1:/# (_ : 2 * l' <> 2 * l{hr}) 1:/# (_ : 2 * l' + 1 <> 2 * l{hr} + 1) 1:/# (_ : 2 * l' + 1 <> 2 * l{hr}) 1:/# /=. (* simplify *)
                                                              apply hw67 => /#. (* by the invariant *)

                  (* while: code before the lane loop *)
                  - auto => &hr [#] <- hsig hmd hseed hA_ hind hbt hb0 hb1 hroot hsz hgi hj0 hj1 hnd hlt /=. (* the lane loop entry *)
                    have hja : to_uint jj < spx_a.                      (* simplify the hypothesis *)
                    - move: hlt.
                      rewrite W32.ultE W32.of_uintK => /#.
                    split.                                              (* the easy part *)
                    - by smt().
                    - move=> ch l0 w hnl [#] _ _ _ _ _ _ _ _ _ _ _ _ _ _ hl1 hch hw67. (* the loop exit *)
                      have hl4 : l0 = 4.                                (* the loop ran to the end *)
                      - by smt().
                      split.                                            (* the unchanged invariant parts *)
                      - by done.
                      - split.
                        - by done.
                        - split.
                          - by done.
                          - split.
                            - by done.
                            - split.
                              - by done.
                              - split.
                                - by done.
                                - split.
                                  - by done.
                                  - split.
                                    - by done.
                                    - split.
                                      - by done.
                                      - split.
                                        - by done.
                                        - split.
                                          - by done.
                                          - split.
                                            - by done.
                                            - split.                    (* two parts *)
                                              - move=> c hc.            (* by the invariant *)
                                                apply hch => /#.
                                              - move=> l' hl'.          (* by the invariant *)
                                                apply hw67 => /#.
                - wp.                                                   (* the straight-line code *)
                  ecall (Xmss.thash_x4_2n_correct _ps _A w67 children). (* the four parent hashes *)
                  auto => &hr [#] hsig hmd hseed hA_ hind hbt hb0 hb1 hroot hsz hgi -> hj hnd hch hw67 /=. (* name the invariant *)
                  rewrite hseed hA_ /=.                                 (* simplify *)
                  move=> nv hnv.
                  have hj1 : to_uint (jj + W32.one) = to_uint jj + 1.   (* a bound *)
                  - rewrite W32.to_uintD_small /= /#.
                  rewrite hj1.                                          (* simplify *)
                  have hj0 := W32.to_uint_cmp jj.                       (* jj is a word *)
                  split.                                                (* the unchanged invariant parts *)
                  - by done.
                  - split.
                    - by done.
                    - split.
                      - by done.
                      - split.
                        - by done.
                        - split.
                          - by done.
                          - split.
                            - by done.
                            - split.
                              - by done.
                              - split.
                                - by done.
                                - split.
                                  - by smt().
                                  - move=> k hk.                        (* a byte k *)
                                    have hl : 0 <= k %/ spx_n < 4.      (* the lane of byte k *)
                                    - split.                            (* both bounds *)
                                      - by smt(divz_ge0).
                                      - move=> _.
                                        rewrite ltz_divLR /#.
                                    have hq : 0 <= k %% spx_n < spx_n.  (* a bound *)
                                    - by smt().
                                    have [hw6 hw7] := hw67 (k %/ spx_n) hl. (* the lane address *)
                                    have := hnv (k %/ spx_n) hl.        (* the lane hash *)
                                    rewrite /Xmss.Hash.lane_adrs hw6 AdrsProps.adrs_of_chain_hash hw7 hj1 => hlane. (* simplify *)
                                    have -> : nv.[k] = nth W8.zero (Xmss.Hash.lane nv (k %/ spx_n)) (k %% spx_n). (* the byte *)
                                    - by rewrite /Xmss.Hash.lane nth_mkseq // /= -divz_eq.
                                    rewrite hlane /nd fnodeS 1:/# /fstep. (* simplify *)
                                    congr.                              (* the same hash inputs *)
                                    congr.
                                    pose l0 := k %/ spx_n.              (* an abbreviation *)
                                    have htk := tl_range (to_uint bt) l0 _ _. (* the tree index is in range *)
                                    - by done.
                                    - by smt().
                                    have hss : size _sig = fors_sig.    (* the signature length *)
                                    - by rewrite -hsig Array_fors_sig.size_to_list.
                                    have [hs hse] := fors_sig_small.    (* the signature size *)
                                    have [hpos hfit] := tree_fit (tl (to_uint bt) l0) _. (* tree tl (to_uint bt) l0 is inside the signature *)
                                    - by done.
                                    have hjn : (to_uint jj + 2) * spx_n <= (spx_a + 1) * spx_n. (* auth node jj fits the tree *)
                                    - apply StdOrder.IntOrder.ler_wpmul2r => /#.
                                    have hsa : size (fauth _sig (tl (to_uint bt) l0) (to_uint jj)) = spx_n. (* an auth node has n bytes *)
                                    - rewrite /fauth /slice size_take.  (* the sizes *)
                                      - by smt().
                                      - have e1 : (tl (to_uint bt) l0 * (spx_a + 1) + 1 + to_uint jj) * spx_n = tl (to_uint bt) l0 * (spx_a + 1) * spx_n + (to_uint jj + 1) * spx_n. (* index arithmetic *)
                                        - by ring.
                                        have e2 : (tl (to_uint bt) l0 * (spx_a + 1) + 2 + to_uint jj) * spx_n = tl (to_uint bt) l0 * (spx_a + 1) * spx_n + (to_uint jj + 2) * spx_n. (* index arithmetic *)
                                        - by ring.
                                        have e3 : (tl (to_uint bt) l0 + 1) * (spx_a + 1) * spx_n = tl (to_uint bt) l0 * (spx_a + 1) * spx_n + (spx_a + 1) * spx_n. (* index arithmetic *)
                                        - by ring.
                                        have hj1n : 0 <= (to_uint jj + 1) * spx_n. (* its offset is >= 0 *)
                                        - apply StdOrder.IntOrder.mulr_ge0 => /#.
                                        rewrite e1 e2 size_drop.        (* the sizes *)
                                        - by smt().
                                        - smt().                        (* arithmetic *)
                                    have hsn := size_fnode _sig _md _ps (adrs_of _A) (tl (to_uint bt) l0) (to_uint jj) _. (* a node has n bytes *)
                                    - by smt().
                                    have -> : (if fidx _md (tl (to_uint bt) l0) %/ 2 ^ to_uint jj %% 2 = 0 then fnode _sig _md _ps (adrs_of _A) (tl (to_uint bt) l0) (to_uint jj) ++ fauth _sig (tl (to_uint bt) l0) (to_uint jj) else fauth _sig (tl (to_uint bt) l0) (to_uint jj) ++ fnode _sig _md _ps (adrs_of _A) (tl (to_uint bt) l0) (to_uint jj)) = chl _sig _md _ps (adrs_of _A) (to_uint bt) (to_uint jj) l0. (* fold chl *)
                                    - by rewrite /chl.
                                    apply (eq_from_nth W8.zero).        (* bytewise *)
                                    - rewrite /chl.                     (* by the path bit *)
                                      case: (fidx _md (tl (to_uint bt) l0) %/ 2 ^ to_uint jj %% 2 = 0) => _.
                                      - by rewrite size_cat /Xmss.lane2 size_mkseq /#. (* the node, then the authentication node *)
                                      - by rewrite size_cat /Xmss.lane2 size_mkseq /#. (* the authentication node, then the node *)
                                    - move=> i.                         (* the sizes *)
                                      rewrite /Xmss.lane2 size_mkseq => hi.
                                      rewrite nth_mkseq 1:/# /= hch.    (* the byte *)
                                      - have : (l0 + 1) * (2 * spx_n) <= 4 * (2 * spx_n). (* a fact *)
                                        - apply StdOrder.IntOrder.ler_wpmul2r => /#.
                                        move=> hle.                     (* introduce *)
                                        have : 0 <= l0 * (2 * spx_n).
                                        - apply StdOrder.IntOrder.mulr_ge0 => /#.
                                        smt().                          (* arithmetic *)
                                      - by rewrite divzMDl 1:/# (divz_small i) 1:/# modzMDl (modz_small i) 1:/#. (* close *)

              (* while: code before the height loop *)
              - auto => &hr [#] hsig hmd hseed hA_ hind hbt hb0 hb1 hroot hsz hgi hnd /=. (* j = 0 *)
                split.                                               (* the leaves *)
                - by smt().
                - move=> j0 nn.                                      (* after the heights *)
                  rewrite W32.ultE W32.of_uintK modz_small.
                  - by smt().
                  - move=> hj [#] _ _ _ _ _ _ _ _ _ _ _ hj0 hj1 hnn. (* j = a *)
                    have hja : to_uint j0 = spx_a.                   (* height a *)
                    - by smt().
                    do ! (split; 1: by smt()).                       (* the frame *)
                    move=> k hk.                                     (* the roots of the trees *)
                    by rewrite -hja hnn.
            - wp.                                                    (* the next batch *)

              while (to_list sig_fors = _sig /\ to_list md = _md /\ to_list seed = _ps /\ adrs_s = _A
                  /\ map W32.to_uint (to_list indices) = base_2b _md spx_a spx_k
                  /\ batch = bt /\ 0 <= to_uint bt < (spx_k + 3) %/ 4
                  /\ off = bt * W64.of_int (4 * spx_n) /\ 0 <= l <= 4
                  /\ (forall t q, 0 <= t < 4 * to_uint bt + l => 0 <= q < spx_n => roots.[t * spx_n + q] = nth W8.zero (fnode _sig _md _ps (adrs_of _A) (tl 0 t) spx_a) q)
                  /\ (forall k, 0 <= k < 4 * spx_n => nodes.[k] = nd _sig _md _ps (adrs_of _A) (to_uint bt) spx_a k)). (* roots of lanes < l stored *)

              (* while: code in the lane loop *)
              - wp. (* the next lane *)

                while (to_list sig_fors = _sig /\ to_list md = _md /\ to_list seed = _ps /\ adrs_s = _A
                    /\ map W32.to_uint (to_list indices) = base_2b _md spx_a spx_k
                    /\ batch = bt /\ 0 <= to_uint bt < (spx_k + 3) %/ 4
                    /\ off = bt * W64.of_int (4 * spx_n) /\ 0 <= l < 4
                    /\ (forall t q, 0 <= t < 4 * to_uint bt + l => 0 <= q < spx_n => roots.[t * spx_n + q] = nth W8.zero (fnode _sig _md _ps (adrs_of _A) (tl 0 t) spx_a) q)
                    /\ (forall k, 0 <= k < 4 * spx_n => nodes.[k] = nd _sig _md _ps (adrs_of _A) (to_uint bt) spx_a k)
                    /\ inc = spx_n %/ 8 /\ 0 <= w <= inc
                    /\ (forall q, 0 <= q < 8 * w => roots.[(4 * to_uint bt + l) * spx_n + q] = nth W8.zero (fnode _sig _md _ps (adrs_of _A) (tl 0 (4 * to_uint bt + l)) spx_a) q)). (* words < w stored *)

                (* while: code in the word loop *)
                - auto => &hr [#] hsig hmd hseed hA_ hind hbt hb0 hb1 hoff hl0 hl1 hroot hnd hinc hw0 _ hcur hw /=. (* one word *)
                  have hb9 : to_uint bt < 9.                        (* a bound *)
                  - by smt().
                  have hkp : (4 * to_uint bt + l{hr} + 1) * spx_n <= fors_kpad_bytes. (* a bound *)
                  - rewrite /fors_kpad_bytes.
                    apply StdOrder.IntOrder.ler_wpmul2r => /#.
                  have hbn : to_uint bt * (4 * spx_n) <= 8 * 128.   (* a bound *)
                  - apply StdOrder.IntOrder.ler_pmul => /#.
                  have hbn0 : 0 <= to_uint bt * (4 * spx_n).        (* a bound *)
                  - apply StdOrder.IntOrder.mulr_ge0 => /#.
                  have hln : l{hr} * spx_n <= 3 * 32.               (* a bound *)
                  - apply StdOrder.IntOrder.ler_pmul => /#.
                  have hln0 : 0 <= l{hr} * spx_n.                   (* the lane offset is >= 0 *)
                  - apply StdOrder.IntOrder.mulr_ge0 => //.
                  have hO : to_uint (off{hr} + W64.of_int (l{hr} * spx_n + 8 * w{hr})) = (4 * to_uint bt + l{hr}) * spx_n + 8 * w{hr}. (* a fact *)
                  - have h4n : to_uint (W64.of_int (4 * spx_n)) = 4 * spx_n. (* a bound *)
                    - rewrite W64.of_uintK modz_small => /#.
                    have hL : to_uint (W64.of_int (l{hr} * spx_n + 8 * w{hr})) = l{hr} * spx_n + 8 * w{hr}. (* a bound *)
                    - rewrite W64.of_uintK modz_small => /#.
                    have hM : to_uint (bt * W64.of_int (4 * spx_n)) = to_uint bt * (4 * spx_n). (* a bound *)
                    - rewrite W64.to_uintM_small h4n // => /#.
                    rewrite hoff W64.to_uintD_small hM hL.          (* the offset value *)
                    - by smt().
                    - by ring.
                  split.                                            (* the unchanged invariant parts *)
                  - by done.
                  - split.
                    - by done.
                    - split.
                      - by done.
                      - split.
                        - by done.
                        - split.
                          - by done.
                          - split.
                            - by done.
                            - split.
                              - by done.
                              - split.
                                - by done.
                                - split.
                                  - by done.
                                  - have htl : tl (to_uint bt) l{hr} = tl 0 (4 * to_uint bt + l{hr}). (* the tree index is in range *)
                                    - by rewrite /tl.
                                    have hl4n : (l{hr} + 1) * spx_n <= 4 * spx_n. (* a bound *)
                                    - apply StdOrder.IntOrder.ler_wpmul2r => /#.
                                    have hndl : forall q, 0 <= q < spx_n => nodes{hr}.[l{hr} * spx_n + q] = nth W8.zero (fnode _sig _md _ps (adrs_of _A) (tl 0 (4 * to_uint bt + l{hr})) spx_a) q. (* node bytes of lane l *)
                                    - move=> q hq.                  (* a byte q *)
                                      rewrite hnd 1:/# /nd divzMDl 1:/# (divz_small q) 1:/# modzMDl (modz_small q) 1:/# /=.
                                      by rewrite htl.               (* close *)
                                    split.                          (* two parts *)
                                    - move=> t0 q [ht0 ht1] hq.     (* a root byte *)
                                      have hle : (t0 + 1) * spx_n <= (4 * to_uint bt + l{hr}) * spx_n. (* a bound *)
                                      - apply StdOrder.IntOrder.ler_wpmul2r => /#.
                                      have htn : 0 <= t0 * spx_n.   (* a bound *)
                                      - apply StdOrder.IntOrder.mulr_ge0 => //.
                                      rewrite hO (wr_kp roots{hr}). (* the written bytes *)
                                      - by smt().
                                      - by smt().
                                      - by smt().
                                      - rewrite ifF 1:/#.           (* simplify *)
                                        by apply hroot.             (* by the invariant *)
                                    - split.                        (* the unchanged invariant parts *)
                                      - by done.
                                      - split.
                                        - by done.
                                        - split.
                                          - by smt().
                                          - move=> q hq.            (* a byte q *)
                                            have htn : 0 <= (4 * to_uint bt + l{hr}) * spx_n. (* a bound *)
                                            - apply StdOrder.IntOrder.mulr_ge0 => /#.
                                            rewrite hO (wr_kp roots{hr}). (* the written bytes *)
                                            - by smt().
                                            - by smt().
                                            - by smt().
                                            - case: (8 * w{hr} <= q) => hq8. (* copied already or not *)
                                              - rewrite ifT 1:/# (rd_sk nodes{hr}) 1..3:/#. (* the read bytes *)
                                                by rewrite (_ : l{hr} * spx_n + 8 * w{hr} + ((4 * to_uint bt + l{hr}) * spx_n + q - ((4 * to_uint bt + l{hr}) * spx_n + 8 * w{hr})) = l{hr} * spx_n + q) 1:/# hndl /#. (* close *)
                                              - by rewrite ifF 1:/# hcur /#. (* close *)

                (* while: code before the word loop *)
                - auto => &hr [#] hsig hmd hseed hA_ hind hbt hb0 hb1 hoff hl0 _ hroot hnd hl4 /=. (* the words of lane l *)
                  split.                                    (* the easy part *)
                  - by smt().
                  - move=> rr w0 hw [#] _ _ _ _ _ _ _ _ _ _ _ hrr _ _ hw1 hcur. (* the loop exit *)
                    split.                                  (* the unchanged invariant parts *)
                    - by done.
                    - split.
                      - by done.
                      - split.
                        - by done.
                        - split.
                          - by done.
                          - split.
                            - by done.
                            - split.
                              - by done.
                              - split.
                                - by done.
                                - split.
                                  - by done.
                                  - split.
                                    - by smt().
                                    - split.                (* the invariant parts *)
                                      - move=> t0 q ht hq.  (* a root byte *)
                                        case: (t0 < 4 * to_uint bt + l{hr}) => hlt. (* earlier roots *)
                                        - by apply hrr => /#.
                                        - have -> : t0 = 4 * to_uint bt + l{hr}. (* the current root *)
                                          - by smt().
                                          apply hcur => /#. (* by the invariant *)
                                      - by exact hnd.

              (* while: code before the lane loop *)
              - auto => &hr [#] hsig hmd hseed hA_ hind hbt hb0 hb1 hroot hsz hnd /=. (* the four lanes *)
                split.                                                 (* the easy part *)
                - by smt().
                - move=> l0 rr hl [#] _ _ _ _ _ _ _ _ _ hl0 hl4 hrr _. (* the loop exit *)
                  have hb1' : to_uint (bt + W64.one) = to_uint bt + 1. (* a fact *)
                  - rewrite W64.to_uintD_small /= /#.
                  rewrite hbt hb1' hsig hmd hseed hA_ hind /=.         (* simplify *)
                  split.                                               (* the easy part *)
                  - by smt().
                  - split.                                             (* the invariant parts *)
                    - move=> t0 q ht hq.                               (* the nodes stored so far *)
                      apply hrr => /#.
                    - move=> t0 ht.                                    (* their sizes *)
                      apply size_fnode => /#.

    (* while: code before the batch loop *)
    - wp.                                                                (* the batch counter *)
      ecall (Xmss.Wots.adrs_clone_eq adrs).                              (* the copy of ADRS *)
      ecall (Xmss.Wots.copy_nbytes_eq pkseed).                           (* the copy of PK.seed *)
      ecall (Encoding.base_2b_fors_correct (to_list md)).                (* the indices (EncodingT) *)
      auto => &hr /> ind hind.                                           (* the precondition *)
      split.                                                             (* no root yet *)
      - by smt().
      - move=> b r hexit _ hb0 hb1 hr hs.                                (* after the batches *)
        have hnb : (spx_k + 3) %/ 4 * 4 %/ 4 = (spx_k + 3) %/ 4.         (* ceil(k / 4) batches *)
        - by rewrite mulzK.
        move: hexit.                                                     (* as integers *)
        rewrite hnb W64.ultE W64.of_uintK modz_small.
        - by smt().
        - move=> hexit.                                                  (* batch >= ceil(k / 4) *)
          have hbE : to_uint b = (spx_k + 3) %/ 4.                       (* all of them *)
          - by smt().
          have h4 : spx_k <= 4 * to_uint b.                              (* which cover the k trees *)
          - rewrite hbE => /#.
          have htl : forall t0, 0 <= t0 < spx_k => tl 0 t0 = t0.         (* tree t is lane t *)
          - move=> t0 ht.
            rewrite /tl /#.
          split => [t0 q ht0 ht1 hq0 hq1 | t0 ht0 ht1].                  (* the roots and their sizes *)
          - rewrite -{2}(htl t0) 1:/#.                                   (* root t *)
            apply hr => /#.
          - rewrite -(htl t0) 1:/#.                                      (* has n bytes *)
            apply hs => /#.
  - ecall (Xmss.Hash.T_k_correct _ps (setKeyPairAddress (setTypeAndClear (adrs_of _A) FORS_ROOTS) (getKeyPairAddress (adrs_of _A))) (flatten (map (fun i => fnode _sig _md _ps (adrs_of _A) i spx_a) (range 0 spx_k)))). (* T_k of the roots (HashT) *)
    wp.                                                                  (* the copy of the roots *)
    ecall (Adrs.adrs_set_key_pair_addr_correct (adrs_of forspkadrs) (to_uint kpa)). (* its key pair address *)
    ecall (Adrs.adrs_get_key_pair_addr_correct (adrs_of adrs_s)).        (* ... read from ADRS *)
    ecall (Adrs.adrs_set_type_and_clear_correct (adrs_of forspkadrs) 4). (* the type FORS_ROOTS *)
    ecall (Xmss.Wots.adrs_clone_eq adrs_s).                              (* a copy of ADRS *)
    auto => &hr [#] hsig hmd hseed -> hind hroot hsz /=.                 (* after the batches *)
    move=> _ -> a1 ha1 kp hkp a2 ha2.                                    (* the addresses *)
    split.                                                               (* the pre of T_k, then the result *)
    - rewrite hseed ha2 ha1 hkp /FORS_ROOTS /=.                          (* forspkADRS *)
      have := roots_blocks roots{hr} (fun i => fnode _sig _md _ps (adrs_of _A) i spx_a) hsz hroot. (* the roots as a list *)
      by rewrite /=.                                                     (* are the spec roots *)
    - move=> _ r ->.                                                     (* the result of T_k *)
      rewrite fors_pkFromSig_roots // 1:AdrsProps.size_adrs_of.          (* is the spec (fors_pkFromSig_roots) *)
      - done.                                                            (* ADRS has 32 bytes *)
      - by rewrite -hmd Array_md_len.size_to_list.                       (* md has md_len bytes *)
qed.

(* The tree height and index setters read only the first 24 bytes of ADRS. *)
lemma tree_top24 (a b : adrs) (l j : int) : size a = 32 => size b = 32 => slice a 0 24 = slice b 0 24 =>
  setTreeIndex (setTreeHeight a l) j = setTreeIndex (setTreeHeight b l) j.
proof.
  move=> ha hb h.                                              (* the same first 24 bytes *)
  have e : forall (x : adrs), size x = 32 => slice (setChainAddress x l) 0 28 = slice x 0 24 ++ toByte l 4. (* the first 28 bytes after the height *)
  - move=> x hx.                                               (* are in the first two parts *)
    rewrite /setChainAddress -catA catA Xmss.slice0_cat.
    - by rewrite size_cat /slice size_take // size_drop // hx. (* of 28 bytes *)
    - rewrite {1}/slice drop0 take_oversize //.                (* all of them *)
      by rewrite size_cat /slice size_take // size_drop // hx. (* 28 bytes *)
  by rewrite /setHashAddress !e // h.                          (* the same 28 bytes, then the index *)
qed.

(* fors_pkFromSig reads only the first 24 bytes of ADRS: __fors_sign changes
   the rest, and slh_sign_internal_ passes its ADRS on (InternalT). *)
lemma fors_pkFromSig_top24 (sig md ps : bytes) (a b : adrs) : size a = 32 => size b = 32 => slice a 0 24 = slice b 0 24 => size md = md_len =>
  fors_pkFromSig R.p sig md ps a = fors_pkFromSig R.p sig md ps b.
proof.
  move=> ha hb h hmd.                                                   (* the same first 24 bytes *)
  rewrite !fors_pkFromSig_roots //.                                     (* T_k of the roots *)
  have h16 : slice a 0 16 = slice b 0 16.                               (* the same first 16 bytes *)
  - by rewrite -(Xmss.slice0_slice0 a 16 24) // h Xmss.slice0_slice0.
  have hk : slice a 20 24 = slice b 20 24.                              (* and the same key pair address *)
  - have e : forall (x : adrs), slice x 20 24 = drop 20 (slice x 0 24). (* bytes 20 .. 23 are in the first 24 *)
    - move=> x.
      by rewrite /slice drop0 /= drop_take.
    by rewrite !e h.                                                    (* of the same bytes *)
  rewrite /getKeyPairAddress hk (Xmss.clear_top a b) //.                (* the ADRS of T_k *)
  congr. congr.                                                         (* root by root; tree by tree *)
  congr.
  apply fun_ext => i /=.
  rewrite /fnode /fstep (tree_top24 a b) //.                            (* the leaf *)
  congr.                                                                (* height by height *)
  apply fun_ext => x.
  apply fun_ext => k.
  by rewrite (tree_top24 a b).                                          (* the same ADRS *)
qed.

(* (SHAKE) Correctness: if __fors_pkfromsig terminates, its result is the one
   of the specification (partial correctness).

   Implementation: M.__fors_pkfromsig (Jasmin).
   Specification:  fors_pkFromSig (FIPS205_FORS). *)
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
  exists* adrs.                                            (* fix the address *)
  elim* => A.
  ecall (fors_pkfromsig_body_correct _sig _md _pk_seed A). (* the body lemma *)
  auto.                                                    (* the inputs match *)
qed.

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
   value of leaf idx, a PRF output. *)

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
   of the specification (partial correctness).

   Implementation: M.__fors_skgen (Jasmin).
   Specification:  fors_skGen (FIPS205_FORS). *)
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

(* a is between 6 and 14, so the heights fit in any word. *)
lemma spx_a_bounds : 6 <= spx_a <= 14.
proof.
  rewrite /spx_a.                  (* unfold a to a field of p *)
  case: p_family => [|] ->.        (* one goal per parameter set *)
  - by rewrite /slh_dsa_sha2_128s. (* sha2128s: compute *)
  - by rewrite /slh_dsa_sha2_128f. (* sha2128f: compute *)
qed.

(* The flat tree stores the heights of one FORS tree one after the other,
   from the 2^a leaves up to the root: local node j at height l has label
   lbl j l, and its n bytes start at byte lbl j l * n. *)
op lbl (j l : int) : int = 2 ^ (spx_a + 1) - 2 ^ (spx_a + 1 - l) + j.

(* The label of a node (forest_label): 2^(a + 1) - 2^(a + 1 - z) + i mod 2^(a - z). *)
lemma forest_label_lbl (_j _l : int) :
  hoare [ M.__forest_label :
    to_uint i = _j /\ to_uint z = _l /\ 0 <= _l <= spx_a ==>
    to_uint res = lbl (_j %% 2 ^ (spx_a - _l)) _l ].
proof.
  proc.                                                                 (* replace the procedure by its body *)
  have hA := spx_a_bounds.                                              (* 6 <= a <= 14 *)
  auto => &hr [#] hj hl hl0 hl1 /=.                                     (* the straight-line code *)
  have he1 : to_uint (W32.of_int (spx_a + 1)) = spx_a + 1.              (* a + 1 as a word *)
  - rewrite W32.of_uintK modz_small /#.
  have he2 : to_uint (W32.of_int (spx_a + 1) - z{hr}) = spx_a + 1 - _l. (* a + 1 - z does not wrap *)
  - rewrite W32.to_uintB 1:W32.uleE /#.
  have hp1 := XmssT.shl1 (W32.of_int (spx_a + 1)) _.                    (* 2^(a + 1) (XmssT.shl1) *)
  - by rewrite he1 /#.
  have hp2 := XmssT.shl1 (W32.of_int (spx_a + 1) - z{hr}) _.            (* 2^(a + 1 - z) (XmssT.shl1) *)
  - by rewrite he2 /#.
  rewrite he1 in hp1.                                                   (* the exponents *)
  rewrite he2 in hp2.
  have hsr : to_uint ((SHL_64 W64.one (truncateu8 (W32.of_int (spx_a + 1) - z{hr}))).`6 `>>` W8.one) = 2 ^ (spx_a - _l). (* 2^(a + 1 - z) / 2 *)
  - rewrite /(`>>`) W8.to_uint1 /=.                                     (* a shift by 1 ... *)
    rewrite W64.to_uint_shr 1:// hp2 (_ : spx_a + 1 - _l = (spx_a - _l) + 1) 1:/# exprS 1:/# /= mulKz //. (* ... halves *)
  have hM : 1 <= 2 ^ (spx_a - _l) <= 2 ^ 14.                            (* the modulus *)
  - split.                                                              (* both bounds *)
    - apply StdOrder.IntOrder.exprn_ege1 => /#.                         (* a power of 2 is >= 1 *)
    - move=> _.
      apply StdOrder.IntOrder.ler_weexpn2l => /#.                       (* a - l <= 14 *)
  have hum : to_uint (zeroextu64 i{hr} \umod ((SHL_64 W64.one (truncateu8 (W32.of_int (spx_a + 1) - z{hr}))).`6 `>>` W8.one)) = _j %% 2 ^ (spx_a - _l). (* i mod 2^(a - z) *)
  - rewrite W64.umodE /ulift2 hsr W2u32.to_uint_zeroextu64 hj W64.of_uintK modz_small //. (* as integers *)
    have h64 : 2 ^ 14 < W64.modulus.                                    (* 2^14 < 2^64 *)
    - done.
    have hm0 : 0 <= _j %% 2 ^ (spx_a - _l).                             (* the remainder is nonnegative *)
    - apply modz_ge0 => /#.
    have hm1 : _j %% 2 ^ (spx_a - _l) < 2 ^ (spx_a - _l).               (* and below the modulus *)
    - apply ltz_pmod => /#.
    rewrite StdOrder.IntOrder.ger0_norm 1:/#.                           (* a positive modulus *)
    split => // _.                                                      (* no wrap *)
    apply (StdOrder.IntOrder.ltr_le_trans (2 ^ (spx_a - _l))) => //.    (* below 2^(a - z) ... *)
    apply (StdOrder.IntOrder.ler_trans (2 ^ 14)).                       (* ... <= 2^14 ... *)
    - by case: hM.
    - by apply StdOrder.IntOrder.ltrW.                                  (* ... < 2^64 *)
  have h2 : 2 ^ (spx_a + 1 - _l) <= 2 ^ (spx_a + 1).                    (* z >= 0 *)
  - apply StdOrder.IntOrder.ler_weexpn2l => /#.
  have h4 : 2 ^ (spx_a + 1) <= 2 ^ 15.                                  (* a <= 14 *)
  - apply StdOrder.IntOrder.ler_weexpn2l => /#.
  have hsub : to_uint ((SHL_64 W64.one (truncateu8 (W32.of_int (spx_a + 1)))).`6 - (SHL_64 W64.one (truncateu8 (W32.of_int (spx_a + 1) - z{hr}))).`6) = 2 ^ (spx_a + 1) - 2 ^ (spx_a + 1 - _l). (* the difference *)
  - by rewrite W64.to_uintB 1:W64.uleE hp1 hp2.                         (* does not wrap *)
  rewrite W64.to_uintD_small hsub hum /lbl //.                          (* the sum ... *)
  have hm1 : _j %% 2 ^ (spx_a - _l) < 2 ^ (spx_a - _l).                 (* the remainder *)
  - apply ltz_pmod => /#.
  have hp0 : 0 < 2 ^ (spx_a + 1 - _l).                                  (* a positive power *)
  - by apply StdOrder.IntOrder.expr_gt0.
  have hc : 2 ^ 15 + 2 ^ 14 < W64.modulus.                              (* 2^15 + 2^14 < 2^64 *)
  - done.
  apply (StdOrder.IntOrder.ler_lt_trans (2 ^ 15 + 2 ^ 14)) => //.       (* ... is below 2^15 + 2^14 *)
  move: hM h4 hm1 hp0.                                                  (* the powers as atoms *)
  pose A := 2 ^ (spx_a + 1). pose B := 2 ^ (spx_a + 1 - _l). pose D := 2 ^ (spx_a - _l). (* the powers as atoms *)
  pose C := _j %% D.                                                    (* for smt *)
  pose P := 2 ^ 15.
  pose Q := 2 ^ 14.
  smt().                                                                (* linear arithmetic *)
qed.

(* (SHA2-128) Correctness: if __forest_label terminates, its result is the
   position of node (i, z) (partial correctness).

   Implementation: M.__forest_label (Jasmin).
   Specification:  none: the position of node (i, z) in the flat forest array. *)
lemma forest_label_correct (_i _z : int) :
  hoare [ M.__forest_label :
       to_uint i = _i
    /\ to_uint z = _z
    /\ _z <= spx_a
    ==>
       to_uint res = 2 ^ (spx_a + 1) - 2 ^ (spx_a + 1 - _z) + _i %% 2 ^ (spx_a - _z) ].
proof.
    conseq (forest_label_lbl _i _z).  (* the label, as lbl (its definition is our formula) *)
    move=> &hr [hi [hz hle]].         (* the arguments *)
    rewrite hi hz hle /= -hz.         (* only 0 <= z is left ... *)
    by case: (W32.to_uint_cmp z{hr}). (* ... as z is a word *)
qed.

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
   z and index i of the FORS forest, from its 2^z leaves F(skGen(..)). *)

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
      - exact ult_stop32.                      (* the node loop stops once its variant is <= 0 *)
      - move=> _. split.
        - exact hz.                            (* z is not written, so z <= a still holds *)
        - apply (ule_incr32 _ _ hle).          (* layer grows by one, so the variant shrinks ... *)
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
   of the specification (partial correctness).

   Implementation: M.__fors_node (Jasmin).
   Specification:  fors_node (FIPS205_FORS). *)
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
   path. *)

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
      - move=> _. exact (ult_incr32 _ _ h).   (* j grows by one, so the variant shrinks *)

    (* while: code before the height loop *)
    - wp. call fors_skgen_terminates. auto. (* FORS: fors_skgen always terminates *)
      move=> &hr [h <-] j0. split.
      - exact ult_stop32.                   (* the height loop stops once its variant is <= 0 *)
      - move=> _. exact (ult_incr _ _ h).   (* i grows by one, so the tree variant shrinks *)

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
   of the specification (partial correctness).

   Implementation: M.__fors_sign (Jasmin).
   Specification:  fors_sign (FIPS205_FORS). *)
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
   public key, T_k of the k roots computed from the signature. *)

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
        - exact lt_stop.           (* the root word loop stops once its variant is <= 0 *)
        - move=> _. exact lt_incr. (* l grows by one, so the root variant shrinks *)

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
              - exact lt_stop.             (* the copy loop stops once its variant is <= 0 *)
              - move=> _ w1. split.
                - exact lt_stop.           (* the swap loop stops once its variant is <= 0 *)
                - move=> _. exact lt_incr. (* l grows by one, so the child pair variant shrinks *)

        (* while: code before the child pair loop *)
        - auto. move=> &hr [h <-] l0. split.
          - exact lt_stop.                      (* the child pair loop stops once its variant is <= 0 *)
          - move=> _. exact (ult_incr32 _ _ h). (* j grows by one, so the height variant shrinks *)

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
            - exact lt_stop.           (* the leaf word loop stops once its variant is <= 0 *)
            - move=> _. exact lt_incr. (* l grows by one, so the leaf copy variant shrinks *)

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
              - exact lt_stop.           (* the read word loop stops once its variant is <= 0 *)
              - move=> _. exact lt_incr. (* l grows by one, so the read variant shrinks *)

          (* while: code before the read loop *)
          - auto. move=> &hr [h <-] l0. split.
            - exact lt_stop.                          (* the read loop stops once its variant is <= 0 *)
            - move=> _ l1. split.
              - exact lt_stop.                        (* the leaf copy loop stops once its variant is <= 0 *)
              - move=> _ j0. split.
                - exact ult_stop32.                   (* the height loop stops once its variant is <= 0 *)
                - move=> _ l2. split.
                  - exact lt_stop.                    (* the root loop stops once its variant is <= 0 *)
                  - move=> _. exact (ult_incr _ _ h). (* batch grows by one, so the batch variant shrinks *)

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
   one of the specification (partial correctness).

   Implementation: M.__fors_pkfromsig (Jasmin).
   Specification:  fors_pkFromSig (FIPS205_FORS). *)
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
   value of leaf idx, a PRF output. *)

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
   one of the specification (partial correctness).

   Implementation: M.__fors_skgen (Jasmin).
   Specification:  fors_skGen (FIPS205_FORS). *)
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

(* The flat tree stores the heights of one FORS tree one after the other,
   from the 2^a leaves up to the root: local node j at height l has label
   lbl j l, and its n bytes start at byte lbl j l * n. *)
op lbl (j l : int) : int = 2 ^ (spx_a + 1) - 2 ^ (spx_a + 1 - l) + j.

(* The label of a node (forest_label): 2^(a + 1) - 2^(a + 1 - z) + i mod 2^(a - z). *)
lemma forest_label_lbl (_j _l : int) :
  hoare [ M.__forest_label :
    to_uint i = _j /\ to_uint z = _l /\ 0 <= _l <= spx_a ==>
    to_uint res = lbl (_j %% 2 ^ (spx_a - _l)) _l ].
proof.
  proc.                                                                 (* replace the procedure by its body *)
  have hA := spx_a_bounds.                                              (* 6 <= a <= 14 *)
  auto => &hr [#] hj hl hl0 hl1 /=.                                     (* the straight-line code *)
  have he1 : to_uint (W32.of_int (spx_a + 1)) = spx_a + 1.              (* a + 1 as a word *)
  - rewrite W32.of_uintK modz_small /#.
  have he2 : to_uint (W32.of_int (spx_a + 1) - z{hr}) = spx_a + 1 - _l. (* a + 1 - z does not wrap *)
  - rewrite W32.to_uintB 1:W32.uleE /#.
  have hp1 := XmssT.shl1 (W32.of_int (spx_a + 1)) _.                    (* 2^(a + 1) (XmssT.shl1) *)
  - by rewrite he1 /#.
  have hp2 := XmssT.shl1 (W32.of_int (spx_a + 1) - z{hr}) _.            (* 2^(a + 1 - z) (XmssT.shl1) *)
  - by rewrite he2 /#.
  rewrite he1 in hp1.                                                   (* the exponents *)
  rewrite he2 in hp2.
  have hsr : to_uint ((SHL_64 W64.one (truncateu8 (W32.of_int (spx_a + 1) - z{hr}))).`6 `>>` W8.one) = 2 ^ (spx_a - _l). (* 2^(a + 1 - z) / 2 *)
  - rewrite /(`>>`) W8.to_uint1 /=.                                     (* a shift by 1 ... *)
    rewrite W64.to_uint_shr 1:// hp2 (_ : spx_a + 1 - _l = (spx_a - _l) + 1) 1:/# exprS 1:/# /= mulKz //. (* ... halves *)
  have hM : 1 <= 2 ^ (spx_a - _l) <= 2 ^ 14.                            (* the modulus *)
  - split.                                                              (* both bounds *)
    - apply StdOrder.IntOrder.exprn_ege1 => /#.                         (* a power of 2 is >= 1 *)
    - move=> _.
      apply StdOrder.IntOrder.ler_weexpn2l => /#.                       (* a - l <= 14 *)
  have hum : to_uint (zeroextu64 i{hr} \umod ((SHL_64 W64.one (truncateu8 (W32.of_int (spx_a + 1) - z{hr}))).`6 `>>` W8.one)) = _j %% 2 ^ (spx_a - _l). (* i mod 2^(a - z) *)
  - rewrite W64.umodE /ulift2 hsr W2u32.to_uint_zeroextu64 hj W64.of_uintK modz_small //. (* as integers *)
    have h64 : 2 ^ 14 < W64.modulus.                                    (* 2^14 < 2^64 *)
    - done.
    have hm0 : 0 <= _j %% 2 ^ (spx_a - _l).                             (* the remainder is nonnegative *)
    - apply modz_ge0 => /#.
    have hm1 : _j %% 2 ^ (spx_a - _l) < 2 ^ (spx_a - _l).               (* and below the modulus *)
    - apply ltz_pmod => /#.
    rewrite StdOrder.IntOrder.ger0_norm 1:/#.                           (* a positive modulus *)
    split => // _.                                                      (* no wrap *)
    apply (StdOrder.IntOrder.ltr_le_trans (2 ^ (spx_a - _l))) => //.    (* below 2^(a - z) ... *)
    apply (StdOrder.IntOrder.ler_trans (2 ^ 14)).                       (* ... <= 2^14 ... *)
    - by case: hM.
    - by apply StdOrder.IntOrder.ltrW.                                  (* ... < 2^64 *)
  have h2 : 2 ^ (spx_a + 1 - _l) <= 2 ^ (spx_a + 1).                    (* z >= 0 *)
  - apply StdOrder.IntOrder.ler_weexpn2l => /#.
  have h4 : 2 ^ (spx_a + 1) <= 2 ^ 15.                                  (* a <= 14 *)
  - apply StdOrder.IntOrder.ler_weexpn2l => /#.
  have hsub : to_uint ((SHL_64 W64.one (truncateu8 (W32.of_int (spx_a + 1)))).`6 - (SHL_64 W64.one (truncateu8 (W32.of_int (spx_a + 1) - z{hr}))).`6) = 2 ^ (spx_a + 1) - 2 ^ (spx_a + 1 - _l). (* the difference *)
  - by rewrite W64.to_uintB 1:W64.uleE hp1 hp2.                         (* does not wrap *)
  rewrite W64.to_uintD_small hsub hum /lbl //.                          (* the sum ... *)
  have hm1 : _j %% 2 ^ (spx_a - _l) < 2 ^ (spx_a - _l).                 (* the remainder *)
  - apply ltz_pmod => /#.
  have hp0 : 0 < 2 ^ (spx_a + 1 - _l).                                  (* a positive power *)
  - by apply StdOrder.IntOrder.expr_gt0.
  have hc : 2 ^ 15 + 2 ^ 14 < W64.modulus.                              (* 2^15 + 2^14 < 2^64 *)
  - done.
  apply (StdOrder.IntOrder.ler_lt_trans (2 ^ 15 + 2 ^ 14)) => //.       (* ... is below 2^15 + 2^14 *)
  move: hM h4 hm1 hp0.                                                  (* the powers as atoms *)
  pose A := 2 ^ (spx_a + 1). pose B := 2 ^ (spx_a + 1 - _l). pose D := 2 ^ (spx_a - _l). (* the powers as atoms *)
  pose C := _j %% D.                                                    (* for smt *)
  pose P := 2 ^ 15.
  pose Q := 2 ^ 14.
  smt().                                                                (* linear arithmetic *)
qed.

(* (SHA2-192/256) Correctness: if __forest_label terminates, its result is the
   position of node (i, z) (partial correctness).

   Implementation: M.__forest_label (Jasmin).
   Specification:  none: the position of node (i, z) in the flat forest array. *)
lemma forest_label_correct (_i _z : int) :
  hoare [ M.__forest_label :
       to_uint i = _i
    /\ to_uint z = _z
    /\ _z <= spx_a
    ==>
       to_uint res = 2 ^ (spx_a + 1) - 2 ^ (spx_a + 1 - _z) + _i %% 2 ^ (spx_a - _z) ].
proof.
    conseq (forest_label_lbl _i _z).  (* the label, as lbl (its definition is our formula) *)
    move=> &hr [hi [hz hle]].         (* the arguments *)
    rewrite hi hz hle /= -hz.         (* only 0 <= z is left ... *)
    by case: (W32.to_uint_cmp z{hr}). (* ... as z is a word *)
qed.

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
   z and index i of the FORS forest, from its 2^z leaves F(skGen(..)). *)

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
      - exact ult_stop32.                      (* the node loop stops once its variant is <= 0 *)
      - move=> _. split.
        - exact hz.                            (* z is not written, so z <= a still holds *)
        - apply (ule_incr32 _ _ hle).          (* layer grows by one, so the variant shrinks ... *)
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
   one of the specification (partial correctness).

   Implementation: M.__fors_node (Jasmin).
   Specification:  fors_node (FIPS205_FORS). *)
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
   path. *)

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
      - move=> _. exact (ult_incr32 _ _ h).   (* j grows by one, so the variant shrinks *)

    (* while: code before the height loop *)
    - wp. call fors_skgen_terminates. auto. (* FORS: fors_skgen always terminates *)
      move=> &hr [h <-] j0. split.
      - exact ult_stop32.                   (* the height loop stops once its variant is <= 0 *)
      - move=> _. exact (ult_incr _ _ h).   (* i grows by one, so the tree variant shrinks *)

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
   one of the specification (partial correctness).

   Implementation: M.__fors_sign (Jasmin).
   Specification:  fors_sign (FIPS205_FORS). *)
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
   public key, T_k of the k roots computed from the signature. *)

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
        - exact lt_stop.           (* the root word loop stops once its variant is <= 0 *)
        - move=> _. exact lt_incr. (* l grows by one, so the root variant shrinks *)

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
              - exact lt_stop.             (* the copy loop stops once its variant is <= 0 *)
              - move=> _ w1. split.
                - exact lt_stop.           (* the swap loop stops once its variant is <= 0 *)
                - move=> _. exact lt_incr. (* l grows by one, so the child pair variant shrinks *)

        (* while: code before the child pair loop *)
        - auto. move=> &hr [h <-] l0. split.
          - exact lt_stop.                      (* the child pair loop stops once its variant is <= 0 *)
          - move=> _. exact (ult_incr32 _ _ h). (* j grows by one, so the height variant shrinks *)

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
            - exact lt_stop.           (* the leaf word loop stops once its variant is <= 0 *)
            - move=> _. exact lt_incr. (* l grows by one, so the leaf copy variant shrinks *)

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
              - exact lt_stop.           (* the read word loop stops once its variant is <= 0 *)
              - move=> _. exact lt_incr. (* l grows by one, so the read variant shrinks *)

          (* while: code before the read loop *)
          - auto. move=> &hr [h <-] l0. split.
            - exact lt_stop.                          (* the read loop stops once its variant is <= 0 *)
            - move=> _ l1. split.
              - exact lt_stop.                        (* the leaf copy loop stops once its variant is <= 0 *)
              - move=> _ j0. split.
                - exact ult_stop32.                   (* the height loop stops once its variant is <= 0 *)
                - move=> _ l2. split.
                  - exact lt_stop.                    (* the root loop stops once its variant is <= 0 *)
                  - move=> _. exact (ult_incr _ _ h). (* batch grows by one, so the batch variant shrinks *)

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
   the one of the specification (partial correctness).

   Implementation: M.__fors_pkfromsig (Jasmin).
   Specification:  fors_pkFromSig (FIPS205_FORS). *)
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
