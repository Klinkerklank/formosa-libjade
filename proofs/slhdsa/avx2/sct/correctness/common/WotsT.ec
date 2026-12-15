(* WotsT.ec: the functional correctness of WOTS+ (FIPS 205 Algorithms 5 to
   8).


   Every specification function f gets three lemmas about the Jasmin
   procedure that implements it:
     f_terminates : the procedure is lossless (it always terminates);
     f_correct    : a hoare judgment: if it terminates, the result is f's;
     f_complete   : a phoare judgment = 1: it terminates with f's result.
   f_complete follows from the other two (conseq f_terminates f_correct).

   The specification is FIPS 205 as FIPS205_WOTS.ec.
   The implementation is src/slhdsa/avx2/sct/common/wots/wots_{shake,sha2}.jinc.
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

(* chain (Algorithm 5) has no procedure of its own: the implementation runs
   all len chains at once, 4 (SHAKE) or 8 (SHA2) lanes wide, in
   wots_chains_x4 / wots_chains_x8 and their refill variants. Its lemma,
   "each lane computes chain", is a supporting lemma of the three below.
   formosa-xmss: GenChainProof.gen_chain_correct (__gen_chain_inplace ~
   Chain.chain) is the one-lane version. *)

(* ==================================================================== *)
(* Termination of the refill loop of the WOTS+ chains.

   wots_sign and wots_pkFromSig run the len chains in a refill loop
   (wots_chains_refill_x4 / _x8): n lanes (4 or 8) each walk one chain
   from its position p to its stop e, one hash step per round, and a lane
   whose chain is done takes the next chain from a queue. The loop runs
   while a lane is still busy (p < e).

   The measure of the loop is
     measure = (nq - q) * 2^32 + sum over the lanes of (e - p),
   with q the head and nq the end of the queue. One round lowers it by at
   least the number of busy lanes, so by at least 1 while the loop runs:
   a busy lane that steps lowers its e - p by 1, and a lane that takes a
   new chain lowers nq - q by 1, which pays for the < 2^32 steps of that
   chain. At the end of the queue the code reads the chain at index
   spx_len, which has p = e = 0: the lane stays idle and the measure does
   not grow. *)

(* Lanes are given as functions from the lane index to the word, so that
   the same operators serve the 4 and the 8 lanes. *)

(* The steps left in lane k, and whether lane k is busy. *)
op left (lp ls : int -> W32.t) (k : int) : int = max 0 (to_uint (ls k) - to_uint (lp k)).
op busy (lp ls : int -> W32.t) (k : int) : bool = to_uint (lp k) < to_uint (ls k).

(* The steps left in the lanes 0 .. n-1, and the number of busy lanes
   among them. *)
op lsum (lp ls : int -> W32.t) (n : int) : int = StdBigop.Bigint.BIA.bigi predT (left lp ls) 0 n.
op bcnt (lp ls : int -> W32.t) (n : int) : int =
  StdBigop.Bigint.BIA.bigi predT (fun k => b2i (busy lp ls k)) 0 n.

(* The measure of the refill loop, for n lanes. *)
op measure (lp ls : int -> W32.t) (q nq : W32.t) (n : int) : int =
  (to_uint nq - to_uint q) * W32.modulus + lsum lp ls n.

(* Lane j set to v. *)
op setl (f : int -> W32.t) (j : int) (v : W32.t) : int -> W32.t =
  fun k => if k = j then v else f k.

(* Changing one term j of a sum over 0 .. n-1 changes the sum by the
   difference of the two terms. *)
lemma bigi_set (f g : int -> int) (n j : int) :
  0 <= j < n => (forall k, 0 <= k < n => k <> j => g k = f k) =>
  StdBigop.Bigint.BIA.bigi predT g 0 n = StdBigop.Bigint.BIA.bigi predT f 0 n - f j + g j.
proof.
  move=> hj hfg.
  rewrite (StdBigop.Bigint.BIA.big_cat_int j 0 n _ g).    (* split the sum of g at j ... *)
  - by smt().
  - by smt().
  rewrite (StdBigop.Bigint.BIA.big_cat_int j 0 n _ f).    (* ... and the sum of f *)
  - by smt().
  - by smt().
  rewrite (StdBigop.Bigint.BIA.big_ltn j n g).            (* take term j out of the sum of g ... *)
  - by smt().
  rewrite (StdBigop.Bigint.BIA.big_ltn j n f).            (* ... and out of the sum of f *)
  - by smt().
  rewrite (StdBigop.Bigint.BIA.eq_big_int 0 j g f).       (* the terms before j are the same ... *)
  - move=> k hk. apply hfg.
    - by smt().
    by smt().
  rewrite (StdBigop.Bigint.BIA.eq_big_int (j + 1) n g f). (* ... and so are the terms after j *)
  - move=> k hk. apply hfg.
    - by smt().
    by smt().
  by ring.
qed.

(* No lanes: no busy lanes. *)
lemma bcnt0 (lp ls : int -> W32.t) : bcnt lp ls 0 = 0.
proof.
  rewrite /bcnt.
  by rewrite StdBigop.Bigint.BIA.big_geq. (* the sum over 0 .. -1 is empty *)
qed.

lemma bcnt_ge0 (lp ls : int -> W32.t) (n : int) : 0 <= bcnt lp ls n.
proof.
  rewrite /bcnt. apply StdBigop.Bigint.sumr_ge0. (* a sum of nonnegative terms *)
  move=> k _ /=. by smt().
qed.

(* At most n of the n lanes are busy. *)
lemma bcnt_le (lp ls : int -> W32.t) (n : int) : 0 <= n => bcnt lp ls n <= n.
proof.
  move=> hn. have hc := StdBigop.Bigint.bigi_constz 1 0 n hn. (* n is the sum of n ones *)
  move: hc => /= hc. rewrite -{2}hc.
  rewrite /bcnt. apply StdBigop.Bigint.ler_sum.               (* compare the sums term by term *)
  move=> k _ /=. by smt().
qed.

(* A busy lane has at least one step left. *)
lemma bcnt_le_lsum (lp ls : int -> W32.t) (n : int) : bcnt lp ls n <= lsum lp ls n.
proof.
  rewrite /bcnt /lsum. apply StdBigop.Bigint.ler_sum. (* compare the sums term by term *)
  move=> k _ /=. rewrite /left /busy. by smt().
qed.

(* The busy count of the lanes 0 .. j, from that of the lanes 0 .. j-1. *)
lemma bcnt_recr (lp ls : int -> W32.t) (j : int) :
  0 <= j => bcnt lp ls (j + 1) = bcnt lp ls j + b2i (busy lp ls j).
proof.
  move=> hj.
  by rewrite /bcnt StdBigop.Bigint.BIA.big_int_recr. (* take the last term out of the sum *)
qed.

(* The same with lane j set to (p, e): the lanes before j are unchanged. *)
lemma bcnt_setl (lp ls : int -> W32.t) (p e : W32.t) (j : int) :
  0 <= j =>
  bcnt (setl lp j p) (setl ls j e) (j + 1) = bcnt lp ls j + b2i (to_uint p < to_uint e).
proof.
  move=> hj. rewrite bcnt_recr //.
  have -> : bcnt (setl lp j p) (setl ls j e) j = bcnt lp ls j. (* the lanes before j are unchanged *)
  - rewrite /bcnt. apply StdBigop.Bigint.BIA.eq_big_int.
    move=> k hk /=. rewrite /busy /setl. by smt().
  by rewrite /busy /setl.
qed.

(* The steps left after setting lane j to (p, e). *)
lemma lsum_setl (lp ls : int -> W32.t) (p e : W32.t) (n j : int) :
  0 <= j < n =>
  lsum (setl lp j p) (setl ls j e) n
    = lsum lp ls n - left lp ls j + max 0 (to_uint e - to_uint p).
proof.
  move=> hj.
  rewrite /lsum (bigi_set (left lp ls) (left (setl lp j p) (setl ls j e)) n j hj). (* only term j changes *)
  - move=> k _ hk. by rewrite /left /setl hk.
  by rewrite /left /setl.
qed.

(* Adding a 0/1 flag to a word: no wrap-around when the flag is set only
   below the largest word. *)
lemma w32_flagc (a : W32.t) (b : bool) :
  (b => to_uint a < W32.modulus - 1) =>
  to_uint (a + if b then W32.one else W32.zero) = to_uint a + b2i b.
proof.
  case: b => _ /=.
  - move=> ha. rewrite W32.to_uintD_small /=. (* a + 1 does not wrap around ... *)
    - move: ha => /=. by smt().               (* ... as a < 2^32 - 1 *)
    done.
  by rewrite /b2i.
qed.

(* The and of two 0/1 flags is the flag of the conjunction. *)
lemma and01 (a b : bool) :
  (if a then W32.one else W32.zero) `&` (if b then W32.one else W32.zero)
  = if a /\ b then W32.one else W32.zero.
proof.
  case: a => _.
  - case: b => _.
    - by rewrite W32.andwK.
    by rewrite W32.andw0.
  by rewrite W32.and0w.
qed.

(* A 0/1 flag is nonzero exactly when its condition holds. *)
lemma neq01 (c : bool) : ((if c then W32.one else W32.zero) <> W32.zero) = c.
proof.
  case: c => _ /=.
  - rewrite eqT. apply/negP. move=> h. (* 1 <> 0 ... *)
    have := W32.to_uint1. by rewrite h W32.to_uint0.
  done.
qed.

(* The queue head moves by at most one, and only while q < nq: it stays
   at most nq. *)
lemma head_step (q nq : W32.t) (b : bool) :
  to_uint q <= to_uint nq =>
  to_uint (q + if b /\ q \ult nq then W32.one else W32.zero) <= to_uint nq.
proof.
  move=> hq. rewrite w32_flagc.
  - rewrite W32.ultE. move=> h. have hm := W32.max_uintS. have hn := W32.to_uint_cmp nq.
    move: hn hm h. by smt(). (* q < nq < 2^32, so q < 2^32 - 1 *)
  rewrite W32.ultE. by smt().
qed.

(* One lane step of a round: lane j steps if it is busy, and if it is then
   done it takes the next chain (sn, en) from the queue. The measure drops
   by at least 1 when lane j was busy. At the end of the queue (q = nq)
   the next chain must be the empty chain sn = en = 0. *)
lemma lane_step (lp ls : int -> W32.t) (sn en : W32.t) (q nq : W32.t) (n j : int) :
  0 <= j < n => to_uint q <= to_uint nq =>
  (! (q \ult nq) => to_uint sn = 0 /\ to_uint en = 0) =>
  let p1 = lp j + (if lp j \ult ls j then W32.one else W32.zero) in
  let f = p1 = ls j in
  measure (setl lp j (if f then sn else p1)) (setl ls j (if f then en else ls j))
          (q + if f /\ q \ult nq then W32.one else W32.zero) nq n
  <= measure lp ls q nq n - b2i (busy lp ls j).
proof.
  move=> hj hq hend /=.
  rewrite /measure (lsum_setl _ _ _ _ _ _ hj).    (* only lane j changes *)
  have hp := W32.to_uint_cmp (lp j).
  have he := W32.to_uint_cmp (ls j).
  have hs := W32.to_uint_cmp sn.
  have hn := W32.to_uint_cmp en.
  have hnq := W32.to_uint_cmp nq.
  have hp1 : to_uint (lp j + if lp j \ult ls j then W32.one else W32.zero)
           = to_uint (lp j) + b2i (busy lp ls j). (* the step does not wrap around *)
  - rewrite w32_flagc.
    - rewrite W32.ultE. move=> h. have hm := W32.max_uintS. move: he hm h. by smt().
    by rewrite /busy W32.ultE.
  have hq1 : to_uint (q + if (lp j + (if lp j \ult ls j then W32.one else W32.zero) = ls j) /\ q \ult nq
                          then W32.one else W32.zero)
           = to_uint q + b2i ((lp j + (if lp j \ult ls j then W32.one else W32.zero) = ls j) /\ q \ult nq).
  - rewrite w32_flagc.                            (* the queue head does not wrap around *)
    - rewrite W32.ultE. move=> h. have hm := W32.max_uintS. move: hnq hm h. by smt().
    done.
  rewrite hq1.
  move: hp1. rewrite /left /busy.
  case: (lp j + (if lp j \ult ls j then W32.one else W32.zero) = ls j) => hf /= hp1.

  (* if: lane j is done after the step *)
  - case: (q \ult nq) => hlt /=.

    (* if: a chain is left in the queue: nq - q drops by 1 *)
    - move: hs hn. by smt().

    (* if: the queue is empty: the empty chain *)
    have [-> ->] := hend hlt.
    by smt().

  (* if: lane j is not done: it stepped if it was busy *)
  rewrite hp1. by smt().
qed.

(* When the measure is <= 0, no lane is busy. *)
lemma measure_stop (lp ls : int -> W32.t) (q nq : W32.t) (n : int) :
  to_uint q <= to_uint nq => measure lp ls q nq n <= 0 => bcnt lp ls n = 0.
proof.
  rewrite /measure. move=> hq hm.
  have h1 := bcnt_le_lsum lp ls n.
  have h2 := bcnt_ge0 lp ls n.
  have h3 : 0 <= (to_uint nq - to_uint q) * W32.modulus. (* the queue part is nonnegative *)
  - have -> : W32.modulus = 4294967296 by done.
    by smt().
  by smt().
qed.

(* ------------------------------------------------------------------ *)
(* The same for the lanes of the code, in an Array4 (SHAKE) or an Array8
   (SHA2). *)

lemma get_setl4 (a : W32.t Array4.t) (j : int) (v : W32.t) :
  0 <= j < 4 => "_.[_]" a.[j <- v] = setl ("_.[_]" a) j v.
proof.
  move=> hj. apply fun_ext. move=> k.
  rewrite /setl Array4.get_set_if. by smt().
qed.

(* One lane step j of a round of wots_chains_refill_x4, as the code does
   it: the round invariant (the queue head is at most nq, the lanes from j
   on are those lp0, ls0 of the start of the round, act counts the busy
   lanes before j, and the measure has dropped by the busy lanes of lp0,
   ls0 before j) holds again for j + 1. *)
lemma round_step4 (lpos lstop lp0 ls0 : W32.t Array4.t) (q nq act sn en : W32.t) (j m0 : int) :
  0 <= j < 4 =>
  to_uint q <= to_uint nq =>
  (! (q \ult nq) => to_uint sn = 0 /\ to_uint en = 0) =>
  (forall k, j <= k < 4 => lpos.[k] = lp0.[k] /\ lstop.[k] = ls0.[k]) =>
  to_uint act = bcnt ("_.[_]" lpos) ("_.[_]" lstop) j =>
  measure ("_.[_]" lpos) ("_.[_]" lstop) q nq 4 + bcnt ("_.[_]" lp0) ("_.[_]" ls0) j <= m0 =>
  let p1 = lpos.[j] + (if lpos.[j] \ult lstop.[j] then W32.one else W32.zero) in
  let f = p1 = lstop.[j] in
  let pn = if f then sn else p1 in
  let es = if f then en else lstop.[j] in
  let qn = q + (if f /\ q \ult nq then W32.one else W32.zero) in
  to_uint qn <= to_uint nq /\
  (forall k, j + 1 <= k < 4 => lpos.[j <- pn].[k] = lp0.[k] /\ lstop.[j <- es].[k] = ls0.[k]) /\
  to_uint (act + (if pn \ult es then W32.one else W32.zero))
    = bcnt ("_.[_]" lpos.[j <- pn]) ("_.[_]" lstop.[j <- es]) (j + 1) /\
  measure ("_.[_]" lpos.[j <- pn]) ("_.[_]" lstop.[j <- es]) qn nq 4
    + bcnt ("_.[_]" lp0) ("_.[_]" ls0) (j + 1) <= m0.
proof.
  move=> hj hq hend hk hact hm /=.
  rewrite !get_setl4 //.                      (* the lanes as functions *)
  split.
  - exact head_step.                          (* the queue head stays at most nq *)
  split.
  - move=> k hk1. rewrite /setl.              (* the lanes after j are unchanged *)
    have := hk k _.
    - by smt().
    by smt().
  split.
  - rewrite bcnt_setl.                        (* act counts lane j too *)
    - by smt().
    rewrite w32_flagc.
    - have := bcnt_le ("_.[_]" lpos) ("_.[_]" lstop) j _.
      - by smt().
      by smt(W32.max_uintS).                  (* act <= j < 4, so act + 1 does not wrap around *)
    by rewrite hact W32.ultE.
  have hl := lane_step ("_.[_]" lpos) ("_.[_]" lstop) sn en q nq 4 j hj hq hend. (* the measure drops ... *)
  move: hl => /= hl.
  have hb := bcnt_recr ("_.[_]" lp0) ("_.[_]" ls0) j _.
  - by smt().
  have [hp he] := hk j _.
  - by smt().
  move: hb. rewrite /busy -hp -he. move=> hb.
  move: hl hm hb. rewrite /busy /=. by smt(). (* ... by 1 if lane j was busy *)
qed.

lemma get_setl8 (a : W32.t Array8.t) (j : int) (v : W32.t) :
  0 <= j < 8 => "_.[_]" a.[j <- v] = setl ("_.[_]" a) j v.
proof.
  move=> hj. apply fun_ext. move=> k.
  rewrite /setl Array8.get_set_if. by smt().
qed.

(* The same for the 8 lanes of wots_chains_refill_x8 (SHA2). *)
lemma round_step8 (lpos lstop lp0 ls0 : W32.t Array8.t) (q nq act sn en : W32.t) (j m0 : int) :
  0 <= j < 8 =>
  to_uint q <= to_uint nq =>
  (! (q \ult nq) => to_uint sn = 0 /\ to_uint en = 0) =>
  (forall k, j <= k < 8 => lpos.[k] = lp0.[k] /\ lstop.[k] = ls0.[k]) =>
  to_uint act = bcnt ("_.[_]" lpos) ("_.[_]" lstop) j =>
  measure ("_.[_]" lpos) ("_.[_]" lstop) q nq 8 + bcnt ("_.[_]" lp0) ("_.[_]" ls0) j <= m0 =>
  let p1 = lpos.[j] + (if lpos.[j] \ult lstop.[j] then W32.one else W32.zero) in
  let f = p1 = lstop.[j] in
  let pn = if f then sn else p1 in
  let es = if f then en else lstop.[j] in
  let qn = q + (if f /\ q \ult nq then W32.one else W32.zero) in
  to_uint qn <= to_uint nq /\
  (forall k, j + 1 <= k < 8 => lpos.[j <- pn].[k] = lp0.[k] /\ lstop.[j <- es].[k] = ls0.[k]) /\
  to_uint (act + (if pn \ult es then W32.one else W32.zero))
    = bcnt ("_.[_]" lpos.[j <- pn]) ("_.[_]" lstop.[j <- es]) (j + 1) /\
  measure ("_.[_]" lpos.[j <- pn]) ("_.[_]" lstop.[j <- es]) qn nq 8
    + bcnt ("_.[_]" lp0) ("_.[_]" ls0) (j + 1) <= m0.
proof.
  move=> hj hq hend hk hact hm /=.
  rewrite !get_setl8 //.                      (* the lanes as functions *)
  split.
  - exact head_step.                          (* the queue head stays at most nq *)
  split.
  - move=> k hk1. rewrite /setl.              (* the lanes after j are unchanged *)
    have := hk k _.
    - by smt().
    by smt().
  split.
  - rewrite bcnt_setl.                        (* act counts lane j too *)
    - by smt().
    rewrite w32_flagc.
    - have := bcnt_le ("_.[_]" lpos) ("_.[_]" lstop) j _.
      - by smt().
      by smt(W32.max_uintS).                  (* act <= j < 8, so act + 1 does not wrap around *)
    by rewrite hact W32.ultE.
  have hl := lane_step ("_.[_]" lpos) ("_.[_]" lstop) sn en q nq 8 j hj hq hend. (* the measure drops ... *)
  move: hl => /= hl.
  have hb := bcnt_recr ("_.[_]" lp0) ("_.[_]" ls0) j _.
  - by smt().
  have [hp he] := hk j _.
  - by smt().
  move: hb. rewrite /busy -hp -he. move=> hb.
  move: hl hm hb. rewrite /busy /=. by smt(). (* ... by 1 if lane j was busy *)
qed.

(* ==================================================================== *)
(* Wots, for the SHAKE parameter sets (SLH-DSA-SHAKE-128s/f, -192s/f,
   -256s/f). *)
abstract theory WotsShakeT.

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
(* The procedures below the three WOTS+ algorithms: the secret values of
   the chains (wots_sk_x4) and the chains themselves (wots_chains_x4 for
   wots_pkGen, wots_chains_refill_x4 for wots_sign and wots_pkFromSig), 4
   lanes at a time. They are supporting lemmas only: no specification
   function. *)

(* (SHAKE) Termination: wots_sk_x4 always terminates. *)
lemma wots_sk_x4_inner_terminates : islossless M.wots_sk_x4.
proof.
  proc. (* replace M.wots_sk_x4 by its body *)

  while (true) (inc - i). (* the copy loop: i counts up to inc *)

  (* while: code in the copy loop *)
  - move=> z. auto.
    move=> &hr [_ <-]. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before the copy loop *)
  - wp.

    while (true) (to_uint (W64.of_int (((spx_len + 3) %/ 4 * 4) %/ 4)) - to_uint batch). (* the batch loop: 4 chains at a time *)

    (* while: code in the batch loop *)
    - move=> z.
      wp. call Hash.thash_x4_n_terminates. (* HASH: thash_x4 (the PRF of 4 chains) always terminates *)
      wp.

      while (true) (4 - j). (* the lane loop: j counts up to 4 *)

      (* while: code in the lane loop *)
      - move=> z0. auto.
        move=> &hr [_ <-]. exact lt_incr. (* j grows by one, so the variant shrinks *)

      (* while: code before the lane loop *)
      - auto. move=> &hr [h <-] j0. split.
        - exact lt_stop.                  (* the lane loop stops once its variant is <= 0 *)
        move=> _. exact (ult_incr _ _ h). (* batch grows by one, so the batch variant shrinks *)

    (* while: code before the batch loop *)
    - wp.

      while (true) (4 - j). (* the seed loop: j counts up to 4 *)

      (* while: code in the seed loop *)
      - move=> z.
        wp. call Misc.copy_nbytes_terminates.   (* MISC: copy_nbytes always terminates *)
        auto. move=> &hr [_ <-]. exact lt_incr. (* j grows by one, so the variant shrinks *)

      (* while: code before the seed loop *)
      - wp. call Adrs.adrs_clone_terminates.  (* ADRS: adrs_clone always terminates *)
        wp. call Misc.copy_nbytes_terminates. (* MISC: copy_nbytes always terminates *)
        auto. move=> &hr _ j0. split.
        - exact lt_stop.                      (* the seed loop stops once its variant is <= 0 *)
        move=> _ b0. split.
        - exact ult_stop.                     (* the batch loop stops once its variant is <= 0 *)
        move=> _ i0.
        exact lt_stop.                        (* the copy loop stops once its variant is <= 0 *)
