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
require import FIPS205_Address_Props SlhdsaRepr.
require BaseShakeT BaseSha2sT BaseSha2lT XmssT.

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

(* The XMSS layer, with its WOTS+, hash and ADRS procedures. *)
clone XmssT.XmssShakeT as Xmss with theory B <- B.

(* ------------------------------------------------------------------ *)
(* Facts used by the termination proofs below. *)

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
have hd := spx_d_bounds.                               (* d is 7 .. 22 *)
by rewrite W32.ultE W32.of_uintK modz_small //; smt(). (* d fits in 32 bits *)
qed.

(* __ht_update_idx (the tree and leaf index of the next layer)
   terminates: straight-line code. *)
lemma ht_update_idx_ll : islossless M.__ht_update_idx.
proof.
by proc; auto. (* no loops, no calls *)
qed.

(* __memcmp (the root against PK.root) terminates: n steps. *)
lemma memcmp_ll : islossless M.__memcmp.
proof.
proc.                      (* replace the procedure by its body *)
while (true) (spx_n - i).  (* the byte loop: variant n - i *)
- by move=> z; auto => /#. (* one byte: i grows *)
by auto => /#.             (* i starts at 0 *)
qed.

(* The tree index as an integer: three words, most significant first. *)
lemma tree_ofE (t : W32.t Array3.t) :
  tree_of t = to_uint t.[0] * 2 ^ 64 + to_uint t.[1] * 2 ^ 32 + to_uint t.[2].
proof.
by rewrite /tree_of /to_list /mkseq -iotaredE /=; ring. (* the fold over three words *)
qed.

(* One step of the 96-bit shift: the low part of x shifted right by k, with
   the k low bits of y above it. *)
lemma shr_or (x y : W32.t) (k : int) : 0 < k < 32 =>
  to_uint ((x `>>` W8.of_int k) `|` (y `<<` W8.of_int (32 - k)))
  = to_uint x %/ 2 ^ k + to_uint y %% 2 ^ k * 2 ^ (32 - k).
proof.
move=> hk. (* a shift between 1 and 31 *)
rewrite /(`>>`) /(`<<`) !W8.of_uintK (modz_small k) 1:/# (modz_small (32 - k)) 1:/#. (* the shift amounts *)
rewrite W32.to_uint_orw_disjoint.                      (* the two parts have no common bit ... *)
- apply W32.wordP => i hi.                             (* ... bit i *)
  rewrite W32.andwE W32.shrwE W32.shlwE W32.zerowE /=. (* of both parts *)
  case: (i < 32 - k) => hik.                           (* below 32 - k or not *)
  + by rewrite (W32.get_out y) 1:/#.                   (* y << (32 - k) has no bit there *)
  by rewrite (W32.get_out x) 1:/#.                     (* x >> k has no bit there *)
rewrite W32.to_uint_shr 1:/# W32.to_uint_shl 1:/#.     (* ... so or is + *)
rewrite mulz_modl 1:StdOrder.IntOrder.expr_gt0 // -exprD_nneg 1,2:/#. (* y 2^(32-k) mod 2^32 *)
by rewrite (_ : k + (32 - k) = 32) 1:/#. (* = (y mod 2^k) 2^(32-k) *)
qed.

