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
require import FIPS205_Address_Props FIPS205_Encoding_Props SlhdsaRepr SlhdsaSupport
 AdrsProps EncodingProps.
require BaseShakeT BaseSha2sT BaseSha2lT AdrsT MiscT HashT EncodingT.

(* chain (Algorithm 5) has no procedure of its own: the implementation runs
   all len chains at once, 4 (SHAKE) or 8 (SHA2) lanes wide, in
   wots_chains_x4 / wots_chains_x8 and their refill variants. Its lemma,
   "each lane computes chain", is a supporting lemma of the three below. *)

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
  rewrite (StdBigop.Bigint.BIA.big_cat_int j 0 n _ g).              (* split the sum of g at j ... *)
  - by smt().
  - by smt().
  - rewrite (StdBigop.Bigint.BIA.big_cat_int j 0 n _ f).            (* ... and the sum of f *)
    - by smt().
    - by smt().
    - rewrite (StdBigop.Bigint.BIA.big_ltn j n g).                  (* take term j out of the sum of g ... *)
      - by smt().
      - rewrite (StdBigop.Bigint.BIA.big_ltn j n f).                (* ... and out of the sum of f *)
        - by smt().
        - rewrite (StdBigop.Bigint.BIA.eq_big_int 0 j g f).         (* the terms before j are the same ... *)
          - move=> k hk. apply hfg.
            - by smt().
            - by smt().
          - rewrite (StdBigop.Bigint.BIA.eq_big_int (j + 1) n g f). (* ... and so are the terms after j *)
            - move=> k hk. apply hfg.
              - by smt().
              - by smt().
            - by ring.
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
  - by rewrite /left /setl.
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
    - done.
  - by rewrite /b2i.
qed.

(* The and of two 0/1 flags is the flag of the conjunction. *)
lemma and01 (a b : bool) :
  (if a then W32.one else W32.zero) `&` (if b then W32.one else W32.zero)
  = if a /\ b then W32.one else W32.zero.
proof.
  case: a => _.
  - case: b => _.
    - by rewrite W32.andwK.
    - by rewrite W32.andw0.
  - by rewrite W32.and0w.
qed.

(* A 0/1 flag is nonzero exactly when its condition holds. *)
lemma neq01 (c : bool) : ((if c then W32.one else W32.zero) <> W32.zero) = c.
proof.
  case: c => _ /=.
  - rewrite eqT. apply/negP. move=> h. (* 1 <> 0 ... *)
    have := W32.to_uint1. by rewrite h W32.to_uint0.
  - done.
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
  - rewrite W32.ultE. by smt().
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
  rewrite /measure (lsum_setl _ _ _ _ _ _ hj).                          (* only lane j changes *)
  have hp := W32.to_uint_cmp (lp j). have he := W32.to_uint_cmp (ls j). (* every word is below 2^32 *)
  have hs := W32.to_uint_cmp sn. have hn := W32.to_uint_cmp en. have hnq := W32.to_uint_cmp nq.
  have hp1 : to_uint (lp j + if lp j \ult ls j then W32.one else W32.zero)
           = to_uint (lp j) + b2i (busy lp ls j).                       (* the step does not wrap around *)
  - rewrite w32_flagc.                                                  (* no wrap around, then the flag *)
    - rewrite W32.ultE. move=> h. have hm := W32.max_uintS. move: he hm h. by smt().
    - by rewrite /busy W32.ultE.
  have hq1 : to_uint (q + if (lp j + (if lp j \ult ls j then W32.one else W32.zero) = ls j) /\ q \ult nq
                          then W32.one else W32.zero)
           = to_uint q + b2i ((lp j + (if lp j \ult ls j then W32.one else W32.zero) = ls j) /\ q \ult nq). (* the queue head steps when lane j finishes *)
  - rewrite w32_flagc.                                                  (* the queue head does not wrap around *)
    - rewrite W32.ultE. move=> h. have hm := W32.max_uintS. move: hnq hm h. by smt().
    - done.
  rewrite hq1. move: hp1. rewrite /left /busy.                          (* the new counters *)
  case: (lp j + (if lp j \ult ls j then W32.one else W32.zero) = ls j) => hf /= hp1. (* lane j finished or not *)

  (* if: lane j is done after the step *)
  - case: (q \ult nq) => hlt /=.

    (* if: a chain is left in the queue: nq - q drops by 1 *)
    - move: hs hn. by smt().

    (* if: the queue is empty: the empty chain *)
    - have [-> ->] := hend hlt.
      by smt().

  (* if: lane j is not done: it stepped if it was busy *)
  - rewrite hp1. by smt().
qed.

(* When the measure is <= 0, no lane is busy. *)
lemma measure_stop (lp ls : int -> W32.t) (q nq : W32.t) (n : int) :
  to_uint q <= to_uint nq => measure lp ls q nq n <= 0 => bcnt lp ls n = 0.
proof.
  rewrite /measure. move=> hq hm.
  have h1 := bcnt_le_lsum lp ls n. have h2 := bcnt_ge0 lp ls n. (* 0 <= busy lanes <= the lane sum *)
  have h3 : 0 <= (to_uint nq - to_uint q) * W32.modulus.        (* the queue part is nonnegative *)
  - have -> : W32.modulus = 4294967296 by done.
    by smt().
  by smt().
qed.

(* One lane step j of a round of the refilled chain loops, on n <= 8 lanes
   as functions: the round invariant (the queue head is at most nq, the
   lanes from j on are those lp0, ls0 of the start of the round, act
   counts the busy lanes before j, and the measure has dropped by the busy
   lanes of lp0, ls0 before j) holds again for j + 1. *)
lemma round_step (lpos lstop lp0 ls0 : int -> W32.t) (q nq act sn en : W32.t) (n j m0 : int) :
  0 <= j < n => n <= 8 =>
  to_uint q <= to_uint nq =>
  (! (q \ult nq) => to_uint sn = 0 /\ to_uint en = 0) =>
  (forall k, j <= k < n => lpos k = lp0 k /\ lstop k = ls0 k) =>
  to_uint act = bcnt lpos lstop j =>
  measure lpos lstop q nq n + bcnt lp0 ls0 j <= m0 =>
  let p1 = lpos j + (if lpos j \ult lstop j then W32.one else W32.zero) in
  let f = p1 = lstop j in
  let pn = if f then sn else p1 in
  let es = if f then en else lstop j in
  let qn = q + (if f /\ q \ult nq then W32.one else W32.zero) in
  to_uint qn <= to_uint nq /\
  (forall k, j + 1 <= k < n => setl lpos j pn k = lp0 k /\ setl lstop j es k = ls0 k) /\
  to_uint (act + (if pn \ult es then W32.one else W32.zero))
    = bcnt (setl lpos j pn) (setl lstop j es) (j + 1) /\
  measure (setl lpos j pn) (setl lstop j es) qn nq n
    + bcnt lp0 ls0 (j + 1) <= m0.
proof.
  move=> hj hn8 hq hend hk hact hm /=.
  split.
  - exact head_step.                                               (* the queue head stays at most nq *)
  - split.
    - move=> k hk1. rewrite /setl.                                 (* the lanes after j are unchanged *)
      have := hk k _.
      - by smt().
      by smt().
    - split.
      - rewrite bcnt_setl.                                         (* act counts lane j too *)
        - by smt().
        - rewrite w32_flagc.
          - have := bcnt_le lpos lstop j _.
            - by smt().
            by smt(W32.max_uintS).                                 (* act <= j < 8, so act + 1 does not wrap around *)
          - by rewrite hact W32.ultE.
      - have hl := lane_step lpos lstop sn en q nq n j hj hq hend. (* the measure drops ... *)
        move: hl => /= hl.
        have hb := bcnt_recr lp0 ls0 j _.                          (* the busy count up to j + 1 *)
        - by smt().
        have [hp he] := hk j _.                                    (* lane j is not changed yet *)
        - by smt().
        move: hb. rewrite /busy -hp -he. move=> hb.                (* in terms of the old lanes *)
        move: hl hm hb. rewrite /busy /=. by smt().                (* ... by 1 if lane j was busy *)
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
  rewrite !get_setl4 //. (* the lanes as functions *)
  by apply (round_step ("_.[_]" lpos) ("_.[_]" lstop) ("_.[_]" lp0) ("_.[_]" ls0) q nq act sn en 4 j m0). (* round_step *)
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
  rewrite !get_setl8 //. (* the lanes as functions *)
  by apply (round_step ("_.[_]" lpos) ("_.[_]" lstop) ("_.[_]" lp0) ("_.[_]" ls0) q nq act sn en 8 j m0). (* round_step *)
qed.

(* ==================================================================== *)
(* The lanes of the refilled chain loops, for their correctness: the step
   of lane j (pos and stop after it), the queue head after it, and the
   busy count (from proofs-automated). *)

(* A 32-bit counter below 2^32 - 1 increments without overflow. *)
lemma w32_incS (a : W32.t) : to_uint a < 4294967295 => to_uint (a + W32.one) = to_uint a + 1.
proof.
  move=> h.                                      (* a < 2^32 - 1 *)
  rewrite W32.to_uintD_small W32.to_uint1 /= /#. (* so a + 1 < 2^32 *)
qed.

(* One lane of the update loop, in parts. Lane j has pos lp j and stop
   ls j; the queue holds chain qu k at index k, with start st and stop en.
   The lane is busy while pos < stop; its step advances pos by one if it
   is busy. At its stop it takes the chain at the head q of the queue, or
   the dummy chain (start and stop 0) once the queue is empty (q = nq). *)
(* the pos of lane j after one step *)
op adv  (lp ls : int -> W32.t) (j : int) : W32.t = lp j + if lp j \ult ls j then W32.one else W32.zero.
(* lane j reaches its stop in this step *)
op fin  (lp ls : int -> W32.t) (j : int) : bool  = adv lp ls j = ls j.

(* The pos and stop of lane j after its step. *)
op nposj  (lp ls qu st : int -> W32.t) (q : W32.t) (j : int) : W32.t =
  if fin lp ls j then st (to_uint (qu (to_uint q))) else adv lp ls j.
op nstopj (lp ls qu en : int -> W32.t) (q : W32.t) (j : int) : W32.t =
  if fin lp ls j then en (to_uint (qu (to_uint q))) else ls j.

(* The lanes and the queue head after the step of lane j. *)
op npos  (lp ls qu st : int -> W32.t) (q : W32.t) (j : int) : int -> W32.t = setl lp j (nposj lp ls qu st q j).
op nstop (lp ls qu en : int -> W32.t) (q : W32.t) (j : int) : int -> W32.t = setl ls j (nstopj lp ls qu en q j).
op nhead (lp ls : int -> W32.t) (q nq : W32.t) (j : int) : W32.t =
  q + if fin lp ls j /\ q \ult nq then W32.one else W32.zero.

(* ... does not see lane j itself ... *)
lemma bcnt_setl0 (lp ls : int -> W32.t) (j : int) (v w : W32.t) :
  bcnt (setl lp j v) (setl ls j w) j = bcnt lp ls j.
proof.
  rewrite /bcnt /setl.                             (* the two sums *)
  apply StdBigop.Bigint.BIA.eq_big_int => k hk /=. (* lane k < j ... *)
  by rewrite /busy (_ : k <> j) 1:/#.              (* ... is unchanged *)
qed.

(* ... so after the step of lane j it counts lane j as it is now. *)
lemma bcnt_step (lp ls qu st en : int -> W32.t) (q : W32.t) (j : int) :
  0 <= j =>
  bcnt (npos lp ls qu st q j) (nstop lp ls qu en q j) (j + 1)
  = bcnt lp ls j + b2i (busy (npos lp ls qu st q j) (nstop lp ls qu en q j) j).
proof.
  move=> hj.                                       (* j is a lane *)
  by rewrite bcnt_recr // /npos /nstop bcnt_setl0. (* lane j last, the others unchanged *)
qed.

(* Adding a 0/1 flag to a word below 2^32 - 1 adds it to the integer. *)
lemma w32_flag (a : W32.t) (b : bool) :
  to_uint a < 4294967295 => to_uint (a + if b then W32.one else W32.zero) = to_uint a + b2i b.
proof.
  move=> ha.             (* a < 2^32 - 1 *)
  case: b => _ /=.       (* flag set or not *)
  - by rewrite w32_incS. (* set: a + 1, no overflow *)
  - by rewrite /b2i.     (* not set: a *)
qed.

(* The queue head stays between q0 and nq. *)
lemma nhead_bounds (lp ls : int -> W32.t) (q0 q nq : W32.t) (j : int) :
  to_uint q0 <= to_uint q <= to_uint nq => to_uint nq < 4294967295 =>
  to_uint q0 <= to_uint (nhead lp ls q nq j) <= to_uint nq.
proof.
  move=> hq hnq.                            (* q0 <= q <= nq < 2^32 - 1 *)
  rewrite /nhead w32_flag 1:/#.             (* q or q + 1 *)
  case: (fin lp ls j /\ q \ult nq) => /= h. (* the lane takes a chain or not *)
  - smt(W32.ultE).                          (* q + 1 <= nq as q < nq *)
  - done.                                   (* q *)
qed.

(* act counts the busy lanes among 0 .. j - 1; adding the flag of lane j
   after its step makes it count lanes 0 .. j. *)
lemma act_step (lp ls qu st en : int -> W32.t) (q act : W32.t) (j : int) :
  0 <= j => to_uint act = bcnt lp ls j => to_uint act < 4294967295 =>
  to_uint (act + if nposj lp ls qu st q j \ult nstopj lp ls qu en q j then W32.one else W32.zero)
  = bcnt (npos lp ls qu st q j) (nstop lp ls qu en q j) (j + 1).
