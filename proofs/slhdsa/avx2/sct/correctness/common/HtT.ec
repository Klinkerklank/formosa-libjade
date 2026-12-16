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
require import FIPS205_Address_Props SlhdsaRepr SlhdsaSupport AdrsProps.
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
  have hd := spx_d_bounds.                           (* d is 7 .. 22 *)
  rewrite W32.ultE W32.of_uintK modz_small // => /#. (* d fits in 32 bits *)
qed.

(* The tree index as an integer: three words, most significant first. *)
lemma tree_ofE (t : W32.t Array3.t) :
  tree_of t = to_uint t.[0] * 2 ^ 64 + to_uint t.[1] * 2 ^ 32 + to_uint t.[2].
proof.
  rewrite /tree_of /to_list /mkseq -iotaredE /=. (* the fold over three words *)
  by ring.
qed.

(* One step of the 96-bit shift: the low part of x shifted right by k, with
   the k low bits of y above it. *)
lemma shr_or (x y : W32.t) (k : int) : 0 < k < 32 =>
  to_uint ((x `>>` W8.of_int k) `|` (y `<<` W8.of_int (32 - k)))
  = to_uint x %/ 2 ^ k + to_uint y %% 2 ^ k * 2 ^ (32 - k).
proof.
  move=> hk.                                                            (* a shift between 1 and 31 *)
  rewrite /(`>>`) /(`<<`) !W8.of_uintK (modz_small k) 1:/# (modz_small (32 - k)) 1:/#. (* the shift amounts *)
  rewrite W32.to_uint_orw_disjoint.                                     (* the two parts have no common bit ... *)
  - apply W32.wordP => i hi.                                            (* ... bit i *)
    rewrite W32.andwE W32.shrwE W32.shlwE W32.zerowE /=.                (* of both parts *)
    case: (i < 32 - k) => hik.                                          (* below 32 - k or not *)
    - by rewrite (W32.get_out y) 1:/#.                                  (* y << (32 - k) has no bit there *)
    by rewrite (W32.get_out x) 1:/#.                                    (* x >> k has no bit there *)
  rewrite W32.to_uint_shr 1:/# W32.to_uint_shl 1:/#.                    (* ... so or is + *)
  rewrite mulz_modl 1:StdOrder.IntOrder.expr_gt0 // -exprD_nneg 1,2:/#. (* y 2^(32-k) mod 2^32 *)
  by rewrite (_ : k + (32 - k) = 32) 1:/#.                              (* = (y mod 2^k) 2^(32-k) *)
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
proof.
  proc.                                                             (* replace the procedure by its body *)
  auto => &hr <- /=.                                                (* the final words *)
  have hH := Xmss.spx_hp_bounds.                                    (* h' is 3 .. 9 *)
  rewrite !tree_ofE !Array3.get_setE //=.                           (* the tree index as words *)
  rewrite !shr_or 1,2:/#.                                           (* the two shifted words *)
  rewrite /(`>>`) W8.of_uintK (modz_small spx_hp) 1:/# W32.to_uint_shr 1:/#. (* the top word *)
  rewrite /(`<<`) /= ifT 1:/# W32.to_uint_and_mod 1:/#.             (* the leaf: the low h' bits *)
  move: (to_uint idx_tree{hr}.[0]) (to_uint idx_tree{hr}.[1]) (to_uint idx_tree{hr}.[2]) => t0 t1 t2. (* the word values *)
  have h32 : 4294967296 = 2 ^ (32 - spx_hp) * 2 ^ spx_hp.           (* 2^32 *)
  - by rewrite -exprD_nneg 1,2:/# (_ : 32 - spx_hp + spx_hp = 32) 1:/#.
  have h64 : 18446744073709551616 = 2 ^ (64 - spx_hp) * 2 ^ spx_hp. (* 2^64 *)
  - by rewrite -exprD_nneg 1,2:/# (_ : 64 - spx_hp + spx_hp = 64) 1:/#.
  have h6432 : 2 ^ (64 - spx_hp) = 2 ^ (32 - spx_hp) * 4294967296.  (* 2^(64-h') *)
  - by rewrite (_ : 64 - spx_hp = (32 - spx_hp) + 32) 1:/# exprD_nneg 1,2:/#.
  have hK : 0 < 2 ^ spx_hp.                                         (* 2^h' > 0 *)
  - by apply StdOrder.IntOrder.expr_gt0.
  have -> : t0 * 18446744073709551616 + t1 * 4294967296 + t2 = t2 + (t0 * 2 ^ (64 - spx_hp) + t1 * 2 ^ (32 - spx_hp)) * 2 ^ spx_hp. (* T = t2 + Q 2^h' *)
  - rewrite h64 h32.                                                (* by the powers *)
    by ring.
  rewrite modzMDr divzMDr 1:/#.                                     (* T mod 2^h' = t2 mod 2^h'; T div 2^h' = t2 div 2^h' + Q *)
  split.                                                            (* the leaf *)
  - done.
  rewrite h6432.                                                    (* the tree index: in powers of 2^h' *)
  have e0 := divz_eq t0 (2 ^ spx_hp).                               (* t0 = q0 2^h' + r0 *)
  have e1 := divz_eq t1 (2 ^ spx_hp).                               (* t1 = q1 2^h' + r1 *)
  rewrite {3}e0 {3}e1 h64 h6432 h32.                                (* on the right *)
  ring.                                                             (* both sides agree *)
qed.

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

(* XMSS signing and pkFromSig read only the layer and tree addresses (the
   first 16 bytes of ADRS). *)
lemma xmss_sign_top (m sk ps : bytes) (i : int) (a b : adrs) : slice a 0 16 = slice b 0 16 =>
  xmss_sign R.p m sk i ps a = xmss_sign R.p m sk i ps b.
proof.
  move=> h.                                    (* the same first 16 bytes *)
  rewrite /xmss_sign (Xmss.clear_top a b) //=. (* the WOTS+ signature *)
  congr.                                       (* the authentication path *)
  congr.
  apply eq_in_map => j /mem_range hj /=.       (* node by node *)
  by apply Xmss.xmss_node_top => /#.           (* (XmssT) *)
qed.

lemma xmss_pkFromSig_top (i : int) (s m ps : bytes) (a b : adrs) : slice a 0 16 = slice b 0 16 =>
  xmss_pkFromSig R.p i s m ps a = xmss_pkFromSig R.p i s m ps b.
proof.
  move=> h. (* the same cleared addresses *)
  by rewrite /xmss_pkFromSig (Xmss.clear_top a b).
qed.

(* Setting the layer and then the tree address keeps 32 bytes ... *)
lemma size_layer_tree (a : adrs) (j t : int) : size a = 32 => size (setTreeAddress (setLayerAddress a j) t) = 32.
proof.
  move=> ha. (* 4 + 12 + 16 *)
  rewrite /setTreeAddress /setLayerAddress /slice !size_cat !size_take // !size_drop // ?size_cat ?size_toByte // ?size_take ?size_drop ?ha // /#.
qed.

(* ... and fixes the first 16 bytes, whatever ADRS was. *)
lemma top_layer_tree (a : adrs) (j t : int) : size a = 32 =>
  slice (setTreeAddress (setLayerAddress a j) t) 0 16 = toByte j 4 ++ toByte t 12.
proof.
  move=> ha.                                            (* 32 bytes *)
  have hl : size (slice (setLayerAddress a j) 0 4) = 4. (* the layer address *)
  - rewrite /slice /setLayerAddress size_take // size_drop // size_cat size_toByte // /slice size_take // size_drop // ha /#.
  rewrite /setTreeAddress /slice drop0 /= -catA take_cat hl /= take_cat size_toByte //= take0 cats0. (* layer ++ tree *)
  by rewrite drop0 /setLayerAddress take_cat size_toByte //= take0 cats0. (* the layer bytes *)
qed.

(* The hypertree signature has d XMSS signatures, and fits in 64 bits. *)
lemma ht_sig_bounds : xmss_sig <= ht_sig <= 22 * 2432.
proof.
  have hd := spx_d_bounds.                (* the parameters *)
  have hw := Xmss.wots_sig_bounds.
  have hH := Xmss.spx_hp_bounds.
  have hn := Xmss.Hash.spx_n_bounds.
  have hx : xmss_sig <= 2432.             (* len n + h' n *)
  - rewrite /xmss_sig => /#.
  rewrite /ht_sig.                        (* d >= 1 *)
  split => [|_].
  - by smt().
  apply StdOrder.IntOrder.ler_pmul => /#. (* d <= 22 *)
qed.

(* Writing one XMSS signature at offset o extends the written prefix. *)
lemma take_write (s : W8.t Array_ht_sig.t) (x : W8.t Array_xmss_sig.t) (o : int) :
  0 <= o => o + xmss_sig <= ht_sig =>
  take (o + xmss_sig) (to_list (Array_ht_sig.init (fun i => if o <= i < o + xmss_sig then x.[i - o] else s.[i])))
  = take o (to_list s) ++ to_list x.
proof.
  move=> ho hs.                                                         (* the bounds *)
  have hx := ge0_xmss_sig.
  apply (eq_from_nth witness).                                          (* byte by byte *)
  - by rewrite size_take 1:/# size_cat size_take // !size_to_list /#.   (* o + xmss_sig bytes *)
  rewrite size_take 1:/# size_to_list => i hi.                          (* byte i *)
  rewrite nth_take 1,2:/# nth_cat size_take // size_to_list.            (* of the prefix or of x *)
  rewrite (_: (if o < max 0 ht_sig then o else max 0 ht_sig) = o) 1:/#. (* o is in range *)
  rewrite Array_ht_sig.get_to_list Array_ht_sig.initE /=.               (* the written array *)
  case: (i < o) => hio.                                                 (* before or after o *)
  - by rewrite nth_take // Array_ht_sig.get_to_list ifT 1:/# ifF 1:/#.  (* the old byte *)
  by rewrite ifT 1:/# ifT 1:/#.                                         (* the new byte *)
qed.

(* ht_sign as a loop: the state (SIG_HT, root, idx_tree, ADRS) before layer k. *)
op hts_step (sk ps : bytes) (st : bytes * bytes * int * adrs) (j : int) : bytes * bytes * int * adrs =
  let t = st.`3 %/ 2 ^ R.p.`hp in
  let a = setTreeAddress (setLayerAddress st.`4 j) t in
  let s = xmss_sign R.p st.`2 sk (st.`3 %% 2 ^ R.p.`hp) ps a in
  (st.`1 ++ s,
   (if j < R.p.`d - 1 then xmss_pkFromSig R.p (st.`3 %% 2 ^ R.p.`hp) s st.`2 ps a else st.`2),
   t, a).

op hts_st (msg sk ps : bytes) (t l k : int) : bytes * bytes * int * adrs =
  let a = setTreeAddress (toByte 0 32) t in
  let s = xmss_sign R.p msg sk l ps a in
  foldl (hts_step sk ps) (s, xmss_pkFromSig R.p l s msg ps a, t, a) (range 1 k).

lemma ht_signE (msg sk ps : bytes) (t l : int) : ht_sign R.p msg sk ps t l = (hts_st msg sk ps t l spx_d).`1.
proof.
  rewrite /ht_sign /hts_st /spx_d /=. (* the same fold *)
  congr.                              (* the same step *)
  congr.
  apply fun_ext => st.                (* on every state and layer *)
  apply fun_ext => j.
  by case: st.                        (* a 4-tuple *)
qed.

lemma hts_stS (msg sk ps : bytes) (t l k : int) : 1 <= k =>
  hts_st msg sk ps t l (k + 1) = hts_step sk ps (hts_st msg sk ps t l k) k.
proof.
  move=> hk. (* one layer more *)
  by rewrite /hts_st /= rangeSr // foldl_rcons.
qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 12: ht_sign(M, SK.seed, PK.seed, idx_tree, idx_leaf): the d
   XMSS signatures, from the bottom layer (signing M, the FORS public key)
   to the top one (each signing the root of the tree below).

   formosa-xmss: none: formosa-xmss proves single-tree XMSS only (XMSS^MT is
   specified in specs/concrete/xmss_mt, not proved). SignProof.sign_correct
   shows how a tree signature is placed in the output. *)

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
proof.
  proc.                                                               (* the body of ht_sign *)
  inline M.ht_sign.
  wp.
  while (1 <= to_uint j <= spx_d
      /\ to_uint offset = to_uint j * xmss_sig
      /\ take (to_uint offset) (to_list sig_ht0) = (hts_st _msg _sk_seed _pk_seed _idx_tree _idx_leaf (to_uint j)).`1
      /\ to_list root = (hts_st _msg _sk_seed _pk_seed _idx_tree _idx_leaf (to_uint j)).`2
      /\ tree_of idx_tree = (hts_st _msg _sk_seed _pk_seed _idx_tree _idx_leaf (to_uint j)).`3
      /\ size (hts_st _msg _sk_seed _pk_seed _idx_tree _idx_leaf (to_uint j)).`4 = 32
      /\ to_list skseed0 = _sk_seed /\ to_list pkseed0 = _pk_seed).   (* layers 1 .. d-1: the spec state before layer j *)
  - seq 8 : (1 <= to_uint j < spx_d
        /\ to_uint offset = to_uint j * xmss_sig
        /\ take (to_uint offset + xmss_sig) (to_list sig_ht0) = (hts_st _msg _sk_seed _pk_seed _idx_tree _idx_leaf (to_uint j + 1)).`1
        /\ to_list root_prev = (hts_st _msg _sk_seed _pk_seed _idx_tree _idx_leaf (to_uint j)).`2
        /\ to_list root = (hts_st _msg _sk_seed _pk_seed _idx_tree _idx_leaf (to_uint j)).`2
        /\ to_list sig_xmss = xmss_sign R.p (hts_st _msg _sk_seed _pk_seed _idx_tree _idx_leaf (to_uint j)).`2 _sk_seed (to_uint idx_leaf) _pk_seed (hts_st _msg _sk_seed _pk_seed _idx_tree _idx_leaf (to_uint j + 1)).`4
        /\ to_uint idx_leaf = (hts_st _msg _sk_seed _pk_seed _idx_tree _idx_leaf (to_uint j)).`3 %% 2 ^ R.p.`hp
        /\ tree_of idx_tree = (hts_st _msg _sk_seed _pk_seed _idx_tree _idx_leaf (to_uint j + 1)).`3
        /\ slice (adrs_of adrs) 0 16 = slice (hts_st _msg _sk_seed _pk_seed _idx_tree _idx_leaf (to_uint j + 1)).`4 0 16
        /\ size (hts_st _msg _sk_seed _pk_seed _idx_tree _idx_leaf (to_uint j + 1)).`4 = 32
        /\ to_list skseed0 = _sk_seed /\ to_list pkseed0 = _pk_seed). (* up to the if: layer j's signature is written *)
    - wp.                                                             (* the signature is written *)
      ecall (Xmss.xmss_sign_top_correct (to_list root_prev) (to_list skseed0) (to_list pkseed0) (to_uint idx_leaf) (adrs_of adrs)). (* line 11: the XMSS signature (XmssT) *)
      wp.                                                             (* the signature slice *)
      ecall (Xmss.Wots.copy_nbytes_eq root).                          (* root_prev *)
      ecall (Adrs.adrs_set_tree_addr_correct (adrs_of adrs) (tree_of idx_tree)). (* line 10: the tree address *)
      ecall (Adrs.adrs_set_layer_addr_correct (adrs_of adrs) (to_uint j)). (* line 9: the layer address *)
      ecall (ht_update_idx_correct (tree_of idx_tree)).               (* lines 7-8: the next indices *)
      skip => &hr [[hj [ho [hs [hr [ht [ha [hsk hps]]]]]]] hlt] /=.   (* the invariant *)
      move=> [l t] /= [hl ht'] a1 ha1 a2 ha2 rp -> {rp}.              (* the results *)
      have hH := Xmss.spx_hp_bounds.                                  (* 2^h' > 0 *)
      have hK : 0 < 2 ^ spx_hp.
      - by apply StdOrder.IntOrder.expr_gt0.
      split.                                                          (* the leaf is below 2^h' *)
      - rewrite hl Xmss.p_hp => /#.
      move=> _ [sx a3] /= [hsx ha3].                                  (* the signature *)
      move: hlt.                                                      (* j < d *)
      rewrite ult_d => hlt.
      rewrite hts_stS 1:/# /hts_step /=.                              (* the spec state after layer j *)
      pose S := hts_st _msg _sk_seed _pk_seed _idx_tree _idx_leaf (to_uint j{hr}). (* before layer j *)
      have hl' : to_uint l = S.`3 %% 2 ^ R.p.`hp.                     (* line 7 *)
      - by rewrite hl ht Xmss.p_hp.
      have ht2 : tree_of t = S.`3 %/ 2 ^ R.p.`hp.                     (* line 8 *)
      - by rewrite ht' ht Xmss.p_hp.
      have hA : adrs_of a2 = setTreeAddress (setLayerAddress (adrs_of adrs{hr}) (to_uint j{hr})) (S.`3 %/ 2 ^ R.p.`hp). (* lines 9-10 on the code ADRS *)
      - by rewrite ha2 ha1 ht2.
      have htop : slice (adrs_of a2) 0 16 = slice (setTreeAddress (setLayerAddress S.`4 (to_uint j{hr})) (S.`3 %/ 2 ^ R.p.`hp)) 0 16. (* same first 16 bytes as the spec ADRS *)
      - by rewrite hA !top_layer_tree // AdrsProps.size_adrs_of.
      have hsig : to_list sx = xmss_sign R.p S.`2 _sk_seed (to_uint l) _pk_seed (setTreeAddress (setLayerAddress S.`4 (to_uint j{hr})) (S.`3 %/ 2 ^ R.p.`hp)). (* so the same signature *)
      - by rewrite hsx hr hsk hps (xmss_sign_top _ _ _ _ _ _ htop).
      have hb : (to_uint j{hr} + 1) * xmss_sig <= ht_sig.             (* layer j fits *)
      - rewrite /ht_sig.
        apply StdOrder.IntOrder.ler_wpmul2r.
        - by smt(ge0_xmss_sig).
        by smt(ge0_xmss_sig).
      split.                                                          (* 1 <= j < d *)
      - by smt().
      split.                                                          (* the offset *)
      - done.
      split.                                                          (* the written prefix *)
      - have hx := ge0_xmss_sig.                                      (* xmss_sig >= 0 *)
        rewrite take_write.                                           (* one signature more *)
        - rewrite ho.                                                 (* the offset is >= 0 *)
          apply StdOrder.IntOrder.mulr_ge0 => /#.
        - move: hb.                                                   (* and in range *)
          by rewrite ho mulzDl /=.
        by rewrite hs hsig hl'.                                       (* SIG_HT ++ sig_tmp *)
      by rewrite hr hsig hl' ht2 ha3 htop size_layer_tree.            (* the rest of the state *)
    wp.                                                               (* line 13: below the top layer? *)
    if.
    - wp.                                                             (* line 14: the root (XmssT) *)
      ecall (Xmss.xmss_pkFromSig_correct (to_uint idx_leaf) (to_list sig_xmss) (to_list root_prev) (to_list pkseed0) (adrs_of adrs)).
      skip => &hr [[hj [ho [hs [hrp [hr [hsx [hl [ht [ha [hsz [hsk hps]]]]]]]]]]] hif] /=. (* the state after the signature *)
      have hd := spx_d_bounds.                                        (* the bounds *)
      have hx := ge0_xmss_sig.
      have hb := ht_sig_bounds.
      have hj1 : to_uint (j{hr} + W32.one) = to_uint j{hr} + 1.       (* j + 1 does not wrap *)
      - rewrite W32.to_uintD_small /= /#.
      have hjx : (to_uint j{hr} + 1) * xmss_sig <= ht_sig.            (* layer j fits *)
      - rewrite /ht_sig.
        apply StdOrder.IntOrder.ler_wpmul2r => /#.
      have ho1 : to_uint (offset{hr} + W64.of_int xmss_sig) = to_uint offset{hr} + xmss_sig. (* nor does the offset *)
      - rewrite W64.to_uintD_small W64.of_uintK modz_small //.        (* below 2^64 *)
        - by smt(pow2_64).
        - by smt(pow2_64).
        by smt(pow2_64).
      move: hif.                                                      (* j < d - 1 *)
      rewrite W32.ultE W32.of_uintK modz_small 1:/# => hif.
      split.                                                          (* the leaf is below 2^h' *)
      - rewrite hl.
        by smt(StdOrder.IntOrder.expr_gt0).
      move=> _ [r a] /= hr'.                                          (* the root *)
      rewrite hj1 ho1 hs.                                             (* the next state *)
      split.                                                          (* 1 <= j + 1 <= d *)
      - by smt().
      split.                                                          (* the offset *)
      - rewrite ho.
        by ring.
      move: hsx hl ht hsz.                                            (* the spec step *)
      rewrite hts_stS 1:/# /hts_step /= => hsx hl ht hsz.
      rewrite ht hsz /= hsk hps /=.                                   (* the tree index and ADRS *)
      move: ha.                                                       (* the code ADRS *)
      rewrite hts_stS 1:/# /hts_step /= => ha.
      rewrite ifT.                                                    (* the spec recomputes root *)
      - move: hif.
        by rewrite /spx_d.
      rewrite hr' hsx hrp hps hl.                                     (* with the same first 16 bytes *)
      by apply xmss_pkFromSig_top.
    skip => &hr [[hj [ho [hs [hrp [hr [hsx [hl [ht [ha [hsz [hsk hps]]]]]]]]]]] hif] /=. (* the top layer: root is kept *)
    have hd := spx_d_bounds.                                          (* the bounds *)
    have hx := ge0_xmss_sig.
    have hb := ht_sig_bounds.
    have hj1 : to_uint (j{hr} + W32.one) = to_uint j{hr} + 1.         (* j + 1 does not wrap *)
    - rewrite W32.to_uintD_small /= /#.
    have hjx : (to_uint j{hr} + 1) * xmss_sig <= ht_sig.              (* layer j fits *)
    - rewrite /ht_sig.
      apply StdOrder.IntOrder.ler_wpmul2r => /#.
    have ho1 : to_uint (offset{hr} + W64.of_int xmss_sig) = to_uint offset{hr} + xmss_sig. (* nor does the offset *)
    - rewrite W64.to_uintD_small W64.of_uintK modz_small //.          (* below 2^64 *)
      - by smt(pow2_64).
      - by smt(pow2_64).
      by smt(pow2_64).
    move: hif.                                                        (* j >= d - 1 *)
    rewrite W32.ultE W32.of_uintK modz_small 1:/# => hif.
    rewrite hj1 ho1 hs.                                               (* the next state *)
    split.                                                            (* 1 <= j + 1 <= d *)
    - by smt().
    split.                                                            (* the offset *)
    - rewrite ho.
      by ring.
    move: ht hsz.                                                     (* the spec step *)
    rewrite hts_stS 1:/# /hts_step /= => ht hsz.
    rewrite ht hsz /= hsk hps /=.                                     (* the tree index and ADRS *)
    rewrite ifF.                                                      (* the spec keeps root *)
    - move: hif.
      rewrite /spx_d => /#.
    by rewrite hr.
  wp.                                                                 (* layer 0 *)
  ecall (Xmss.xmss_pkFromSig_correct (to_uint idx_leaf) (to_list sig_xmss) (to_list pk_fors0) (to_list pkseed0) (adrs_of adrs)). (* line 5: its root (XmssT) *)
  wp.                                                                 (* the signature is written *)
  ecall (Xmss.xmss_sign_top_correct (to_list pk_fors0) (to_list skseed0) (to_list pkseed0) (to_uint idx_leaf) (adrs_of adrs)). (* line 3: its signature (XmssT) *)
  wp.                                                                 (* the signature slice *)
  ecall (Adrs.adrs_set_tree_addr_correct (adrs_of adrs) (tree_of idx_tree)). (* line 2: the tree address *)
  ecall (Adrs.adrs_init_correct).                                     (* line 1: ADRS = 0 *)
  while (0 <= i <= 3 /\ forall k, 0 <= k < i => idx_tree.[k] = tree0.[k]). (* the copy of the tree index *)
  - auto => &hr [[hi hk] hlt] /=.                                     (* word i *)
    by smt(Array3.get_setE).
  wp.                                                                 (* the arguments *)
  skip => &hr [hm [hsk [hps [ht [hl [_ hlr]]]]]] /=.
  split.                                                              (* the copy starts *)
  - by smt().
  move=> i0 it hi0 [hge hk] a0 ha0 a1 ha1.                            (* after the copy *)
  have heq : it = tree{hr}.                                           (* the tree index is copied *)
  - apply Array3.ext_eq => k hk'.
    apply hk => /#.
  move: hm hsk hps ht hl ha1.                                         (* in terms of the arguments *)
  rewrite /= heq => hm hsk hps ht hl ha1.
  have hA : adrs_of a1 = setTreeAddress (toByte 0 32) _idx_tree.      (* lines 1-2 *)
  - by rewrite ha1 ha0 ht.
  split.                                                              (* the leaf is below 2^h' *)
  - by rewrite hl.
  move=> _ [s a2] /= [hs ha2].                                        (* the signature *)
  split.                                                              (* the leaf again *)
  - by rewrite hl.
  move=> _ [r a3] /= hr.                                              (* the root *)
  have hd := spx_d_bounds.                                            (* the bounds *)
  have hx := ge0_xmss_sig.
  have hb := ht_sig_bounds.
  split.                                                              (* the invariant holds at j = 1 *)
  - rewrite /hts_st range_geq //= W64.of_uintK modz_small.            (* the state before the fold *)
    - by smt(pow2_64).
    have := take_write sig_ht{hr} s 0 _ _.                            (* the first signature *)
    - by smt().
    - by smt().
    rewrite /= take0 /= => ->.                                        (* is written at 0 *)
    rewrite hr hs hm hsk hps hl hA /=.                                (* in terms of the arguments *)
    split.                                                            (* d >= 1 *)
    - by smt().
    split.                                                            (* the root, with the same first 16 bytes *)
    - apply xmss_pkFromSig_top.
      by rewrite ha2 hA.
    split.                                                            (* the tree index *)
    - done.
    by rewrite /setTreeAddress /slice !size_cat !size_take // !size_drop // !size_toByte. (* ADRS has 32 bytes *)
  move=> it' j0 o0 r0 sh.                                             (* after the loop *)
  rewrite ult_d => hj0 [hj [ho [hsh _]]].
  have hjd : to_uint j0 = spx_d.                                      (* j = d *)
  - by smt().
  rewrite ht_signE -hjd -hsh ho hjd take_oversize // Array_ht_sig.size_to_list /ht_sig /#. (* all d signatures *)
qed.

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

(* The comparison of two n-byte arrays, as a contract on arrays (MiscT
   states it on their lists). *)
lemma memcmp_eq (_a _b : W8.t Array_spx_n.t) :
  hoare [ M.__memcmp : a = _a /\ b = _b ==> (res = W8.zero) = (_a = _b) ].
proof.
  conseq (Misc.memcmp_correct (to_list _a) (to_list _b)). (* MISC: the comparison, on lists *)
  - by move=> &hr [-> ->].                                (* the arguments' lists *)
  move=> &hr _ r hr.                                      (* the result r *)
  rewrite eq_iff hr.                                      (* equal lists ... *)
  split => [/Array_spx_n.to_list_inj // | -> //].         (* ... are equal arrays *)
qed.

(* The spec's XMSS signature length is the code's. *)
lemma xmss_sig_lengthE : xmss_sig_length R.p = xmss_sig.
proof.
  rewrite /xmss_sig_length /xmss_sig Xmss.Wots.wots_sigE Xmss.Wots.p_len Xmss.Wots.p_n Xmss.p_hp. (* (h' + len) n *)
  by ring.
qed.

(* Reading one XMSS signature at offset o is a slice of SIG_HT. *)
lemma slice_read (s : W8.t Array_ht_sig.t) (o : int) : 0 <= o => o + xmss_sig <= ht_sig =>
  to_list (Array_xmss_sig.init (fun i => s.[o + i])) = slice (to_list s) o (o + xmss_sig).
proof.
  move=> ho hs.                                                        (* the bounds *)
  have hx := ge0_xmss_sig.
  apply (eq_from_nth witness).                                         (* byte by byte *)
  - by rewrite size_to_list /slice size_take 1:/# size_drop // size_to_list /#. (* xmss_sig bytes *)
  rewrite size_to_list => i hi.                                        (* byte i *)
  rewrite Array_xmss_sig.get_to_list Array_xmss_sig.initE ifT 1:/# /=. (* byte o + i of SIG_HT *)
  by rewrite /slice nth_take 1,2:/# nth_drop 1,2:/# Array_ht_sig.get_to_list. (* in the slice *)
qed.

(* ht_verify as a loop: the state (node, idx_tree, ADRS) before layer k. *)
op htv_step (sg ps : bytes) (st : bytes * int * adrs) (j : int) : bytes * int * adrs =
  let t = st.`2 %/ 2 ^ R.p.`hp in
  let a = setTreeAddress (setLayerAddress st.`3 j) t in
  (xmss_pkFromSig R.p (st.`2 %% 2 ^ R.p.`hp) (slice sg (j * xmss_sig_length R.p) ((j + 1) * xmss_sig_length R.p)) st.`1 ps a, t, a).

op htv_st (msg sg ps : bytes) (t l k : int) : bytes * int * adrs =
  let a = setTreeAddress (toByte 0 32) t in
  foldl (htv_step sg ps) (xmss_pkFromSig R.p l (slice sg 0 (xmss_sig_length R.p)) msg ps a, t, a) (range 1 k).

lemma ht_verifyE (msg sg ps : bytes) (t l : int) (r : bytes) : ht_verify R.p msg sg ps t l r = ((htv_st msg sg ps t l spx_d).`1 = r).
proof.
  rewrite /ht_verify /htv_st /spx_d /=. (* the same fold *)
  congr.                                (* the same step *)
  congr.
  congr.
  apply fun_ext => st.                  (* on every state and layer *)
  apply fun_ext => j.
  by case: st.                          (* a 3-tuple *)
qed.

lemma htv_stS (msg sg ps : bytes) (t l k : int) : 1 <= k =>
  htv_st msg sg ps t l (k + 1) = htv_step sg ps (htv_st msg sg ps t l k) k.
proof.
  move=> hk. (* one layer more *)
  by rewrite /htv_st /= rangeSr // foldl_rcons.
qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 13: ht_verify(M, SIG_HT, PK.seed, idx_tree, idx_leaf, PK.root):
   whether the d XMSS signatures lead to PK.root. The procedure returns 0
   exactly when they do.

   formosa-xmss: VerifyProof.verify_correctness for the final comparison of
   roots (one layer only there). *)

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
proof.
  proc.                                                                  (* the body of ht_verify *)
  inline M.ht_verify.
  wp.
  ecall (memcmp_eq pkroot0 root).                                        (* lines 13-17: the compare *)
  wp.                                                                    (* the loop result *)
  while (1 <= to_uint j <= spx_d
      /\ to_uint offset = to_uint j * xmss_sig
      /\ to_list root = (htv_st _msg _sig _pk_seed _idx_tree _idx_leaf (to_uint j)).`1
      /\ tree_of idx_tree = (htv_st _msg _sig _pk_seed _idx_tree _idx_leaf (to_uint j)).`2
      /\ size (htv_st _msg _sig _pk_seed _idx_tree _idx_leaf (to_uint j)).`3 = 32
      /\ to_list sig_ht0 = _sig /\ to_list pkseed0 = _pk_seed).          (* layers 1 .. d-1: the spec state before layer j *)
  - wp.                                                                  (* the counters *)
    ecall (Xmss.xmss_pkFromSig_correct (to_uint idx_leaf) (to_list sig_xmss) (to_list root_prev) (to_list pkseed0) (adrs_of adrs)). (* line 11: the root (XmssT) *)
    wp.                                                                  (* line 10: the signature slice *)
    ecall (Xmss.Wots.copy_nbytes_eq root).                               (* root_prev *)
    ecall (Adrs.adrs_set_tree_addr_correct (adrs_of adrs) (tree_of idx_tree)). (* line 9: the tree address *)
    ecall (Adrs.adrs_set_layer_addr_correct (adrs_of adrs) (to_uint j)). (* line 8: the layer address *)
    ecall (ht_update_idx_correct (tree_of idx_tree)).                    (* lines 6-7: the next indices *)
    skip => &hr [[hj [ho [hr [ht [ha [hsg hps]]]]]] hlt] /=.             (* the invariant *)
    move=> [l t] /= [hl ht'] a1 ha1 a2 ha2 rp -> {rp}.                   (* the results *)
    have hH := Xmss.spx_hp_bounds.                                       (* 2^h' > 0 *)
    have hK : 0 < 2 ^ spx_hp.
    - by apply StdOrder.IntOrder.expr_gt0.
    split.                                                               (* the leaf is below 2^h' *)
    - rewrite hl Xmss.p_hp => /#.
    move=> _ [r a3] /= hr'.                                              (* the root *)
    move: hlt.                                                           (* j < d *)
    rewrite ult_d => hlt.
    have hd := spx_d_bounds.                                             (* the bounds *)
    have hx := ge0_xmss_sig.
    have hb := ht_sig_bounds.
    have hj1 : to_uint (j{hr} + W32.one) = to_uint j{hr} + 1.            (* j + 1 does not wrap *)
    - rewrite W32.to_uintD_small /= /#.
    have hjx : (to_uint j{hr} + 1) * xmss_sig <= ht_sig.                 (* layer j fits *)
    - rewrite /ht_sig.
      apply StdOrder.IntOrder.ler_wpmul2r => /#.
    have ho1 : to_uint (offset{hr} + W64.of_int xmss_sig) = to_uint offset{hr} + xmss_sig. (* nor does the offset *)
    - rewrite W64.to_uintD_small W64.of_uintK modz_small //.             (* below 2^64 *)
      - by smt(pow2_64).
      - by smt(pow2_64).
      by smt(pow2_64).
    rewrite hj1 ho1 htv_stS 1:/# /htv_step /=.                           (* the spec state after layer j *)
    pose S := htv_st _msg _sig _pk_seed _idx_tree _idx_leaf (to_uint j{hr}). (* before layer j *)
    have ht2 : tree_of t = S.`2 %/ 2 ^ R.p.`hp.                          (* line 7 *)
    - by rewrite ht' ht Xmss.p_hp.
    have hA : adrs_of a2 = setTreeAddress (setLayerAddress (adrs_of adrs{hr}) (to_uint j{hr})) (S.`2 %/ 2 ^ R.p.`hp). (* lines 8-9 on the code ADRS *)
    - by rewrite ha2 ha1 ht2.
    have htop : slice (adrs_of a2) 0 16 = slice (setTreeAddress (setLayerAddress S.`3 (to_uint j{hr})) (S.`2 %/ 2 ^ R.p.`hp)) 0 16. (* same first 16 bytes as the spec ADRS *)
    - by rewrite hA !top_layer_tree // AdrsProps.size_adrs_of.
    split.                                                               (* 1 <= j + 1 <= d *)
    - by smt().
    split.                                                               (* the offset *)
    - rewrite ho.
      by ring.
    split.                                                               (* the tree index and ADRS *)
    - rewrite hr' hr hps hl ht Xmss.p_hp -/S xmss_sig_lengthE (xmss_pkFromSig_top _ _ _ _ _ _ htop). (* the same root ... *)
      rewrite slice_read.                                                (* ... of the same slice *)
      - rewrite ho.
        apply StdOrder.IntOrder.mulr_ge0 => /#.
      - move: hjx.                                                       (* in range *)
        by rewrite ho mulzDl /=.
      by rewrite hsg ho mulzDl.                                          (* bytes j L .. (j + 1) L *)
    by rewrite ht2 size_layer_tree.
  wp.                                                                    (* layer 0 *)
  ecall (Xmss.xmss_pkFromSig_correct (to_uint idx_leaf) (to_list sig_xmss) (to_list pk_fors0) (to_list pkseed0) (adrs_of adrs)). (* line 4: its root (XmssT) *)
  wp.                                                                    (* line 3: the signature slice *)
  ecall (Adrs.adrs_set_tree_addr_correct (adrs_of adrs) (tree_of idx_tree)). (* line 2: the tree address *)
  ecall (Adrs.adrs_init_correct).                                        (* line 1: ADRS = 0 *)
  while (0 <= i <= 3 /\ forall k, 0 <= k < i => idx_tree.[k] = tree0.[k]). (* the copy of the tree index *)
  - auto => &hr [[hi hk] hlt] /=.                                        (* word i *)
    by smt(Array3.get_setE).
  wp.                                                                    (* the arguments *)
  skip => &hr [hm [hsg [hps [ht [hl [hpr [_ hlr]]]]]]] /=.
  split.                                                                 (* the copy starts *)
  - by smt().
  move=> i0 it hi0 [hge hk] a0 ha0 a1 ha1.                               (* after the copy *)
  have heq : it = tree{hr}.                                              (* the tree index is copied *)
  - apply Array3.ext_eq => k hk'.
    apply hk => /#.
  move: hm hsg hps ht hl hpr ha1.                                        (* in terms of the arguments *)
  rewrite /= heq => hm hsg hps ht hl hpr ha1.
  have hA : adrs_of a1 = setTreeAddress (toByte 0 32) _idx_tree.         (* lines 1-2 *)
  - by rewrite ha1 ha0 ht.
  split.                                                                 (* the leaf is below 2^h' *)
  - by rewrite hl.
  move=> _ [r a3] /= hr.                                                 (* the root *)
  have hd := spx_d_bounds.                                               (* the bounds *)
  have hx := ge0_xmss_sig.
  have hb := ht_sig_bounds.
  split.                                                                 (* the invariant holds at j = 1 *)
  - rewrite /htv_st range_geq //= W64.of_uintK modz_small.               (* the state before the fold *)
    - by smt(pow2_64).
    rewrite hr hm hps hl hA hsg ht /=.                                   (* in terms of the arguments *)
    have := slice_read sig_ht{hr} 0 _ _.                                 (* the first signature *)
    - by smt().
    - by smt().
    rewrite /= => ->.                                                    (* is the slice at 0 *)
    rewrite xmss_sig_lengthE hsg /=.                                     (* of length xmss_sig *)
    split.                                                               (* d >= 1 *)
    - by smt().
    by rewrite /setTreeAddress /slice !size_cat !size_take // !size_drop // !size_toByte. (* ADRS has 32 bytes *)
  move=> it' j0 o0 r0.                                                   (* after the loop *)
  rewrite ult_d => hj0 [hj [ho [hr0 _]]].
  have hjd : to_uint j0 = spx_d.                                         (* j = d *)
  - by smt().
  move=> rr hres.                                                        (* the compare *)
  rewrite ht_verifyE -hjd -hr0 -hpr.                                     (* node = PK.root *)
  have -> : (zeroextu64 rr = W64.zero) = (rr = W8.zero).                 (* the result is 0 iff the byte is *)
  - rewrite /zeroextu64 eq_iff.                                          (* a zero byte gives 0 *)
    split => [hz|->//].
    apply W8.to_uint_eq.                                                 (* as integers *)
    move: (congr1 W64.to_uint _ _ hz).
    rewrite W64.of_uintK /=.
    have := W8.to_uint_cmp rr.                                           (* a byte fits *)
    by smt(modz_small).
  rewrite hres eq_iff.                                                   (* memcmp *)
  split => [->//|hz].
  apply (Array_spx_n.to_list_inj).                                       (* equal lists, equal arrays *)
  by rewrite hz.
qed.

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

(* h' is between 3 and 9, so the shifts are below 32. *)
lemma spx_hp_bounds : 3 <= spx_hp <= 9.
proof.
  rewrite /spx_hp.                 (* unfold hp to a field of p *)
  case: p_family => [|] ->.        (* one goal per parameter set *)
  - by rewrite /slh_dsa_sha2_128s. (* sha2128s: compute *)
  - by rewrite /slh_dsa_sha2_128f. (* sha2128f: compute *)
qed.

(* The tree index as an integer: three words, most significant first. *)
lemma tree_ofE (t : W32.t Array3.t) :
  tree_of t = to_uint t.[0] * 2 ^ 64 + to_uint t.[1] * 2 ^ 32 + to_uint t.[2].
proof.
  rewrite /tree_of /to_list /mkseq -iotaredE /=. (* the fold over three words *)
  by ring.
qed.

(* One step of the 96-bit shift: the low part of x shifted right by k, with
   the k low bits of y above it. *)
lemma shr_or (x y : W32.t) (k : int) : 0 < k < 32 =>
  to_uint ((x `>>` W8.of_int k) `|` (y `<<` W8.of_int (32 - k)))
  = to_uint x %/ 2 ^ k + to_uint y %% 2 ^ k * 2 ^ (32 - k).
proof.
  move=> hk.                                                            (* a shift between 1 and 31 *)
  rewrite /(`>>`) /(`<<`) !W8.of_uintK (modz_small k) 1:/# (modz_small (32 - k)) 1:/#. (* the shift amounts *)
  rewrite W32.to_uint_orw_disjoint.                                     (* the two parts have no common bit ... *)
  - apply W32.wordP => i hi.                                            (* ... bit i *)
    rewrite W32.andwE W32.shrwE W32.shlwE W32.zerowE /=.                (* of both parts *)
    case: (i < 32 - k) => hik.                                          (* below 32 - k or not *)
    - by rewrite (W32.get_out y) 1:/#.                                  (* y << (32 - k) has no bit there *)
    by rewrite (W32.get_out x) 1:/#.                                    (* x >> k has no bit there *)
  rewrite W32.to_uint_shr 1:/# W32.to_uint_shl 1:/#.                    (* ... so or is + *)
  rewrite mulz_modl 1:StdOrder.IntOrder.expr_gt0 // -exprD_nneg 1,2:/#. (* y 2^(32-k) mod 2^32 *)
  by rewrite (_ : k + (32 - k) = 32) 1:/#.                              (* = (y mod 2^k) 2^(32-k) *)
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
proof.
  proc.                                                             (* replace the procedure by its body *)
  auto => &hr <- /=.                                                (* the final words *)
  have hH := spx_hp_bounds.                                         (* h' is 3 .. 9 *)
  rewrite !tree_ofE !Array3.get_setE //=.                           (* the tree index as words *)
  rewrite !shr_or 1,2:/#.                                           (* the two shifted words *)
  rewrite /(`>>`) W8.of_uintK (modz_small spx_hp) 1:/# W32.to_uint_shr 1:/#. (* the top word *)
  rewrite /(`<<`) /= ifT 1:/# W32.to_uint_and_mod 1:/#.             (* the leaf: the low h' bits *)
  move: (to_uint idx_tree{hr}.[0]) (to_uint idx_tree{hr}.[1]) (to_uint idx_tree{hr}.[2]) => t0 t1 t2. (* the word values *)
  have h32 : 4294967296 = 2 ^ (32 - spx_hp) * 2 ^ spx_hp.           (* 2^32 *)
  - by rewrite -exprD_nneg 1,2:/# (_ : 32 - spx_hp + spx_hp = 32) 1:/#.
  have h64 : 18446744073709551616 = 2 ^ (64 - spx_hp) * 2 ^ spx_hp. (* 2^64 *)
  - by rewrite -exprD_nneg 1,2:/# (_ : 64 - spx_hp + spx_hp = 64) 1:/#.
  have h6432 : 2 ^ (64 - spx_hp) = 2 ^ (32 - spx_hp) * 4294967296.  (* 2^(64-h') *)
  - by rewrite (_ : 64 - spx_hp = (32 - spx_hp) + 32) 1:/# exprD_nneg 1,2:/#.
  have hK : 0 < 2 ^ spx_hp.                                         (* 2^h' > 0 *)
  - by apply StdOrder.IntOrder.expr_gt0.
  have -> : t0 * 18446744073709551616 + t1 * 4294967296 + t2 = t2 + (t0 * 2 ^ (64 - spx_hp) + t1 * 2 ^ (32 - spx_hp)) * 2 ^ spx_hp. (* T = t2 + Q 2^h' *)
  - rewrite h64 h32.                                                (* by the powers *)
    by ring.
  rewrite modzMDr divzMDr 1:/#.                                     (* T mod 2^h' = t2 mod 2^h'; T div 2^h' = t2 div 2^h' + Q *)
  split.                                                            (* the leaf *)
  - done.
  rewrite h6432.                                                    (* the tree index: in powers of 2^h' *)
  have e0 := divz_eq t0 (2 ^ spx_hp).                               (* t0 = q0 2^h' + r0 *)
  have e1 := divz_eq t1 (2 ^ spx_hp).                               (* t1 = q1 2^h' + r1 *)
  rewrite {3}e0 {3}e1 h64 h6432 h32.                                (* on the right *)
  ring.                                                             (* both sides agree *)
qed.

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

(* h' is between 3 and 9, so the shifts are below 32. *)
lemma spx_hp_bounds : 3 <= spx_hp <= 9.
proof.
  rewrite /spx_hp.                 (* unfold hp to a field of p *)
  case: p_family => [|[|[|]]] ->.  (* one goal per parameter set *)
  - by rewrite /slh_dsa_sha2_192s. (* sha2192s: compute *)
  - by rewrite /slh_dsa_sha2_192f. (* sha2192f: compute *)
  - by rewrite /slh_dsa_sha2_256s. (* sha2256s: compute *)
  - by rewrite /slh_dsa_sha2_256f. (* sha2256f: compute *)
qed.

(* The tree index as an integer: three words, most significant first. *)
lemma tree_ofE (t : W32.t Array3.t) :
  tree_of t = to_uint t.[0] * 2 ^ 64 + to_uint t.[1] * 2 ^ 32 + to_uint t.[2].
proof.
  rewrite /tree_of /to_list /mkseq -iotaredE /=. (* the fold over three words *)
  by ring.
qed.

(* One step of the 96-bit shift: the low part of x shifted right by k, with
   the k low bits of y above it. *)
lemma shr_or (x y : W32.t) (k : int) : 0 < k < 32 =>
  to_uint ((x `>>` W8.of_int k) `|` (y `<<` W8.of_int (32 - k)))
  = to_uint x %/ 2 ^ k + to_uint y %% 2 ^ k * 2 ^ (32 - k).
proof.
  move=> hk.                                                            (* a shift between 1 and 31 *)
  rewrite /(`>>`) /(`<<`) !W8.of_uintK (modz_small k) 1:/# (modz_small (32 - k)) 1:/#. (* the shift amounts *)
  rewrite W32.to_uint_orw_disjoint.                                     (* the two parts have no common bit ... *)
  - apply W32.wordP => i hi.                                            (* ... bit i *)
    rewrite W32.andwE W32.shrwE W32.shlwE W32.zerowE /=.                (* of both parts *)
    case: (i < 32 - k) => hik.                                          (* below 32 - k or not *)
    - by rewrite (W32.get_out y) 1:/#.                                  (* y << (32 - k) has no bit there *)
    by rewrite (W32.get_out x) 1:/#.                                    (* x >> k has no bit there *)
  rewrite W32.to_uint_shr 1:/# W32.to_uint_shl 1:/#.                    (* ... so or is + *)
  rewrite mulz_modl 1:StdOrder.IntOrder.expr_gt0 // -exprD_nneg 1,2:/#. (* y 2^(32-k) mod 2^32 *)
  by rewrite (_ : k + (32 - k) = 32) 1:/#.                              (* = (y mod 2^k) 2^(32-k) *)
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
proof.
  proc.                                                             (* replace the procedure by its body *)
  auto => &hr <- /=.                                                (* the final words *)
  have hH := spx_hp_bounds.                                         (* h' is 3 .. 9 *)
  rewrite !tree_ofE !Array3.get_setE //=.                           (* the tree index as words *)
  rewrite !shr_or 1,2:/#.                                           (* the two shifted words *)
  rewrite /(`>>`) W8.of_uintK (modz_small spx_hp) 1:/# W32.to_uint_shr 1:/#. (* the top word *)
  rewrite /(`<<`) /= ifT 1:/# W32.to_uint_and_mod 1:/#.             (* the leaf: the low h' bits *)
  move: (to_uint idx_tree{hr}.[0]) (to_uint idx_tree{hr}.[1]) (to_uint idx_tree{hr}.[2]) => t0 t1 t2. (* the word values *)
  have h32 : 4294967296 = 2 ^ (32 - spx_hp) * 2 ^ spx_hp.           (* 2^32 *)
  - by rewrite -exprD_nneg 1,2:/# (_ : 32 - spx_hp + spx_hp = 32) 1:/#.
  have h64 : 18446744073709551616 = 2 ^ (64 - spx_hp) * 2 ^ spx_hp. (* 2^64 *)
  - by rewrite -exprD_nneg 1,2:/# (_ : 64 - spx_hp + spx_hp = 64) 1:/#.
  have h6432 : 2 ^ (64 - spx_hp) = 2 ^ (32 - spx_hp) * 4294967296.  (* 2^(64-h') *)
  - by rewrite (_ : 64 - spx_hp = (32 - spx_hp) + 32) 1:/# exprD_nneg 1,2:/#.
  have hK : 0 < 2 ^ spx_hp.                                         (* 2^h' > 0 *)
  - by apply StdOrder.IntOrder.expr_gt0.
  have -> : t0 * 18446744073709551616 + t1 * 4294967296 + t2 = t2 + (t0 * 2 ^ (64 - spx_hp) + t1 * 2 ^ (32 - spx_hp)) * 2 ^ spx_hp. (* T = t2 + Q 2^h' *)
  - rewrite h64 h32.                                                (* by the powers *)
    by ring.
  rewrite modzMDr divzMDr 1:/#.                                     (* T mod 2^h' = t2 mod 2^h'; T div 2^h' = t2 div 2^h' + Q *)
  split.                                                            (* the leaf *)
  - done.
  rewrite h6432.                                                    (* the tree index: in powers of 2^h' *)
  have e0 := divz_eq t0 (2 ^ spx_hp).                               (* t0 = q0 2^h' + r0 *)
  have e1 := divz_eq t1 (2 ^ spx_hp).                               (* t1 = q1 2^h' + r1 *)
  rewrite {3}e0 {3}e1 h64 h6432 h32.                                (* on the right *)
  ring.                                                             (* both sides agree *)
qed.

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