qed.

(* (SHAKE) Termination: __wots_sk_x4 always terminates. *)
lemma wots_sk_x4_terminates : islossless M.__wots_sk_x4.
proof.
  proc.                                 (* replace M.__wots_sk_x4 by its body *)
  wp. call wots_sk_x4_inner_terminates. (* WOTS: wots_sk_x4 always terminates *)
  by auto.                              (* only simple assignments remain *)
qed.

(* (SHAKE) Termination: wots_chains_x4 always terminates. *)
lemma wots_chains_x4_inner_terminates : islossless M.wots_chains_x4.
proof.
  proc. (* replace M.wots_chains_x4 by its body *)

  while (true) (inc - i). (* the copy-out loop: i counts up to inc *)

  (* while: code in the copy-out loop *)
  - move=> z. auto.
    move=> &hr [_ <-]. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before the copy-out loop *)
  - wp.

    while (true) (to_uint (W64.of_int (((spx_len + 3) %/ 4 * 4) %/ 4)) - to_uint batch). (* the batch loop: 4 chains at a time *)

    (* while: code in the batch loop *)
    - move=> z. wp.

      while (true) (15 - to_uint pos). (* the step loop: pos counts up to w - 1 = 15 *)

      (* while: code in the step loop *)
      - move=> z0.
        wp. call Hash.thash_x4_n_io_terminates. (* HASH: thash_x4 (one step of 4 chains) always terminates *)
        wp.

        while (true) (4 - j). (* the tweak loop: j counts up to 4 *)

        (* while: code in the tweak loop *)
        - move=> z1. auto.
          move=> &hr [_ <-]. exact lt_incr. (* j grows by one, so the variant shrinks *)

        (* while: code before the tweak loop *)
        - auto. move=> &hr [h <-] j0. split.
          - exact lt_stop.                           (* the tweak loop stops once its variant is <= 0 *)
          move=> _. by apply (ult_incrc32 _ 15 _ h). (* pos grows by one, so the step variant shrinks *)

      (* while: code before the step loop *)
      - wp.

        while (true) (4 - j). (* the address loop: j counts up to 4 *)

        (* while: code in the address loop *)
        - move=> z0. auto.
          move=> &hr [_ <-]. exact lt_incr. (* j grows by one, so the variant shrinks *)

        (* while: code before the address loop *)
        - auto. move=> &hr [h <-] j0. split.
          - exact lt_stop.                  (* the address loop stops once its variant is <= 0 *)
          move=> _ p0. split.
          - by apply ult_stopc32.           (* the step loop stops once its variant is <= 0 *)
          move=> _. exact (ult_incr _ _ h). (* batch grows by one, so the batch variant shrinks *)

    (* while: code before the batch loop *)
    - wp. call Adrs.adrs_clone_terminates.  (* ADRS: adrs_clone always terminates *)
      wp. call Misc.copy_nbytes_terminates. (* MISC: copy_nbytes always terminates *)
      wp.

      while (true) (inc - i). (* the zero-fill loop: i counts up to inc *)

      (* while: code in the zero-fill loop *)
      - move=> z. auto.
        move=> &hr [_ <-]. exact lt_incr. (* i grows by one, so the variant shrinks *)

      (* while: code before the zero-fill loop *)
      - wp.

        while (true) (inc - i). (* the copy-in loop: i counts up to inc *)

        (* while: code in the copy-in loop *)
        - move=> z. auto.
          move=> &hr [_ <-]. exact lt_incr. (* i grows by one, so the variant shrinks *)

        (* while: code before the copy-in loop *)
        - auto. move=> &hr _ /= i0. split.
          - exact lt_stop.  (* the copy-in loop stops once its variant is <= 0 *)
          move=> _ i1. split.
          - exact lt_stop.  (* the zero-fill loop stops once its variant is <= 0 *)
          move=> _ b0. split.
          - exact ult_stop. (* the batch loop stops once its variant is <= 0 *)
          move=> _ i2.
          exact lt_stop.    (* the copy-out loop stops once its variant is <= 0 *)
qed.

(* (SHAKE) Termination: __wots_chains_x4 always terminates. *)
lemma wots_chains_x4_terminates : islossless M.__wots_chains_x4.
proof.
  proc.                                     (* replace M.__wots_chains_x4 by its body *)
  wp. call wots_chains_x4_inner_terminates. (* WOTS: wots_chains_x4 always terminates *)
  by auto.                                  (* only simple assignments remain *)
qed.

(* The end-of-queue index spx_len is an index of the queue arrays. *)
lemma lt_spx_len_lanes : spx_len < wots_lanes.
proof.
  rewrite /wots_lanes /spx_len /spx_len1. (* spx_len = 2 spx_n + 3 is odd ... *)
  by smt(ge0_spx_n).                      (* ... so rounding it up to 4 adds at least 1 *)
qed.

(* The queue indices fit in a 32-bit word. *)
lemma lt_lanes_modulus : wots_lanes < W32.modulus.
proof.
  rewrite /wots_lanes /spx_len /spx_len1 /spx_n. (* unfold wots_lanes to a field of p *)
  case: p_family => [|[|[|[|[|]]]]] ->.          (* one goal per parameter set *)
  - by rewrite /slh_dsa_shake_128s.              (* shake128s: compute *)
  - by rewrite /slh_dsa_shake_128f.              (* shake128f: compute *)
  - by rewrite /slh_dsa_shake_192s.              (* shake192s: compute *)
  - by rewrite /slh_dsa_shake_192f.              (* shake192f: compute *)
  - by rewrite /slh_dsa_shake_256s.              (* shake256s: compute *)
  by rewrite /slh_dsa_shake_256f.                (* shake256f: compute *)
qed.

(* At the end of the queue (q = nq) the next chain is the empty chain at
   index spx_len: start and stop 0. *)