(* __ht_update_idx moves to the next layer: the leaf is the h' low bits of
   the tree index, and the tree index is shifted right by h'. *)
lemma ht_update_idx_correct (_t : int) :
  hoare [ M.__ht_update_idx : tree_of idx_tree = _t ==>
          to_uint res.`1 = _t %% 2 ^ spx_hp /\ tree_of res.`2 = _t %/ 2 ^ spx_hp ].
proof.
proc.                                   (* replace the procedure by its body *)
auto => &hr <- /=.                      (* the final words *)
have hH := Xmss.spx_hp_bounds.          (* h' is 3 .. 9 *)
rewrite !tree_ofE !Array3.get_setE //=. (* the tree index as words *)
rewrite !shr_or 1,2:/#.                 (* the two shifted words *)
rewrite /(`>>`) W8.of_uintK (modz_small spx_hp) 1:/# W32.to_uint_shr 1:/#. (* the top word *)
rewrite /(`<<`) /= ifT 1:/# W32.to_uint_and_mod 1:/#. (* the leaf: the low h' bits *)
move: (to_uint idx_tree{hr}.[0]) (to_uint idx_tree{hr}.[1]) (to_uint idx_tree{hr}.[2]) => t0 t1 t2. (* the word values *)
have h32 : 4294967296 = 2 ^ (32 - spx_hp) * 2 ^ spx_hp by rewrite -exprD_nneg 1,2:/# (_ : 32 - spx_hp + spx_hp = 32) 1:/#. (* 2^32 *)
have h64 : 18446744073709551616 = 2 ^ (64 - spx_hp) * 2 ^ spx_hp by rewrite -exprD_nneg 1,2:/# (_ : 64 - spx_hp + spx_hp = 64) 1:/#. (* 2^64 *)
have h6432 : 2 ^ (64 - spx_hp) = 2 ^ (32 - spx_hp) * 4294967296 by rewrite (_ : 64 - spx_hp = (32 - spx_hp) + 32) 1:/# exprD_nneg 1,2:/#. (* 2^(64-h') *)
have hK : 0 < 2 ^ spx_hp by apply StdOrder.IntOrder.expr_gt0. (* 2^h' > 0 *)
have -> : t0 * 18446744073709551616 + t1 * 4294967296 + t2 = t2 + (t0 * 2 ^ (64 - spx_hp) + t1 * 2 ^ (32 - spx_hp)) * 2 ^ spx_hp. (* T = t2 + Q 2^h' *)
- by rewrite h64 h32; ring.         (* by the powers *)
rewrite modzMDr divzMDr 1:/#.       (* T mod 2^h' = t2 mod 2^h'; T div 2^h' = t2 div 2^h' + Q *)
split; 1: done.                     (* the leaf *)
rewrite h6432.                      (* the tree index: in powers of 2^h' *)
have e0 := divz_eq t0 (2 ^ spx_hp). (* t0 = q0 2^h' + r0 *)
have e1 := divz_eq t1 (2 ^ spx_hp). (* t1 = q1 2^h' + r1 *)
rewrite {3}e0 {3}e1 h64 h6432 h32.  (* on the right *)
ring.                               (* both sides agree *)
qed.

(* XMSS signing and pkFromSig read only the layer and tree addresses (the
   first 16 bytes of ADRS). *)
lemma xmss_sign_top (m sk ps : bytes) (i : int) (a b : adrs) : slice a 0 16 = slice b 0 16 =>
  xmss_sign R.p m sk i ps a = xmss_sign R.p m sk i ps b.
proof.
move=> h.                                    (* the same first 16 bytes *)
rewrite /xmss_sign (Xmss.clear_top a b) //=. (* the WOTS+ signature *)
congr; congr.                                (* the authentication path *)
apply eq_in_map => j /mem_range hj /=.       (* node by node *)
by apply Xmss.xmss_node_top => /#.           (* (XmssT) *)
qed.

lemma xmss_pkFromSig_top (i : int) (s m ps : bytes) (a b : adrs) : slice a 0 16 = slice b 0 16 =>
  xmss_pkFromSig R.p i s m ps a = xmss_pkFromSig R.p i s m ps b.
proof.
by move=> h; rewrite /xmss_pkFromSig (Xmss.clear_top a b). (* the same cleared addresses *)
qed.

(* Setting the layer and then the tree address keeps 32 bytes ... *)
lemma size_layer_tree (a : adrs) (j t : int) : size a = 32 => size (setTreeAddress (setLayerAddress a j) t) = 32.
proof.
by move=> ha; rewrite /setTreeAddress /setLayerAddress /slice !size_cat !size_take // !size_drop // ?size_cat ?size_toByte // ?size_take ?size_drop ?ha // /#. (* 4 + 12 + 16 *)
qed.

(* ... and fixes the first 16 bytes, whatever ADRS was. *)
lemma top_layer_tree (a : adrs) (j t : int) : size a = 32 =>
  slice (setTreeAddress (setLayerAddress a j) t) 0 16 = toByte j 4 ++ toByte t 12.
proof.
move=> ha. (* 32 bytes *)
have hl : size (slice (setLayerAddress a j) 0 4) = 4 by rewrite /slice /setLayerAddress size_take // size_drop // size_cat size_toByte // /slice size_take // size_drop // ha /#. (* the layer address *)
rewrite /setTreeAddress /slice drop0 /= -catA take_cat hl /= take_cat size_toByte //= take0 cats0. (* layer ++ tree *)
by rewrite drop0 /setLayerAddress take_cat size_toByte //= take0 cats0. (* the layer bytes *)
qed.

(* The hypertree signature has d XMSS signatures, and fits in 64 bits. *)
lemma ht_sig_bounds : xmss_sig <= ht_sig <= 22 * 2432.
proof.
have hd := spx_d_bounds; have hw := Xmss.wots_sig_bounds; have hH := Xmss.spx_hp_bounds; have hn := Xmss.Wots.Hash.spx_n_bounds. (* the parameters *)
have hx : xmss_sig <= 2432 by rewrite /xmss_sig; smt(). (* len n + h' n *)
rewrite /ht_sig; split => [|_]; 1: smt().               (* d >= 1 *)
by apply StdOrder.IntOrder.ler_pmul; smt().             (* d <= 22 *)
qed.

(* Writing one XMSS signature at offset o extends the written prefix. *)
lemma take_write (s : W8.t Array_ht_sig.t) (x : W8.t Array_xmss_sig.t) (o : int) :
  0 <= o => o + xmss_sig <= ht_sig =>
  take (o + xmss_sig) (to_list (Array_ht_sig.init (fun i => if o <= i < o + xmss_sig then x.[i - o] else s.[i])))
  = take o (to_list s) ++ to_list x.
proof.
move=> ho hs; have hx := ge0_xmss_sig. (* the bounds *)
apply (eq_from_nth witness).           (* byte by byte *)
- by rewrite size_take 1:/# size_cat size_take // !size_to_list /#. (* o + xmss_sig bytes *)
rewrite size_take 1:/# size_to_list => i hi.               (* byte i *)
rewrite nth_take 1,2:/# nth_cat size_take // size_to_list. (* of the prefix or of x *)
rewrite (_: (if o < max 0 ht_sig then o else max 0 ht_sig) = o) 1:/#. (* o is in range *)
rewrite Array_ht_sig.get_to_list Array_ht_sig.initE /=. (* the written array *)
case: (i < o) => hio.                                   (* before or after o *)
- by rewrite nth_take // Array_ht_sig.get_to_list ifT 1:/# ifF 1:/#. (* the old byte *)
by rewrite ifT 1:/# ifT 1:/#. (* the new byte *)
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
rewrite /ht_sign /hts_st /spx_d /=.      (* the same fold *)
congr; congr.                            (* the same step *)
apply fun_ext => st; apply fun_ext => j. (* on every state and layer *)
by case: st.                             (* a 4-tuple *)
qed.

lemma hts_stS (msg sk ps : bytes) (t l k : int) : 1 <= k =>
  hts_st msg sk ps t l (k + 1) = hts_step sk ps (hts_st msg sk ps t l k) k.
proof.
by move=> hk; rewrite /hts_st /= rangeSr // foldl_rcons. (* one layer more *)
qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 12: ht_sign(M, SK.seed, PK.seed, idx_tree, idx_leaf): the d
   XMSS signatures, from the bottom layer (signing M, the FORS public key)
   to the top one (each signing the root of the tree below).

   formosa-xmss: none: formosa-xmss proves single-tree XMSS only (XMSS^MT is
   specified in specs/concrete/xmss_mt, not proved). SignProof.sign_correct
   shows how a tree signature is placed in the output. *)

(* ht_sign terminates: d layers, each one XMSS signature and, below the top, its root. *)
lemma ht_sign_body_ll : islossless M.ht_sign.
proof.
proc.                                                   (* replace the procedure by its body *)
while (true) (spx_d - to_uint j).                       (* the layers j = 1 .. d - 1: variant d - j *)
- move=> z.                                             (* one layer; z is the variant before it *)
  seq 8 : (to_uint j < spx_d /\ spx_d - to_uint j = z). (* up to the if (the root of all but the top layer) *)
  + by wp; do ! (call (_ : true) => //; wp); auto.      (* no failure before the if *)
  + wp.                                                 (* the signature is copied *)
    call Xmss.xmss_sign_terminates.                     (* the XMSS signature (XmssT) *)
    wp.                                                 (* the signature slice *)
    call Xmss.Wots.Hash.copy_nbytes_ll.                 (* root_prev (HashT) *)
    call Xmss.Wots.Adrs.setTreeAddress_terminates.      (* the tree address (AdrsT) *)
    call Xmss.Wots.Adrs.setLayerAddress_terminates.     (* the layer address (AdrsT) *)
    call ht_update_idx_ll.                              (* the next indices *)
    auto => &hr [hlt <-].                               (* j < d *)
    by move: hlt; rewrite ult_d.                        (* as integers *)
  + if.                                                 (* below the top layer or not *)
    * wp.                                               (* j + 1, the offset *)
      call Xmss.xmss_pkFromSig_terminates.              (* the root (XmssT) *)
      auto => &hr [[hlt <-] _].                         (* j < d *)
      by rewrite WotsT.w32_incS; smt(spx_d_bounds).     (* j + 1 does not wrap: the variant drops *)
    auto => &hr [[hlt <-] _].                           (* the top layer: j < d *)
    by rewrite WotsT.w32_incS; smt(spx_d_bounds).       (* j + 1 does not wrap: the variant drops *)
  + hoare.                                              (* the seq part always reaches its post *)
    wp; do ! (call (_ : true) => //; wp).               (* the calls keep j *)
    auto => &hr [hlt <-].                               (* j < d *)
    by move: hlt; rewrite ult_d.                        (* as integers *)
  + by [].                                              (* 1 = 1 *)
wp.                                                     (* the first layer: its writes *)
call Xmss.xmss_pkFromSig_terminates.                    (* its root (XmssT) *)
wp.                                                     (* the signature is copied *)
call Xmss.xmss_sign_terminates.                         (* its XMSS signature (XmssT) *)
wp.                                                     (* the signature slice *)
call Xmss.Wots.Adrs.setTreeAddress_terminates.          (* the tree address (AdrsT) *)
call Xmss.Wots.Adrs.adrs_zero_terminates.               (* ADRS = 0 (AdrsT) *)
while (true) (3 - i).                                   (* the copy of idx_tree: variant 3 - i *)
- by move=> z; auto => /#.                              (* one word: i grows *)
auto => /= i0.                                          (* i ends at 3 *)
split; 1: smt().                                        (* the copy loop ends *)
move=> _ j0.                                            (* the layer loop: j0 when it ends *)
by rewrite ult_d; smt().                                (* j0 >= d *)
qed.

(* Termination: __ht_sign always terminates. *)
lemma ht_sign_terminates : islossless M.__ht_sign.
proof.
proc.                 (* replace the procedure by its body *)
wp.                   (* the copies of the result *)
call ht_sign_body_ll. (* the body (ht_sign_body_ll) *)
by auto.              (* the copies of the arguments *)
qed.

(* Correctness: if __ht_sign terminates, its result is the one of the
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
proc; inline M.ht_sign; wp. (* the body of ht_sign *)
while (1 <= to_uint j <= spx_d
    /\ to_uint offset = to_uint j * xmss_sig
    /\ take (to_uint offset) (to_list sig_ht0) = (hts_st _msg _sk_seed _pk_seed _idx_tree _idx_leaf (to_uint j)).`1
    /\ to_list root = (hts_st _msg _sk_seed _pk_seed _idx_tree _idx_leaf (to_uint j)).`2
    /\ tree_of idx_tree = (hts_st _msg _sk_seed _pk_seed _idx_tree _idx_leaf (to_uint j)).`3
    /\ size (hts_st _msg _sk_seed _pk_seed _idx_tree _idx_leaf (to_uint j)).`4 = 32
    /\ to_list skseed0 = _sk_seed /\ to_list pkseed0 = _pk_seed). (* layers 1 .. d-1: the spec state before layer j *)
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
  + wp. (* the signature is written *)
    ecall (Xmss.xmss_sign_top_correct (to_list root_prev) (to_list skseed0) (to_list pkseed0) (to_uint idx_leaf) (adrs_of adrs)). (* line 11: the XMSS signature (XmssT) *)
    wp.                                              (* the signature slice *)
    ecall (Xmss.Wots.Hash.copy_nbytes_correct root). (* root_prev *)
    ecall (Xmss.Wots.Adrs.setTreeAddress_correct (adrs_of adrs) (tree_of idx_tree)). (* line 10: the tree address *)
    ecall (Xmss.Wots.Adrs.setLayerAddress_correct (adrs_of adrs) (to_uint j)). (* line 9: the layer address *)
    ecall (ht_update_idx_correct (tree_of idx_tree)). (* lines 7-8: the next indices *)
    skip => &hr [[hj [ho [hs [hr [ht [ha [hsk hps]]]]]]] hlt] /=. (* the invariant *)
    move=> [l t] /= [hl ht'] a1 ha1 a2 ha2 rp -> {rp}. (* the results *)
    have hH := Xmss.spx_hp_bounds; have hK : 0 < 2 ^ spx_hp by apply StdOrder.IntOrder.expr_gt0. (* 2^h' > 0 *)
    split; 1: by rewrite hl Xmss.p_hp; smt(). (* the leaf is below 2^h' *)
    move=> _ [sx a3] /= [hsx ha3].            (* the signature *)
    move: hlt; rewrite ult_d => hlt.          (* j < d *)
    rewrite hts_stS 1:/# /hts_step /=.        (* the spec state after layer j *)
    pose S := hts_st _msg _sk_seed _pk_seed _idx_tree _idx_leaf (to_uint j{hr}). (* before layer j *)
    have hl' : to_uint l = S.`3 %% 2 ^ R.p.`hp by rewrite hl ht Xmss.p_hp. (* line 7 *)
    have ht2 : tree_of t = S.`3 %/ 2 ^ R.p.`hp by rewrite ht' ht Xmss.p_hp. (* line 8 *)
    have hA : adrs_of a2 = setTreeAddress (setLayerAddress (adrs_of adrs{hr}) (to_uint j{hr})) (S.`3 %/ 2 ^ R.p.`hp) by rewrite ha2 ha1 ht2. (* lines 9-10 on the code ADRS *)
    have htop : slice (adrs_of a2) 0 16 = slice (setTreeAddress (setLayerAddress S.`4 (to_uint j{hr})) (S.`3 %/ 2 ^ R.p.`hp)) 0 16 by rewrite hA !top_layer_tree // AdrsProps.size_adrs_of. (* same first 16 bytes as the spec ADRS *)
    have hsig : to_list sx = xmss_sign R.p S.`2 _sk_seed (to_uint l) _pk_seed (setTreeAddress (setLayerAddress S.`4 (to_uint j{hr})) (S.`3 %/ 2 ^ R.p.`hp)) by rewrite hsx hr hsk hps (xmss_sign_top _ _ _ _ _ _ htop). (* so the same signature *)
    have hb : (to_uint j{hr} + 1) * xmss_sig <= ht_sig by rewrite /ht_sig; apply StdOrder.IntOrder.ler_wpmul2r; smt(ge0_xmss_sig). (* layer j fits *)
    split; 1: smt().                                           (* 1 <= j < d *)
    split; 1: done.                                            (* the offset *)
    split.                                                     (* the written prefix *)
    * have hx := ge0_xmss_sig.                                 (* xmss_sig >= 0 *)
      rewrite take_write.                                      (* one signature more *)
      - by rewrite ho; apply StdOrder.IntOrder.mulr_ge0 => /#. (* the offset is >= 0 *)
      - by move: hb; rewrite ho mulzDl /=.                     (* and in range *)
      by rewrite hs hsig hl'.                                  (* SIG_HT ++ sig_tmp *)
    by rewrite hr hsig hl' ht2 ha3 htop size_layer_tree.       (* the rest of the state *)
  wp; if.                                                      (* line 13: below the top layer? *)
  + wp; ecall (Xmss.xmss_pkFromSig_correct (to_uint idx_leaf) (to_list sig_xmss) (to_list root_prev) (to_list pkseed0) (adrs_of adrs)). (* line 14: the root (XmssT) *)
    skip => &hr [[hj [ho [hs [hrp [hr [hsx [hl [ht [ha [hsz [hsk hps]]]]]]]]]]] hif] /=. (* the state after the signature *)
    have hd := spx_d_bounds; have hx := ge0_xmss_sig; have hb := ht_sig_bounds. (* the bounds *)
    have hj1 : to_uint (j{hr} + W32.one) = to_uint j{hr} + 1 by rewrite W32.to_uintD_small /= /#. (* j + 1 does not wrap *)
    have hjx : (to_uint j{hr} + 1) * xmss_sig <= ht_sig by rewrite /ht_sig; apply StdOrder.IntOrder.ler_wpmul2r => /#. (* layer j fits *)
    have ho1 : to_uint (offset{hr} + W64.of_int xmss_sig) = to_uint offset{hr} + xmss_sig. (* nor does the offset *)
    - rewrite W64.to_uintD_small W64.of_uintK modz_small //; smt(pow2_64). (* below 2^64 *)
    move: hif; rewrite W32.ultE W32.of_uintK modz_small 1:/# => hif. (* j < d - 1 *)
    split; 1: by rewrite hl; smt(StdOrder.IntOrder.expr_gt0). (* the leaf is below 2^h' *)
    move=> _ [r a] /= hr'.                                    (* the root *)
    rewrite hj1 ho1 hs.                                       (* the next state *)
    split; 1: smt().                                          (* 1 <= j + 1 <= d *)
    split; 1: by rewrite ho; ring.                            (* the offset *)
    move: hsx hl ht hsz; rewrite hts_stS 1:/# /hts_step /= => hsx hl ht hsz. (* the spec step *)
    rewrite ht hsz /= hsk hps /=.                            (* the tree index and ADRS *)
    move: ha; rewrite hts_stS 1:/# /hts_step /= => ha.       (* the code ADRS *)
    rewrite ifT; 1: by move: hif; rewrite /spx_d.            (* the spec recomputes root *)
    by rewrite hr' hsx hrp hps hl; apply xmss_pkFromSig_top. (* with the same first 16 bytes *)
  skip => &hr [[hj [ho [hs [hrp [hr [hsx [hl [ht [ha [hsz [hsk hps]]]]]]]]]]] hif] /=. (* the top layer: root is kept *)
  have hd := spx_d_bounds; have hx := ge0_xmss_sig; have hb := ht_sig_bounds. (* the bounds *)
  have hj1 : to_uint (j{hr} + W32.one) = to_uint j{hr} + 1 by rewrite W32.to_uintD_small /= /#. (* j + 1 does not wrap *)
  have hjx : (to_uint j{hr} + 1) * xmss_sig <= ht_sig by rewrite /ht_sig; apply StdOrder.IntOrder.ler_wpmul2r => /#. (* layer j fits *)
  have ho1 : to_uint (offset{hr} + W64.of_int xmss_sig) = to_uint offset{hr} + xmss_sig. (* nor does the offset *)
  - rewrite W64.to_uintD_small W64.of_uintK modz_small //; smt(pow2_64). (* below 2^64 *)
  move: hif; rewrite W32.ultE W32.of_uintK modz_small 1:/# => hif. (* j >= d - 1 *)
  rewrite hj1 ho1 hs.                                        (* the next state *)
  split; 1: smt().                                           (* 1 <= j + 1 <= d *)
  split; 1: by rewrite ho; ring.                             (* the offset *)
  move: ht hsz; rewrite hts_stS 1:/# /hts_step /= => ht hsz. (* the spec step *)
  rewrite ht hsz /= hsk hps /=.                              (* the tree index and ADRS *)
  by rewrite ifF; [move: hif; rewrite /spx_d => /# | rewrite hr]. (* the spec keeps root *)
wp. (* layer 0 *)
ecall (Xmss.xmss_pkFromSig_correct (to_uint idx_leaf) (to_list sig_xmss) (to_list pk_fors0) (to_list pkseed0) (adrs_of adrs)). (* line 5: its root (XmssT) *)
wp. (* the signature is written *)
ecall (Xmss.xmss_sign_top_correct (to_list pk_fors0) (to_list skseed0) (to_list pkseed0) (to_uint idx_leaf) (adrs_of adrs)). (* line 3: its signature (XmssT) *)
wp. (* the signature slice *)
ecall (Xmss.Wots.Adrs.setTreeAddress_correct (adrs_of adrs) (tree_of idx_tree)). (* line 2: the tree address *)
ecall (Xmss.Wots.Adrs.adrs_zero_correct). (* line 1: ADRS = 0 *)
while (0 <= i <= 3 /\ forall k, 0 <= k < i => idx_tree.[k] = tree0.[k]). (* the copy of the tree index *)
- by auto => &hr [[hi hk] hlt] /=; smt(Array3.get_setE). (* word i *)
wp; skip => &hr [hm [hsk [hps [ht [hl [_ hlr]]]]]] /=.   (* the arguments *)
split; 1: smt().                                         (* the copy starts *)
move=> i0 it hi0 [hge hk] a0 ha0 a1 ha1.                 (* after the copy *)
have heq : it = tree{hr} by apply Array3.ext_eq => k hk'; apply hk; smt(). (* the tree index is copied *)
move: hm hsk hps ht hl ha1; rewrite /= heq => hm hsk hps ht hl ha1. (* in terms of the arguments *)
have hA : adrs_of a1 = setTreeAddress (toByte 0 32) _idx_tree by rewrite ha1 ha0 ht. (* lines 1-2 *)
split; 1: by rewrite hl.     (* the leaf is below 2^h' *)
move=> _ [s a2] /= [hs ha2]. (* the signature *)
split; 1: by rewrite hl.     (* the leaf again *)
move=> _ [r a3] /= hr.       (* the root *)
have hd := spx_d_bounds; have hx := ge0_xmss_sig; have hb := ht_sig_bounds. (* the bounds *)
split. (* the invariant holds at j = 1 *)
- rewrite /hts_st range_geq //= W64.of_uintK modz_small; 1: smt(pow2_64). (* the state before the fold *)
  have := take_write sig_ht{hr} s 0 _ _; 1,2: smt().     (* the first signature *)
  rewrite /= take0 /= => ->.                             (* is written at 0 *)
  rewrite hr hs hm hsk hps hl hA /=.                     (* in terms of the arguments *)
  split; 1: smt().                                       (* d >= 1 *)
  split; 1: by apply xmss_pkFromSig_top; rewrite ha2 hA. (* the root, with the same first 16 bytes *)
  split; 1: done.                                        (* the tree index *)
  by rewrite /setTreeAddress /slice !size_cat !size_take // !size_drop // !size_toByte. (* ADRS has 32 bytes *)
move=> it' j0 o0 r0 sh; rewrite ult_d => hj0 [hj [ho [hsh _]]]. (* after the loop *)
have hjd : to_uint j0 = spx_d by smt().                         (* j = d *)
rewrite ht_signE -hjd -hsh ho hjd take_oversize // Array_ht_sig.size_to_list /ht_sig /#. (* all d signatures *)
qed.

(* Completeness: __ht_sign always terminates, with the result of the
   specification (total correctness: ht_sign_terminates and
   ht_sign_correct together). *)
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
proof. by conseq ht_sign_terminates (ht_sign_correct _msg _sk_seed _pk_seed _idx_tree _idx_leaf). qed.

(* A byte or / xor is zero exactly when ... *)
lemma or0 (x y : W8.t) : (x `|` y = W8.zero) = (x = W8.zero /\ y = W8.zero).
proof.
rewrite eq_iff; split => [hz|[-> ->]]; 2: by rewrite W8.orw0. (* both are zero *)
have hb : forall i, 0 <= i < 8 => !(x.[i] \/ y.[i]) by move=> i hi; have := congr1 (fun (w : W8.t) => w.[i]) _ _ hz; rewrite /=; smt(W8.orwE W8.zerowE). (* no bit is set *)
by split; apply W8.wordP => i hi; rewrite W8.zerowE; smt(). (* in either *)
qed.

lemma xor0 (x y : W8.t) : (x `^` y = W8.zero) = (x = y).
proof.
rewrite eq_iff; split => [hz|->]; 2: by rewrite W8.xorwK. (* the bytes are equal *)
apply W8.wordP => i hi.                                   (* bit by bit *)
have := congr1 (fun (w : W8.t) => w.[i]) _ _ hz; rewrite /=; smt(W8.xorwE W8.zerowE). (* no bit differs *)
qed.

(* __memcmp returns 0 exactly when the two n-byte values are equal. *)
lemma memcmp_correct (_a _b : W8.t Array_spx_n.t) :
  hoare [ M.__memcmp : a = _a /\ b = _b ==> (res = W8.zero) = (_a = _b) ].
proof.
proc. (* the body of __memcmp *)
while (a = _a /\ b = _b /\ 0 <= i <= spx_n /\ (acc = W8.zero) = (forall k, 0 <= k < i => a.[k] = b.[k])). (* acc = 0 iff the first i bytes agree *)
- auto => &hr [[-> [-> [hi hacc]]] hlt] /=.                     (* byte i *)
  rewrite or0 xor0 hacc.                                        (* acc | (a[i] ^ b[i]) = 0 *)
  split; 1: smt().                                              (* i + 1 <= n *)
  rewrite eq_iff; split => [[hk heq] k hk'|hk]; 2: smt().       (* the first i + 1 bytes *)
  by case: (k = i{hr}) => [->|?]; smt().                        (* byte i or before *)
auto => &hr [-> ->] /=; have hn := Xmss.Wots.Hash.spx_n_bounds. (* the loop starts *)
split; 1: smt().                                                (* acc = 0, no byte yet *)
move=> acc i0 hi [hge ->].                                      (* after the loop *)
rewrite eq_iff; split => [hk|->//].                             (* all n bytes agree *)
by apply Array_spx_n.ext_eq => k hk'; apply hk; smt().          (* so the arrays do *)
qed.

(* The spec's XMSS signature length is the code's. *)
lemma xmss_sig_lengthE : xmss_sig_length R.p = xmss_sig.
proof.
by rewrite /xmss_sig_length /xmss_sig Xmss.Wots.wots_sigE Xmss.Wots.p_len Xmss.Wots.p_n Xmss.p_hp; ring. (* (h' + len) n *)
qed.

(* Reading one XMSS signature at offset o is a slice of SIG_HT. *)
lemma slice_read (s : W8.t Array_ht_sig.t) (o : int) : 0 <= o => o + xmss_sig <= ht_sig =>
  to_list (Array_xmss_sig.init (fun i => s.[o + i])) = slice (to_list s) o (o + xmss_sig).
proof.
move=> ho hs; have hx := ge0_xmss_sig. (* the bounds *)
apply (eq_from_nth witness).           (* byte by byte *)
- by rewrite size_to_list /slice size_take 1:/# size_drop // size_to_list /#. (* xmss_sig bytes *)
rewrite size_to_list => i hi. (* byte i *)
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
rewrite /ht_verify /htv_st /spx_d /=.    (* the same fold *)
congr; congr; congr.                     (* the same step *)
apply fun_ext => st; apply fun_ext => j. (* on every state and layer *)
by case: st.                             (* a 3-tuple *)
qed.

lemma htv_stS (msg sg ps : bytes) (t l k : int) : 1 <= k =>
  htv_st msg sg ps t l (k + 1) = htv_step sg ps (htv_st msg sg ps t l k) k.
proof.
by move=> hk; rewrite /htv_st /= rangeSr // foldl_rcons. (* one layer more *)
qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 13: ht_verify(M, SIG_HT, PK.seed, idx_tree, idx_leaf, PK.root):
   whether the d XMSS signatures lead to PK.root. The procedure returns 0
   exactly when they do.

   formosa-xmss: VerifyProof.verify_correctness for the final comparison of
   roots (one layer only there). *)

(* ht_verify terminates: d layers, each one XMSS root, then the compare. *)
lemma ht_verify_body_ll : islossless M.ht_verify.
proof.
proc.                                             (* replace the procedure by its body *)
wp.                                               (* the result *)
call memcmp_ll.                                   (* the compare *)
wp.                                               (* nothing *)
while (true) (spx_d - to_uint j).                 (* the layers j = 1 .. d - 1: variant d - j *)
- move=> z.                                       (* one layer; z is the variant before it *)
  wp.                                             (* j + 1, the offset *)
  call Xmss.xmss_pkFromSig_terminates.            (* the root (XmssT) *)
  wp.                                             (* the signature slice *)
  call Xmss.Wots.Hash.copy_nbytes_ll.             (* root_prev (HashT) *)
  call Xmss.Wots.Adrs.setTreeAddress_terminates.  (* the tree address (AdrsT) *)
  call Xmss.Wots.Adrs.setLayerAddress_terminates. (* the layer address (AdrsT) *)
  call ht_update_idx_ll.                          (* the next indices *)
  auto => &hr [hlt <-].                           (* j < d *)
  move: hlt; rewrite ult_d => hlt.                (* as integers *)
  by rewrite WotsT.w32_incS; smt(spx_d_bounds).   (* j + 1 does not wrap: the variant drops *)
wp.                                               (* the first layer: offset, j *)
call Xmss.xmss_pkFromSig_terminates.              (* its root (XmssT) *)
wp.                                               (* the signature slice *)
call Xmss.Wots.Adrs.setTreeAddress_terminates.    (* the tree address (AdrsT) *)
call Xmss.Wots.Adrs.adrs_zero_terminates.         (* ADRS = 0 (AdrsT) *)
while (true) (3 - i).                             (* the copy of idx_tree: variant 3 - i *)
- by move=> z; auto => /#.                        (* one word: i grows *)
auto => /= i0.                                    (* i ends at 3 *)
split; 1: smt().                                  (* the copy loop ends *)
move=> _ j0.                                      (* the layer loop: j0 when it ends *)
by rewrite ult_d; smt().                          (* j0 >= d *)
qed.

(* Termination: __ht_verify always terminates. *)
lemma ht_verify_terminates : islossless M.__ht_verify.
proof.
proc.                   (* replace the procedure by its body *)
wp.                     (* the copies of the result *)
call ht_verify_body_ll. (* the body (ht_verify_body_ll) *)
by auto.                (* the copies of the arguments *)
qed.

(* Correctness: if __ht_verify terminates, its result is the one of the
   specification (partial correctness). *)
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
proc; inline M.ht_verify; wp.        (* the body of ht_verify *)
ecall (memcmp_correct pkroot0 root). (* lines 13-17: the compare *)
wp.                                  (* the loop result *)
while (1 <= to_uint j <= spx_d
    /\ to_uint offset = to_uint j * xmss_sig
    /\ to_list root = (htv_st _msg _sig _pk_seed _idx_tree _idx_leaf (to_uint j)).`1
    /\ tree_of idx_tree = (htv_st _msg _sig _pk_seed _idx_tree _idx_leaf (to_uint j)).`2
    /\ size (htv_st _msg _sig _pk_seed _idx_tree _idx_leaf (to_uint j)).`3 = 32
    /\ to_list sig_ht0 = _sig /\ to_list pkseed0 = _pk_seed). (* layers 1 .. d-1: the spec state before layer j *)
- wp.                                                         (* the counters *)
  ecall (Xmss.xmss_pkFromSig_correct (to_uint idx_leaf) (to_list sig_xmss) (to_list root_prev) (to_list pkseed0) (adrs_of adrs)). (* line 11: the root (XmssT) *)
  wp.                                              (* line 10: the signature slice *)
  ecall (Xmss.Wots.Hash.copy_nbytes_correct root). (* root_prev *)
  ecall (Xmss.Wots.Adrs.setTreeAddress_correct (adrs_of adrs) (tree_of idx_tree)). (* line 9: the tree address *)
  ecall (Xmss.Wots.Adrs.setLayerAddress_correct (adrs_of adrs) (to_uint j)). (* line 8: the layer address *)
  ecall (ht_update_idx_correct (tree_of idx_tree)).        (* lines 6-7: the next indices *)
  skip => &hr [[hj [ho [hr [ht [ha [hsg hps]]]]]] hlt] /=. (* the invariant *)
  move=> [l t] /= [hl ht'] a1 ha1 a2 ha2 rp -> {rp}.       (* the results *)
  have hH := Xmss.spx_hp_bounds; have hK : 0 < 2 ^ spx_hp by apply StdOrder.IntOrder.expr_gt0. (* 2^h' > 0 *)
  split; 1: by rewrite hl Xmss.p_hp; smt(). (* the leaf is below 2^h' *)
  move=> _ [r a3] /= hr'.                   (* the root *)
  move: hlt; rewrite ult_d => hlt.          (* j < d *)
  have hd := spx_d_bounds; have hx := ge0_xmss_sig; have hb := ht_sig_bounds. (* the bounds *)
  have hj1 : to_uint (j{hr} + W32.one) = to_uint j{hr} + 1 by rewrite W32.to_uintD_small /= /#. (* j + 1 does not wrap *)
  have hjx : (to_uint j{hr} + 1) * xmss_sig <= ht_sig by rewrite /ht_sig; apply StdOrder.IntOrder.ler_wpmul2r => /#. (* layer j fits *)
  have ho1 : to_uint (offset{hr} + W64.of_int xmss_sig) = to_uint offset{hr} + xmss_sig. (* nor does the offset *)
  - rewrite W64.to_uintD_small W64.of_uintK modz_small //; smt(pow2_64). (* below 2^64 *)
  rewrite hj1 ho1 htv_stS 1:/# /htv_step /=. (* the spec state after layer j *)
  pose S := htv_st _msg _sig _pk_seed _idx_tree _idx_leaf (to_uint j{hr}). (* before layer j *)
  have ht2 : tree_of t = S.`2 %/ 2 ^ R.p.`hp by rewrite ht' ht Xmss.p_hp. (* line 7 *)
  have hA : adrs_of a2 = setTreeAddress (setLayerAddress (adrs_of adrs{hr}) (to_uint j{hr})) (S.`2 %/ 2 ^ R.p.`hp) by rewrite ha2 ha1 ht2. (* lines 8-9 on the code ADRS *)
  have htop : slice (adrs_of a2) 0 16 = slice (setTreeAddress (setLayerAddress S.`3 (to_uint j{hr})) (S.`2 %/ 2 ^ R.p.`hp)) 0 16 by rewrite hA !top_layer_tree // AdrsProps.size_adrs_of. (* same first 16 bytes as the spec ADRS *)
  split; 1: smt().                          (* 1 <= j + 1 <= d *)
  split; 1: by rewrite ho; ring.            (* the offset *)
  split; 2: by rewrite ht2 size_layer_tree. (* the tree index and ADRS *)
  rewrite hr' hr hps hl ht Xmss.p_hp -/S xmss_sig_lengthE (xmss_pkFromSig_top _ _ _ _ _ _ htop). (* the same root ... *)
  rewrite slice_read; 1: by rewrite ho; apply StdOrder.IntOrder.mulr_ge0 => /#. (* ... of the same slice *)
  - by move: hjx; rewrite ho mulzDl /=. (* in range *)
  by rewrite hsg ho mulzDl.             (* bytes j L .. (j + 1) L *)
wp.                                     (* layer 0 *)
ecall (Xmss.xmss_pkFromSig_correct (to_uint idx_leaf) (to_list sig_xmss) (to_list pk_fors0) (to_list pkseed0) (adrs_of adrs)). (* line 4: its root (XmssT) *)
wp. (* line 3: the signature slice *)
ecall (Xmss.Wots.Adrs.setTreeAddress_correct (adrs_of adrs) (tree_of idx_tree)). (* line 2: the tree address *)
ecall (Xmss.Wots.Adrs.adrs_zero_correct). (* line 1: ADRS = 0 *)
while (0 <= i <= 3 /\ forall k, 0 <= k < i => idx_tree.[k] = tree0.[k]). (* the copy of the tree index *)
- by auto => &hr [[hi hk] hlt] /=; smt(Array3.get_setE).     (* word i *)
wp; skip => &hr [hm [hsg [hps [ht [hl [hpr [_ hlr]]]]]]] /=. (* the arguments *)
split; 1: smt().                                             (* the copy starts *)
move=> i0 it hi0 [hge hk] a0 ha0 a1 ha1.                     (* after the copy *)
have heq : it = tree{hr} by apply Array3.ext_eq => k hk'; apply hk; smt(). (* the tree index is copied *)
move: hm hsg hps ht hl hpr ha1; rewrite /= heq => hm hsg hps ht hl hpr ha1. (* in terms of the arguments *)
have hA : adrs_of a1 = setTreeAddress (toByte 0 32) _idx_tree by rewrite ha1 ha0 ht. (* lines 1-2 *)
split; 1: by rewrite hl. (* the leaf is below 2^h' *)
move=> _ [r a3] /= hr.   (* the root *)
have hd := spx_d_bounds; have hx := ge0_xmss_sig; have hb := ht_sig_bounds. (* the bounds *)
split. (* the invariant holds at j = 1 *)
- rewrite /htv_st range_geq //= W64.of_uintK modz_small; 1: smt(pow2_64). (* the state before the fold *)
  rewrite hr hm hps hl hA hsg ht /=.               (* in terms of the arguments *)
  have := slice_read sig_ht{hr} 0 _ _; 1,2: smt(). (* the first signature *)
  rewrite /= => ->.                                (* is the slice at 0 *)
  rewrite xmss_sig_lengthE hsg /=.                 (* of length xmss_sig *)
  split; 1: smt().                                 (* d >= 1 *)
  by rewrite /setTreeAddress /slice !size_cat !size_take // !size_drop // !size_toByte. (* ADRS has 32 bytes *)
move=> it' j0 o0 r0; rewrite ult_d => hj0 [hj [ho [hr0 _]]]. (* after the loop *)
have hjd : to_uint j0 = spx_d by smt().                      (* j = d *)
move=> rr hres.                                              (* the compare *)
rewrite ht_verifyE -hjd -hr0 -hpr.                           (* node = PK.root *)
have -> : (zeroextu64 rr = W64.zero) = (rr = W8.zero).       (* the result is 0 iff the byte is *)
- rewrite /zeroextu64 eq_iff; split => [hz|->//].            (* a zero byte gives 0 *)
  apply W8.to_uint_eq; move: (congr1 W64.to_uint _ _ hz); rewrite W64.of_uintK /=. (* as integers *)
  by have := W8.to_uint_cmp rr; smt(modz_small). (* a byte fits *)
rewrite hres eq_iff; split => [->//|hz].         (* memcmp *)
by apply (Array_spx_n.to_list_inj); rewrite hz.  (* equal lists, equal arrays *)
qed.

(* Completeness: __ht_verify always terminates, with the result of the
   specification (total correctness: ht_verify_terminates and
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
proof. by conseq ht_verify_terminates (ht_verify_correct _msg _sig _pk_seed _idx_tree _idx_leaf _pk_root). qed.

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

(* The XMSS layer, with its WOTS+, hash and ADRS procedures. *)
clone XmssT.XmssSha2sT as Xmss with theory B <- B.

(* ------------------------------------------------------------------ *)
(* Facts used by the termination proofs below. *)

(* d is between 7 and 22, so the layer counter fits in any word. *)
lemma spx_d_bounds : 7 <= spx_d <= 22.
proof.
rewrite /spx_d.                  (* unfold d to a field of p *)
case: p_family => [|] ->.        (* one goal per parameter set *)
- by rewrite /slh_dsa_sha2_128s. (* sha2128s: compute *)
- by rewrite /slh_dsa_sha2_128f. (* sha2128f: compute *)
qed.

(* The loop test j < d on words, as integers. *)
lemma ult_d (k : W32.t) : (k \ult W32.of_int spx_d) = (to_uint k < spx_d).
proof.
have hd := spx_d_bounds.                               (* d is 7 .. 22 *)
by rewrite W32.ultE W32.of_uintK modz_small //; smt(). (* d fits in 32 bits *)
qed.

(* __ht_update_idx (the tree and leaf index of the next layer)
   terminates: straight-line code. *)
lemma ht_update_idx_ll : islossless M.__ht_update_idx.
proof.
by proc; auto. (* no loops, no calls *)
qed.

(* __memcmp (the root against PK.root) terminates: n steps. *)
lemma memcmp_ll : islossless M.__memcmp.
proof.
proc.                      (* replace the procedure by its body *)
while (true) (16 - i).     (* the byte loop: variant n - i *)
- by move=> z; auto => /#. (* one byte: i grows *)
by auto => /#.             (* i starts at 0 *)
qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 12: ht_sign(M, SK.seed, PK.seed, idx_tree, idx_leaf): the d
   XMSS signatures, from the bottom layer (signing M, the FORS public key)
   to the top one (each signing the root of the tree below).

   formosa-xmss: none: formosa-xmss proves single-tree XMSS only (XMSS^MT is
   specified in specs/concrete/xmss_mt, not proved). SignProof.sign_correct
   shows how a tree signature is placed in the output. *)

(* ht_sign terminates: d layers, each one XMSS signature. *)
lemma ht_sign_body_ll : islossless M.ht_sign.
proof.
proc.                                             (* replace the procedure by its body *)
while (true) (spx_d - to_uint j).                 (* the layers j = 1 .. d - 1: variant d - j *)
- move=> z.                                       (* one layer; z is the variant before it *)
  wp.                                             (* j + 1, the offset *)
  call Xmss.xmss_sign_terminates.                 (* the XMSS signature (XmssT) *)
  wp.                                             (* the signature slice *)
  call Xmss.Wots.Hash.copy_nbytes_ll.             (* root_prev (HashT) *)
  call Xmss.Wots.Adrs.setTreeAddress_terminates.  (* the tree address (AdrsT) *)
  call Xmss.Wots.Adrs.setLayerAddress_terminates. (* the layer address (AdrsT) *)
  call ht_update_idx_ll.                          (* the next indices *)
  auto => &hr [hlt <-].                           (* j < d *)
  move: hlt; rewrite ult_d => hlt.                (* as integers *)
  by rewrite WotsT.w32_incS; smt(spx_d_bounds).   (* j + 1 does not wrap: the variant drops *)
wp.                                               (* the first layer: its writes *)
call Xmss.xmss_sign_terminates.                   (* its XMSS signature (XmssT) *)
wp.                                               (* the signature slice *)
call Xmss.Wots.Adrs.setTreeAddress_terminates.    (* the tree address (AdrsT) *)
call Xmss.Wots.Adrs.adrs_zero_terminates.         (* ADRS = 0 (AdrsT) *)
while (true) (3 - i).                             (* the copy of idx_tree: variant 3 - i *)
- by move=> z; auto => /#.                        (* one word: i grows *)
auto => /= i0.                                    (* i ends at 3 *)
split; 1: smt().                                  (* the copy loop ends *)
move=> _ j0.                                      (* the layer loop: j0 when it ends *)
by rewrite ult_d; smt().                          (* j0 >= d *)
qed.

(* Termination: __ht_sign always terminates. *)
lemma ht_sign_terminates : islossless M.__ht_sign.
proof.
proc.                 (* replace the procedure by its body *)
wp.                   (* the copies of the result *)
call ht_sign_body_ll. (* the body (ht_sign_body_ll) *)
by auto.              (* the copies of the arguments *)
qed.

(* Correctness: if __ht_sign terminates, its result is the one of the
   specification (partial correctness). *)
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

(* Completeness: __ht_sign always terminates, with the result of the
   specification (total correctness: ht_sign_terminates and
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
proof. by conseq ht_sign_terminates (ht_sign_correct _msg _sk_seed _pk_seed _idx_tree _idx_leaf). qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 13: ht_verify(M, SIG_HT, PK.seed, idx_tree, idx_leaf, PK.root):
   whether the d XMSS signatures lead to PK.root. The procedure returns 0
   exactly when they do.

   formosa-xmss: VerifyProof.verify_correctness for the final comparison of
   roots (one layer only there). *)

(* ht_verify terminates: d layers, each one XMSS root, then the compare. *)
lemma ht_verify_body_ll : islossless M.ht_verify.
proof.
proc.                                             (* replace the procedure by its body *)
wp.                                               (* the result *)
call memcmp_ll.                                   (* the compare *)
wp.                                               (* nothing *)
while (true) (spx_d - to_uint j).                 (* the layers j = 1 .. d - 1: variant d - j *)
- move=> z.                                       (* one layer; z is the variant before it *)
  wp.                                             (* j + 1, the offset *)
  call Xmss.xmss_pkFromSig_terminates.            (* the root (XmssT) *)
  wp.                                             (* the signature slice *)
  call Xmss.Wots.Hash.copy_nbytes_ll.             (* root_prev (HashT) *)
  call Xmss.Wots.Adrs.setTreeAddress_terminates.  (* the tree address (AdrsT) *)
  call Xmss.Wots.Adrs.setLayerAddress_terminates. (* the layer address (AdrsT) *)
  call ht_update_idx_ll.                          (* the next indices *)
  auto => &hr [hlt <-].                           (* j < d *)
  move: hlt; rewrite ult_d => hlt.                (* as integers *)
  by rewrite WotsT.w32_incS; smt(spx_d_bounds).   (* j + 1 does not wrap: the variant drops *)
wp.                                               (* the first layer: offset, j *)
call Xmss.xmss_pkFromSig_terminates.              (* its root (XmssT) *)
wp.                                               (* the signature slice *)
call Xmss.Wots.Adrs.setTreeAddress_terminates.    (* the tree address (AdrsT) *)
call Xmss.Wots.Adrs.adrs_zero_terminates.         (* ADRS = 0 (AdrsT) *)
while (true) (3 - i).                             (* the copy of idx_tree: variant 3 - i *)
- by move=> z; auto => /#.                        (* one word: i grows *)
auto => /= i0.                                    (* i ends at 3 *)
split; 1: smt().                                  (* the copy loop ends *)
move=> _ j0.                                      (* the layer loop: j0 when it ends *)
by rewrite ult_d; smt().                          (* j0 >= d *)
qed.

(* Termination: __ht_verify always terminates. *)
lemma ht_verify_terminates : islossless M.__ht_verify.
proof.
proc.                   (* replace the procedure by its body *)
wp.                     (* the copies of the result *)
call ht_verify_body_ll. (* the body (ht_verify_body_ll) *)
by auto.                (* the copies of the arguments *)
qed.

(* Correctness: if __ht_verify terminates, its result is the one of the
   specification (partial correctness). *)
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

(* Completeness: __ht_verify always terminates, with the result of the
   specification (total correctness: ht_verify_terminates and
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
proof. by conseq ht_verify_terminates (ht_verify_correct _msg _sig _pk_seed _idx_tree _idx_leaf _pk_root). qed.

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

(* The XMSS layer, with its WOTS+, hash and ADRS procedures. *)
clone XmssT.XmssSha2lT as Xmss with theory B <- B.

(* ------------------------------------------------------------------ *)
(* Facts used by the termination proofs below. *)

(* d is between 7 and 22, so the layer counter fits in any word. *)
lemma spx_d_bounds : 7 <= spx_d <= 22.
proof.
rewrite /spx_d.                  (* unfold d to a field of p *)
case: p_family => [|[|[|]]] ->.  (* one goal per parameter set *)
- by rewrite /slh_dsa_sha2_192s. (* sha2192s: compute *)
- by rewrite /slh_dsa_sha2_192f. (* sha2192f: compute *)
- by rewrite /slh_dsa_sha2_256s. (* sha2256s: compute *)
- by rewrite /slh_dsa_sha2_256f. (* sha2256f: compute *)
qed.

(* The loop test j < d on words, as integers. *)
lemma ult_d (k : W32.t) : (k \ult W32.of_int spx_d) = (to_uint k < spx_d).
proof.
have hd := spx_d_bounds.                               (* d is 7 .. 22 *)
by rewrite W32.ultE W32.of_uintK modz_small //; smt(). (* d fits in 32 bits *)
qed.

(* __ht_update_idx (the tree and leaf index of the next layer)
   terminates: straight-line code. *)
lemma ht_update_idx_ll : islossless M.__ht_update_idx.
proof.
by proc; auto. (* no loops, no calls *)
qed.

(* __memcmp (the root against PK.root) terminates: n steps. *)
lemma memcmp_ll : islossless M.__memcmp.
proof.
proc.                      (* replace the procedure by its body *)
while (true) (spx_n - i).  (* the byte loop: variant n - i *)
- by move=> z; auto => /#. (* one byte: i grows *)
by auto => /#.             (* i starts at 0 *)
qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 12: ht_sign(M, SK.seed, PK.seed, idx_tree, idx_leaf): the d
   XMSS signatures, from the bottom layer (signing M, the FORS public key)
   to the top one (each signing the root of the tree below).

   formosa-xmss: none: formosa-xmss proves single-tree XMSS only (XMSS^MT is
   specified in specs/concrete/xmss_mt, not proved). SignProof.sign_correct
   shows how a tree signature is placed in the output. *)

(* ht_sign terminates: d layers, each one XMSS signature. *)
lemma ht_sign_body_ll : islossless M.ht_sign.
proof.
proc.                                             (* replace the procedure by its body *)
while (true) (spx_d - to_uint j).                 (* the layers j = 1 .. d - 1: variant d - j *)
- move=> z.                                       (* one layer; z is the variant before it *)
  wp.                                             (* j + 1, the offset *)
  call Xmss.xmss_sign_terminates.                 (* the XMSS signature (XmssT) *)
  wp.                                             (* the signature slice *)
  call Xmss.Wots.Hash.copy_nbytes_ll.             (* root_prev (HashT) *)
  call Xmss.Wots.Adrs.setTreeAddress_terminates.  (* the tree address (AdrsT) *)
  call Xmss.Wots.Adrs.setLayerAddress_terminates. (* the layer address (AdrsT) *)
  call ht_update_idx_ll.                          (* the next indices *)
  auto => &hr [hlt <-].                           (* j < d *)
  move: hlt; rewrite ult_d => hlt.                (* as integers *)
  by rewrite WotsT.w32_incS; smt(spx_d_bounds).   (* j + 1 does not wrap: the variant drops *)
wp.                                               (* the first layer: its writes *)
call Xmss.xmss_sign_terminates.                   (* its XMSS signature (XmssT) *)
wp.                                               (* the signature slice *)
call Xmss.Wots.Adrs.setTreeAddress_terminates.    (* the tree address (AdrsT) *)
call Xmss.Wots.Adrs.adrs_zero_terminates.         (* ADRS = 0 (AdrsT) *)
while (true) (3 - i).                             (* the copy of idx_tree: variant 3 - i *)
- by move=> z; auto => /#.                        (* one word: i grows *)
auto => /= i0.                                    (* i ends at 3 *)
split; 1: smt().                                  (* the copy loop ends *)
move=> _ j0.                                      (* the layer loop: j0 when it ends *)
by rewrite ult_d; smt().                          (* j0 >= d *)
qed.

(* Termination: __ht_sign always terminates. *)
lemma ht_sign_terminates : islossless M.__ht_sign.
proof.
proc.                 (* replace the procedure by its body *)
wp.                   (* the copies of the result *)
call ht_sign_body_ll. (* the body (ht_sign_body_ll) *)
by auto.              (* the copies of the arguments *)
qed.

(* Correctness: if __ht_sign terminates, its result is the one of the
   specification (partial correctness). *)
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

(* Completeness: __ht_sign always terminates, with the result of the
   specification (total correctness: ht_sign_terminates and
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
proof. by conseq ht_sign_terminates (ht_sign_correct _msg _sk_seed _pk_seed _idx_tree _idx_leaf). qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 13: ht_verify(M, SIG_HT, PK.seed, idx_tree, idx_leaf, PK.root):
   whether the d XMSS signatures lead to PK.root. The procedure returns 0
   exactly when they do.

   formosa-xmss: VerifyProof.verify_correctness for the final comparison of
   roots (one layer only there). *)

(* ht_verify terminates: d layers, each one XMSS root, then the compare. *)
lemma ht_verify_body_ll : islossless M.ht_verify.
proof.
proc.                                             (* replace the procedure by its body *)
wp.                                               (* the result *)
call memcmp_ll.                                   (* the compare *)
wp.                                               (* nothing *)
while (true) (spx_d - to_uint j).                 (* the layers j = 1 .. d - 1: variant d - j *)
- move=> z.                                       (* one layer; z is the variant before it *)
  wp.                                             (* j + 1, the offset *)
  call Xmss.xmss_pkFromSig_terminates.            (* the root (XmssT) *)
  wp.                                             (* the signature slice *)
  call Xmss.Wots.Hash.copy_nbytes_ll.             (* root_prev (HashT) *)
  call Xmss.Wots.Adrs.setTreeAddress_terminates.  (* the tree address (AdrsT) *)
  call Xmss.Wots.Adrs.setLayerAddress_terminates. (* the layer address (AdrsT) *)
  call ht_update_idx_ll.                          (* the next indices *)
  auto => &hr [hlt <-].                           (* j < d *)
  move: hlt; rewrite ult_d => hlt.                (* as integers *)
  by rewrite WotsT.w32_incS; smt(spx_d_bounds).   (* j + 1 does not wrap: the variant drops *)
wp.                                               (* the first layer: offset, j *)
call Xmss.xmss_pkFromSig_terminates.              (* its root (XmssT) *)
wp.                                               (* the signature slice *)
call Xmss.Wots.Adrs.setTreeAddress_terminates.    (* the tree address (AdrsT) *)
call Xmss.Wots.Adrs.adrs_zero_terminates.         (* ADRS = 0 (AdrsT) *)
while (true) (3 - i).                             (* the copy of idx_tree: variant 3 - i *)
- by move=> z; auto => /#.                        (* one word: i grows *)
auto => /= i0.                                    (* i ends at 3 *)
split; 1: smt().                                  (* the copy loop ends *)
move=> _ j0.                                      (* the layer loop: j0 when it ends *)
by rewrite ult_d; smt().                          (* j0 >= d *)
qed.

(* Termination: __ht_verify always terminates. *)
lemma ht_verify_terminates : islossless M.__ht_verify.
proof.
proc.                   (* replace the procedure by its body *)
wp.                     (* the copies of the result *)
call ht_verify_body_ll. (* the body (ht_verify_body_ll) *)
by auto.                (* the copies of the arguments *)
qed.

(* Correctness: if __ht_verify terminates, its result is the one of the
   specification (partial correctness). *)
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

(* Completeness: __ht_verify always terminates, with the result of the
   specification (total correctness: ht_verify_terminates and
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
proof. by conseq ht_verify_terminates (ht_verify_correct _msg _sig _pk_seed _idx_tree _idx_leaf _pk_root). qed.

end HtSha2lT.