proof.
  move=> hj hact ha.                               (* act counts lanes 0 .. j - 1 *)
  rewrite w32_flag // bcnt_step // hact.           (* one more lane *)
  by rewrite /busy /npos /nstop /setl /= W32.ultE. (* lane j's flag *)
qed.

(* Writing lane j of a 4-lane array, as a function of the lane index. *)
lemma get_set4 (a : W32.t Array4.t) (j : int) (v : W32.t) :
  0 <= j < 4 => "_.[_]" (a.[j <- v]) = (fun k => if k = j then v else a.[k]).
proof.
  move=> hj.                       (* j is a lane *)
  apply fun_ext => k.              (* lane by lane *)
  by rewrite Array4.get_set_if /#. (* only lane j changes *)
qed.

(* Setting the chain address keeps an ADRS at 32 bytes. *)
lemma size_setChainAddress (a : adrs) (j : int) : size a = 32 => size (setChainAddress a j) = 32.
proof.
  move=> ha.                                                      (* ADRS has 32 bytes *)
  rewrite /setChainAddress !size_cat size_toByte4 !size_slice /#. (* 24 + 4 + 4 *)
qed.

(* The first s steps of the chain from index i give the chain value and,
   after at least one step, ADRS with hash address i + s - 1 ... *)
lemma chain_fold (p : params) (x ps : bytes) (a : adrs) (i s : int) :
  size a = 32 => 0 <= s =>
  foldl (fun (st : bytes * adrs) (j : int) =>
           let a' = setHashAddress st.`2 j in (F p ps a' st.`1, a'))
        (x, a) (range i (i + s))
  = (chain p x i s ps a, if s = 0 then a else setHashAddress a (i + s - 1)).
proof.
  move=> ha.                                   (* induction on s *)
  elim: s => [|s hs ih].
  - by rewrite range_geq //= /chain range_geq. (* no step: x and a *)
  - rewrite (_ : i + (s + 1) = (i + s) + 1) 1:/# rangeSr 1:/# foldl_rcons ih /=. (* s + 1 steps: s steps, then step i + s *)
    rewrite /chain /= (_ : i + (s + 1) = (i + s) + 1) 1:/# rangeSr 1:/# foldl_rcons /=. (* the same for the chain value *)
    move: ih => /= ih.                         (* the induction hypothesis, its let unfolded *)
    rewrite ih /=.                             (* the first s steps *)
    case: (s = 0) => [-> /=|hs0].              (* s = 0: hash address i of a *)
    - by done.
    - rewrite setHashAddress_twice 1:// /#.    (* else: the last hash address wins (AdrsProps) *)
qed.

(* ... step i + s: F with hash address i + s on the value after s steps ... *)
lemma chain_step (p : params) (x ps : bytes) (a : adrs) (i s : int) :
  size a = 32 => 0 <= s =>
  chain p x i (s + 1) ps a = F p ps (setHashAddress a (i + s)) (chain p x i s ps a).
proof.
  move=> ha hs.                          (* ADRS has 32 bytes, s >= 0 *)
  rewrite {1}/chain /= (_ : i + (s + 1) = (i + s) + 1) 1:/# rangeSr 1:/# foldl_rcons /=. (* s steps, then step i + s *)
  have := chain_fold p x ps a i s ha hs. (* the first s steps *)
  move=> /= ->.                          (* give the chain value and ADRS *)
  case: (s = 0) => [-> /=|hs0].          (* s = 0: hash address i of a *)
  - by [].
  - by rewrite setHashAddress_twice.     (* else: the last hash address wins (AdrsProps) *)
qed.

(* ... and no step: the start value. *)
lemma chain0 (p : params) (x ps : bytes) (a : adrs) (i : int) : chain p x i 0 ps a = x.
proof.
  by rewrite /chain range_geq. (* the range is empty *)
qed.

(* The secret-key and public-key ADRS of wots_pkGen (setTypeAndClear,
   then setKeyPairAddress) have hash address 0, whatever chain address is
   set: setting it to 0 changes nothing. *)
lemma keyed_hash0 (a : adrs) (y k c : int) : size a = 32 =>
  setHashAddress (setChainAddress (setKeyPairAddress (setTypeAndClear a y) k) c) 0
  = setChainAddress (setKeyPairAddress (setTypeAndClear a y) k) c.
proof.
  move=> ha.                                                             (* ADRS has 32 bytes *)
  pose T := setTypeAndClear a y.                                         (* the cleared ADRS *)
  pose K := setKeyPairAddress T k.                                       (* with the key pair address *)
  pose X := setChainAddress K c.                                         (* and the chain address *)
  have hT : size T = 32.                                                 (* 32 bytes *)
  - rewrite /T /setTypeAndClear !size_cat size_slice /#.
  have hK : size K = 32.                                                 (* 32 bytes *)
  - rewrite /K /setKeyPairAddress !size_cat !size_slice /#.
  have dT : drop 28 T = toByte 0 4.                                      (* the hash word of T is zero *)
  - rewrite /T /setTypeAndClear drop_cat !size_cat size_slice 1:/# /=.   (* the last 4 of the 12 zero bytes *)
    by rewrite !toByte0 // EclibExtra.drop_nseq.                         (* are 4 zero bytes *)
  have dK : drop 28 K = drop 28 T.                                       (* setKeyPairAddress keeps the hash word *)
  - rewrite /K /setKeyPairAddress drop_cat !size_cat size_slice 1:/# /=. (* the last 4 bytes come from T *)
    by rewrite slice_drop // drop_drop.                                  (* at the same place *)
  have dX : drop 28 X = drop 28 K.                                       (* setChainAddress keeps the hash word *)
  - rewrite /X /setChainAddress drop_cat !size_cat size_slice 1:/# /=.   (* the last 4 bytes come from K *)
    by rewrite drop0 slice_drop.                                         (* at the same place *)
  rewrite /setHashAddress -/X /slice drop0 /=.                           (* the first 28 bytes of X, then 4 zero bytes *)
  by rewrite -dT -dK -dX cat_take_drop.                                  (* are X *)
qed.

(* setTypeAndClear forgets an earlier setTypeAndClear and key pair address. *)
lemma clear_keypair (a : adrs) (y k z : int) : size a = 32 =>
  setTypeAndClear (setKeyPairAddress (setTypeAndClear a y) k) z = setTypeAndClear a z.
proof.
  move=> ha.                                                     (* a 32-byte ADRS *)
  rewrite /setTypeAndClear /setKeyPairAddress.                   (* as slices *)
  congr.                                                         (* the first 16 bytes *)
  congr.
  have h16 : size (slice a 0 16) = 16.                           (* 16 bytes kept *)
  - rewrite size_slice /#.
  have h20 : size (slice (slice a 0 16 ++ toByte y 4 ++ toByte 0 12) 0 20) = 20. (* the first 20 of the cleared ADRS *)
  - by rewrite size_slice // !size_cat h16 size_toByte4 size_toByte12.
  rewrite slice_cat_l.                                           (* the first 16 bytes are in the first 20 *)
  - by rewrite !size_cat h20 size_toByte4.
  - rewrite slice_cat_l.                                         (* and in the cleared ADRS *)
    - by rewrite h20.
    - rewrite {1}/slice drop0 take_take //.                      (* so its first 16 *)
      by rewrite /slice drop0 -catA take_cat h16 /= take0 cats0. (* which are those of a *)
qed.

(* ==================================================================== *)
(* Wots, for the SHAKE parameter sets (SLH-DSA-SHAKE-128s/f, -192s/f,
   -256s/f). *)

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
        - exact lt_stop.                    (* the lane loop stops once its variant is <= 0 *)
        - move=> _. exact (ult_incr _ _ h). (* batch grows by one, so the batch variant shrinks *)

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
        - move=> _ b0. split.
          - exact ult_stop.                   (* the batch loop stops once its variant is <= 0 *)
          - move=> _ i0.
            exact lt_stop.                    (* the copy loop stops once its variant is <= 0 *)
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
          - exact lt_stop.                             (* the tweak loop stops once its variant is <= 0 *)
          - move=> _. by apply (ult_incrc32 _ 15 _ h). (* pos grows by one, so the step variant shrinks *)

      (* while: code before the step loop *)
      - wp.

        while (true) (4 - j). (* the address loop: j counts up to 4 *)

        (* while: code in the address loop *)
        - move=> z0. auto.
          move=> &hr [_ <-]. exact lt_incr. (* j grows by one, so the variant shrinks *)

        (* while: code before the address loop *)
        - auto. move=> &hr [h <-] j0. split.
          - exact lt_stop.                      (* the address loop stops once its variant is <= 0 *)
          - move=> _ p0. split.
            - by apply ult_stopc32.             (* the step loop stops once its variant is <= 0 *)
            - move=> _. exact (ult_incr _ _ h). (* batch grows by one, so the batch variant shrinks *)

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
          - exact lt_stop.      (* the copy-in loop stops once its variant is <= 0 *)
          - move=> _ i1. split.
            - exact lt_stop.    (* the zero-fill loop stops once its variant is <= 0 *)
            - move=> _ b0. split.
              - exact ult_stop. (* the batch loop stops once its variant is <= 0 *)
              - move=> _ i2.
                exact lt_stop.  (* the copy-out loop stops once its variant is <= 0 *)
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
  - by rewrite /slh_dsa_shake_256f.              (* shake256f: compute *)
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
  have -> : q = nq.                  (* q <= nq and not q < nq *)
  - apply W32.to_uint_eq. by smt().
  rewrite hqu W32.to_uint_small.     (* the queue holds spx_len there ... *)
  - have := lt_lanes_modulus. have := lt_spx_len_lanes. have := ge0_spx_len.
    by smt().                        (* ... which fits in 32 bits *)
  - by rewrite hst hen W32.to_uint0. (* and chain spx_len is empty *)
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
  - wp.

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
        - wp.

          while (true) (inc - w). (* the store loop: w counts up to inc *)

          (* while: code in the store loop *)
          - move=> z1. auto.
            move=> &hr [_ <-]. exact lt_incr. (* w grows by one, so the variant shrinks *)

          (* while: code before the store loop *)
          - auto. move=> &hr [#] hj0 hj4 -> hq hqu hst hen -> hk hact hm hj <- /=.
            rewrite /SLH64.protect_32 neq01 and01 /=.            (* the flags as conditions *)
            rewrite /SLH64.protect_32 !W2u32.to_uint_zeroextu64. (* the queue lookups as indices *)
            move=> w0. split.
            - exact lt_stop.                                     (* the store loop stops once its variant is <= 0 *)
            - move=> _ w1. split.
              - exact lt_stop.                                   (* the load loop stops once its variant is <= 0 *)
              - move=> _.
                have hend := queue_end queue{hr} st{hr} en{hr} q{hr} nq_s{hr} hq hqu hst hen. (* past the queue end, the next chain is empty *)
                move: hend.                                      (* generalize ... *)
                move: (st{hr}.[to_uint queue{hr}.[to_uint q{hr}]]) (en{hr}.[to_uint queue{hr}.[to_uint q{hr}]]). (* ... the start and the stop of the next chain *)
                move=> sn es hend.                               (* the next chain in the queue: start sn, stop es *)
                have := round_step4 lpos{hr} lstop{hr} lp0 ls0 q{hr} nq_s{hr} act{hr} sn es j{hr}
                          (measure ("_.[_]" lp0) ("_.[_]" ls0) q0 nq_s{hr} 4) _ hq hend hk hact hm.
                - by done.
                move=> /= [#] h1 h2 h3 h4.
                rewrite h1 hqu hst hen h3 h4 /=.                 (* the round invariant holds for j + 1 ... *)
                by smt().                                        (* ... and j grows by one *)

      (* while: code before the round loop *)
      - wp. call Hash.thash_x4_n_io_terminates. (* HASH: thash_x4 (one step of 4 chains) always terminates *)

        while (true) (4 - j). (* the tweak loop: j counts up to 4 *)

        (* while: code in the tweak loop *)
        - move=> z0. auto.
          move=> &hr [_ <-]. exact lt_incr. (* j grows by one, so the variant shrinks *)

        (* while: code before the tweak loop *)
        - auto. move=> &hr [#] <- <- <- hq hqu hst hen hact hnz <- j0. split.
          - exact lt_stop.                                          (* the tweak loop stops once its variant is <= 0 *)
          - move=> _.
            have hpos : 0 < bcnt ("_.[_]" lp0) ("_.[_]" ls0) 4.     (* a lane is busy, as act <> 0 *)
            - rewrite -hact.
              have : to_uint act{hr} <> 0.                          (* act is nonzero as an integer *)
              - apply/negP. move=> h0. apply hnz. apply W32.to_uint_eq. by rewrite h0 W32.to_uint0.
              have := W32.to_uint_cmp act{hr}. by smt().
            split.                                                  (* the round loop: entry, then exit *)
            - rewrite !bcnt0 /=. by rewrite hq hqu hst hen.         (* the round invariant holds for j = 0 *)
            - move=> act0 j1 lpos0 lstop0 q1. split.
              - by smt().                                           (* the round loop stops once its variant is <= 0 *)
              - move=> hj1 [#] hj10 hj14 hq1 _ _ _ _ hact0 hm0.     (* the round loop exit *)
                have hj4 : j1 = 4.                                  (* all lanes were visited *)
                - by smt().
                move: hact0 hm0. rewrite hj4. move=> hact0 hm0.     (* at j = 4 *)
                rewrite /SLH64.protect_32 hq1 hqu hst hen hact0 /=. (* protect_32 is the identity *)
                by smt().                                           (* the measure dropped by the busy lanes, at least 1 *)

    (* while: code before the refill loop *)
    - wp.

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
        - wp.

          while (true) (inc - w). (* the store loop: w counts up to inc *)

          (* while: code in the store loop *)
          - move=> z1. auto.
            move=> &hr [_ <-]. exact lt_incr. (* w grows by one, so the variant shrinks *)

          (* while: code before the store loop *)
          - auto. move=> &hr [#] hj0 hj4 -> hq hqu hst hen -> hact hj <- /=.
            rewrite /SLH64.protect_32 neq01 and01 /=.            (* the flags as conditions *)
            rewrite /SLH64.protect_32 !W2u32.to_uint_zeroextu64. (* the queue lookups as indices *)
            move=> w0. split.
            - exact lt_stop.                                     (* the store loop stops once its variant is <= 0 *)
            - move=> _ w1. split.
              - exact lt_stop.                                   (* the load loop stops once its variant is <= 0 *)
              - move=> _.
                have hend := queue_end queue{hr} st{hr} en{hr} q{hr} nq_s{hr} hq hqu hst hen. (* past the queue end, the next chain is empty *)
                move: hend.                                      (* generalize ... *)
                move: (st{hr}.[to_uint queue{hr}.[to_uint q{hr}]]) (en{hr}.[to_uint queue{hr}.[to_uint q{hr}]]). (* ... the start and the stop of the next chain *)
                move=> sn es hend.                               (* the next chain in the queue: start sn, stop es *)
                have := round_step4 lpos{hr} lstop{hr} lpos{hr} lstop{hr} q{hr} nq_s{hr} act{hr} sn es j{hr}
                          (measure ("_.[_]" lpos{hr}) ("_.[_]" lstop{hr}) q{hr} nq_s{hr} 4
                           + bcnt ("_.[_]" lpos{hr}) ("_.[_]" lstop{hr}) j{hr}) _ hq hend _ hact _.
                - by done.
                - by move=> k _.                                 (* no ghost lanes here: compare the lanes with themselves *)
                - done.
                move=> /= [#] h1 _ h3 _.
                rewrite h1 hqu hst hen h3 /=.                    (* the invariant holds for j + 1 ... *)
                by smt().                                        (* ... and j grows by one *)

      (* while: code before the first round loop *)
      - wp. call Adrs.adrs_clone_terminates. (* ADRS: adrs_clone always terminates *)
        call Misc.copy_nbytes_terminates.    (* MISC: copy_nbytes always terminates *)

        while (true) (4 - j). (* the lane-clear loop: j counts up to 4 *)

        (* while: code in the lane-clear loop *)
        - move=> z. wp.

          while (true) (inc - w). (* the clear loop: w counts up to inc *)

          (* while: code in the clear loop *)
          - move=> z0. auto.
            move=> &hr [_ <-]. exact lt_incr. (* w grows by one, so the variant shrinks *)

          (* while: code before the clear loop *)
          - auto. move=> &hr [_ <-] /= w0. split.
            - exact lt_stop.      (* the clear loop stops once its variant is <= 0 *)
            - move=> _. by smt(). (* j grows by one, so the variant shrinks *)

        (* while: code before the lane-clear loop *)
        - wp.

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
            - wp.

              while (0 <= i <= spx_len /\ to_uint nq <= i /\ one = W32.one) (spx_len - i). (* the queue loop: queue the chains with start < stop *)

              (* while: code in the queue loop *)
              - move=> z. auto.
                move=> &hr [#] hi0 hi1 hnq -> hi <- /=.
                rewrite /SLH64.protect_32 w32_flagc. (* nq grows by at most one ... *)
                - move=> _. have := lt_lanes_modulus. have := lt_spx_len_lanes.
                  by smt(W32.max_uintS).             (* ... without wrap-around, as nq <= i < spx_len *)
                - by smt().

              (* while: code before the queue loop *)
              - wp.

                while (true) (inc - i). (* the queue-init loop: i counts up to inc *)

                (* while: code in the queue-init loop *)
                - move=> z. auto.
                  move=> &hr [_ <-]. exact lt_incr. (* i grows by one, so the variant shrinks *)

                (* while: code before the queue-init loop *)
                - auto. move=> _ _ /= i0. split.
                  - exact lt_stop.                               (* the queue-init loop stops once its variant is <= 0 *)
                  - move=> _ en0 i1 nq0 queue0 st0. split.
                    - move=> _. exact lt_stop.                   (* the queue loop stops once its variant is <= 0 *)
                    - move=> hi1 [#] hi10 hi11 hnq i2. split.
                      - exact lt_stop.                           (* the copy-in loop stops once its variant is <= 0 *)
                      - move=> _ i3. split.
                        - exact lt_stop.                         (* the zero-fill loop stops once its variant is <= 0 *)
                        - move=> _ j0 lpos0 lstop0. split.
                          - exact lt_stop.                       (* the lane-clear loop stops once its variant is <= 0 *)
                          - move=> _.
                            have hqu : queue0.[to_uint (zeroextu64 nq0) <- W32.of_int spx_len].[to_uint nq0]
                                       = W32.of_int spx_len.     (* the end-of-queue mark at nq <= spx_len *)
                            - rewrite W2u32.to_uint_zeroextu64 Array_wots_lanes.set_eqiE //.
                              have := lt_spx_len_lanes. have := W32.to_uint_cmp nq0. by smt().
                            have hst : forall (a : W32.t Array_wots_lanes.t), a.[spx_len <- W32.zero].[spx_len] = W32.zero. (* entry spx_len of the cleared start and stop *)
                            - move=> a. rewrite Array_wots_lanes.set_eqiE //. (* the empty chain at spx_len *)
                              have := lt_spx_len_lanes. have := ge0_spx_len. by smt().
                            rewrite hqu !hst /=.                 (* the end mark and the empty chain *)
                            split.                               (* the first round loop: entry, then exit *)
                            - split.                             (* entry *)
                              - by have := W32.to_uint_cmp nq0.
                              - by rewrite bcnt0.                (* the first round invariant holds for j = 0 *)
                            - move=> act j lpos lstop q. split.
                              - by smt().                        (* the first round loop stops once its variant is <= 0 *)
                              - move=> hj [#] hj0 hj4 hq hact.   (* the first round loop exit *)
                                have hj' : j = 4.                (* all lanes were filled *)
                                - by smt().
                                split.                           (* the refill loop: entry, then exit *)
                                - rewrite /SLH64.protect_32 hq hact hj'. done. (* the refill invariant holds *)
                                - move=> act0 lpos1 lstop1 q_s. split.
                                  - move=> [hqs hact0] hm. apply W32.to_uint_eq. (* the refill loop stops once its measure is <= 0 *)
                                    rewrite hact0 W32.to_uint0. exact (measure_stop _ _ _ _ _ hqs hm).
                                  - move=> _ _ i. exact lt_stop. (* the copy-out loop stops once its variant is <= 0 *)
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
   T_len of the len chain ends from the PRF-derived secret values. *)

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

(* The copy of an ADRS, as a contract on its words (AdrsT states it on
   its bytes). *)
lemma adrs_clone_eq (_a : W32.t Array8.t) :
  hoare [ M.__adrs_clone : adrs = _a ==> res = _a ].
proof.
  proc. (* replace M.__adrs_clone by its body *)

  (* while: code in the copy loop; words below 2 i are copied *)
  while (adrs = _a /\ 0 <= i <= 4 /\ forall j, 0 <= j < 2 * i => adrs_new.[j] = _a.[j]).
  - auto.
    move=> &hr [#] -> hi0 _ hprev hi4 /=.        (* one 64-bit word *)
    rewrite (copy64 _a adrs_new{hr} i{hr}) 1:/#. (* it sets words 2i and 2i + 1 (AdrsProps) *)
    split.
    - by smt().                                  (* the counter stays in range *)
    - move=> j hj.                               (* word j below 2(i + 1) *)
      rewrite !get_setE 1,2:/#.                  (* as ifs *)
      by smt().                                  (* a new word, or an old one *)

  (* while: code before the copy loop *)
  - auto.
    move=> &hr -> /=.
    split.
    - by smt().                  (* the invariant holds at entry *)
    - move=> a i hi [#] _ hi4 h. (* at exit, i = 4 *)
      apply Array8.tP => j hj.   (* compare word by word *)
      by smt().                  (* all 8 words are copied *)
qed.

(* The copy of n bytes, as a contract on arrays (MiscT states it on
   their lists). *)
lemma copy_nbytes_eq (_x : W8.t Array_spx_n.t) :
  hoare [ M.__copy_nbytes : in_0 = _x ==> res = _x ].
proof.
    conseq (Misc.copy_nbytes_correct (to_list _x)). (* MISC: the copy, on lists *)
    - by move=> &hr ->.                             (* the argument's list *)
    - move=> &hr r hr.                              (* the result r *)
      by apply Array_spx_n.to_list_inj.             (* the same list: the same array *)
qed.

(* len is between 35 and 67 (n between 16 and 32), so the batch counts
   below fit in a 64-bit word. *)
lemma spx_len_bounds : 35 <= spx_len <= 67.
proof.
  have := Hash.spx_n_bounds.  (* 16 <= n <= 32 ... *)
  rewrite /spx_len /spx_len1. (* ... and len = (8n + 3)/4 + 3 *)
  smt().                      (* so 35 <= len <= 67 *)
qed.

(* ------------------------------------------------------------------ *)
(* The parameters of the specification as the model's constants, and the
   facts shared by the proofs of Algorithms 6 to 8. *)

(* n is the model's spx_n. *)
lemma p_n : R.p.`n = spx_n.
proof.
  rewrite /spx_n. (* per family *)
  by done.
qed.

(* w - 1 = 15. *)
lemma p_w1 : w R.p - 1 = 15.
proof.
  by rewrite /w Encoding.p_lgw. (* 2^4 - 1 *)
qed.

(* len = len_1 + len_2 is the model's spx_len. *)
lemma p_len : len R.p = spx_len.
proof.
  by rewrite /len /spx_len Encoding.len1E Encoding.len2E. (* 2n + 3 *)
qed.

(* A WOTS+ signature is len blocks of n bytes. *)
lemma wots_sigE : wots_sig = spx_len * spx_n.
proof.
  by rewrite /wots_sig. (* by definition *)
qed.

(* PRF gives n bytes. *)
lemma size_PRF (ps s : bytes) (a : adrs) : size (PRF R.p ps s a) = spx_n.
proof.
  rewrite /PRF Hash.p_shake /= FIPS202_Bytes.size_shake256. (* SHAKE256 to n bytes *)
  - smt(p_n Hash.spx_n_bounds).                             (* n >= 0 *)
  - by rewrite p_n.                                         (* n is spx_n *)
qed.

(* A chain keeps n bytes. *)
lemma size_chain (x : bytes) (i d : int) (ps : bytes) (a : adrs) :
  size x = spx_n => 0 <= d => size a = 32 => size (chain R.p x i d ps a) = spx_n.
proof.
  move=> hx hd ha.                                            (* d steps from i *)
  case: (d = 0) => [-> | hd0].                                (* none: the input *)
  - by rewrite chain0.
  - rewrite (_ : d = (d - 1) + 1) 1:/# chain_step //.         (* else the last step *)
    - by smt().
    - rewrite /F Hash.p_shake /= FIPS202_Bytes.size_shake256. (* is SHAKE256 to n bytes *)
      - smt(p_n Hash.spx_n_bounds).                           (* n >= 0 *)
      - by rewrite p_n.
qed.

(* The digits of __chain_lengths, entry by entry. *)
lemma digitsE (lens : W32.t Array_spx_len.t) (m : bytes) (c : int) :
  map W32.to_uint (to_list lens) = wots_digits R.p m => 0 <= c < spx_len =>
  to_uint lens.[c] = nth 0 (wots_digits R.p m) c.
proof.
  move=> <- hc. (* the digits are the array *)
  by rewrite (nth_map W32.zero) ?Array_spx_len.size_to_list 1:/# /Array_spx_len.to_list nth_mkseq. (* entry c of it *)
qed.

(* Every WOTS digit of an n-byte message is a base-w digit: 0 <= d < w = 16. *)
lemma wots_digits_range (m : W8.t Array_spx_n.t) (c : int) :
  0 <= c < spx_len => 0 <= nth 0 (wots_digits R.p (to_list m)) c < 16.
proof.
  move=> hc.                                                            (* a chain index *)
  have hn := Hash.spx_n_cases.                                          (* n is 16, 24 or 32 *)
  have hs1 : spx_len1 = 2 * spx_n.                                      (* 2n digits of 4 bits *)
  - rewrite /spx_len1 => /#.
  rewrite /wots_digits /= Encoding.p_lgw Encoding.len1E Encoding.len2E. (* message digits, then checksum digits *)
  have hm1 : cdiv (spx_len1 * 4) 8 <= size (to_list m).                 (* the message has the bytes for them *)
  - rewrite hs1 Array_spx_n.size_to_list /cdiv => /#.
  have hsz : size (base_2b (to_list m) 4 spx_len1) = spx_len1.          (* there are len_1 message digits *)
  - rewrite /base_2b base_2b_state //.                                  (* the closed form of base_2b *)
    by rewrite /= size_mkseq.                                           (* a sequence of len_1 *)
  rewrite nth_cat hsz.                                                  (* digit c is in one of the two parts *)
  case: (c < spx_len1) => hc1.                                          (* a message digit *)
  - have := base_2b_range (to_list m) 4 spx_len1 c _ _ _ => // /#.      (* is 4 bits *)
  - pose cs := toByte _ _.                                              (* or a checksum digit *)
    have := base_2b_range cs 4 3 (c - spx_len1) _ _ _ => //.            (* also 4 bits *)
    - smt(spx_len_bounds).                                              (* one of the 3 *)
    - by rewrite /cs size_toByte.                                       (* of the 2 checksum bytes *)
qed.

(* The len secret values (wots_sk_x4): chain c of the result is
   PRF(PK.seed, SK.seed, ADRS) with the chain address c and hash address 0
   in the secret-key ADRS (Algorithm 6, line 5). Four lanes per batch,
   each a thash_x4 lane (HashT): for SHAKE, PRF is F with SK.seed as the
   message.

   Implementation: M.wots_sk_x4 (Jasmin).
   Specification:  PRF (FIPS205_Hash). *)
lemma wots_sk_x4_correct (_sk _ps : W8.t Array_spx_n.t) (_sa : W32.t Array8.t) :
  hoare [ M.wots_sk_x4 :
       skseed = _sk /\ pkseed = _ps /\ skadrs = _sa
    ==>
       forall c t, 0 <= c < spx_len => 0 <= t < spx_n =>
         res.[c * spx_n + t]
         = nth W8.zero (PRF R.p (to_list _ps) (to_list _sk) (adrs_of _sa.[6 <- W32.of_int c].[7 <- W32.zero])) t ].
proof.
  proc.                                   (* replace the procedure by its body *)
  have hl := spx_len_bounds.              (* 35 <= len <= 67 *)
  have hn := Hash.spx_n_cases.            (* n is 16, 24 or 32 *)
  pose nb := (spx_len + 3) %/ 4 * 4 %/ 4. (* the number of batches *)
  have hnb : nb = (spx_len + 3) %/ 4.     (* is (len + 3)/4 *)
  - by smt().

  while (0 <= i <= inc /\ inc = wots_sig %/ 8
    /\ (forall c t, 0 <= c < 4 * nb => 0 <= t < spx_n =>
          work.[c * spx_n + t]
          = nth W8.zero (PRF R.p (to_list _ps) (to_list _sk) (adrs_of _sa.[6 <- W32.of_int c].[7 <- W32.zero])) t)
    /\ forall k, 0 <= k < 8 * i => chains.[k] = work.[k]). (* the copy out: bytes below 8i are copied *)

  (* while: code in the copy loop *)
  - auto => &hr [#] hi0 hi1 -> hwork hcopy hi /=.                      (* one 64-bit word *)
    have hws := wots_sigE.                                             (* the sizes *)
    have hwl : wots_lanes_bytes = wots_lanes * spx_n.                  (* ... *)
    - by rewrite /wots_lanes_bytes.
    have hwl4 : wots_lanes = 4 * ((spx_len + 3) %/ 4).                 (* ... *)
    - by rewrite /wots_lanes.
    split.                                                             (* the counter stays in range *)
    - by smt().
    - split.                                                           (* work is unchanged *)
      - by [].
      - move=> k hk.                                                   (* byte k below 8(i + 1) *)
        rewrite Array_wots_sig.initiE 1:/# /=.                         (* byte k of the result *)
        have hsl : wots_sig <= wots_lanes_bytes.                       (* the chains fit in the lanes *)
        - rewrite hws hwl hwl4.                                        (* len n <= 4((len + 3)/4) n *)
          apply StdOrder.IntOrder.ler_wpmul2r => /#.                   (* by len <= 4((len + 3)/4) *)
        have hn8 : 8 * (i{hr} + 1) <= wots_sig.                        (* the word is inside the chains *)
        - by smt().
        rewrite WArray_wots_sig.get8_set64E 1,2:/#.                    (* as an if on the written word *)
        case: (8 * i{hr} <= k < 8 * (i{hr} + 1)) => hk8 /=.            (* inside the written word or not *)
        - rewrite WArray_wots_lanes_bytes.get64E W8u8.pack8bE 1:/# W8u8.Pack.initiE 1:/# /=. (* inside: byte k - 8i of the read word *)
          by rewrite /init8 WArray_wots_lanes_bytes.initiE 1:/# /= /#. (* which is byte k of work *)
        - by rewrite /init8 /get8 WArray_wots_sig.initiE 1:/# /= hcopy 1:/#. (* outside: by the invariant *)

  (* while: code before the copy loop *)
  - wp. (* the copy-out counter *)

    while (0 <= to_uint batch <= nb /\ seed = _ps /\ adrs_s = _sa
      /\ (forall l t, 0 <= l < 4 => 0 <= t < spx_n => seeds.[l * spx_n + t] = _sk.[t])
      /\ (forall c t, 0 <= c < 4 * to_uint batch => 0 <= t < spx_n =>
            work.[c * spx_n + t]
            = nth W8.zero (PRF R.p (to_list _ps) (to_list _sk) (adrs_of _sa.[6 <- W32.of_int c].[7 <- W32.zero])) t)). (* the batches: chains below 4 batch are done *)

    (* while: code in the batch loop *)
    - wp.                                                              (* the batch counter, the write of the lanes *)
      ecall (Hash.thash_x4_n_correct (to_list seed) adrs_s w67 seeds). (* the four PRFs (HashT) *)
      wp.                                                              (* the offset, the lanes read *)

      while (0 <= j <= 4 /\ 0 <= to_uint batch < nb /\ to_uint cha = 4 * to_uint batch + j /\ zero = W32.zero
        /\ forall l, 0 <= l < j => to_uint w67.[2 * l] = 4 * to_uint batch + l /\ w67.[2 * l + 1] = W32.zero). (* the chain addresses: lane l gets chain 4 batch + l, hash 0 *)

      (* while: code in the lane loop *)
      - auto => &hr [#] hj0 _ hb0 hb1 hcha -> hw hj /=. (* one lane *)
        split.                                          (* the counters stay in range *)
        - by smt().
        - split.
          - by done.
          - split.                                      (* cha, then the addresses *)
            - rewrite w32_incS 1:/#.                    (* cha + 1 does not overflow *)
              smt().                                    (* so it is 4 batch + j + 1 *)
            - move=> l hl'.                             (* lane l below j + 1 *)
              rewrite !Array8.get_setE 1..4:/#.         (* as ifs *)
              smt().                                    (* the new lane, or an old one by the invariant *)

      (* while: code before the lane loop *)
      - auto => &hr [#] hb0 hb1 -> -> hseeds hwork hlt /=.             (* the batch around the address loop *)
        have hlt' : to_uint batch{hr} < nb.                            (* batch is below the count *)
        - move: hlt.                                                   (* as integers *)
          rewrite W64.ultE W64.of_uintK modz_small 2:// => /#.
        have hb32 : to_uint (truncateu32 batch{hr} `<<` W8.of_int 2) = 4 * to_uint batch{hr}. (* the first chain of the batch *)
        - rewrite CircuitBindings.BSW32.BVA_shls_Top_CircuitBindings_BSW_W_t_Top_JWord_W8_t.bvshlsP. (* a shift is a product *)
          rewrite to_uint_truncateu32 W8.of_uintK /=.                  (* of batch by 4 *)
          rewrite (modz_small (to_uint batch{hr})) 1:/# modz_small /#. (* no overflow: batch < 17 *)
        split.                                                         (* the address loop invariant holds at entry *)
        - by smt().
        - move=> cha0 j0 w67_0 hj0 [#] hj00 hj04 _ _ _ hw result hres. (* after the address loop and the PRFs *)
          have hwl : wots_lanes_bytes = wots_lanes * spx_n.            (* the sizes *)
          - by rewrite /wots_lanes_bytes.
          have hwl4 : wots_lanes = 4 * ((spx_len + 3) %/ 4).           (* ... *)
          - by rewrite /wots_lanes.
          have hsk : sk_bytes = 4 * spx_n.                             (* ... *)
          - by rewrite /sk_bytes.
          have hb1' : to_uint (batch{hr} + W64.one) = to_uint batch{hr} + 1. (* batch + 1 does not overflow *)
          - by rewrite W64.to_uintD_small W64.to_uint1 /#.             (* batch < 17 *)
          have hoff : to_uint (batch{hr} * W64.of_int (4 * spx_n)) = to_uint batch{hr} * (4 * spx_n). (* the byte offset of the batch *)
          - rewrite W64.to_uintM_small W64.of_uintK modz_small 1,3:/#. (* no overflow ... *)
            case: hn => [|[|]] -> /= /#.                               (* ... for each n *)
            by [].                                                     (* the product itself *)
          rewrite hb1' hoff.                                           (* as integers *)
          split.                                                       (* the batch counter stays in range *)
          - by smt().
          - split.                                                     (* seeds is unchanged *)
            - by [].
            - move=> c t hc ht.                                        (* byte t of chain c below 4(batch + 1) *)
              have hcn : (c + 1) * spx_n <= wots_lanes_bytes.          (* chain c fits in work *)
              - rewrite hwl hwl4.                                      (* (c + 1) n <= 4((len + 3)/4) n *)
                apply StdOrder.IntOrder.ler_wpmul2r => /#.             (* by c < 4 nb *)
              have hc0 : 0 <= c * spx_n.                               (* the chain offset is nonnegative *)
              - apply StdOrder.IntOrder.mulr_ge0 => /#.
              rewrite Array_wots_lanes_bytes.initiE 1:/# /=.           (* byte c n + t of work *)
              case: (c < 4 * to_uint batch{hr}) => hcb.                (* an earlier chain or one of this batch *)
              - have hcb' : (c + 1) * spx_n <= to_uint batch{hr} * (4 * spx_n). (* earlier: below the written lanes *)
                - have -> : to_uint batch{hr} * (4 * spx_n) = (4 * to_uint batch{hr}) * spx_n by ring. (* 4 batch n *)
                  apply StdOrder.IntOrder.ler_wpmul2r => /#.           (* by c < 4 batch *)
                rewrite (_ : !(to_uint batch{hr} * (4 * spx_n) <= c * spx_n + t < to_uint batch{hr} * (4 * spx_n) + sk_bytes)) 1:/# /=. (* not written *)
                by apply hwork => /#.                                  (* by the invariant *)
              - have hcl : 0 <= c - 4 * to_uint batch{hr} < 4.         (* this batch: lane c - 4 batch *)
                - by smt().
                pose l := c - 4 * to_uint batch{hr}.                   (* call it l *)
                have -> : c * spx_n + t - to_uint batch{hr} * (4 * spx_n) = l * spx_n + t. (* byte t of lane l *)
                - rewrite /l.
                  by ring.
                have hin : to_uint batch{hr} * (4 * spx_n) <= c * spx_n + t < to_uint batch{hr} * (4 * spx_n) + sk_bytes. (* inside the written lanes *)
                - have -> : c * spx_n = to_uint batch{hr} * (4 * spx_n) + l * spx_n. (* c n = 4 batch n + l n *)
                  - rewrite /l.
                    by ring.
                  have : 0 <= l * spx_n.                               (* l n >= 0 *)
                  - apply StdOrder.IntOrder.mulr_ge0 => /#.
                  have : (l + 1) * spx_n <= 4 * spx_n.                 (* (l + 1) n <= 4n *)
                  - apply StdOrder.IntOrder.ler_wpmul2r => /#.
                  smt().                                               (* so inside *)
                rewrite hin /=.                                        (* the lanes byte *)
                have -> : result.[l * spx_n + t] = nth W8.zero (Hash.lane result l) t. (* byte t of lane l *)
                - by rewrite /Hash.lane nth_mkseq.
                rewrite hres 1:/#.                                     (* lane l is F of PK.seed, its ADRS and its seed (HashT) *)
                have hseedl : Hash.lane seeds{hr} l = to_list _sk.     (* the seed of lane l is SK.seed *)
                - apply (eq_from_nth W8.zero).                         (* byte by byte *)
                  - by rewrite /Hash.lane size_mkseq Array_spx_n.size_to_list. (* n bytes each *)
                  - move=> k.                                          (* byte k *)
                    rewrite /Hash.lane size_mkseq => hk.
                    rewrite nth_mkseq 1:/# /= hseeds 1,2:/#.           (* by the seeds invariant *)
                    rewrite -Array_spx_n.get_to_list.                  (* as a list *)
                    apply nth_change_dfl.                              (* the default does not matter *)
                    by rewrite Array_spx_n.size_to_list.               (* k is in range *)
                have hadrs : Hash.lane_adrs _sa w67_0 l = _sa.[6 <- W32.of_int c].[7 <- W32.zero]. (* the ADRS of lane l *)
                - rewrite /Hash.lane_adrs.                             (* chain and hash words from w67 *)
                  have [h0 h1] := hw l _.                              (* lane l of w67 *)
                  - by smt().
                  rewrite h1.                                          (* hash address 0 *)
                  congr.                                               (* the chain address *)
                  congr.
                  by rewrite -(W32.to_uintK w67_0.[2 * l]) h0 /l /#.   (* is 4 batch + l = c *)
                by rewrite hseedl hadrs /PRF /F.                       (* and PRF is F with SK.seed as the message *)

    (* while: code before the batch loop *)
    - wp. (* batch <- 0 *)

      while (seed = _ps /\ adrs_s = _sa /\ skseed = _sk /\ 0 <= j <= 4
        /\ forall l t, 0 <= l < j => 0 <= t < spx_n => seeds.[l * spx_n + t] = _sk.[t]). (* SK.seed in every lane: lanes below j are done *)

      (* while: code in the lane loop *)
      - wp.                                                 (* the write of lane j *)
        ecall (copy_nbytes_eq skseed).                      (* the copy is SK.seed (HashT) *)
        auto => &hr [#] -> -> -> hj0 _ hseeds hj aux -> /=. (* one lane *)
        split.                                              (* the counter stays in range *)
        - by smt().
        - move=> l t hl' ht.                                (* byte t of lane l below j + 1 *)
          have h0 : 0 <= l * spx_n.                         (* the lane offset is nonnegative *)
          - apply StdOrder.IntOrder.mulr_ge0 => /#.
          have h4 : (l + 1) * spx_n <= 4 * spx_n.           (* lane l fits in the seeds *)
          - apply StdOrder.IntOrder.ler_wpmul2r => /#.
          rewrite Array_sk_bytes.initiE /=.                 (* byte l n + t of the seeds *)
          - by rewrite /sk_bytes /#.
          - case: (l = j{hr}) => hlj.                       (* the new lane or an old one *)
            - have -> : l * spx_n + t - j{hr} * spx_n = t.  (* the new lane: byte t *)
              - rewrite hlj.
                by ring.
              by rewrite hlj /= /#.                         (* of SK.seed *)
            - have hlt : (l + 1) * spx_n <= j{hr} * spx_n.  (* an old lane: below lane j *)
              - apply StdOrder.IntOrder.ler_wpmul2r => /#.
              rewrite (_ : !(j{hr} * spx_n <= l * spx_n + t < j{hr} * spx_n + spx_n)) 1:/# /=. (* not written *)
              by apply hseeds => /#.                        (* by the invariant *)

      (* while: code before the lane loop *)
      - wp.                                                       (* j <- 0 *)
        ecall (adrs_clone_eq skadrs).                             (* the ADRS copy is ADRS (AdrsT) *)
        ecall (copy_nbytes_eq pkseed).                            (* the PK.seed copy is PK.seed (HashT) *)
        auto => &hr [#] -> -> -> /=.                              (* the arguments *)
        move=> _ -> _ -> /=.                                      (* the copies *)
        split.                                                    (* the seeds invariant holds at entry *)
        - by smt().
        - move=> j0 seeds0 hj [#] hj0 hj4 hseeds.                 (* after the seeds loop *)
          have hws := wots_sigE.                                  (* the size of the chains *)
          split.                                                  (* the batch invariant holds at entry *)
          - by smt().
          - move=> batch0 work0 hb [#] hb0 hb1 hwork.             (* after the batches *)
            have hbn : to_uint batch0 = nb.                       (* all nb batches are done *)
            - move: hb.                                           (* as integers *)
              rewrite W64.ultE W64.of_uintK modz_small 2:// => /#.
            move=> hwork'.                                        (* the chains of work *)
            split.                                                (* the copy-out invariant at entry *)
            - split.                                              (* nothing copied yet: 0 <= wots_sig/8 *)
              - by smt().
              - split.                                            (* and no byte below 0 *)
                - move=> c t hc ht.                               (* work holds the 4 nb chains *)
                  apply hwork' => /#.
                - by smt().
            - move=> chains0 i0 hi [#] hi0 hi1 _ hcopy c t hc ht. (* after the copy out: byte t of chain c *)
              have h0 : 0 <= c * spx_n.                           (* the chain offset is nonnegative *)
              - apply StdOrder.IntOrder.mulr_ge0 => /#.
              have h1 : (c + 1) * spx_n <= spx_len * spx_n.       (* chain c fits in the chains *)
              - apply StdOrder.IntOrder.ler_wpmul2r => /#.
              have h8 : 8 * (wots_sig %/ 8) = wots_sig.           (* the chains are whole 64-bit words *)
              - rewrite hws.                                      (* n is a multiple of 8 *)
                case: hn => [|[|]] -> /#.
              rewrite hcopy.                                      (* the byte was copied from work *)
              - by smt().
              - by apply hwork' => /#.                            (* where it is the PRF byte *)
qed.

(* The same for the wrapper __wots_sk_x4.

   Implementation: M.__wots_sk_x4 (Jasmin).
   Specification:  PRF (FIPS205_Hash). *)
lemma wots_sk_x4_wrap_correct (_sk _ps : W8.t Array_spx_n.t) (_sa : W32.t Array8.t) :
  hoare [ M.__wots_sk_x4 :
       skseed = _sk /\ pkseed = _ps /\ skadrs = _sa
    ==>
       forall c t, 0 <= c < spx_len => 0 <= t < spx_n =>
         res.[c * spx_n + t]
         = nth W8.zero (PRF R.p (to_list _ps) (to_list _sk) (adrs_of _sa.[6 <- W32.of_int c].[7 <- W32.zero])) t ].
proof.
  proc.                                  (* replace the procedure by its body *)
  wp.                                    (* the copy of the result *)
  call (wots_sk_x4_correct _sk _ps _sa). (* the one call *)
  by auto.
qed.

(* The start value of chain c in __wots_chains_x4: its n bytes of the
   chains, or zero for the padding chains c >= len. *)
op chain_in (ch : W8.t Array_wots_sig.t) (c : int) : bytes =
  mkseq (fun k => if c < spx_len then ch.[c * spx_n + k] else W8.zero) spx_n.

(* A chain start has n bytes. *)
lemma size_chain_in (ch : W8.t Array_wots_sig.t) (c : int) : size (chain_in ch c) = spx_n.
proof.
  rewrite size_mkseq. (* n >= 0 *)
  by done.
qed.

(* A signature-sized array is the concatenation of its len blocks. *)
lemma to_list_blocks (r : W8.t Array_wots_sig.t) (f : int -> bytes) :
  (forall c, 0 <= c < spx_len => size (f c) = spx_n) =>
  (forall c t, 0 <= c < spx_len => 0 <= t < spx_n => r.[c * spx_n + t] = nth W8.zero (f c) t) =>
  to_list r = flatten (map f (range 0 spx_len)).
proof.
  move=> hf hr.                                                         (* n bytes per block, byte by byte *)
  have hn := Hash.spx_n_bounds.                                         (* n >= 16 *)
  have hsz : forall x, x \in map f (range 0 spx_len) => size x = spx_n. (* every block has n bytes *)
  - move=> x /mapP [c [/mem_range hc ->]].                              (* by hf *)
    by apply hf.
  apply (eq_from_nth W8.zero).                                          (* byte by byte *)
  - rewrite Array_wots_sig.size_to_list (EclibExtra.size_flatten' spx_n) // size_map size_range wots_sigE. (* len n bytes *)
    smt(spx_len_bounds).                                                (* on both sides *)
  - move=> i.                                                           (* byte i *)
    rewrite Array_wots_sig.size_to_list wots_sigE => hi.
    have hc : 0 <= i %/ spx_n < spx_len.                                (* is in block i div n *)
    - split.                                                            (* both bounds *)
      - by smt(divz_ge0).
      - move=> _.
        rewrite ltz_divLR /#.
    rewrite (BitEncoding.BitChunking.nth_flatten W8.zero spx_n).        (* byte i mod n of it *)
    - by apply/List.allP.
    - rewrite (nth_map 0 []) 1:size_range 1:/# nth_range 1:/# /=.       (* block i div n is f (i div n) *)
      rewrite -hr 1,2:/#.                                               (* by hr *)
      rewrite /Array_wots_sig.to_list nth_mkseq /= -?divz_eq //.        (* at (i div n) n + i mod n = i *)
      by smt(wots_sigE).
qed.

(* Chain start c is block c of the array. *)
lemma chain_in_slice (ch : W8.t Array_wots_sig.t) (c : int) :
  0 <= c < spx_len => chain_in ch c = slice (to_list ch) (c * spx_n) ((c + 1) * spx_n).
proof.
  move=> hc.                                                             (* a chain *)
  have hn := Hash.spx_n_bounds.                                          (* n >= 16 *)
  have hlt : (c + 1) * spx_n <= wots_sig.                                (* block c is in the array *)
  - rewrite wots_sigE.
    apply StdOrder.IntOrder.ler_pmul2r => /#.
  apply (eq_from_nth W8.zero).                                           (* byte by byte *)
  - rewrite size_chain_in size_slice ?Array_wots_sig.size_to_list => /#. (* n bytes each *)
  - move=> k.                                                            (* byte k *)
    rewrite size_chain_in => hk.
    rewrite nth_mkseq 1:/# /= (_ : c < spx_len) 1:/# /=.                 (* of the chain start *)
    rewrite /slice nth_take 1,2:/# nth_drop 1,2:/#.                      (* and of the slice *)
    rewrite /Array_wots_sig.to_list nth_mkseq // => /#.                  (* are byte c n + k *)
qed.

(* The secret values of wots_sk_x4 are the chain starts of Algorithms 6
   and 7: PRF with the secret-key ADRS, chain address c. *)
lemma chain_in_PRF (sk : W8.t Array_wots_sig.t) (ps ss : bytes) (ak : W32.t Array8.t) (a : adrs) (y k c : int) :
  adrs_of ak = setKeyPairAddress (setTypeAndClear a y) k => size a = 32 => 0 <= c < spx_len =>
  (forall c t, 0 <= c < spx_len => 0 <= t < spx_n =>
     sk.[c * spx_n + t] = nth W8.zero (PRF R.p ps ss (adrs_of ak.[6 <- W32.of_int c].[7 <- W32.zero])) t) =>
  chain_in sk c = PRF R.p ps ss (setChainAddress (adrs_of ak) c).
proof.
  move=> hak ha hc hsk.                                              (* a keyed ADRS, chain c *)
  apply (eq_from_nth W8.zero).                                       (* byte by byte *)
  - by rewrite size_chain_in size_PRF.                               (* n bytes each *)
  - move=> t.                                                        (* byte t *)
    rewrite size_chain_in => ht.
    rewrite nth_mkseq 1:/# /= (_ : c < spx_len) 1:/# /= hsk 1,2:/#.  (* of the PRF output *)
    rewrite adrs_of_chain_hash W32.to_uint0 W32.of_uintK modz_small. (* chain address c, hash address 0 (AdrsProps) *)
    - by smt(spx_len_bounds).
    - by rewrite hak keyed_hash0.                                    (* whose hash address is already 0 *)
qed.

(* The len chains (wots_chains_x4): chain c of the result is chain c of
   the input taken w - 1 = 15 steps, with chain address c in ADRS
   (Algorithm 6, lines 7-8). Four chains per batch, each step a thash_x4
   lane (HashT).

   Implementation: M.wots_chains_x4 (Jasmin).
   Specification:  chain (FIPS205_WOTS). *)
lemma wots_chains_x4_correct (_ch : W8.t Array_wots_sig.t) (_ps : W8.t Array_spx_n.t) (_a : W32.t Array8.t) :
  hoare [ M.wots_chains_x4 :
       chains = _ch /\ pkseed = _ps /\ adrs = _a
    ==>
       forall c t, 0 <= c < spx_len => 0 <= t < spx_n =>
         res.[c * spx_n + t]
         = nth W8.zero (chain R.p (chain_in _ch c) 0 15 (to_list _ps) (setChainAddress (adrs_of _a) c)) t ].
proof.
  proc.                                         (* replace the procedure by its body *)
  have hl := spx_len_bounds.                    (* 35 <= len <= 67 *)
  have hn := Hash.spx_n_cases.                  (* n is 16, 24 or 32 *)
  pose nb := (spx_len + 3) %/ 4 * 4 %/ 4.       (* the number of batches *)
  have hnb : nb = (spx_len + 3) %/ 4.           (* is (len + 3)/4 *)
  - by smt().
  have hws := wots_sigE.                        (* the size of the chains *)
  have hwl : wots_lanes_bytes = 4 * nb * spx_n. (* the size of work *)
  - by rewrite /wots_lanes_bytes /wots_lanes hnb.
  have hsl : wots_sig <= wots_lanes_bytes.      (* the chains fit in work *)
  - rewrite hws hwl.                            (* len n <= 4 nb n *)
    apply StdOrder.IntOrder.ler_wpmul2r => /#.  (* by len <= 4 nb *)
  have h8 : 8 * (wots_sig %/ 8) = wots_sig.     (* the chains are whole 64-bit words *)
  - rewrite hws.                                (* n is a multiple of 8 *)
    case: hn => [|[|]] -> /#.

  while (0 <= i <= inc /\ inc = wots_sig %/ 8
    /\ (forall c t, 0 <= c < nb * 4 => 0 <= t < spx_n =>
          work.[c * spx_n + t]
          = nth W8.zero (chain R.p (chain_in _ch c) 0 15 (to_list _ps) (setChainAddress (adrs_of _a) c)) t)
    /\ forall k, 0 <= k < 8 * i => chains.[k] = work.[k]). (* the copy out: bytes below 8i are copied *)

  (* while: code in the copy loop *)
  - auto => &hr [#] hi0 hi1 -> hwork hcopy hi /=.                      (* one 64-bit word *)
    split.                                                             (* the counter stays in range *)
    - by smt().
    - split.                                                           (* work is unchanged *)
      - by [].
      - move=> k hk.                                                   (* byte k below 8(i + 1) *)
        rewrite Array_wots_sig.initiE 1:/# /=.                         (* byte k of the result *)
        have hn8 : 8 * (i{hr} + 1) <= wots_sig.                        (* the word is inside the chains *)
        - by smt().
        rewrite WArray_wots_sig.get8_set64E 1,2:/#.                    (* as an if on the written word *)
        case: (8 * i{hr} <= k < 8 * (i{hr} + 1)) => hk8 /=.            (* inside the written word or not *)
        - rewrite WArray_wots_lanes_bytes.get64E W8u8.pack8bE 1:/# W8u8.Pack.initiE 1:/# /=. (* inside: byte k - 8i of the read word *)
          by rewrite /init8 WArray_wots_lanes_bytes.initiE 1:/# /= /#. (* which is byte k of work *)
        - by rewrite /init8 /get8 WArray_wots_sig.initiE 1:/# /= hcopy 1:/#. (* outside: by the invariant *)

  (* while: code before the copy loop *)
  - wp. (* the copy-out counter *)

    while (0 <= to_uint batch <= nb /\ seed = _ps /\ adrs_s = _a
      /\ forall c t, 0 <= c < nb * 4 => 0 <= t < spx_n =>
           work.[c * spx_n + t]
           = nth W8.zero (chain R.p (chain_in _ch c) 0 (if c < 4 * to_uint batch then 15 else 0) (to_list _ps) (setChainAddress (adrs_of _a) c)) t). (* the batches: chains below 4 batch took 15 steps, the others none *)

    (* while: code in the batch loop *)
    - wp. (* the batch counter *)

      while (0 <= to_uint batch < nb /\ seed = _ps /\ adrs_s = _a /\ 0 <= to_uint pos <= 15
        /\ to_uint boff = to_uint batch * (4 * spx_n)
        /\ (forall l, 0 <= l < 4 => to_uint w67.[2 * l] = 4 * to_uint batch + l)
        /\ forall c t, 0 <= c < nb * 4 => 0 <= t < spx_n =>
             work.[c * spx_n + t]
             = nth W8.zero (chain R.p (chain_in _ch c) 0 (if c < 4 * to_uint batch then 15 else if c < 4 * to_uint batch + 4 then to_uint pos else 0) (to_list _ps) (setChainAddress (adrs_of _a) c)) t). (* the steps: the chains of this batch took pos steps *)

      (* while: code in the step loop *)
      - wp. (* the write of the lanes, pos + 1 *)
        ecall (Hash.thash_x4_n_io_correct (to_list seed) adrs_s w67 lanes). (* one step of the four chains (HashT) *)
        wp. (* the lanes read *)

        while (0 <= j <= 4 /\ (forall l, 0 <= l < 4 => to_uint w67.[2 * l] = 4 * to_uint batch + l)
          /\ forall l, 0 <= l < j => w67.[2 * l + 1] = pos). (* the hash addresses: lane l gets pos *)

        (* while: code in the lane loop *)
        - auto => &hr [#] hj0 _ hw hp hj /=. (* one lane *)
          split.                             (* the counter stays in range *)
          - by smt().
          - split.                           (* the chain addresses, then the hash addresses *)
            - move=> l hl'.                  (* chain address of lane l *)
              rewrite Array8.get_setE 1:/#.  (* an odd word was written *)
              smt().                         (* so the even word is unchanged *)
            - move=> l hl'.                  (* hash address of lane l below j + 1 *)
              rewrite Array8.get_setE 1:/#.  (* as an if *)
              smt().                         (* the new lane, or an old one by the invariant *)

        (* while: code before the lane loop *)
        - auto => &hr [#] hb0 hb1 -> -> hp0 hp1 hoff hw hwork hlt /=. (* the step around the address loop *)
          split.                                                      (* the address loop invariant holds at entry *)
          - by smt().
          - move=> j0 w67_0 hj0 [#] hj00 hj04 hw' hodd result hres.   (* after the address loop and the hashes *)
            have hp15 : to_uint pos{hr} < 15.                         (* pos is below w - 1 *)
            - move: hlt.                                              (* as integers *)
              by rewrite W32.ultE W32.of_uintK.
            have hpS : to_uint (pos{hr} + W32.one) = to_uint pos{hr} + 1. (* pos + 1 does not overflow *)
            - rewrite w32_incS /#.
            have hsk : sk_bytes = 4 * spx_n.                          (* four lanes of n bytes *)
            - by rewrite /sk_bytes.
            have hsize : forall c s, 0 <= s => size (chain R.p (chain_in _ch c) 0 s (to_list _ps) (setChainAddress (adrs_of _a) c)) = spx_n.
            - move=> c s hs.                                          (* a chain of n bytes *)
              apply size_chain.
              - exact size_chain_in.
              - done.
              - by apply/size_setChainAddress/size_adrs_of.
            rewrite hpS.                                              (* as integers *)
            split.                                                    (* the counters, offset and chain addresses are unchanged *)
            - by done.
            - split.
              - by smt().
              - split.
                - by done.
                - split.
                  - by done.
                  - move=> c t hc ht.                                 (* byte t of chain c *)
                    have hc0 : 0 <= c * spx_n.                        (* the chain offset is nonnegative *)
                    - apply StdOrder.IntOrder.mulr_ge0 => /#.
                    have hcn : (c + 1) * spx_n <= wots_lanes_bytes.   (* chain c fits in work *)
                    - rewrite hwl (_ : 4 * nb * spx_n = (nb * 4) * spx_n) 1:/#. (* (c + 1) n <= 4 nb n *)
                      apply StdOrder.IntOrder.ler_wpmul2r => /#.      (* by c < 4 nb *)
                    rewrite Array_wots_lanes_bytes.initiE 1:/# /=.    (* byte c n + t of work *)
                    rewrite hoff hsk.                                 (* the written lanes, as integers *)
                    case: (4 * to_uint batch{hr} <= c < 4 * to_uint batch{hr} + 4) => hcb. (* a chain of this batch or not *)
                    - pose l := c - 4 * to_uint batch{hr}.            (* of this batch: lane l *)
                      have hl4 : 0 <= l < 4.                          (* one of the four *)
                      - by smt().
                      have hcl : c * spx_n = to_uint batch{hr} * (4 * spx_n) + l * spx_n. (* c n = 4 batch n + l n *)
                      - rewrite /l.
                        by ring.
                      have hl0 : 0 <= l * spx_n.                      (* l n >= 0 *)
                      - apply StdOrder.IntOrder.mulr_ge0 => /#.
                      have hl1 : (l + 1) * spx_n <= 4 * spx_n.        (* (l + 1) n <= 4n *)
                      - apply StdOrder.IntOrder.ler_wpmul2r => /#.
                      rewrite (_ : to_uint batch{hr} * (4 * spx_n) <= c * spx_n + t < to_uint batch{hr} * (4 * spx_n) + 4 * spx_n) 1:/# /=. (* inside the written lanes *)
                      rewrite (_ : c * spx_n + t - to_uint batch{hr} * (4 * spx_n) = l * spx_n + t) 1:/#. (* byte t of lane l *)
                      rewrite (_ : !(c < 4 * to_uint batch{hr})) 1:/# (_ : c < 4 * to_uint batch{hr} + 4) 1:/# /=. (* pos + 1 steps *)
                      have -> : result.[l * spx_n + t] = nth W8.zero (Hash.lane result l) t. (* byte t of lane l *)
                      - by rewrite /Hash.lane nth_mkseq.
                      rewrite hres 1:// chain_step.                   (* lane l is F of its ADRS and input (HashT); step pos of the chain is F *)
                      - apply size_setChainAddress.                   (* ADRS has 32 bytes *)
                        by apply size_adrs_of.
                      - by [].                                        (* pos >= 0 *)
                      - congr.                                        (* the same F *)
                        congr.                                        (* on the same ADRS and input *)
                        - rewrite /Hash.lane_adrs hodd 1:/# adrs_of_chain_hash. (* the ADRS of lane l: hash address pos (AdrsProps) *)
                          by rewrite hw' 1:// /l /#.                  (* and chain address 4 batch + l = c *)
                        - apply (eq_from_nth W8.zero).                (* the input of lane l, byte by byte *)
                          - by rewrite /Hash.lane size_mkseq hsize.   (* n bytes each *)
                          - move=> k.                                 (* byte k *)
                            rewrite /Hash.lane size_mkseq => hk.
                            rewrite nth_mkseq 1:/# /= Array_sk_bytes.initiE /=. (* byte l n + k of the lanes read *)
                            - by rewrite /sk_bytes /#.
                            - rewrite hoff addzA -hcl hwork 1,2:/#.   (* is byte k of chain c, by the invariant *)
                              by rewrite (_ : !(c < 4 * to_uint batch{hr})) 1:/# (_ : c < 4 * to_uint batch{hr} + 4) 1:/#. (* after pos steps *)
                    - have hout : !(to_uint batch{hr} * (4 * spx_n) <= c * spx_n + t < to_uint batch{hr} * (4 * spx_n) + 4 * spx_n). (* not: outside the written lanes *)
                      - case: (c < 4 * to_uint batch{hr}) => hlt4.    (* before or after this batch *)
                        - have : (c + 1) * spx_n <= (4 * to_uint batch{hr}) * spx_n. (* before *)
                          - apply StdOrder.IntOrder.ler_wpmul2r => /#.
                          smt().                                      (* below the lanes *)
                        - have : (4 * to_uint batch{hr} + 4) * spx_n <= c * spx_n. (* after *)
                          - apply StdOrder.IntOrder.ler_wpmul2r => /#.
                          smt().                                      (* above the lanes *)
                      rewrite hout /= hwork 1,2:/#.                   (* unchanged, by the invariant *)
                      smt().                                          (* with the same number of steps *)

      (* while: code before the step loop *)
      - wp. (* pos <- 0, the offset *)

        while (0 <= j <= 4 /\ 0 <= to_uint batch < nb /\ to_uint cha = 4 * to_uint batch + j
          /\ forall l, 0 <= l < j => to_uint w67.[2 * l] = 4 * to_uint batch + l). (* the chain addresses: lane l gets chain 4 batch + l *)

        (* while: code in the lane loop *)
        - auto => &hr [#] hj0 _ hb0 hb1 hcha hw hj /=. (* one lane *)
          split.                                       (* the counters stay in range *)
          - by smt().
          - split.
            - by done.
            - split.                                   (* cha, then the addresses *)
              - rewrite w32_incS 1:/#.                 (* cha + 1 does not overflow *)
                smt().                                 (* so it is 4 batch + j + 1 *)
              - move=> l hl'.                          (* lane l below j + 1 *)
                rewrite Array8.get_setE 1:/#.          (* as an if *)
                smt().                                 (* the new lane, or an old one by the invariant *)

        (* while: code before the lane loop *)
        - auto => &hr [#] hb0 hb1 -> -> hwork hlt /=.                    (* the batch around the address loop *)
          have hlt' : to_uint batch{hr} < nb.                            (* batch is below the count *)
          - move: hlt.                                                   (* as integers *)
            rewrite W64.ultE W64.of_uintK modz_small 2:// => /#.
          have hb32 : to_uint (truncateu32 batch{hr} `<<` W8.of_int 2) = 4 * to_uint batch{hr}. (* the first chain of the batch *)
          - rewrite CircuitBindings.BSW32.BVA_shls_Top_CircuitBindings_BSW_W_t_Top_JWord_W8_t.bvshlsP. (* a shift is a product *)
            rewrite to_uint_truncateu32 W8.of_uintK /=.                  (* of batch by 4 *)
            rewrite (modz_small (to_uint batch{hr})) 1:/# modz_small /#. (* no overflow: batch < 17 *)
          have hoff : to_uint (batch{hr} * W64.of_int (4 * spx_n)) = to_uint batch{hr} * (4 * spx_n). (* the byte offset of the batch *)
          - rewrite W64.to_uintM_small W64.of_uintK modz_small 1,3:/#.   (* no overflow ... *)
            case: hn => [|[|]] -> /= /#.                                 (* ... for each n *)
            by [].                                                       (* the product itself *)
          have hb1' : to_uint (batch{hr} + W64.one) = to_uint batch{hr} + 1. (* batch + 1 does not overflow *)
          - by rewrite W64.to_uintD_small W64.to_uint1 /#.               (* batch < 17 *)
          split.                                                         (* the address loop invariant holds at entry *)
          - by smt().
          - move=> cha0 j0 w67_0 hj0 [#] hj00 hj04 _ _ _ hw.             (* after the address loop *)
            split.                                                       (* the step loop invariant at entry, then at exit *)
            - split.                                                     (* the counters, offset and chain addresses *)
              - by done.
              - split.
                - by done.
                - split.
                  - by smt().
                  - move=> c t hc ht.                                    (* byte t of chain c *)
                    rewrite hwork 1,2://.                                (* by the batch invariant *)
                    done.                                                (* the chains of this batch took 0 = pos steps *)
            - move=> pos0 w67_1 work0 hpos [#] _ _ _ hp1 _ _ hwork0.     (* after the steps *)
              have hp15 : to_uint pos0 = 15.                             (* all w - 1 steps *)
              - move: hpos.                                              (* as integers *)
                rewrite W32.ultE W32.of_uintK /= => /#.
              rewrite hb1'.                                              (* batch + 1, as an integer *)
              split.                                                     (* the batch counter stays in range *)
              - by smt().
              - move=> c t hc ht.                                        (* byte t of chain c *)
                rewrite hwork0 1,2://.                                   (* by the step invariant *)
                smt().                                                   (* chains below 4(batch + 1) took 15 steps *)

    (* while: code before the batch loop *)
    - wp.                            (* batch <- 0 *)
      ecall (adrs_clone_eq adrs).    (* the ADRS copy is ADRS (AdrsT) *)
      ecall (copy_nbytes_eq pkseed). (* the PK.seed copy is PK.seed (HashT) *)
      wp.                            (* the padding bounds *)

      while (chains = _ch /\ pkseed = _ps /\ adrs = _a /\ wots_sig %/ 8 <= i <= inc /\ inc = (spx_len + 3) %/ 4 * 4 * spx_n %/ 8
        /\ forall k, 0 <= k < 8 * i => work.[k] = if k < wots_sig then _ch.[k] else W8.zero). (* the padding: zero bytes after the chains *)

      (* while: code in the padding loop *)
      - auto => &hr [#] -> -> -> hi0 hi1 -> hwork hi /=.      (* one 64-bit word *)
        have hi8 : 8 * (i{hr} + 1) <= wots_lanes_bytes.       (* the word is inside work *)
        - by smt().
        split.                                                (* the counter stays in range *)
        - by smt().
        - move=> k hk.                                        (* byte k below 8(i + 1) *)
          rewrite Array_wots_lanes_bytes.initiE 1:/# /=.      (* byte k of work *)
          rewrite WArray_wots_lanes_bytes.get8_set64E 1,2:/#. (* as an if on the written word *)
          case: (8 * i{hr} <= k < 8 * (i{hr} + 1)) => hk8 /=. (* inside the written word or not *)
          - rewrite W8u8.get_zero.                            (* inside: a zero byte *)
            by rewrite (_ : !(k < wots_sig)) 1:/#.            (* after the chains *)
          - by rewrite /init8 /get8 WArray_wots_lanes_bytes.initiE 1:/# /= hwork 1:/#. (* outside: by the invariant *)

      (* while: code before the padding loop *)
      - wp. (* the copy bounds *)

        while (chains = _ch /\ pkseed = _ps /\ adrs = _a /\ 0 <= i <= inc /\ inc = wots_sig %/ 8
          /\ forall k, 0 <= k < 8 * i => work.[k] = _ch.[k]). (* the copy in: bytes below 8i are copied *)

        (* while: code in the copy loop *)
        - auto => &hr [#] -> -> -> hi0 hi1 -> hwork hi /=.         (* one 64-bit word *)
          have hi8 : 8 * (i{hr} + 1) <= wots_sig.                  (* the word is inside the chains *)
          - by smt().
          split.                                                   (* the counter stays in range *)
          - by smt().
          - move=> k hk.                                           (* byte k below 8(i + 1) *)
            rewrite Array_wots_lanes_bytes.initiE 1:/# /=.         (* byte k of work *)
            rewrite WArray_wots_lanes_bytes.get8_set64E 1,2:/#.    (* as an if on the written word *)
            case: (8 * i{hr} <= k < 8 * (i{hr} + 1)) => hk8 /=.    (* inside the written word or not *)
            - rewrite WArray_wots_sig.get64E W8u8.pack8bE 1:/# W8u8.Pack.initiE 1:/# /=. (* inside: byte k - 8i of the read word *)
              by rewrite /init8 WArray_wots_sig.initiE 1:/# /= /#. (* which is byte k of the chains *)
            - by rewrite /init8 /get8 WArray_wots_lanes_bytes.initiE 1:/# /= hwork 1:/#. (* outside: by the invariant *)

        (* while: code before the copy loop *)
        - auto => &hr [#] -> -> -> /=.                                   (* the arguments *)
          have hil : 8 * ((spx_len + 3) %/ 4 * 4 * spx_n %/ 8) = 4 * nb * spx_n. (* work is whole 64-bit words *)
          - rewrite hnb.                                                 (* n is a multiple of 8 *)
            case: hn => [|[|]] -> /#.
          split.                                                         (* the copy-in invariant holds at entry *)
          - by smt().
          - move=> i0 work0 hi [#] hi0 hi1 hcopy.                        (* after the copy in *)
            split.                                                       (* the padding invariant at entry, then at exit *)
            - split.                                                     (* the counter *)
              - by smt().
              - move=> k hk.                                             (* byte k of the chains *)
                by rewrite hcopy 1:/# (_ : k < wots_sig) 1:/#.           (* was copied *)
            - move=> i1 work1 hi' [#] hi10 hi11 hpad ps -> a -> /=.      (* after the padding and the copies *)
              split.                                                     (* the batch invariant at entry, then at exit *)
              - split.                                                   (* the counter *)
                - by smt().
                - move=> c t hc ht.                                      (* byte t of chain c *)
                  have hc0 : 0 <= c * spx_n.                             (* the chain offset is nonnegative *)
                  - apply StdOrder.IntOrder.mulr_ge0 => /#.
                  have hcn : (c + 1) * spx_n <= 4 * nb * spx_n.          (* chain c fits in work *)
                  - rewrite (_ : 4 * nb * spx_n = (nb * 4) * spx_n) 1:/#. (* (c + 1) n <= 4 nb n *)
                    apply StdOrder.IntOrder.ler_wpmul2r => /#.           (* by c < 4 nb *)
                  rewrite (_ : !(c < 0)) 1:/# /= chain0 /chain_in nth_mkseq 1:/# /=. (* no step yet: the start value *)
                  rewrite hpad 1:/#.                                     (* by the padding invariant *)
                  case: (c < spx_len) => hcl.                            (* a chain or a padding chain *)
                  - have : (c + 1) * spx_n <= spx_len * spx_n.           (* a chain: inside the chains *)
                    - apply StdOrder.IntOrder.ler_wpmul2r => /#.
                    smt().                                               (* its bytes *)
                  - have : spx_len * spx_n <= c * spx_n.                 (* padding: after the chains *)
                    - apply StdOrder.IntOrder.ler_wpmul2r => /#.
                    smt().                                               (* zero bytes *)
              - move=> batch0 work2 hb [#] hb0 hb1 hwork.                (* after the batches *)
                have hbn : to_uint batch0 = nb.                          (* all nb batches are done *)
                - move: hb.                                              (* as integers *)
                  rewrite W64.ultE W64.of_uintK modz_small 2:// => /#.
                split.                                                   (* the copy-out invariant at entry, then at exit *)
                - split.                                                 (* the counter *)
                  - by smt().
                  - split.                                               (* nothing copied yet *)
                    - move=> c t hc ht.                                  (* byte t of chain c *)
                      by rewrite hwork 1,2:// hbn (_ : c < 4 * nb) 1:/#. (* took all 15 steps *)
                    - by smt().
                - move=> chains0 i2 hi2 [#] hi20 hi21 _ hcopy' c t hc ht. (* after the copy out: byte t of chain c *)
                  have h0 : 0 <= c * spx_n.                              (* the chain offset is nonnegative *)
                  - apply StdOrder.IntOrder.mulr_ge0 => /#.
                  have h1 : (c + 1) * spx_n <= spx_len * spx_n.          (* chain c fits in the chains *)
                  - apply StdOrder.IntOrder.ler_wpmul2r => /#.
                  rewrite hcopy'.                                        (* the byte was copied from work *)
                  - by smt().
                  - rewrite hwork 1,2:/# hbn.                            (* where it is the chain byte *)
                    by rewrite (_ : c < 4 * nb) 1:/#.                    (* after 15 steps *)
qed.

(* The same for the wrapper __wots_chains_x4.

   Implementation: M.__wots_chains_x4 (Jasmin).
   Specification:  chain (FIPS205_WOTS). *)
lemma wots_chains_x4_wrap_correct (_ch : W8.t Array_wots_sig.t) (_ps : W8.t Array_spx_n.t) (_a : W32.t Array8.t) :
  hoare [ M.__wots_chains_x4 :
       chains = _ch /\ pkseed = _ps /\ adrs = _a
    ==>
       forall c t, 0 <= c < spx_len => 0 <= t < spx_n =>
         res.[c * spx_n + t]
         = nth W8.zero (chain R.p (chain_in _ch c) 0 15 (to_list _ps) (setChainAddress (adrs_of _a) c)) t ].
proof.
  proc.                                     (* replace the procedure by its body *)
  wp.                                       (* the copy of the result *)
  call (wots_chains_x4_correct _ch _ps _a). (* the one call *)
  by auto.
qed.
(* ------------------------------------------------------------------ *)
(* Algorithm 6: wots_pkGen(SK.seed, PK.seed, ADRS): the WOTS+ public key,
   T_len of the len chain ends from the PRF-derived secret values. *)

(* (SHAKE) Correctness: if __wots_pkgen terminates, its result is the one of
   the specification (partial correctness).

   Implementation: M.__wots_pkgen (Jasmin).
   Specification:  wots_pkGen (FIPS205_WOTS). *)
lemma wots_pkGen_correct (_sk_seed _pk_seed : bytes) (_a : adrs) :
  hoare [ M.__wots_pkgen :
       to_list skseed = _sk_seed
    /\ to_list pkseed = _pk_seed
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = wots_pkGen R.p _sk_seed _pk_seed _a ].
proof.
  proc.                                                              (* replace the procedure by its body *)
  inline M.wots_pkgen.                                               (* and the procedure it wraps *)
  wp.                                                                (* the copies of the result *)
  ecall (Hash.T_len_correct (to_list pkseed0) (adrs_of adrs_key) (to_list chains)). (* line 13: T_len of the chain ends (HashT) *)
  wp.                                                                (* the msf *)
  ecall (Adrs.adrs_set_key_pair_addr_correct (adrs_of adrs_key) (to_uint kpa)). (* line 12: the key pair address (AdrsT) *)
  ecall (Adrs.adrs_get_key_pair_addr_correct (adrs_of adrs0)).       (* line 12: of ADRS (AdrsT) *)
  ecall (Adrs.adrs_set_type_and_clear_correct (adrs_of adrs_key) 1). (* line 11: type WOTS_PK (AdrsT) *)
  wp.                                                                (* the msf *)
  ecall (wots_chains_x4_wrap_correct chains pkseed0 adrs0).          (* lines 7-8: the chains *)
  wp.                                                                (* the msf *)
  ecall (wots_sk_x4_wrap_correct skseed0 pkseed0 adrs_key).          (* lines 5-6: the secret values *)
  ecall (Adrs.adrs_set_key_pair_addr_correct (adrs_of adrs_key) (to_uint kpa)). (* line 3: the key pair address (AdrsT) *)
  ecall (Adrs.adrs_get_key_pair_addr_correct (adrs_of adrs0)).       (* line 3: of ADRS (AdrsT) *)
  ecall (Adrs.adrs_set_type_and_clear_correct (adrs_of adrs_key) 5). (* line 2: type WOTS_PRF (AdrsT) *)
  ecall (adrs_clone_eq adrs0).                                       (* line 1: the copy of ADRS (AdrsT) *)
  wp.                                                                (* the copies of the arguments *)
  skip.                                                              (* no code left *)
  move=> &hr [#] hsk hps ha /=.                                      (* the arguments *)
  move=> _ -> ak5 hak5 kpa1 hkpa1 ak hak sk hsk' ch hch ak1 hak1 kpa2 hkpa2 ak' hak' pk hpk. (* the results of the calls *)
  rewrite hpk /wots_pkGen /= -hps -hsk -ha /= p_w1 p_len.            (* T_len against the spec's T_l, w - 1 = 15, len *)
  have hsz : size (adrs_of adrs{hr}) = 32.                           (* ADRS has 32 bytes *)
  - by rewrite size_adrs_of.
  congr.                                                             (* T_l of the same arguments *)
  - by rewrite hak' hak1 hak hak5 clear_keypair // hkpa2.            (* the public-key ADRS (lines 10-12) *)
  - apply to_list_blocks.                                            (* the chain ends, block by block *)
    - move=> c hc /=.                                                (* each n bytes *)
      by rewrite size_chain 1:size_PRF // size_setChainAddress.
    - move=> c t hc ht /=.                                           (* byte t of chain end c *)
      rewrite hch // (chain_in_PRF sk _ _ ak (adrs_of adrs{hr}) 5 (to_uint kpa1) c _ hsz hc hsk'). (* the chain from the secret value (lines 5-8) *)
      - by rewrite hak hak5.                                         (* the secret-key ADRS is keyed *)
      - by rewrite hak hak5 hkpa1.                                   (* and is skADRS (lines 1-3) *)
qed.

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
   chain i advanced by the i-th digit of wots_digits M. *)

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
  - wp. call wots_sk_x4_terminates.               (* WOTS: the secret values always terminate *)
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

(* The value of chain c at index p: from its start value, p - start steps
   from index start. *)
op cval (ch : W8.t Array_wots_sig.t) (st : W32.t Array_spx_len.t) (ps : bytes) (a : adrs) (c p : int) : bytes =
  chain R.p (chain_in ch c) (to_uint st.[c]) (p - to_uint st.[c]) ps (setChainAddress a c).

(* The work slot of chain c. *)
op slot (work : W8.t Array_wots_lanes_bytes.t) (c : int) : bytes = mkseq (fun t => work.[c * spx_n + t]) spx_n.

(* Chain c is waiting in the queue, between the head q and the end nq. *)
op waiting (queue : W32.t Array_wots_lanes.t) (q nq : W32.t) (c : int) : bool =
  exists k, to_uint q <= k < to_uint nq /\ to_uint queue.[k] = c.

(* The queue as built: queue.[0 .. nq) holds each chain with a step to take
   once, queue.[nq] the dummy chain len, whose start and stop are 0; st and
   en hold the start and stop of every chain. *)
op qbuilt (queue st en : W32.t Array_wots_lanes.t) (nq : W32.t) (sta ena : W32.t Array_spx_len.t) : bool =
     to_uint nq <= spx_len
  /\ queue.[to_uint nq] = W32.of_int spx_len
  /\ st.[spx_len] = W32.zero
  /\ en.[spx_len] = W32.zero
  /\ (forall c, 0 <= c < spx_len => st.[c] = sta.[c] /\ en.[c] = ena.[c])
  /\ (forall k, 0 <= k < to_uint nq =>
        to_uint queue.[k] < spx_len /\ to_uint sta.[to_uint queue.[k]] < to_uint ena.[to_uint queue.[k]])
  /\ (forall k1 k2, 0 <= k1 < to_uint nq => 0 <= k2 < to_uint nq => queue.[k1] = queue.[k2] => k1 = k2)
  /\ (forall c, 0 <= c < spx_len => to_uint sta.[c] < to_uint ena.[c] =>
        exists k, 0 <= k < to_uint nq /\ to_uint queue.[k] = c).

(* Lane j is idle on the dummy chain, or holds chain c = lchain j, not
   waiting, at index lpos j below its stop, lane j of cur its value d steps
   further (d = 0 at the start of a round, 1 after the round's hash). *)
op lane_at (ch : W8.t Array_wots_sig.t) (sta ena : W32.t Array_spx_len.t) (ps : bytes) (a : adrs)
           (queue : W32.t Array_wots_lanes.t) (q nq : W32.t)
           (lpos lstop lchain : W32.t Array4.t) (cur : W8.t Array_sk_bytes.t) (d j : int) : bool =
     (to_uint lchain.[j] = spx_len /\ lpos.[j] = W32.zero /\ lstop.[j] = W32.zero)
  \/ (to_uint lchain.[j] < spx_len
      /\ to_uint sta.[to_uint lchain.[j]] <= to_uint lpos.[j] < to_uint ena.[to_uint lchain.[j]]
      /\ lstop.[j] = ena.[to_uint lchain.[j]]
      /\ Hash.lane cur j = cval ch sta ps a (to_uint lchain.[j]) (to_uint lpos.[j] + d)
      /\ !waiting queue q nq (to_uint lchain.[j])).

(* No two lanes hold the same chain. *)
op ldistinct (lchain : W32.t Array4.t) : bool =
  forall j1 j2, 0 <= j1 < 4 => 0 <= j2 < 4 => j1 <> j2 => to_uint lchain.[j1] < spx_len => lchain.[j1] <> lchain.[j2].

(* The work slots: a waiting chain's holds its start value, a done chain's
   (neither waiting nor in a lane) its final value. *)
op work_ok (ch : W8.t Array_wots_sig.t) (sta ena : W32.t Array_spx_len.t) (ps : bytes) (a : adrs)
           (queue : W32.t Array_wots_lanes.t) (q nq : W32.t) (lchain : W32.t Array4.t)
           (work : W8.t Array_wots_lanes_bytes.t) : bool =
  forall c, 0 <= c < spx_len =>
     (waiting queue q nq c => slot work c = cval ch sta ps a c (to_uint sta.[c]))
  /\ (!waiting queue q nq c => (forall j, 0 <= j < 4 => to_uint lchain.[j] <> c) =>
        slot work c = cval ch sta ps a c (to_uint ena.[c])).

(* Block a of size n holds index b * n + t (0 <= t < n) only if a = b. *)
lemma blk_range (n a b t : int) :
  0 <= t < n => (a * n <= b * n + t < a * n + n) <=> a = b.
proof.
  move=> ht.                         (* t inside a block *)
  split => [hab | ->].               (* same block is trivial *)
  - case: (b < a) => hba.            (* block b below a ... *)
    - have : (b + 1) * n <= a * n.   (* ... ends before block a *)
      - apply StdOrder.IntOrder.ler_wpmul2r => /#.
      smt().                         (* contradiction *)
    - case: (a < b) => hab'.         (* block b above a ... *)
      - have : (a + 1) * n <= b * n. (* ... starts after block a *)
        - apply StdOrder.IntOrder.ler_wpmul2r => /#.
        smt().                       (* contradiction *)
      - smt().                       (* so a = b *)
  - by smt().
qed.

(* The two inner copy loops of a lane step: work with slot c set to lane j
   of cur, and cur with lane j set to slot c of work. *)
op wput (work : W8.t Array_wots_lanes_bytes.t) (c : int) (cur : W8.t Array_sk_bytes.t) (j : int) : W8.t Array_wots_lanes_bytes.t =
  Array_wots_lanes_bytes.init (fun k => if c * spx_n <= k < c * spx_n + spx_n then cur.[j * spx_n + (k - c * spx_n)] else work.[k]).
op cget (cur : W8.t Array_sk_bytes.t) (j : int) (work : W8.t Array_wots_lanes_bytes.t) (c : int) : W8.t Array_sk_bytes.t =
  Array_sk_bytes.init (fun k => if j * spx_n <= k < j * spx_n + spx_n then work.[c * spx_n + (k - j * spx_n)] else cur.[k]).

(* wput changes slot c only, to lane j of cur. *)
lemma slot_wput (work : W8.t Array_wots_lanes_bytes.t) (cur : W8.t Array_sk_bytes.t) (c j c' : int) :
  0 <= c <= spx_len => 0 <= c' <= spx_len => 0 <= j < 4 =>
  slot (wput work c cur j) c' = if c' = c then Hash.lane cur j else slot work c'.
proof.
  move=> hc hc' hj.                                                 (* slots c, c' and lane j *)
  have hn := Hash.spx_n_cases.                                      (* n is 16, 24 or 32 *)
  have hwb : wots_lanes_bytes = (spx_len + 1) * spx_n.              (* len + 1 slots *)
  - rewrite /wots_lanes_bytes /wots_lanes /spx_len /spx_len1 => /#. (* for every parameter set *)
  rewrite /slot /wput /Hash.lane.                                   (* bytewise *)
  case: (c' = c) => hcc /=.                                         (* the written slot or not *)
  - apply eq_in_mkseq => t ht /=.                                   (* byte t of slot c *)
    have : (c' + 1) * spx_n <= (spx_len + 1) * spx_n.               (* inside work *)
    - apply StdOrder.IntOrder.ler_wpmul2r => /#.
    rewrite Array_wots_lanes_bytes.initiE 1:/# /= hcc.              (* read the init *)
    by rewrite (_ : c * spx_n <= c * spx_n + t < c * spx_n + spx_n) 1:/# /= /#. (* byte t of lane j *)
  - apply eq_in_mkseq => t ht /=.                                   (* byte t of another slot *)
    have : (c' + 1) * spx_n <= (spx_len + 1) * spx_n.               (* inside work *)
    - apply StdOrder.IntOrder.ler_wpmul2r => /#.
    rewrite Array_wots_lanes_bytes.initiE 1:/# /=.                  (* read the init *)
    by rewrite (blk_range spx_n c c' t) 1:// (eq_sym c c') hcc.     (* outside slot c *)
qed.

(* cget changes lane j only, to slot c of work. *)
lemma lane_cget (cur : W8.t Array_sk_bytes.t) (work : W8.t Array_wots_lanes_bytes.t) (j c k : int) :
  0 <= j < 4 => 0 <= k < 4 =>
  Hash.lane (cget cur j work c) k = if k = j then slot work c else Hash.lane cur k.
proof.
  move=> hj hk.                                               (* lanes j and k *)
  have hsk : sk_bytes = 4 * spx_n.                            (* four lanes *)
  - by rewrite /sk_bytes.
  have hn := Hash.spx_n_cases.                                (* n is 16, 24 or 32 *)
  rewrite /slot /cget /Hash.lane.                             (* bytewise *)
  case: (k = j) => hkj /=.                                    (* the written lane or not *)
  - apply eq_in_mkseq => t ht /=.                             (* byte t of lane j *)
    have : (k + 1) * spx_n <= 4 * spx_n.                      (* inside cur *)
    - apply StdOrder.IntOrder.ler_wpmul2r => /#.
    rewrite Array_sk_bytes.initiE 1:/# /= hkj.                (* read the init *)
    by rewrite (_ : j * spx_n <= j * spx_n + t < j * spx_n + spx_n) 1:/# /= /#. (* byte t of slot c *)
  - apply eq_in_mkseq => t ht /=.                             (* byte t of another lane *)
    have : (k + 1) * spx_n <= 4 * spx_n.                      (* inside cur *)
    - apply StdOrder.IntOrder.ler_wpmul2r => /#.
    rewrite Array_sk_bytes.initiE 1:/# /=.                    (* read the init *)
    by rewrite (blk_range spx_n j k t) 1:// (eq_sym j k) hkj. (* outside lane j *)
qed.

(* The state of the lane loop. *)
type lstate = {
  ls_pos   : W32.t Array4.t;
  ls_stop  : W32.t Array4.t;
  ls_chain : W32.t Array4.t;
  ls_cur   : W8.t Array_sk_bytes.t;
  ls_work  : W8.t Array_wots_lanes_bytes.t;
  ls_q     : W32.t;
  ls_act   : W32.t;
}.

(* One step of the lane loop, on lane j: the lane advances; its value goes
   to its chain's slot; at its stop it takes the chain at the queue head
   (start value from its slot), and act counts it if it is busy. *)
op lstep (queue st en : W32.t Array_wots_lanes.t) (nq : W32.t) (s : lstate) (j : int) : lstate =
  let lp = fun k => s.`ls_pos.[k] in
  let ls = fun k => s.`ls_stop.[k] in
  let nc = queue.[to_uint s.`ls_q] in
  let p = nposj lp ls (fun k => queue.[k]) (fun k => st.[k]) s.`ls_q j in
  let e = nstopj lp ls (fun k => queue.[k]) (fun k => en.[k]) s.`ls_q j in
  let w = wput s.`ls_work (to_uint s.`ls_chain.[j]) s.`ls_cur j in
  {| ls_pos   = s.`ls_pos.[j <- p];
     ls_stop  = s.`ls_stop.[j <- e];
     ls_chain = s.`ls_chain.[j <- if fin lp ls j then nc else s.`ls_chain.[j]];
     ls_cur   = if fin lp ls j then cget s.`ls_cur j w (to_uint nc) else s.`ls_cur;
     ls_work  = w;
     ls_q     = nhead lp ls s.`ls_q nq j;
     ls_act   = s.`ls_act + if p \ult e then W32.one else W32.zero |}.

(* The lane loop invariant before lane j: lanes below j are stepped (d = 0),
   lanes from j are not yet (d = 1); an idle stepped lane means the queue is
   empty; act counts the busy stepped lanes. *)
op lanes_ok (ch : W8.t Array_wots_sig.t) (sta ena : W32.t Array_spx_len.t) (ps : bytes) (a : adrs)
            (queue : W32.t Array_wots_lanes.t) (nq : W32.t) (s : lstate) (j : int) : bool =
     (forall k, 0 <= k < j => lane_at ch sta ena ps a queue s.`ls_q nq s.`ls_pos s.`ls_stop s.`ls_chain s.`ls_cur 0 k)
  /\ (forall k, j <= k < 4 => lane_at ch sta ena ps a queue s.`ls_q nq s.`ls_pos s.`ls_stop s.`ls_chain s.`ls_cur 1 k)
  /\ (forall k, 0 <= k < j => to_uint s.`ls_chain.[k] = spx_len => s.`ls_q = nq)
  /\ ldistinct s.`ls_chain
  /\ work_ok ch sta ena ps a queue s.`ls_q nq s.`ls_chain s.`ls_work
  /\ to_uint s.`ls_act = bcnt (fun k => s.`ls_pos.[k]) (fun k => s.`ls_stop.[k]) j.

(* A later queue head waits for fewer chains. *)
lemma waiting_le (queue : W32.t Array_wots_lanes.t) (q q' nq : W32.t) (c : int) :
  to_uint q <= to_uint q' => waiting queue q' nq c => waiting queue q nq c.
proof.
  move=> hq [k [hk hqk]]. (* c at index k from q' *)
  exists k => /#.         (* also from q *)
qed.

(* A lane whose words and value are unchanged keeps its state when the
   queue head moves on. *)
lemma lane_at_frame (ch : W8.t Array_wots_sig.t) (sta ena : W32.t Array_spx_len.t) (ps : bytes) (a : adrs)
    (queue : W32.t Array_wots_lanes.t) (q q' nq : W32.t) (lpos lstop lchain lpos' lstop' lchain' : W32.t Array4.t)
    (cur cur' : W8.t Array_sk_bytes.t) (d k : int) :
  to_uint q <= to_uint q' => lpos'.[k] = lpos.[k] => lstop'.[k] = lstop.[k] => lchain'.[k] = lchain.[k] =>
  Hash.lane cur' k = Hash.lane cur k =>
  lane_at ch sta ena ps a queue q nq lpos lstop lchain cur d k => lane_at ch sta ena ps a queue q' nq lpos' lstop' lchain' cur' d k.
proof.
  move=> hq hp hs hc hcur.                       (* the same lane, a later head *)
  rewrite /lane_at hp hs hc hcur.                (* the same words and value *)
  case=> [h | [#] h1 h2 h3 h4 h5 h6].            (* idle stays idle *)
  - by left.
  - right.                                       (* a chain stays in the lane *)
    split.                                       (* the same bounds *)
    - by [].
    - split.
      - by [].
      - split.
        - by [].
        - split.                                 (* the same value *)
          - by [].
          - move: h6.                            (* not waiting from q ... *)
            apply contra.                        (* ... so not from q' *)
            by apply (waiting_le queue q q' nq). (* waiting from q' means from q *)
qed.

(* One lane step keeps the invariant. *)
lemma lane_step_ok (ch : W8.t Array_wots_sig.t) (sta ena : W32.t Array_spx_len.t) (ps : bytes) (a : adrs)
                (queue st en : W32.t Array_wots_lanes.t) (nq : W32.t) (s : lstate) (j : int) :
  0 <= j < 4 => qbuilt queue st en nq sta ena => to_uint s.`ls_q <= to_uint nq =>
  lanes_ok ch sta ena ps a queue nq s j => lanes_ok ch sta ena ps a queue nq (lstep queue st en nq s j) (j + 1).
proof.
  move=> hj hqb hq.                                                      (* lane j, the queue, its head *)
  rewrite {1}/lanes_ok => [#] hlo hhi hidle hdist hwork hact.            (* the invariant before lane j *)
  have hl := spx_len_bounds.                                             (* len between 35 and 67 *)
  have hqb' := hqb.                                                      (* the queue facts ... *)
  move: hqb'.                                                            (* ... one by one *)
  rewrite /qbuilt => [#] hnq hqnq hstl henl hsten hqk hinj hall.
  have hlj := hhi j _.                                                   (* lane j before its step *)
  - by smt().
  have hnc : to_uint s.`ls_q < to_uint nq =>
    to_uint queue.[to_uint s.`ls_q] < spx_len
    /\ to_uint sta.[to_uint queue.[to_uint s.`ls_q]] < to_uint ena.[to_uint queue.[to_uint s.`ls_q]]. (* a queued chain is busy *)
  - move=> hqn.                                                          (* the queue is not empty *)
    apply hqk.                                                           (* its head is queued *)
    by smt(W32.to_uint_cmp).
  have hhd := nhead_bounds ("_.[_]" s.`ls_pos) ("_.[_]" s.`ls_stop) s.`ls_q s.`ls_q nq j _ _. (* the head stays in q .. nq *)
  - by done.
  - by smt().
  rewrite /lstep /lanes_ok /=.                                           (* the new state, field by field *)
  pose F := fin ("_.[_]" s.`ls_pos) ("_.[_]" s.`ls_stop) j.              (* lane j at its stop *)
  pose P := nposj ("_.[_]" s.`ls_pos) ("_.[_]" s.`ls_stop) ("_.[_]" queue) ("_.[_]" st) s.`ls_q j. (* its new pos *)
  pose E := nstopj ("_.[_]" s.`ls_pos) ("_.[_]" s.`ls_stop) ("_.[_]" queue) ("_.[_]" en) s.`ls_q j. (* its new stop *)
  pose H := nhead ("_.[_]" s.`ls_pos) ("_.[_]" s.`ls_stop) s.`ls_q nq j. (* the new head *)
  pose W := wput s.`ls_work (to_uint s.`ls_chain.[j]) s.`ls_cur j.       (* the new work *)
  pose U := if F then cget s.`ls_cur j W (to_uint queue.[to_uint s.`ls_q]) else s.`ls_cur. (* the new cur *)
  pose C := s.`ls_chain.[j <- if F then queue.[to_uint s.`ls_q] else s.`ls_chain.[j]]. (* the new chains *)
  have hH : to_uint H = to_uint s.`ls_q + b2i (F /\ to_uint s.`ls_q < to_uint nq). (* the head moves when lane j takes a chain *)
  - by rewrite /H /nhead w32_flag 1:/# W32.ultE.                         (* a 0/1 step *)
  have hU : forall k, 0 <= k < 4 => k <> j => Hash.lane U k = Hash.lane s.`ls_cur k. (* the other lanes of cur stay *)
  - move=> k hk hkj.                                                     (* lane k <> j *)
    rewrite /U.                                                          (* the new cur *)
    case: F => _ //.                                                     (* unchanged or ... *)
    by rewrite lane_cget // hkj.                                         (* ... changed in lane j only *)
  have hfr : forall k d, 0 <= k < 4 => k <> j =>
    lane_at ch sta ena ps a queue s.`ls_q nq s.`ls_pos s.`ls_stop s.`ls_chain s.`ls_cur d k =>
    lane_at ch sta ena ps a queue H nq s.`ls_pos.[j <- P] s.`ls_stop.[j <- E] C U d k. (* the other lanes keep their state *)
  - move=> k d hk hkj.                                                   (* lane k <> j *)
    apply lane_at_frame.                                                 (* unchanged words and value *)
    - smt().                                                             (* the head only moves on *)
    - by rewrite Array4.get_setE 1:/# hkj.                               (* pos *)
    - by rewrite Array4.get_setE 1:/# hkj.                               (* stop *)
    - by rewrite /C Array4.get_setE 1:/# hkj.                            (* chain *)
    - by apply hU.                                                       (* value *)
  have hA : to_uint (s.`ls_act + if P \ult E then W32.one else W32.zero)
            = bcnt ("_.[_]" s.`ls_pos.[j <- P]) ("_.[_]" s.`ls_stop.[j <- E]) (j + 1). (* act counts lane j too *)
  - rewrite /P /E (act_step _ _ _ _ _ _ _ j) //.                         (* act_step *)
    - by smt(bcnt_le).
    - by smt(bcnt_le).
    - by rewrite !get_set4 // /npos /nstop /setl.                        (* the same lanes *)
  have hadv : to_uint (adv ("_.[_]" s.`ls_pos) ("_.[_]" s.`ls_stop) j)
              = to_uint s.`ls_pos.[j] + b2i (to_uint s.`ls_pos.[j] < to_uint s.`ls_stop.[j]). (* the advanced pos *)
  - rewrite /adv W32.ultE /=.                                            (* pos plus the busy flag *)
    case: (to_uint s.`ls_pos.[j] < to_uint s.`ls_stop.[j]) => h /=.      (* busy or not *)
    - have := W32.to_uint_cmp s.`ls_stop.[j].                            (* stop below 2^32 *)
      rewrite /= => hc.                                                  (* as a fact *)
      by rewrite w32_incS /#.                                            (* busy: pos + 1 *)
    - by rewrite /b2i.                                                   (* idle: pos *)
  have hFi : F <=>
    to_uint s.`ls_pos.[j] + b2i (to_uint s.`ls_pos.[j] < to_uint s.`ls_stop.[j]) = to_uint s.`ls_stop.[j]. (* at the stop, on integers *)
  - rewrite /F /fin -hadv.                                               (* word equality *)
    split => [-> // | h].
    by apply W32.to_uint_eq.
  have hP : P = if F then st.[to_uint queue.[to_uint s.`ls_q]] else adv ("_.[_]" s.`ls_pos) ("_.[_]" s.`ls_stop) j. (* the new pos *)
  - by rewrite /P /nposj.
  have hE : E = if F then en.[to_uint queue.[to_uint s.`ls_q]] else s.`ls_stop.[j]. (* the new stop *)
  - by rewrite /E /nstopj.
  have hj0 : lane_at ch sta ena ps a queue H nq s.`ls_pos.[j <- P] s.`ls_stop.[j <- E] C U 0 j. (* lane j after its step *)
  - rewrite /lane_at /C !Array4.get_setE 1..3:/# /= /U hP hE.            (* its new words *)
    case: (F) => hF /=.                                                  (* at its stop or not *)
    - case: (to_uint s.`ls_q < to_uint nq) => hqn.                       (* a chain in the queue or not *)
      - have [hnc1 hnc2] := hnc hqn.                                     (* the head chain is busy *)
        have [hs1 hs2] := hsten (to_uint queue.[to_uint s.`ls_q]) _.     (* its start and stop *)
        - by smt(W32.to_uint_cmp).
        right.                                                           (* lane j takes it *)
        rewrite hs1 hs2 /=.                                              (* at its start *)
        split.                                                           (* a real chain *)
        - by done.
        - have hwq : waiting queue s.`ls_q nq (to_uint queue.[to_uint s.`ls_q]). (* it was waiting *)
          - exists (to_uint s.`ls_q).                                    (* at the head *)
            by done.
          have hc0 : 0 <= to_uint s.`ls_chain.[j] <= spx_len.            (* the old chain of lane j *)
          - move: hlj.                                                   (* real or dummy *)
            rewrite /lane_at.
            by smt(W32.to_uint_cmp).
          have hne : to_uint queue.[to_uint s.`ls_q] <> to_uint s.`ls_chain.[j]. (* a different chain *)
          - move: hlj.                                                   (* the old chain was not waiting *)
            rewrite /lane_at.
            case=> [[#] -> _ _ | [#] _ _ _ _ _ hnw].                     (* dummy or real *)
            - by smt().
            - smt().                                                     (* the new one was *)
          split.                                                         (* start below stop *)
          - by exact hnc2.
          - split.                                                       (* its value *)
            - rewrite lane_cget // /= /W slot_wput //.                   (* slot of the new chain, unchanged by wput *)
              - by smt(W32.to_uint_cmp).
              - rewrite hne /=.                                          (* not the written slot *)
                have := hwork (to_uint queue.[to_uint s.`ls_q]) _.       (* the slot of a waiting chain ... *)
                - by smt(W32.to_uint_cmp).
                move=> [h _].                                            (* ... holds its start value *)
                by apply h.
            - rewrite /waiting negb_exists /=.                           (* not waiting after the head *)
              move=> k.                                                  (* an index k *)
              have hHq : to_uint H = to_uint s.`ls_q + 1.                (* the head moved on *)
              - by rewrite hH hF hqn.
              case: (to_uint H <= k < to_uint nq) => hk //=.             (* after the head *)
              apply/negP => hqk'.                                        (* the chain at k too *)
              have := hinj k (to_uint s.`ls_q) _ _ _.                    (* the queue is injective *)
              - by smt(W32.to_uint_cmp).
              - by smt(W32.to_uint_cmp).
              - by apply W32.to_uint_eq.                                 (* same chain *)
              smt().                                                     (* so k is the old head *)
      - have hqq : to_uint s.`ls_q = to_uint nq.                         (* the queue is empty *)
        - by smt().
        left.                                                            (* lane j goes idle *)
        rewrite hqq hqnq /= W32.of_uintK modz_small 1:/# /=.             (* the dummy chain *)
        by rewrite hstl henl.                                            (* start and stop 0 *)
    - have hHq : H = s.`ls_q.                                            (* the head stays *)
      - apply W32.to_uint_eq.
        by rewrite hH hF.
      move: hlj hFi.                                                     (* lane j continues *)
      rewrite /lane_at hF hHq /=.
      case=> [[#] _ -> -> | [#] hc1 hp1 hp2 he hcur hnw] /=.             (* an idle lane is at its stop *)
      - by rewrite /b2i.
      - move=> hne.                                                      (* not at its stop *)
        right.                                                           (* the same chain *)
        rewrite hadv hc1 he hcur hnw /=.                                 (* one step on *)
        smt().                                                           (* below its stop *)
  have hnw : forall k, 0 <= k < 4 => to_uint s.`ls_chain.[k] < spx_len =>
    !waiting queue s.`ls_q nq (to_uint s.`ls_chain.[k]).                 (* a chain in a lane is not waiting *)
  - move=> k hk hck.                                                     (* a real chain in lane k *)
    have : lane_at ch sta ena ps a queue s.`ls_q nq s.`ls_pos s.`ls_stop s.`ls_chain s.`ls_cur (if k < j then 0 else 1) k. (* lane k *)
    - case: (k < j) => hkj.                                              (* stepped or not *)
      - apply hlo => /#.
      - apply hhi => /#.
    rewrite /lane_at.                                                    (* its state *)
    smt().                                                               (* not waiting *)
  have hidj : to_uint s.`ls_chain.[j] = spx_len => F.                    (* an idle lane is at its stop *)
  - move: hlj.                                                           (* lane j *)
    rewrite /lane_at.
    case=> [[#] _ hp he _ | [#] hc1 _ _ _ _ _ /#].                       (* idle *)
    by rewrite hFi hp he /b2i.                                           (* pos = stop = 0 *)
  have hCj : C.[j] = if F then queue.[to_uint s.`ls_q] else s.`ls_chain.[j]. (* the new chain of lane j *)
  - by rewrite /C Array4.get_setE 1:/#.
  have hCk : forall k, k <> j => C.[k] = s.`ls_chain.[k].                (* the others *)
  - move=> k hkj.
    by rewrite /C Array4.get_setE 1:/# hkj.
  have hjidle : to_uint C.[j] = spx_len => H = nq.                       (* idle after its step: the queue is empty *)
  - rewrite hCj.                                                         (* the new chain *)
    case: (F) => hF /= hc.                                               (* taken from the queue or kept *)
    - have hqq : to_uint s.`ls_q = to_uint nq.                           (* the dummy: the queue was empty *)
      - case: (to_uint s.`ls_q < to_uint nq) => hqn.                     (* else a real chain *)
        - have := hnc hqn.                                               (* a queued chain is real *)
          smt().                                                         (* contradiction *)
        - by smt().
      apply W32.to_uint_eq.                                              (* as integers *)
      by rewrite hH hF hqq.                                              (* the head stays at nq *)
    - by have := hidj hc.                                                (* kept: an idle lane is at its stop *)
  have hdC : ldistinct C.                                                (* the lanes still hold different chains *)
  - rewrite /ldistinct => j1 j2 hj1 hj2 hj12.                            (* two lanes *)
    case: (j1 = j) => hj1j.                                              (* the first one is lane j *)
    - have hj2j : j2 <> j by smt().                                      (* so the second is not *)
      rewrite hj1j hCj (hCk j2 hj2j).                                    (* their chains *)
      case: (F) => hF /= hc1.                                            (* lane j took a chain or not *)
      - have hqn : to_uint s.`ls_q < to_uint nq.                         (* a real one: the queue was not empty *)
        - case: (to_uint s.`ls_q < to_uint nq) => hqn //.                (* else ... *)
          have hqq : to_uint s.`ls_q = to_uint nq.                       (* ... the head is nq ... *)
          - by smt().
          move: hc1.                                                     (* ... and the chain the dummy *)
          rewrite hqq hqnq W32.of_uintK modz_small /#.
        have hwq : waiting queue s.`ls_q nq (to_uint queue.[to_uint s.`ls_q]). (* it was waiting *)
        - exists (to_uint s.`ls_q).
          by done.
        case: (to_uint s.`ls_chain.[j2] < spx_len) => hc2.               (* lane j2 idle: different *)
        - have := hnw j2 _ hc2.                                          (* lane j2's chain was not waiting *)
          - by done.
          smt().                                                         (* so different *)
        - by smt().
      - by apply hdist => /#.                                            (* kept: as before *)
    - case: (j2 = j) => hj2j.                                            (* the second one is lane j *)
      - rewrite hj2j hCj (hCk j1 hj1j) => hc1.                           (* their chains *)
        case: (F) => hF /=.                                              (* kept: as before *)
        - have := hnw j1 _ hc1.                                          (* lane j1's chain was not waiting *)
          - by done.
          case: (to_uint s.`ls_q < to_uint nq) => hqn.                   (* the queue was not empty *)
          - have hwq : waiting queue s.`ls_q nq (to_uint queue.[to_uint s.`ls_q]). (* lane j's new chain was *)
            - exists (to_uint s.`ls_q).
              by done.
            smt().                                                       (* so different *)
          - have hqq : to_uint s.`ls_q = to_uint nq.                     (* the queue was empty *)
            - by smt().
            rewrite hqq hqnq.                                            (* lane j's new chain is the dummy *)
            move=> _.                                                    (* and lane j1's chain is real *)
            apply/negP => heq.                                           (* equal? *)
            move: hc1.                                                   (* no: len is not below len *)
            rewrite heq W32.of_uintK modz_small /#.
        - by apply hdist.
      - rewrite (hCk j1 hj1j) (hCk j2 hj2j) => hc1.                      (* neither is lane j *)
        by apply hdist.                                                  (* as before *)
  have hc0b : 0 <= to_uint s.`ls_chain.[j] <= spx_len.                   (* the old chain of lane j *)
  - move: hlj.
    rewrite /lane_at.
    by smt(W32.to_uint_cmp).
  have hwC : work_ok ch sta ena ps a queue H nq C W.                     (* the work slots *)
  - rewrite /work_ok => c hc.                                            (* chain c *)
    split.                                                               (* waiting or done *)
    - move=> hwH.                                                        (* waiting after the step *)
      have hwq := waiting_le queue s.`ls_q H nq c _ hwH.                 (* so waiting before *)
      - by smt().
      have hne : c <> to_uint s.`ls_chain.[j].                           (* not lane j's old chain *)
      - case: (to_uint s.`ls_chain.[j] < spx_len) => hcr.                (* that one is real ... *)
        - have := hnw j _ hcr.                                           (* ... and was not waiting *)
          - by done.
          smt().                                                         (* so different *)
        - by smt().
      rewrite /W slot_wput //.                                           (* wput leaves its slot *)
      - by smt().
      - rewrite hne /=.                                                  (* not the written slot *)
        have [h _] := hwork c hc.                                        (* its start value *)
        by apply h.
    - move=> hnwH hnl.                                                   (* done after the step *)
      case: (c = to_uint s.`ls_chain.[j]) => hcc.                        (* lane j's old chain *)
      - have hF : F.                                                     (* then lane j reached its stop *)
        - have := hnl j _.                                               (* lane j holds another chain now *)
          - by done.
          rewrite hCj.                                                   (* its new chain *)
          case: (F) => //= _.                                            (* kept? *)
          smt().                                                         (* no *)
        move: hlj.                                                       (* lane j before *)
        rewrite /lane_at.
        case=> [[#] hc1 _ _ | [#] hc1 hp1 hp2 he hcur _].                (* a real chain *)
        - by smt().
        - move: hFi.                                                     (* pos + 1 = stop *)
          rewrite hF /= => hFe.
          rewrite /W slot_wput //.                                       (* the written slot ... *)
          - by smt().
          - rewrite -hcc /= hcc hcur -he.                                (* ... holds lane j's value *)
            congr.                                                       (* at pos + 1 ... *)
            smt().                                                       (* ... the stop *)
      - rewrite /W slot_wput //.                                         (* another slot *)
        - by smt().
        - rewrite hcc /=.                                                (* unchanged *)
          have [_ h] := hwork c hc.                                      (* done before ... *)
          apply h.                                                       (* ... it held its final value *)
          - apply/negP => [[k [hk hqk2]]].                               (* if it was waiting at k *)
            case: (F /\ to_uint s.`ls_q < to_uint nq) => hFq.            (* the head moved on *)
            - case: (k = to_uint s.`ls_q) => hkq.                        (* at the old head *)
              - have := hnl j _.                                         (* lane j took it *)
                - by done.
                rewrite hCj (_ : F) 1:/# /=.                             (* its new chain *)
                smt().                                                   (* contradiction *)
              - apply hnwH.                                              (* later: still waiting *)
                exists k.                                                (* at k *)
                smt().                                                   (* after the new head *)
            - apply hnwH.                                                (* the head stays: still waiting *)
              exists k.                                                  (* at k *)
              smt().                                                     (* after the head *)
          - move=> k hk.                                                 (* no lane held it before *)
            case: (k = j) => [-> // | hkj].                              (* lane j *)
            - smt().                                                     (* held another chain *)
            - have := hnl k hk.                                          (* another lane *)
              by rewrite hCk.                                            (* unchanged *)
  split.                                                                 (* the stepped lanes *)
  - move=> k hk.                                                         (* lane k <= j *)
    case: (k = j) => [-> // | hkj].                                      (* lane j itself *)
    apply hfr.                                                           (* another lane: unchanged *)
    - by smt().
    - by done.
    - apply hlo => /#.                                                   (* it was stepped *)
  - split.                                                               (* the lanes still to step *)
    - move=> k hk.                                                       (* lane k > j *)
      apply hfr.                                                         (* unchanged *)
      - by smt().
      - by smt().
      - apply hhi => /#.                                                 (* not yet stepped *)
    - split.                                                             (* idle stepped lanes *)
      - move=> k hk.                                                     (* lane k <= j *)
        case: (k = j) => [-> // | hkj].                                  (* lane j itself *)
        rewrite hCk 1:// => hk'.                                         (* another lane, idle *)
        have hqq := hidle k _ hk'.                                       (* the queue was empty *)
        - by smt().
        apply W32.to_uint_eq.                                            (* as integers *)
        smt().                                                           (* the head stays at nq *)
      - split.                                                           (* distinct, work slots, act *)
        - by assumption.
        - split.
          - by assumption.
          - done.
qed.

(* One hash of the four lanes moves every busy lane one step along its chain: lane k used chain
   address lchain.[k] and hash address lpos.[k], so its value goes from step lpos to lpos + 1. *)
lemma lane_hash (ch : W8.t Array_wots_sig.t) (sta ena : W32.t Array_spx_len.t) (ps : bytes) (a w67 : W32.t Array8.t)
    (queue : W32.t Array_wots_lanes.t) (q nq : W32.t) (lpos lstop lchain : W32.t Array4.t) (cur cur' : W8.t Array_sk_bytes.t) (k : int) :
  w67.[2 * k] = lchain.[k] => w67.[2 * k + 1] = lpos.[k] =>
  Hash.lane cur' k = F R.p ps (adrs_of (Hash.lane_adrs a w67 k)) (Hash.lane cur k) =>
  lane_at ch sta ena ps (adrs_of a) queue q nq lpos lstop lchain cur 0 k =>
  lane_at ch sta ena ps (adrs_of a) queue q nq lpos lstop lchain cur' 1 k.
proof.
  move=> hwc hwp hh.                                                     (* w67 holds lane k's chain and hash address *)
  rewrite /lane_at.                                                      (* idle, or busy at its position *)
  case=> [h | [#] hc hp0 hp1 he hcur hnw].                               (* an idle lane stays idle *)
  - by left.
  - right.                                                               (* a busy lane *)
    rewrite hc hp0 hp1 he hnw /=.                                        (* same chain, position and stop *)
    rewrite hh hcur /Hash.lane_adrs hwc hwp adrs_of_chain_hash /= /cval. (* the hash with the lane's address *)
    pose s := to_uint sta.[to_uint lchain.[k]].                          (* the chain start *)
    pose t := to_uint lpos.[k].                                          (* the lane position *)
    rewrite (_ : t + 1 - s = (t - s) + 1) 1:/#.                          (* one more step *)
    rewrite (chain_step _ _ _ _ s (t - s)).                              (* the last step is F *)
    - apply size_setChainAddress.                                        (* ADRS has 32 bytes *)
      by apply size_adrs_of.
    - smt().                                                             (* lpos >= start *)
    - congr.                                                             (* at hash address lpos *)
      congr.
      by ring.
qed.

(* After the round's hash every lane is one step further: the invariant of
   the lane loop holds again at lane 0, with act reset to 0. *)
lemma lanes_hash (ch : W8.t Array_wots_sig.t) (sta ena : W32.t Array_spx_len.t) (ps : bytes) (a w67 : W32.t Array8.t)
    (queue : W32.t Array_wots_lanes.t) (nq : W32.t) (s : lstate) (cur' : W8.t Array_sk_bytes.t) :
  (forall l, 0 <= l < 4 => w67.[2 * l] = s.`ls_chain.[l] /\ w67.[2 * l + 1] = s.`ls_pos.[l]
     /\ Hash.lane cur' l = F R.p ps (adrs_of (Hash.lane_adrs a w67 l)) (Hash.lane s.`ls_cur l)) =>
  lanes_ok ch sta ena ps (adrs_of a) queue nq s 4 =>
  lanes_ok ch sta ena ps (adrs_of a) queue nq {| s with ls_cur = cur'; ls_act = W32.zero |} 0.
proof.
  rewrite /lanes_ok /= => hl [#] hlo _ _ hd hw _.         (* all four lanes at the start of the round *)
  split.                                                  (* no lane stepped yet *)
  - by smt().
  - split.                                                (* every lane one step further *)
    - move=> k hk.                                        (* lane k *)
      have [#] hc hp hh := hl k _.                        (* its addresses and hash *)
      - by done.
      apply (lane_hash ch sta ena ps a w67 queue s.`ls_q nq s.`ls_pos s.`ls_stop s.`ls_chain s.`ls_cur cur' k hc hp hh). (* lane_hash *)
      by apply hlo.                                       (* it was at the start of the round *)
    - split.                                              (* no lane stepped yet *)
      - by smt().
      - split.                                            (* distinct chains, work slots *)
        - by assumption.
        - split.
          - by assumption.
          - by rewrite /bcnt StdBigop.Bigint.BIA.big_geq. (* no busy lane counted *)
qed.

(* When no lane is busy, every lane is idle and the queue is empty, so every
   work slot holds its chain at its stop. *)
lemma lanes_done (ch : W8.t Array_wots_sig.t) (sta ena : W32.t Array_spx_len.t) (ps : bytes) (a : adrs)
    (queue : W32.t Array_wots_lanes.t) (nq : W32.t) (s : lstate) (c : int) :
  lanes_ok ch sta ena ps a queue nq s 4 => s.`ls_act = W32.zero => 0 <= c < spx_len =>
  slot s.`ls_work c = cval ch sta ps a c (to_uint ena.[c]).
proof.
  rewrite /lanes_ok => [#] hlo _ hq _ hw hact h0 hc. (* the parts of the invariant *)
  pose lp := fun k => s.`ls_pos.[k].                 (* the lane positions *)
  pose ls := fun k => s.`ls_stop.[k].                (* the lane stops *)
  have hb : forall k, 0 <= k < 4 => !busy lp ls k.   (* no lane is busy *)
  - have h4 : bcnt lp ls 4 = 0 by rewrite -hact h0.  (* act counts the busy lanes *)
    have := bcnt_recr lp ls 3 _.                     (* lane 3 *)
    - done.
    have := bcnt_recr lp ls 2 _.                     (* lane 2 *)
    - done.
    have := bcnt_recr lp ls 1 _.                     (* lane 1 *)
    - done.
    have := bcnt_recr lp ls 0 _.                     (* lane 0 *)
    - done.
    have -> : bcnt lp ls 0 = 0.                      (* none before lane 0 *)
    - by rewrite /bcnt StdBigop.Bigint.BIA.big_geq.
    smt(b2i_ge0).                                    (* a sum of flags that is 0 *)
  have hidle : forall k, 0 <= k < 4 => to_uint s.`ls_chain.[k] = spx_len. (* every lane idle *)
  - move=> k hk.                                     (* lane k *)
    have := hlo k hk.                                (* idle or on a real chain *)
    have := hb k hk.                                 (* not busy *)
    rewrite /lane_at /busy /lp /ls /= => /#.         (* a real chain would be busy *)
  have hqn : s.`ls_q = nq.                           (* so the queue is empty *)
  - apply (hq 0) => /#.
  have hnw : !waiting queue s.`ls_q nq c.            (* chain c is not waiting *)
  - rewrite hqn /waiting => /#.
  have [_ h] := hw c hc.                             (* its work slot *)
  apply h => // j hj.                                (* at its stop *)
  smt().                                             (* no lane holds it *)
qed.

(* The refill loop (wots_chains_refill_x4): chain c of the result is chain c
   of the input walked from its start st[c] to its stop en[c], with chain
   address c in ADRS (the chain calls of Algorithms 7 and 8).

   Implementation: M.wots_chains_refill_x4 (Jasmin).
   Specification:  chain (FIPS205_WOTS), through cval. *)
lemma wots_chains_refill_x4_correct (_ch : W8.t Array_wots_sig.t) (_st _en : W32.t Array_spx_len.t)
                                    (_ps : W8.t Array_spx_n.t) (_a : W32.t Array8.t) :
  hoare [ M.wots_chains_refill_x4 :
       chains = _ch /\ start = _st /\ stop = _en /\ pkseed = _ps /\ adrs = _a
    /\ (forall c, 0 <= c < spx_len => to_uint _st.[c] <= to_uint _en.[c])
    ==>
       forall c, 0 <= c < spx_len =>
         mkseq (fun t => res.[c * spx_n + t]) spx_n = cval _ch _st (to_list _ps) (adrs_of _a) c (to_uint _en.[c]) ].
proof.
  proc.                                                             (* replace M.wots_chains_refill_x4 by its body *)
  have hl := spx_len_bounds. have hn := Hash.spx_n_cases.           (* the parameters *)
  have hwl : wots_lanes = spx_len + 1.                              (* one lane slot more than chains *)
  - have := Hash.spx_n_cases. rewrite /wots_lanes /spx_len /spx_len1.
    smt().
  seq 15 : (chains = _ch /\ start = _st /\ stop = _en /\ pkseed = _ps /\ adrs = _a
      /\ (forall c, 0 <= c < spx_len => to_uint _st.[c] <= to_uint _en.[c])
      /\ forall k, 0 <= k < spx_len + 1 => queue.[k] = W32.of_int spx_len). (* the queue loop: every entry is the end mark *)
  - while (chains = _ch /\ start = _st /\ stop = _en /\ pkseed = _ps /\ adrs = _a
        /\ (forall c, 0 <= c < spx_len => to_uint _st.[c] <= to_uint _en.[c])
        /\ inc = spx_len + 1 /\ 0 <= i <= inc
        /\ forall k, 0 <= k < i => queue.[k] = W32.of_int spx_len). (* the queue starts empty *)

    (* while: code in the queue loop *)
    - auto => &hr [#] -> -> -> -> -> hse -> hi0 hi1 hq hi /=.
      do! split.                                (* the invariant parts *)
      - by done.
      - by smt().
      - by smt().
      - move=> k hk.                            (* entry k of the queue *)
        rewrite Array_wots_lanes.get_setE 1:/#. (* the entry just written, or an older one *)
        smt().

    (* while: code before the queue loop *)
    - auto => &hr [#] -> -> -> -> -> hse /=.
      split.                                                   (* the invariant at entry, then the loop exit *)
      - by smt().
      - move=> i0 queue0 hi [#] _ hi0 hi1 hq.                  (* the loop exit *)
        split.                                                 (* the old facts, then the queue *)
        - by exact hse.
        - move=> k hk.                                         (* entry k of the queue *)
          apply hq.
          smt().
  - seq 10 : (chains = _ch /\ pkseed = _ps /\ adrs = _a
        /\ (forall c, 0 <= c < spx_len => to_uint _st.[c] <= to_uint _en.[c])
        /\ qbuilt queue st en nq_s _st _en /\ q_s = W32.zero). (* the queue of the chains to walk, built *)
    - wp.                                                      (* q_s <- 0, queue[nq] <- len, st/en[len] <- 0 *)

      while (chains = _ch /\ start = _st /\ stop = _en /\ pkseed = _ps /\ adrs = _a
          /\ (forall c, 0 <= c < spx_len => to_uint _st.[c] <= to_uint _en.[c])
          /\ one = W32.one /\ 0 <= i <= spx_len /\ to_uint nq <= i
          /\ (forall c, 0 <= c < i => st.[c] = _st.[c] /\ en.[c] = _en.[c])
          /\ (forall k, 0 <= k < to_uint nq => to_uint queue.[k] < i /\ to_uint _st.[to_uint queue.[k]] < to_uint _en.[to_uint queue.[k]])
          /\ (forall k1 k2, 0 <= k1 < k2 => k2 < to_uint nq => to_uint queue.[k1] < to_uint queue.[k2])
          /\ (forall c, 0 <= c < i => to_uint _st.[c] < to_uint _en.[c] => exists k, 0 <= k < to_uint nq /\ to_uint queue.[k] = c)). (* the chains below i are queued *)

      (* while: code in the chain loop *)
      - auto => &hr [#] -> -> -> -> -> hse -> hi0 hi1 hnq hse' hq hord hall hi /=. (* one build step *)
        rewrite /SLH64.protect_32 to_uint_zeroextu64 W32.ultE.          (* the busy test on integers *)
        have hiw : to_uint (W32.of_int i{hr}) = i{hr}.                  (* i fits a word *)
        - rewrite W32.of_uintK modz_small /#.
        case: (to_uint _st.[i{hr}] < to_uint _en.[i{hr}]) => hb /=.     (* chain i busy or not *)
        - have hnq' : to_uint (nq{hr} + W32.one) = to_uint nq{hr} + 1 by rewrite w32_incS /#. (* busy: nq grows *)
          rewrite hnq'.                                                 (* nq + 1 as an integer *)
          split.                                                        (* start <= stop *)
          - by exact hse.
          - split.                                                      (* i bounds *)
            - by smt().
            - split.                                                    (* nq <= i *)
              - by smt().
              - split.                                                  (* st, en copied *)
                - move=> c hc.                                          (* below i + 1 *)
                  rewrite !Array_wots_lanes.get_setE 1,2:/#.            (* read the sets *)
                  smt().                                                (* old or new entry *)
                - split.                                                (* queue entries busy *)
                  - move=> k hk.                                        (* below nq + 1 *)
                    rewrite Array_wots_lanes.get_setE 1:/#.             (* read the set *)
                    case: (k = to_uint nq{hr}) => hk' /=.               (* the new entry or not *)
                    - by rewrite hiw /#.                                (* new: i is busy *)
                    - smt().                                            (* old entry *)
                  - split.                                              (* queue increasing *)
                    - move=> k1 k2 hk1 hk2.                             (* k1 < k2 <= nq *)
                      rewrite !Array_wots_lanes.get_setE 1,2:/#.        (* read the sets *)
                      case: (k2 = to_uint nq{hr}) => hk2' /=.           (* k2 the new entry or not *)
                      - rewrite hiw (_ : k1 <> to_uint nq{hr}) 1:/# /=. (* old entry below i *)
                        smt().                                          (* entries are below i *)
                      - smt().                                          (* both old *)
                    - move=> c hc hc'.                                  (* busy chain c <= i *)
                      case: (c = i{hr}) => hci.                         (* c the new chain or not *)
                      - exists (to_uint nq{hr}).                        (* at the new slot *)
                        split.                                          (* slot in range *)
                        - by smt(W32.to_uint_cmp).
                        - rewrite Array_wots_lanes.get_setE.            (* read the set *)
                          - by smt(W32.to_uint_cmp).
                          - by rewrite /= hiw hci.                      (* it holds i *)
                      - have [k [hk hqk]] := hall c _ hc'.              (* old chain: old slot *)
                        - by smt().
                        exists k.                                       (* the same slot *)
                        split.                                          (* slot in range *)
                        - by smt().
                        - rewrite Array_wots_lanes.get_setE.            (* read the set *)
                          - by smt(W32.to_uint_cmp).
                          - by rewrite (_ : k <> to_uint nq{hr}) 1:/#.  (* unchanged *)
        - split.                                                        (* idle: start <= stop *)
          - by exact hse.
          - split.                                                      (* i bounds *)
            - by smt().
            - split.                                                    (* nq <= i *)
              - by smt().
              - split.                                                  (* st, en copied *)
                - move=> c hc.                                          (* below i + 1 *)
                  rewrite !Array_wots_lanes.get_setE 1,2:/#.            (* read the sets *)
                  smt().                                                (* old or new entry *)
                - split.                                                (* queue entries busy *)
                  - move=> k hk.                                        (* below nq *)
                    rewrite Array_wots_lanes.get_setE.                  (* read the set *)
                    - by smt(W32.to_uint_cmp).
                    - rewrite (_ : k <> to_uint nq{hr}) 1:/# /=.        (* below the write *)
                      smt().                                            (* old entry *)
                  - split.                                              (* queue increasing *)
                    - move=> k1 k2 hk1 hk2.                             (* k1 < k2 < nq *)
                      rewrite !Array_wots_lanes.get_setE.               (* read the sets *)
                      - by smt(W32.to_uint_cmp).
                      - by smt(W32.to_uint_cmp).
                      - rewrite (_ : k1 <> to_uint nq{hr}) 1:/# (_ : k2 <> to_uint nq{hr}) 1:/# /=. (* below the write *)
                        smt().                                          (* old entries *)
                    - move=> c hc hc'.                                  (* busy chain c <= i *)
                      have [k [hk hqk]] := hall c _ hc'.                (* c < i: old slot *)
                      - by smt().
                      exists k.                                         (* the same slot *)
                      split.                                            (* slot in range *)
                      - by done.
                      - rewrite Array_wots_lanes.get_setE.              (* read the set *)
                        - by smt(W32.to_uint_cmp).
                        - by rewrite (_ : k <> to_uint nq{hr}) 1:/#.    (* unchanged *)

      (* while: code before the chain loop *)
      - auto => &hr [#] -> -> -> -> -> hse hq0 /=.                    (* loop entry and exit *)
        split.                                                        (* entry: all empty *)
        - by smt().
        - move=> en0 i0 nq0 queue0 st0 hi [#] _ hi0 hi1 hnq hse' hq hord hall. (* exit state *)
          rewrite to_uint_zeroextu64 /qbuilt.                         (* the queue facts *)
          have hni : i0 = spx_len.                                    (* the loop ran to len *)
          - by smt().
          split.                                                      (* start <= stop *)
          - by exact hse.
          - split.                                                    (* nq <= len *)
            - by smt().
            - split.                                                  (* queue[nq] = len *)
              - rewrite Array_wots_lanes.get_setE.
                - by smt(W32.to_uint_cmp).                            (* nq is an index *)
                - by done.                                            (* the entry written is len *)
              - split.                                                (* st[len] = 0 *)
                - by rewrite Array_wots_lanes.get_setE /#.
                - split.                                              (* en[len] = 0 *)
                  - by rewrite Array_wots_lanes.get_setE /#.
                  - split.                                            (* st, en copied *)
                    - move=> c hc.                                    (* a real chain *)
                      rewrite !Array_wots_lanes.get_setE 1,2:/# (_ : c <> spx_len) 1:/# /=. (* not the dummy *)
                      smt().                                          (* from the loop *)
                    - split.                                          (* queue entries busy *)
                      - move=> k hk.                                  (* below nq *)
                        rewrite Array_wots_lanes.get_setE.            (* read the set *)
                        - by smt(W32.to_uint_cmp).
                        - rewrite (_ : k <> to_uint nq0) 1:/# /=.     (* below the write *)
                          smt().                                      (* from the loop *)
                      - split.                                        (* queue injective *)
                        - move=> k1 k2 hk1 hk2.                       (* two slots below nq *)
                          rewrite !Array_wots_lanes.get_setE.         (* read the sets *)
                          - by smt(W32.to_uint_cmp).
                          - by smt(W32.to_uint_cmp).
                          - rewrite (_ : k1 <> to_uint nq0) 1:/# (_ : k2 <> to_uint nq0) 1:/# /=. (* below the write *)
                            move=> heq.                               (* same chain *)
                            case: (k1 < k2) => h12.                   (* increasing contradicts *)
                            - by smt().
                            - case: (k2 < k1) => h21.                 (* increasing contradicts *)
                              - by smt().
                              - smt().                                (* so k1 = k2 *)
                        - move=> c hc hc'.                            (* busy chain c *)
                          have [k [hk hqk]] := hall c _ hc'.          (* its slot *)
                          - by smt().
                          exists k.                                   (* the same slot *)
                          split.                                      (* slot in range *)
                          - by done.
                          - rewrite Array_wots_lanes.get_setE.        (* read the set *)
                            - by smt(W32.to_uint_cmp).
                            - by rewrite (_ : k <> to_uint nq0) 1:/#. (* unchanged *)
    - seq 8 : (chains = _ch /\ pkseed = _ps /\ adrs = _a
          /\ (forall c, 0 <= c < spx_len => to_uint _st.[c] <= to_uint _en.[c])
          /\ qbuilt queue st en nq_s _st _en /\ q_s = W32.zero
          /\ (forall c, 0 <= c < spx_len => slot work c = chain_in _ch c)
          /\ (forall j, 0 <= j < 4 => to_uint lchain.[j] = spx_len /\ lpos.[j] = W32.zero /\ lstop.[j] = W32.zero)).
      - have hws := wots_sigE.                                        (* the signature size *)
        have hwb : wots_lanes_bytes = (spx_len + 1) * spx_n.          (* the work size *)
        - by rewrite /wots_lanes_bytes hwl.
        have h8 : 8 * (wots_sig %/ 8) = wots_sig.                     (* whole words *)
        - rewrite hws.                                                (* n is a multiple of 8 *)
          case: hn => [|[|]] -> /#.
        seq 3 : (chains = _ch /\ pkseed = _ps /\ adrs = _a
            /\ (forall c, 0 <= c < spx_len => to_uint _st.[c] <= to_uint _en.[c])
            /\ qbuilt queue st en nq_s _st _en /\ q_s = W32.zero
            /\ forall k, 0 <= k < wots_sig => work.[k] = chains.[k]). (* chains copied to work *)
        - while (chains = _ch /\ pkseed = _ps /\ adrs = _a
              /\ (forall c, 0 <= c < spx_len => to_uint _st.[c] <= to_uint _en.[c])
              /\ qbuilt queue st en nq_s _st _en /\ q_s = W32.zero
              /\ 0 <= i <= inc /\ inc = wots_sig %/ 8
              /\ forall k, 0 <= k < 8 * i => work.[k] = chains.[k]).  (* first i words copied *)

          (* while: code in the copy loop *)
          - auto => &hr [#] -> -> -> hse hqb -> hi0 hi1 -> hcopy hi /=. (* one word *)
            split.                                                      (* frame and bounds *)
            - by done.
            - split.
              - by done.
              - split.
                - by smt().
                - move=> k hk.                                          (* a byte below the next word *)
                  rewrite Array_wots_lanes_bytes.initiE 1:/# /=.        (* read work *)
                  rewrite WArray_wots_lanes_bytes.get8_set64E 1,2:/#.   (* read the word write *)
                  case: (8 * i{hr} <= k < 8 * (i{hr} + 1)) => hk8 /=.   (* in the new word or not *)
                  - rewrite WArray_wots_sig.get64E W8u8.pack8bE 1:/# W8u8.Pack.initiE 1:/# /=. (* a byte of the read word *)
                    by rewrite /init8 WArray_wots_sig.initiE /#.        (* the chains byte *)
                  - by rewrite /init8 /get8 WArray_wots_lanes_bytes.initiE 1:/# /= hcopy 1:/#. (* an older byte *)

          (* while: code before the copy loop *)
          - auto => &hr [#] -> -> -> hse hqb -> /=.           (* loop entry and exit *)
            split.                                            (* entry: nothing copied *)
            - by smt().
            - move=> i0 work0 hi [#] hse' hqb' hi0 hi1 hcopy. (* exit state *)
              split.                                          (* start <= stop *)
              - by exact hse'.
              - split.                                        (* queue built *)
                - by exact hqb'.
                - move=> k0 hk0.                              (* a signature byte *)
                  apply hcopy.                                (* copied *)
                  smt().                                      (* all words done *)
        - seq 3 : (chains = _ch /\ pkseed = _ps /\ adrs = _a
              /\ (forall c, 0 <= c < spx_len => to_uint _st.[c] <= to_uint _en.[c])
              /\ qbuilt queue st en nq_s _st _en /\ q_s = W32.zero
              /\ forall c, 0 <= c < spx_len => slot work c = chain_in _ch c). (* the slots hold the chains *)
          - while (chains = _ch /\ pkseed = _ps /\ adrs = _a
                /\ (forall c, 0 <= c < spx_len => to_uint _st.[c] <= to_uint _en.[c])
                /\ qbuilt queue st en nq_s _st _en /\ q_s = W32.zero
                /\ wots_sig %/ 8 <= i /\ inc = (spx_len + 1) * spx_n %/ 8
                /\ forall k, 0 <= k < wots_sig => work.[k] = chains.[k]). (* padding keeps the copy *)

            (* while: code in the padding loop *)
            - auto => &hr [#] -> -> -> hse hqb -> hi0 -> hcopy hi /=.   (* one zero word *)
              split.                                                    (* frame and bounds *)
              - by done.
              - split.
                - by done.
                - split.
                  - by smt().
                  - move=> k hk.                                        (* a signature byte *)
                    rewrite Array_wots_lanes_bytes.initiE 1:/# /=.      (* read work *)
                    rewrite WArray_wots_lanes_bytes.get8_set64E 1,2:/#. (* read the word write *)
                    rewrite (_ : !(8 * i{hr} <= k < 8 * (i{hr} + 1))) 1:/# /=. (* the write is above it *)
                    by rewrite /init8 /get8 WArray_wots_lanes_bytes.initiE 1:/# /= hcopy. (* unchanged *)

            (* while: code before the padding loop *)
            - auto => &hr [#] -> -> -> hse hqb -> hcopy /=.      (* loop entry and exit *)
              split.                                             (* entry *)
              - by done.
              - move=> i0 work0 hi [#] hse' hqb' hi0 hcopy'.     (* exit state *)
                split.                                           (* start <= stop *)
                - by exact hse'.
                - split.                                         (* queue built *)
                  - by exact hqb'.
                  - move=> c hc.                                 (* a real chain *)
                    rewrite /slot /chain_in.                     (* both as byte sequences *)
                    apply eq_in_mkseq => t ht /=.                (* bytewise *)
                    rewrite (_ : c < spx_len) 1:/# /= hcopy' //. (* the copied byte *)
                    have : (c + 1) * spx_n <= spx_len * spx_n.   (* slot c inside the signature *)
                    - apply StdOrder.IntOrder.ler_wpmul2r => /#.
                    smt().                                       (* in range *)

          - while (chains = _ch /\ pkseed = _ps /\ adrs = _a
                /\ (forall c, 0 <= c < spx_len => to_uint _st.[c] <= to_uint _en.[c])
                /\ qbuilt queue st en nq_s _st _en /\ q_s = W32.zero
                /\ (forall c, 0 <= c < spx_len => slot work c = chain_in _ch c)
                /\ 0 <= j <= 4
                /\ forall j0, 0 <= j0 < j => to_uint lchain.[j0] = spx_len /\ lpos.[j0] = W32.zero /\ lstop.[j0] = W32.zero). (* first j lanes idle *)

            (* while: code in the lane loop *)
            - wp. (* lane j set to the dummy chain *)

              while (true). (* zeroing cur changes nothing tracked *)

              (* while: code in the zeroing loop *)
              - by auto. (* trivially *)

              (* while: code before the zeroing loop *)
              - auto => &hr [#] -> -> -> hse hqb -> hw hj0 hj1 hlanes hj /=. (* one lane *)
                move=> w0 _.                                     (* after the zeroing *)
                split.                                           (* frame and bounds *)
                - by done.
                - split.
                  - by done.
                  - split.
                    - by done.
                    - split.
                      - by smt().
                      - move=> j0 hj0'.                          (* a lane up to j *)
                        rewrite !Array4.get_setE 1..3:/#.        (* read the sets *)
                        case: (j0 = j{hr}) => hjj /=.            (* the new lane or not *)
                        - by rewrite W32.of_uintK modz_small /#. (* new: chain len *)
                        - smt().                                 (* older lane *)

            (* while: code before the lane loop *)
            - auto => &hr [#] -> -> -> hse hqb -> hw /=. (* loop entry and exit *)
              split.                                     (* entry *)
              - by smt().
              - move=> j0 lchain0 lpos0 lstop0 hj [#] hse' hqb' hw' hj0 hj1 hlanes. (* exit state *)
                split.                                   (* frame *)
                - by assumption.
                - split.
                  - by assumption.
                  - split.
                    - by assumption.
                    - move=> j1 hj1'.                    (* a lane *)
                      apply hlanes.                      (* idle *)
                      smt().                             (* all four done *)
      - seq 2 : (chains = _ch /\ pkseed = _ps /\ adrs = _a
            /\ (forall c, 0 <= c < spx_len => to_uint _st.[c] <= to_uint _en.[c])
            /\ qbuilt queue st en nq_s _st _en /\ q_s = W32.zero
            /\ (forall c, 0 <= c < spx_len => slot work c = chain_in _ch c)
            /\ (forall j, 0 <= j < 4 => to_uint lchain.[j] = spx_len /\ lpos.[j] = W32.zero /\ lstop.[j] = W32.zero)
            /\ seed = _ps /\ adrs_s = _a).
        - ecall (adrs_clone_eq adrs).                    (* the ADRS copy is ADRS (AdrsT) *)
          ecall (copy_nbytes_eq pkseed).                 (* the PK.seed copy is PK.seed (HashT) *)
          by auto.                                       (* the rest is unchanged *)
        - seq 6 : (qbuilt queue st en nq_s _st _en /\ seed = _ps /\ adrs_s = _a /\ to_uint q <= to_uint nq_s
              /\ lanes_ok _ch _st _en (to_list _ps) (adrs_of _a) queue nq_s
                   {| ls_pos = lpos; ls_stop = lstop; ls_chain = lchain; ls_cur = cur; ls_work = work; ls_q = q; ls_act = act |} 4).
          - while (qbuilt queue st en nq_s _st _en /\ seed = _ps /\ adrs_s = _a /\ nq = nq_s /\ one = W32.one
                /\ 0 <= j <= 4 /\ to_uint q <= to_uint nq_s
                /\ lanes_ok _ch _st _en (to_list _ps) (adrs_of _a) queue nq_s
                     {| ls_pos = lpos; ls_stop = lstop; ls_chain = lchain; ls_cur = cur; ls_work = work; ls_q = q; ls_act = act |} j). (* lanes 0 .. j stepped *)

            (* while: code in the lane loop *)
            - exists* lpos, lstop, lchain, cur, work, q, act, j.        (* the lanes before the step *)
              elim* => lp0 ls0 lc0 cu0 wk0 q0 a0 j0.                    (* as logical values *)
              conseq (_ : lpos = lp0 /\ lstop = ls0 /\ lchain = lc0 /\ cur = cu0 /\ work = wk0 /\ q = q0 /\ act = a0 /\ j = j0
                  /\ qbuilt queue st en nq_s _st _en /\ seed = _ps /\ adrs_s = _a /\ nq = nq_s /\ one = W32.one /\ 0 <= j0 < 4
                  /\ to_uint q0 <= to_uint nq_s
                  /\ lanes_ok _ch _st _en (to_list _ps) (adrs_of _a) queue nq_s
                       {| ls_pos = lp0; ls_stop = ls0; ls_chain = lc0; ls_cur = cu0; ls_work = wk0; ls_q = q0; ls_act = a0 |} j0
                  ==> qbuilt queue st en nq_s _st _en /\ seed = _ps /\ adrs_s = _a /\ nq = nq_s /\ one = W32.one /\ j = j0 + 1
                  /\ {| ls_pos = lpos; ls_stop = lstop; ls_chain = lchain; ls_cur = cur; ls_work = work; ls_q = q; ls_act = act |}
                     = lstep queue st en nq_s
                         {| ls_pos = lp0; ls_stop = ls0; ls_chain = lc0; ls_cur = cu0; ls_work = wk0; ls_q = q0; ls_act = a0 |} j0). (* the body is lstep *)
              - move=> &hr [#] <- <- <- <- <- <- <- <- * /#.            (* pre: the same state *)
              - move=> &hr [#] <- <- <- <- <- <- <- <- hqb hse ha hnq hone hj0 hj1 hq hok hj4. (* post: the state after lstep *)
                move=> act0 cur0 j1 lc' lp' ls' q1 wk' [#] _ _ _ _ _ -> hrec. (* the new lanes *)
                split.                                                  (* frame *)
                - by assumption.
                - split.
                  - by assumption.
                  - split.
                    - by assumption.
                    - split.
                      - by assumption.
                      - split.
                        - by assumption.
                        - split.                                        (* j + 1 <= 4 *)
                          - by smt().
                          - split.                                      (* the queue head stays below nq *)
                            - have -> : q1 = nhead (fun k => lp0.[k]) (fun k => ls0.[k]) q0 nq_s{hr} j0. (* the new head *)
                              - move/(congr1 (fun s => s.`ls_q)): hrec. (* from lstep *)
                                by rewrite /lstep /=.
                              have := nhead_bounds (fun k => lp0.[k]) (fun k => ls0.[k]) q0 q0 nq_s{hr} j0 _ _. (* between q0 and nq *)
                              - by done.
                              - move: hqb.                              (* nq <= len *)
                                rewrite /qbuilt => /#.
                              done.                                     (* so below nq *)
                            - rewrite hrec.                             (* the lanes after the step *)
                              by apply lane_step_ok.                    (* lane_step_ok *)
              - seq 11 : (lpos = lp0 /\ lstop = ls0 /\ lchain = lc0 /\ cur = cu0 /\ work = wk0 /\ q = q0 /\ act = a0 /\ j = j0
                    /\ qbuilt queue st en nq_s _st _en /\ seed = _ps /\ adrs_s = _a /\ nq = nq_s /\ one = W32.one /\ 0 <= j0 < 4
                    /\ to_uint q0 <= to_uint nq_s
                    /\ lanes_ok _ch _st _en (to_list _ps) (adrs_of _a) queue nq_s
                         {| ls_pos = lp0; ls_stop = ls0; ls_chain = lc0; ls_cur = cu0; ls_work = wk0; ls_q = q0; ls_act = a0 |} j0
                    /\ to_uint lc0.[j0] <= spx_len
                    /\ p = adv (fun k => lp0.[k]) (fun k => ls0.[k]) j0 /\ e = ls0.[j0] /\ c = lc0.[j0]
                    /\ to_uint off = to_uint lc0.[j0] * spx_n /\ inc = spx_n %/ 8 /\ w = 0). (* lane j advanced, its slot offset *)
                - auto => &hr [#] -> -> -> -> -> -> -> -> hqb -> -> -> -> hj0 hj1 hq hok /=. (* straight-line code *)
                  have hc : to_uint lc0.[j0] <= spx_len.                (* lane j's chain is at most len *)
                  - move: hok.                                          (* lane j not yet stepped *)
                    rewrite /lanes_ok /= => [#] _ hhi *.
                    have := hhi j0 _.                                   (* idle or real *)
                    - by done.
                    rewrite /lane_at => /#.
                  rewrite hqb hq hok hc /= /SLH64.protect_32 /adv /=.   (* the lane values *)
                  split.                                                (* bounds *)
                  - by done.
                  - rewrite W64.to_uintM to_uint_zeroextu64 W64.of_uintK. (* the offset c * n *)
                    rewrite (modz_small spx_n) 1:/#.                    (* n is small *)
                    rewrite modz_small //.                              (* so is c * n *)
                    case: hn => [|[|]] ->.                              (* c * n < 2^64 *)
                    - by smt(W32.to_uint_cmp).                          (* case 1 *)
                    - by smt(W32.to_uint_cmp).                          (* case 2 *)
                    - by smt(W32.to_uint_cmp).                          (* case 3 *)
                - seq 1 : (lpos = lp0 /\ lstop = ls0 /\ lchain = lc0 /\ cur = cu0 /\ q = q0 /\ act = a0 /\ j = j0
                      /\ qbuilt queue st en nq_s _st _en /\ seed = _ps /\ adrs_s = _a /\ nq = nq_s /\ one = W32.one /\ 0 <= j0 < 4
                      /\ to_uint q0 <= to_uint nq_s
                      /\ lanes_ok _ch _st _en (to_list _ps) (adrs_of _a) queue nq_s
                           {| ls_pos = lp0; ls_stop = ls0; ls_chain = lc0; ls_cur = cu0; ls_work = wk0; ls_q = q0; ls_act = a0 |} j0
                      /\ to_uint lc0.[j0] <= spx_len
                      /\ p = adv (fun k => lp0.[k]) (fun k => ls0.[k]) j0 /\ e = ls0.[j0] /\ c = lc0.[j0]
                      /\ work = wput wk0 (to_uint lc0.[j0]) cu0 j0).    (* lane j saved to slot c *)
                  - while (lpos = lp0 /\ lstop = ls0 /\ lchain = lc0 /\ cur = cu0 /\ q = q0 /\ act = a0 /\ j = j0
                        /\ qbuilt queue st en nq_s _st _en /\ seed = _ps /\ adrs_s = _a /\ nq = nq_s /\ one = W32.one /\ 0 <= j0 < 4
                        /\ to_uint q0 <= to_uint nq_s
                        /\ lanes_ok _ch _st _en (to_list _ps) (adrs_of _a) queue nq_s
                             {| ls_pos = lp0; ls_stop = ls0; ls_chain = lc0; ls_cur = cu0; ls_work = wk0; ls_q = q0; ls_act = a0 |} j0
                        /\ to_uint lc0.[j0] <= spx_len
                        /\ p = adv (fun k => lp0.[k]) (fun k => ls0.[k]) j0 /\ e = ls0.[j0] /\ c = lc0.[j0]
                        /\ to_uint off = to_uint lc0.[j0] * spx_n /\ inc = spx_n %/ 8 /\ 0 <= w <= inc
                        /\ forall k, 0 <= k < wots_lanes_bytes => work.[k] =
                             if to_uint lc0.[j0] * spx_n <= k < to_uint lc0.[j0] * spx_n + 8 * w
                             then cu0.[j0 * spx_n + (k - to_uint lc0.[j0] * spx_n)] else wk0.[k]). (* first w words copied *)

                    (* while: code in the word loop *)
                    - auto => &hr [#] -> -> -> -> -> -> -> hqb -> -> -> -> hj0 hj1 hq hok hc -> -> -> hoff -> hw0 hw1 hwk hw /=. (* one word *)
                      split.                                           (* frame and bounds *)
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
                                - have hcn : to_uint lc0.[j0] * spx_n + spx_n <= wots_lanes_bytes. (* slot c inside work *)
                                  - rewrite /wots_lanes_bytes hwl.     (* c <= len *)
                                    case: hn => [|[|]] -> /#.
                                  have hjn : j0 * spx_n + spx_n <= sk_bytes. (* lane j inside cur *)
                                  - rewrite /sk_bytes.                 (* j < 4 *)
                                    case: hn => [|[|]] -> /#.
                                  have h8 : 8 * (spx_n %/ 8) = spx_n.  (* n is a multiple of 8 *)
                                  - by case: hn => [|[|]] ->.
                                  have hwb : wots_lanes_bytes <= 4096. (* work is small *)
                                  - rewrite /wots_lanes_bytes hwl.     (* (len + 1) * n *)
                                    case: hn => [|[|]] -> /#.
                                  have hc0 : 0 <= to_uint lc0.[j0] * spx_n. (* the slot offset *)
                                  - by smt(W32.to_uint_cmp).
                                  have hofw : to_uint (off{hr} + W64.of_int (8 * w{hr})) = to_uint lc0.[j0] * spx_n + 8 * w{hr}. (* the word offset *)
                                  - by rewrite W64.to_uintD_small W64.of_uintK (modz_small (8 * w{hr})) /#. (* no overflow *)
                                  split.                               (* w + 1 <= n / 8 *)
                                  - by smt().
                                  - move=> k hk.                       (* a work byte *)
                                    rewrite Array_wots_lanes_bytes.initiE 1:/# /=. (* read work *)
                                    rewrite hofw WArray_wots_lanes_bytes.get8_set64_directE. (* read the word write *)
                                    - by smt().
                                    - by smt().
                                    - case: (to_uint lc0.[j0] * spx_n + 8 * w{hr} <= k < to_uint lc0.[j0] * spx_n + 8 * w{hr} + 8) => hk8 /=. (* in the new word or not *)
                                      - rewrite /get64_direct W8u8.pack8bE 1:/# W8u8.Pack.initiE 1:/# /=. (* a byte of the read word *)
                                        rewrite /init8 WArray_sk_bytes.initiE 1:/# /=. (* the cur byte *)
                                        rewrite (_ : to_uint lc0.[j0] * spx_n <= k < to_uint lc0.[j0] * spx_n + 8 * (w{hr} + 1)) 1:/# /=. (* in the copied part *)
                                        congr.                         (* same index *)
                                        ring.
                                      - rewrite /init8 /get8 WArray_wots_lanes_bytes.initiE 1:/# /= hwk //. (* an older byte *)
                                        smt().                         (* same range *)

                    (* while: code before the word loop *)
                    - auto => &hr [#] -> -> -> -> -> -> -> -> hqb -> -> -> -> hj0 hj1 hq hok hc -> -> -> hoff -> -> /=. (* loop entry and exit *)
                      rewrite hqb hq hok hc hoff /=.                    (* frame *)
                      split.                                            (* entry: nothing copied *)
                      - by smt().
                      - move=> w0 work0 hw [#] _ _ hw0 hw1' hwk'.       (* exit state *)
                        split.                                          (* j < 4 *)
                        - by done.
                        - apply Array_wots_lanes_bytes.tP => k hk.      (* bytewise *)
                          rewrite /wput Array_wots_lanes_bytes.initiE // /= hwk' //. (* the copied bytes *)
                          have -> : 8 * w0 = spx_n.                     (* all n bytes *)
                          - case: hn => [|[|]] h /#.
                          by [].                                        (* wput *)
                  - seq 20 : (lpos = lp0 /\ lstop = ls0 /\ lchain = lc0 /\ cur = cu0 /\ q = q0 /\ act = a0 /\ j = j0
                        /\ qbuilt queue st en nq_s _st _en /\ seed = _ps /\ adrs_s = _a /\ nq = nq_s /\ one = W32.one /\ 0 <= j0 < 4
                        /\ work = wput wk0 (to_uint lc0.[j0]) cu0 j0
                        /\ (fin <> W32.zero) = fin (fun k => lp0.[k]) (fun k => ls0.[k]) j0
                        /\ go = (if fin (fun k => lp0.[k]) (fun k => ls0.[k]) j0 /\ q0 \ult nq_s then W32.one else W32.zero)
                        /\ nc = queue.[to_uint q0] /\ to_uint nc <= spx_len
                        /\ c = (if fin (fun k => lp0.[k]) (fun k => ls0.[k]) j0 then nc else lc0.[j0])
                        /\ p = nposj (fun k => lp0.[k]) (fun k => ls0.[k]) (fun k => queue.[k]) (fun k => st.[k]) q0 j0
                        /\ e = nstopj (fun k => lp0.[k]) (fun k => ls0.[k]) (fun k => queue.[k]) (fun k => en.[k]) q0 j0
                        /\ to_uint off = to_uint nc * spx_n /\ inc = spx_n %/ 8 /\ w = 0). (* the refill decision *)
                    - auto => &hr [#] -> -> -> -> -> -> -> hqb -> -> -> -> hj0 hj1 hq hok hc -> -> -> -> /=. (* straight-line code *)
                      rewrite /SLH64.protect_32 !to_uint_zeroextu64 /=. (* indices *)
                      rewrite /SLH64.protect_32 /= !neq01 and01 hqb /=. (* the flags as conditions *)
                      have hnc : to_uint queue{hr}.[to_uint q0] <= spx_len. (* the next chain is at most len *)
                      - move: hqb.                                      (* the queue *)
                        rewrite /qbuilt => [#] _ hqn _ _ _ hall _ _.
                        case: (to_uint q0 = to_uint nq_s{hr}) => [-> | hlt]. (* the dummy entry *)
                        - by rewrite hqn W32.of_uintK modz_small /#.
                        - have := hall (to_uint q0) _.                  (* a real entry *)
                          - by smt(W32.to_uint_cmp).                    (* its premise *)
                          by smt(W32.to_uint_cmp).
                      rewrite /nposj /nstopj /fin /= hnc /= hj0 hj1 /=. (* the model of the lane step *)
                      rewrite W64.to_uintM to_uint_zeroextu64 W64.of_uintK (modz_small spx_n) 1:/# modz_small //. (* the offset nc * n *)
                      case: hn => [|[|]] ->.                            (* no overflow *)
                      - by smt(W32.to_uint_cmp).                        (* case 1 *)
                      - by smt(W32.to_uint_cmp).                        (* case 2 *)
                      - by smt(W32.to_uint_cmp).                        (* case 3 *)
                    - seq 1 : (lpos = lp0 /\ lstop = ls0 /\ lchain = lc0 /\ q = q0 /\ act = a0 /\ j = j0
                          /\ qbuilt queue st en nq_s _st _en /\ seed = _ps /\ adrs_s = _a /\ nq = nq_s /\ one = W32.one /\ 0 <= j0 < 4
                          /\ work = wput wk0 (to_uint lc0.[j0]) cu0 j0
                          /\ go = (if fin (fun k => lp0.[k]) (fun k => ls0.[k]) j0 /\ q0 \ult nq_s then W32.one else W32.zero)
                          /\ nc = queue.[to_uint q0]
                          /\ c = (if fin (fun k => lp0.[k]) (fun k => ls0.[k]) j0 then nc else lc0.[j0])
                          /\ p = nposj (fun k => lp0.[k]) (fun k => ls0.[k]) (fun k => queue.[k]) (fun k => st.[k]) q0 j0
                          /\ e = nstopj (fun k => lp0.[k]) (fun k => ls0.[k]) (fun k => queue.[k]) (fun k => en.[k]) q0 j0
                          /\ cur = if fin (fun k => lp0.[k]) (fun k => ls0.[k]) j0 then cget cu0 j0 work (to_uint nc) else cu0). (* slot nc loaded if finished *)
                      - while (lpos = lp0 /\ lstop = ls0 /\ lchain = lc0 /\ q = q0 /\ act = a0 /\ j = j0
                            /\ qbuilt queue st en nq_s _st _en /\ seed = _ps /\ adrs_s = _a /\ nq = nq_s /\ one = W32.one /\ 0 <= j0 < 4
                            /\ work = wput wk0 (to_uint lc0.[j0]) cu0 j0
                            /\ (fin <> W32.zero) = fin (fun k => lp0.[k]) (fun k => ls0.[k]) j0
                            /\ go = (if fin (fun k => lp0.[k]) (fun k => ls0.[k]) j0 /\ q0 \ult nq_s then W32.one else W32.zero)
                            /\ nc = queue.[to_uint q0] /\ to_uint nc <= spx_len
                            /\ c = (if fin (fun k => lp0.[k]) (fun k => ls0.[k]) j0 then nc else lc0.[j0])
                            /\ p = nposj (fun k => lp0.[k]) (fun k => ls0.[k]) (fun k => queue.[k]) (fun k => st.[k]) q0 j0
                            /\ e = nstopj (fun k => lp0.[k]) (fun k => ls0.[k]) (fun k => queue.[k]) (fun k => en.[k]) q0 j0
                            /\ to_uint off = to_uint nc * spx_n /\ inc = spx_n %/ 8 /\ 0 <= w <= inc
                            /\ forall k, 0 <= k < sk_bytes => cur.[k] =
                                 if fin (fun k => lp0.[k]) (fun k => ls0.[k]) j0 /\ j0 * spx_n <= k < j0 * spx_n + 8 * w
                                 then work.[to_uint nc * spx_n + (k - j0 * spx_n)] else cu0.[k]). (* first w words loaded *)

                        (* while: code in the word loop *)
                        - auto => &hr [#] -> -> -> -> -> -> hqb -> -> -> -> hj0 hj1 -> hfin -> -> hnc -> -> -> hoff -> hw0 hw1 hcur hw /=. (* one word *)
                          rewrite hqb hfin hnc hoff hj0 hj1 /=.        (* frame *)
                          split.                                       (* w + 1 <= n / 8 *)
                          - by smt().
                          - have hjn : j0 * spx_n + spx_n <= sk_bytes. (* lane j inside cur *)
                            - rewrite /sk_bytes.                       (* j < 4 *)
                              case: hn => [|[|]] -> /#.
                            have hcn : to_uint queue{hr}.[to_uint q0] * spx_n + spx_n <= wots_lanes_bytes. (* slot nc inside work *)
                            - rewrite /wots_lanes_bytes hwl.           (* nc <= len *)
                              case: hn => [|[|]] -> /#.
                            have h8 : 8 * (spx_n %/ 8) = spx_n.        (* n is a multiple of 8 *)
                            - by case: hn => [|[|]] ->.
                            have hwb : wots_lanes_bytes <= 4096.       (* work is small *)
                            - rewrite /wots_lanes_bytes hwl.           (* (len + 1) * n *)
                              case: hn => [|[|]] -> /#.
                            have hj0n : 0 <= j0 * spx_n.               (* the lane offset *)
                            - by smt().
                            have hc0 : 0 <= to_uint queue{hr}.[to_uint q0] * spx_n. (* the slot offset *)
                            - by smt(W32.to_uint_cmp).
                            have hofw : to_uint (off{hr} + W64.of_int (8 * w{hr})) = to_uint queue{hr}.[to_uint q0] * spx_n + 8 * w{hr}. (* the word offset *)
                            - by rewrite W64.to_uintD_small W64.of_uintK (modz_small (8 * w{hr})) /#. (* no overflow *)
                            move=> k hk.                               (* a cur byte *)
                            rewrite Array_sk_bytes.initiE 1:/# /= WArray_sk_bytes.get8_set64_directE. (* read the word write *)
                            - by smt().
                            - by smt().
                            - case: (j0 * spx_n + 8 * w{hr} <= k < j0 * spx_n + 8 * w{hr} + 8) => hk8 /=. (* in the new word or not *)
                              - case: (Top.fin (fun k => lp0.[k]) (fun k => ls0.[k]) j0) => hF. (* lane j finished or not *)
                                - rewrite hF /= hofw /get64_direct W8u8.pack8bE 1:/# W8u8.Pack.initiE 1:/# /=. (* a byte of the slot word *)
                                  rewrite /init8 WArray_wots_lanes_bytes.initiE 1:/# /=. (* the work byte *)
                                  rewrite (_ : j0 * spx_n <= k < j0 * spx_n + 8 * (w{hr} + 1)) 1:/# /=. (* in the loaded part *)
                                  congr.                               (* same index *)
                                  ring.
                                - rewrite hF /= /get64_direct W8u8.pack8bE 1:/# W8u8.Pack.initiE 1:/# /=. (* a byte of the lane word *)
                                  rewrite /init8 WArray_sk_bytes.initiE 1:/# /= hcur 1:/# hF /=. (* the old cur byte *)
                                  congr.                               (* same index *)
                                  ring.
                              - rewrite /init8 /get8 WArray_sk_bytes.initiE 1:/# /= hcur //. (* an older byte *)
                                smt().                                 (* same range *)

                        (* while: code before the word loop *)
                        - auto => &hr [#] -> -> -> -> -> -> -> hqb -> -> -> -> hj0 hj1 -> hfin -> -> hnc -> -> -> hoff -> -> /=. (* loop entry and exit *)
                          rewrite hqb hfin hnc hoff hj0 hj1 /=. (* frame *)
                          split.                                (* entry: nothing loaded *)
                          - by smt().
                          - move=> cur0 w0 hw [#] hw0 hw1 hcur. (* exit state *)
                            have h8 : 8 * (spx_n %/ 8) = spx_n. (* n is a multiple of 8 *)
                            - by case: hn => [|[|]] ->.
                            case: (Top.fin (fun k => lp0.[k]) (fun k => ls0.[k]) j0) => hF /=. (* lane j finished or not *)
                            - apply Array_sk_bytes.tP => k hk.  (* bytewise *)
                              rewrite hF /= /cget Array_sk_bytes.initiE // /= hcur // hF /=. (* the loaded bytes *)
                              smt().                            (* all n bytes *)
                            - apply Array_sk_bytes.tP => k hk.  (* bytewise *)
                              by rewrite hcur // hF.            (* cur unchanged *)
                      - by auto => &hr [#] -> -> -> -> -> -> hqb -> -> -> -> hj0 hj1 -> -> -> -> -> -> -> /=. (* the new lane state is lstep *)

            (* while: code before the lane loop *)
            - auto => &hr [#] _ _ _ hse hqb hqs hw hidle hs ha /=.      (* loop entry and exit *)
              rewrite hqs hs ha /=.                                     (* the state before the loop *)
              split.                                                    (* entry: all lanes idle *)
              - split.                                                  (* queue built *)
                - by exact hqb.
                - split.                                                (* head 0 <= nq *)
                  - by smt(W32.to_uint_cmp).
                  - rewrite /lanes_ok /=.                               (* the parts of lanes_ok *)
                    split.                                              (* no lane stepped yet *)
                    - by smt().
                    - split.                                            (* each lane idle *)
                      - move=> k hk.                                    (* lane k *)
                        rewrite /lane_at.                               (* on the dummy chain *)
                        left.
                        apply hidle => //.
                      - split.                                          (* no lane stepped yet *)
                        - by smt().
                        - split.                                        (* all on the dummy chain *)
                          - rewrite /ldistinct => j1 j2 hj1 hj2 _.      (* no real chain *)
                            have := hidle j1 hj1 => /#.
                          - split.                                      (* no busy lane counted *)
                            - rewrite /work_ok => c hc.                 (* slot c *)
                              have hsl : slot work{hr} c = cval _ch _st (to_list _ps) (adrs_of _a) c (to_uint _st.[c]). (* holds the chain input *)
                              - by rewrite hw // /cval /= chain0.       (* zero steps *)
                              split.                                    (* waiting: at its start *)
                              - move=> _.
                                exact hsl.
                              - move=> hnw _.                           (* not waiting *)
                                have hse' : to_uint _st.[c] = to_uint _en.[c]. (* then start = stop *)
                                - case: (to_uint _st.[c] < to_uint _en.[c]) => hlt. (* start < stop *)
                                  - move: hqb.                          (* would be queued *)
                                    rewrite /qbuilt => [#] _ _ _ _ _ _ _ hall.
                                    have [k [hk hqk]] := hall c hc hlt. (* at index k *)
                                    move: hnw.                          (* so waiting *)
                                    rewrite /waiting => /#.
                                  - by smt().
                                by rewrite hsl hse'.                    (* at its stop *)
                            - by rewrite /bcnt StdBigop.Bigint.BIA.big_geq.
              - move=> act0 cur0 j0 lchain0 lpos0 lstop0 q0 work0 hj [#] hqb' hj0 hj1 hq0 hok. (* exit state *)
                have hj4 : j0 = 4.                                      (* all four lanes stepped *)
                - by smt().
                by rewrite -hj4.                                        (* the invariant at 4 *)
          - seq 2 : (qbuilt queue st en nq_s _st _en /\ seed = _ps /\ adrs_s = _a /\ to_uint q_s <= to_uint nq_s
                /\ lanes_ok _ch _st _en (to_list _ps) (adrs_of _a) queue nq_s
                     {| ls_pos = lpos; ls_stop = lstop; ls_chain = lchain; ls_cur = cur; ls_work = work; ls_q = q_s; ls_act = act |} 4).
            - auto => &hr /=.                                           (* the head saved, act unprotected *)
              by rewrite /SLH64.protect_32.
            - seq 1 : (qbuilt queue st en nq_s _st _en /\ seed = _ps /\ adrs_s = _a /\ to_uint q_s <= to_uint nq_s
                  /\ lanes_ok _ch _st _en (to_list _ps) (adrs_of _a) queue nq_s
                       {| ls_pos = lpos; ls_stop = lstop; ls_chain = lchain; ls_cur = cur; ls_work = work; ls_q = q_s; ls_act = act |} 4
                  /\ act = W32.zero).
              - while (qbuilt queue st en nq_s _st _en /\ seed = _ps /\ adrs_s = _a /\ to_uint q_s <= to_uint nq_s
                    /\ lanes_ok _ch _st _en (to_list _ps) (adrs_of _a) queue nq_s
                         {| ls_pos = lpos; ls_stop = lstop; ls_chain = lchain; ls_cur = cur; ls_work = work; ls_q = q_s; ls_act = act |} 4). (* all lanes at the start of a round *)

                (* while: code in the round loop *)
                - seq 2 : (qbuilt queue st en nq_s _st _en /\ seed = _ps /\ adrs_s = _a /\ to_uint q_s <= to_uint nq_s
                      /\ lanes_ok _ch _st _en (to_list _ps) (adrs_of _a) queue nq_s
                           {| ls_pos = lpos; ls_stop = lstop; ls_chain = lchain; ls_cur = cur; ls_work = work; ls_q = q_s; ls_act = act |} 4
                      /\ forall l, 0 <= l < 4 => w67.[2 * l] = lchain.[l] /\ w67.[2 * l + 1] = lpos.[l]). (* w67: the chain and hash address of each lane *)
                  - while (qbuilt queue st en nq_s _st _en /\ seed = _ps /\ adrs_s = _a /\ to_uint q_s <= to_uint nq_s
                        /\ lanes_ok _ch _st _en (to_list _ps) (adrs_of _a) queue nq_s
                             {| ls_pos = lpos; ls_stop = lstop; ls_chain = lchain; ls_cur = cur; ls_work = work; ls_q = q_s; ls_act = act |} 4
                        /\ 0 <= j <= 4 /\ forall l, 0 <= l < j => w67.[2 * l] = lchain.[l] /\ w67.[2 * l + 1] = lpos.[l]). (* first j lanes written *)

                    (* while: code in the lane loop *)
                    - auto => &hr [#] hqb hs ha hq hok hj0 hj1 hw hj /=. (* one lane *)
                      rewrite hqb hs ha hq hok /=.                       (* frame *)
                      split.                                             (* bounds *)
                      - by smt().
                      - move=> l hl'.                                    (* a lane up to j *)
                        rewrite !Array8.get_setE 1..4:/#.                (* read the writes *)
                        smt().                                           (* lane j or an older lane *)

                    (* while: code before the lane loop *)
                    - auto => &hr [#] hqb hs ha hq hok _ /=.            (* loop entry and exit *)
                      rewrite hqb hs ha hq hok /=.                      (* frame *)
                      split.                                            (* entry: no lane written *)
                      - by smt().
                      - move=> j0 w67_0 hj [#] hj0 hj1 hw l hl'.        (* exit state *)
                        apply hw => /#.                                 (* all four lanes written *)
                  - seq 7 : (qbuilt queue st en nq_s _st _en /\ seed = _ps /\ adrs_s = _a /\ nq = nq_s /\ one = W32.one
                        /\ 0 <= j <= 4 /\ to_uint q <= to_uint nq_s
                        /\ lanes_ok _ch _st _en (to_list _ps) (adrs_of _a) queue nq_s
                             {| ls_pos = lpos; ls_stop = lstop; ls_chain = lchain; ls_cur = cur; ls_work = work; ls_q = q; ls_act = act |} j). (* the lane loop invariant at lane 0 *)
                    - wp.                                               (* the resets after the hash *)
                      ecall (Hash.thash_x4_n_io_correct (to_list seed) adrs_s w67 cur). (* one hash in each lane (HashT) *)
                      auto => &hr [#] hqb hs ha hq hok hw cur' hcur /=. (* the hashed lanes *)
                      rewrite hqb hq /=.                                (* frame *)
                      move: (lanes_hash _ch _st _en (to_list _ps) _a w67{hr} queue{hr} nq_s{hr} _ cur' _ hok). (* lanes_hash *)
                      - move=> l hl'.                                   (* lane l *)
                        rewrite /= -hs -ha.                             (* PK.seed and ADRS *)
                        have := hw l hl'.                               (* its addresses and hash *)
                        by have := hcur l hl'.
                      - by [].                                          (* the lanes one step further *)
                    - seq 1 : (qbuilt queue st en nq_s _st _en /\ seed = _ps /\ adrs_s = _a /\ to_uint q <= to_uint nq_s
                          /\ lanes_ok _ch _st _en (to_list _ps) (adrs_of _a) queue nq_s
                               {| ls_pos = lpos; ls_stop = lstop; ls_chain = lchain; ls_cur = cur; ls_work = work; ls_q = q; ls_act = act |} 4). (* all lanes stepped *)
                      - while (qbuilt queue st en nq_s _st _en /\ seed = _ps /\ adrs_s = _a /\ nq = nq_s /\ one = W32.one
                            /\ 0 <= j <= 4 /\ to_uint q <= to_uint nq_s
                            /\ lanes_ok _ch _st _en (to_list _ps) (adrs_of _a) queue nq_s
                                 {| ls_pos = lpos; ls_stop = lstop; ls_chain = lchain; ls_cur = cur; ls_work = work; ls_q = q; ls_act = act |} j). (* lanes 0 .. j stepped *)

                        (* while: code in the lane loop *)
                        - exists* lpos, lstop, lchain, cur, work, q, act, j. (* the lanes before the step *)
                          elim* => lp0 ls0 lc0 cu0 wk0 q0 a0 j0.         (* as logical values *)
                          conseq (_ : lpos = lp0 /\ lstop = ls0 /\ lchain = lc0 /\ cur = cu0 /\ work = wk0 /\ q = q0 /\ act = a0 /\ j = j0
                              /\ qbuilt queue st en nq_s _st _en /\ seed = _ps /\ adrs_s = _a /\ nq = nq_s /\ one = W32.one /\ 0 <= j0 < 4
                              /\ to_uint q0 <= to_uint nq_s
                              /\ lanes_ok _ch _st _en (to_list _ps) (adrs_of _a) queue nq_s
                                   {| ls_pos = lp0; ls_stop = ls0; ls_chain = lc0; ls_cur = cu0; ls_work = wk0; ls_q = q0; ls_act = a0 |} j0
                              ==> qbuilt queue st en nq_s _st _en /\ seed = _ps /\ adrs_s = _a /\ nq = nq_s /\ one = W32.one /\ j = j0 + 1
                              /\ {| ls_pos = lpos; ls_stop = lstop; ls_chain = lchain; ls_cur = cur; ls_work = work; ls_q = q; ls_act = act |}
                                 = lstep queue st en nq_s
                                     {| ls_pos = lp0; ls_stop = ls0; ls_chain = lc0; ls_cur = cu0; ls_work = wk0; ls_q = q0; ls_act = a0 |} j0). (* the body is lstep *)
                          - move=> &hr [#] <- <- <- <- <- <- <- <- * /#. (* pre: the same state *)
                          - move=> &hr [#] <- <- <- <- <- <- <- <- hqb hse ha hnq hone hj0 hj1 hq hok hj4. (* post: the state after lstep *)
                            move=> act0 cur0 j1 lc' lp' ls' q1 wk' [#] _ _ _ _ _ -> hrec. (* the new lanes *)
                            split.                                       (* frame *)
                            - by assumption.
                            - split.
                              - by assumption.
                              - split.
                                - by assumption.
                                - split.
                                  - by assumption.
                                  - split.
                                    - by assumption.
                                    - split.                             (* j + 1 <= 4 *)
                                      - by smt().
                                      - split.                           (* the queue head stays below nq *)
                                        - have -> : q1 = nhead (fun k => lp0.[k]) (fun k => ls0.[k]) q0 nq_s{hr} j0. (* the new head *)
                                          - move/(congr1 (fun s => s.`ls_q)): hrec. (* from lstep *)
                                            by rewrite /lstep /=.
                                          have := nhead_bounds (fun k => lp0.[k]) (fun k => ls0.[k]) q0 q0 nq_s{hr} j0 _ _. (* between q0 and nq *)
                                          - by done.
                                          - move: hqb.                   (* nq <= len *)
                                            rewrite /qbuilt => /#.
                                          done.                          (* so below nq *)
                                        - rewrite hrec.                  (* the lanes after the step *)
                                          by apply lane_step_ok.         (* lane_step_ok *)
                          - seq 11 : (lpos = lp0 /\ lstop = ls0 /\ lchain = lc0 /\ cur = cu0 /\ work = wk0 /\ q = q0 /\ act = a0 /\ j = j0
                                /\ qbuilt queue st en nq_s _st _en /\ seed = _ps /\ adrs_s = _a /\ nq = nq_s /\ one = W32.one /\ 0 <= j0 < 4
                                /\ to_uint q0 <= to_uint nq_s
                                /\ lanes_ok _ch _st _en (to_list _ps) (adrs_of _a) queue nq_s
                                     {| ls_pos = lp0; ls_stop = ls0; ls_chain = lc0; ls_cur = cu0; ls_work = wk0; ls_q = q0; ls_act = a0 |} j0
                                /\ to_uint lc0.[j0] <= spx_len
                                /\ p = adv (fun k => lp0.[k]) (fun k => ls0.[k]) j0 /\ e = ls0.[j0] /\ c = lc0.[j0]
                                /\ to_uint off = to_uint lc0.[j0] * spx_n /\ inc = spx_n %/ 8 /\ w = 0). (* lane j advanced, its slot offset *)
                            - auto => &hr [#] -> -> -> -> -> -> -> -> hqb -> -> -> -> hj0 hj1 hq hok /=. (* straight-line code *)
                              have hc : to_uint lc0.[j0] <= spx_len.     (* lane j's chain is at most len *)
                              - move: hok.                               (* lane j not yet stepped *)
                                rewrite /lanes_ok /= => [#] _ hhi *.
                                have := hhi j0 _.                        (* idle or real *)
                                - by done.
                                rewrite /lane_at => /#.
                              rewrite hqb hq hok hc /= /SLH64.protect_32 /adv /=. (* the lane values *)
                              split.                                     (* bounds *)
                              - by done.
                              - rewrite W64.to_uintM to_uint_zeroextu64 W64.of_uintK. (* the offset c * n *)
                                rewrite (modz_small spx_n) 1:/#.         (* n is small *)
                                rewrite modz_small //.                   (* so is c * n *)
                                case: hn => [|[|]] ->.                   (* c * n < 2^64 *)
                                - by smt(W32.to_uint_cmp).               (* case 1 *)
                                - by smt(W32.to_uint_cmp).               (* case 2 *)
                                - by smt(W32.to_uint_cmp).               (* case 3 *)
                            - seq 1 : (lpos = lp0 /\ lstop = ls0 /\ lchain = lc0 /\ cur = cu0 /\ q = q0 /\ act = a0 /\ j = j0
                                  /\ qbuilt queue st en nq_s _st _en /\ seed = _ps /\ adrs_s = _a /\ nq = nq_s /\ one = W32.one /\ 0 <= j0 < 4
                                  /\ to_uint q0 <= to_uint nq_s
                                  /\ lanes_ok _ch _st _en (to_list _ps) (adrs_of _a) queue nq_s
                                       {| ls_pos = lp0; ls_stop = ls0; ls_chain = lc0; ls_cur = cu0; ls_work = wk0; ls_q = q0; ls_act = a0 |} j0
                                  /\ to_uint lc0.[j0] <= spx_len
                                  /\ p = adv (fun k => lp0.[k]) (fun k => ls0.[k]) j0 /\ e = ls0.[j0] /\ c = lc0.[j0]
                                  /\ work = wput wk0 (to_uint lc0.[j0]) cu0 j0). (* lane j saved to slot c *)
                              - while (lpos = lp0 /\ lstop = ls0 /\ lchain = lc0 /\ cur = cu0 /\ q = q0 /\ act = a0 /\ j = j0
                                    /\ qbuilt queue st en nq_s _st _en /\ seed = _ps /\ adrs_s = _a /\ nq = nq_s /\ one = W32.one /\ 0 <= j0 < 4
                                    /\ to_uint q0 <= to_uint nq_s
                                    /\ lanes_ok _ch _st _en (to_list _ps) (adrs_of _a) queue nq_s
                                         {| ls_pos = lp0; ls_stop = ls0; ls_chain = lc0; ls_cur = cu0; ls_work = wk0; ls_q = q0; ls_act = a0 |} j0
                                    /\ to_uint lc0.[j0] <= spx_len
                                    /\ p = adv (fun k => lp0.[k]) (fun k => ls0.[k]) j0 /\ e = ls0.[j0] /\ c = lc0.[j0]
                                    /\ to_uint off = to_uint lc0.[j0] * spx_n /\ inc = spx_n %/ 8 /\ 0 <= w <= inc
                                    /\ forall k, 0 <= k < wots_lanes_bytes => work.[k] =
                                         if to_uint lc0.[j0] * spx_n <= k < to_uint lc0.[j0] * spx_n + 8 * w
                                         then cu0.[j0 * spx_n + (k - to_uint lc0.[j0] * spx_n)] else wk0.[k]). (* first w words copied *)

                                (* while: code in the word loop *)
                                - auto => &hr [#] -> -> -> -> -> -> -> hqb -> -> -> -> hj0 hj1 hq hok hc -> -> -> hoff -> hw0 hw1 hwk hw /=. (* one word *)
                                  split.                           (* frame and bounds *)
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
                                            - have hcn : to_uint lc0.[j0] * spx_n + spx_n <= wots_lanes_bytes. (* slot c inside work *)
                                              - rewrite /wots_lanes_bytes hwl. (* c <= len *)
                                                case: hn => [|[|]] -> /#.
                                              have hjn : j0 * spx_n + spx_n <= sk_bytes. (* lane j inside cur *)
                                              - rewrite /sk_bytes. (* j < 4 *)
                                                case: hn => [|[|]] -> /#.
                                              have h8 : 8 * (spx_n %/ 8) = spx_n. (* n is a multiple of 8 *)
                                              - by case: hn => [|[|]] ->.
                                              have hwb : wots_lanes_bytes <= 4096. (* work is small *)
                                              - rewrite /wots_lanes_bytes hwl. (* (len + 1) * n *)
                                                case: hn => [|[|]] -> /#.
                                              have hc0 : 0 <= to_uint lc0.[j0] * spx_n. (* the slot offset *)
                                              - by smt(W32.to_uint_cmp).
                                              have hofw : to_uint (off{hr} + W64.of_int (8 * w{hr})) = to_uint lc0.[j0] * spx_n + 8 * w{hr}. (* the word offset *)
                                              - by rewrite W64.to_uintD_small W64.of_uintK (modz_small (8 * w{hr})) /#. (* no overflow *)
                                              split.               (* w + 1 <= n / 8 *)
                                              - by smt().
                                              - move=> k hk.       (* a work byte *)
                                                rewrite Array_wots_lanes_bytes.initiE 1:/# /=. (* read work *)
                                                rewrite hofw WArray_wots_lanes_bytes.get8_set64_directE. (* read the word write *)
                                                - by smt().
                                                - by smt().
                                                - case: (to_uint lc0.[j0] * spx_n + 8 * w{hr} <= k < to_uint lc0.[j0] * spx_n + 8 * w{hr} + 8) => hk8 /=. (* in the new word or not *)
                                                  - rewrite /get64_direct W8u8.pack8bE 1:/# W8u8.Pack.initiE 1:/# /=. (* a byte of the read word *)
                                                    rewrite /init8 WArray_sk_bytes.initiE 1:/# /=. (* the cur byte *)
                                                    rewrite (_ : to_uint lc0.[j0] * spx_n <= k < to_uint lc0.[j0] * spx_n + 8 * (w{hr} + 1)) 1:/# /=. (* in the copied part *)
                                                    congr.         (* same index *)
                                                    ring.
                                                  - rewrite /init8 /get8 WArray_wots_lanes_bytes.initiE 1:/# /= hwk //. (* an older byte *)
                                                    smt().         (* same range *)

                                (* while: code before the word loop *)
                                - auto => &hr [#] -> -> -> -> -> -> -> -> hqb -> -> -> -> hj0 hj1 hq hok hc -> -> -> hoff -> -> /=. (* loop entry and exit *)
                                  rewrite hqb hq hok hc hoff /=.   (* frame *)
                                  split.                           (* entry: nothing copied *)
                                  - by smt().
                                  - move=> w0 work0 hw [#] _ _ hw0 hw1' hwk'. (* exit state *)
                                    split.                         (* j < 4 *)
                                    - by done.
                                    - apply Array_wots_lanes_bytes.tP => k hk. (* bytewise *)
                                      rewrite /wput Array_wots_lanes_bytes.initiE // /= hwk' //. (* the copied bytes *)
                                      have -> : 8 * w0 = spx_n.    (* all n bytes *)
                                      - case: hn => [|[|]] h /#.
                                      by [].                       (* wput *)
                              - seq 20 : (lpos = lp0 /\ lstop = ls0 /\ lchain = lc0 /\ cur = cu0 /\ q = q0 /\ act = a0 /\ j = j0
                                    /\ qbuilt queue st en nq_s _st _en /\ seed = _ps /\ adrs_s = _a /\ nq = nq_s /\ one = W32.one /\ 0 <= j0 < 4
                                    /\ work = wput wk0 (to_uint lc0.[j0]) cu0 j0
                                    /\ (fin <> W32.zero) = fin (fun k => lp0.[k]) (fun k => ls0.[k]) j0
                                    /\ go = (if fin (fun k => lp0.[k]) (fun k => ls0.[k]) j0 /\ q0 \ult nq_s then W32.one else W32.zero)
                                    /\ nc = queue.[to_uint q0] /\ to_uint nc <= spx_len
                                    /\ c = (if fin (fun k => lp0.[k]) (fun k => ls0.[k]) j0 then nc else lc0.[j0])
                                    /\ p = nposj (fun k => lp0.[k]) (fun k => ls0.[k]) (fun k => queue.[k]) (fun k => st.[k]) q0 j0
                                    /\ e = nstopj (fun k => lp0.[k]) (fun k => ls0.[k]) (fun k => queue.[k]) (fun k => en.[k]) q0 j0
                                    /\ to_uint off = to_uint nc * spx_n /\ inc = spx_n %/ 8 /\ w = 0). (* the refill decision *)
                                - auto => &hr [#] -> -> -> -> -> -> -> hqb -> -> -> -> hj0 hj1 hq hok hc -> -> -> -> /=. (* straight-line code *)
                                  rewrite /SLH64.protect_32 !to_uint_zeroextu64 /=. (* indices *)
                                  rewrite /SLH64.protect_32 /= !neq01 and01 hqb /=. (* the flags as conditions *)
                                  have hnc : to_uint queue{hr}.[to_uint q0] <= spx_len. (* the next chain is at most len *)
                                  - move: hqb.                     (* the queue *)
                                    rewrite /qbuilt => [#] _ hqn _ _ _ hall _ _.
                                    case: (to_uint q0 = to_uint nq_s{hr}) => [-> | hlt]. (* the dummy entry *)
                                    - by rewrite hqn W32.of_uintK modz_small /#.
                                    - have := hall (to_uint q0) _. (* a real entry *)
                                      - by smt(W32.to_uint_cmp).   (* its premise *)
                                      by smt(W32.to_uint_cmp).
                                  rewrite /nposj /nstopj /fin /= hnc /= hj0 hj1 /=. (* the model of the lane step *)
                                  rewrite W64.to_uintM to_uint_zeroextu64 W64.of_uintK (modz_small spx_n) 1:/# modz_small //. (* the offset nc * n *)
                                  case: hn => [|[|]] ->.           (* no overflow *)
                                  - by smt(W32.to_uint_cmp).       (* case 1 *)
                                  - by smt(W32.to_uint_cmp).       (* case 2 *)
                                  - by smt(W32.to_uint_cmp).       (* case 3 *)
                                - seq 1 : (lpos = lp0 /\ lstop = ls0 /\ lchain = lc0 /\ q = q0 /\ act = a0 /\ j = j0
                                      /\ qbuilt queue st en nq_s _st _en /\ seed = _ps /\ adrs_s = _a /\ nq = nq_s /\ one = W32.one /\ 0 <= j0 < 4
                                      /\ work = wput wk0 (to_uint lc0.[j0]) cu0 j0
                                      /\ go = (if fin (fun k => lp0.[k]) (fun k => ls0.[k]) j0 /\ q0 \ult nq_s then W32.one else W32.zero)
                                      /\ nc = queue.[to_uint q0]
                                      /\ c = (if fin (fun k => lp0.[k]) (fun k => ls0.[k]) j0 then nc else lc0.[j0])
                                      /\ p = nposj (fun k => lp0.[k]) (fun k => ls0.[k]) (fun k => queue.[k]) (fun k => st.[k]) q0 j0
                                      /\ e = nstopj (fun k => lp0.[k]) (fun k => ls0.[k]) (fun k => queue.[k]) (fun k => en.[k]) q0 j0
                                      /\ cur = if fin (fun k => lp0.[k]) (fun k => ls0.[k]) j0 then cget cu0 j0 work (to_uint nc) else cu0). (* slot nc loaded if finished *)
                                  - while (lpos = lp0 /\ lstop = ls0 /\ lchain = lc0 /\ q = q0 /\ act = a0 /\ j = j0
                                        /\ qbuilt queue st en nq_s _st _en /\ seed = _ps /\ adrs_s = _a /\ nq = nq_s /\ one = W32.one /\ 0 <= j0 < 4
                                        /\ work = wput wk0 (to_uint lc0.[j0]) cu0 j0
                                        /\ (fin <> W32.zero) = fin (fun k => lp0.[k]) (fun k => ls0.[k]) j0
                                        /\ go = (if fin (fun k => lp0.[k]) (fun k => ls0.[k]) j0 /\ q0 \ult nq_s then W32.one else W32.zero)
                                        /\ nc = queue.[to_uint q0] /\ to_uint nc <= spx_len
                                        /\ c = (if fin (fun k => lp0.[k]) (fun k => ls0.[k]) j0 then nc else lc0.[j0])
                                        /\ p = nposj (fun k => lp0.[k]) (fun k => ls0.[k]) (fun k => queue.[k]) (fun k => st.[k]) q0 j0
                                        /\ e = nstopj (fun k => lp0.[k]) (fun k => ls0.[k]) (fun k => queue.[k]) (fun k => en.[k]) q0 j0
                                        /\ to_uint off = to_uint nc * spx_n /\ inc = spx_n %/ 8 /\ 0 <= w <= inc
                                        /\ forall k, 0 <= k < sk_bytes => cur.[k] =
                                             if fin (fun k => lp0.[k]) (fun k => ls0.[k]) j0 /\ j0 * spx_n <= k < j0 * spx_n + 8 * w
                                             then work.[to_uint nc * spx_n + (k - j0 * spx_n)] else cu0.[k]). (* first w words loaded *)

                                    (* while: code in the word loop *)
                                    - auto => &hr [#] -> -> -> -> -> -> hqb -> -> -> -> hj0 hj1 -> hfin -> -> hnc -> -> -> hoff -> hw0 hw1 hcur hw /=. (* one word *)
                                      rewrite hqb hfin hnc hoff hj0 hj1 /=. (* frame *)
                                      split.                             (* w + 1 <= n / 8 *)
                                      - by smt().
                                      - have hjn : j0 * spx_n + spx_n <= sk_bytes. (* lane j inside cur *)
                                        - rewrite /sk_bytes.             (* j < 4 *)
                                          case: hn => [|[|]] -> /#.
                                        have hcn : to_uint queue{hr}.[to_uint q0] * spx_n + spx_n <= wots_lanes_bytes. (* slot nc inside work *)
                                        - rewrite /wots_lanes_bytes hwl. (* nc <= len *)
                                          case: hn => [|[|]] -> /#.
                                        have h8 : 8 * (spx_n %/ 8) = spx_n. (* n is a multiple of 8 *)
                                        - by case: hn => [|[|]] ->.
                                        have hwb : wots_lanes_bytes <= 4096. (* work is small *)
                                        - rewrite /wots_lanes_bytes hwl. (* (len + 1) * n *)
                                          case: hn => [|[|]] -> /#.
                                        have hj0n : 0 <= j0 * spx_n.     (* the lane offset *)
                                        - by smt().
                                        have hc0 : 0 <= to_uint queue{hr}.[to_uint q0] * spx_n. (* the slot offset *)
                                        - by smt(W32.to_uint_cmp).
                                        have hofw : to_uint (off{hr} + W64.of_int (8 * w{hr})) = to_uint queue{hr}.[to_uint q0] * spx_n + 8 * w{hr}. (* the word offset *)
                                        - by rewrite W64.to_uintD_small W64.of_uintK (modz_small (8 * w{hr})) /#. (* no overflow *)
                                        move=> k hk.                     (* a cur byte *)
                                        rewrite Array_sk_bytes.initiE 1:/# /= WArray_sk_bytes.get8_set64_directE. (* read the word write *)
                                        - by smt().
                                        - by smt().
                                        - case: (j0 * spx_n + 8 * w{hr} <= k < j0 * spx_n + 8 * w{hr} + 8) => hk8 /=. (* in the new word or not *)
                                          - case: (Top.fin (fun k => lp0.[k]) (fun k => ls0.[k]) j0) => hF. (* lane j finished or not *)
                                            - rewrite hF /= hofw /get64_direct W8u8.pack8bE 1:/# W8u8.Pack.initiE 1:/# /=. (* a byte of the slot word *)
                                              rewrite /init8 WArray_wots_lanes_bytes.initiE 1:/# /=. (* the work byte *)
                                              rewrite (_ : j0 * spx_n <= k < j0 * spx_n + 8 * (w{hr} + 1)) 1:/# /=. (* in the loaded part *)
                                              congr.                     (* same index *)
                                              ring.
                                            - rewrite hF /= /get64_direct W8u8.pack8bE 1:/# W8u8.Pack.initiE 1:/# /=. (* a byte of the lane word *)
                                              rewrite /init8 WArray_sk_bytes.initiE 1:/# /= hcur 1:/# hF /=. (* the old cur byte *)
                                              congr.                     (* same index *)
                                              ring.
                                          - rewrite /init8 /get8 WArray_sk_bytes.initiE 1:/# /= hcur //. (* an older byte *)
                                            smt().                       (* same range *)

                                    (* while: code before the word loop *)
                                    - auto => &hr [#] -> -> -> -> -> -> -> hqb -> -> -> -> hj0 hj1 -> hfin -> -> hnc -> -> -> hoff -> -> /=. (* loop entry and exit *)
                                      rewrite hqb hfin hnc hoff hj0 hj1 /=. (* frame *)
                                      split.                     (* entry: nothing loaded *)
                                      - by smt().
                                      - move=> cur0 w0 hw [#] hw0 hw1 hcur. (* exit state *)
                                        have h8 : 8 * (spx_n %/ 8) = spx_n. (* n is a multiple of 8 *)
                                        - by case: hn => [|[|]] ->.
                                        case: (Top.fin (fun k => lp0.[k]) (fun k => ls0.[k]) j0) => hF /=. (* lane j finished or not *)
                                        - apply Array_sk_bytes.tP => k hk. (* bytewise *)
                                          rewrite hF /= /cget Array_sk_bytes.initiE // /= hcur // hF /=. (* the loaded bytes *)
                                          smt().                 (* all n bytes *)
                                        - apply Array_sk_bytes.tP => k hk. (* bytewise *)
                                          by rewrite hcur // hF. (* cur unchanged *)
                                  - by auto => &hr [#] -> -> -> -> -> -> hqb -> -> -> -> hj0 hj1 -> -> -> -> -> -> -> /=. (* the new lane state is lstep *)

                        (* while: code before the lane loop *)
                        - auto => &hr [#] hqb hs ha hnq hone hj0 hj1 hq hok /=. (* loop entry and exit *)
                          rewrite hqb hs ha hnq hone hj0 hj1 hq hok /=. (* entry: the invariant *)
                          move=> act0 cur0 j0 lchain0 lpos0 lstop0 q0 work0 hj [#] hj0' hj1' hq0 hok'. (* exit state *)
                          have hj4 : j0 = 4.                            (* all four lanes stepped *)
                          - by smt().
                          by rewrite -hj4.                              (* the invariant at 4 *)
                      - auto => &hr /=.                                 (* the head saved, act unprotected *)
                        by rewrite /SLH64.protect_32.

                (* while: code before the round loop *)
                - by auto.                                             (* the invariant, and act = 0 on exit *)
              - seq 3 : ((forall c, 0 <= c < spx_len => slot work c = cval _ch _st (to_list _ps) (adrs_of _a) c (to_uint _en.[c]))
                    /\ inc = wots_sig %/ 8 /\ i = 0).                  (* every slot holds its chain at its stop *)
                - auto => &hr [#] _ _ _ _ hok hact /= c hc.            (* no lane busy *)
                  by have := lanes_done _ _ _ _ _ _ _ _ c hok hact hc. (* lanes_done *)
                - have hws := wots_sigE.                               (* the signature size *)
                  have h8 : 8 * (wots_sig %/ 8) = wots_sig.            (* whole words *)
                  - rewrite hws.                                       (* n is a multiple of 8 *)
                    case: hn => [|[|]] -> /#.

                  while ((forall c, 0 <= c < spx_len => slot work c = cval _ch _st (to_list _ps) (adrs_of _a) c (to_uint _en.[c]))
                      /\ inc = wots_sig %/ 8 /\ 0 <= i <= inc /\ forall k, 0 <= k < 8 * i => chains.[k] = work.[k]). (* first i words copied back *)

                  (* while: code in the copy loop *)
                  - auto => &hr [#] hsl -> hi0 hi1 hcopy hi /=. (* one word *)
                    split.                                      (* the slots *)
                    - by exact hsl.
                    - split.                                    (* bounds *)
                      - by smt().
                      - move=> k hk.                            (* a byte below the next word *)
                        rewrite Array_wots_sig.initiE 1:/# /= WArray_wots_sig.get8_set64E 1,2:/#. (* read the word write *)
                        case: (8 * i{hr} <= k < 8 * (i{hr} + 1)) => hk8 /=. (* in the new word or not *)
                        - rewrite WArray_wots_lanes_bytes.get64E W8u8.pack8bE 1:/# W8u8.Pack.initiE 1:/# /=. (* a byte of the read word *)
                          by rewrite /init8 WArray_wots_lanes_bytes.initiE /#. (* the work byte *)
                        - by rewrite /init8 /get8 WArray_wots_sig.initiE 1:/# /= hcopy 1:/#. (* an older byte *)

                  (* while: code before the copy loop *)
                  - auto => &hr [#] hsl -> -> /=.                    (* loop entry and exit *)
                    split.                                           (* entry: nothing copied *)
                    - by smt().
                    - move=> chains0 i0 hi [#] _ hi0 hi1 hcopy c hc. (* exit state, chain c *)
                      rewrite -hsl // /slot.                         (* its work slot *)
                      apply eq_in_mkseq => t ht /=.                  (* bytewise *)
                      apply hcopy.                                   (* copied *)
                      have : (c + 1) * spx_n <= spx_len * spx_n.     (* slot c inside the signature *)
                      - apply StdOrder.IntOrder.ler_wpmul2r => /#.
                      smt().                                         (* in range *)
qed.

(* The same for the wrapper __wots_chains_refill_x4.

   Implementation: M.__wots_chains_refill_x4 (Jasmin).
   Specification:  chain (FIPS205_WOTS), through cval. *)
lemma wots_chains_refill_x4_wrap_correct (_ch : W8.t Array_wots_sig.t) (_st _en : W32.t Array_spx_len.t)
                                         (_ps : W8.t Array_spx_n.t) (_a : W32.t Array8.t) :
  hoare [ M.__wots_chains_refill_x4 :
       chains = _ch /\ start = _st /\ stop = _en /\ pkseed = _ps /\ adrs = _a
    /\ (forall c, 0 <= c < spx_len => to_uint _st.[c] <= to_uint _en.[c])
    ==>
       forall c t, 0 <= c < spx_len => 0 <= t < spx_n =>
         res.[c * spx_n + t] = nth W8.zero (cval _ch _st (to_list _ps) (adrs_of _a) c (to_uint _en.[c])) t ].
proof.
  proc.                                                    (* replace the procedure by its body *)
  wp.                                                      (* the copy of the result *)
  call (wots_chains_refill_x4_correct _ch _st _en _ps _a). (* the one call *)
  auto => /> _ r hr c t hc0 hc1 ht0 ht1.                   (* chain c, byte t *)
  by rewrite -(hr c _) // nth_mkseq.                       (* byte t of the chain *)
qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 7: wots_sign(M, SK.seed, PK.seed, ADRS): the len chain values,
   chain i advanced by the i-th digit of wots_digits M. *)

(* (SHAKE) Correctness: if __wots_sign terminates, its result is the one of
   the specification (partial correctness).

   Implementation: M.__wots_sign (Jasmin).
   Specification:  wots_sign (FIPS205_WOTS). *)
lemma wots_sign_correct (_m _sk_seed _pk_seed : bytes) (_a : adrs) :
  hoare [ M.__wots_sign :
       to_list m = _m
    /\ to_list skseed = _sk_seed
    /\ to_list pkseed = _pk_seed
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = wots_sign R.p _m _sk_seed _pk_seed _a ].
proof.
  proc.               (* the wrapper *)
  inline M.wots_sign. (* and the signing body *)
  wp.                 (* the copy of the signature *)
  ecall (wots_chains_refill_x4_wrap_correct sig_wots0 start lengths pkseed0 adrs0). (* the chains from 0 to the digits *)

  while (0 <= j <= spx_len /\ pos = W32.zero /\ forall k, 0 <= k < j => start.[k] = W32.zero). (* every chain starts at 0 *)

  (* while: code in the chain loop *)
  - auto => &hr [#] hj0 hj1 -> hst hj /=.  (* one start set to 0 *)
    split.                                 (* j stays in range *)
    - by smt().
    - move=> k hk.                         (* start k *)
      rewrite Array_spx_len.get_setE 1:/#. (* is the new or an old entry *)
      smt().                               (* both 0 *)

  (* while: code before the chain loop *)
  - wp.                                                              (* the loop counter *)
    ecall (wots_sk_x4_wrap_correct skseed0 pkseed0 skadrs).          (* the secret chain starts (PRF) *)
    ecall (Adrs.adrs_set_key_pair_addr_correct (adrs_of skadrs) (to_uint kpa)). (* skADRS keypair address *)
    ecall (Adrs.adrs_get_key_pair_addr_correct (adrs_of adrs0)).     (* the keypair address of ADRS *)
    ecall (Adrs.adrs_set_type_and_clear_correct (adrs_of skadrs) 5). (* skADRS type WOTS_PRF *)
    ecall (adrs_clone_eq adrs0).                                     (* skADRS a copy of ADRS *)
    ecall (Encoding.wots_digits_correct (to_list m0)).               (* the base-w digits of the message *)
    wp.                                                              (* the argument copies *)
    skip.                                                            (* to the logic *)
    move=> &hr [#] hm hsk hps ha /=.                                 (* the arguments *)
    move=> lens hlens _ -> ak5 hak5 kpa1 hkpa1 ak hak sk hsk'.       (* the call results *)
    split.                                                           (* the loop invariant holds at entry *)
    - by smt().
    - move=> j0 st0 hj [#] hj0 hj1 hst.                              (* the state after the loop *)
      have hst0 : forall c, 0 <= c < spx_len => st0.[c] = W32.zero.  (* all starts are 0 *)
      - by smt().
      split.                                                         (* so start <= stop *)
      - move=> c hc.
        rewrite hst0 //.
        by smt(W32.to_uint_cmp).
      - move=> _ r hr.                                               (* the chain ends r *)
        rewrite /wots_sign /= -hm -hsk -hps -ha /= p_len.            (* the spec signature, len *)
        have hsz : size (adrs_of adrs{hr}) = 32.                     (* ADRS has 32 bytes *)
        - by rewrite size_adrs_of.
        apply to_list_blocks.                                        (* the chain ends, block by block *)
        - move=> c hc /=.                                            (* chain c *)
          apply size_chain.                                          (* has n bytes *)
          - exact size_PRF.
          - rewrite -(digitsE lens _ c hlens hc).
            by smt(W32.to_uint_cmp).
          - exact size_setChainAddress.
        - move=> c t hc ht /=.                                       (* byte t of chain end c *)
          rewrite hr // /cval hst0 // W32.to_uint0 /= (digitsE lens _ c hlens hc). (* the chain from 0, digit c steps (lines 14-15) *)
          rewrite (chain_in_PRF sk _ _ ak (adrs_of adrs{hr}) 5 (to_uint kpa1) c _ hsz hc hsk'). (* from the secret value (lines 12-13) *)
          - by rewrite hak hak5.                                     (* the secret-key ADRS is keyed *)
          - by rewrite hak hak5 hkpa1.                               (* and is skADRS (lines 8-10) *)
qed.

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
   from a signature, each chain completed to w - 1 steps, then T_len. *)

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
  - wp.

    while (true) (wots_sig - j). (* the signature copy loop: j counts up to len * n *)

    (* while: code in the signature copy loop *)
    - move=> z. auto.
      move=> &hr [_ <-]. exact lt_incr. (* j grows by one, so the variant shrinks *)

    (* while: code before the signature copy loop *)
    - wp. call Encoding.wots_digits_terminates. (* ENCODING: the chain lengths always terminate *)
      auto. move=> _ _ j0. split.
      - exact lt_stop.                          (* the signature copy loop stops once its variant is <= 0 *)
      - move=> _ j1.
        exact lt_stop.                          (* the stop loop stops once its variant is <= 0 *)
qed.

(* (SHAKE) Termination: __wots_pkfromsig always terminates. *)
lemma wots_pkFromSig_terminates : islossless M.__wots_pkfromsig.
proof.
  proc.                                     (* replace M.__wots_pkfromsig by its body *)
  wp. call wots_pkFromSig_inner_terminates. (* WOTS: wots_pkfromsig always terminates *)
  by auto.                                  (* only simple assignments remain *)
qed.

(* (SHAKE) Correctness: if __wots_pkfromsig terminates, its result is the one
   of the specification (partial correctness).

   Implementation: M.__wots_pkfromsig (Jasmin).
   Specification:  wots_pkFromSig (FIPS205_WOTS). *)
lemma wots_pkFromSig_correct (_sig _m _pk_seed : bytes) (_a : adrs) :
  hoare [ M.__wots_pkfromsig :
       to_list sig_wots = _sig
    /\ to_list m = _m
    /\ to_list pkseed = _pk_seed
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = wots_pkFromSig R.p _sig _m _pk_seed _a ].
proof.
  proc.                                                                (* the wrapper *)
  inline M.wots_pkfromsig.                                             (* and the body *)
  wp.                                                                  (* the copy of the result *)
  ecall (Hash.T_len_correct (to_list pkseed0) (adrs_of wotspkADRS) (to_list sigvals)). (* line 15: T_len of the chain ends (HashT) *)
  wp.                                                                  (* the msf *)
  ecall (Adrs.adrs_set_key_pair_addr_correct (adrs_of wotspkADRS) (to_uint kpa)). (* line 14: the key pair address (AdrsT) *)
  ecall (Adrs.adrs_get_key_pair_addr_correct (adrs_of adrs0)).         (* line 14: of ADRS (AdrsT) *)
  ecall (Adrs.adrs_set_type_and_clear_correct (adrs_of wotspkADRS) 1). (* line 13: type WOTS_PK (AdrsT) *)
  ecall (adrs_clone_eq adrs0).                                         (* line 12: a copy of ADRS (AdrsT) *)
  wp.                                                                  (* the msf *)
  ecall (wots_chains_refill_x4_wrap_correct sigvals lengths stop pkseed0 adrs0). (* lines 8-11: the chains from the digits to w - 1 *)

  while (0 <= j <= spx_len /\ pos = W32.of_int 15 /\ forall k, 0 <= k < j => stop.[k] = W32.of_int 15). (* every chain stops at 15 *)

  (* while: code in the chain loop *)
  - auto => &hr [#] hj0 hj1 -> hst hj /=.  (* one stop set to 15 *)
    split.                                 (* j stays in range *)
    - by smt().
    - move=> k hk.                         (* stop k *)
      rewrite Array_spx_len.get_setE 1:/#. (* is the new or an old entry *)
      smt().                               (* both 15 *)

  (* while: code before the chain loop *)
  - wp. (* the value 15 *)

    while (0 <= j <= wots_sig /\ forall k, 0 <= k < j => sigvals.[k] = sig_wots0.[k]). (* the copy of the signature *)

    (* while: code in the copy loop *)
    - auto => &hr [#] hj0 hj1 hsv hj /=.      (* one byte copied *)
      split.                                  (* j stays in range *)
      - by smt().
      - move=> k hk.                          (* byte k *)
        rewrite Array_wots_sig.get_setE 1:/#. (* is the new or an old one *)
        smt().                                (* both copies *)

    (* while: code before the copy loop *)
    - wp.                                                       (* the loop counter *)
      ecall (Encoding.wots_digits_correct (to_list m0)).        (* lines 1-7: the base-w digits of the message (EncodingT) *)
      wp.                                                       (* the argument copies *)
      skip.                                                     (* to the logic *)
      move=> &hr [#] hsig hm hps ha /=.                         (* the arguments *)
      move=> lens hlens.                                        (* the digits *)
      split.                                                    (* the copy invariant holds at entry *)
      - by smt().
      - move=> j0 sv hj [#] hj0 hj1 hsv.                        (* the state after the copy *)
        have -> : sv = sig_wots{hr}.                            (* the copy is the signature *)
        - apply Array_wots_sig.ext_eq => /#.
        split.                                                  (* the stop invariant holds at entry *)
        - by smt().
        - move=> j1 st hj' [#] hj1' hj2' hst.                   (* the state after the stops *)
          have hst0 : forall c, 0 <= c < spx_len => st.[c] = W32.of_int 15. (* all stops are 15 *)
          - by smt().
          have hdr := wots_digits_range m{hr}.                  (* every digit is below w *)
          split.                                                (* so start <= stop *)
          - move=> c hc.
            rewrite hst0 // (digitsE lens _ c hlens hc) W32.of_uintK modz_small // /#.
          - move=> _ r hr _ -> ak1 hak1 kpa hkpa ak hak pk hpk. (* the call results *)
            rewrite hpk /wots_pkFromSig /= -hsig -hm -hps -ha /= p_n p_w1 p_len. (* T_len against the spec's T_l, n, w - 1, len *)
            congr.                                              (* T_l of the same arguments *)
            - by rewrite hak hak1 hkpa.                         (* the public-key ADRS (lines 12-14) *)
            - apply to_list_blocks.                             (* the chain ends, block by block *)
              - move=> c hc /=.                                 (* chain c *)
                apply size_chain.                               (* has n bytes *)
                - by rewrite -chain_in_slice // size_chain_in.
                - by smt().
                - by apply/size_setChainAddress/size_adrs_of.
              - move=> c t hc ht /=.                            (* byte t of chain end c *)
                by rewrite hr // /cval hst0 // W32.of_uintK modz_small 1:// (digitsE lens _ c hlens hc) chain_in_slice. (* the chain from the digit to 15 on signature block c (lines 8-11) *)
qed.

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
  - wp.

    while (true) (to_uint (W64.of_int ((35 + 7) %/ 8 * 8 %/ 8)) - to_uint batch). (* the batch loop: 8 chains at a time *)

    (* while: code in the batch loop *)
    - move=> z.
      wp. call Hash.f_x8_terminates.                    (* HASH: F_x8 (the PRF of 8 chains) always terminates *)
      wp. call Adrs.adrsc_x8_set_chain_addr_terminates. (* ADRS: adrsc_x8_set_chain_addr always terminates *)
      auto. move=> &hr [h <-]. exact (ult_incr _ _ h).  (* batch grows by one, so the variant shrinks *)

    (* while: code before the batch loop *)
    - wp. call Adrs.adrsc_x8_terminates.          (* ADRS: adrsc_x8 always terminates *)
      call Hash.sha256_x8_state_cache_terminates. (* SHA-256: the 8-way state cache always terminates *)

      while (true) (8 - j). (* the seed loop: j counts up to 8 *)

      (* while: code in the seed loop *)
      - move=> z.
        wp. call Misc.copy_nbytes_terminates.   (* MISC: copy_nbytes always terminates *)
        auto. move=> &hr [_ <-]. exact lt_incr. (* j grows by one, so the variant shrinks *)

      (* while: code before the seed loop *)
      - auto. move=> _ _ j0. split.
        - exact lt_stop.        (* the seed loop stops once its variant is <= 0 *)
        - move=> _ b0. split.
          - by apply ult_stopc. (* the batch loop stops once its variant is <= 0 *)
          - move=> _ i0.
            exact lt_stop.      (* the copy loop stops once its variant is <= 0 *)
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
  - wp.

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
      - wp. call Adrs.adrsc_x8_set_chain_addr_terminates. (* ADRS: adrsc_x8_set_chain_addr always terminates *)
        auto. move=> &hr [h <-] p0. split.
        - by apply ult_stopc32.                           (* the step loop stops once its variant is <= 0 *)
        - move=> _. exact (ult_incr _ _ h).               (* batch grows by one, so the batch variant shrinks *)

    (* while: code before the batch loop *)
    - wp. call Adrs.adrsc_x8_terminates.          (* ADRS: adrsc_x8 always terminates *)
      call Hash.sha256_x8_state_cache_terminates. (* SHA-256: the 8-way state cache always terminates *)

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
        - auto. move=> _ _ /= i0. split.
          - exact lt_stop.          (* the copy-in loop stops once its variant is <= 0 *)
          - move=> _ i1. split.
            - exact lt_stop.        (* the zero-fill loop stops once its variant is <= 0 *)
            - move=> _ b0. split.
              - by apply ult_stopc. (* the batch loop stops once its variant is <= 0 *)
              - move=> _ i2.
                exact lt_stop.      (* the copy-out loop stops once its variant is <= 0 *)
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
  - wp.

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
        - wp.

          while (true) (inc - w). (* the store loop: w counts up to inc *)

          (* while: code in the store loop *)
          - move=> z1. auto.
            move=> &hr [_ <-]. exact lt_incr. (* w grows by one, so the variant shrinks *)

          (* while: code before the store loop *)
          - auto. move=> &hr [#] hj0 hj4 -> hq hqu hst hen -> hk hact hm hj <- /=.
            rewrite /SLH64.protect_32 neq01 and01 /=.            (* the flags as conditions *)
            rewrite /SLH64.protect_32 !W2u32.to_uint_zeroextu64. (* the queue lookups as indices *)
            move=> w0. split.
            - exact lt_stop.                                     (* the store loop stops once its variant is <= 0 *)
            - move=> _ w1. split.
              - exact lt_stop.                                   (* the load loop stops once its variant is <= 0 *)
              - move=> _.
                have hend := queue_end queue{hr} st{hr} en{hr} q{hr} nq_s{hr} hq hqu hst hen. (* past the queue end, the next chain is empty *)
                move: hend.                                      (* generalize ... *)
                move: (st{hr}.[to_uint queue{hr}.[to_uint q{hr}]]) (en{hr}.[to_uint queue{hr}.[to_uint q{hr}]]). (* ... the start and the stop of the next chain *)
                move=> sn es hend.                               (* the next chain in the queue: start sn, stop es *)
                have := round_step8 lpos{hr} lstop{hr} lp0 ls0 q{hr} nq_s{hr} act{hr} sn es j{hr}
                          (measure ("_.[_]" lp0) ("_.[_]" ls0) q0 nq_s{hr} 8) _ hq hend hk hact hm.
                - by done.
                move=> /= [#] h1 h2 h3 h4.
                rewrite h1 hqu hst hen h3 h4 /=.                 (* the round invariant holds for j + 1 ... *)
                by smt().                                        (* ... and j grows by one *)

      (* while: code before the round loop *)
      - wp. call Hash.f_x8_io_terminates. (* HASH: F_x8 (one step of 8 chains) always terminates *)

        while (true) (8 - j). (* the tweak loop: j counts up to 8 *)

        (* while: code in the tweak loop *)
        - move=> z0. auto.
          move=> &hr [_ <-]. exact lt_incr. (* j grows by one, so the variant shrinks *)

        (* while: code before the tweak loop *)
        - auto. move=> &hr [#] <- <- <- hq hqu hst hen hact hnz <- j0. split.
          - exact lt_stop.                                          (* the tweak loop stops once its variant is <= 0 *)
          - move=> _.
            have hpos : 0 < bcnt ("_.[_]" lp0) ("_.[_]" ls0) 8.     (* a lane is busy, as act <> 0 *)
            - rewrite -hact.
              have : to_uint act{hr} <> 0.                          (* act is nonzero as an integer *)
              - apply/negP. move=> h0. apply hnz. apply W32.to_uint_eq. by rewrite h0 W32.to_uint0.
              have := W32.to_uint_cmp act{hr}. by smt().
            split.                                                  (* the round loop: entry, then exit *)
            - rewrite !bcnt0 /=. by rewrite hq hqu hst hen.         (* the round invariant holds for j = 0 *)
            - move=> act0 j1 lpos0 lstop0 q1. split.
              - by smt().                                           (* the round loop stops once its variant is <= 0 *)
              - move=> hj1 [#] hj10 hj14 hq1 _ _ _ _ hact0 hm0.     (* the round loop exit *)
                have hj4 : j1 = 8.                                  (* all lanes were visited *)
                - by smt().
                move: hact0 hm0. rewrite hj4. move=> hact0 hm0.     (* at j = 8 *)
                rewrite /SLH64.protect_32 hq1 hqu hst hen hact0 /=. (* protect_32 is the identity *)
                by smt().                                           (* the measure dropped by the busy lanes, at least 1 *)

    (* while: code before the refill loop *)
    - wp.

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
        - wp.

          while (true) (inc - w). (* the store loop: w counts up to inc *)

          (* while: code in the store loop *)
          - move=> z1. auto.
            move=> &hr [_ <-]. exact lt_incr. (* w grows by one, so the variant shrinks *)

          (* while: code before the store loop *)
          - auto. move=> &hr [#] hj0 hj4 -> hq hqu hst hen -> hact hj <- /=.
            rewrite /SLH64.protect_32 neq01 and01 /=.            (* the flags as conditions *)
            rewrite /SLH64.protect_32 !W2u32.to_uint_zeroextu64. (* the queue lookups as indices *)
            move=> w0. split.
            - exact lt_stop.                                     (* the store loop stops once its variant is <= 0 *)
            - move=> _ w1. split.
              - exact lt_stop.                                   (* the load loop stops once its variant is <= 0 *)
              - move=> _.
                have hend := queue_end queue{hr} st{hr} en{hr} q{hr} nq_s{hr} hq hqu hst hen. (* past the queue end, the next chain is empty *)
                move: hend.                                      (* generalize ... *)
                move: (st{hr}.[to_uint queue{hr}.[to_uint q{hr}]]) (en{hr}.[to_uint queue{hr}.[to_uint q{hr}]]). (* ... the start and the stop of the next chain *)
                move=> sn es hend.                               (* the next chain in the queue: start sn, stop es *)
                have := round_step8 lpos{hr} lstop{hr} lpos{hr} lstop{hr} q{hr} nq_s{hr} act{hr} sn es j{hr}
                          (measure ("_.[_]" lpos{hr}) ("_.[_]" lstop{hr}) q{hr} nq_s{hr} 8
                           + bcnt ("_.[_]" lpos{hr}) ("_.[_]" lstop{hr}) j{hr}) _ hq hend _ hact _.
                - by done.
                - by move=> k _.                                 (* no ghost lanes here: compare the lanes with themselves *)
                - done.
                move=> /= [#] h1 _ h3 _.
                rewrite h1 hqu hst hen h3 /=.                    (* the invariant holds for j + 1 ... *)
                by smt().                                        (* ... and j grows by one *)

      (* while: code before the first round loop *)
      - wp. call Adrs.adrsc_x8_terminates.          (* ADRS: adrsc_x8 always terminates *)
        call Hash.sha256_x8_state_cache_terminates. (* SHA-256: the 8-way state cache always terminates *)

        while (true) (8 - j). (* the lane-clear loop: j counts up to 8 *)

        (* while: code in the lane-clear loop *)
        - move=> z. wp.

          while (true) (inc - w). (* the clear loop: w counts up to inc *)

          (* while: code in the clear loop *)
          - move=> z0. auto.
            move=> &hr [_ <-]. exact lt_incr. (* w grows by one, so the variant shrinks *)

          (* while: code before the clear loop *)
          - auto. move=> &hr [_ <-] /= w0. split.
            - exact lt_stop.      (* the clear loop stops once its variant is <= 0 *)
            - move=> _. by smt(). (* j grows by one, so the variant shrinks *)

        (* while: code before the lane-clear loop *)
        - wp.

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
            - wp.

              while (0 <= i <= 35 /\ to_uint nq <= i /\ one = W32.one) (35 - i). (* the queue loop: queue the chains with start < stop *)

              (* while: code in the queue loop *)
              - move=> z. auto.
                move=> &hr [#] hi0 hi1 hnq -> hi <- /=.
                rewrite /SLH64.protect_32 w32_flagc. (* nq grows by at most one ... *)
                - move=> _.
                  by smt(W32.max_uintS).             (* ... without wrap-around, as nq <= i < 35 *)
                - by smt().

              (* while: code before the queue loop *)
              - wp.

                while (true) (inc - i). (* the queue-init loop: i counts up to inc *)

                (* while: code in the queue-init loop *)
                - move=> z. auto.
                  move=> &hr [_ <-]. exact lt_incr. (* i grows by one, so the variant shrinks *)

                (* while: code before the queue-init loop *)
                - auto. move=> _ _ /= i0. split.
                  - exact lt_stop.                               (* the queue-init loop stops once its variant is <= 0 *)
                  - move=> _ i1 nq0 queue0. split.
                    - move=> _. exact lt_stop.                   (* the queue loop stops once its variant is <= 0 *)
                    - move=> hi1 [#] hi10 hi11 hnq i2. split.
                      - exact lt_stop.                           (* the copy-in loop stops once its variant is <= 0 *)
                      - move=> _ i3. split.
                        - exact lt_stop.                         (* the zero-fill loop stops once its variant is <= 0 *)
                        - move=> _ j0 lpos0 lstop0. split.
                          - exact lt_stop.                       (* the lane-clear loop stops once its variant is <= 0 *)
                          - move=> _.
                            have hqu : queue0.[to_uint (zeroextu64 nq0) <- W32.of_int 35].[to_uint nq0]
                                       = W32.of_int 35.          (* the end-of-queue mark at nq <= 35 *)
                            - rewrite W2u32.to_uint_zeroextu64 Array36.set_eqiE //.
                              have := W32.to_uint_cmp nq0. by smt().
                            rewrite hqu /=.                      (* the empty chain at 35 is already simplified *)
                            split.
                            - split.
                              - by have := W32.to_uint_cmp nq0.
                              - by rewrite bcnt0.                (* the first round invariant holds for j = 0 *)
                            - move=> act j lpos lstop q. split.
                              - by smt().                        (* the first round loop stops once its variant is <= 0 *)
                              - move=> hj [#] hj0 hj4 hq hact.   (* the first round loop exit *)
                                have hj' : j = 8.                (* all lanes were filled *)
                                - by smt().
                                split.                           (* the refill loop: entry, then exit *)
                                - rewrite /SLH64.protect_32 hq hact hj'. done. (* the refill invariant holds *)
                                - move=> act0 lpos1 lstop1 q_s. split.
                                  - move=> [hqs hact0] hm. apply W32.to_uint_eq. (* the refill loop stops once its measure is <= 0 *)
                                    rewrite hact0 W32.to_uint0. exact (measure_stop _ _ _ _ _ hqs hm).
                                  - move=> _ _ i. exact lt_stop. (* the copy-out loop stops once its variant is <= 0 *)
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
   T_len of the len chain ends from the PRF-derived secret values. *)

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
   of the specification (partial correctness).

   Implementation: M.__wots_pkgen (Jasmin).
   Specification:  wots_pkGen (FIPS205_WOTS). *)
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
   chain i advanced by the i-th digit of wots_digits M. *)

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
  - wp. call wots_sk_x8_terminates.               (* WOTS: the secret values always terminate *)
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
   of the specification (partial correctness).

   Implementation: M.__wots_sign (Jasmin).
   Specification:  wots_sign (FIPS205_WOTS). *)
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
   from a signature, each chain completed to w - 1 steps, then T_len. *)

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
  - wp.

    while (true) (560 - j). (* the signature copy loop: j counts up to len * n *)

    (* while: code in the signature copy loop *)
    - move=> z. auto.
      move=> &hr [_ <-]. exact lt_incr. (* j grows by one, so the variant shrinks *)

    (* while: code before the signature copy loop *)
    - wp. call Encoding.wots_digits_terminates. (* ENCODING: the chain lengths always terminate *)
      auto. move=> _ _ j0. split.
      - exact lt_stop.                          (* the signature copy loop stops once its variant is <= 0 *)
      - move=> _ j1.
        exact lt_stop.                          (* the stop loop stops once its variant is <= 0 *)
qed.

(* (SHA2-128) Termination: __wots_pkfromsig always terminates. *)
lemma wots_pkFromSig_terminates : islossless M.__wots_pkfromsig.
proof.
  proc.                                     (* replace M.__wots_pkfromsig by its body *)
  wp. call wots_pkFromSig_inner_terminates. (* WOTS: wots_pkfromsig always terminates *)
  by auto.                                  (* only simple assignments remain *)
qed.

(* (SHA2-128) Correctness: if __wots_pkfromsig terminates, its result is the
   one of the specification (partial correctness).

   Implementation: M.__wots_pkfromsig (Jasmin).
   Specification:  wots_pkFromSig (FIPS205_WOTS). *)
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
  - wp.

    while (true) (to_uint (W64.of_int ((spx_len + 7) %/ 8 * 8 %/ 8)) - to_uint batch). (* the batch loop: 8 chains at a time *)

    (* while: code in the batch loop *)
    - move=> z.
      wp. call Hash.f_x8_terminates.                    (* HASH: F_x8 (the PRF of 8 chains) always terminates *)
      wp. call Adrs.adrsc_x8_set_chain_addr_terminates. (* ADRS: adrsc_x8_set_chain_addr always terminates *)
      auto. move=> &hr [h <-]. exact (ult_incr _ _ h).  (* batch grows by one, so the variant shrinks *)

    (* while: code before the batch loop *)
    - wp. call Adrs.adrsc_x8_terminates.          (* ADRS: adrsc_x8 always terminates *)
      call Hash.sha256_x8_state_cache_terminates. (* SHA-256: the 8-way state cache always terminates *)

      while (true) (8 - j). (* the seed loop: j counts up to 8 *)

      (* while: code in the seed loop *)
      - move=> z.
        wp. call Misc.copy_nbytes_terminates.   (* MISC: copy_nbytes always terminates *)
        auto. move=> &hr [_ <-]. exact lt_incr. (* j grows by one, so the variant shrinks *)

      (* while: code before the seed loop *)
      - auto. move=> _ _ j0. split.
        - exact lt_stop.    (* the seed loop stops once its variant is <= 0 *)
        - move=> _ b0. split.
          - exact ult_stop. (* the batch loop stops once its variant is <= 0 *)
          - move=> _ i0.
            exact lt_stop.  (* the copy loop stops once its variant is <= 0 *)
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
  - wp.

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
      - wp. call Adrs.adrsc_x8_set_chain_addr_terminates. (* ADRS: adrsc_x8_set_chain_addr always terminates *)
        auto. move=> &hr [h <-] p0. split.
        - by apply ult_stopc32.                           (* the step loop stops once its variant is <= 0 *)
        - move=> _. exact (ult_incr _ _ h).               (* batch grows by one, so the batch variant shrinks *)

    (* while: code before the batch loop *)
    - wp. call Adrs.adrsc_x8_terminates.          (* ADRS: adrsc_x8 always terminates *)
      call Hash.sha256_x8_state_cache_terminates. (* SHA-256: the 8-way state cache always terminates *)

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
        - auto. move=> _ _ /= i0. split.
          - exact lt_stop.      (* the copy-in loop stops once its variant is <= 0 *)
          - move=> _ i1. split.
            - exact lt_stop.    (* the zero-fill loop stops once its variant is <= 0 *)
            - move=> _ b0. split.
              - exact ult_stop. (* the batch loop stops once its variant is <= 0 *)
              - move=> _ i2.
                exact lt_stop.  (* the copy-out loop stops once its variant is <= 0 *)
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
  - by rewrite /slh_dsa_sha2_256f.               (* sha2256f: compute *)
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
  have -> : q = nq.                  (* q <= nq and not q < nq *)
  - apply W32.to_uint_eq. by smt().
  rewrite hqu W32.to_uint_small.     (* the queue holds spx_len there ... *)
  - have := lt_lanes_modulus. have := lt_spx_len_lanes. have := ge0_spx_len.
    by smt().                        (* ... which fits in 32 bits *)
  - by rewrite hst hen W32.to_uint0. (* and chain spx_len is empty *)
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
  - wp.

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
        - wp.

          while (true) (inc - w). (* the store loop: w counts up to inc *)

          (* while: code in the store loop *)
          - move=> z1. auto.
            move=> &hr [_ <-]. exact lt_incr. (* w grows by one, so the variant shrinks *)

          (* while: code before the store loop *)
          - auto. move=> &hr [#] hj0 hj4 -> hq hqu hst hen -> hk hact hm hj <- /=.
            rewrite /SLH64.protect_32 neq01 and01 /=.            (* the flags as conditions *)
            rewrite /SLH64.protect_32 !W2u32.to_uint_zeroextu64. (* the queue lookups as indices *)
            move=> w0. split.
            - exact lt_stop.                                     (* the store loop stops once its variant is <= 0 *)
            - move=> _ w1. split.
              - exact lt_stop.                                   (* the load loop stops once its variant is <= 0 *)
              - move=> _.
                have hend := queue_end queue{hr} st{hr} en{hr} q{hr} nq_s{hr} hq hqu hst hen. (* past the queue end, the next chain is empty *)
                move: hend.                                      (* generalize ... *)
                move: (st{hr}.[to_uint queue{hr}.[to_uint q{hr}]]) (en{hr}.[to_uint queue{hr}.[to_uint q{hr}]]). (* ... the start and the stop of the next chain *)
                move=> sn es hend.                               (* the next chain in the queue: start sn, stop es *)
                have := round_step8 lpos{hr} lstop{hr} lp0 ls0 q{hr} nq_s{hr} act{hr} sn es j{hr}
                          (measure ("_.[_]" lp0) ("_.[_]" ls0) q0 nq_s{hr} 8) _ hq hend hk hact hm.
                - by done.
                move=> /= [#] h1 h2 h3 h4.
                rewrite h1 hqu hst hen h3 h4 /=.                 (* the round invariant holds for j + 1 ... *)
                by smt().                                        (* ... and j grows by one *)

      (* while: code before the round loop *)
      - wp. call Hash.f_x8_io_terminates. (* HASH: F_x8 (one step of 8 chains) always terminates *)

        while (true) (8 - j). (* the tweak loop: j counts up to 8 *)

        (* while: code in the tweak loop *)
        - move=> z0. auto.
          move=> &hr [_ <-]. exact lt_incr. (* j grows by one, so the variant shrinks *)

        (* while: code before the tweak loop *)
        - auto. move=> &hr [#] <- <- <- hq hqu hst hen hact hnz <- j0. split.
          - exact lt_stop.                                          (* the tweak loop stops once its variant is <= 0 *)
          - move=> _.
            have hpos : 0 < bcnt ("_.[_]" lp0) ("_.[_]" ls0) 8.     (* a lane is busy, as act <> 0 *)
            - rewrite -hact.
              have : to_uint act{hr} <> 0.                          (* act is nonzero as an integer *)
              - apply/negP. move=> h0. apply hnz. apply W32.to_uint_eq. by rewrite h0 W32.to_uint0.
              have := W32.to_uint_cmp act{hr}. by smt().
            split.                                                  (* the round loop: entry, then exit *)
            - rewrite !bcnt0 /=. by rewrite hq hqu hst hen.         (* the round invariant holds for j = 0 *)
            - move=> act0 j1 lpos0 lstop0 q1. split.
              - by smt().                                           (* the round loop stops once its variant is <= 0 *)
              - move=> hj1 [#] hj10 hj14 hq1 _ _ _ _ hact0 hm0.     (* the round loop exit *)
                have hj4 : j1 = 8.                                  (* all lanes were visited *)
                - by smt().
                move: hact0 hm0. rewrite hj4. move=> hact0 hm0.     (* at j = 8 *)
                rewrite /SLH64.protect_32 hq1 hqu hst hen hact0 /=. (* protect_32 is the identity *)
                by smt().                                           (* the measure dropped by the busy lanes, at least 1 *)

    (* while: code before the refill loop *)
    - wp.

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
        - wp.

          while (true) (inc - w). (* the store loop: w counts up to inc *)

          (* while: code in the store loop *)
          - move=> z1. auto.
            move=> &hr [_ <-]. exact lt_incr. (* w grows by one, so the variant shrinks *)

          (* while: code before the store loop *)
          - auto. move=> &hr [#] hj0 hj4 -> hq hqu hst hen -> hact hj <- /=.
            rewrite /SLH64.protect_32 neq01 and01 /=.            (* the flags as conditions *)
            rewrite /SLH64.protect_32 !W2u32.to_uint_zeroextu64. (* the queue lookups as indices *)
            move=> w0. split.
            - exact lt_stop.                                     (* the store loop stops once its variant is <= 0 *)
            - move=> _ w1. split.
              - exact lt_stop.                                   (* the load loop stops once its variant is <= 0 *)
              - move=> _.
                have hend := queue_end queue{hr} st{hr} en{hr} q{hr} nq_s{hr} hq hqu hst hen. (* past the queue end, the next chain is empty *)
                move: hend.                                      (* generalize ... *)
                move: (st{hr}.[to_uint queue{hr}.[to_uint q{hr}]]) (en{hr}.[to_uint queue{hr}.[to_uint q{hr}]]). (* ... the start and the stop of the next chain *)
                move=> sn es hend.                               (* the next chain in the queue: start sn, stop es *)
                have := round_step8 lpos{hr} lstop{hr} lpos{hr} lstop{hr} q{hr} nq_s{hr} act{hr} sn es j{hr}
                          (measure ("_.[_]" lpos{hr}) ("_.[_]" lstop{hr}) q{hr} nq_s{hr} 8
                           + bcnt ("_.[_]" lpos{hr}) ("_.[_]" lstop{hr}) j{hr}) _ hq hend _ hact _.
                - by done.
                - by move=> k _.                                 (* no ghost lanes here: compare the lanes with themselves *)
                - done.
                move=> /= [#] h1 _ h3 _.
                rewrite h1 hqu hst hen h3 /=.                    (* the invariant holds for j + 1 ... *)
                by smt().                                        (* ... and j grows by one *)

      (* while: code before the first round loop *)
      - wp. call Adrs.adrsc_x8_terminates.          (* ADRS: adrsc_x8 always terminates *)
        call Hash.sha256_x8_state_cache_terminates. (* SHA-256: the 8-way state cache always terminates *)

        while (true) (8 - j). (* the lane-clear loop: j counts up to 8 *)

        (* while: code in the lane-clear loop *)
        - move=> z. wp.

          while (true) (inc - w). (* the clear loop: w counts up to inc *)

          (* while: code in the clear loop *)
          - move=> z0. auto.
            move=> &hr [_ <-]. exact lt_incr. (* w grows by one, so the variant shrinks *)

          (* while: code before the clear loop *)
          - auto. move=> &hr [_ <-] /= w0. split.
            - exact lt_stop.      (* the clear loop stops once its variant is <= 0 *)
            - move=> _. by smt(). (* j grows by one, so the variant shrinks *)

        (* while: code before the lane-clear loop *)
        - wp.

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
            - wp.

              while (0 <= i <= spx_len /\ to_uint nq <= i /\ one = W32.one) (spx_len - i). (* the queue loop: queue the chains with start < stop *)

              (* while: code in the queue loop *)
              - move=> z. auto.
                move=> &hr [#] hi0 hi1 hnq -> hi <- /=.
                rewrite /SLH64.protect_32 w32_flagc. (* nq grows by at most one ... *)
                - move=> _. have := lt_lanes_modulus. have := lt_spx_len_lanes.
                  by smt(W32.max_uintS).             (* ... without wrap-around, as nq <= i < spx_len *)
                - by smt().

              (* while: code before the queue loop *)
              - wp.

                while (true) (inc - i). (* the queue-init loop: i counts up to inc *)

                (* while: code in the queue-init loop *)
                - move=> z. auto.
                  move=> &hr [_ <-]. exact lt_incr. (* i grows by one, so the variant shrinks *)

                (* while: code before the queue-init loop *)
                - auto. move=> _ _ /= i0. split.
                  - exact lt_stop.                               (* the queue-init loop stops once its variant is <= 0 *)
                  - move=> _ en0 i1 nq0 queue0 st0. split.
                    - move=> _. exact lt_stop.                   (* the queue loop stops once its variant is <= 0 *)
                    - move=> hi1 [#] hi10 hi11 hnq i2. split.
                      - exact lt_stop.                           (* the copy-in loop stops once its variant is <= 0 *)
                      - move=> _ i3. split.
                        - exact lt_stop.                         (* the zero-fill loop stops once its variant is <= 0 *)
                        - move=> _ j0 lpos0 lstop0. split.
                          - exact lt_stop.                       (* the lane-clear loop stops once its variant is <= 0 *)
                          - move=> _.
                            have hqu : queue0.[to_uint (zeroextu64 nq0) <- W32.of_int spx_len].[to_uint nq0]
                                       = W32.of_int spx_len.     (* the end-of-queue mark at nq <= spx_len *)
                            - rewrite W2u32.to_uint_zeroextu64 Array_wots_lanes.set_eqiE //.
                              have := lt_spx_len_lanes. have := W32.to_uint_cmp nq0. by smt().
                            have hst : forall (a : W32.t Array_wots_lanes.t), a.[spx_len <- W32.zero].[spx_len] = W32.zero. (* entry spx_len of the cleared start and stop *)
                            - move=> a. rewrite Array_wots_lanes.set_eqiE //. (* the empty chain at spx_len *)
                              have := lt_spx_len_lanes. have := ge0_spx_len. by smt().
                            rewrite hqu !hst /=.                 (* the end mark and the empty chain *)
                            split.                               (* the first round loop: entry, then exit *)
                            - split.                             (* entry *)
                              - by have := W32.to_uint_cmp nq0.
                              - by rewrite bcnt0.                (* the first round invariant holds for j = 0 *)
                            - move=> act j lpos lstop q. split.
                              - by smt().                        (* the first round loop stops once its variant is <= 0 *)
                              - move=> hj [#] hj0 hj4 hq hact.   (* the first round loop exit *)
                                have hj' : j = 8.                (* all lanes were filled *)
                                - by smt().
                                split.                           (* the refill loop: entry, then exit *)
                                - rewrite /SLH64.protect_32 hq hact hj'. done. (* the refill invariant holds *)
                                - move=> act0 lpos1 lstop1 q_s. split.
                                  - move=> [hqs hact0] hm. apply W32.to_uint_eq. (* the refill loop stops once its measure is <= 0 *)
                                    rewrite hact0 W32.to_uint0. exact (measure_stop _ _ _ _ _ hqs hm).
                                  - move=> _ _ i. exact lt_stop. (* the copy-out loop stops once its variant is <= 0 *)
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
   T_len of the len chain ends from the PRF-derived secret values. *)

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
   one of the specification (partial correctness).

   Implementation: M.__wots_pkgen (Jasmin).
   Specification:  wots_pkGen (FIPS205_WOTS). *)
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
   chain i advanced by the i-th digit of wots_digits M. *)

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
  - wp. call wots_sk_x8_terminates.               (* WOTS: the secret values always terminate *)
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
   one of the specification (partial correctness).

   Implementation: M.__wots_sign (Jasmin).
   Specification:  wots_sign (FIPS205_WOTS). *)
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
   from a signature, each chain completed to w - 1 steps, then T_len. *)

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
  - wp.

    while (true) (wots_sig - j). (* the signature copy loop: j counts up to len * n *)

    (* while: code in the signature copy loop *)
    - move=> z. auto.
      move=> &hr [_ <-]. exact lt_incr. (* j grows by one, so the variant shrinks *)

    (* while: code before the signature copy loop *)
    - wp. call Encoding.wots_digits_terminates. (* ENCODING: the chain lengths always terminate *)
      auto. move=> _ _ j0. split.
      - exact lt_stop.                          (* the signature copy loop stops once its variant is <= 0 *)
      - move=> _ j1.
        exact lt_stop.                          (* the stop loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: __wots_pkfromsig always terminates. *)
lemma wots_pkFromSig_terminates : islossless M.__wots_pkfromsig.
proof.
  proc.                                     (* replace M.__wots_pkfromsig by its body *)
  wp. call wots_pkFromSig_inner_terminates. (* WOTS: wots_pkfromsig always terminates *)
  by auto.                                  (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Correctness: if __wots_pkfromsig terminates, its result is
   the one of the specification (partial correctness).

   Implementation: M.__wots_pkfromsig (Jasmin).
   Specification:  wots_pkFromSig (FIPS205_WOTS). *)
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