lemma queue_end (queue st en : W32.t Array_wots_lanes.t) (q nq : W32.t) :
  to_uint q <= to_uint nq =>
  queue.[to_uint nq] = W32.of_int spx_len =>
  st.[spx_len] = W32.zero => en.[spx_len] = W32.zero =>
  ! (q \ult nq) =>
  to_uint st.[to_uint queue.[to_uint q]] = 0 /\ to_uint en.[to_uint queue.[to_uint q]] = 0.
proof.
  move=> hq hqu hst hen. rewrite W32.ultE. move=> hlt.
  have -> : q = nq.                (* q <= nq and not q < nq *)
  - apply W32.to_uint_eq. by smt().
  rewrite hqu W32.to_uint_small.   (* the queue holds spx_len there ... *)
  - have := lt_lanes_modulus. have := lt_spx_len_lanes. have := ge0_spx_len.
    by smt().                      (* ... which fits in 32 bits *)
  by rewrite hst hen W32.to_uint0. (* and chain spx_len is empty *)
qed.

(* (SHAKE) Termination: wots_chains_refill_x4 always terminates. *)
lemma wots_chains_refill_x4_inner_terminates : islossless M.wots_chains_refill_x4.
proof.
  proc. (* replace M.wots_chains_refill_x4 by its body *)

  while (true) (inc - i). (* the copy-out loop: i counts up to inc *)

  (* while: code in the copy-out loop *)
  - move=> z. auto.
    move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before the copy-out loop *)
  wp.

  while (to_uint q_s <= to_uint nq_s /\ queue.[to_uint nq_s] = W32.of_int spx_len
         /\ st.[spx_len] = W32.zero /\ en.[spx_len] = W32.zero
         /\ to_uint act = bcnt ("_.[_]" lpos) ("_.[_]" lstop) 4)
        (measure ("_.[_]" lpos) ("_.[_]" lstop) q_s nq_s 4). (* the refill loop: one hash step per round, while a lane is busy *)

  (* while: code in the refill loop *)
  - move=> z.
    exists* lpos, lstop, q_s. elim* => lp0 ls0 q0. (* the lanes and queue head at the start of the round *)
    wp.

    while (0 <= j <= 4 /\ nq = nq_s /\ to_uint q <= to_uint nq_s
           /\ queue.[to_uint nq_s] = W32.of_int spx_len
           /\ st.[spx_len] = W32.zero /\ en.[spx_len] = W32.zero /\ one = W32.one
           /\ (forall k, j <= k < 4 => lpos.[k] = lp0.[k] /\ lstop.[k] = ls0.[k])
           /\ to_uint act = bcnt ("_.[_]" lpos) ("_.[_]" lstop) j
           /\ measure ("_.[_]" lpos) ("_.[_]" lstop) q nq_s 4 + bcnt ("_.[_]" lp0) ("_.[_]" ls0) j
              <= measure ("_.[_]" lp0) ("_.[_]" ls0) q0 nq_s 4)
          (4 - j). (* the round loop: step or refill each lane j *)

    (* while: code in the round loop *)
    - move=> z0.
      wp.

      while (true) (inc - w). (* the load loop: w counts up to inc *)

      (* while: code in the load loop *)
      - move=> z1. auto.
        move=> &hr [_ <-]. exact lt_incr. (* w grows by one, so the variant shrinks *)

      (* while: code before the load loop *)
      wp.

      while (true) (inc - w). (* the store loop: w counts up to inc *)

      (* while: code in the store loop *)
      - move=> z1. auto.
        move=> &hr [_ <-]. exact lt_incr. (* w grows by one, so the variant shrinks *)

      (* while: code before the store loop *)
      auto. move=> &hr [#] hj0 hj4 -> hq hqu hst hen -> hk hact hm hj <- /=.
      rewrite /SLH64.protect_32 neq01 and01 /=.            (* the flags as conditions *)
      rewrite /SLH64.protect_32 !W2u32.to_uint_zeroextu64. (* the queue lookups as indices *)
      move=> w0. split.
      - exact lt_stop.                                     (* the store loop stops once its variant is <= 0 *)
      move=> _ w1. split.
      - exact lt_stop.                                     (* the load loop stops once its variant is <= 0 *)
      move=> _.
      have hend := queue_end queue{hr} st{hr} en{hr} q{hr} nq_s{hr} hq hqu hst hen.
      move: hend.
      move: (st{hr}.[to_uint queue{hr}.[to_uint q{hr}]]) (en{hr}.[to_uint queue{hr}.[to_uint q{hr}]]).
      move=> sn es hend.                                   (* the next chain in the queue: start sn, stop es *)
      have := round_step4 lpos{hr} lstop{hr} lp0 ls0 q{hr} nq_s{hr} act{hr} sn es j{hr}
                (measure ("_.[_]" lp0) ("_.[_]" ls0) q0 nq_s{hr} 4) _ hq hend hk hact hm.
      - by smt().
      move=> /= [#] h1 h2 h3 h4.
      rewrite h1 hqu hst hen h3 h4 /=.                     (* the round invariant holds for j + 1 ... *)
      by smt().                                            (* ... and j grows by one *)

    (* while: code before the round loop *)
    wp. call Hash.thash_x4_n_io_terminates. (* HASH: thash_x4 (one step of 4 chains) always terminates *)

    while (true) (4 - j). (* the tweak loop: j counts up to 4 *)

    (* while: code in the tweak loop *)
    - move=> z0. auto.
      move=> &hr [_ <-]. exact lt_incr. (* j grows by one, so the variant shrinks *)

    (* while: code before the tweak loop *)
    auto. move=> &hr [#] <- <- <- hq hqu hst hen hact hnz <- j0. split.
    - exact lt_stop.                                    (* the tweak loop stops once its variant is <= 0 *)
    move=> _.
    have hpos : 0 < bcnt ("_.[_]" lp0) ("_.[_]" ls0) 4. (* a lane is busy, as act <> 0 *)
    - rewrite -hact.
      have : to_uint act{hr} <> 0.
      - apply/negP. move=> h0. apply hnz. apply W32.to_uint_eq. by rewrite h0 W32.to_uint0.
      have := W32.to_uint_cmp act{hr}. by smt().
    split.
    - rewrite !bcnt0 /=. by rewrite hq hqu hst hen.     (* the round invariant holds for j = 0 *)
    move=> act0 j1 lpos0 lstop0 q1. split.
    - by smt().                                         (* the round loop stops once its variant is <= 0 *)
    move=> hj1 [#] hj10 hj14 hq1 _ _ _ _ hact0 hm0.
    have hj4 : j1 = 4.
    - by smt().
    move: hact0 hm0. rewrite hj4. move=> hact0 hm0.
    rewrite /SLH64.protect_32 hq1 hqu hst hen hact0 /=.
    by smt().                                           (* the measure dropped by the busy lanes, at least 1 *)

  (* while: code before the refill loop *)
  wp.

  while (0 <= j <= 4 /\ nq = nq_s /\ to_uint q <= to_uint nq_s
         /\ queue.[to_uint nq_s] = W32.of_int spx_len
         /\ st.[spx_len] = W32.zero /\ en.[spx_len] = W32.zero /\ one = W32.one
         /\ to_uint act = bcnt ("_.[_]" lpos) ("_.[_]" lstop) j)
        (4 - j). (* the first round loop: fill the lanes from the queue *)

  (* while: code in the first round loop *)
  - move=> z0.
    wp.

    while (true) (inc - w). (* the load loop: w counts up to inc *)

    (* while: code in the load loop *)
    - move=> z1. auto.
      move=> &hr [_ <-]. exact lt_incr. (* w grows by one, so the variant shrinks *)

    (* while: code before the load loop *)
    wp.

    while (true) (inc - w). (* the store loop: w counts up to inc *)

    (* while: code in the store loop *)
    - move=> z1. auto.
      move=> &hr [_ <-]. exact lt_incr. (* w grows by one, so the variant shrinks *)

    (* while: code before the store loop *)
    auto. move=> &hr [#] hj0 hj4 -> hq hqu hst hen -> hact hj <- /=.
    rewrite /SLH64.protect_32 neq01 and01 /=.            (* the flags as conditions *)
    rewrite /SLH64.protect_32 !W2u32.to_uint_zeroextu64. (* the queue lookups as indices *)
    move=> w0. split.
    - exact lt_stop.                                     (* the store loop stops once its variant is <= 0 *)
    move=> _ w1. split.
    - exact lt_stop.                                     (* the load loop stops once its variant is <= 0 *)
    move=> _.
    have hend := queue_end queue{hr} st{hr} en{hr} q{hr} nq_s{hr} hq hqu hst hen.
    move: hend.
    move: (st{hr}.[to_uint queue{hr}.[to_uint q{hr}]]) (en{hr}.[to_uint queue{hr}.[to_uint q{hr}]]).
    move=> sn es hend.                                   (* the next chain in the queue: start sn, stop es *)
    have := round_step4 lpos{hr} lstop{hr} lpos{hr} lstop{hr} q{hr} nq_s{hr} act{hr} sn es j{hr}
              (measure ("_.[_]" lpos{hr}) ("_.[_]" lstop{hr}) q{hr} nq_s{hr} 4
               + bcnt ("_.[_]" lpos{hr}) ("_.[_]" lstop{hr}) j{hr}) _ hq hend _ hact _.
    - by smt().
    - by move=> k _.                                     (* no ghost lanes here: compare the lanes with themselves *)
    - done.
    move=> /= [#] h1 _ h3 _.
    rewrite h1 hqu hst hen h3 /=.                        (* the invariant holds for j + 1 ... *)
    by smt().                                            (* ... and j grows by one *)

  (* while: code before the first round loop *)
  wp. call Adrs.adrs_clone_terminates. (* ADRS: adrs_clone always terminates *)
  call Misc.copy_nbytes_terminates.    (* MISC: copy_nbytes always terminates *)

  while (true) (4 - j). (* the lane-clear loop: j counts up to 4 *)

  (* while: code in the lane-clear loop *)
  - move=> z. wp.

    while (true) (inc - w). (* the clear loop: w counts up to inc *)

    (* while: code in the clear loop *)
    - move=> z0. auto.
      move=> &hr [_ <-]. exact lt_incr. (* w grows by one, so the variant shrinks *)

    (* while: code before the clear loop *)
    auto. move=> &hr [_ <-] /= w0. split.
    - exact lt_stop.    (* the clear loop stops once its variant is <= 0 *)
    move=> _. by smt(). (* j grows by one, so the variant shrinks *)

  (* while: code before the lane-clear loop *)
  wp.

  while (true) (inc - i). (* the zero-fill loop: i counts up to inc *)

  (* while: code in the zero-fill loop *)
  - move=> z. auto.
    move=> &hr [_ <-]. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before the zero-fill loop *)
  wp.

  while (true) (inc - i). (* the copy-in loop: i counts up to inc *)

  (* while: code in the copy-in loop *)
  - move=> z. auto.
    move=> &hr [_ <-]. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before the copy-in loop *)
  wp.

  while (0 <= i <= spx_len /\ to_uint nq <= i /\ one = W32.one) (spx_len - i). (* the queue loop: queue the chains with start < stop *)

  (* while: code in the queue loop *)
  - move=> z. auto.
    move=> &hr [#] hi0 hi1 hnq -> hi <- /=.
    rewrite /SLH64.protect_32 w32_flagc. (* nq grows by at most one ... *)
    - move=> _. have := lt_lanes_modulus. have := lt_spx_len_lanes.
      by smt(W32.max_uintS).             (* ... without wrap-around, as nq <= i < spx_len *)
    by smt().

  (* while: code before the queue loop *)
  wp.

  while (true) (inc - i). (* the queue-init loop: i counts up to inc *)

  (* while: code in the queue-init loop *)
  - move=> z. auto.
    move=> &hr [_ <-]. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before the queue-init loop *)
  auto. move=> _ _ /= i0. split.
  - exact lt_stop.                                  (* the queue-init loop stops once its variant is <= 0 *)
  move=> _ en0 i1 nq0 queue0 st0. split.
  - move=> _. exact lt_stop.                        (* the queue loop stops once its variant is <= 0 *)
  move=> hi1 [#] hi10 hi11 hnq i2. split.
  - exact lt_stop.                                  (* the copy-in loop stops once its variant is <= 0 *)
  move=> _ i3. split.
  - exact lt_stop.                                  (* the zero-fill loop stops once its variant is <= 0 *)
  move=> _ j0 lpos0 lstop0. split.
  - exact lt_stop.                                  (* the lane-clear loop stops once its variant is <= 0 *)
  move=> _.
  have hqu : queue0.[to_uint (zeroextu64 nq0) <- W32.of_int spx_len].[to_uint nq0]
             = W32.of_int spx_len.                  (* the end-of-queue mark at nq <= spx_len *)
  - rewrite W2u32.to_uint_zeroextu64 Array_wots_lanes.set_eqiE //.
    have := lt_spx_len_lanes. have := W32.to_uint_cmp nq0. by smt().
  have hst : forall (a : W32.t Array_wots_lanes.t), a.[spx_len <- W32.zero].[spx_len] = W32.zero.
  - move=> a. rewrite Array_wots_lanes.set_eqiE //. (* the empty chain at spx_len *)
    have := lt_spx_len_lanes. have := ge0_spx_len. by smt().
  rewrite hqu !hst /=.
  split.
  - split.
    - by have := W32.to_uint_cmp nq0.
    by rewrite bcnt0.                               (* the first round invariant holds for j = 0 *)
  move=> act j lpos lstop q. split.
  - by smt().                                       (* the first round loop stops once its variant is <= 0 *)
  move=> hj [#] hj0 hj4 hq hact.
  have hj' : j = 4.
  - by smt().
  split.
  - rewrite /SLH64.protect_32 hq hact hj'. done.    (* the refill invariant holds *)
  move=> act0 lpos1 lstop1 q_s. split.
  - move=> [hqs hact0] hm. apply W32.to_uint_eq.    (* the refill loop stops once its measure is <= 0 *)
    rewrite hact0 W32.to_uint0. exact (measure_stop _ _ _ _ _ hqs hm).
  move=> _ _ i. exact lt_stop.                      (* the copy-out loop stops once its variant is <= 0 *)
qed.

(* (SHAKE) Termination: __wots_chains_refill_x4 always terminates. *)
lemma wots_chains_refill_x4_terminates : islossless M.__wots_chains_refill_x4.
proof.
  proc.                                            (* replace M.__wots_chains_refill_x4 by its body *)
  wp. call wots_chains_refill_x4_inner_terminates. (* WOTS: wots_chains_refill_x4 always terminates *)
  by auto.                                         (* only simple assignments remain *)
qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 6: wots_pkGen(SK.seed, PK.seed, ADRS): the WOTS+ public key,
   T_len of the len chain ends from the PRF-derived secret values.

   formosa-xmss: Correctness_WOTS.pkgen_correct (__wots_pkgen ~ WOTS.pkGen),
   with expand_seed_correct for the secret values and
   GenChainProof.gen_chain_correct for the chains. SLH-DSA has no L-tree:
   the end is one T_len call. *)

(* (SHAKE) Termination: wots_pkgen always terminates. *)
lemma wots_pkGen_inner_terminates : islossless M.wots_pkgen.
proof.
  proc.                                            (* replace M.wots_pkgen by its body *)
  wp. call Hash.T_len_terminates.                  (* HASH: T_len (the public key) always terminates *)
  wp. call Adrs.adrs_set_key_pair_addr_terminates. (* ADRS: set_key_pair_addr always terminates *)
  call Adrs.adrs_get_key_pair_addr_terminates.     (* ADRS: get_key_pair_addr always terminates *)
  call Adrs.adrs_set_type_and_clear_terminates.    (* ADRS: set_type_and_clear always terminates *)
  wp. call wots_chains_x4_terminates.              (* WOTS: the chains always terminate *)
  wp. call wots_sk_x4_terminates.                  (* WOTS: the secret values always terminate *)
  call Adrs.adrs_set_key_pair_addr_terminates.     (* ADRS: set_key_pair_addr always terminates *)
  call Adrs.adrs_get_key_pair_addr_terminates.     (* ADRS: get_key_pair_addr always terminates *)
  call Adrs.adrs_set_type_and_clear_terminates.    (* ADRS: set_type_and_clear always terminates *)
  call Adrs.adrs_clone_terminates.                 (* ADRS: adrs_clone always terminates *)
  by auto.                                         (* only simple assignments remain *)
qed.

(* (SHAKE) Termination: __wots_pkgen always terminates. *)
lemma wots_pkGen_terminates : islossless M.__wots_pkgen.
proof.
  proc.                                 (* replace M.__wots_pkgen by its body *)
  wp. call wots_pkGen_inner_terminates. (* WOTS: wots_pkgen always terminates *)
  by auto.                              (* only simple assignments remain *)
qed.

(* (SHAKE) Correctness: if __wots_pkgen terminates, its result is the one of
   the specification (partial correctness). *)
lemma wots_pkGen_correct (_sk_seed _pk_seed : bytes) (_a : adrs) :
  hoare [ M.__wots_pkgen :
       to_list skseed = _sk_seed
    /\ to_list pkseed = _pk_seed
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = wots_pkGen R.p _sk_seed _pk_seed _a ].
proof. admit. qed.

(* (SHAKE) Completeness: __wots_pkgen always terminates, with the result of
   the specification (total correctness: wots_pkGen_terminates and
   wots_pkGen_correct together). *)
lemma wots_pkGen_complete (_sk_seed _pk_seed : bytes) (_a : adrs) :
  phoare [ M.__wots_pkgen :
       to_list skseed = _sk_seed
    /\ to_list pkseed = _pk_seed
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = wots_pkGen R.p _sk_seed _pk_seed _a ] = 1%r.
proof.
  by conseq wots_pkGen_terminates (wots_pkGen_correct _sk_seed _pk_seed _a).
qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 7: wots_sign(M, SK.seed, PK.seed, ADRS): the len chain values,
   chain i advanced by the i-th digit of wots_digits M.

   formosa-xmss: Correctness_WOTS.wots_sign_seed_addr (__wots_sign ~
   WOTS.sign_seed): the closest one; the secret values come from the PRF as
   in SLH-DSA. *)

(* (SHAKE) Termination: wots_sign always terminates. *)
lemma wots_sign_inner_terminates : islossless M.wots_sign.
proof.
  proc.                                      (* replace M.wots_sign by its body *)
  wp. call wots_chains_refill_x4_terminates. (* WOTS: the chains, with refill, always terminate *)

  while (true) (spx_len - j). (* the start loop: j counts up to len *)

  (* while: code in the start loop *)
  - move=> z. auto.
    move=> &hr [_ <-]. exact lt_incr. (* j grows by one, so the variant shrinks *)

  (* while: code before the start loop *)
  wp. call wots_sk_x4_terminates.               (* WOTS: the secret values always terminate *)
  call Adrs.adrs_set_key_pair_addr_terminates.  (* ADRS: set_key_pair_addr always terminates *)
  call Adrs.adrs_get_key_pair_addr_terminates.  (* ADRS: get_key_pair_addr always terminates *)
  call Adrs.adrs_set_type_and_clear_terminates. (* ADRS: set_type_and_clear always terminates *)
  call Adrs.adrs_clone_terminates.              (* ADRS: adrs_clone always terminates *)
  call Encoding.wots_digits_terminates.         (* ENCODING: the chain lengths always terminate *)
  auto. move=> _ _ j0.
  exact lt_stop.                                (* the start loop stops once its variant is <= 0 *)
qed.

(* (SHAKE) Termination: __wots_sign always terminates. *)
lemma wots_sign_terminates : islossless M.__wots_sign.
proof.
  proc.                                (* replace M.__wots_sign by its body *)
  wp. call wots_sign_inner_terminates. (* WOTS: wots_sign always terminates *)
  by auto.                             (* only simple assignments remain *)
qed.

(* (SHAKE) Correctness: if __wots_sign terminates, its result is the one of
   the specification (partial correctness). *)
lemma wots_sign_correct (_m _sk_seed _pk_seed : bytes) (_a : adrs) :
  hoare [ M.__wots_sign :
       to_list m = _m
    /\ to_list skseed = _sk_seed
    /\ to_list pkseed = _pk_seed
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = wots_sign R.p _m _sk_seed _pk_seed _a ].
proof. admit. qed.

(* (SHAKE) Completeness: __wots_sign always terminates, with the result of
   the specification (total correctness: wots_sign_terminates and
   wots_sign_correct together). *)
lemma wots_sign_complete (_m _sk_seed _pk_seed : bytes) (_a : adrs) :
  phoare [ M.__wots_sign :
       to_list m = _m
    /\ to_list skseed = _sk_seed
    /\ to_list pkseed = _pk_seed
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = wots_sign R.p _m _sk_seed _pk_seed _a ] = 1%r.
proof.
  by conseq wots_sign_terminates (wots_sign_correct _m _sk_seed _pk_seed _a).
qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 8: wots_pkFromSig(sig, M, PK.seed, ADRS): the WOTS+ public key
   from a signature, each chain completed to w - 1 steps, then T_len.

   formosa-xmss: Correctness_WOTS.pk_from_sig_correct (__wots_pk_from_sig ~
   WOTS.pkFromSig); the signature is an array here, not a pointer into
   memory as there. *)

(* (SHAKE) Termination: wots_pkfromsig always terminates. *)
lemma wots_pkFromSig_inner_terminates : islossless M.wots_pkfromsig.
proof.
  proc.                                            (* replace M.wots_pkfromsig by its body *)
  wp. call Hash.T_len_terminates.                  (* HASH: T_len (the public key) always terminates *)
  wp. call Adrs.adrs_set_key_pair_addr_terminates. (* ADRS: set_key_pair_addr always terminates *)
  call Adrs.adrs_get_key_pair_addr_terminates.     (* ADRS: get_key_pair_addr always terminates *)
  call Adrs.adrs_set_type_and_clear_terminates.    (* ADRS: set_type_and_clear always terminates *)
  call Adrs.adrs_clone_terminates.                 (* ADRS: adrs_clone always terminates *)
  wp. call wots_chains_refill_x4_terminates.       (* WOTS: the chains, with refill, always terminate *)

  while (true) (spx_len - j). (* the stop loop: j counts up to len *)

  (* while: code in the stop loop *)
  - move=> z. auto.
    move=> &hr [_ <-]. exact lt_incr. (* j grows by one, so the variant shrinks *)

  (* while: code before the stop loop *)
  wp.

  while (true) (wots_sig - j). (* the signature copy loop: j counts up to len * n *)

  (* while: code in the signature copy loop *)
  - move=> z. auto.
    move=> &hr [_ <-]. exact lt_incr. (* j grows by one, so the variant shrinks *)

  (* while: code before the signature copy loop *)
  wp. call Encoding.wots_digits_terminates. (* ENCODING: the chain lengths always terminate *)
  auto. move=> _ _ j0. split.
  - exact lt_stop.                          (* the signature copy loop stops once its variant is <= 0 *)
  move=> _ j1.
  exact lt_stop.                            (* the stop loop stops once its variant is <= 0 *)
qed.

(* (SHAKE) Termination: __wots_pkfromsig always terminates. *)
lemma wots_pkFromSig_terminates : islossless M.__wots_pkfromsig.
proof.
  proc.                                     (* replace M.__wots_pkfromsig by its body *)
  wp. call wots_pkFromSig_inner_terminates. (* WOTS: wots_pkfromsig always terminates *)
  by auto.                                  (* only simple assignments remain *)
qed.

(* (SHAKE) Correctness: if __wots_pkfromsig terminates, its result is the one
   of the specification (partial correctness). *)
lemma wots_pkFromSig_correct (_sig _m _pk_seed : bytes) (_a : adrs) :
  hoare [ M.__wots_pkfromsig :
       to_list sig_wots = _sig
    /\ to_list m = _m
    /\ to_list pkseed = _pk_seed
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = wots_pkFromSig R.p _sig _m _pk_seed _a ].
proof. admit. qed.

(* (SHAKE) Completeness: __wots_pkfromsig always terminates, with the result
   of the specification (total correctness: wots_pkFromSig_terminates and
   wots_pkFromSig_correct together). *)
lemma wots_pkFromSig_complete (_sig _m _pk_seed : bytes) (_a : adrs) :
  phoare [ M.__wots_pkfromsig :
       to_list sig_wots = _sig
    /\ to_list m = _m
    /\ to_list pkseed = _pk_seed
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = wots_pkFromSig R.p _sig _m _pk_seed _a ] = 1%r.
proof.
  by conseq wots_pkFromSig_terminates (wots_pkFromSig_correct _sig _m _pk_seed _a).
qed.

end WotsShakeT.

(* ==================================================================== *)
(* Wots, for the SHA2 parameter sets with n = 16 (SLH-DSA-SHA2-128s/f). *)
abstract theory WotsSha2sT.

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
(* The procedures below the three WOTS+ algorithms: the secret values of
   the chains (wots_sk_x8) and the chains themselves (wots_chains_x8 for
   wots_pkGen, wots_chains_refill_x8 for wots_sign and wots_pkFromSig), 8
   lanes at a time. They are supporting lemmas only: no specification
   function. *)

(* (SHA2-128) Termination: wots_sk_x8 always terminates. *)
lemma wots_sk_x8_inner_terminates : islossless M.wots_sk_x8.
proof.
  proc. (* replace M.wots_sk_x8 by its body *)

  while (true) (inc - i). (* the copy loop: i counts up to inc *)

  (* while: code in the copy loop *)
  - move=> z. auto.
    move=> &hr [_ <-]. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before the copy loop *)
  wp.

  while (true) (to_uint (W64.of_int ((35 + 7) %/ 8 * 8 %/ 8)) - to_uint batch). (* the batch loop: 8 chains at a time *)

  (* while: code in the batch loop *)
  - move=> z.
    wp. call Hash.f_x8_terminates.                    (* HASH: F_x8 (the PRF of 8 chains) always terminates *)
    wp. call Adrs.adrsc_x8_set_chain_addr_terminates. (* ADRS: adrsc_x8_set_chain_addr always terminates *)
    auto. move=> &hr [h <-]. exact (ult_incr _ _ h).  (* batch grows by one, so the variant shrinks *)

  (* while: code before the batch loop *)
  wp. call Adrs.adrsc_x8_terminates.          (* ADRS: adrsc_x8 always terminates *)
  call Hash.sha256_x8_state_cache_terminates. (* SHA-256: the 8-way state cache always terminates *)

  while (true) (8 - j). (* the seed loop: j counts up to 8 *)

  (* while: code in the seed loop *)
  - move=> z.
    wp. call Misc.copy_nbytes_terminates.   (* MISC: copy_nbytes always terminates *)
    auto. move=> &hr [_ <-]. exact lt_incr. (* j grows by one, so the variant shrinks *)

  (* while: code before the seed loop *)
  auto. move=> _ _ j0. split.
  - exact lt_stop.      (* the seed loop stops once its variant is <= 0 *)
  move=> _ b0. split.
  - by apply ult_stopc. (* the batch loop stops once its variant is <= 0 *)
  move=> _ i0.
  exact lt_stop.        (* the copy loop stops once its variant is <= 0 *)
qed.

(* (SHA2-128) Termination: __wots_sk_x8 always terminates. *)
lemma wots_sk_x8_terminates : islossless M.__wots_sk_x8.
proof.
  proc.                                 (* replace M.__wots_sk_x8 by its body *)
  wp. call wots_sk_x8_inner_terminates. (* WOTS: wots_sk_x8 always terminates *)
  by auto.                              (* only simple assignments remain *)
qed.

(* (SHA2-128) Termination: wots_chains_x8 always terminates. *)
lemma wots_chains_x8_inner_terminates : islossless M.wots_chains_x8.
proof.
  proc. (* replace M.wots_chains_x8 by its body *)

  while (true) (inc - i). (* the copy-out loop: i counts up to inc *)

  (* while: code in the copy-out loop *)
  - move=> z. auto.
    move=> &hr [_ <-]. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before the copy-out loop *)
  wp.

  while (true) (to_uint (W64.of_int ((35 + 7) %/ 8 * 8 %/ 8)) - to_uint batch). (* the batch loop: 8 chains at a time *)

  (* while: code in the batch loop *)
  - move=> z. wp.

    while (true) (15 - to_uint pos). (* the step loop: pos counts up to w - 1 = 15 *)

    (* while: code in the step loop *)
    - move=> z0.
      wp. call Hash.f_x8_io_terminates.                (* HASH: F_x8 (one step of 8 chains) always terminates *)
      wp. call Adrs.adrsc_x8_set_hash_addr_terminates. (* ADRS: adrsc_x8_set_hash_addr always terminates *)
      auto. move=> &hr [h <-].
      by apply (ult_incrc32 _ 15 _ h).                 (* pos grows by one, so the variant shrinks *)

    (* while: code before the step loop *)
    wp. call Adrs.adrsc_x8_set_chain_addr_terminates. (* ADRS: adrsc_x8_set_chain_addr always terminates *)
    auto. move=> &hr [h <-] p0. split.
    - by apply ult_stopc32.                           (* the step loop stops once its variant is <= 0 *)
    move=> _. exact (ult_incr _ _ h).                 (* batch grows by one, so the batch variant shrinks *)

  (* while: code before the batch loop *)
  wp. call Adrs.adrsc_x8_terminates.          (* ADRS: adrsc_x8 always terminates *)
  call Hash.sha256_x8_state_cache_terminates. (* SHA-256: the 8-way state cache always terminates *)

  while (true) (inc - i). (* the zero-fill loop: i counts up to inc *)

  (* while: code in the zero-fill loop *)
  - move=> z. auto.
    move=> &hr [_ <-]. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before the zero-fill loop *)
  wp.

  while (true) (inc - i). (* the copy-in loop: i counts up to inc *)

  (* while: code in the copy-in loop *)
  - move=> z. auto.
    move=> &hr [_ <-]. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before the copy-in loop *)
  auto. move=> _ _ /= i0. split.
  - exact lt_stop.      (* the copy-in loop stops once its variant is <= 0 *)
  move=> _ i1. split.
  - exact lt_stop.      (* the zero-fill loop stops once its variant is <= 0 *)
  move=> _ b0. split.
  - by apply ult_stopc. (* the batch loop stops once its variant is <= 0 *)
  move=> _ i2.
  exact lt_stop.        (* the copy-out loop stops once its variant is <= 0 *)
qed.

(* (SHA2-128) Termination: __wots_chains_x8 always terminates. *)
lemma wots_chains_x8_terminates : islossless M.__wots_chains_x8.
proof.
  proc.                                     (* replace M.__wots_chains_x8 by its body *)
  wp. call wots_chains_x8_inner_terminates. (* WOTS: wots_chains_x8 always terminates *)
  by auto.                                  (* only simple assignments remain *)
qed.

(* At the end of the queue (q = nq) the next chain is the empty chain at
   index 35 = len: start and stop 0. *)
lemma queue_end (queue st en : W32.t Array36.t) (q nq : W32.t) :
  to_uint q <= to_uint nq =>
  queue.[to_uint nq] = W32.of_int 35 =>
  st.[35] = W32.zero => en.[35] = W32.zero =>
  ! (q \ult nq) =>
  to_uint st.[to_uint queue.[to_uint q]] = 0 /\ to_uint en.[to_uint queue.[to_uint q]] = 0.
proof.
  move=> hq hqu hst hen. rewrite W32.ultE. move=> hlt.
  have -> : q = nq.                (* q <= nq and not q < nq *)
  - apply W32.to_uint_eq. by smt().
  rewrite hqu W32.of_uintK /=.     (* the queue holds 35 there *)
  by rewrite hst hen W32.to_uint0. (* and chain 35 is empty *)
qed.

(* (SHA2-128) Termination: wots_chains_refill_x8 always terminates. *)
lemma wots_chains_refill_x8_inner_terminates : islossless M.wots_chains_refill_x8.
proof.
  proc. (* replace M.wots_chains_refill_x8 by its body *)

  while (true) (inc - i). (* the copy-out loop: i counts up to inc *)

  (* while: code in the copy-out loop *)
  - move=> z. auto.
    move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before the copy-out loop *)
  wp.

  while (to_uint q_s <= to_uint nq_s /\ queue.[to_uint nq_s] = W32.of_int 35
         /\ st.[35] = W32.zero /\ en.[35] = W32.zero
         /\ to_uint act = bcnt ("_.[_]" lpos) ("_.[_]" lstop) 8)
        (measure ("_.[_]" lpos) ("_.[_]" lstop) q_s nq_s 8). (* the refill loop: one hash step per round, while a lane is busy *)

  (* while: code in the refill loop *)
  - move=> z.
    exists* lpos, lstop, q_s. elim* => lp0 ls0 q0. (* the lanes and queue head at the start of the round *)
    wp.

    while (0 <= j <= 8 /\ nq = nq_s /\ to_uint q <= to_uint nq_s
           /\ queue.[to_uint nq_s] = W32.of_int 35
           /\ st.[35] = W32.zero /\ en.[35] = W32.zero /\ one = W32.one
           /\ (forall k, j <= k < 8 => lpos.[k] = lp0.[k] /\ lstop.[k] = ls0.[k])
           /\ to_uint act = bcnt ("_.[_]" lpos) ("_.[_]" lstop) j
           /\ measure ("_.[_]" lpos) ("_.[_]" lstop) q nq_s 8 + bcnt ("_.[_]" lp0) ("_.[_]" ls0) j
              <= measure ("_.[_]" lp0) ("_.[_]" ls0) q0 nq_s 8)
          (8 - j). (* the round loop: step or refill each lane j *)

    (* while: code in the round loop *)
    - move=> z0.
      wp.

      while (true) (inc - w). (* the load loop: w counts up to inc *)

      (* while: code in the load loop *)
      - move=> z1. auto.
        move=> &hr [_ <-]. exact lt_incr. (* w grows by one, so the variant shrinks *)

      (* while: code before the load loop *)
      wp.

      while (true) (inc - w). (* the store loop: w counts up to inc *)

      (* while: code in the store loop *)
      - move=> z1. auto.
        move=> &hr [_ <-]. exact lt_incr. (* w grows by one, so the variant shrinks *)

      (* while: code before the store loop *)
      auto. move=> &hr [#] hj0 hj4 -> hq hqu hst hen -> hk hact hm hj <- /=.
      rewrite /SLH64.protect_32 neq01 and01 /=.            (* the flags as conditions *)
      rewrite /SLH64.protect_32 !W2u32.to_uint_zeroextu64. (* the queue lookups as indices *)
      move=> w0. split.
      - exact lt_stop.                                     (* the store loop stops once its variant is <= 0 *)
      move=> _ w1. split.
      - exact lt_stop.                                     (* the load loop stops once its variant is <= 0 *)
      move=> _.
      have hend := queue_end queue{hr} st{hr} en{hr} q{hr} nq_s{hr} hq hqu hst hen.
      move: hend.
      move: (st{hr}.[to_uint queue{hr}.[to_uint q{hr}]]) (en{hr}.[to_uint queue{hr}.[to_uint q{hr}]]).
      move=> sn es hend.                                   (* the next chain in the queue: start sn, stop es *)
      have := round_step8 lpos{hr} lstop{hr} lp0 ls0 q{hr} nq_s{hr} act{hr} sn es j{hr}
                (measure ("_.[_]" lp0) ("_.[_]" ls0) q0 nq_s{hr} 8) _ hq hend hk hact hm.
      - by smt().
      move=> /= [#] h1 h2 h3 h4.
      rewrite h1 hqu hst hen h3 h4 /=.                     (* the round invariant holds for j + 1 ... *)
      by smt().                                            (* ... and j grows by one *)

    (* while: code before the round loop *)
    wp. call Hash.f_x8_io_terminates. (* HASH: F_x8 (one step of 8 chains) always terminates *)

    while (true) (8 - j). (* the tweak loop: j counts up to 8 *)

    (* while: code in the tweak loop *)
    - move=> z0. auto.
      move=> &hr [_ <-]. exact lt_incr. (* j grows by one, so the variant shrinks *)

    (* while: code before the tweak loop *)
    auto. move=> &hr [#] <- <- <- hq hqu hst hen hact hnz <- j0. split.
    - exact lt_stop.                                    (* the tweak loop stops once its variant is <= 0 *)
    move=> _.
    have hpos : 0 < bcnt ("_.[_]" lp0) ("_.[_]" ls0) 8. (* a lane is busy, as act <> 0 *)
    - rewrite -hact.
      have : to_uint act{hr} <> 0.
      - apply/negP. move=> h0. apply hnz. apply W32.to_uint_eq. by rewrite h0 W32.to_uint0.
      have := W32.to_uint_cmp act{hr}. by smt().
    split.
    - rewrite !bcnt0 /=. by rewrite hq hqu hst hen.     (* the round invariant holds for j = 0 *)
    move=> act0 j1 lpos0 lstop0 q1. split.
    - by smt().                                         (* the round loop stops once its variant is <= 0 *)
    move=> hj1 [#] hj10 hj14 hq1 _ _ _ _ hact0 hm0.
    have hj4 : j1 = 8.
    - by smt().
    move: hact0 hm0. rewrite hj4. move=> hact0 hm0.
    rewrite /SLH64.protect_32 hq1 hqu hst hen hact0 /=.
    by smt().                                           (* the measure dropped by the busy lanes, at least 1 *)

  (* while: code before the refill loop *)
  wp.

  while (0 <= j <= 8 /\ nq = nq_s /\ to_uint q <= to_uint nq_s
         /\ queue.[to_uint nq_s] = W32.of_int 35
         /\ st.[35] = W32.zero /\ en.[35] = W32.zero /\ one = W32.one
         /\ to_uint act = bcnt ("_.[_]" lpos) ("_.[_]" lstop) j)
        (8 - j). (* the first round loop: fill the lanes from the queue *)

  (* while: code in the first round loop *)
  - move=> z0.
    wp.

    while (true) (inc - w). (* the load loop: w counts up to inc *)

    (* while: code in the load loop *)
    - move=> z1. auto.
      move=> &hr [_ <-]. exact lt_incr. (* w grows by one, so the variant shrinks *)

    (* while: code before the load loop *)
    wp.

    while (true) (inc - w). (* the store loop: w counts up to inc *)

    (* while: code in the store loop *)
    - move=> z1. auto.
      move=> &hr [_ <-]. exact lt_incr. (* w grows by one, so the variant shrinks *)

    (* while: code before the store loop *)
    auto. move=> &hr [#] hj0 hj4 -> hq hqu hst hen -> hact hj <- /=.
    rewrite /SLH64.protect_32 neq01 and01 /=.            (* the flags as conditions *)
    rewrite /SLH64.protect_32 !W2u32.to_uint_zeroextu64. (* the queue lookups as indices *)
    move=> w0. split.
    - exact lt_stop.                                     (* the store loop stops once its variant is <= 0 *)
    move=> _ w1. split.
    - exact lt_stop.                                     (* the load loop stops once its variant is <= 0 *)
    move=> _.
    have hend := queue_end queue{hr} st{hr} en{hr} q{hr} nq_s{hr} hq hqu hst hen.
    move: hend.
    move: (st{hr}.[to_uint queue{hr}.[to_uint q{hr}]]) (en{hr}.[to_uint queue{hr}.[to_uint q{hr}]]).
    move=> sn es hend.                                   (* the next chain in the queue: start sn, stop es *)
    have := round_step8 lpos{hr} lstop{hr} lpos{hr} lstop{hr} q{hr} nq_s{hr} act{hr} sn es j{hr}
              (measure ("_.[_]" lpos{hr}) ("_.[_]" lstop{hr}) q{hr} nq_s{hr} 8
               + bcnt ("_.[_]" lpos{hr}) ("_.[_]" lstop{hr}) j{hr}) _ hq hend _ hact _.
    - by smt().
    - by move=> k _.                                     (* no ghost lanes here: compare the lanes with themselves *)
    - done.
    move=> /= [#] h1 _ h3 _.
    rewrite h1 hqu hst hen h3 /=.                        (* the invariant holds for j + 1 ... *)
    by smt().                                            (* ... and j grows by one *)

  (* while: code before the first round loop *)
  wp. call Adrs.adrsc_x8_terminates.          (* ADRS: adrsc_x8 always terminates *)
  call Hash.sha256_x8_state_cache_terminates. (* SHA-256: the 8-way state cache always terminates *)

  while (true) (8 - j). (* the lane-clear loop: j counts up to 8 *)

  (* while: code in the lane-clear loop *)
  - move=> z. wp.

    while (true) (inc - w). (* the clear loop: w counts up to inc *)

    (* while: code in the clear loop *)
    - move=> z0. auto.
      move=> &hr [_ <-]. exact lt_incr. (* w grows by one, so the variant shrinks *)

    (* while: code before the clear loop *)
    auto. move=> &hr [_ <-] /= w0. split.
    - exact lt_stop.    (* the clear loop stops once its variant is <= 0 *)
    move=> _. by smt(). (* j grows by one, so the variant shrinks *)

  (* while: code before the lane-clear loop *)
  wp.

  while (true) (inc - i). (* the zero-fill loop: i counts up to inc *)

  (* while: code in the zero-fill loop *)
  - move=> z. auto.
    move=> &hr [_ <-]. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before the zero-fill loop *)
  wp.

  while (true) (inc - i). (* the copy-in loop: i counts up to inc *)

  (* while: code in the copy-in loop *)
  - move=> z. auto.
    move=> &hr [_ <-]. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before the copy-in loop *)
  wp.

  while (0 <= i <= 35 /\ to_uint nq <= i /\ one = W32.one) (35 - i). (* the queue loop: queue the chains with start < stop *)

  (* while: code in the queue loop *)
  - move=> z. auto.
    move=> &hr [#] hi0 hi1 hnq -> hi <- /=.
    rewrite /SLH64.protect_32 w32_flagc. (* nq grows by at most one ... *)
    - move=> _.
      by smt(W32.max_uintS).             (* ... without wrap-around, as nq <= i < 35 *)
    by smt().

  (* while: code before the queue loop *)
  wp.

  while (true) (inc - i). (* the queue-init loop: i counts up to inc *)

  (* while: code in the queue-init loop *)
  - move=> z. auto.
    move=> &hr [_ <-]. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before the queue-init loop *)
  auto. move=> _ _ /= i0. split.
  - exact lt_stop.                               (* the queue-init loop stops once its variant is <= 0 *)
  move=> _ i1 nq0 queue0. split.
  - move=> _. exact lt_stop.                     (* the queue loop stops once its variant is <= 0 *)
  move=> hi1 [#] hi10 hi11 hnq i2. split.
  - exact lt_stop.                               (* the copy-in loop stops once its variant is <= 0 *)
  move=> _ i3. split.
  - exact lt_stop.                               (* the zero-fill loop stops once its variant is <= 0 *)
  move=> _ j0 lpos0 lstop0. split.
  - exact lt_stop.                               (* the lane-clear loop stops once its variant is <= 0 *)
  move=> _.
  have hqu : queue0.[to_uint (zeroextu64 nq0) <- W32.of_int 35].[to_uint nq0]
             = W32.of_int 35.                    (* the end-of-queue mark at nq <= 35 *)
  - rewrite W2u32.to_uint_zeroextu64 Array36.set_eqiE //.
    have := W32.to_uint_cmp nq0. by smt().
  rewrite hqu /=.                                (* the empty chain at 35 is already simplified *)
  split.
  - split.
    - by have := W32.to_uint_cmp nq0.
    by rewrite bcnt0.                            (* the first round invariant holds for j = 0 *)
  move=> act j lpos lstop q. split.
  - by smt().                                    (* the first round loop stops once its variant is <= 0 *)
  move=> hj [#] hj0 hj4 hq hact.
  have hj' : j = 8.
  - by smt().
  split.
  - rewrite /SLH64.protect_32 hq hact hj'. done. (* the refill invariant holds *)
  move=> act0 lpos1 lstop1 q_s. split.
  - move=> [hqs hact0] hm. apply W32.to_uint_eq. (* the refill loop stops once its measure is <= 0 *)
    rewrite hact0 W32.to_uint0. exact (measure_stop _ _ _ _ _ hqs hm).
  move=> _ _ i. exact lt_stop.                   (* the copy-out loop stops once its variant is <= 0 *)
qed.

(* (SHA2-128) Termination: __wots_chains_refill_x8 always terminates. *)
lemma wots_chains_refill_x8_terminates : islossless M.__wots_chains_refill_x8.
proof.
  proc.                                            (* replace M.__wots_chains_refill_x8 by its body *)
  wp. call wots_chains_refill_x8_inner_terminates. (* WOTS: wots_chains_refill_x8 always terminates *)
  by auto.                                         (* only simple assignments remain *)
qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 6: wots_pkGen(SK.seed, PK.seed, ADRS): the WOTS+ public key,
   T_len of the len chain ends from the PRF-derived secret values.

   formosa-xmss: Correctness_WOTS.pkgen_correct (__wots_pkgen ~ WOTS.pkGen),
   with expand_seed_correct for the secret values and
   GenChainProof.gen_chain_correct for the chains. SLH-DSA has no L-tree:
   the end is one T_len call. *)

(* (SHA2-128) Termination: wots_pkgen always terminates. *)
lemma wots_pkGen_inner_terminates : islossless M.wots_pkgen.
proof.
  proc.                                            (* replace M.wots_pkgen by its body *)
  wp. call Hash.T_len_terminates.                  (* HASH: T_len (the public key) always terminates *)
  wp. call Adrs.adrs_set_key_pair_addr_terminates. (* ADRS: set_key_pair_addr always terminates *)
  call Adrs.adrs_get_key_pair_addr_terminates.     (* ADRS: get_key_pair_addr always terminates *)
  call Adrs.adrs_set_type_and_clear_terminates.    (* ADRS: set_type_and_clear always terminates *)
  wp. call wots_chains_x8_terminates.              (* WOTS: the chains always terminate *)
  wp. call wots_sk_x8_terminates.                  (* WOTS: the secret values always terminate *)
  call Adrs.adrs_set_key_pair_addr_terminates.     (* ADRS: set_key_pair_addr always terminates *)
  call Adrs.adrs_get_key_pair_addr_terminates.     (* ADRS: get_key_pair_addr always terminates *)
  call Adrs.adrs_set_type_and_clear_terminates.    (* ADRS: set_type_and_clear always terminates *)
  call Adrs.adrs_clone_terminates.                 (* ADRS: adrs_clone always terminates *)
  by auto.                                         (* only simple assignments remain *)
qed.

(* (SHA2-128) Termination: __wots_pkgen always terminates. *)
lemma wots_pkGen_terminates : islossless M.__wots_pkgen.
proof.
  proc.                                 (* replace M.__wots_pkgen by its body *)
  wp. call wots_pkGen_inner_terminates. (* WOTS: wots_pkgen always terminates *)
  by auto.                              (* only simple assignments remain *)
qed.

(* (SHA2-128) Correctness: if __wots_pkgen terminates, its result is the one
   of the specification (partial correctness). *)
lemma wots_pkGen_correct (_sk_seed _pk_seed : bytes) (_a : adrs) :
  hoare [ M.__wots_pkgen :
       to_list skseed = _sk_seed
    /\ cache_ok _pk_seed cache_single
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = wots_pkGen R.p _sk_seed _pk_seed _a ].
proof. admit. qed.

(* (SHA2-128) Completeness: __wots_pkgen always terminates, with the result
   of the specification (total correctness: wots_pkGen_terminates and
   wots_pkGen_correct together). *)
lemma wots_pkGen_complete (_sk_seed _pk_seed : bytes) (_a : adrs) :
  phoare [ M.__wots_pkgen :
       to_list skseed = _sk_seed
    /\ cache_ok _pk_seed cache_single
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = wots_pkGen R.p _sk_seed _pk_seed _a ] = 1%r.
proof.
  by conseq wots_pkGen_terminates (wots_pkGen_correct _sk_seed _pk_seed _a).
qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 7: wots_sign(M, SK.seed, PK.seed, ADRS): the len chain values,
   chain i advanced by the i-th digit of wots_digits M.

   formosa-xmss: Correctness_WOTS.wots_sign_seed_addr (__wots_sign ~
   WOTS.sign_seed): the closest one; the secret values come from the PRF as
   in SLH-DSA. *)

(* (SHA2-128) Termination: wots_sign always terminates. *)
lemma wots_sign_inner_terminates : islossless M.wots_sign.
proof.
  proc.                                      (* replace M.wots_sign by its body *)
  wp. call wots_chains_refill_x8_terminates. (* WOTS: the chains, with refill, always terminate *)

  while (true) (35 - j). (* the start loop: j counts up to len *)

  (* while: code in the start loop *)
  - move=> z. auto.
    move=> &hr [_ <-]. exact lt_incr. (* j grows by one, so the variant shrinks *)

  (* while: code before the start loop *)
  wp. call wots_sk_x8_terminates.               (* WOTS: the secret values always terminate *)
  call Adrs.adrs_set_key_pair_addr_terminates.  (* ADRS: set_key_pair_addr always terminates *)
  call Adrs.adrs_get_key_pair_addr_terminates.  (* ADRS: get_key_pair_addr always terminates *)
  call Adrs.adrs_set_type_and_clear_terminates. (* ADRS: set_type_and_clear always terminates *)
  call Adrs.adrs_clone_terminates.              (* ADRS: adrs_clone always terminates *)
  call Encoding.wots_digits_terminates.         (* ENCODING: the chain lengths always terminate *)
  auto. move=> _ _ j0.
  exact lt_stop.                                (* the start loop stops once its variant is <= 0 *)
qed.

(* (SHA2-128) Termination: __wots_sign always terminates. *)
lemma wots_sign_terminates : islossless M.__wots_sign.
proof.
  proc.                                (* replace M.__wots_sign by its body *)
  wp. call wots_sign_inner_terminates. (* WOTS: wots_sign always terminates *)
  by auto.                             (* only simple assignments remain *)
qed.

(* (SHA2-128) Correctness: if __wots_sign terminates, its result is the one
   of the specification (partial correctness). *)
lemma wots_sign_correct (_m _sk_seed _pk_seed : bytes) (_a : adrs) :
  hoare [ M.__wots_sign :
       to_list m = _m
    /\ to_list skseed = _sk_seed
    /\ cache_ok _pk_seed cache_single
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = wots_sign R.p _m _sk_seed _pk_seed _a ].
proof. admit. qed.

(* (SHA2-128) Completeness: __wots_sign always terminates, with the result of
   the specification (total correctness: wots_sign_terminates and
   wots_sign_correct together). *)
lemma wots_sign_complete (_m _sk_seed _pk_seed : bytes) (_a : adrs) :
  phoare [ M.__wots_sign :
       to_list m = _m
    /\ to_list skseed = _sk_seed
    /\ cache_ok _pk_seed cache_single
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = wots_sign R.p _m _sk_seed _pk_seed _a ] = 1%r.
proof.
  by conseq wots_sign_terminates (wots_sign_correct _m _sk_seed _pk_seed _a).
qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 8: wots_pkFromSig(sig, M, PK.seed, ADRS): the WOTS+ public key
   from a signature, each chain completed to w - 1 steps, then T_len.

   formosa-xmss: Correctness_WOTS.pk_from_sig_correct (__wots_pk_from_sig ~
   WOTS.pkFromSig); the signature is an array here, not a pointer into
   memory as there. *)

(* (SHA2-128) Termination: wots_pkfromsig always terminates. *)
lemma wots_pkFromSig_inner_terminates : islossless M.wots_pkfromsig.
proof.
  proc.                                            (* replace M.wots_pkfromsig by its body *)
  wp. call Hash.T_len_terminates.                  (* HASH: T_len (the public key) always terminates *)
  wp. call Adrs.adrs_set_key_pair_addr_terminates. (* ADRS: set_key_pair_addr always terminates *)
  call Adrs.adrs_get_key_pair_addr_terminates.     (* ADRS: get_key_pair_addr always terminates *)
  call Adrs.adrs_set_type_and_clear_terminates.    (* ADRS: set_type_and_clear always terminates *)
  call Adrs.adrs_clone_terminates.                 (* ADRS: adrs_clone always terminates *)
  wp. call wots_chains_refill_x8_terminates.       (* WOTS: the chains, with refill, always terminate *)

  while (true) (35 - j). (* the stop loop: j counts up to len *)

  (* while: code in the stop loop *)
  - move=> z. auto.
    move=> &hr [_ <-]. exact lt_incr. (* j grows by one, so the variant shrinks *)

  (* while: code before the stop loop *)
  wp.

  while (true) (560 - j). (* the signature copy loop: j counts up to len * n *)

  (* while: code in the signature copy loop *)
  - move=> z. auto.
    move=> &hr [_ <-]. exact lt_incr. (* j grows by one, so the variant shrinks *)

  (* while: code before the signature copy loop *)
  wp. call Encoding.wots_digits_terminates. (* ENCODING: the chain lengths always terminate *)
  auto. move=> _ _ j0. split.
  - exact lt_stop.                          (* the signature copy loop stops once its variant is <= 0 *)
  move=> _ j1.
  exact lt_stop.                            (* the stop loop stops once its variant is <= 0 *)
qed.

(* (SHA2-128) Termination: __wots_pkfromsig always terminates. *)
lemma wots_pkFromSig_terminates : islossless M.__wots_pkfromsig.
proof.
  proc.                                     (* replace M.__wots_pkfromsig by its body *)
  wp. call wots_pkFromSig_inner_terminates. (* WOTS: wots_pkfromsig always terminates *)
  by auto.                                  (* only simple assignments remain *)
qed.

(* (SHA2-128) Correctness: if __wots_pkfromsig terminates, its result is the
   one of the specification (partial correctness). *)
lemma wots_pkFromSig_correct (_sig _m _pk_seed : bytes) (_a : adrs) :
  hoare [ M.__wots_pkfromsig :
       to_list sig_wots = _sig
    /\ to_list m = _m
    /\ cache_ok _pk_seed cache_single
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = wots_pkFromSig R.p _sig _m _pk_seed _a ].
proof. admit. qed.

(* (SHA2-128) Completeness: __wots_pkfromsig always terminates, with the
   result of the specification (total correctness: wots_pkFromSig_terminates
   and wots_pkFromSig_correct together). *)
lemma wots_pkFromSig_complete (_sig _m _pk_seed : bytes) (_a : adrs) :
  phoare [ M.__wots_pkfromsig :
       to_list sig_wots = _sig
    /\ to_list m = _m
    /\ cache_ok _pk_seed cache_single
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = wots_pkFromSig R.p _sig _m _pk_seed _a ] = 1%r.
proof.
  by conseq wots_pkFromSig_terminates (wots_pkFromSig_correct _sig _m _pk_seed _a).
qed.

end WotsSha2sT.

(* ==================================================================== *)
(* Wots, for the SHA2 parameter sets with n = 24 and 32 (SLH-DSA-
   SHA2-192s/f, -256s/f). *)
abstract theory WotsSha2lT.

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
(* The procedures below the three WOTS+ algorithms: the secret values of
   the chains (wots_sk_x8) and the chains themselves (wots_chains_x8 for
   wots_pkGen, wots_chains_refill_x8 for wots_sign and wots_pkFromSig), 8
   lanes at a time. They are supporting lemmas only: no specification
   function. *)

(* (SHA2-192/256) Termination: wots_sk_x8 always terminates. *)
lemma wots_sk_x8_inner_terminates : islossless M.wots_sk_x8.
proof.
  proc. (* replace M.wots_sk_x8 by its body *)

  while (true) (inc - i). (* the copy loop: i counts up to inc *)

  (* while: code in the copy loop *)
  - move=> z. auto.
    move=> &hr [_ <-]. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before the copy loop *)
  wp.

  while (true) (to_uint (W64.of_int ((spx_len + 7) %/ 8 * 8 %/ 8)) - to_uint batch). (* the batch loop: 8 chains at a time *)

  (* while: code in the batch loop *)
  - move=> z.
    wp. call Hash.f_x8_terminates.                    (* HASH: F_x8 (the PRF of 8 chains) always terminates *)
    wp. call Adrs.adrsc_x8_set_chain_addr_terminates. (* ADRS: adrsc_x8_set_chain_addr always terminates *)
    auto. move=> &hr [h <-]. exact (ult_incr _ _ h).  (* batch grows by one, so the variant shrinks *)

  (* while: code before the batch loop *)
  wp. call Adrs.adrsc_x8_terminates.          (* ADRS: adrsc_x8 always terminates *)
  call Hash.sha256_x8_state_cache_terminates. (* SHA-256: the 8-way state cache always terminates *)

  while (true) (8 - j). (* the seed loop: j counts up to 8 *)

  (* while: code in the seed loop *)
  - move=> z.
    wp. call Misc.copy_nbytes_terminates.   (* MISC: copy_nbytes always terminates *)
    auto. move=> &hr [_ <-]. exact lt_incr. (* j grows by one, so the variant shrinks *)

  (* while: code before the seed loop *)
  auto. move=> _ _ j0. split.
  - exact lt_stop.  (* the seed loop stops once its variant is <= 0 *)
  move=> _ b0. split.
  - exact ult_stop. (* the batch loop stops once its variant is <= 0 *)
  move=> _ i0.
  exact lt_stop.    (* the copy loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: __wots_sk_x8 always terminates. *)
lemma wots_sk_x8_terminates : islossless M.__wots_sk_x8.
proof.
  proc.                                 (* replace M.__wots_sk_x8 by its body *)
  wp. call wots_sk_x8_inner_terminates. (* WOTS: wots_sk_x8 always terminates *)
  by auto.                              (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: wots_chains_x8 always terminates. *)
lemma wots_chains_x8_inner_terminates : islossless M.wots_chains_x8.
proof.
  proc. (* replace M.wots_chains_x8 by its body *)

  while (true) (inc - i). (* the copy-out loop: i counts up to inc *)

  (* while: code in the copy-out loop *)
  - move=> z. auto.
    move=> &hr [_ <-]. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before the copy-out loop *)
  wp.

  while (true) (to_uint (W64.of_int ((spx_len + 7) %/ 8 * 8 %/ 8)) - to_uint batch). (* the batch loop: 8 chains at a time *)

  (* while: code in the batch loop *)
  - move=> z. wp.

    while (true) (15 - to_uint pos). (* the step loop: pos counts up to w - 1 = 15 *)

    (* while: code in the step loop *)
    - move=> z0.
      wp. call Hash.f_x8_io_terminates.                (* HASH: F_x8 (one step of 8 chains) always terminates *)
      wp. call Adrs.adrsc_x8_set_hash_addr_terminates. (* ADRS: adrsc_x8_set_hash_addr always terminates *)
      auto. move=> &hr [h <-].
      by apply (ult_incrc32 _ 15 _ h).                 (* pos grows by one, so the variant shrinks *)

    (* while: code before the step loop *)
    wp. call Adrs.adrsc_x8_set_chain_addr_terminates. (* ADRS: adrsc_x8_set_chain_addr always terminates *)
    auto. move=> &hr [h <-] p0. split.
    - by apply ult_stopc32.                           (* the step loop stops once its variant is <= 0 *)
    move=> _. exact (ult_incr _ _ h).                 (* batch grows by one, so the batch variant shrinks *)

  (* while: code before the batch loop *)
  wp. call Adrs.adrsc_x8_terminates.          (* ADRS: adrsc_x8 always terminates *)
  call Hash.sha256_x8_state_cache_terminates. (* SHA-256: the 8-way state cache always terminates *)

  while (true) (inc - i). (* the zero-fill loop: i counts up to inc *)

  (* while: code in the zero-fill loop *)
  - move=> z. auto.
    move=> &hr [_ <-]. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before the zero-fill loop *)
  wp.

  while (true) (inc - i). (* the copy-in loop: i counts up to inc *)

  (* while: code in the copy-in loop *)
  - move=> z. auto.
    move=> &hr [_ <-]. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before the copy-in loop *)
  auto. move=> _ _ /= i0. split.
  - exact lt_stop.  (* the copy-in loop stops once its variant is <= 0 *)
  move=> _ i1. split.
  - exact lt_stop.  (* the zero-fill loop stops once its variant is <= 0 *)
  move=> _ b0. split.
  - exact ult_stop. (* the batch loop stops once its variant is <= 0 *)
  move=> _ i2.
  exact lt_stop.    (* the copy-out loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: __wots_chains_x8 always terminates. *)
lemma wots_chains_x8_terminates : islossless M.__wots_chains_x8.
proof.
  proc.                                     (* replace M.__wots_chains_x8 by its body *)
  wp. call wots_chains_x8_inner_terminates. (* WOTS: wots_chains_x8 always terminates *)
  by auto.                                  (* only simple assignments remain *)
qed.

(* The end-of-queue index spx_len is an index of the queue arrays. *)
lemma lt_spx_len_lanes : spx_len < wots_lanes.
proof.
  rewrite /wots_lanes /spx_len /spx_len1. (* spx_len = 2 spx_n + 3 is odd ... *)
  by smt(ge0_spx_n).                      (* ... so rounding it up to 4 adds at least 1 *)
qed.

(* The queue indices fit in a 32-bit word. *)
lemma lt_lanes_modulus : wots_lanes < W32.modulus.
proof.
  rewrite /wots_lanes /spx_len /spx_len1 /spx_n. (* unfold wots_lanes to a field of p *)
  case: p_family => [|[|[|]]] ->.                (* one goal per parameter set *)
  - by rewrite /slh_dsa_sha2_192s.               (* sha2192s: compute *)
  - by rewrite /slh_dsa_sha2_192f.               (* sha2192f: compute *)
  - by rewrite /slh_dsa_sha2_256s.               (* sha2256s: compute *)
  by rewrite /slh_dsa_sha2_256f.                 (* sha2256f: compute *)
qed.

(* At the end of the queue (q = nq) the next chain is the empty chain at
   index spx_len: start and stop 0. *)
lemma queue_end (queue st en : W32.t Array_wots_lanes.t) (q nq : W32.t) :
  to_uint q <= to_uint nq =>
  queue.[to_uint nq] = W32.of_int spx_len =>
  st.[spx_len] = W32.zero => en.[spx_len] = W32.zero =>
  ! (q \ult nq) =>
  to_uint st.[to_uint queue.[to_uint q]] = 0 /\ to_uint en.[to_uint queue.[to_uint q]] = 0.
proof.
  move=> hq hqu hst hen. rewrite W32.ultE. move=> hlt.
  have -> : q = nq.                (* q <= nq and not q < nq *)
  - apply W32.to_uint_eq. by smt().
  rewrite hqu W32.to_uint_small.   (* the queue holds spx_len there ... *)
  - have := lt_lanes_modulus. have := lt_spx_len_lanes. have := ge0_spx_len.
    by smt().                      (* ... which fits in 32 bits *)
  by rewrite hst hen W32.to_uint0. (* and chain spx_len is empty *)
qed.

(* (SHA2-192/256) Termination: wots_chains_refill_x8 always terminates. *)
lemma wots_chains_refill_x8_inner_terminates : islossless M.wots_chains_refill_x8.
proof.
  proc. (* replace M.wots_chains_refill_x8 by its body *)

  while (true) (inc - i). (* the copy-out loop: i counts up to inc *)

  (* while: code in the copy-out loop *)
  - move=> z. auto.
    move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before the copy-out loop *)
  wp.

  while (to_uint q_s <= to_uint nq_s /\ queue.[to_uint nq_s] = W32.of_int spx_len
         /\ st.[spx_len] = W32.zero /\ en.[spx_len] = W32.zero
         /\ to_uint act = bcnt ("_.[_]" lpos) ("_.[_]" lstop) 8)
        (measure ("_.[_]" lpos) ("_.[_]" lstop) q_s nq_s 8). (* the refill loop: one hash step per round, while a lane is busy *)

  (* while: code in the refill loop *)
  - move=> z.
    exists* lpos, lstop, q_s. elim* => lp0 ls0 q0. (* the lanes and queue head at the start of the round *)
    wp.

    while (0 <= j <= 8 /\ nq = nq_s /\ to_uint q <= to_uint nq_s
           /\ queue.[to_uint nq_s] = W32.of_int spx_len
           /\ st.[spx_len] = W32.zero /\ en.[spx_len] = W32.zero /\ one = W32.one
           /\ (forall k, j <= k < 8 => lpos.[k] = lp0.[k] /\ lstop.[k] = ls0.[k])
           /\ to_uint act = bcnt ("_.[_]" lpos) ("_.[_]" lstop) j
           /\ measure ("_.[_]" lpos) ("_.[_]" lstop) q nq_s 8 + bcnt ("_.[_]" lp0) ("_.[_]" ls0) j
              <= measure ("_.[_]" lp0) ("_.[_]" ls0) q0 nq_s 8)
          (8 - j). (* the round loop: step or refill each lane j *)

    (* while: code in the round loop *)
    - move=> z0.
      wp.

      while (true) (inc - w). (* the load loop: w counts up to inc *)

      (* while: code in the load loop *)
      - move=> z1. auto.
        move=> &hr [_ <-]. exact lt_incr. (* w grows by one, so the variant shrinks *)

      (* while: code before the load loop *)
      wp.

      while (true) (inc - w). (* the store loop: w counts up to inc *)

      (* while: code in the store loop *)
      - move=> z1. auto.
        move=> &hr [_ <-]. exact lt_incr. (* w grows by one, so the variant shrinks *)

      (* while: code before the store loop *)
      auto. move=> &hr [#] hj0 hj4 -> hq hqu hst hen -> hk hact hm hj <- /=.
      rewrite /SLH64.protect_32 neq01 and01 /=.            (* the flags as conditions *)
      rewrite /SLH64.protect_32 !W2u32.to_uint_zeroextu64. (* the queue lookups as indices *)
      move=> w0. split.
      - exact lt_stop.                                     (* the store loop stops once its variant is <= 0 *)
      move=> _ w1. split.
      - exact lt_stop.                                     (* the load loop stops once its variant is <= 0 *)
      move=> _.
      have hend := queue_end queue{hr} st{hr} en{hr} q{hr} nq_s{hr} hq hqu hst hen.
      move: hend.
      move: (st{hr}.[to_uint queue{hr}.[to_uint q{hr}]]) (en{hr}.[to_uint queue{hr}.[to_uint q{hr}]]).
      move=> sn es hend.                                   (* the next chain in the queue: start sn, stop es *)
      have := round_step8 lpos{hr} lstop{hr} lp0 ls0 q{hr} nq_s{hr} act{hr} sn es j{hr}
                (measure ("_.[_]" lp0) ("_.[_]" ls0) q0 nq_s{hr} 8) _ hq hend hk hact hm.
      - by smt().
      move=> /= [#] h1 h2 h3 h4.
      rewrite h1 hqu hst hen h3 h4 /=.                     (* the round invariant holds for j + 1 ... *)
      by smt().                                            (* ... and j grows by one *)

    (* while: code before the round loop *)
    wp. call Hash.f_x8_io_terminates. (* HASH: F_x8 (one step of 8 chains) always terminates *)

    while (true) (8 - j). (* the tweak loop: j counts up to 8 *)

    (* while: code in the tweak loop *)
    - move=> z0. auto.
      move=> &hr [_ <-]. exact lt_incr. (* j grows by one, so the variant shrinks *)

    (* while: code before the tweak loop *)
    auto. move=> &hr [#] <- <- <- hq hqu hst hen hact hnz <- j0. split.
    - exact lt_stop.                                    (* the tweak loop stops once its variant is <= 0 *)
    move=> _.
    have hpos : 0 < bcnt ("_.[_]" lp0) ("_.[_]" ls0) 8. (* a lane is busy, as act <> 0 *)
    - rewrite -hact.
      have : to_uint act{hr} <> 0.
      - apply/negP. move=> h0. apply hnz. apply W32.to_uint_eq. by rewrite h0 W32.to_uint0.
      have := W32.to_uint_cmp act{hr}. by smt().
    split.
    - rewrite !bcnt0 /=. by rewrite hq hqu hst hen.     (* the round invariant holds for j = 0 *)
    move=> act0 j1 lpos0 lstop0 q1. split.
    - by smt().                                         (* the round loop stops once its variant is <= 0 *)
    move=> hj1 [#] hj10 hj14 hq1 _ _ _ _ hact0 hm0.
    have hj4 : j1 = 8.
    - by smt().
    move: hact0 hm0. rewrite hj4. move=> hact0 hm0.
    rewrite /SLH64.protect_32 hq1 hqu hst hen hact0 /=.
    by smt().                                           (* the measure dropped by the busy lanes, at least 1 *)

  (* while: code before the refill loop *)
  wp.

  while (0 <= j <= 8 /\ nq = nq_s /\ to_uint q <= to_uint nq_s
         /\ queue.[to_uint nq_s] = W32.of_int spx_len
         /\ st.[spx_len] = W32.zero /\ en.[spx_len] = W32.zero /\ one = W32.one
         /\ to_uint act = bcnt ("_.[_]" lpos) ("_.[_]" lstop) j)
        (8 - j). (* the first round loop: fill the lanes from the queue *)

  (* while: code in the first round loop *)
  - move=> z0.
    wp.

    while (true) (inc - w). (* the load loop: w counts up to inc *)

    (* while: code in the load loop *)
    - move=> z1. auto.
      move=> &hr [_ <-]. exact lt_incr. (* w grows by one, so the variant shrinks *)

    (* while: code before the load loop *)
    wp.

    while (true) (inc - w). (* the store loop: w counts up to inc *)

    (* while: code in the store loop *)
    - move=> z1. auto.
      move=> &hr [_ <-]. exact lt_incr. (* w grows by one, so the variant shrinks *)

    (* while: code before the store loop *)
    auto. move=> &hr [#] hj0 hj4 -> hq hqu hst hen -> hact hj <- /=.
    rewrite /SLH64.protect_32 neq01 and01 /=.            (* the flags as conditions *)
    rewrite /SLH64.protect_32 !W2u32.to_uint_zeroextu64. (* the queue lookups as indices *)
    move=> w0. split.
    - exact lt_stop.                                     (* the store loop stops once its variant is <= 0 *)
    move=> _ w1. split.
    - exact lt_stop.                                     (* the load loop stops once its variant is <= 0 *)
    move=> _.
    have hend := queue_end queue{hr} st{hr} en{hr} q{hr} nq_s{hr} hq hqu hst hen.
    move: hend.
    move: (st{hr}.[to_uint queue{hr}.[to_uint q{hr}]]) (en{hr}.[to_uint queue{hr}.[to_uint q{hr}]]).
    move=> sn es hend.                                   (* the next chain in the queue: start sn, stop es *)
    have := round_step8 lpos{hr} lstop{hr} lpos{hr} lstop{hr} q{hr} nq_s{hr} act{hr} sn es j{hr}
              (measure ("_.[_]" lpos{hr}) ("_.[_]" lstop{hr}) q{hr} nq_s{hr} 8
               + bcnt ("_.[_]" lpos{hr}) ("_.[_]" lstop{hr}) j{hr}) _ hq hend _ hact _.
    - by smt().
    - by move=> k _.                                     (* no ghost lanes here: compare the lanes with themselves *)
    - done.
    move=> /= [#] h1 _ h3 _.
    rewrite h1 hqu hst hen h3 /=.                        (* the invariant holds for j + 1 ... *)
    by smt().                                            (* ... and j grows by one *)

  (* while: code before the first round loop *)
  wp. call Adrs.adrsc_x8_terminates.          (* ADRS: adrsc_x8 always terminates *)
  call Hash.sha256_x8_state_cache_terminates. (* SHA-256: the 8-way state cache always terminates *)

  while (true) (8 - j). (* the lane-clear loop: j counts up to 8 *)

  (* while: code in the lane-clear loop *)
  - move=> z. wp.

    while (true) (inc - w). (* the clear loop: w counts up to inc *)

    (* while: code in the clear loop *)
    - move=> z0. auto.
      move=> &hr [_ <-]. exact lt_incr. (* w grows by one, so the variant shrinks *)

    (* while: code before the clear loop *)
    auto. move=> &hr [_ <-] /= w0. split.
    - exact lt_stop.    (* the clear loop stops once its variant is <= 0 *)
    move=> _. by smt(). (* j grows by one, so the variant shrinks *)

  (* while: code before the lane-clear loop *)
  wp.

  while (true) (inc - i). (* the zero-fill loop: i counts up to inc *)

  (* while: code in the zero-fill loop *)
  - move=> z. auto.
    move=> &hr [_ <-]. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before the zero-fill loop *)
  wp.

  while (true) (inc - i). (* the copy-in loop: i counts up to inc *)

  (* while: code in the copy-in loop *)
  - move=> z. auto.
    move=> &hr [_ <-]. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before the copy-in loop *)
  wp.

  while (0 <= i <= spx_len /\ to_uint nq <= i /\ one = W32.one) (spx_len - i). (* the queue loop: queue the chains with start < stop *)

  (* while: code in the queue loop *)
  - move=> z. auto.
    move=> &hr [#] hi0 hi1 hnq -> hi <- /=.
    rewrite /SLH64.protect_32 w32_flagc. (* nq grows by at most one ... *)
    - move=> _. have := lt_lanes_modulus. have := lt_spx_len_lanes.
      by smt(W32.max_uintS).             (* ... without wrap-around, as nq <= i < spx_len *)
    by smt().

  (* while: code before the queue loop *)
  wp.

  while (true) (inc - i). (* the queue-init loop: i counts up to inc *)

  (* while: code in the queue-init loop *)
  - move=> z. auto.
    move=> &hr [_ <-]. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before the queue-init loop *)
  auto. move=> _ _ /= i0. split.
  - exact lt_stop.                                  (* the queue-init loop stops once its variant is <= 0 *)
  move=> _ en0 i1 nq0 queue0 st0. split.
  - move=> _. exact lt_stop.                        (* the queue loop stops once its variant is <= 0 *)
  move=> hi1 [#] hi10 hi11 hnq i2. split.
  - exact lt_stop.                                  (* the copy-in loop stops once its variant is <= 0 *)
  move=> _ i3. split.
  - exact lt_stop.                                  (* the zero-fill loop stops once its variant is <= 0 *)
  move=> _ j0 lpos0 lstop0. split.
  - exact lt_stop.                                  (* the lane-clear loop stops once its variant is <= 0 *)
  move=> _.
  have hqu : queue0.[to_uint (zeroextu64 nq0) <- W32.of_int spx_len].[to_uint nq0]
             = W32.of_int spx_len.                  (* the end-of-queue mark at nq <= spx_len *)
  - rewrite W2u32.to_uint_zeroextu64 Array_wots_lanes.set_eqiE //.
    have := lt_spx_len_lanes. have := W32.to_uint_cmp nq0. by smt().
  have hst : forall (a : W32.t Array_wots_lanes.t), a.[spx_len <- W32.zero].[spx_len] = W32.zero.
  - move=> a. rewrite Array_wots_lanes.set_eqiE //. (* the empty chain at spx_len *)
    have := lt_spx_len_lanes. have := ge0_spx_len. by smt().
  rewrite hqu !hst /=.
  split.
  - split.
    - by have := W32.to_uint_cmp nq0.
    by rewrite bcnt0.                               (* the first round invariant holds for j = 0 *)
  move=> act j lpos lstop q. split.
  - by smt().                                       (* the first round loop stops once its variant is <= 0 *)
  move=> hj [#] hj0 hj4 hq hact.
  have hj' : j = 8.
  - by smt().
  split.
  - rewrite /SLH64.protect_32 hq hact hj'. done.    (* the refill invariant holds *)
  move=> act0 lpos1 lstop1 q_s. split.
  - move=> [hqs hact0] hm. apply W32.to_uint_eq.    (* the refill loop stops once its measure is <= 0 *)
    rewrite hact0 W32.to_uint0. exact (measure_stop _ _ _ _ _ hqs hm).
  move=> _ _ i. exact lt_stop.                      (* the copy-out loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: __wots_chains_refill_x8 always terminates. *)
lemma wots_chains_refill_x8_terminates : islossless M.__wots_chains_refill_x8.
proof.
  proc.                                            (* replace M.__wots_chains_refill_x8 by its body *)
  wp. call wots_chains_refill_x8_inner_terminates. (* WOTS: wots_chains_refill_x8 always terminates *)
  by auto.                                         (* only simple assignments remain *)
qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 6: wots_pkGen(SK.seed, PK.seed, ADRS): the WOTS+ public key,
   T_len of the len chain ends from the PRF-derived secret values.

   formosa-xmss: Correctness_WOTS.pkgen_correct (__wots_pkgen ~ WOTS.pkGen),
   with expand_seed_correct for the secret values and
   GenChainProof.gen_chain_correct for the chains. SLH-DSA has no L-tree:
   the end is one T_len call. *)

(* (SHA2-192/256) Termination: wots_pkgen always terminates. *)
lemma wots_pkGen_inner_terminates : islossless M.wots_pkgen.
proof.
  proc.                                            (* replace M.wots_pkgen by its body *)
  wp. call Hash.T_len_terminates.                  (* HASH: T_len (the public key) always terminates *)
  wp. call Adrs.adrs_set_key_pair_addr_terminates. (* ADRS: set_key_pair_addr always terminates *)
  call Adrs.adrs_get_key_pair_addr_terminates.     (* ADRS: get_key_pair_addr always terminates *)
  call Adrs.adrs_set_type_and_clear_terminates.    (* ADRS: set_type_and_clear always terminates *)
  wp. call wots_chains_x8_terminates.              (* WOTS: the chains always terminate *)
  wp. call wots_sk_x8_terminates.                  (* WOTS: the secret values always terminate *)
  call Adrs.adrs_set_key_pair_addr_terminates.     (* ADRS: set_key_pair_addr always terminates *)
  call Adrs.adrs_get_key_pair_addr_terminates.     (* ADRS: get_key_pair_addr always terminates *)
  call Adrs.adrs_set_type_and_clear_terminates.    (* ADRS: set_type_and_clear always terminates *)
  call Adrs.adrs_clone_terminates.                 (* ADRS: adrs_clone always terminates *)
  by auto.                                         (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: __wots_pkgen always terminates. *)
lemma wots_pkGen_terminates : islossless M.__wots_pkgen.
proof.
  proc.                                 (* replace M.__wots_pkgen by its body *)
  wp. call wots_pkGen_inner_terminates. (* WOTS: wots_pkgen always terminates *)
  by auto.                              (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Correctness: if __wots_pkgen terminates, its result is the
   one of the specification (partial correctness). *)
lemma wots_pkGen_correct (_sk_seed _pk_seed : bytes) (_a : adrs) :
  hoare [ M.__wots_pkgen :
       to_list skseed = _sk_seed
    /\ cache_ok _pk_seed cache_single
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = wots_pkGen R.p _sk_seed _pk_seed _a ].
proof. admit. qed.

(* (SHA2-192/256) Completeness: __wots_pkgen always terminates, with the
   result of the specification (total correctness: wots_pkGen_terminates and
   wots_pkGen_correct together). *)
lemma wots_pkGen_complete (_sk_seed _pk_seed : bytes) (_a : adrs) :
  phoare [ M.__wots_pkgen :
       to_list skseed = _sk_seed
    /\ cache_ok _pk_seed cache_single
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = wots_pkGen R.p _sk_seed _pk_seed _a ] = 1%r.
proof.
  by conseq wots_pkGen_terminates (wots_pkGen_correct _sk_seed _pk_seed _a).
qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 7: wots_sign(M, SK.seed, PK.seed, ADRS): the len chain values,
   chain i advanced by the i-th digit of wots_digits M.

   formosa-xmss: Correctness_WOTS.wots_sign_seed_addr (__wots_sign ~
   WOTS.sign_seed): the closest one; the secret values come from the PRF as
   in SLH-DSA. *)

(* (SHA2-192/256) Termination: wots_sign always terminates. *)
lemma wots_sign_inner_terminates : islossless M.wots_sign.
proof.
  proc.                                      (* replace M.wots_sign by its body *)
  wp. call wots_chains_refill_x8_terminates. (* WOTS: the chains, with refill, always terminate *)

  while (true) (spx_len - j). (* the start loop: j counts up to len *)

  (* while: code in the start loop *)
  - move=> z. auto.
    move=> &hr [_ <-]. exact lt_incr. (* j grows by one, so the variant shrinks *)

  (* while: code before the start loop *)
  wp. call wots_sk_x8_terminates.               (* WOTS: the secret values always terminate *)
  call Adrs.adrs_set_key_pair_addr_terminates.  (* ADRS: set_key_pair_addr always terminates *)
  call Adrs.adrs_get_key_pair_addr_terminates.  (* ADRS: get_key_pair_addr always terminates *)
  call Adrs.adrs_set_type_and_clear_terminates. (* ADRS: set_type_and_clear always terminates *)
  call Adrs.adrs_clone_terminates.              (* ADRS: adrs_clone always terminates *)
  call Encoding.wots_digits_terminates.         (* ENCODING: the chain lengths always terminate *)
  auto. move=> _ _ j0.
  exact lt_stop.                                (* the start loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: __wots_sign always terminates. *)
lemma wots_sign_terminates : islossless M.__wots_sign.
proof.
  proc.                                (* replace M.__wots_sign by its body *)
  wp. call wots_sign_inner_terminates. (* WOTS: wots_sign always terminates *)
  by auto.                             (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Correctness: if __wots_sign terminates, its result is the
   one of the specification (partial correctness). *)
lemma wots_sign_correct (_m _sk_seed _pk_seed : bytes) (_a : adrs) :
  hoare [ M.__wots_sign :
       to_list m = _m
    /\ to_list skseed = _sk_seed
    /\ cache_ok _pk_seed cache_single
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = wots_sign R.p _m _sk_seed _pk_seed _a ].
proof. admit. qed.

(* (SHA2-192/256) Completeness: __wots_sign always terminates, with the
   result of the specification (total correctness: wots_sign_terminates and
   wots_sign_correct together). *)
lemma wots_sign_complete (_m _sk_seed _pk_seed : bytes) (_a : adrs) :
  phoare [ M.__wots_sign :
       to_list m = _m
    /\ to_list skseed = _sk_seed
    /\ cache_ok _pk_seed cache_single
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = wots_sign R.p _m _sk_seed _pk_seed _a ] = 1%r.
proof.
  by conseq wots_sign_terminates (wots_sign_correct _m _sk_seed _pk_seed _a).
qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 8: wots_pkFromSig(sig, M, PK.seed, ADRS): the WOTS+ public key
   from a signature, each chain completed to w - 1 steps, then T_len.

   formosa-xmss: Correctness_WOTS.pk_from_sig_correct (__wots_pk_from_sig ~
   WOTS.pkFromSig); the signature is an array here, not a pointer into
   memory as there. *)

(* (SHA2-192/256) Termination: wots_pkfromsig always terminates. *)
lemma wots_pkFromSig_inner_terminates : islossless M.wots_pkfromsig.
proof.
  proc.                                            (* replace M.wots_pkfromsig by its body *)
  wp. call Hash.T_len_terminates.                  (* HASH: T_len (the public key) always terminates *)
  wp. call Adrs.adrs_set_key_pair_addr_terminates. (* ADRS: set_key_pair_addr always terminates *)
  call Adrs.adrs_get_key_pair_addr_terminates.     (* ADRS: get_key_pair_addr always terminates *)
  call Adrs.adrs_set_type_and_clear_terminates.    (* ADRS: set_type_and_clear always terminates *)
  call Adrs.adrs_clone_terminates.                 (* ADRS: adrs_clone always terminates *)
  wp. call wots_chains_refill_x8_terminates.       (* WOTS: the chains, with refill, always terminate *)

  while (true) (spx_len - j). (* the stop loop: j counts up to len *)

  (* while: code in the stop loop *)
  - move=> z. auto.
    move=> &hr [_ <-]. exact lt_incr. (* j grows by one, so the variant shrinks *)

  (* while: code before the stop loop *)
  wp.

  while (true) (wots_sig - j). (* the signature copy loop: j counts up to len * n *)

  (* while: code in the signature copy loop *)
  - move=> z. auto.
    move=> &hr [_ <-]. exact lt_incr. (* j grows by one, so the variant shrinks *)

  (* while: code before the signature copy loop *)
  wp. call Encoding.wots_digits_terminates. (* ENCODING: the chain lengths always terminate *)
  auto. move=> _ _ j0. split.
  - exact lt_stop.                          (* the signature copy loop stops once its variant is <= 0 *)
  move=> _ j1.
  exact lt_stop.                            (* the stop loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: __wots_pkfromsig always terminates. *)
lemma wots_pkFromSig_terminates : islossless M.__wots_pkfromsig.
proof.
  proc.                                     (* replace M.__wots_pkfromsig by its body *)
  wp. call wots_pkFromSig_inner_terminates. (* WOTS: wots_pkfromsig always terminates *)
  by auto.                                  (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Correctness: if __wots_pkfromsig terminates, its result is
   the one of the specification (partial correctness). *)
lemma wots_pkFromSig_correct (_sig _m _pk_seed : bytes) (_a : adrs) :
  hoare [ M.__wots_pkfromsig :
       to_list sig_wots = _sig
    /\ to_list m = _m
    /\ cache_ok _pk_seed cache_single
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = wots_pkFromSig R.p _sig _m _pk_seed _a ].
proof. admit. qed.

(* (SHA2-192/256) Completeness: __wots_pkfromsig always terminates, with the
   result of the specification (total correctness: wots_pkFromSig_terminates
   and wots_pkFromSig_correct together). *)
lemma wots_pkFromSig_complete (_sig _m _pk_seed : bytes) (_a : adrs) :
  phoare [ M.__wots_pkfromsig :
       to_list sig_wots = _sig
    /\ to_list m = _m
    /\ cache_ok _pk_seed cache_single
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = wots_pkFromSig R.p _sig _m _pk_seed _a ] = 1%r.
proof.
  by conseq wots_pkFromSig_terminates (wots_pkFromSig_correct _sig _m _pk_seed _a).
qed.

end WotsSha2lT.
