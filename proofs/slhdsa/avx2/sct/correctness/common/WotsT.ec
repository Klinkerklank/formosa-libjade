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
require import FIPS205_Address_Props FIPS205_Encoding_Props SlhdsaRepr AdrsProps EncodingProps.
require BaseShakeT BaseSha2sT BaseSha2lT AdrsT EncodingT HashT.

(* chain (Algorithm 5) has no procedure of its own: the implementation runs
   all len chains at once, 4 (SHAKE) or 8 (SHA2) lanes wide, in
   wots_chains_x4 / wots_chains_x8 and their refill variants. Its lemma,
   "each lane computes chain", is a supporting lemma of the three below.
   formosa-xmss: GenChainProof.gen_chain_correct (__gen_chain_inplace ~
   Chain.chain) is the one-lane version. *)

(* ==================================================================== *)
(* The termination measure of the refilled chain loops
   (wots_chains_refill_x4 / _x8). The lanes and the queue of chains are
   given as functions from indices to their 32-bit words. *)

(* The steps the first n lanes still have to take: stop - pos, or 0 for
   a lane past its stop. *)
op lrem (lp ls : int -> W32.t) (n : int) : int =
  StdBigop.Bigint.BIA.bigi predT (fun k => max 0 (to_uint (ls k) - to_uint (lp k))) 0 n.

(* The number of the first n lanes with a step to take (pos < stop). *)
op bcnt (lp ls : int -> W32.t) (n : int) : int =
  StdBigop.Bigint.BIA.bigi predT (fun k => b2i (to_uint (lp k) < to_uint (ls k))) 0 n.

(* The steps of the chains in the queue from index q to nq: stop - start
   of each. *)
op qrem (queue st en : int -> W32.t) (q nq : int) : int =
  StdBigop.Bigint.BIA.bigi predT
    (fun k => to_uint (en (to_uint (queue k))) - to_uint (st (to_uint (queue k)))) q nq.

(* Changing one term of a sum changes the sum by the difference. *)
lemma bigi_set (f g : int -> int) (n j : int) :
  0 <= j < n => (forall k, 0 <= k < n => k <> j => g k = f k) =>
  StdBigop.Bigint.BIA.bigi predT g 0 n = StdBigop.Bigint.BIA.bigi predT f 0 n - f j + g j.
proof.
move=> hj hfg.                                               (* j is an index; g and f agree elsewhere *)
rewrite (StdBigop.Bigint.BIA.big_cat_int j 0 n) 1,2:/#.      (* split g's sum at j ... *)
rewrite (StdBigop.Bigint.BIA.big_cat_int j 0 n _ f) 1,2:/#.  (* ... and f's *)
rewrite (StdBigop.Bigint.BIA.big_ltn j n g) 1:/#.            (* take out g j ... *)
rewrite (StdBigop.Bigint.BIA.big_ltn j n f) 1:/#.            (* ... and f j *)
rewrite (StdBigop.Bigint.BIA.eq_big_int 0 j g f) 1:/#.       (* below j they agree *)
rewrite (StdBigop.Bigint.BIA.eq_big_int (j + 1) n g f) 1:/#. (* above j too *)
ring.                                                        (* the rest is arithmetic *)
qed.

(* A lane with a step to take has at least one step left. *)
lemma bcnt_le_lrem (lp ls : int -> W32.t) (n : int) : bcnt lp ls n <= lrem lp ls n.
proof.
rewrite /bcnt /lrem.           (* the two sums *)
apply StdBigop.Bigint.ler_sum. (* compare them term by term *)
move=> k _ /=.                 (* lane k *)
smt().                         (* pos < stop gives stop - pos >= 1 *)
qed.

(* The steps left are never negative ... *)
lemma lrem_ge0 (lp ls : int -> W32.t) (n : int) : 0 <= lrem lp ls n.
proof.
rewrite /lrem.                  (* the sum *)
apply StdBigop.Bigint.sumr_ge0. (* of nonnegative terms *)
move=> k _ /=.                  (* lane k *)
smt().                          (* a max with 0 *)
qed.

(* ... nor are those of the queue, when each queued chain has a step. *)
lemma qrem_ge0 (queue st en : int -> W32.t) (q nq : int) :
  (forall k, q <= k < nq => to_uint (st (to_uint (queue k))) < to_uint (en (to_uint (queue k)))) =>
  0 <= qrem queue st en q nq.
proof.
move=> h.                           (* every queued chain has start < stop *)
rewrite /qrem.                      (* the sum *)
apply StdBigop.Bigint.sumr_ge0_seq. (* of nonnegative terms *)
move=> k hk _ /=.                   (* queue entry k *)
smt(mem_range).                     (* stop - start > 0 *)
qed.

(* The conditional moves of the code: a bitwise and of two 0/1 words is
   the 0/1 word of the conjunction. *)
lemma and01 (a b : bool) :
  (if a then W32.one else W32.zero) `&` (if b then W32.one else W32.zero)
  = if a /\ b then W32.one else W32.zero.
proof.
case: a => ha.            (* a true ... *)
- case: b => hb.          (* ... and b true ... *)
  + by rewrite W32.andwK. (* ... 1 & 1 = 1 *)
  by rewrite W32.andw0.   (* ... b false: 1 & 0 = 0 *)
by rewrite W32.and0w.     (* a false: 0 & _ = 0 *)
qed.

(* A 32-bit counter below 2^32 - 1 increments without overflow ... *)
lemma w32_incS (a : W32.t) : to_uint a < 4294967295 => to_uint (a + W32.one) = to_uint a + 1.
proof.
move=> h.                                      (* a < 2^32 - 1 *)
rewrite W32.to_uintD_small W32.to_uint1 /= /#. (* so a + 1 < 2^32 *)
qed.

(* ... and adding 0 changes nothing. *)
lemma w32_add0 (a : W32.t) : to_uint (a + W32.zero) = to_uint a.
proof.
rewrite W32.to_uintD_small W32.to_uint0 //=; case: (W32.to_uint_cmp a) => _ /= /#. (* a + 0 < 2^32 *)
qed.

(* One lane of the update loop, in parts. Lane j has pos lp j and stop
   ls j; the queue holds chain qu k at index k, with start st and stop en.
   The lane is busy while pos < stop; its step advances pos by one if it
   is busy. At its stop it takes the chain at the head q of the queue, or
   the dummy chain (start and stop 0) once the queue is empty (q = nq). *)
op busy (lp ls : int -> W32.t) (j : int) : bool = to_uint (lp j) < to_uint (ls j).
op adv  (lp ls : int -> W32.t) (j : int) : W32.t = lp j + if lp j \ult ls j then W32.one else W32.zero.
op fin  (lp ls : int -> W32.t) (j : int) : bool  = adv lp ls j = ls j.

(* Lane j of f replaced by v. *)
op setl (f : int -> W32.t) (j : int) (v : W32.t) : int -> W32.t = fun k => if k = j then v else f k.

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

(* The termination measure: the steps left in the first n lanes and in
   the queue from its head q. *)
op steps (lp ls qu st en : int -> W32.t) (q nq : W32.t) (n : int) : int =
  lrem lp ls n + qrem qu st en (to_uint q) (to_uint nq).

(* The queue from q0 to nq: nq is small, the dummy chain at nq starts and
   stops at 0, and every queued chain has a step. *)
op qok (qu st en : int -> W32.t) (q0 nq : W32.t) : bool =
     to_uint nq < 4294967295
  /\ st (to_uint (qu (to_uint nq))) = W32.zero
  /\ en (to_uint (qu (to_uint nq))) = W32.zero
  /\ forall k, to_uint q0 <= k < to_uint nq => to_uint (st (to_uint (qu k))) < to_uint (en (to_uint (qu k))).

(* The busy count of lanes 0 .. j, one lane at a time ... *)
lemma bcntS (lp ls : int -> W32.t) (j : int) :
  0 <= j => bcnt lp ls (j + 1) = bcnt lp ls j + b2i (busy lp ls j).
proof.
move=> hj.                                         (* j is a lane *)
by rewrite /bcnt StdBigop.Bigint.BIA.big_int_recr. (* lane j last *)
qed.

(* ... does not see lane j itself ... *)
lemma bcnt_setl (lp ls : int -> W32.t) (j : int) (v w : W32.t) :
  bcnt (setl lp j v) (setl ls j w) j = bcnt lp ls j.
proof.
rewrite /bcnt /setl.                             (* the two sums *)
apply StdBigop.Bigint.BIA.eq_big_int => k hk /=. (* lane k < j ... *)
by rewrite (_ : k <> j) 1:/#.                    (* ... is unchanged *)
qed.

(* ... so after the step of lane j it counts lane j as it is now. *)
lemma bcnt_step (lp ls qu st en : int -> W32.t) (q : W32.t) (j : int) :
  0 <= j =>
  bcnt (npos lp ls qu st q j) (nstop lp ls qu en q j) (j + 1)
  = bcnt lp ls j + b2i (busy (npos lp ls qu st q j) (nstop lp ls qu en q j) j).
proof.
move=> hj.                                  (* j is a lane *)
by rewrite bcntS // /npos /nstop bcnt_setl. (* lane j last, the others unchanged *)
qed.

(* Adding a 0/1 flag to a word below 2^32 - 1 adds it to the integer. *)
lemma w32_flag (a : W32.t) (b : bool) :
  to_uint a < 4294967295 => to_uint (a + if b then W32.one else W32.zero) = to_uint a + b2i b.
proof.
move=> ha.             (* a < 2^32 - 1 *)
case: b => _ /=.       (* flag set or not *)
- by rewrite w32_incS. (* set: a + 1, no overflow *)
by rewrite /b2i.       (* not set: a *)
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
smt().                                    (* q *)
qed.

(* At most n of the first n lanes are busy. *)
lemma bcnt_le (lp ls : int -> W32.t) (n : int) : 0 <= n => bcnt lp ls n <= n.
proof.
move=> hn.                                                                    (* n lanes *)
have := StdBigop.Bigint.bigi_constz 1 0 n hn.                                 (* n is the sum of n ones *)
move=> /= hc.                                                                 (* as a fact *)
rewrite {2}(_ : n = StdBigop.Bigint.BIA.bigi predT (fun _ => 1) 0 n) 1:hc //. (* compare the two sums *)
apply StdBigop.Bigint.ler_sum.                                                (* term by term *)
move=> k _ /=.                                                                (* lane k *)
smt().                                                                        (* a 0/1 term is at most 1 *)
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

(* The step of lane j takes one step off the measure exactly when lane j
   is busy: its step, or the steps of the chain it takes from the queue,
   which move from the queue to the lane. *)
lemma steps_lane (lp ls qu st en : int -> W32.t) (q0 q nq : W32.t) (n j : int) :
  0 <= j < n => qok qu st en q0 nq => to_uint q0 <= to_uint q <= to_uint nq =>
  steps (npos lp ls qu st q j) (nstop lp ls qu en q j) qu st en (nhead lp ls q nq j) nq n
  = steps lp ls qu st en q nq n - b2i (busy lp ls j).
proof.
rewrite /qok.                                                                                                                                                              (* the queue facts *)
move=> hj [#] hnqb hst hen hpos [hq0 hq1].                                                                                                                                 (* the state before the lane *)
rewrite /steps /lrem.                                                                                                                                                      (* the sums *)
rewrite (bigi_set (fun k => max 0 (to_uint (ls k) - to_uint (lp k))) (fun k => max 0 (to_uint (nstop lp ls qu en q j k) - to_uint (npos lp ls qu st q j k))) n j) 1:/# /=. (* one lane term changes *)
- by move=> k _ hk; rewrite /npos /nstop /setl hk.                                                                                                                         (* the other lanes are unchanged *)
rewrite /npos /nstop /nposj /nstopj /setl /= /nhead /busy.                                                                                                                               (* lane j's new term *)
case: (W32.to_uint_cmp (lp j)) => /= hcj0 hcj.                                                                                                                             (* pos is a 32-bit value *)
case: (W32.to_uint_cmp (ls j)) => /= hce0 hce.                                                                                                                             (* and so is stop *)
have hadv : to_uint (adv lp ls j) = to_uint (lp j) + b2i (to_uint (lp j) < to_uint (ls j)).                                                                                (* the step: pos + 1 if busy *)
- rewrite /adv W32.ultE.                                                                                                                                                   (* as integers *)
  case: (to_uint (lp j) < to_uint (ls j)) => h /=.                                                                                                                         (* busy or not *)
  + by rewrite w32_incS /#.                                                                                                                                                (* busy: pos < stop, so pos + 1 does not overflow *)
  by rewrite /b2i.                                                                                                                                                         (* not busy: pos *)
case: (fin lp ls j) => hfin /=.                                                                                                                                            (* at its stop or not *)
- have hfe : to_uint (lp j) + b2i (to_uint (lp j) < to_uint (ls j)) = to_uint (ls j) by rewrite -hadv hfin.                                                                (* at its stop: its steps are used up *)
  case: (q \ult nq) => hav /=.                                                                                                                                             (* a chain left in the queue or not *)
  + have hav' : to_uint q < to_uint nq by rewrite -W32.ultE.                                                                                                               (* a chain left: q < nq *)
    have hpq := hpos (to_uint q) _; 1: smt().                                                                                                                              (* it has steps to take *)
    rewrite w32_incS 1:/# /qrem (StdBigop.Bigint.BIA.big_ltn (to_uint q)) 1:/# /=.                                                                                         (* its steps leave the queue for the lane *)
    smt().                                                                                                                                                                 (* the total drops by the step taken *)
  have hqq : to_uint q = to_uint nq by move: hav; rewrite W32.ultE /#.                                                                                                     (* the queue is empty: q = nq *)
  rewrite hqq hst hen W32.to_uint0 /=.                                                                                                                                     (* the lane takes the dummy chain: 0 and 0 *)
  smt().                                                                                                                                                                   (* the total drops by the step taken *)
move: hadv; rewrite /adv => hadv.                                                                                                                                          (* not at its stop: the lane keeps its chain *)
smt().                                                                                                                                                                     (* the total drops by the step taken *)
qed.

(* Writing lane j of a 4-lane array, as a function of the lane index. *)
lemma get_set4 (a : W32.t Array4.t) (j : int) (v : W32.t) :
  0 <= j < 4 => "_.[_]" (a.[j <- v]) = (fun k => if k = j then v else a.[k]).
proof.
move=> hj.                       (* j is a lane *)
apply fun_ext => k.              (* lane by lane *)
by rewrite Array4.get_set_if /#. (* only lane j changes *)
qed.

(* A 0/1 flag is nonzero exactly when its condition holds. *)
lemma neq01 (c : bool) : ((if c then W32.one else W32.zero) <> W32.zero) = c.
proof.
case: c => _ /=.                                   (* flag set or not *)
- rewrite eqT.                                     (* set: 1 <> 0 *)
  apply/negP => h.                                 (* else 1 = 0 *)
  by have := W32.to_uint1; rewrite h W32.to_uint0. (* but to_uint 1 = 1 *)
by [].                                             (* not set: 0 = 0 *)
qed.

(* Writing lane j of an 8-lane array, as a function of the lane index. *)
lemma get_set8 (a : W32.t Array8.t) (j : int) (v : W32.t) :
  0 <= j < 8 => "_.[_]" (a.[j <- v]) = (fun k => if k = j then v else a.[k]).
proof.
move=> hj.                       (* j is a lane *)
apply fun_ext => k.              (* lane by lane *)
by rewrite Array8.get_set_if /#. (* only lane j changes *)
qed.

(* ------------------------------------------------------------------ *)
(* The WOTS+ chain of the specification, one step at a time (formosa-xmss:
   the chain invariant of GenChainProof.gen_chain_correct). Each step sets
   the hash address of the chain ADRS afresh, so step s uses hash address
   s, whatever the earlier steps did. *)

(* Setting the hash address keeps an ADRS at 32 bytes. *)
lemma size_setHashAddress (a : adrs) (j : int) : size a = 32 => size (setHashAddress a j) = 32.
proof.
move=> ha.                                     (* ADRS has 32 bytes *)
rewrite /setHashAddress size_cat size_toByte4. (* 28 bytes kept, then 4 *)
by rewrite size_slice /#.                      (* 28 + 4 *)
qed.

(* Setting the chain address keeps an ADRS at 32 bytes. *)
lemma size_setChainAddress (a : adrs) (j : int) : size a = 32 => size (setChainAddress a j) = 32.
proof.
move=> ha.                                                      (* ADRS has 32 bytes *)
rewrite /setChainAddress !size_cat size_toByte4 !size_slice /#. (* 24 + 4 + 4 *)
qed.

(* The first s steps of the chain give the chain value and, after at least
   one step, ADRS with hash address s - 1. *)
lemma chain_fold (p : params) (x ps : bytes) (a : adrs) (s : int) :
  size a = 32 => 0 <= s =>
  foldl (fun (st : bytes * adrs) (j : int) =>
           let a' = setHashAddress st.`2 j in (F p ps a' st.`1, a'))
        (x, a) (range 0 s)
  = (chain p x 0 s ps a, if s = 0 then a else setHashAddress a (s - 1)).
proof.
move=> ha; elim: s => [|s hs ih].              (* induction on s *)
- by rewrite range_geq //= /chain range_geq.   (* no step: x and a *)
rewrite rangeSr 1:// foldl_rcons ih /=.        (* s + 1 steps: s steps, then step s *)
rewrite /chain /= rangeSr 1:// foldl_rcons /=. (* the same for the chain value *)
move: ih => /= ih.                             (* the induction hypothesis, its let unfolded *)
rewrite ih /=.                                 (* the first s steps *)
case: (s = 0) => [-> /=|hs0]; 1: smt().        (* s = 0: hash address 0 of a *)
rewrite setHashAddress_twice 1:// /#.          (* else: the last hash address wins (AdrsProps) *)
qed.

(* Step s of the chain: F with hash address s on the chain value after s
   steps. *)
lemma chain_step (p : params) (x ps : bytes) (a : adrs) (s : int) :
  size a = 32 => 0 <= s =>
  chain p x 0 (s + 1) ps a = F p ps (setHashAddress a s) (chain p x 0 s ps a).
proof.
move=> ha hs.                                     (* ADRS has 32 bytes, s >= 0 *)
rewrite {1}/chain /= rangeSr 1:// foldl_rcons /=. (* s steps, then step s *)
have := chain_fold p x ps a s ha hs.              (* the first s steps *)
move=> /= ->.                                     (* give the chain value and ADRS *)
case: (s = 0) => [-> /=|hs0]; 1: by [].           (* s = 0: hash address 0 of a *)
by rewrite setHashAddress_twice.                  (* else: the last hash address wins (AdrsProps) *)
qed.

(* No step of the chain: its start value. *)
lemma chain0 (p : params) (x ps : bytes) (a : adrs) : chain p x 0 0 ps a = x.
proof.
by rewrite /chain range_geq. (* the range is empty *)
qed.

(* The same three facts for a chain started at index i (Algorithm 8 starts
   chain i at its digit): the first s steps from index i ... *)
lemma chain_fold_from (p : params) (x ps : bytes) (a : adrs) (i s : int) :
  size a = 32 => 0 <= s =>
  foldl (fun (st : bytes * adrs) (j : int) =>
           let a' = setHashAddress st.`2 j in (F p ps a' st.`1, a'))
        (x, a) (range i (i + s))
  = (chain p x i s ps a, if s = 0 then a else setHashAddress a (i + s - 1)).
proof.
move=> ha; elim: s => [|s hs ih].                                                   (* induction on s *)
- by rewrite range_geq //= /chain range_geq.                                        (* no step: x and a *)
rewrite (_ : i + (s + 1) = (i + s) + 1) 1:/# rangeSr 1:/# foldl_rcons ih /=.        (* s + 1 steps: s steps, then step i + s *)
rewrite /chain /= (_ : i + (s + 1) = (i + s) + 1) 1:/# rangeSr 1:/# foldl_rcons /=. (* the same for the chain value *)
move: ih => /= ih.                                                                  (* the induction hypothesis, its let unfolded *)
rewrite ih /=.                                                                      (* the first s steps *)
case: (s = 0) => [-> /=|hs0]; 1: smt().                                             (* s = 0: hash address i of a *)
rewrite setHashAddress_twice 1:// /#.                                               (* else: the last hash address wins (AdrsProps) *)
qed.

(* ... step i + s: F with hash address i + s on the value after s steps ... *)
lemma chain_step_from (p : params) (x ps : bytes) (a : adrs) (i s : int) :
  size a = 32 => 0 <= s =>
  chain p x i (s + 1) ps a = F p ps (setHashAddress a (i + s)) (chain p x i s ps a).
proof.
move=> ha hs.                                                                          (* ADRS has 32 bytes, s >= 0 *)
rewrite {1}/chain /= (_ : i + (s + 1) = (i + s) + 1) 1:/# rangeSr 1:/# foldl_rcons /=. (* s steps, then step i + s *)
have := chain_fold_from p x ps a i s ha hs.                                            (* the first s steps *)
move=> /= ->.                                                                          (* give the chain value and ADRS *)
case: (s = 0) => [-> /=|hs0]; 1: by [].                                                (* s = 0: hash address i of a *)
by rewrite setHashAddress_twice.                                                       (* else: the last hash address wins (AdrsProps) *)
qed.

(* ... and no step: the start value. *)
lemma chain0_from (p : params) (x ps : bytes) (a : adrs) (i : int) : chain p x i 0 ps a = x.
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
move=> ha.                                                                       (* ADRS has 32 bytes *)
pose T := setTypeAndClear a y.                                                   (* the cleared ADRS *)
pose K := setKeyPairAddress T k.                                                 (* with the key pair address *)
pose X := setChainAddress K c.                                                   (* and the chain address *)
have hT : size T = 32 by rewrite /T /setTypeAndClear !size_cat size_slice /#.    (* 32 bytes *)
have hK : size K = 32 by rewrite /K /setKeyPairAddress !size_cat !size_slice /#. (* 32 bytes *)
have dT : drop 28 T = toByte 0 4.                                                (* the hash word of T is zero *)
+ rewrite /T /setTypeAndClear drop_cat !size_cat size_slice 1:/# /=.             (* the last 4 of the 12 zero bytes *)
  by rewrite !toByte0 // EclibExtra.drop_nseq.                                   (* are 4 zero bytes *)
have dK : drop 28 K = drop 28 T.                                                 (* setKeyPairAddress keeps the hash word *)
+ rewrite /K /setKeyPairAddress drop_cat !size_cat size_slice 1:/# /=.           (* the last 4 bytes come from T *)
  by rewrite slice_drop // drop_drop.                                            (* at the same place *)
have dX : drop 28 X = drop 28 K.                                                 (* setChainAddress keeps the hash word *)
+ rewrite /X /setChainAddress drop_cat !size_cat size_slice 1:/# /=.             (* the last 4 bytes come from K *)
  by rewrite drop0 slice_drop.                                                   (* at the same place *)
rewrite /setHashAddress -/X /slice drop0 /=.                                     (* the first 28 bytes of X, then 4 zero bytes *)
by rewrite -dT -dK -dX cat_take_drop.                                            (* are X *)
qed.

(* ==================================================================== *)
(* Wots, for the SHAKE parameter sets (SLH-DSA-SHAKE-128s/f, -192s/f,
   -256s/f). *)
abstract theory WotsShakeT.

clone import BaseShakeT.BaseShakeT as B.

(* The lemmas of AdrsT, EncodingT and HashT, about this same model M. *)
clone AdrsT.AdrsShakeT         as Adrs with theory B <- B.
clone EncodingT.EncodingShakeT as Enc  with theory B <- B.
clone HashT.HashShakeT         as Hash with theory B <- B.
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
(* Supporting lemmas: the chain procedures always terminate. *)

(* len is between 35 and 67 (n between 16 and 32), so the batch counts
   below fit in a 64-bit word. *)
lemma spx_len_bounds : 35 <= spx_len <= 67.
proof.
have := Hash.spx_n_bounds.  (* 16 <= n <= 32 ... *)
rewrite /spx_len /spx_len1. (* ... and len = (8n + 3)/4 + 3 *)
smt().                      (* so 35 <= len <= 67 *)
qed.

(* The len secret values (wots_sk_x4) always terminate: four lanes of PRF
   per batch, for (len + 3)/4 batches. *)
lemma wots_sk_x4_ll : islossless M.wots_sk_x4.
proof.
proc.                                                                                                    (* replace the procedure by its body *)
have hl := spx_len_bounds.                                                                               (* 35 <= len <= 67 *)
have hN : to_uint (W64.of_int ((spx_len + 3) %/ 4 * 4 %/ 4)) = (spx_len + 3) %/ 4 * 4 %/ 4.              (* the batch count fits in 64 bits *)
- by rewrite W64.of_uintK modz_small; smt().                                                             (* it is below 2^64 *)
while (true) (inc - i).                                                                                  (* the copy out: variant inc - i *)
- by move=> z; auto => /#.                                                                               (* one word: the variant decreases *)
wp.                                                                                                      (* the counter of the copy *)
while (0 <= to_uint batch <= (spx_len + 3) %/ 4 * 4 %/ 4) ((spx_len + 3) %/ 4 * 4 %/ 4 - to_uint batch). (* the batches: variant count - batch *)
- move=> z.                                                                                              (* one batch; z is the variant before it *)
  wp.                                                                                                    (* the batch counter, the copy of the lanes *)
  call Hash.thash_x4_wrap_ll.                                                                            (* the four PRFs terminate (HashT) *)
  wp.                                                                                                    (* the lanes *)
  while (true) (4 - j).                                                                                  (* the chain addresses: variant 4 - j *)
  + by move=> z'; auto => /#.                                                                            (* one lane: the variant decreases *)
  auto => &hr [#] hb0 hb1 hlt hz.                                                                        (* batch below the count *)
  move: hlt; rewrite W64.ultE hN => hlt.                                                                 (* as integers *)
  move=> j0.                                                                                             (* after the addresses *)
  split; 1: smt().                                                                                       (* the address loop ends *)
  move=> _.                                                                                              (* then *)
  rewrite W64.to_uintD_small /=; smt().                                                                  (* batch + 1: no overflow, the variant decreases *)
wp.                                                                                                      (* batch <- 0 *)
while (true) (4 - j).                                                                                    (* SK.seed in every lane: variant 4 - j *)
- move=> z.                                                                                              (* one lane *)
  wp.                                                                                                    (* the lane *)
  call Hash.copy_nbytes_ll.                                                                              (* the copy terminates (HashT) *)
  by auto => /#.                                                                                         (* the variant decreases *)
wp.                                                                                                      (* j <- 0 *)
call Adrs.adrs_clone_ll.                                                                                 (* the copy of ADRS terminates (AdrsT) *)
call Hash.copy_nbytes_ll.                                                                                (* the copy of PK.seed terminates (HashT) *)
auto => />.                                                                                              (* the loop conditions *)
move=> j.                                                                                                (* after the lane loop *)
split; 1: smt().                                                                                         (* it ends *)
move=> _.                                                                                                (* then *)
split; 1: smt().                                                                                         (* the batch invariant holds at 0 *)
move=> b.                                                                                                (* after the batch loop *)
rewrite W64.ultE hN.                                                                                     (* as integers *)
smt().                                                                                                   (* it ends, and so does the copy out *)
qed.

(* The chains of pkGen (wots_chains_x4) always terminate: w - 1 steps of
   four lanes per batch, for (len + 3)/4 batches. *)
lemma wots_chains_x4_ll : islossless M.wots_chains_x4.
proof.
proc.                                                                                                    (* replace the procedure by its body *)
have hl := spx_len_bounds.                                                                               (* 35 <= len <= 67 *)
have hN : to_uint (W64.of_int ((spx_len + 3) %/ 4 * 4 %/ 4)) = (spx_len + 3) %/ 4 * 4 %/ 4.              (* the batch count fits in 64 bits *)
- by rewrite W64.of_uintK modz_small; smt().                                                             (* it is below 2^64 *)
while (true) (inc - i).                                                                                  (* the copy out: variant inc - i *)
- by move=> z; auto => /#.                                                                               (* one word: the variant decreases *)
wp.                                                                                                      (* the counter of the copy *)
while (0 <= to_uint batch <= (spx_len + 3) %/ 4 * 4 %/ 4) ((spx_len + 3) %/ 4 * 4 %/ 4 - to_uint batch). (* the batches: variant count - batch *)
- move=> z.                                                                                              (* one batch; z is the variant before it *)
  wp.                                                                                                    (* the batch counter *)
  while (0 <= to_uint pos <= 15) (15 - to_uint pos).                                                     (* the w - 1 steps: variant 15 - pos *)
  + move=> z'.                                                                                           (* one step; z' is the variant before it *)
    wp.                                                                                                  (* the step counter, the copy of the lanes *)
    call Hash.thash_x4_io_ll.                                                                            (* the four Fs terminate (HashT) *)
    wp.                                                                                                  (* the lanes *)
    while (true) (4 - j).                                                                                (* the hash addresses: variant 4 - j *)
    * by move=> z''; auto => /#.                                                                         (* one lane: the variant decreases *)
    auto => &hr [#] hp0 hp1 hlt hz.                                                                      (* pos below 15 *)
    move: hlt; rewrite W32.ultE /= => hlt.                                                               (* as integers *)
    move=> j0.                                                                                           (* after the addresses *)
    split; 1: smt().                                                                                     (* the address loop ends *)
    move=> _.                                                                                            (* then *)
    rewrite W32.to_uintD_small /=; smt().                                                                (* pos + 1: no overflow, the variant decreases *)
  wp.                                                                                                    (* pos <- 0, the offset *)
  while (true) (4 - j).                                                                                  (* the chain addresses: variant 4 - j *)
  + by move=> z'; auto => /#.                                                                            (* one lane: the variant decreases *)
  auto => &hr [#] hb0 hb1 hlt hz.                                                                        (* batch below the count *)
  move: hlt; rewrite W64.ultE hN => hlt.                                                                 (* as integers *)
  move=> j0.                                                                                             (* after the addresses *)
  split; 1: smt().                                                                                       (* the address loop ends *)
  move=> _.                                                                                              (* then (pos = 0 met the invariant) *)
  move=> p.                                                                                              (* after the steps *)
  rewrite W32.ultE /=.                                                                                   (* as integers *)
  split; 1: smt().                                                                                       (* the step loop ends *)
  move=> _ _.                                                                                            (* then *)
  rewrite W64.to_uintD_small /=; smt().                                                                  (* batch + 1: no overflow, the variant decreases *)
wp.                                                                                                      (* batch <- 0 *)
call Adrs.adrs_clone_ll.                                                                                 (* the copy of ADRS terminates (AdrsT) *)
call Hash.copy_nbytes_ll.                                                                                (* the copy of PK.seed terminates (HashT) *)
while (true) (inc - i).                                                                                  (* the zero padding: variant inc - i *)
- by move=> z; auto => /#.                                                                               (* one word: the variant decreases *)
wp.                                                                                                      (* its counter *)
while (true) (inc - i).                                                                                  (* the copy in: variant inc - i *)
- by move=> z; auto => /#.                                                                               (* one word: the variant decreases *)
auto => />.                                                                                              (* the loop conditions *)
move=> i.                                                                                                (* after the copy in *)
split; 1: smt().                                                                                         (* it ends *)
move=> _ i0.                                                                                             (* after the padding *)
split; 1: smt().                                                                                         (* it ends *)
move=> _.                                                                                                (* then *)
split; 1: smt().                                                                                         (* the batch invariant holds at 0 *)
move=> b.                                                                                                (* after the batch loop *)
rewrite W64.ultE hN.                                                                                     (* as integers *)
smt().                                                                                                   (* it ends, and so does the copy out *)
qed.

(* Their wrappers: the secret values ... *)
lemma wots_sk_x4_wrap_ll : islossless M.__wots_sk_x4.
proof.
proc.               (* replace the procedure by its body *)
wp.                 (* the copies of the result *)
call wots_sk_x4_ll. (* the one call terminates *)
by auto.            (* the copies of the arguments *)
qed.

(* ... and the chains of pkGen. *)
lemma wots_chains_x4_wrap_ll : islossless M.__wots_chains_x4.
proof.
proc.                   (* replace the procedure by its body *)
wp.                     (* the copies of the result *)
call wots_chains_x4_ll. (* the one call terminates *)
by auto.                (* the copies of the arguments *)
qed.

(* pkGen without its wrapper always terminates: ADRS operations, the
   secret values, the chains and T_len, in sequence. *)
lemma wots_pkgen_ll : islossless M.wots_pkgen.
proof.
proc.                                   (* replace the procedure by its body *)
wp.                                     (* the copy of the result *)
call Hash.T_len_terminates.             (* T_len terminates (HashT) *)
wp.                                     (* the public-key ADRS *)
call Adrs.setKeyPairAddress_terminates. (* setKeyPairAddress terminates (AdrsT) *)
call Adrs.getKeyPairAddress_terminates. (* getKeyPairAddress terminates (AdrsT) *)
call Adrs.setTypeAndClear_terminates.   (* setTypeAndClear terminates (AdrsT) *)
wp.                                     (* the chains *)
call wots_chains_x4_wrap_ll.            (* the chains terminate *)
wp.                                     (* the secret values *)
call wots_sk_x4_wrap_ll.                (* the secret values terminate *)
wp.                                     (* the secret-key ADRS *)
call Adrs.setKeyPairAddress_terminates. (* setKeyPairAddress terminates (AdrsT) *)
call Adrs.getKeyPairAddress_terminates. (* getKeyPairAddress terminates (AdrsT) *)
call Adrs.setTypeAndClear_terminates.   (* setTypeAndClear terminates (AdrsT) *)
call Adrs.adrs_clone_ll.                (* the copy of ADRS terminates (AdrsT) *)
by auto.                                (* the rest are assignments *)
qed.

(* The len secret values (wots_sk_x4): chain c of the result is
   PRF(PK.seed, SK.seed, ADRS) with the chain address c and hash address 0
   in the secret-key ADRS (Algorithm 6, line 5). Four lanes per batch,
   each a thash_x4 lane (HashT): for SHAKE, PRF is F with SK.seed as the
   message. *)
lemma wots_sk_x4_correct (_sk _ps : W8.t Array_spx_n.t) (_sa : W32.t Array8.t) :
  hoare [ M.wots_sk_x4 :
       skseed = _sk /\ pkseed = _ps /\ skadrs = _sa
    ==>
       forall c t, 0 <= c < spx_len => 0 <= t < spx_n =>
         res.[c * spx_n + t]
         = nth W8.zero (PRF R.p (to_list _ps) (to_list _sk) (adrs_of _sa.[6 <- W32.of_int c].[7 <- W32.zero])) t ].
proof.
proc.                                                                                                                       (* replace the procedure by its body *)
have hl := spx_len_bounds.                                                                                                  (* 35 <= len <= 67 *)
have hn := Hash.spx_n_cases.                                                                                                (* n is 16, 24 or 32 *)
pose nb := (spx_len + 3) %/ 4 * 4 %/ 4.                                                                                     (* the number of batches *)
have hnb : nb = (spx_len + 3) %/ 4 by smt().                                                                                (* is (len + 3)/4 *)
while (0 <= i <= inc /\ inc = wots_sig %/ 8
  /\ (forall c t, 0 <= c < 4 * nb => 0 <= t < spx_n =>
        work.[c * spx_n + t]
        = nth W8.zero (PRF R.p (to_list _ps) (to_list _sk) (adrs_of _sa.[6 <- W32.of_int c].[7 <- W32.zero])) t)
  /\ forall k, 0 <= k < 8 * i => chains.[k] = work.[k]).                                                                    (* the copy out: bytes below 8i are copied *)
- auto => &hr [#] hi0 hi1 -> hwork hcopy hi /=.                                                                             (* one 64-bit word *)
  have hws : wots_sig = spx_len * spx_n by rewrite /wots_sig.                                                               (* the sizes *)
  have hwl : wots_lanes_bytes = wots_lanes * spx_n by rewrite /wots_lanes_bytes.                                            (* ... *)
  have hwl4 : wots_lanes = 4 * ((spx_len + 3) %/ 4) by rewrite /wots_lanes.                                                 (* ... *)
  split; 1: smt().                                                                                                          (* the counter stays in range *)
  split; 1: by [].                                                                                                          (* work is unchanged *)
  move=> k hk.                                                                                                              (* byte k below 8(i + 1) *)
  rewrite Array_wots_sig.initiE 1:/# /=.                                                                                    (* byte k of the result *)
  have hsl : wots_sig <= wots_lanes_bytes.                                                                                  (* the chains fit in the lanes *)
  + rewrite hws hwl hwl4.                                                                                                   (* len n <= 4((len + 3)/4) n *)
    apply StdOrder.IntOrder.ler_wpmul2r; smt().                                                                             (* by len <= 4((len + 3)/4) *)
  have hn8 : 8 * (i{hr} + 1) <= wots_sig by smt().                                                                          (* the word is inside the chains *)
  rewrite WArray_wots_sig.get8_set64E 1,2:/#.                                                                               (* as an if on the written word *)
  case: (8 * i{hr} <= k < 8 * (i{hr} + 1)) => hk8 /=.                                                                       (* inside the written word or not *)
  + rewrite WArray_wots_lanes_bytes.get64E W8u8.pack8bE 1:/# W8u8.Pack.initiE 1:/# /=.                                      (* inside: byte k - 8i of the read word *)
    by rewrite /init8 WArray_wots_lanes_bytes.initiE 1:/# /= /#.                                                            (* which is byte k of work *)
  by rewrite /init8 /get8 WArray_wots_sig.initiE 1:/# /= hcopy 1:/#.                                                        (* outside: by the invariant *)
wp.                                                                                                                         (* the copy-out counter *)
while (0 <= to_uint batch <= nb /\ seed = _ps /\ adrs_s = _sa
  /\ (forall l t, 0 <= l < 4 => 0 <= t < spx_n => seeds.[l * spx_n + t] = _sk.[t])
  /\ (forall c t, 0 <= c < 4 * to_uint batch => 0 <= t < spx_n =>
        work.[c * spx_n + t]
        = nth W8.zero (PRF R.p (to_list _ps) (to_list _sk) (adrs_of _sa.[6 <- W32.of_int c].[7 <- W32.zero])) t)).          (* the batches: chains below 4 batch are done *)
- wp.                                                                                                                       (* the batch counter, the write of the lanes *)
  ecall (Hash.thash_x4_wrap_correct (to_list seed) adrs_s w67 seeds).                                                       (* the four PRFs (HashT) *)
  wp.                                                                                                                       (* the offset, the lanes read *)
  while (0 <= j <= 4 /\ 0 <= to_uint batch < nb /\ to_uint cha = 4 * to_uint batch + j /\ zero = W32.zero
    /\ forall l, 0 <= l < j => to_uint w67.[2 * l] = 4 * to_uint batch + l /\ w67.[2 * l + 1] = W32.zero).                  (* the chain addresses: lane l gets chain 4 batch + l, hash 0 *)
  + auto => &hr [#] hj0 _ hb0 hb1 hcha -> hw hj /=.                                                                         (* one lane *)
    do 2! (split; 1: smt()).                                                                                                (* the counters stay in range *)
    split.                                                                                                                  (* cha, then the addresses *)
    * rewrite w32_incS 1:/#.                                                                                                (* cha + 1 does not overflow *)
      smt().                                                                                                                (* so it is 4 batch + j + 1 *)
    move=> l hl'.                                                                                                           (* lane l below j + 1 *)
    rewrite !Array8.get_setE 1..4:/#.                                                                                       (* as ifs *)
    smt().                                                                                                                  (* the new lane, or an old one by the invariant *)
  auto => &hr [#] hb0 hb1 -> -> hseeds hwork hlt /=.                                                                        (* the batch around the address loop *)
  have hlt' : to_uint batch{hr} < nb.                                                                                       (* batch is below the count *)
  + move: hlt; rewrite W64.ultE W64.of_uintK modz_small 2://; smt().                                                        (* as integers *)
  have hb32 : to_uint (truncateu32 batch{hr} `<<` W8.of_int 2) = 4 * to_uint batch{hr}.                                     (* the first chain of the batch *)
  + rewrite CircuitBindings.BSW32.BVA_shls_Top_CircuitBindings_BSW_W_t_Top_JWord_W8_t.bvshlsP.                              (* a shift is a product *)
    rewrite to_uint_truncateu32 W8.of_uintK /=.                                                                             (* of batch by 4 *)
    rewrite (modz_small (to_uint batch{hr})) 1:/# modz_small /#.                                                            (* no overflow: batch < 17 *)
  split; 1: smt().                                                                                                          (* the address loop invariant holds at entry *)
  move=> cha0 j0 w67_0 hj0 [#] hj00 hj04 _ _ _ hw result hres.                                                              (* after the address loop and the PRFs *)
  have hwl : wots_lanes_bytes = wots_lanes * spx_n by rewrite /wots_lanes_bytes.                                            (* the sizes *)
  have hwl4 : wots_lanes = 4 * ((spx_len + 3) %/ 4) by rewrite /wots_lanes.                                                 (* ... *)
  have hsk : sk_bytes = 4 * spx_n by rewrite /sk_bytes.                                                                     (* ... *)
  have hb1' : to_uint (batch{hr} + W64.one) = to_uint batch{hr} + 1.                                                        (* batch + 1 does not overflow *)
  + by rewrite W64.to_uintD_small W64.to_uint1 /#.                                                                          (* batch < 17 *)
  have hoff : to_uint (batch{hr} * W64.of_int (4 * spx_n)) = to_uint batch{hr} * (4 * spx_n).                               (* the byte offset of the batch *)
  + rewrite W64.to_uintM_small W64.of_uintK modz_small 1,3:/#.                                                              (* no overflow ... *)
    case: hn => [|[|]] -> /=; smt().                                                                                        (* ... for each n *)
    by [].                                                                                                                  (* the product itself *)
  rewrite hb1' hoff.                                                                                                        (* as integers *)
  split; 1: smt().                                                                                                          (* the batch counter stays in range *)
  split; 1: by [].                                                                                                          (* seeds is unchanged *)
  move=> c t hc ht.                                                                                                         (* byte t of chain c below 4(batch + 1) *)
  have hcn : (c + 1) * spx_n <= wots_lanes_bytes.                                                                           (* chain c fits in work *)
  + rewrite hwl hwl4.                                                                                                       (* (c + 1) n <= 4((len + 3)/4) n *)
    apply StdOrder.IntOrder.ler_wpmul2r; smt().                                                                             (* by c < 4 nb *)
  have hc0 : 0 <= c * spx_n by apply StdOrder.IntOrder.mulr_ge0; smt().                                                     (* the chain offset is nonnegative *)
  rewrite Array_wots_lanes_bytes.initiE 1:/# /=.                                                                            (* byte c n + t of work *)
  case: (c < 4 * to_uint batch{hr}) => hcb.                                                                                 (* an earlier chain or one of this batch *)
  + have hcb' : (c + 1) * spx_n <= to_uint batch{hr} * (4 * spx_n).                                                         (* earlier: below the written lanes *)
    - have -> : to_uint batch{hr} * (4 * spx_n) = (4 * to_uint batch{hr}) * spx_n by ring.                                  (* 4 batch n *)
      apply StdOrder.IntOrder.ler_wpmul2r; smt().                                                                           (* by c < 4 batch *)
    rewrite (_ : !(to_uint batch{hr} * (4 * spx_n) <= c * spx_n + t < to_uint batch{hr} * (4 * spx_n) + sk_bytes)) 1:/# /=. (* not written *)
    by apply hwork => /#.                                                                                                   (* by the invariant *)
  have hcl : 0 <= c - 4 * to_uint batch{hr} < 4 by smt().                                                                   (* this batch: lane c - 4 batch *)
  pose l := c - 4 * to_uint batch{hr}.                                                                                      (* call it l *)
  have -> : c * spx_n + t - to_uint batch{hr} * (4 * spx_n) = l * spx_n + t by rewrite /l; ring.                            (* byte t of lane l *)
  have hin : to_uint batch{hr} * (4 * spx_n) <= c * spx_n + t < to_uint batch{hr} * (4 * spx_n) + sk_bytes.                 (* inside the written lanes *)
  + have -> : c * spx_n = to_uint batch{hr} * (4 * spx_n) + l * spx_n by rewrite /l; ring.                                  (* c n = 4 batch n + l n *)
    have : 0 <= l * spx_n by apply StdOrder.IntOrder.mulr_ge0; smt().                                                       (* l n >= 0 *)
    have : (l + 1) * spx_n <= 4 * spx_n by apply StdOrder.IntOrder.ler_wpmul2r; smt().                                      (* (l + 1) n <= 4n *)
    smt().                                                                                                                  (* so inside *)
  rewrite hin /=.                                                                                                           (* the lanes byte *)
  have -> : result.[l * spx_n + t] = nth W8.zero (Hash.lane result l) t by rewrite /Hash.lane nth_mkseq.                    (* byte t of lane l *)
  rewrite hres 1:/#.                                                                                                        (* lane l is F of PK.seed, its ADRS and its seed (HashT) *)
  have hseedl : Hash.lane seeds{hr} l = to_list _sk.                                                                        (* the seed of lane l is SK.seed *)
  + apply (eq_from_nth W8.zero).                                                                                            (* byte by byte *)
    - by rewrite /Hash.lane size_mkseq Array_spx_n.size_to_list /#.                                                         (* n bytes each *)
    move=> k; rewrite /Hash.lane size_mkseq => hk.                                                                          (* byte k *)
    rewrite nth_mkseq 1:/# /= hseeds 1,2:/#.                                                                                (* by the seeds invariant *)
    rewrite -Array_spx_n.get_to_list.                                                                                       (* as a list *)
    apply nth_change_dfl.                                                                                                   (* the default does not matter *)
    by rewrite Array_spx_n.size_to_list /#.                                                                                 (* k is in range *)
  have hadrs : Hash.lane_adrs _sa w67_0 l = _sa.[6 <- W32.of_int c].[7 <- W32.zero].                                        (* the ADRS of lane l *)
  + rewrite /Hash.lane_adrs.                                                                                                (* chain and hash words from w67 *)
    have [h0 h1] := hw l _; 1: smt().                                                                                       (* lane l of w67 *)
    rewrite h1.                                                                                                             (* hash address 0 *)
    congr; congr.                                                                                                           (* the chain address *)
    by rewrite -(W32.to_uintK w67_0.[2 * l]) h0 /l /#.                                                                      (* is 4 batch + l = c *)
  by rewrite hseedl hadrs /PRF /F.                                                                                          (* and PRF is F with SK.seed as the message *)
wp.                                                                                                                         (* batch <- 0 *)
while (seed = _ps /\ adrs_s = _sa /\ skseed = _sk /\ 0 <= j <= 4
  /\ forall l t, 0 <= l < j => 0 <= t < spx_n => seeds.[l * spx_n + t] = _sk.[t]).                                          (* SK.seed in every lane: lanes below j are done *)
- wp.                                                                                                                       (* the write of lane j *)
  ecall (Hash.copy_nbytes_correct skseed).                                                                                  (* the copy is SK.seed (HashT) *)
  auto => &hr [#] -> -> -> hj0 _ hseeds hj aux -> /=.                                                                       (* one lane *)
  split; 1: smt().                                                                                                          (* the counter stays in range *)
  move=> l t hl' ht.                                                                                                        (* byte t of lane l below j + 1 *)
  have h0 : 0 <= l * spx_n by apply StdOrder.IntOrder.mulr_ge0; smt().                                                      (* the lane offset is nonnegative *)
  have h4 : (l + 1) * spx_n <= 4 * spx_n by apply StdOrder.IntOrder.ler_wpmul2r; smt().                                     (* lane l fits in the seeds *)
  rewrite Array_sk_bytes.initiE /=; 1: rewrite /sk_bytes /#.                                                                (* byte l n + t of the seeds *)
  case: (l = j{hr}) => hlj.                                                                                                 (* the new lane or an old one *)
  + have -> : l * spx_n + t - j{hr} * spx_n = t by rewrite hlj; ring.                                                       (* the new lane: byte t *)
    by rewrite hlj /= /#.                                                                                                   (* of SK.seed *)
  have hlt : (l + 1) * spx_n <= j{hr} * spx_n by apply StdOrder.IntOrder.ler_wpmul2r; smt().                                (* an old lane: below lane j *)
  rewrite (_ : !(j{hr} * spx_n <= l * spx_n + t < j{hr} * spx_n + spx_n)) 1:/# /=.                                          (* not written *)
  by apply hseeds => /#.                                                                                                    (* by the invariant *)
wp.                                                                                                                         (* j <- 0 *)
ecall (Adrs.adrs_clone_correct skadrs).                                                                                     (* the ADRS copy is ADRS (AdrsT) *)
ecall (Hash.copy_nbytes_correct pkseed).                                                                                    (* the PK.seed copy is PK.seed (HashT) *)
auto => &hr [#] -> -> -> /=.                                                                                                (* the arguments *)
move=> _ -> _ -> /=.                                                                                                        (* the copies *)
split; 1: smt().                                                                                                            (* the seeds invariant holds at entry *)
move=> j0 seeds0 hj [#] hj0 hj4 hseeds.                                                                                     (* after the seeds loop *)
have hws : wots_sig = spx_len * spx_n by rewrite /wots_sig.                                                                 (* the size of the chains *)
split; 1: smt().                                                                                                            (* the batch invariant holds at entry *)
move=> batch0 work0 hb [#] hb0 hb1 hwork.                                                                                   (* after the batches *)
have hbn : to_uint batch0 = nb.                                                                                             (* all nb batches are done *)
- move: hb; rewrite W64.ultE W64.of_uintK modz_small 2://; smt().                                                           (* as integers *)
move=> hwork'.                                                                                                              (* the chains of work *)
split.                                                                                                                      (* the copy-out invariant at entry *)
- split; 1: smt().                                                                                                          (* nothing copied yet: 0 <= wots_sig/8 *)
  split; 2: smt().                                                                                                          (* and no byte below 0 *)
  by move=> c t hc ht; apply hwork' => /#.                                                                                  (* work holds the 4 nb chains *)
move=> chains0 i0 hi [#] hi0 hi1 _ hcopy c t hc ht.                                                                         (* after the copy out: byte t of chain c *)
have h0 : 0 <= c * spx_n by apply StdOrder.IntOrder.mulr_ge0; smt().                                                        (* the chain offset is nonnegative *)
have h1 : (c + 1) * spx_n <= spx_len * spx_n by apply StdOrder.IntOrder.ler_wpmul2r; smt().                                 (* chain c fits in the chains *)
have h8 : 8 * (wots_sig %/ 8) = wots_sig.                                                                                   (* the chains are whole 64-bit words *)
- by rewrite hws; case: hn => [|[|]] -> /#.                                                                                 (* n is a multiple of 8 *)
rewrite hcopy; 1: smt().                                                                                                    (* the byte was copied from work *)
by apply hwork' => /#.                                                                                                      (* where it is the PRF byte *)
qed.

(* The same for the wrapper __wots_sk_x4. *)
lemma wots_sk_x4_wrap_correct (_sk _ps : W8.t Array_spx_n.t) (_sa : W32.t Array8.t) :
  hoare [ M.__wots_sk_x4 :
       skseed = _sk /\ pkseed = _ps /\ skadrs = _sa
    ==>
       forall c t, 0 <= c < spx_len => 0 <= t < spx_n =>
         res.[c * spx_n + t]
         = nth W8.zero (PRF R.p (to_list _ps) (to_list _sk) (adrs_of _sa.[6 <- W32.of_int c].[7 <- W32.zero])) t ].
proof.
proc.                                           (* replace the procedure by its body *)
wp.                                             (* the copy of the result *)
by call (wots_sk_x4_correct _sk _ps _sa); auto. (* the one call *)
qed.

(* The start value of chain c in __wots_chains_x4: its n bytes of the
   chains, or zero for the padding chains c >= len. *)
op chain_in (ch : W8.t Array_wots_sig.t) (c : int) : bytes =
  mkseq (fun k => if c < spx_len then ch.[c * spx_n + k] else W8.zero) spx_n.

(* The len chains (wots_chains_x4): chain c of the result is chain c of
   the input taken w - 1 = 15 steps, with chain address c in ADRS
   (Algorithm 6, lines 7-8). Four chains per batch, each step a thash_x4
   lane (HashT); the chain invariant of formosa-xmss
   GenChainProof.gen_chain_correct, per lane. *)
lemma wots_chains_x4_correct (_ch : W8.t Array_wots_sig.t) (_ps : W8.t Array_spx_n.t) (_a : W32.t Array8.t) :
  hoare [ M.wots_chains_x4 :
       chains = _ch /\ pkseed = _ps /\ adrs = _a
    ==>
       forall c t, 0 <= c < spx_len => 0 <= t < spx_n =>
         res.[c * spx_n + t]
         = nth W8.zero (chain R.p (chain_in _ch c) 0 15 (to_list _ps) (setChainAddress (adrs_of _a) c)) t ].
proof.
proc.                                                                                                                                                                                                 (* replace the procedure by its body *)
have hl := spx_len_bounds.                                                                                                                                                                            (* 35 <= len <= 67 *)
have hn := Hash.spx_n_cases.                                                                                                                                                                          (* n is 16, 24 or 32 *)
pose nb := (spx_len + 3) %/ 4 * 4 %/ 4.                                                                                                                                                               (* the number of batches *)
have hnb : nb = (spx_len + 3) %/ 4 by smt().                                                                                                                                                          (* is (len + 3)/4 *)
have hws : wots_sig = spx_len * spx_n by rewrite /wots_sig.                                                                                                                                           (* the size of the chains *)
have hwl : wots_lanes_bytes = 4 * nb * spx_n by rewrite /wots_lanes_bytes /wots_lanes hnb.                                                                                                            (* the size of work *)
have hsl : wots_sig <= wots_lanes_bytes.                                                                                                                                                              (* the chains fit in work *)
- rewrite hws hwl.                                                                                                                                                                                    (* len n <= 4 nb n *)
  apply StdOrder.IntOrder.ler_wpmul2r; smt().                                                                                                                                                         (* by len <= 4 nb *)
have h8 : 8 * (wots_sig %/ 8) = wots_sig.                                                                                                                                                             (* the chains are whole 64-bit words *)
- by rewrite hws; case: hn => [|[|]] -> /#.                                                                                                                                                           (* n is a multiple of 8 *)
while (0 <= i <= inc /\ inc = wots_sig %/ 8
  /\ (forall c t, 0 <= c < nb * 4 => 0 <= t < spx_n =>
        work.[c * spx_n + t]
        = nth W8.zero (chain R.p (chain_in _ch c) 0 15 (to_list _ps) (setChainAddress (adrs_of _a) c)) t)
  /\ forall k, 0 <= k < 8 * i => chains.[k] = work.[k]).                                                                                                                                              (* the copy out: bytes below 8i are copied *)
- auto => &hr [#] hi0 hi1 -> hwork hcopy hi /=.                                                                                                                                                       (* one 64-bit word *)
  split; 1: smt().                                                                                                                                                                                    (* the counter stays in range *)
  split; 1: by [].                                                                                                                                                                                    (* work is unchanged *)
  move=> k hk.                                                                                                                                                                                        (* byte k below 8(i + 1) *)
  rewrite Array_wots_sig.initiE 1:/# /=.                                                                                                                                                              (* byte k of the result *)
  have hn8 : 8 * (i{hr} + 1) <= wots_sig by smt().                                                                                                                                                    (* the word is inside the chains *)
  rewrite WArray_wots_sig.get8_set64E 1,2:/#.                                                                                                                                                         (* as an if on the written word *)
  case: (8 * i{hr} <= k < 8 * (i{hr} + 1)) => hk8 /=.                                                                                                                                                 (* inside the written word or not *)
  + rewrite WArray_wots_lanes_bytes.get64E W8u8.pack8bE 1:/# W8u8.Pack.initiE 1:/# /=.                                                                                                                (* inside: byte k - 8i of the read word *)
    by rewrite /init8 WArray_wots_lanes_bytes.initiE 1:/# /= /#.                                                                                                                                      (* which is byte k of work *)
  by rewrite /init8 /get8 WArray_wots_sig.initiE 1:/# /= hcopy 1:/#.                                                                                                                                  (* outside: by the invariant *)
wp.                                                                                                                                                                                                   (* the copy-out counter *)
while (0 <= to_uint batch <= nb /\ seed = _ps /\ adrs_s = _a
  /\ forall c t, 0 <= c < nb * 4 => 0 <= t < spx_n =>
       work.[c * spx_n + t]
       = nth W8.zero (chain R.p (chain_in _ch c) 0 (if c < 4 * to_uint batch then 15 else 0) (to_list _ps) (setChainAddress (adrs_of _a) c)) t).                                                      (* the batches: chains below 4 batch took 15 steps, the others none *)
- wp.                                                                                                                                                                                                 (* the batch counter *)
  while (0 <= to_uint batch < nb /\ seed = _ps /\ adrs_s = _a /\ 0 <= to_uint pos <= 15
    /\ to_uint boff = to_uint batch * (4 * spx_n)
    /\ (forall l, 0 <= l < 4 => to_uint w67.[2 * l] = 4 * to_uint batch + l)
    /\ forall c t, 0 <= c < nb * 4 => 0 <= t < spx_n =>
         work.[c * spx_n + t]
         = nth W8.zero (chain R.p (chain_in _ch c) 0 (if c < 4 * to_uint batch then 15 else if c < 4 * to_uint batch + 4 then to_uint pos else 0) (to_list _ps) (setChainAddress (adrs_of _a) c)) t). (* the steps: the chains of this batch took pos steps *)
  + wp.                                                                                                                                                                                               (* the write of the lanes, pos + 1 *)
    ecall (Hash.thash_x4_io_correct (to_list seed) adrs_s w67 lanes).                                                                                                                                 (* one step of the four chains (HashT) *)
    wp.                                                                                                                                                                                               (* the lanes read *)
    while (0 <= j <= 4 /\ (forall l, 0 <= l < 4 => to_uint w67.[2 * l] = 4 * to_uint batch + l)
      /\ forall l, 0 <= l < j => w67.[2 * l + 1] = pos).                                                                                                                                              (* the hash addresses: lane l gets pos *)
    * auto => &hr [#] hj0 _ hw hp hj /=.                                                                                                                                                              (* one lane *)
      split; 1: smt().                                                                                                                                                                                (* the counter stays in range *)
      split.                                                                                                                                                                                          (* the chain addresses, then the hash addresses *)
      - move=> l hl'.                                                                                                                                                                                 (* chain address of lane l *)
        rewrite Array8.get_setE 1:/#.                                                                                                                                                                 (* an odd word was written *)
        smt().                                                                                                                                                                                        (* so the even word is unchanged *)
      move=> l hl'.                                                                                                                                                                                   (* hash address of lane l below j + 1 *)
      rewrite Array8.get_setE 1:/#.                                                                                                                                                                   (* as an if *)
      smt().                                                                                                                                                                                          (* the new lane, or an old one by the invariant *)
    auto => &hr [#] hb0 hb1 -> -> hp0 hp1 hoff hw hwork hlt /=.                                                                                                                                       (* the step around the address loop *)
    split; 1: smt().                                                                                                                                                                                  (* the address loop invariant holds at entry *)
    move=> j0 w67_0 hj0 [#] hj00 hj04 hw' hodd result hres.                                                                                                                                           (* after the address loop and the hashes *)
    have hp15 : to_uint pos{hr} < 15.                                                                                                                                                                 (* pos is below w - 1 *)
    + by move: hlt; rewrite W32.ultE W32.of_uintK.                                                                                                                                                    (* as integers *)
    have hpS : to_uint (pos{hr} + W32.one) = to_uint pos{hr} + 1 by rewrite w32_incS /#.                                                                                                              (* pos + 1 does not overflow *)
    have hsk : sk_bytes = 4 * spx_n by rewrite /sk_bytes.                                                                                                                                             (* four lanes of n bytes *)
    have hsize : forall c s, 0 <= s => size (chain R.p (chain_in _ch c) 0 s (to_list _ps) (setChainAddress (adrs_of _a) c)) = spx_n.                                                                  (* every chain value has n bytes *)
    + move=> c s hs.                                                                                                                                                                                  (* after s steps *)
      case: (s = 0) => [-> |hs0].                                                                                                                                                                     (* no step or some *)
      - by rewrite chain0 /chain_in size_mkseq /#.                                                                                                                                                    (* no step: the start value *)
      rewrite (_ : s = (s - 1) + 1) 1:/# chain_step 1:size_setChainAddress 1:size_adrs_of //; 1: smt().                                                                                               (* the last step is an F *)
      rewrite /F Hash.p_shake /= FIPS202_Bytes.size_shake256 /#.                                                                                                                                      (* of n bytes *)
    rewrite hpS.                                                                                                                                                                                      (* as integers *)
    do 4! (split; 1: smt()).                                                                                                                                                                          (* the counters, offset and chain addresses are unchanged *)
    move=> c t hc ht.                                                                                                                                                                                 (* byte t of chain c *)
    have hc0 : 0 <= c * spx_n by apply StdOrder.IntOrder.mulr_ge0; smt().                                                                                                                             (* the chain offset is nonnegative *)
    have hcn : (c + 1) * spx_n <= wots_lanes_bytes.                                                                                                                                                   (* chain c fits in work *)
    + rewrite hwl (_ : 4 * nb * spx_n = (nb * 4) * spx_n) 1:/#.                                                                                                                                       (* (c + 1) n <= 4 nb n *)
      apply StdOrder.IntOrder.ler_wpmul2r; smt().                                                                                                                                                     (* by c < 4 nb *)
    rewrite Array_wots_lanes_bytes.initiE 1:/# /=.                                                                                                                                                    (* byte c n + t of work *)
    rewrite hoff hsk.                                                                                                                                                                                 (* the written lanes, as integers *)
    case: (4 * to_uint batch{hr} <= c < 4 * to_uint batch{hr} + 4) => hcb; last first.                                                                                                                (* a chain of this batch or not *)
    + have hout : !(to_uint batch{hr} * (4 * spx_n) <= c * spx_n + t < to_uint batch{hr} * (4 * spx_n) + 4 * spx_n).                                                                                  (* not: outside the written lanes *)
      - case: (c < 4 * to_uint batch{hr}) => hlt4.                                                                                                                                                    (* before or after this batch *)
        * have : (c + 1) * spx_n <= (4 * to_uint batch{hr}) * spx_n by apply StdOrder.IntOrder.ler_wpmul2r; smt().                                                                                    (* before *)
          smt().                                                                                                                                                                                      (* below the lanes *)
        have : (4 * to_uint batch{hr} + 4) * spx_n <= c * spx_n by apply StdOrder.IntOrder.ler_wpmul2r; smt().                                                                                        (* after *)
        smt().                                                                                                                                                                                        (* above the lanes *)
      rewrite hout /= hwork 1,2:/#.                                                                                                                                                                   (* unchanged, by the invariant *)
      smt().                                                                                                                                                                                          (* with the same number of steps *)
    pose l := c - 4 * to_uint batch{hr}.                                                                                                                                                              (* of this batch: lane l *)
    have hl4 : 0 <= l < 4 by smt().                                                                                                                                                                   (* one of the four *)
    have hcl : c * spx_n = to_uint batch{hr} * (4 * spx_n) + l * spx_n by rewrite /l; ring.                                                                                                           (* c n = 4 batch n + l n *)
    have hl0 : 0 <= l * spx_n by apply StdOrder.IntOrder.mulr_ge0; smt().                                                                                                                             (* l n >= 0 *)
    have hl1 : (l + 1) * spx_n <= 4 * spx_n by apply StdOrder.IntOrder.ler_wpmul2r; smt().                                                                                                            (* (l + 1) n <= 4n *)
    rewrite (_ : to_uint batch{hr} * (4 * spx_n) <= c * spx_n + t < to_uint batch{hr} * (4 * spx_n) + 4 * spx_n) 1:/# /=.                                                                             (* inside the written lanes *)
    rewrite (_ : c * spx_n + t - to_uint batch{hr} * (4 * spx_n) = l * spx_n + t) 1:/#.                                                                                                               (* byte t of lane l *)
    rewrite (_ : !(c < 4 * to_uint batch{hr})) 1:/# (_ : c < 4 * to_uint batch{hr} + 4) 1:/# /=.                                                                                                      (* pos + 1 steps *)
    have -> : result.[l * spx_n + t] = nth W8.zero (Hash.lane result l) t by rewrite /Hash.lane nth_mkseq.                                                                                            (* byte t of lane l *)
    rewrite hres 1:// chain_step.                                                                                                                                                                     (* lane l is F of its ADRS and input (HashT); step pos of the chain is F *)
    - by apply size_setChainAddress; apply size_adrs_of.                                                                                                                                              (* ADRS has 32 bytes *)
    - by [].                                                                                                                                                                                          (* pos >= 0 *)
    congr.                                                                                                                                                                                            (* the same F *)
    congr.                                                                                                                                                                                            (* on the same ADRS and input *)
    - rewrite /Hash.lane_adrs hodd 1:/# adrs_of_chain_hash.                                                                                                                                           (* the ADRS of lane l: hash address pos (AdrsProps) *)
      by rewrite hw' 1:// /l /#.                                                                                                                                                                      (* and chain address 4 batch + l = c *)
    apply (eq_from_nth W8.zero).                                                                                                                                                                      (* the input of lane l, byte by byte *)
    - by rewrite /Hash.lane size_mkseq hsize /#.                                                                                                                                                      (* n bytes each *)
    move=> k; rewrite /Hash.lane size_mkseq => hk.                                                                                                                                                    (* byte k *)
    rewrite nth_mkseq 1:/# /= Array_sk_bytes.initiE /=; 1: rewrite /sk_bytes /#.                                                                                                                      (* byte l n + k of the lanes read *)
    rewrite hoff addzA -hcl hwork 1,2:/#.                                                                                                                                                             (* is byte k of chain c, by the invariant *)
    by rewrite (_ : !(c < 4 * to_uint batch{hr})) 1:/# (_ : c < 4 * to_uint batch{hr} + 4) 1:/#.                                                                                                      (* after pos steps *)
  wp.                                                                                                                                                                                                 (* pos <- 0, the offset *)
  while (0 <= j <= 4 /\ 0 <= to_uint batch < nb /\ to_uint cha = 4 * to_uint batch + j
    /\ forall l, 0 <= l < j => to_uint w67.[2 * l] = 4 * to_uint batch + l).                                                                                                                          (* the chain addresses: lane l gets chain 4 batch + l *)
  + auto => &hr [#] hj0 _ hb0 hb1 hcha hw hj /=.                                                                                                                                                      (* one lane *)
    do 2! (split; 1: smt()).                                                                                                                                                                          (* the counters stay in range *)
    split.                                                                                                                                                                                            (* cha, then the addresses *)
    * rewrite w32_incS 1:/#.                                                                                                                                                                          (* cha + 1 does not overflow *)
      smt().                                                                                                                                                                                          (* so it is 4 batch + j + 1 *)
    move=> l hl'.                                                                                                                                                                                     (* lane l below j + 1 *)
    rewrite Array8.get_setE 1:/#.                                                                                                                                                                     (* as an if *)
    smt().                                                                                                                                                                                            (* the new lane, or an old one by the invariant *)
  auto => &hr [#] hb0 hb1 -> -> hwork hlt /=.                                                                                                                                                         (* the batch around the address loop *)
  have hlt' : to_uint batch{hr} < nb.                                                                                                                                                                 (* batch is below the count *)
  + move: hlt; rewrite W64.ultE W64.of_uintK modz_small 2://; smt().                                                                                                                                  (* as integers *)
  have hb32 : to_uint (truncateu32 batch{hr} `<<` W8.of_int 2) = 4 * to_uint batch{hr}.                                                                                                               (* the first chain of the batch *)
  + rewrite CircuitBindings.BSW32.BVA_shls_Top_CircuitBindings_BSW_W_t_Top_JWord_W8_t.bvshlsP.                                                                                                        (* a shift is a product *)
    rewrite to_uint_truncateu32 W8.of_uintK /=.                                                                                                                                                       (* of batch by 4 *)
    rewrite (modz_small (to_uint batch{hr})) 1:/# modz_small /#.                                                                                                                                      (* no overflow: batch < 17 *)
  have hoff : to_uint (batch{hr} * W64.of_int (4 * spx_n)) = to_uint batch{hr} * (4 * spx_n).                                                                                                         (* the byte offset of the batch *)
  + rewrite W64.to_uintM_small W64.of_uintK modz_small 1,3:/#.                                                                                                                                        (* no overflow ... *)
    case: hn => [|[|]] -> /=; smt().                                                                                                                                                                  (* ... for each n *)
    by [].                                                                                                                                                                                            (* the product itself *)
  have hb1' : to_uint (batch{hr} + W64.one) = to_uint batch{hr} + 1.                                                                                                                                  (* batch + 1 does not overflow *)
  + by rewrite W64.to_uintD_small W64.to_uint1 /#.                                                                                                                                                    (* batch < 17 *)
  split; 1: smt().                                                                                                                                                                                    (* the address loop invariant holds at entry *)
  move=> cha0 j0 w67_0 hj0 [#] hj00 hj04 _ _ _ hw.                                                                                                                                                    (* after the address loop *)
  split.                                                                                                                                                                                              (* the step loop invariant at entry, then at exit *)
  + do 3! (split; 1: smt()).                                                                                                                                                                          (* the counters, offset and chain addresses *)
    move=> c t hc ht.                                                                                                                                                                                 (* byte t of chain c *)
    rewrite hwork 1,2://.                                                                                                                                                                             (* by the batch invariant *)
    smt().                                                                                                                                                                                            (* the chains of this batch took 0 = pos steps *)
  move=> pos0 w67_1 work0 hpos [#] _ _ _ hp1 _ _ hwork0.                                                                                                                                              (* after the steps *)
  have hp15 : to_uint pos0 = 15.                                                                                                                                                                      (* all w - 1 steps *)
  + move: hpos; rewrite W32.ultE W32.of_uintK /=; smt().                                                                                                                                              (* as integers *)
  rewrite hb1'.                                                                                                                                                                                       (* batch + 1, as an integer *)
  split; 1: smt().                                                                                                                                                                                    (* the batch counter stays in range *)
  move=> c t hc ht.                                                                                                                                                                                   (* byte t of chain c *)
  rewrite hwork0 1,2://.                                                                                                                                                                              (* by the step invariant *)
  smt().                                                                                                                                                                                              (* chains below 4(batch + 1) took 15 steps *)
wp.                                                                                                                                                                                                   (* batch <- 0 *)
ecall (Adrs.adrs_clone_correct adrs).                                                                                                                                                                 (* the ADRS copy is ADRS (AdrsT) *)
ecall (Hash.copy_nbytes_correct pkseed).                                                                                                                                                              (* the PK.seed copy is PK.seed (HashT) *)
wp.                                                                                                                                                                                                   (* the padding bounds *)
while (chains = _ch /\ pkseed = _ps /\ adrs = _a /\ wots_sig %/ 8 <= i <= inc /\ inc = (spx_len + 3) %/ 4 * 4 * spx_n %/ 8
  /\ forall k, 0 <= k < 8 * i => work.[k] = if k < wots_sig then _ch.[k] else W8.zero).                                                                                                               (* the padding: zero bytes after the chains *)
- auto => &hr [#] -> -> -> hi0 hi1 -> hwork hi /=.                                                                                                                                                    (* one 64-bit word *)
  have hi8 : 8 * (i{hr} + 1) <= wots_lanes_bytes by smt().                                                                                                                                            (* the word is inside work *)
  split; 1: smt().                                                                                                                                                                                    (* the counter stays in range *)
  move=> k hk.                                                                                                                                                                                        (* byte k below 8(i + 1) *)
  rewrite Array_wots_lanes_bytes.initiE 1:/# /=.                                                                                                                                                      (* byte k of work *)
  rewrite WArray_wots_lanes_bytes.get8_set64E 1,2:/#.                                                                                                                                                 (* as an if on the written word *)
  case: (8 * i{hr} <= k < 8 * (i{hr} + 1)) => hk8 /=.                                                                                                                                                 (* inside the written word or not *)
  + rewrite W8u8.get_zero.                                                                                                                                                                            (* inside: a zero byte *)
    by rewrite (_ : !(k < wots_sig)) 1:/#.                                                                                                                                                            (* after the chains *)
  by rewrite /init8 /get8 WArray_wots_lanes_bytes.initiE 1:/# /= hwork 1:/#.                                                                                                                          (* outside: by the invariant *)
wp.                                                                                                                                                                                                   (* the copy bounds *)
while (chains = _ch /\ pkseed = _ps /\ adrs = _a /\ 0 <= i <= inc /\ inc = wots_sig %/ 8
  /\ forall k, 0 <= k < 8 * i => work.[k] = _ch.[k]).                                                                                                                                                 (* the copy in: bytes below 8i are copied *)
- auto => &hr [#] -> -> -> hi0 hi1 -> hwork hi /=.                                                                                                                                                    (* one 64-bit word *)
  have hi8 : 8 * (i{hr} + 1) <= wots_sig by smt().                                                                                                                                                    (* the word is inside the chains *)
  split; 1: smt().                                                                                                                                                                                    (* the counter stays in range *)
  move=> k hk.                                                                                                                                                                                        (* byte k below 8(i + 1) *)
  rewrite Array_wots_lanes_bytes.initiE 1:/# /=.                                                                                                                                                      (* byte k of work *)
  rewrite WArray_wots_lanes_bytes.get8_set64E 1,2:/#.                                                                                                                                                 (* as an if on the written word *)
  case: (8 * i{hr} <= k < 8 * (i{hr} + 1)) => hk8 /=.                                                                                                                                                 (* inside the written word or not *)
  + rewrite WArray_wots_sig.get64E W8u8.pack8bE 1:/# W8u8.Pack.initiE 1:/# /=.                                                                                                                        (* inside: byte k - 8i of the read word *)
    by rewrite /init8 WArray_wots_sig.initiE 1:/# /= /#.                                                                                                                                              (* which is byte k of the chains *)
  by rewrite /init8 /get8 WArray_wots_lanes_bytes.initiE 1:/# /= hwork 1:/#.                                                                                                                          (* outside: by the invariant *)
auto => &hr [#] -> -> -> /=.                                                                                                                                                                          (* the arguments *)
have hil : 8 * ((spx_len + 3) %/ 4 * 4 * spx_n %/ 8) = 4 * nb * spx_n.                                                                                                                                (* work is whole 64-bit words *)
- by rewrite hnb; case: hn => [|[|]] -> /#.                                                                                                                                                           (* n is a multiple of 8 *)
split; 1: smt().                                                                                                                                                                                      (* the copy-in invariant holds at entry *)
move=> i0 work0 hi [#] hi0 hi1 hcopy.                                                                                                                                                                 (* after the copy in *)
split.                                                                                                                                                                                                (* the padding invariant at entry, then at exit *)
- split; 1: smt().                                                                                                                                                                                    (* the counter *)
  move=> k hk.                                                                                                                                                                                        (* byte k of the chains *)
  by rewrite hcopy 1:/# (_ : k < wots_sig) 1:/#.                                                                                                                                                      (* was copied *)
move=> i1 work1 hi' [#] hi10 hi11 hpad ps -> a -> /=.                                                                                                                                                 (* after the padding and the copies *)
split.                                                                                                                                                                                                (* the batch invariant at entry, then at exit *)
- split; 1: smt().                                                                                                                                                                                    (* the counter *)
  move=> c t hc ht.                                                                                                                                                                                   (* byte t of chain c *)
  have hc0 : 0 <= c * spx_n by apply StdOrder.IntOrder.mulr_ge0; smt().                                                                                                                               (* the chain offset is nonnegative *)
  have hcn : (c + 1) * spx_n <= 4 * nb * spx_n.                                                                                                                                                       (* chain c fits in work *)
  + rewrite (_ : 4 * nb * spx_n = (nb * 4) * spx_n) 1:/#.                                                                                                                                             (* (c + 1) n <= 4 nb n *)
    apply StdOrder.IntOrder.ler_wpmul2r; smt().                                                                                                                                                       (* by c < 4 nb *)
  rewrite (_ : !(c < 0)) 1:/# /= chain0 /chain_in nth_mkseq 1:/# /=.                                                                                                                                  (* no step yet: the start value *)
  rewrite hpad 1:/#.                                                                                                                                                                                  (* by the padding invariant *)
  case: (c < spx_len) => hcl.                                                                                                                                                                         (* a chain or a padding chain *)
  + have : (c + 1) * spx_n <= spx_len * spx_n by apply StdOrder.IntOrder.ler_wpmul2r; smt().                                                                                                          (* a chain: inside the chains *)
    smt().                                                                                                                                                                                            (* its bytes *)
  have : spx_len * spx_n <= c * spx_n by apply StdOrder.IntOrder.ler_wpmul2r; smt().                                                                                                                  (* padding: after the chains *)
  smt().                                                                                                                                                                                              (* zero bytes *)
move=> batch0 work2 hb [#] hb0 hb1 hwork.                                                                                                                                                             (* after the batches *)
have hbn : to_uint batch0 = nb.                                                                                                                                                                       (* all nb batches are done *)
- move: hb; rewrite W64.ultE W64.of_uintK modz_small 2://; smt().                                                                                                                                     (* as integers *)
split.                                                                                                                                                                                                (* the copy-out invariant at entry, then at exit *)
- split; 1: smt().                                                                                                                                                                                    (* the counter *)
  split; 2: smt().                                                                                                                                                                                    (* nothing copied yet *)
  move=> c t hc ht.                                                                                                                                                                                   (* byte t of chain c *)
  by rewrite hwork 1,2:// hbn (_ : c < 4 * nb) 1:/#.                                                                                                                                                  (* took all 15 steps *)
move=> chains0 i2 hi2 [#] hi20 hi21 _ hcopy' c t hc ht.                                                                                                                                               (* after the copy out: byte t of chain c *)
have h0 : 0 <= c * spx_n by apply StdOrder.IntOrder.mulr_ge0; smt().                                                                                                                                  (* the chain offset is nonnegative *)
have h1 : (c + 1) * spx_n <= spx_len * spx_n by apply StdOrder.IntOrder.ler_wpmul2r; smt().                                                                                                           (* chain c fits in the chains *)
rewrite hcopy'; 1: smt().                                                                                                                                                                             (* the byte was copied from work *)
rewrite hwork 1,2:/# hbn.                                                                                                                                                                             (* where it is the chain byte *)
by rewrite (_ : c < 4 * nb) 1:/#.                                                                                                                                                                     (* after 15 steps *)
qed.

(* The same for the wrapper __wots_chains_x4. *)
lemma wots_chains_x4_wrap_correct (_ch : W8.t Array_wots_sig.t) (_ps : W8.t Array_spx_n.t) (_a : W32.t Array8.t) :
  hoare [ M.__wots_chains_x4 :
       chains = _ch /\ pkseed = _ps /\ adrs = _a
    ==>
       forall c t, 0 <= c < spx_len => 0 <= t < spx_n =>
         res.[c * spx_n + t]
         = nth W8.zero (chain R.p (chain_in _ch c) 0 15 (to_list _ps) (setChainAddress (adrs_of _a) c)) t ].
proof.
proc.                                              (* replace the procedure by its body *)
wp.                                                (* the copy of the result *)
by call (wots_chains_x4_correct _ch _ps _a); auto. (* the one call *)
qed.
(* ------------------------------------------------------------------ *)
(* Algorithm 6: wots_pkGen(SK.seed, PK.seed, ADRS): the WOTS+ public key,
   T_len of the len chain ends from the PRF-derived secret values.

   formosa-xmss: Correctness_WOTS.pkgen_correct (__wots_pkgen ~ WOTS.pkGen),
   with expand_seed_correct for the secret values and
   GenChainProof.gen_chain_correct for the chains. SLH-DSA has no L-tree:
   the end is one T_len call. *)

(* Termination: __wots_pkgen always terminates. *)
lemma wots_pkGen_terminates : islossless M.__wots_pkgen.
proof.
proc.               (* replace the procedure by its body *)
wp.                 (* the copies of the result *)
call wots_pkgen_ll. (* the one call terminates *)
by auto.            (* the copies of the arguments *)
qed.

(* Correctness: if __wots_pkgen terminates, its result is the one of the
   specification (partial correctness). *)
lemma wots_pkGen_correct (_sk_seed _pk_seed : bytes) (_a : adrs) :
  hoare [ M.__wots_pkgen :
       to_list skseed = _sk_seed
    /\ to_list pkseed = _pk_seed
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = wots_pkGen R.p _sk_seed _pk_seed _a ].
proof.
proc.                                                                                                                                    (* replace the procedure by its body *)
inline M.wots_pkgen.                                                                                                                     (* and the procedure it wraps *)
wp.                                                                                                                                      (* the copies of the result *)
ecall (Hash.T_len_correct (to_list pkseed0) (adrs_of adrs_key) (to_list chains)).                                                        (* line 13: T_len of the chain ends (HashT) *)
wp.                                                                                                                                      (* the msf *)
ecall (Adrs.setKeyPairAddress_correct (adrs_of adrs_key) (to_uint kpa)).                                                                 (* line 12: the key pair address (AdrsT) *)
ecall (Adrs.getKeyPairAddress_correct (adrs_of adrs0)).                                                                                  (* line 12: of ADRS (AdrsT) *)
ecall (Adrs.setTypeAndClear_correct (adrs_of adrs_key) 1).                                                                               (* line 11: type WOTS_PK (AdrsT) *)
wp.                                                                                                                                      (* the msf *)
ecall (wots_chains_x4_wrap_correct chains pkseed0 adrs0).                                                                                (* lines 7-8: the chains *)
wp.                                                                                                                                      (* the msf *)
ecall (wots_sk_x4_wrap_correct skseed0 pkseed0 adrs_key).                                                                                (* lines 5-6: the secret values *)
ecall (Adrs.setKeyPairAddress_correct (adrs_of adrs_key) (to_uint kpa)).                                                                 (* line 3: the key pair address (AdrsT) *)
ecall (Adrs.getKeyPairAddress_correct (adrs_of adrs0)).                                                                                  (* line 3: of ADRS (AdrsT) *)
ecall (Adrs.setTypeAndClear_correct (adrs_of adrs_key) 5).                                                                               (* line 2: type WOTS_PRF (AdrsT) *)
ecall (Adrs.adrs_clone_correct adrs0).                                                                                                   (* line 1: the copy of ADRS (AdrsT) *)
wp.                                                                                                                                      (* the copies of the arguments *)
skip.                                                                                                                                    (* no code left *)
move=> &hr [#] hsk hps ha /=.                                                                                                            (* the arguments *)
move=> _ -> ak5 hak5 kpa1 hkpa1 ak hak sk hsk' ch hch ak1 hak1 kpa2 hkpa2 ak' hak' pk hpk.                                               (* the results of the calls *)
rewrite hpk /wots_pkGen /=.                                                                                                              (* T_len against the specification's T_l *)
have hsz : size _a = 32 by rewrite -ha /= size_adrs_of.                                                                                  (* ADRS has 32 bytes *)
have hclr : forall (x : adrs) y k z, size x = 32 => setTypeAndClear (setKeyPairAddress (setTypeAndClear x y) k) z = setTypeAndClear x z. (* setTypeAndClear forgets an earlier type and key pair address *)
+ move=> x y k z hx.                                                                                                                     (* a 32-byte ADRS *)
  rewrite /setTypeAndClear /setKeyPairAddress.                                                                                           (* as slices *)
  congr; congr.                                                                                                                          (* the first 16 bytes *)
  have h16 : size (slice x 0 16) = 16 by rewrite size_slice /#.                                                                          (* 16 bytes kept *)
  have hT : size (slice x 0 16 ++ toByte y 4 ++ toByte 0 12) = 32 by rewrite !size_cat h16 size_toByte4 size_toByte12.                   (* the cleared ADRS *)
  have h20 : size (slice (slice x 0 16 ++ toByte y 4 ++ toByte 0 12) 0 20) = 20 by rewrite size_slice /#.                                (* its first 20 bytes *)
  rewrite slice_cat_l; 1: by rewrite !size_cat h20 size_toByte4.                                                                         (* the first 16 bytes are in the first 24 *)
  rewrite slice_cat_l; 1: by rewrite h20.                                                                                                (* and in the first 20 *)
  rewrite {1}/slice drop0 take_take //.                                                                                                  (* so in the cleared ADRS *)
  rewrite /slice drop0 -catA take_cat h16 /= take0 cats0.                                                                                (* where they are those of x *)
  by [].                                                                                                                                 (* the same *)
congr.                                                                                                                                   (* T_l of the same arguments *)
- by rewrite -hps.                                                                                                                       (* PK.seed *)
- by rewrite hak' hak1 hak hak5 hclr ?size_adrs_of // hkpa2 ha.                                                                          (* the public-key ADRS (lines 10-12) *)
have hl := spx_len_bounds.                                                                                                               (* 35 <= len <= 67 *)
have hn := Hash.spx_n_cases.                                                                                                             (* n is 16, 24 or 32 *)
have hlgw : R.p.`lgw = 4 by smt(p_family).                                                                                               (* lg_w = 4 in every parameter set *)
have hw : w R.p - 1 = 15 by rewrite /w hlgw.                                                                                             (* w - 1 = 15 *)
have hlen : len R.p = spx_len.                                                                                                           (* the spec's len is the model's *)
+ rewrite /len /spx_len.                                                                                                                 (* len_1 + len_2 *)
  have -> : len1 R.p = spx_len1 by rewrite /len1 /spx_len1 /spx_n /cdiv hlgw; smt(p_family).                                             (* len_1 is the model's spx_len1 *)
  by rewrite /len2; smt(p_family Validate_Params.gen_len2_16 Validate_Params.gen_len2_24 Validate_Params.gen_len2_32).                   (* len_2 = 3 (Validate_Params) *)
rewrite hw hlen.                                                                                                                         (* as the model's constants *)
have hsizeP : forall ps s a, size (PRF R.p ps s a) = spx_n.                                                                              (* PRF gives n bytes *)
+ by move=> ps s a; rewrite /PRF Hash.p_shake /= FIPS202_Bytes.size_shake256 /#.                                                         (* SHAKE256 to 8n bits *)
have hsizeC : forall x ps a, size a = 32 => size (chain R.p x 0 15 ps a) = spx_n.                                                        (* a chain end has n bytes *)
+ move=> x ps a ha'.                                                                                                                     (* a 32-byte ADRS *)
  rewrite (_ : 15 = 14 + 1) // chain_step //.                                                                                            (* the last step is an F *)
  by rewrite /F Hash.p_shake /= FIPS202_Bytes.size_shake256 /#.                                                                          (* SHAKE256 to 8n bits *)
have hws : wots_sig = spx_len * spx_n by rewrite /wots_sig.                                                                              (* the size of the chains *)
apply (eq_from_nth W8.zero).                                                                                                             (* the chain ends, byte by byte *)
- rewrite Array_wots_sig.size_to_list (EclibExtra.size_flatten' spx_n).                                                                  (* len n bytes on both sides *)
  + move=> x /mapP [c [_ ->]] /=.                                                                                                        (* each chain end *)
    by rewrite hsizeC 1:size_setChainAddress.                                                                                            (* has n bytes *)
  by rewrite size_map size_range /#.                                                                                                     (* and there are len of them *)
move=> i; rewrite Array_wots_sig.size_to_list => hi.                                                                                     (* byte i *)
pose c := i %/ spx_n.                                                                                                                    (* of chain i / n *)
pose t := i %% spx_n.                                                                                                                    (* at i mod n *)
have hct : i = spx_n * c + t by rewrite /c /t; smt(divz_eq).                                                                             (* i = n c + t *)
have hc : 0 <= c < spx_len.                                                                                                              (* c is a chain *)
+ rewrite /c; split; 1: smt(divz_ge0).                                                                                                   (* c >= 0 *)
  by move=> _; rewrite ltz_divLR /#.                                                                                                     (* c < len, as i < len n *)
have ht : 0 <= t < spx_n by rewrite /t; smt(modz_ge0 ltz_pmod).                                                                          (* t is a byte of it *)
rewrite (BitEncoding.BitChunking.nth_flatten W8.zero spx_n).                                                                             (* byte t of chain end c *)
- apply/List.allP => x /mapP [c' [_ ->]] /=.                                                                                             (* each chain end *)
  by rewrite hsizeC 1:size_setChainAddress.                                                                                              (* has n bytes *)
rewrite -/c -/t.                                                                                                                         (* as c and t *)
rewrite (nth_map 0) /=; last first.                                                                                                      (* byte i of the result *)
rewrite nth_iota 1:/# /=.                                                                                                                (* is ch.[i] *)
rewrite (nth_map 0) /=; last first.                                                                                                      (* chain end c of the specification *)
rewrite nth_range 1:/# /=.                                                                                                               (* for chain c *)
rewrite hct (mulzC spx_n) hch 1,2://.                                                                                                    (* byte t of chain end c of the model (wots_chains_x4) *)
rewrite -hps -ha /=.                                                                                                                     (* PK.seed and ADRS *)
congr; congr.                                                                                                                            (* the same chain, from the same secret value *)
apply (eq_from_nth W8.zero).                                                                                                             (* the secret values, byte by byte *)
- by rewrite /chain_in size_mkseq hsizeP /#.                                                                                             (* n bytes each *)
move=> k; rewrite /chain_in size_mkseq => hk.                                                                                            (* byte k *)
rewrite nth_mkseq 1:/# /= (_ : c < spx_len) 1:/# /= hsk' 1,2:/#.                                                                         (* byte k of secret value c (wots_sk_x4) *)
rewrite hsk.                                                                                                                             (* SK.seed *)
congr.                                                                                                                                   (* the same PRF *)
congr.                                                                                                                                   (* on the same ADRS *)
rewrite adrs_of_chain_hash W32.to_uint0 W32.of_uintK modz_small 1:/#.                                                                    (* chain address c, hash address 0 (AdrsProps) *)
rewrite hak hak5 hkpa1 /WOTS_PRF.                                                                                                        (* of the secret-key ADRS (lines 1-3) *)
by rewrite keyed_hash0 1:size_adrs_of.                                                                                                   (* whose hash address is already 0 *)
- by rewrite size_range /#.                                                                                                              (* c is in the range *)
- by rewrite size_iota /#.                                                                                                               (* i is in the range *)
qed.

(* Completeness: __wots_pkgen always terminates, with the result of the
   specification (total correctness: wots_pkGen_terminates and
   wots_pkGen_correct together). *)
lemma wots_pkGen_complete (_sk_seed _pk_seed : bytes) (_a : adrs) :
  phoare [ M.__wots_pkgen :
       to_list skseed = _sk_seed
    /\ to_list pkseed = _pk_seed
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = wots_pkGen R.p _sk_seed _pk_seed _a ] = 1%r.
proof. by conseq wots_pkGen_terminates (wots_pkGen_correct _sk_seed _pk_seed _a). qed.

(* ------------------------------------------------------------------ *)
(* The refill loop of the chains: do-while (act <> 0) over rounds of the
   4 lanes, each lane taking one step of its chain or, at its stop, the
   next chain of the queue. The measure is the steps left in the lanes
   (lrem) and in the queue (qrem); a round lowers it by the number of
   busy lanes, which is act, nonzero while the loop runs. *)
lemma wots_chains_refill_x4_ll : islossless M.wots_chains_refill_x4.
proof.
proc.                                                                                                               (* the procedure body *)
have hl := spx_len_bounds.                                                                                          (* 35 <= len <= 67 *)
have hwl : wots_lanes = spx_len + 1.                                                                                (* the queue has len + 1 slots *)
- have := Hash.spx_n_cases.                                                                                         (* n is 16, 24 or 32 *)
  rewrite /wots_lanes /spx_len /spx_len1.                                                                           (* the sizes *)
  smt().                                                                                                            (* by cases *)
while (true) (inc - i).                                                                                             (* the copy-out loop *)
- by move=> z; auto => /#.                                                                                          (* counts up to inc *)
wp.                                                                                                                 (* the last writes *)
while (to_uint q_s <= to_uint nq_s <= spx_len
    /\ queue.[to_uint nq_s] = W32.of_int spx_len
    /\ st.[spx_len] = W32.zero /\ en.[spx_len] = W32.zero
    /\ (forall k, to_uint q_s <= k < to_uint nq_s =>
          to_uint st.[to_uint queue.[k]] < to_uint en.[to_uint queue.[k]])
    /\ to_uint act = bcnt (fun k => lpos.[k]) (fun k => lstop.[k]) 4)
  (lrem (fun k => lpos.[k]) (fun k => lstop.[k]) 4
   + qrem (fun k => queue.[k]) (fun k => st.[k]) (fun k => en.[k]) (to_uint q_s) (to_uint nq_s)).                   (* the rounds: steps left drop by act *)
- move=> z.                                                                                                         (* the steps left before the round *)
  wp.                                                                                                               (* the end of the round *)
  exists* lpos, lstop, q_s.                                                                                         (* the lanes and the queue head ... *)
  elim* => lp0 ls0 qs0.                                                                                             (* ... before the round *)
  while (0 <= j <= 4 /\ nq = nq_s /\ q_s = qs0 /\ one = W32.one
      /\ to_uint qs0 <= to_uint q <= to_uint nq_s /\ to_uint nq_s <= spx_len
      /\ queue.[to_uint nq_s] = W32.of_int spx_len
      /\ st.[spx_len] = W32.zero /\ en.[spx_len] = W32.zero
      /\ (forall k, to_uint qs0 <= k < to_uint nq_s =>
            to_uint st.[to_uint queue.[k]] < to_uint en.[to_uint queue.[k]])
      /\ (forall k, j <= k < 4 => lpos.[k] = lp0.[k] /\ lstop.[k] = ls0.[k])
      /\ to_uint act = bcnt (fun k => lpos.[k]) (fun k => lstop.[k]) j /\ to_uint act <= j
      /\ lrem (fun k => lpos.[k]) (fun k => lstop.[k]) 4
         + qrem (fun k => queue.[k]) (fun k => st.[k]) (fun k => en.[k]) (to_uint q) (to_uint nq_s)
         + bcnt (fun k => lp0.[k]) (fun k => ls0.[k]) j = z
      /\ 1 <= bcnt (fun k => lp0.[k]) (fun k => ls0.[k]) 4)
    (4 - j).                                                                                                        (* the lanes of the round *)
  + move=> z0.                                                                                                      (* lanes left *)
    wp.                                                                                                             (* the lane updates *)
    while (true) (inc - w).                                                                                         (* the copy-in loop *)
    * by move=> z1; auto => /#.                                                                                     (* counts up to inc *)
    wp.                                                                                                             (* the queue head *)
    while (true) (inc - w).                                                                                         (* the copy-out loop *)
    * by move=> z1; auto => /#.                                                                                     (* counts up to inc *)
    auto => &hr [#] hj0 hj1 hnq hqs hone hq0 hq1 hns hqn hst hen hpos hlan hact hact4 hsum hb1 hj4 hz0 /=.          (* the lane body *)
    move=> w0.                                                                                                      (* first copy loop *)
    split; 1: smt().                                                                                                (* it exits *)
    move=> _ w1.                                                                                                    (* second copy loop *)
    split; 1: smt().                                                                                                (* it exits *)
    move=> _.                                                                                                       (* the lane step *)
    have hjr : 0 <= j{hr} < 4 by smt().                                                                             (* j is a lane *)
    have [hlp hls] := hlan j{hr} _; 1: smt().                                                                       (* lane j is as before the round *)
    rewrite /SLH64.protect_32 hone hnq /= !to_uint_zeroextu64 !neq01 and01.                                         (* the flags as conditions *)
    rewrite !(get_set4 _ j{hr}) //.                                                                                 (* the lanes as functions *)
    rewrite /SLH64.protect_32 /=.                                                                                   (* the queue head unprotected *)
    pose LP := "_.[_]" lpos{hr}.                                                                                    (* the lane positions ... *)
    pose LS := "_.[_]" lstop{hr}.                                                                                   (* ... and stops *)
    pose QU := "_.[_]" queue{hr}.                                                                                   (* the queue ... *)
    pose ST := "_.[_]" st{hr}.                                                                                      (* ... with the chain starts ... *)
    pose EN := "_.[_]" en{hr}.                                                                                      (* ... and stops *)
    rewrite -/(adv LP LS j{hr}) -/(fin LP LS j{hr}) -/(nhead LP LS q{hr} nq_s{hr} j{hr}).                           (* the step, at its stop, the new head *)
    rewrite -/(nposj LP LS QU ST q{hr} j{hr}) -/(nstopj LP LS QU EN q{hr} j{hr}).                                   (* lane j's new pos and stop *)
    rewrite -/(npos LP LS QU ST q{hr} j{hr}) -/(nstop LP LS QU EN q{hr} j{hr}).                                     (* the new lanes *)
    have hqok : qok QU ST EN qs0 nq_s{hr}.                                                                          (* the queue is well formed *)
    - rewrite /qok /QU /ST /EN hqn W32.of_uintK modz_small 1:/# hst hen /=.                                         (* the dummy chain is 0 and 0 *)
      split; 1: smt().                                                                                              (* nq is small *)
      exact hpos.                                                                                                   (* queued chains have steps *)
    move: hact hsum; rewrite -/LP -/LS -/QU -/ST -/EN => hact hsum.                                                 (* the counts in the same terms *)
    have c1 := nhead_bounds LP LS qs0 q{hr} nq_s{hr} j{hr} _ _; 1,2: smt().                                         (* the new head is in range *)
    have c2 := act_step LP LS QU ST EN q{hr} act{hr} j{hr} _ hact _; 1,2: smt().                                    (* act counts lanes 0 .. j *)
    have c3 := bcnt_le (npos LP LS QU ST q{hr} j{hr}) (nstop LP LS QU EN q{hr} j{hr}) (j{hr} + 1) _; 1: smt().      (* at most j + 1 of them *)
    have c4 := steps_lane LP LS QU ST EN qs0 q{hr} nq_s{hr} 4 j{hr} _ hqok _; 1,2: smt().                           (* the steps left drop by lane j's step *)
    have c5 := bcntS ("_.[_]" lp0) ("_.[_]" ls0) j{hr} _; 1: smt().                                                 (* the round's busy count, one lane on *)
    have hb : busy ("_.[_]" lp0) ("_.[_]" ls0) j{hr} = busy LP LS j{hr} by rewrite /busy /LP /LS hlp hls.           (* lane j is as before the round *)
    move: c4; rewrite /steps => c4.                                                                                 (* the measure as sums *)
    do! split; try done.                                                                                            (* most of the invariant *)
    - smt().                                                                                                        (* 0 <= j + 1 *)
    - smt().                                                                                                        (* j + 1 <= 4 *)
    - smt().                                                                                                        (* q0 <= the new head *)
    - smt().                                                                                                        (* the new head <= nq *)
    - move=> k hk.                                                                                                  (* the lanes after j ... *)
      rewrite (_ : k <> j{hr}) 1:/# /=.                                                                             (* ... are unchanged ... *)
      apply hlan.                                                                                                   (* ... so still as before *)
      smt().                                                                                                        (* the round *)
    - smt().                                                                                                        (* act <= j + 1 *)
    - smt().                                                                                                        (* the total is unchanged *)
    smt().                                                                                                          (* fewer lanes left *)
  wp.                                                                                                               (* the hash of the round *)
  call Hash.thash_x4_io_ll.                                                                                         (* the 4-way hash terminates *)
  while (true) (4 - j).                                                                                             (* the address loop *)
  + by move=> z1; auto => /#.                                                                                       (* counts up to 4 *)
  auto => &hr [#] <- <- <- hq hn hqn hst hen hpos hact hne hz /=.                                                   (* the round from the invariant *)
  have hb0 : bcnt (fun k => lpos{hr}.[k]) (fun k => lstop{hr}.[k]) 0 = 0.                                           (* no lanes counted yet *)
  + by rewrite /bcnt StdBigop.Bigint.BIA.big_geq.                                                                   (* empty sum *)
  have hact0 : to_uint act{hr} <> 0.                                                                                (* the loop runs: act <> 0 *)
  + apply/negP => h.                                                                                                (* else act = 0 *)
    by apply hne; apply W32.to_uint_eq; rewrite h W32.to_uint0.                                                     (* contradiction *)
  move=> j0.                                                                                                        (* the address loop *)
  split; 1: smt().                                                                                                  (* it exits *)
  move=> _.                                                                                                         (* the lane loop *)
  split.                                                                                                            (* its invariant holds at j = 0 *)
  + have hb00 : bcnt ("_.[_]" lp0) ("_.[_]" ls0) 0 = 0.                                                             (* no lanes counted yet *)
    * by rewrite /bcnt StdBigop.Bigint.BIA.big_geq.                                                                 (* empty sum *)
    rewrite hb00 /=.                                                                                                (* the sum is the steps left *)
    do! split => //.                                                                                                (* the facts carried over *)
    case: (W32.to_uint_cmp act{hr}) => /= ha0 _.                                                                    (* act is a 32-bit value *)
    rewrite -hact.                                                                                                  (* some lane is busy: *)
    smt().                                                                                                          (* act <> 0 *)
  move=> act0 j1 lpos0 lstop0 q0.                                                                                   (* after the lane loop *)
  split; 1: smt().                                                                                                  (* it exits *)
  move=> hj1 [#] hj0 hj4 hq0 hq1 _ _ _ _ _ _ hact1 _ hsum hb1.                                                      (* its invariant *)
  have hj : j1 = 4 by smt().                                                                                        (* all 4 lanes done *)
  move: hact1 hsum; rewrite hj => hact1 hsum.                                                                       (* at j = 4 *)
  rewrite /SLH64.protect_32 hact1 hqn hst hen /=.                                                                   (* the outer invariant *)
  do! split => //.                                                                                                  (* the facts carried over *)
  - smt().                                                                                                          (* q_s <= q *)
  smt().                                                                                                            (* the steps left dropped by the busy count >= 1 *)
conseq (_ : true ==> to_uint q_s <= to_uint nq_s <= spx_len
    /\ queue.[to_uint nq_s] = W32.of_int spx_len
    /\ st.[spx_len] = W32.zero /\ en.[spx_len] = W32.zero
    /\ (forall k, to_uint q_s <= k < to_uint nq_s =>
          to_uint st.[to_uint queue.[k]] < to_uint en.[to_uint queue.[k]])
    /\ to_uint act = bcnt (fun k => lpos.[k]) (fun k => lstop.[k]) 4).                                              (* the setup establishes the invariant *)
- move=> _ _ act0 en0 lpos0 lstop0 nq_s0 q_s0 queue0 st0.                                                           (* the state after the setup *)
  split; 1: by case.                                                                                                (* the invariant *)
  move=> hI.                                                                                                        (* from the invariant *)
  split; 1: exact hI.                                                                                               (* the invariant *)
  move=> act1 lpos1 lstop1 q_s1.                                                                                    (* at the exit *)
  split.                                                                                                            (* no steps left means act = 0 *)
  + move=> [#] _ _ _ _ _ hq hact hv.                                                                                (* the invariant and measure <= 0 *)
    have := bcnt_le_lrem (fun k => lpos1.[k]) (fun k => lstop1.[k]) 4.                                              (* busy count <= lane steps *)
    have := qrem_ge0 (fun k => queue0.[k]) (fun k => st0.[k]) (fun k => en0.[k]) (to_uint q_s1) (to_uint nq_s0) hq. (* queue steps >= 0 *)
    move=> hq0 hb.                                                                                                  (* the bounds *)
    apply W32.to_uint_eq.                                                                                           (* as integers *)
    rewrite W32.to_uint0.                                                                                           (* act = 0 *)
    smt(bcnt_le_lrem lrem_ge0 W32.to_uint_cmp).                                                                     (* the busy count is 0 *)
  by move=> _ _ i0; smt().                                                                                          (* the copy-out loop exits *)
wp.                                                                                                                 (* the last writes *)
while (0 <= j <= 4 /\ nq = nq_s /\ q_s = W32.zero /\ one = W32.one
    /\ to_uint q <= to_uint nq_s /\ to_uint nq_s <= spx_len
    /\ queue.[to_uint nq_s] = W32.of_int spx_len
    /\ st.[spx_len] = W32.zero /\ en.[spx_len] = W32.zero
    /\ (forall k, 0 <= k < to_uint nq_s =>
          to_uint st.[to_uint queue.[k]] < to_uint en.[to_uint queue.[k]])
    /\ (forall k, j <= k < 4 => lpos.[k] = W32.zero /\ lstop.[k] = W32.zero)
    /\ to_uint act = bcnt (fun k => lpos.[k]) (fun k => lstop.[k]) j /\ to_uint act <= j)
  (4 - j).                                                                                                          (* the first round: the lanes start idle *)
+ move=> z0.                                                                                                        (* lanes left *)
  wp.                                                                                                               (* the lane updates *)
  while (true) (inc - w).                                                                                           (* the copy-in loop *)
  * by move=> z1; auto => /#.                                                                                       (* counts up to inc *)
  wp.                                                                                                               (* the queue head *)
  while (true) (inc - w).                                                                                           (* the copy-out loop *)
  * by move=> z1; auto => /#.                                                                                       (* counts up to inc *)
  auto => &hr [#] hj0 hj1 hnq hqs hone hq1 hns hqn hst hen hpos hlan hact hact4 hj4 hz0 /=.                         (* the lane body *)
  move=> w0.                                                                                                        (* first copy loop *)
  split; 1: smt().                                                                                                  (* it exits *)
  move=> _ w1.                                                                                                      (* second copy loop *)
  split; 1: smt().                                                                                                  (* it exits *)
  move=> _.                                                                                                         (* the lane step *)
  have hjr : 0 <= j{hr} < 4 by smt().                                                                               (* j is a lane *)
  have [hlp hls] := hlan j{hr} _; 1: smt().                                                                         (* lane j is idle *)
  rewrite /SLH64.protect_32 hone hnq /= !to_uint_zeroextu64 !neq01 and01.                                           (* the flags as conditions *)
  rewrite !(get_set4 _ j{hr}) //.                                                                                   (* the lanes as functions *)
  rewrite /SLH64.protect_32 /=.                                                                                     (* the queue head unprotected *)
  pose LP := "_.[_]" lpos{hr}.                                                                                      (* the lane positions ... *)
  pose LS := "_.[_]" lstop{hr}.                                                                                     (* ... and stops *)
  pose QU := "_.[_]" queue{hr}.                                                                                     (* the queue ... *)
  pose ST := "_.[_]" st{hr}.                                                                                        (* ... with the chain starts ... *)
  pose EN := "_.[_]" en{hr}.                                                                                        (* ... and stops *)
  rewrite -/(adv LP LS j{hr}) -/(fin LP LS j{hr}) -/(nhead LP LS q{hr} nq_s{hr} j{hr}).                             (* the step, at its stop, the new head *)
  rewrite -/(nposj LP LS QU ST q{hr} j{hr}) -/(nstopj LP LS QU EN q{hr} j{hr}).                                     (* lane j's new pos and stop *)
  rewrite -/(npos LP LS QU ST q{hr} j{hr}) -/(nstop LP LS QU EN q{hr} j{hr}).                                       (* the new lanes *)
  move: hact; rewrite -/LP -/LS => hact.                                                                            (* the count in the same terms *)
  have c1 := nhead_bounds LP LS W32.zero q{hr} nq_s{hr} j{hr} _ _; 1,2: smt(W32.to_uint0 W32.to_uint_cmp).          (* the new head is in range *)
  have c2 := act_step LP LS QU ST EN q{hr} act{hr} j{hr} _ hact _; 1,2: smt().                                      (* act counts lanes 0 .. j *)
  have c3 := bcnt_le (npos LP LS QU ST q{hr} j{hr}) (nstop LP LS QU EN q{hr} j{hr}) (j{hr} + 1) _; 1: smt().        (* at most j + 1 of them *)
  do! split; try done.                                                                                              (* most of the invariant *)
  - smt().                                                                                                          (* 0 <= j + 1 *)
  - smt().                                                                                                          (* j + 1 <= 4 *)
  - smt().                                                                                                          (* the new head <= nq *)
  - move=> k hk.                                                                                                    (* the lanes after j ... *)
    rewrite (_ : k <> j{hr}) 1:/# /=.                                                                               (* ... are unchanged ... *)
    apply hlan.                                                                                                     (* ... so still idle *)
    smt().                                                                                                          (* the round *)
  - smt().                                                                                                          (* act <= j + 1 *)
  smt().                                                                                                            (* fewer lanes left *)
wp.                                                                                                                 (* the queue head and act *)
call Adrs.adrs_clone_ll.                                                                                            (* the address copy terminates *)
call Hash.copy_nbytes_ll.                                                                                           (* the seed copy terminates *)
wp.                                                                                                                 (* the lane setup *)
while (0 <= j <= 4 /\ forall k, 0 <= k < j => lpos.[k] = W32.zero /\ lstop.[k] = W32.zero) (4 - j).                 (* the lanes start idle *)
+ move=> z0.                                                                                                        (* lanes left *)
  wp.                                                                                                               (* the lane writes *)
  while (true) (inc - w).                                                                                           (* the clearing loop *)
  * by move=> z1; auto => /#.                                                                                       (* counts up to inc *)
  auto => &hr [#] hj0 hj1 hlan hj4 hz0 w0.                                                                          (* the lane body *)
  move=> w1.                                                                                                        (* the clearing loop *)
  split; 1: smt().                                                                                                  (* it exits *)
  move=> _.                                                                                                         (* lane j set idle *)
  do! split; 1,2,4: smt().                                                                                          (* bounds and fewer lanes left *)
  move=> k hk.                                                                                                      (* lanes 0 .. j ... *)
  rewrite !Array4.get_set_if.                                                                                       (* ... after the writes ... *)
  smt().                                                                                                            (* ... are idle *)
wp.                                                                                                                 (* the queue setup *)
while (true) (inc - i).                                                                                             (* the zero-fill loop *)
+ by move=> z; auto => /#.                                                                                          (* counts up to inc *)
wp.                                                                                                                 (* the copy-in *)
while (true) (inc - i).                                                                                             (* the copy-in loop *)
+ by move=> z; auto => /#.                                                                                          (* counts up to inc *)
wp.                                                                                                                 (* the queue end *)
while (0 <= i <= spx_len /\ ms = W64.zero /\ one = W32.one /\ to_uint nq <= i
    /\ (forall k, 0 <= k < to_uint nq =>
          to_uint queue.[k] < i
          /\ to_uint st.[to_uint queue.[k]] < to_uint en.[to_uint queue.[k]]))
  (spx_len - i).                                                                                                    (* the queue fill: chains with steps *)
+ move=> z.                                                                                                         (* chains left *)
  auto => &hr [#] hi0 hi1 hms hone hnq hq hi hz /=.                                                                 (* the fill body *)
  rewrite /SLH64.protect_32 hone to_uint_zeroextu64 W32.ultE.                                                       (* the flag as a condition *)
  have hnqb : to_uint nq{hr} < wots_lanes by smt().                                                                 (* nq is a queue slot *)
  have hib : i{hr} < wots_lanes by smt().                                                                           (* and so is i *)
  split; 2: smt().                                                                                                  (* fewer chains left *)
  do! split; 1,2: smt().                                                                                            (* i stays in bounds *)
  - exact hms.                                                                                                      (* ms is 0 *)
  - case: (to_uint start{hr}.[i{hr}] < to_uint stop{hr}.[i{hr}]) => hb /=.                                          (* chain i has steps or not *)
    + rewrite w32_incS 1:/#.                                                                                        (* it has: nq + 1 *)
      smt().                                                                                                        (* <= i + 1 *)
    smt().                                                                                                          (* it has not: nq <= i + 1 *)
  - move=> k hk.                                                                                                    (* the queued chains *)
    have hnq1 : to_uint (nq{hr} + if to_uint start{hr}.[i{hr}] < to_uint stop{hr}.[i{hr}] then W32.one else W32.zero)
              = to_uint nq{hr} + b2i (to_uint start{hr}.[i{hr}] < to_uint stop{hr}.[i{hr}]).                        (* the new nq *)
    + case: (to_uint start{hr}.[i{hr}] < to_uint stop{hr}.[i{hr}]) => hb.                                           (* chain i has steps or not *)
      * by rewrite w32_incS 1:/#.                                                                                   (* nq + 1 *)
      by rewrite w32_add0 /b2i.                                                                                     (* nq *)
    move: hk; rewrite hnq1 => hk.                                                                                   (* k below the new nq *)
    rewrite !Array_wots_lanes.get_set_if.                                                                           (* the writes *)
    case: (k = to_uint nq{hr}) => hkn.                                                                              (* the new chain or an old one *)
    + have hb : to_uint start{hr}.[i{hr}] < to_uint stop{hr}.[i{hr}] by smt().                                      (* the new one has steps *)
      have -> /= : 0 <= to_uint nq{hr} < wots_lanes by smt(W32.to_uint_cmp).                                        (* the write lands *)
      rewrite W32.of_uintK modz_small 1:/# /=.                                                                      (* it is chain i *)
      smt().                                                                                                        (* below i + 1, with start < stop *)
    have [hq1 hq2] := hq k _; 1: smt().                                                                             (* an old one: below i, with steps *)
    smt().                                                                                                          (* untouched by the writes at i *)
wp.                                                                                                                 (* the counters *)
while (true) (inc - i).                                                                                             (* the queue init loop *)
+ by move=> z; auto => /#.                                                                                          (* counts up to inc *)
auto => /=.                                                                                                         (* the start *)
move=> i0.                                                                                                          (* the queue init loop *)
split; 1: smt().                                                                                                    (* it exits *)
move=> _.                                                                                                           (* the fill loop *)
split; 1: smt().                                                                                                    (* its invariant holds at 0 *)
move=> en0 i1 nq0 queue0 st0.                                                                                       (* after the fill loop *)
split; 1: smt().                                                                                                    (* it exits *)
move=> hi1 [#] hi0 hi1' hnq hq i2.                                                                                  (* its invariant *)
split; 1: smt().                                                                                                    (* the copy-in loop exits *)
move=> _ i3.                                                                                                        (* the zero-fill loop *)
split; 1: smt().                                                                                                    (* it exits *)
move=> _.                                                                                                           (* the lane setup *)
split; 1: smt().                                                                                                    (* its invariant holds at 0 *)
move=> j0 lp0 ls0.                                                                                                  (* after the lane setup *)
split; 1: smt().                                                                                                    (* it exits *)
move=> hj [#] hj0 hj1 hlan.                                                                                         (* its invariant *)
have hnqb : to_uint nq0 < wots_lanes by smt().                                                                      (* nq is a queue slot *)
have hset : queue0.[to_uint nq0 <- W32.of_int spx_len].[to_uint nq0] = W32.of_int spx_len.                          (* the dummy chain ends the queue *)
+ by rewrite Array_wots_lanes.get_set_if /=; smt(W32.to_uint_cmp).                                                  (* the write lands *)
have hqk : forall k, 0 <= k < to_uint nq0 =>
    to_uint st0.[spx_len <- W32.zero].[to_uint queue0.[to_uint nq0 <- W32.of_int spx_len].[k]]
    < to_uint en0.[spx_len <- W32.zero].[to_uint queue0.[to_uint nq0 <- W32.of_int spx_len].[k]].                   (* queued chains still have steps *)
+ move=> k hk.                                                                                                      (* a queued chain *)
  have [hk1 hk2] := hq k hk.                                                                                        (* below len, with steps *)
  rewrite !Array_wots_lanes.get_set_if (_ : k <> to_uint nq0) 1:/# /=.                                              (* untouched by the writes *)
  smt().                                                                                                            (* at len *)
have hst : st0.[spx_len <- W32.zero].[spx_len] = W32.zero.                                                          (* the dummy chain starts at 0 *)
+ by rewrite Array_wots_lanes.get_set_if /= /#.                                                                     (* the write lands *)
have hen : en0.[spx_len <- W32.zero].[spx_len] = W32.zero.                                                          (* and stops at 0 *)
+ by rewrite Array_wots_lanes.get_set_if /= /#.                                                                     (* the write lands *)
rewrite /SLH64.protect_32 to_uint_zeroextu64 hset hst hen /=.                                                       (* the queue facts *)
split.                                                                                                              (* the first round's invariant at j = 0 *)
+ do! split => //; 1,2: smt(W32.to_uint_cmp).                                                                       (* the facts *)
  - smt().                                                                                                          (* all lanes idle *)
  by rewrite /bcnt StdBigop.Bigint.BIA.big_geq.                                                                     (* no lanes counted *)
move=> act j lpos lstop q.                                                                                          (* after the first round *)
split; 1: smt().                                                                                                    (* it exits *)
move=> hj4 [#] hj0' hj1' hq0 hns hqk' hlz hact hact4.                                                               (* its invariant *)
have hj' : j = 4 by smt().                                                                                          (* all 4 lanes done *)
rewrite -hj'.                                                                                                       (* at j = 4 *)
do! split => //.                                                                                                    (* the facts *)
smt(W32.to_uint_cmp).                                                                                               (* the queued chains from q *)
qed.

(* The wrapper of the refill loop. *)
lemma wots_chains_refill_x4_wrap_ll : islossless M.__wots_chains_refill_x4.
proof.
proc.                          (* replace the procedure by its body *)
wp.                            (* the copies of the result *)
call wots_chains_refill_x4_ll. (* the one call terminates *)
by auto.                       (* the copies of the arguments *)
qed.

(* The body of __wots_sign. *)
lemma wots_sign_ll : islossless M.wots_sign.
proof.
proc.                                   (* replace the procedure by its body *)
wp.                                     (* the end *)
call wots_chains_refill_x4_wrap_ll.     (* the chains terminate *)
while (true) (spx_len - j).             (* the start positions *)
- by move=> z; auto => /#.              (* counts up to len *)
wp.                                     (* the counters *)
call wots_sk_x4_wrap_ll.                (* the secret values terminate *)
call Adrs.setKeyPairAddress_terminates. (* setKeyPairAddress terminates (AdrsT) *)
call Adrs.getKeyPairAddress_terminates. (* getKeyPairAddress terminates (AdrsT) *)
call Adrs.setTypeAndClear_terminates.   (* setTypeAndClear terminates (AdrsT) *)
call Adrs.adrs_clone_ll.                (* the copy of ADRS terminates (AdrsT) *)
call Enc.wots_digits_terminates.        (* the digits terminate (EncodingT) *)
by auto => /#.                          (* the rest are assignments *)
qed.

(* The body of __wots_pkfromsig. *)
lemma wots_pkfromsig_ll : islossless M.wots_pkfromsig.
proof.
proc.                                   (* replace the procedure by its body *)
wp.                                     (* the end *)
call Hash.T_len_terminates.             (* T_len terminates (HashT) *)
wp.                                     (* the public-key ADRS *)
call Adrs.setKeyPairAddress_terminates. (* setKeyPairAddress terminates (AdrsT) *)
call Adrs.getKeyPairAddress_terminates. (* getKeyPairAddress terminates (AdrsT) *)
call Adrs.setTypeAndClear_terminates.   (* setTypeAndClear terminates (AdrsT) *)
call Adrs.adrs_clone_ll.                (* the copy of ADRS terminates (AdrsT) *)
wp.                                     (* the end of the chains *)
call wots_chains_refill_x4_wrap_ll.     (* the chains terminate *)
while (true) (spx_len - j).             (* the stop positions *)
- by move=> z; auto => /#.              (* counts up to len *)
wp.                                     (* the counters *)
while (true) (wots_sig - j).            (* the copy of the signature *)
- by move=> z; auto => /#.              (* counts up to its size *)
wp.                                     (* the counters *)
call Enc.wots_digits_terminates.        (* the digits terminate (EncodingT) *)
by auto => /#.                          (* the rest are assignments *)
qed.

(* ------------------------------------------------------------------ *)
(* The refilled chains (wots_chains_refill_x4), used by wots_sign
   (start 0, stop the digit) and wots_pkFromSig (start the digit, stop
   w - 1). Chain c of the result is chain c of the input taken from
   index start c to index stop c.

   The four lanes take the chains from a queue of the chains with a step
   to take. A chain is waiting in the queue (its work slot holds its start
   value), in a lane (the lane holds its value at the lane's pos), or done
   (its work slot holds its final value). *)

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
move=> ht.                                                                   (* t inside a block *)
split => [hab | ->]; last smt().                                             (* same block is trivial *)
case: (b < a) => hba.                                                        (* block b below a ... *)
- have : (b + 1) * n <= a * n by apply StdOrder.IntOrder.ler_wpmul2r; smt(). (* ... ends before block a *)
  smt().                                                                     (* contradiction *)
case: (a < b) => hab'.                                                       (* block b above a ... *)
- have : (a + 1) * n <= b * n by apply StdOrder.IntOrder.ler_wpmul2r; smt(). (* ... starts after block a *)
  smt().                                                                     (* contradiction *)
smt().                                                                       (* so a = b *)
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
move=> hc hc' hj.                                                                                 (* slots c, c' and lane j *)
have hn := Hash.spx_n_cases.                                                                      (* n is 16, 24 or 32 *)
have hwb : wots_lanes_bytes = (spx_len + 1) * spx_n.                                              (* len + 1 slots *)
- rewrite /wots_lanes_bytes /wots_lanes /spx_len /spx_len1; smt().                                (* for every parameter set *)
rewrite /slot /wput /Hash.lane.                                                                   (* bytewise *)
case: (c' = c) => hcc /=.                                                                         (* the written slot or not *)
- apply eq_in_mkseq => t ht /=.                                                                   (* byte t of slot c *)
  have : (c' + 1) * spx_n <= (spx_len + 1) * spx_n by apply StdOrder.IntOrder.ler_wpmul2r; smt(). (* inside work *)
  rewrite Array_wots_lanes_bytes.initiE 1:/# /= hcc.                                              (* read the init *)
  by rewrite (_ : c * spx_n <= c * spx_n + t < c * spx_n + spx_n) 1:/# /= /#.                     (* byte t of lane j *)
apply eq_in_mkseq => t ht /=.                                                                     (* byte t of another slot *)
have : (c' + 1) * spx_n <= (spx_len + 1) * spx_n by apply StdOrder.IntOrder.ler_wpmul2r; smt().   (* inside work *)
rewrite Array_wots_lanes_bytes.initiE 1:/# /=.                                                    (* read the init *)
by rewrite (blk_range spx_n c c' t) 1:// (eq_sym c c') hcc.                                       (* outside slot c *)
qed.

(* cget changes lane j only, to slot c of work. *)
lemma lane_cget (cur : W8.t Array_sk_bytes.t) (work : W8.t Array_wots_lanes_bytes.t) (j c k : int) :
  0 <= j < 4 => 0 <= k < 4 =>
  Hash.lane (cget cur j work c) k = if k = j then slot work c else Hash.lane cur k.
proof.
move=> hj hk.                                                                        (* lanes j and k *)
have hsk : sk_bytes = 4 * spx_n by rewrite /sk_bytes.                                (* four lanes *)
have hn := Hash.spx_n_cases.                                                         (* n is 16, 24 or 32 *)
rewrite /slot /cget /Hash.lane.                                                      (* bytewise *)
case: (k = j) => hkj /=.                                                             (* the written lane or not *)
- apply eq_in_mkseq => t ht /=.                                                      (* byte t of lane j *)
  have : (k + 1) * spx_n <= 4 * spx_n by apply StdOrder.IntOrder.ler_wpmul2r; smt(). (* inside cur *)
  rewrite Array_sk_bytes.initiE 1:/# /= hkj.                                         (* read the init *)
  by rewrite (_ : j * spx_n <= j * spx_n + t < j * spx_n + spx_n) 1:/# /= /#.        (* byte t of slot c *)
apply eq_in_mkseq => t ht /=.                                                        (* byte t of another lane *)
have : (k + 1) * spx_n <= 4 * spx_n by apply StdOrder.IntOrder.ler_wpmul2r; smt().   (* inside cur *)
rewrite Array_sk_bytes.initiE 1:/# /=.                                               (* read the init *)
by rewrite (blk_range spx_n j k t) 1:// (eq_sym j k) hkj.                            (* outside lane j *)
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
by exists k; smt().     (* also from q *)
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
move=> hq hp hs hc hcur.                        (* the same lane, a later head *)
rewrite /lane_at hp hs hc hcur.                 (* the same words and value *)
case=> [h | [#] h1 h2 h3 h4 h5 h6]; 1: by left. (* idle stays idle *)
right.                                          (* a chain stays in the lane *)
do 3! (split; 1: by []).                        (* the same bounds *)
split; 1: by [].                                (* the same value *)
move: h6.                                       (* not waiting from q ... *)
apply contra.                                   (* ... so not from q' *)
by apply (waiting_le queue q q' nq).            (* waiting from q' means from q *)
qed.

(* One lane step keeps the invariant. *)
lemma lane_step (ch : W8.t Array_wots_sig.t) (sta ena : W32.t Array_spx_len.t) (ps : bytes) (a : adrs)
                (queue st en : W32.t Array_wots_lanes.t) (nq : W32.t) (s : lstate) (j : int) :
  0 <= j < 4 => qbuilt queue st en nq sta ena => to_uint s.`ls_q <= to_uint nq =>
  lanes_ok ch sta ena ps a queue nq s j => lanes_ok ch sta ena ps a queue nq (lstep queue st en nq s j) (j + 1).
proof.
move=> hj hqb hq.                                                                                                              (* lane j, the queue, its head *)
rewrite {1}/lanes_ok => [#] hlo hhi hidle hdist hwork hact.                                                                    (* the invariant before lane j *)
have hl := spx_len_bounds.                                                                                                     (* len between 35 and 67 *)
have hqb' := hqb.                                                                                                              (* the queue facts ... *)
move: hqb'; rewrite /qbuilt => [#] hnq hqnq hstl henl hsten hqk hinj hall.                                                     (* ... one by one *)
have hlj := hhi j _; 1: smt().                                                                                                 (* lane j before its step *)
have hnc : to_uint s.`ls_q < to_uint nq =>
  to_uint queue.[to_uint s.`ls_q] < spx_len
  /\ to_uint sta.[to_uint queue.[to_uint s.`ls_q]] < to_uint ena.[to_uint queue.[to_uint s.`ls_q]].                            (* a queued chain is busy *)
- move=> hqn.                                                                                                                  (* the queue is not empty *)
  by apply hqk; smt(W32.to_uint_cmp).                                                                                          (* its head is queued *)
have hhd := nhead_bounds ("_.[_]" s.`ls_pos) ("_.[_]" s.`ls_stop) s.`ls_q s.`ls_q nq j _ _; 1,2: smt().                        (* the head stays in q .. nq *)
rewrite /lstep /lanes_ok /=.                                                                                                   (* the new state, field by field *)
pose F := fin ("_.[_]" s.`ls_pos) ("_.[_]" s.`ls_stop) j.                                                                      (* lane j at its stop *)
pose P := nposj ("_.[_]" s.`ls_pos) ("_.[_]" s.`ls_stop) ("_.[_]" queue) ("_.[_]" st) s.`ls_q j.                               (* its new pos *)
pose E := nstopj ("_.[_]" s.`ls_pos) ("_.[_]" s.`ls_stop) ("_.[_]" queue) ("_.[_]" en) s.`ls_q j.                              (* its new stop *)
pose H := nhead ("_.[_]" s.`ls_pos) ("_.[_]" s.`ls_stop) s.`ls_q nq j.                                                         (* the new head *)
pose W := wput s.`ls_work (to_uint s.`ls_chain.[j]) s.`ls_cur j.                                                               (* the new work *)
pose U := if F then cget s.`ls_cur j W (to_uint queue.[to_uint s.`ls_q]) else s.`ls_cur.                                       (* the new cur *)
pose C := s.`ls_chain.[j <- if F then queue.[to_uint s.`ls_q] else s.`ls_chain.[j]].                                           (* the new chains *)
have hH : to_uint H = to_uint s.`ls_q + b2i (F /\ to_uint s.`ls_q < to_uint nq).                                               (* the head moves when lane j takes a chain *)
- by rewrite /H /nhead w32_flag 1:/# W32.ultE.                                                                                 (* a 0/1 step *)
have hU : forall k, 0 <= k < 4 => k <> j => Hash.lane U k = Hash.lane s.`ls_cur k.                                             (* the other lanes of cur stay *)
- move=> k hk hkj.                                                                                                             (* lane k <> j *)
  rewrite /U.                                                                                                                  (* the new cur *)
  case: F => _ //.                                                                                                             (* unchanged or ... *)
  by rewrite lane_cget // hkj.                                                                                                 (* ... changed in lane j only *)
have hfr : forall k d, 0 <= k < 4 => k <> j =>
  lane_at ch sta ena ps a queue s.`ls_q nq s.`ls_pos s.`ls_stop s.`ls_chain s.`ls_cur d k =>
  lane_at ch sta ena ps a queue H nq s.`ls_pos.[j <- P] s.`ls_stop.[j <- E] C U d k.                                           (* the other lanes keep their state *)
- move=> k d hk hkj.                                                                                                           (* lane k <> j *)
  apply lane_at_frame.                                                                                                         (* unchanged words and value *)
  + smt().                                                                                                                     (* the head only moves on *)
  + by rewrite Array4.get_setE 1:/# hkj.                                                                                       (* pos *)
  + by rewrite Array4.get_setE 1:/# hkj.                                                                                       (* stop *)
  + by rewrite /C Array4.get_setE 1:/# hkj.                                                                                    (* chain *)
  by apply hU.                                                                                                                 (* value *)
have hA : to_uint (s.`ls_act + if P \ult E then W32.one else W32.zero)
          = bcnt ("_.[_]" s.`ls_pos.[j <- P]) ("_.[_]" s.`ls_stop.[j <- E]) (j + 1).                                           (* act counts lane j too *)
- rewrite /P /E (act_step _ _ _ _ _ _ _ j) //; 1,2: smt(bcnt_le).                                                              (* act_step *)
  by rewrite !get_set4 // /npos /nstop /setl.                                                                                  (* the same lanes *)
have hadv : to_uint (adv ("_.[_]" s.`ls_pos) ("_.[_]" s.`ls_stop) j)
            = to_uint s.`ls_pos.[j] + b2i (to_uint s.`ls_pos.[j] < to_uint s.`ls_stop.[j]).                                    (* the advanced pos *)
- rewrite /adv W32.ultE /=.                                                                                                    (* pos plus the busy flag *)
  case: (to_uint s.`ls_pos.[j] < to_uint s.`ls_stop.[j]) => h /=.                                                              (* busy or not *)
  + have := W32.to_uint_cmp s.`ls_stop.[j].                                                                                    (* stop below 2^32 *)
    rewrite /= => hc.                                                                                                          (* as a fact *)
    by rewrite w32_incS /#.                                                                                                    (* busy: pos + 1 *)
  by rewrite /b2i.                                                                                                             (* idle: pos *)
have hFi : F <=>
  to_uint s.`ls_pos.[j] + b2i (to_uint s.`ls_pos.[j] < to_uint s.`ls_stop.[j]) = to_uint s.`ls_stop.[j].                       (* at the stop, on integers *)
- by rewrite /F /fin -hadv; split => [-> // | h]; apply W32.to_uint_eq.                                                        (* word equality *)
have hP : P = if F then st.[to_uint queue.[to_uint s.`ls_q]] else adv ("_.[_]" s.`ls_pos) ("_.[_]" s.`ls_stop) j
  by rewrite /P /nposj.                                                                                                        (* the new pos *)
have hE : E = if F then en.[to_uint queue.[to_uint s.`ls_q]] else s.`ls_stop.[j] by rewrite /E /nstopj.                        (* the new stop *)
have hj0 : lane_at ch sta ena ps a queue H nq s.`ls_pos.[j <- P] s.`ls_stop.[j <- E] C U 0 j.                                  (* lane j after its step *)
- rewrite /lane_at /C !Array4.get_setE 1..3:/# /= /U hP hE.                                                                    (* its new words *)
  case: (F) => hF /=.                                                                                                          (* at its stop or not *)
  + case: (to_uint s.`ls_q < to_uint nq) => hqn.                                                                               (* a chain in the queue or not *)
    * have [hnc1 hnc2] := hnc hqn.                                                                                             (* the head chain is busy *)
      have [hs1 hs2] := hsten (to_uint queue.[to_uint s.`ls_q]) _; 1: smt(W32.to_uint_cmp).                                    (* its start and stop *)
      right.                                                                                                                   (* lane j takes it *)
      rewrite hs1 hs2 /=.                                                                                                      (* at its start *)
      split; 1: smt().                                                                                                         (* a real chain *)
      have hwq : waiting queue s.`ls_q nq (to_uint queue.[to_uint s.`ls_q]).                                                   (* it was waiting *)
      - by exists (to_uint s.`ls_q); smt(W32.to_uint_cmp).                                                                     (* at the head *)
      have hc0 : 0 <= to_uint s.`ls_chain.[j] <= spx_len.                                                                      (* the old chain of lane j *)
      - by move: hlj; rewrite /lane_at; smt(W32.to_uint_cmp).                                                                  (* real or dummy *)
      have hne : to_uint queue.[to_uint s.`ls_q] <> to_uint s.`ls_chain.[j].                                                   (* a different chain *)
      - move: hlj; rewrite /lane_at.                                                                                           (* the old chain was not waiting *)
        case=> [[#] -> _ _ | [#] _ _ _ _ _ hnw]; 1: smt().                                                                     (* dummy or real *)
        smt().                                                                                                                 (* the new one was *)
      split; 1: exact hnc2.                                                                                                    (* start below stop *)
      split.                                                                                                                   (* its value *)
      - rewrite lane_cget // /= /W slot_wput //; 1: smt(W32.to_uint_cmp).                                                      (* slot of the new chain, unchanged by wput *)
        rewrite hne /=.                                                                                                        (* not the written slot *)
        have := hwork (to_uint queue.[to_uint s.`ls_q]) _; 1: smt(W32.to_uint_cmp).                                            (* the slot of a waiting chain ... *)
        by move=> [h _]; apply h.                                                                                              (* ... holds its start value *)
      rewrite /waiting negb_exists /=.                                                                                         (* not waiting after the head *)
      move=> k.                                                                                                                (* an index k *)
      have hHq : to_uint H = to_uint s.`ls_q + 1 by rewrite hH hF hqn.                                                         (* the head moved on *)
      case: (to_uint H <= k < to_uint nq) => hk //=.                                                                           (* after the head *)
      apply/negP => hqk'.                                                                                                      (* the chain at k too *)
      have := hinj k (to_uint s.`ls_q) _ _ _; 1,2: smt(W32.to_uint_cmp).                                                       (* the queue is injective *)
      - by apply W32.to_uint_eq.                                                                                               (* same chain *)
      smt().                                                                                                                   (* so k is the old head *)
    have hqq : to_uint s.`ls_q = to_uint nq by smt().                                                                          (* the queue is empty *)
    left.                                                                                                                      (* lane j goes idle *)
    rewrite hqq hqnq /= W32.of_uintK modz_small 1:/# /=.                                                                       (* the dummy chain *)
    by rewrite hstl henl.                                                                                                      (* start and stop 0 *)
  have hHq : H = s.`ls_q by apply W32.to_uint_eq; rewrite hH hF.                                                               (* the head stays *)
  move: hlj hFi; rewrite /lane_at hF hHq /=.                                                                                   (* lane j continues *)
  case=> [[#] _ -> -> | [#] hc1 hp1 hp2 he hcur hnw] /=; 1: by rewrite /b2i.                                                   (* an idle lane is at its stop *)
  move=> hne.                                                                                                                  (* not at its stop *)
  right.                                                                                                                       (* the same chain *)
  rewrite hadv hc1 he hcur hnw /=.                                                                                             (* one step on *)
  smt().                                                                                                                       (* below its stop *)
have hnw : forall k, 0 <= k < 4 => to_uint s.`ls_chain.[k] < spx_len =>
  !waiting queue s.`ls_q nq (to_uint s.`ls_chain.[k]).                                                                         (* a chain in a lane is not waiting *)
- move=> k hk hck.                                                                                                             (* a real chain in lane k *)
  have : lane_at ch sta ena ps a queue s.`ls_q nq s.`ls_pos s.`ls_stop s.`ls_chain s.`ls_cur (if k < j then 0 else 1) k.       (* lane k *)
  + by case: (k < j) => hkj; [apply hlo | apply hhi]; smt().                                                                   (* stepped or not *)
  rewrite /lane_at.                                                                                                            (* its state *)
  smt().                                                                                                                       (* not waiting *)
have hidj : to_uint s.`ls_chain.[j] = spx_len => F.                                                                            (* an idle lane is at its stop *)
- move: hlj; rewrite /lane_at.                                                                                                 (* lane j *)
  case=> [[#] _ hp he _ | [#] hc1 _ _ _ _ _ /#].                                                                               (* idle *)
  by rewrite hFi hp he /b2i.                                                                                                   (* pos = stop = 0 *)
have hCj : C.[j] = if F then queue.[to_uint s.`ls_q] else s.`ls_chain.[j] by rewrite /C Array4.get_setE 1:/#.                  (* the new chain of lane j *)
have hCk : forall k, k <> j => C.[k] = s.`ls_chain.[k] by move=> k hkj; rewrite /C Array4.get_setE 1:/# hkj.                   (* the others *)
have hjidle : to_uint C.[j] = spx_len => H = nq.                                                                               (* idle after its step: the queue is empty *)
- rewrite hCj.                                                                                                                 (* the new chain *)
  case: (F) => hF /= hc.                                                                                                       (* taken from the queue or kept *)
  + have hqq : to_uint s.`ls_q = to_uint nq.                                                                                   (* the dummy: the queue was empty *)
    - case: (to_uint s.`ls_q < to_uint nq) => hqn; 2: smt().                                                                   (* else a real chain *)
      have := hnc hqn.                                                                                                         (* a queued chain is real *)
      smt().                                                                                                                   (* contradiction *)
    apply W32.to_uint_eq.                                                                                                      (* as integers *)
    by rewrite hH hF hqq.                                                                                                      (* the head stays at nq *)
  by have := hidj hc.                                                                                                          (* kept: an idle lane is at its stop *)
have hdC : ldistinct C.                                                                                                        (* the lanes still hold different chains *)
- rewrite /ldistinct => j1 j2 hj1 hj2 hj12.                                                                                    (* two lanes *)
  case: (j1 = j) => hj1j.                                                                                                      (* the first one is lane j *)
  + have hj2j : j2 <> j by smt().                                                                                              (* so the second is not *)
    rewrite hj1j hCj (hCk j2 hj2j).                                                                                            (* their chains *)
    case: (F) => hF /= hc1.                                                                                                    (* lane j took a chain or not *)
    * have hqn : to_uint s.`ls_q < to_uint nq.                                                                                 (* a real one: the queue was not empty *)
      - case: (to_uint s.`ls_q < to_uint nq) => hqn //.                                                                        (* else ... *)
        have hqq : to_uint s.`ls_q = to_uint nq by smt().                                                                      (* ... the head is nq ... *)
        move: hc1; rewrite hqq hqnq W32.of_uintK modz_small /#.                                                                (* ... and the chain the dummy *)
      have hwq : waiting queue s.`ls_q nq (to_uint queue.[to_uint s.`ls_q]) by exists (to_uint s.`ls_q); smt(W32.to_uint_cmp). (* it was waiting *)
      case: (to_uint s.`ls_chain.[j2] < spx_len) => hc2; 2: smt().                                                             (* lane j2 idle: different *)
      have := hnw j2 _ hc2; 1: smt().                                                                                          (* lane j2's chain was not waiting *)
      smt().                                                                                                                   (* so different *)
    by apply hdist => /#.                                                                                                      (* kept: as before *)
  case: (j2 = j) => hj2j.                                                                                                      (* the second one is lane j *)
  + rewrite hj2j hCj (hCk j1 hj1j) => hc1.                                                                                     (* their chains *)
    case: (F) => hF /=; 2: by apply hdist => /#.                                                                               (* kept: as before *)
    have := hnw j1 _ hc1; 1: smt().                                                                                            (* lane j1's chain was not waiting *)
    case: (to_uint s.`ls_q < to_uint nq) => hqn.                                                                               (* the queue was not empty *)
    * have hwq : waiting queue s.`ls_q nq (to_uint queue.[to_uint s.`ls_q]) by exists (to_uint s.`ls_q); smt(W32.to_uint_cmp). (* lane j's new chain was *)
      smt().                                                                                                                   (* so different *)
    have hqq : to_uint s.`ls_q = to_uint nq by smt().                                                                          (* the queue was empty *)
    rewrite hqq hqnq.                                                                                                          (* lane j's new chain is the dummy *)
    move=> _.                                                                                                                  (* and lane j1's chain is real *)
    apply/negP => heq.                                                                                                         (* equal? *)
    move: hc1; rewrite heq W32.of_uintK modz_small /#.                                                                         (* no: len is not below len *)
  rewrite (hCk j1 hj1j) (hCk j2 hj2j) => hc1.                                                                                  (* neither is lane j *)
  by apply hdist.                                                                                                              (* as before *)
have hc0b : 0 <= to_uint s.`ls_chain.[j] <= spx_len by move: hlj; rewrite /lane_at; smt(W32.to_uint_cmp).                      (* the old chain of lane j *)
have hwC : work_ok ch sta ena ps a queue H nq C W.                                                                             (* the work slots *)
- rewrite /work_ok => c hc.                                                                                                    (* chain c *)
  split.                                                                                                                       (* waiting or done *)
  + move=> hwH.                                                                                                                (* waiting after the step *)
    have hwq := waiting_le queue s.`ls_q H nq c _ hwH; 1: smt().                                                               (* so waiting before *)
    have hne : c <> to_uint s.`ls_chain.[j].                                                                                   (* not lane j's old chain *)
    * case: (to_uint s.`ls_chain.[j] < spx_len) => hcr; 2: smt().                                                              (* that one is real ... *)
      have := hnw j _ hcr; 1: smt().                                                                                           (* ... and was not waiting *)
      smt().                                                                                                                   (* so different *)
    rewrite /W slot_wput //; 1: smt().                                                                                         (* wput leaves its slot *)
    rewrite hne /=.                                                                                                            (* not the written slot *)
    by have [h _] := hwork c hc; apply h.                                                                                      (* its start value *)
  move=> hnwH hnl.                                                                                                             (* done after the step *)
  case: (c = to_uint s.`ls_chain.[j]) => hcc.                                                                                  (* lane j's old chain *)
  + have hF : F.                                                                                                               (* then lane j reached its stop *)
    * have := hnl j _; 1: smt().                                                                                               (* lane j holds another chain now *)
      rewrite hCj.                                                                                                             (* its new chain *)
      case: (F) => //= _.                                                                                                      (* kept? *)
      smt().                                                                                                                   (* no *)
    move: hlj; rewrite /lane_at.                                                                                               (* lane j before *)
    case=> [[#] hc1 _ _ | [#] hc1 hp1 hp2 he hcur _]; 1: smt().                                                                (* a real chain *)
    move: hFi; rewrite hF /= => hFe.                                                                                           (* pos + 1 = stop *)
    rewrite /W slot_wput //; 1: smt().                                                                                         (* the written slot ... *)
    rewrite -hcc /= hcc hcur -he.                                                                                              (* ... holds lane j's value *)
    congr.                                                                                                                     (* at pos + 1 ... *)
    smt().                                                                                                                     (* ... the stop *)
  rewrite /W slot_wput //; 1: smt().                                                                                           (* another slot *)
  rewrite hcc /=.                                                                                                              (* unchanged *)
  have [_ h] := hwork c hc.                                                                                                    (* done before ... *)
  apply h.                                                                                                                     (* ... it held its final value *)
  + apply/negP => [[k [hk hqk2]]].                                                                                             (* if it was waiting at k *)
    case: (F /\ to_uint s.`ls_q < to_uint nq) => hFq.                                                                          (* the head moved on *)
    * case: (k = to_uint s.`ls_q) => hkq.                                                                                      (* at the old head *)
      - have := hnl j _; 1: smt().                                                                                             (* lane j took it *)
        rewrite hCj (_ : F) 1:/# /=.                                                                                           (* its new chain *)
        smt().                                                                                                                 (* contradiction *)
      apply hnwH.                                                                                                              (* later: still waiting *)
      exists k.                                                                                                                (* at k *)
      smt().                                                                                                                   (* after the new head *)
    apply hnwH.                                                                                                                (* the head stays: still waiting *)
    exists k.                                                                                                                  (* at k *)
    smt().                                                                                                                     (* after the head *)
  move=> k hk.                                                                                                                 (* no lane held it before *)
  case: (k = j) => [-> // | hkj].                                                                                              (* lane j *)
  - smt().                                                                                                                     (* held another chain *)
  have := hnl k hk.                                                                                                            (* another lane *)
  by rewrite hCk.                                                                                                              (* unchanged *)
split.                                                                                                                         (* the stepped lanes *)
- move=> k hk.                                                                                                                 (* lane k <= j *)
  case: (k = j) => [-> // | hkj].                                                                                              (* lane j itself *)
  apply hfr; 1,2: smt().                                                                                                       (* another lane: unchanged *)
  by apply hlo; smt().                                                                                                         (* it was stepped *)
split.                                                                                                                         (* the lanes still to step *)
- move=> k hk.                                                                                                                 (* lane k > j *)
  apply hfr; 1,2: smt().                                                                                                       (* unchanged *)
  by apply hhi; smt().                                                                                                         (* not yet stepped *)
split.                                                                                                                         (* idle stepped lanes *)
- move=> k hk.                                                                                                                 (* lane k <= j *)
  case: (k = j) => [-> // | hkj].                                                                                              (* lane j itself *)
  rewrite hCk 1:// => hk'.                                                                                                     (* another lane, idle *)
  have hqq := hidle k _ hk'; 1: smt().                                                                                         (* the queue was empty *)
  apply W32.to_uint_eq.                                                                                                        (* as integers *)
  smt().                                                                                                                       (* the head stays at nq *)
by do 2! (split; 1: assumption).                                                                                               (* distinct, work slots, act *)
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
move=> hwc hwp hh.                                                   (* w67 holds lane k's chain and hash address *)
rewrite /lane_at.                                                    (* idle, or busy at its position *)
case=> [h | [#] hc hp0 hp1 he hcur hnw]; 1: by left.                 (* an idle lane stays idle *)
right.                                                               (* a busy lane *)
rewrite hc hp0 hp1 he hnw /=.                                        (* same chain, position and stop *)
rewrite hh hcur /Hash.lane_adrs hwc hwp adrs_of_chain_hash /= /cval. (* the hash with the lane's address *)
pose s := to_uint sta.[to_uint lchain.[k]].                          (* the chain start *)
pose t := to_uint lpos.[k].                                          (* the lane position *)
rewrite (_ : t + 1 - s = (t - s) + 1) 1:/#.                          (* one more step *)
rewrite (chain_step_from _ _ _ _ s (t - s)).                         (* the last step is F *)
- by apply size_setChainAddress; apply size_adrs_of.                 (* ADRS has 32 bytes *)
- smt().                                                             (* lpos >= start *)
by congr; congr; ring.                                               (* at hash address lpos *)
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
rewrite /lanes_ok /= => hl [#] hlo _ _ hd hw _.                                                                      (* all four lanes at the start of the round *)
split; 1: smt().                                                                                                     (* no lane stepped yet *)
split.                                                                                                               (* every lane one step further *)
- move=> k hk.                                                                                                       (* lane k *)
  have [#] hc hp hh := hl k _; 1: smt().                                                                             (* its addresses and hash *)
  apply (lane_hash ch sta ena ps a w67 queue s.`ls_q nq s.`ls_pos s.`ls_stop s.`ls_chain s.`ls_cur cur' k hc hp hh). (* lane_hash *)
  by apply hlo.                                                                                                      (* it was at the start of the round *)
split; 1: smt().                                                                                                     (* no lane stepped yet *)
do 2! (split; 1: assumption).                                                                                        (* distinct chains, work slots *)
by rewrite /bcnt StdBigop.Bigint.BIA.big_geq.                                                                        (* no busy lane counted *)
qed.

(* When no lane is busy, every lane is idle and the queue is empty, so every
   work slot holds its chain at its stop. *)
lemma lanes_done (ch : W8.t Array_wots_sig.t) (sta ena : W32.t Array_spx_len.t) (ps : bytes) (a : adrs)
    (queue : W32.t Array_wots_lanes.t) (nq : W32.t) (s : lstate) (c : int) :
  lanes_ok ch sta ena ps a queue nq s 4 => s.`ls_act = W32.zero => 0 <= c < spx_len =>
  slot s.`ls_work c = cval ch sta ps a c (to_uint ena.[c]).
proof.
rewrite /lanes_ok => [#] hlo _ hq _ hw hact h0 hc.                         (* the parts of the invariant *)
pose lp := fun k => s.`ls_pos.[k].                                         (* the lane positions *)
pose ls := fun k => s.`ls_stop.[k].                                        (* the lane stops *)
have hb : forall k, 0 <= k < 4 => !busy lp ls k.                           (* no lane is busy *)
- have h4 : bcnt lp ls 4 = 0 by rewrite -hact h0.                          (* act counts the busy lanes *)
  have := bcntS lp ls 3 _; 1: done.                                        (* lane 3 *)
  have := bcntS lp ls 2 _; 1: done.                                        (* lane 2 *)
  have := bcntS lp ls 1 _; 1: done.                                        (* lane 1 *)
  have := bcntS lp ls 0 _; 1: done.                                        (* lane 0 *)
  have -> : bcnt lp ls 0 = 0 by rewrite /bcnt StdBigop.Bigint.BIA.big_geq. (* none before lane 0 *)
  smt(b2i_ge0).                                                            (* a sum of flags that is 0 *)
have hidle : forall k, 0 <= k < 4 => to_uint s.`ls_chain.[k] = spx_len.    (* every lane idle *)
- move=> k hk.                                                             (* lane k *)
  have := hlo k hk.                                                        (* idle or on a real chain *)
  have := hb k hk.                                                         (* not busy *)
  by rewrite /lane_at /busy /lp /ls /=; smt().                             (* a real chain would be busy *)
have hqn : s.`ls_q = nq by apply (hq 0); smt().                            (* so the queue is empty *)
have hnw : !waiting queue s.`ls_q nq c by rewrite hqn /waiting; smt().     (* chain c is not waiting *)
have [_ h] := hw c hc.                                                     (* its work slot *)
apply h => // j hj.                                                        (* at its stop *)
smt().                                                                     (* no lane holds it *)
qed.


lemma wots_chains_refill_x4_correct (_ch : W8.t Array_wots_sig.t) (_st _en : W32.t Array_spx_len.t)
                                    (_ps : W8.t Array_spx_n.t) (_a : W32.t Array8.t) :
  hoare [ M.wots_chains_refill_x4 :
       chains = _ch /\ start = _st /\ stop = _en /\ pkseed = _ps /\ adrs = _a
    /\ (forall c, 0 <= c < spx_len => to_uint _st.[c] <= to_uint _en.[c])
    ==>
       forall c, 0 <= c < spx_len =>
         mkseq (fun t => res.[c * spx_n + t]) spx_n = cval _ch _st (to_list _ps) (adrs_of _a) c (to_uint _en.[c]) ].
proof.
proc.
have hl := spx_len_bounds.
have hn := Hash.spx_n_cases.
have hwl : wots_lanes = spx_len + 1.
- have := Hash.spx_n_cases.
  rewrite /wots_lanes /spx_len /spx_len1.
  smt().
seq 15 : (chains = _ch /\ start = _st /\ stop = _en /\ pkseed = _ps /\ adrs = _a
    /\ (forall c, 0 <= c < spx_len => to_uint _st.[c] <= to_uint _en.[c])
    /\ forall k, 0 <= k < spx_len + 1 => queue.[k] = W32.of_int spx_len).
- while (chains = _ch /\ start = _st /\ stop = _en /\ pkseed = _ps /\ adrs = _a
      /\ (forall c, 0 <= c < spx_len => to_uint _st.[c] <= to_uint _en.[c])
      /\ inc = spx_len + 1 /\ 0 <= i <= inc
      /\ forall k, 0 <= k < i => queue.[k] = W32.of_int spx_len).
  + auto => &hr [#] -> -> -> -> -> hse -> hi0 hi1 hq hi /=.
    do! split; 1..3: smt().
    move=> k hk.
    rewrite Array_wots_lanes.get_setE 1:/#.
    smt().
  auto => &hr [#] -> -> -> -> -> hse /=.
  split; 1: smt().
  move=> i0 queue0 hi [#] _ hi0 hi1 hq.
  split; 1: exact hse.
  move=> k hk.
  apply hq.
  smt().
seq 10 : (chains = _ch /\ pkseed = _ps /\ adrs = _a
    /\ (forall c, 0 <= c < spx_len => to_uint _st.[c] <= to_uint _en.[c])
    /\ qbuilt queue st en nq_s _st _en /\ q_s = W32.zero).
- wp.                                                                                                                            (* q_s <- 0, queue[nq] <- len, st/en[len] <- 0 *)
  while (chains = _ch /\ start = _st /\ stop = _en /\ pkseed = _ps /\ adrs = _a
      /\ (forall c, 0 <= c < spx_len => to_uint _st.[c] <= to_uint _en.[c])
      /\ one = W32.one /\ 0 <= i <= spx_len /\ to_uint nq <= i
      /\ (forall c, 0 <= c < i => st.[c] = _st.[c] /\ en.[c] = _en.[c])
      /\ (forall k, 0 <= k < to_uint nq => to_uint queue.[k] < i /\ to_uint _st.[to_uint queue.[k]] < to_uint _en.[to_uint queue.[k]])
      /\ (forall k1 k2, 0 <= k1 < k2 => k2 < to_uint nq => to_uint queue.[k1] < to_uint queue.[k2])
      /\ (forall c, 0 <= c < i => to_uint _st.[c] < to_uint _en.[c] => exists k, 0 <= k < to_uint nq /\ to_uint queue.[k] = c)).
  + auto => &hr [#] -> -> -> -> -> hse -> hi0 hi1 hnq hse' hq hord hall hi /=.                                                   (* one build step *)
    rewrite /SLH64.protect_32 to_uint_zeroextu64 W32.ultE.                                                                       (* the busy test on integers *)
    have hiw : to_uint (W32.of_int i{hr}) = i{hr} by rewrite W32.of_uintK modz_small /#.                                         (* i fits a word *)
    case: (to_uint _st.[i{hr}] < to_uint _en.[i{hr}]) => hb /=.                                                                  (* chain i busy or not *)
    * have hnq' : to_uint (nq{hr} + W32.one) = to_uint nq{hr} + 1 by rewrite w32_incS /#.                                        (* busy: nq grows *)
      rewrite hnq'.                                                                                                              (* nq + 1 as an integer *)
      split; 1: exact hse.                                                                                                       (* start <= stop *)
      split; 1: smt().                                                                                                           (* i bounds *)
      split; 1: smt().                                                                                                           (* nq <= i *)
      split.                                                                                                                     (* st, en copied *)
      - move=> c hc.                                                                                                             (* below i + 1 *)
        rewrite !Array_wots_lanes.get_setE 1,2:/#.                                                                               (* read the sets *)
        smt().                                                                                                                   (* old or new entry *)
      split.                                                                                                                     (* queue entries busy *)
      - move=> k hk.                                                                                                             (* below nq + 1 *)
        rewrite Array_wots_lanes.get_setE 1:/#.                                                                                  (* read the set *)
        case: (k = to_uint nq{hr}) => hk' /=.                                                                                    (* the new entry or not *)
        + by rewrite hiw /#.                                                                                                     (* new: i is busy *)
        smt().                                                                                                                   (* old entry *)
      split.                                                                                                                     (* queue increasing *)
      - move=> k1 k2 hk1 hk2.                                                                                                    (* k1 < k2 <= nq *)
        rewrite !Array_wots_lanes.get_setE 1,2:/#.                                                                               (* read the sets *)
        case: (k2 = to_uint nq{hr}) => hk2' /=.                                                                                  (* k2 the new entry or not *)
        + rewrite hiw (_ : k1 <> to_uint nq{hr}) 1:/# /=.                                                                        (* old entry below i *)
          smt().                                                                                                                 (* entries are below i *)
        smt().                                                                                                                   (* both old *)
      move=> c hc hc'.                                                                                                           (* busy chain c <= i *)
      case: (c = i{hr}) => hci.                                                                                                  (* c the new chain or not *)
      - exists (to_uint nq{hr}).                                                                                                 (* at the new slot *)
        split; 1: smt(W32.to_uint_cmp).                                                                                          (* slot in range *)
        rewrite Array_wots_lanes.get_setE; 1: smt(W32.to_uint_cmp).                                                              (* read the set *)
        by rewrite /= hiw hci.                                                                                                   (* it holds i *)
      have [k [hk hqk]] := hall c _ hc'; 1: smt().                                                                               (* old chain: old slot *)
      exists k.                                                                                                                  (* the same slot *)
      split; 1: smt().                                                                                                           (* slot in range *)
      rewrite Array_wots_lanes.get_setE; 1: smt(W32.to_uint_cmp).                                                                (* read the set *)
      by rewrite (_ : k <> to_uint nq{hr}) 1:/#.                                                                                 (* unchanged *)
    split; 1: exact hse.                                                                                                         (* idle: start <= stop *)
    split; 1: smt().                                                                                                             (* i bounds *)
    split; 1: smt().                                                                                                             (* nq <= i *)
    split.                                                                                                                       (* st, en copied *)
    - move=> c hc.                                                                                                               (* below i + 1 *)
      rewrite !Array_wots_lanes.get_setE 1,2:/#.                                                                                 (* read the sets *)
      smt().                                                                                                                     (* old or new entry *)
    split.                                                                                                                       (* queue entries busy *)
    - move=> k hk.                                                                                                               (* below nq *)
      rewrite Array_wots_lanes.get_setE; 1: smt(W32.to_uint_cmp).                                                                (* read the set *)
      rewrite (_ : k <> to_uint nq{hr}) 1:/# /=.                                                                                 (* below the write *)
      smt().                                                                                                                     (* old entry *)
    split.                                                                                                                       (* queue increasing *)
    - move=> k1 k2 hk1 hk2.                                                                                                      (* k1 < k2 < nq *)
      rewrite !Array_wots_lanes.get_setE; 1,2: smt(W32.to_uint_cmp).                                                             (* read the sets *)
      rewrite (_ : k1 <> to_uint nq{hr}) 1:/# (_ : k2 <> to_uint nq{hr}) 1:/# /=.                                                (* below the write *)
      smt().                                                                                                                     (* old entries *)
    move=> c hc hc'.                                                                                                             (* busy chain c <= i *)
    have [k [hk hqk]] := hall c _ hc'; 1: smt().                                                                                 (* c < i: old slot *)
    exists k.                                                                                                                    (* the same slot *)
    split; 1: smt().                                                                                                             (* slot in range *)
    rewrite Array_wots_lanes.get_setE; 1: smt(W32.to_uint_cmp).                                                                  (* read the set *)
    by rewrite (_ : k <> to_uint nq{hr}) 1:/#.                                                                                   (* unchanged *)
  auto => &hr [#] -> -> -> -> -> hse hq0 /=.                                                                                     (* loop entry and exit *)
  split; 1: smt().                                                                                                               (* entry: all empty *)
  move=> en0 i0 nq0 queue0 st0 hi [#] _ hi0 hi1 hnq hse' hq hord hall.                                                           (* exit state *)
  rewrite to_uint_zeroextu64 /qbuilt.                                                                                            (* the queue facts *)
  have hni : i0 = spx_len by smt().                                                                                              (* the loop ran to len *)
  split; 1: exact hse.                                                                                                           (* start <= stop *)
  split; 1: smt().                                                                                                               (* nq <= len *)
  split; 1: by rewrite Array_wots_lanes.get_setE; smt(W32.to_uint_cmp).                                                          (* queue[nq] = len *)
  split; 1: by rewrite Array_wots_lanes.get_setE /#.                                                                             (* st[len] = 0 *)
  split; 1: by rewrite Array_wots_lanes.get_setE /#.                                                                             (* en[len] = 0 *)
  split.                                                                                                                         (* st, en copied *)
  - move=> c hc.                                                                                                                 (* a real chain *)
    rewrite !Array_wots_lanes.get_setE 1,2:/# (_ : c <> spx_len) 1:/# /=.                                                        (* not the dummy *)
    smt().                                                                                                                       (* from the loop *)
  split.                                                                                                                         (* queue entries busy *)
  - move=> k hk.                                                                                                                 (* below nq *)
    rewrite Array_wots_lanes.get_setE; 1: smt(W32.to_uint_cmp).                                                                  (* read the set *)
    rewrite (_ : k <> to_uint nq0) 1:/# /=.                                                                                      (* below the write *)
    smt().                                                                                                                       (* from the loop *)
  split.                                                                                                                         (* queue injective *)
  - move=> k1 k2 hk1 hk2.                                                                                                        (* two slots below nq *)
    rewrite !Array_wots_lanes.get_setE; 1,2: smt(W32.to_uint_cmp).                                                               (* read the sets *)
    rewrite (_ : k1 <> to_uint nq0) 1:/# (_ : k2 <> to_uint nq0) 1:/# /=.                                                        (* below the write *)
    move=> heq.                                                                                                                  (* same chain *)
    case: (k1 < k2) => h12; 1: smt().                                                                                            (* increasing contradicts *)
    case: (k2 < k1) => h21; 1: smt().                                                                                            (* increasing contradicts *)
    smt().                                                                                                                       (* so k1 = k2 *)
  move=> c hc hc'.                                                                                                               (* busy chain c *)
  have [k [hk hqk]] := hall c _ hc'; 1: smt().                                                                                   (* its slot *)
  exists k.                                                                                                                      (* the same slot *)
  split; 1: smt().                                                                                                               (* slot in range *)
  rewrite Array_wots_lanes.get_setE; 1: smt(W32.to_uint_cmp).                                                                    (* read the set *)
  by rewrite (_ : k <> to_uint nq0) 1:/#.                                                                                        (* unchanged *)
seq 8 : (chains = _ch /\ pkseed = _ps /\ adrs = _a
    /\ (forall c, 0 <= c < spx_len => to_uint _st.[c] <= to_uint _en.[c])
    /\ qbuilt queue st en nq_s _st _en /\ q_s = W32.zero
    /\ (forall c, 0 <= c < spx_len => slot work c = chain_in _ch c)
    /\ (forall j, 0 <= j < 4 => to_uint lchain.[j] = spx_len /\ lpos.[j] = W32.zero /\ lstop.[j] = W32.zero)).
- have hws : wots_sig = spx_len * spx_n by rewrite /wots_sig.                                                                    (* the signature size *)
  have hwb : wots_lanes_bytes = (spx_len + 1) * spx_n by rewrite /wots_lanes_bytes hwl.                                          (* the work size *)
  have h8 : 8 * (wots_sig %/ 8) = wots_sig.                                                                                      (* whole words *)
  - by rewrite hws; case: hn => [|[|]] -> /#.                                                                                    (* n is a multiple of 8 *)
  seq 3 : (chains = _ch /\ pkseed = _ps /\ adrs = _a
      /\ (forall c, 0 <= c < spx_len => to_uint _st.[c] <= to_uint _en.[c])
      /\ qbuilt queue st en nq_s _st _en /\ q_s = W32.zero
      /\ forall k, 0 <= k < wots_sig => work.[k] = chains.[k]).                                                                  (* chains copied to work *)
  - while (chains = _ch /\ pkseed = _ps /\ adrs = _a
        /\ (forall c, 0 <= c < spx_len => to_uint _st.[c] <= to_uint _en.[c])
        /\ qbuilt queue st en nq_s _st _en /\ q_s = W32.zero
        /\ 0 <= i <= inc /\ inc = wots_sig %/ 8
        /\ forall k, 0 <= k < 8 * i => work.[k] = chains.[k]).                                                                   (* first i words copied *)
    + auto => &hr [#] -> -> -> hse hqb -> hi0 hi1 -> hcopy hi /=.                                                                (* one word *)
      do 3! (split; 1: smt()).                                                                                                   (* frame and bounds *)
      move=> k hk.                                                                                                               (* a byte below the next word *)
      rewrite Array_wots_lanes_bytes.initiE 1:/# /=.                                                                             (* read work *)
      rewrite WArray_wots_lanes_bytes.get8_set64E 1,2:/#.                                                                        (* read the word write *)
      case: (8 * i{hr} <= k < 8 * (i{hr} + 1)) => hk8 /=.                                                                        (* in the new word or not *)
      * rewrite WArray_wots_sig.get64E W8u8.pack8bE 1:/# W8u8.Pack.initiE 1:/# /=.                                               (* a byte of the read word *)
        by rewrite /init8 WArray_wots_sig.initiE /#.                                                                             (* the chains byte *)
      by rewrite /init8 /get8 WArray_wots_lanes_bytes.initiE 1:/# /= hcopy 1:/#.                                                 (* an older byte *)
    auto => &hr [#] -> -> -> hse hqb -> /=.                                                                                      (* loop entry and exit *)
    split; 1: smt().                                                                                                             (* entry: nothing copied *)
    move=> i0 work0 hi [#] hse' hqb' hi0 hi1 hcopy.                                                                              (* exit state *)
    split; 1: exact hse'.                                                                                                        (* start <= stop *)
    split; 1: exact hqb'.                                                                                                        (* queue built *)
    move=> k0 hk0.                                                                                                               (* a signature byte *)
    apply hcopy.                                                                                                                 (* copied *)
    smt().                                                                                                                       (* all words done *)
  seq 3 : (chains = _ch /\ pkseed = _ps /\ adrs = _a
      /\ (forall c, 0 <= c < spx_len => to_uint _st.[c] <= to_uint _en.[c])
      /\ qbuilt queue st en nq_s _st _en /\ q_s = W32.zero
      /\ forall c, 0 <= c < spx_len => slot work c = chain_in _ch c).                                                            (* the slots hold the chains *)
  - while (chains = _ch /\ pkseed = _ps /\ adrs = _a
        /\ (forall c, 0 <= c < spx_len => to_uint _st.[c] <= to_uint _en.[c])
        /\ qbuilt queue st en nq_s _st _en /\ q_s = W32.zero
        /\ wots_sig %/ 8 <= i /\ inc = (spx_len + 1) * spx_n %/ 8
        /\ forall k, 0 <= k < wots_sig => work.[k] = chains.[k]).                                                                (* padding keeps the copy *)
    + auto => &hr [#] -> -> -> hse hqb -> hi0 -> hcopy hi /=.                                                                    (* one zero word *)
      do 3! (split; 1: smt()).                                                                                                   (* frame and bounds *)
      move=> k hk.                                                                                                               (* a signature byte *)
      rewrite Array_wots_lanes_bytes.initiE 1:/# /=.                                                                             (* read work *)
      rewrite WArray_wots_lanes_bytes.get8_set64E 1,2:/#.                                                                        (* read the word write *)
      rewrite (_ : !(8 * i{hr} <= k < 8 * (i{hr} + 1))) 1:/# /=.                                                                 (* the write is above it *)
      by rewrite /init8 /get8 WArray_wots_lanes_bytes.initiE 1:/# /= hcopy.                                                      (* unchanged *)
    auto => &hr [#] -> -> -> hse hqb -> hcopy /=.                                                                                (* loop entry and exit *)
    split; 1: smt().                                                                                                             (* entry *)
    move=> i0 work0 hi [#] hse' hqb' hi0 hcopy'.                                                                                 (* exit state *)
    split; 1: exact hse'.                                                                                                        (* start <= stop *)
    split; 1: exact hqb'.                                                                                                        (* queue built *)
    move=> c hc.                                                                                                                 (* a real chain *)
    rewrite /slot /chain_in.                                                                                                     (* both as byte sequences *)
    apply eq_in_mkseq => t ht /=.                                                                                                (* bytewise *)
    rewrite (_ : c < spx_len) 1:/# /= hcopy' //.                                                                                 (* the copied byte *)
    have : (c + 1) * spx_n <= spx_len * spx_n by apply StdOrder.IntOrder.ler_wpmul2r; smt().                                     (* slot c inside the signature *)
    smt().                                                                                                                       (* in range *)
  while (chains = _ch /\ pkseed = _ps /\ adrs = _a
      /\ (forall c, 0 <= c < spx_len => to_uint _st.[c] <= to_uint _en.[c])
      /\ qbuilt queue st en nq_s _st _en /\ q_s = W32.zero
      /\ (forall c, 0 <= c < spx_len => slot work c = chain_in _ch c)
      /\ 0 <= j <= 4
      /\ forall j0, 0 <= j0 < j => to_uint lchain.[j0] = spx_len /\ lpos.[j0] = W32.zero /\ lstop.[j0] = W32.zero).              (* first j lanes idle *)
  - wp.                                                                                                                          (* lane j set to the dummy chain *)
    while (true).                                                                                                                (* zeroing cur changes nothing tracked *)
    + by auto.                                                                                                                   (* trivially *)
    auto => &hr [#] -> -> -> hse hqb -> hw hj0 hj1 hlanes hj /=.                                                                 (* one lane *)
    move=> w0 _.                                                                                                                 (* after the zeroing *)
    do 4! (split; 1: smt()).                                                                                                     (* frame and bounds *)
    move=> j0 hj0'.                                                                                                              (* a lane up to j *)
    rewrite !Array4.get_setE 1..3:/#.                                                                                            (* read the sets *)
    case: (j0 = j{hr}) => hjj /=.                                                                                                (* the new lane or not *)
    + by rewrite W32.of_uintK modz_small /#.                                                                                     (* new: chain len *)
    smt().                                                                                                                       (* older lane *)
  auto => &hr [#] -> -> -> hse hqb -> hw /=.                                                                                     (* loop entry and exit *)
  split; 1: smt().                                                                                                               (* entry *)
  move=> j0 lchain0 lpos0 lstop0 hj [#] hse' hqb' hw' hj0 hj1 hlanes.                                                            (* exit state *)
  do 3! (split; 1: assumption).                                                                                                  (* frame *)
  move=> j1 hj1'.                                                                                                                (* a lane *)
  apply hlanes.                                                                                                                  (* idle *)
  smt().                                                                                                                         (* all four done *)
seq 2 : (chains = _ch /\ pkseed = _ps /\ adrs = _a
    /\ (forall c, 0 <= c < spx_len => to_uint _st.[c] <= to_uint _en.[c])
    /\ qbuilt queue st en nq_s _st _en /\ q_s = W32.zero
    /\ (forall c, 0 <= c < spx_len => slot work c = chain_in _ch c)
    /\ (forall j, 0 <= j < 4 => to_uint lchain.[j] = spx_len /\ lpos.[j] = W32.zero /\ lstop.[j] = W32.zero)
    /\ seed = _ps /\ adrs_s = _a).
- ecall (Adrs.adrs_clone_correct adrs).                                                                                          (* the ADRS copy is ADRS (AdrsT) *)
  ecall (Hash.copy_nbytes_correct pkseed).                                                                                       (* the PK.seed copy is PK.seed (HashT) *)
  by auto.                                                                                                                       (* the rest is unchanged *)
seq 6 : (qbuilt queue st en nq_s _st _en /\ seed = _ps /\ adrs_s = _a /\ to_uint q <= to_uint nq_s
    /\ lanes_ok _ch _st _en (to_list _ps) (adrs_of _a) queue nq_s
         {| ls_pos = lpos; ls_stop = lstop; ls_chain = lchain; ls_cur = cur; ls_work = work; ls_q = q; ls_act = act |} 4).
- while (qbuilt queue st en nq_s _st _en /\ seed = _ps /\ adrs_s = _a /\ nq = nq_s /\ one = W32.one
      /\ 0 <= j <= 4 /\ to_uint q <= to_uint nq_s
      /\ lanes_ok _ch _st _en (to_list _ps) (adrs_of _a) queue nq_s
           {| ls_pos = lpos; ls_stop = lstop; ls_chain = lchain; ls_cur = cur; ls_work = work; ls_q = q; ls_act = act |} j).     (* lanes 0 .. j stepped *)
  + exists* lpos, lstop, lchain, cur, work, q, act, j.                                                                           (* the lanes before the step *)
    elim* => lp0 ls0 lc0 cu0 wk0 q0 a0 j0.                                                                                       (* as logical values *)
    conseq (_ : lpos = lp0 /\ lstop = ls0 /\ lchain = lc0 /\ cur = cu0 /\ work = wk0 /\ q = q0 /\ act = a0 /\ j = j0
        /\ qbuilt queue st en nq_s _st _en /\ seed = _ps /\ adrs_s = _a /\ nq = nq_s /\ one = W32.one /\ 0 <= j0 < 4
        /\ to_uint q0 <= to_uint nq_s
        /\ lanes_ok _ch _st _en (to_list _ps) (adrs_of _a) queue nq_s
             {| ls_pos = lp0; ls_stop = ls0; ls_chain = lc0; ls_cur = cu0; ls_work = wk0; ls_q = q0; ls_act = a0 |} j0
        ==> qbuilt queue st en nq_s _st _en /\ seed = _ps /\ adrs_s = _a /\ nq = nq_s /\ one = W32.one /\ j = j0 + 1
        /\ {| ls_pos = lpos; ls_stop = lstop; ls_chain = lchain; ls_cur = cur; ls_work = work; ls_q = q; ls_act = act |}
           = lstep queue st en nq_s
               {| ls_pos = lp0; ls_stop = ls0; ls_chain = lc0; ls_cur = cu0; ls_work = wk0; ls_q = q0; ls_act = a0 |} j0).       (* the body is lstep *)
    * by move=> &hr [#] <- <- <- <- <- <- <- <- *; smt().                                                                        (* pre: the same state *)
    * move=> &hr [#] <- <- <- <- <- <- <- <- hqb hse ha hnq hone hj0 hj1 hq hok hj4.                                             (* post: the state after lstep *)
      move=> act0 cur0 j1 lc' lp' ls' q1 wk' [#] _ _ _ _ _ -> hrec.                                                              (* the new lanes *)
      do 5! (split; 1: assumption).                                                                                              (* frame *)
      split; 1: smt().                                                                                                           (* j + 1 <= 4 *)
      split.                                                                                                                     (* the queue head stays below nq *)
      - have -> : q1 = nhead (fun k => lp0.[k]) (fun k => ls0.[k]) q0 nq_s{hr} j0.                                               (* the new head *)
        + by move/(congr1 (fun s => s.`ls_q)): hrec; rewrite /lstep /=.                                                          (* from lstep *)
        have := nhead_bounds (fun k => lp0.[k]) (fun k => ls0.[k]) q0 q0 nq_s{hr} j0 _ _; 1: smt().                              (* between q0 and nq *)
        + by move: hqb; rewrite /qbuilt; smt().                                                                                  (* nq <= len *)
        smt().                                                                                                                   (* so below nq *)
      rewrite hrec.                                                                                                              (* the lanes after the step *)
      by apply lane_step.                                                                                                        (* lane_step *)
    seq 11 : (lpos = lp0 /\ lstop = ls0 /\ lchain = lc0 /\ cur = cu0 /\ work = wk0 /\ q = q0 /\ act = a0 /\ j = j0
        /\ qbuilt queue st en nq_s _st _en /\ seed = _ps /\ adrs_s = _a /\ nq = nq_s /\ one = W32.one /\ 0 <= j0 < 4
        /\ to_uint q0 <= to_uint nq_s
        /\ lanes_ok _ch _st _en (to_list _ps) (adrs_of _a) queue nq_s
             {| ls_pos = lp0; ls_stop = ls0; ls_chain = lc0; ls_cur = cu0; ls_work = wk0; ls_q = q0; ls_act = a0 |} j0
        /\ to_uint lc0.[j0] <= spx_len
        /\ p = adv (fun k => lp0.[k]) (fun k => ls0.[k]) j0 /\ e = ls0.[j0] /\ c = lc0.[j0]
        /\ to_uint off = to_uint lc0.[j0] * spx_n /\ inc = spx_n %/ 8 /\ w = 0).                                                 (* lane j advanced, its slot offset *)
    * auto => &hr [#] -> -> -> -> -> -> -> -> hqb -> -> -> -> hj0 hj1 hq hok /=.                                                 (* straight-line code *)
      have hc : to_uint lc0.[j0] <= spx_len.                                                                                     (* lane j's chain is at most len *)
      - move: hok; rewrite /lanes_ok /= => [#] _ hhi *.                                                                          (* lane j not yet stepped *)
        by have := hhi j0 _; [smt() | rewrite /lane_at; smt()].                                                                  (* idle or real *)
      rewrite hqb hq hok hc /= /SLH64.protect_32 /adv /=.                                                                        (* the lane values *)
      split; 1: smt().                                                                                                           (* bounds *)
      rewrite W64.to_uintM to_uint_zeroextu64 W64.of_uintK.                                                                      (* the offset c * n *)
      rewrite (modz_small spx_n) 1:/#.                                                                                           (* n is small *)
      rewrite modz_small //.                                                                                                     (* so is c * n *)
      by case: hn => [|[|]] ->; smt(W32.to_uint_cmp).                                                                            (* c * n < 2^64 *)
    seq 1 : (lpos = lp0 /\ lstop = ls0 /\ lchain = lc0 /\ cur = cu0 /\ q = q0 /\ act = a0 /\ j = j0
        /\ qbuilt queue st en nq_s _st _en /\ seed = _ps /\ adrs_s = _a /\ nq = nq_s /\ one = W32.one /\ 0 <= j0 < 4
        /\ to_uint q0 <= to_uint nq_s
        /\ lanes_ok _ch _st _en (to_list _ps) (adrs_of _a) queue nq_s
             {| ls_pos = lp0; ls_stop = ls0; ls_chain = lc0; ls_cur = cu0; ls_work = wk0; ls_q = q0; ls_act = a0 |} j0
        /\ to_uint lc0.[j0] <= spx_len
        /\ p = adv (fun k => lp0.[k]) (fun k => ls0.[k]) j0 /\ e = ls0.[j0] /\ c = lc0.[j0]
        /\ work = wput wk0 (to_uint lc0.[j0]) cu0 j0).                                                                           (* lane j saved to slot c *)
    * while (lpos = lp0 /\ lstop = ls0 /\ lchain = lc0 /\ cur = cu0 /\ q = q0 /\ act = a0 /\ j = j0
          /\ qbuilt queue st en nq_s _st _en /\ seed = _ps /\ adrs_s = _a /\ nq = nq_s /\ one = W32.one /\ 0 <= j0 < 4
          /\ to_uint q0 <= to_uint nq_s
          /\ lanes_ok _ch _st _en (to_list _ps) (adrs_of _a) queue nq_s
               {| ls_pos = lp0; ls_stop = ls0; ls_chain = lc0; ls_cur = cu0; ls_work = wk0; ls_q = q0; ls_act = a0 |} j0
          /\ to_uint lc0.[j0] <= spx_len
          /\ p = adv (fun k => lp0.[k]) (fun k => ls0.[k]) j0 /\ e = ls0.[j0] /\ c = lc0.[j0]
          /\ to_uint off = to_uint lc0.[j0] * spx_n /\ inc = spx_n %/ 8 /\ 0 <= w <= inc
          /\ forall k, 0 <= k < wots_lanes_bytes => work.[k] =
               if to_uint lc0.[j0] * spx_n <= k < to_uint lc0.[j0] * spx_n + 8 * w
               then cu0.[j0 * spx_n + (k - to_uint lc0.[j0] * spx_n)] else wk0.[k]).                                             (* first w words copied *)
      - auto => &hr [#] -> -> -> -> -> -> -> hqb -> -> -> -> hj0 hj1 hq hok hc -> -> -> hoff -> hw0 hw1 hwk hw /=.               (* one word *)
        do 6! (split; 1: smt()).                                                                                                 (* frame and bounds *)
        have hcn : to_uint lc0.[j0] * spx_n + spx_n <= wots_lanes_bytes.                                                         (* slot c inside work *)
        + by rewrite /wots_lanes_bytes hwl; case: hn => [|[|]] ->; smt().                                                        (* c <= len *)
        have hjn : j0 * spx_n + spx_n <= sk_bytes.                                                                               (* lane j inside cur *)
        + by rewrite /sk_bytes; case: hn => [|[|]] ->; smt().                                                                    (* j < 4 *)
        have h8 : 8 * (spx_n %/ 8) = spx_n by case: hn => [|[|]] ->.                                                             (* n is a multiple of 8 *)
        have hwb : wots_lanes_bytes <= 4096.                                                                                     (* work is small *)
        + by rewrite /wots_lanes_bytes hwl; case: hn => [|[|]] ->; smt().                                                        (* (len + 1) * n *)
        have hc0 : 0 <= to_uint lc0.[j0] * spx_n by smt(W32.to_uint_cmp).                                                        (* the slot offset *)
        have hofw : to_uint (off{hr} + W64.of_int (8 * w{hr})) = to_uint lc0.[j0] * spx_n + 8 * w{hr}.                           (* the word offset *)
        + by rewrite W64.to_uintD_small W64.of_uintK (modz_small (8 * w{hr})) /#.                                                (* no overflow *)
        split; 1: smt().                                                                                                         (* w + 1 <= n / 8 *)
        move=> k hk.                                                                                                             (* a work byte *)
        rewrite Array_wots_lanes_bytes.initiE 1:/# /=.                                                                           (* read work *)
        rewrite hofw WArray_wots_lanes_bytes.get8_set64_directE; 1,2: smt().                                                     (* read the word write *)
        case: (to_uint lc0.[j0] * spx_n + 8 * w{hr} <= k < to_uint lc0.[j0] * spx_n + 8 * w{hr} + 8) => hk8 /=.                  (* in the new word or not *)
        + rewrite /get64_direct W8u8.pack8bE 1:/# W8u8.Pack.initiE 1:/# /=.                                                      (* a byte of the read word *)
          rewrite /init8 WArray_sk_bytes.initiE 1:/# /=.                                                                         (* the cur byte *)
          rewrite (_ : to_uint lc0.[j0] * spx_n <= k < to_uint lc0.[j0] * spx_n + 8 * (w{hr} + 1)) 1:/# /=.                      (* in the copied part *)
          congr; ring.                                                                                                           (* same index *)
        rewrite /init8 /get8 WArray_wots_lanes_bytes.initiE 1:/# /= hwk //.                                                      (* an older byte *)
        smt().                                                                                                                   (* same range *)
      auto => &hr [#] -> -> -> -> -> -> -> -> hqb -> -> -> -> hj0 hj1 hq hok hc -> -> -> hoff -> -> /=.                          (* loop entry and exit *)
      rewrite hqb hq hok hc hoff /=.                                                                                             (* frame *)
      split; 1: smt().                                                                                                           (* entry: nothing copied *)
      move=> w0 work0 hw [#] _ _ hw0 hw1' hwk'.                                                                                  (* exit state *)
      split; 1: smt().                                                                                                           (* j < 4 *)
      apply Array_wots_lanes_bytes.tP => k hk.                                                                                   (* bytewise *)
      rewrite /wput Array_wots_lanes_bytes.initiE // /= hwk' //.                                                                 (* the copied bytes *)
      have -> : 8 * w0 = spx_n by case: hn => [|[|]] h; smt().                                                                   (* all n bytes *)
      by [].                                                                                                                     (* wput *)
    seq 20 : (lpos = lp0 /\ lstop = ls0 /\ lchain = lc0 /\ cur = cu0 /\ q = q0 /\ act = a0 /\ j = j0
        /\ qbuilt queue st en nq_s _st _en /\ seed = _ps /\ adrs_s = _a /\ nq = nq_s /\ one = W32.one /\ 0 <= j0 < 4
        /\ work = wput wk0 (to_uint lc0.[j0]) cu0 j0
        /\ (fin <> W32.zero) = fin (fun k => lp0.[k]) (fun k => ls0.[k]) j0
        /\ go = (if fin (fun k => lp0.[k]) (fun k => ls0.[k]) j0 /\ q0 \ult nq_s then W32.one else W32.zero)
        /\ nc = queue.[to_uint q0] /\ to_uint nc <= spx_len
        /\ c = (if fin (fun k => lp0.[k]) (fun k => ls0.[k]) j0 then nc else lc0.[j0])
        /\ p = nposj (fun k => lp0.[k]) (fun k => ls0.[k]) (fun k => queue.[k]) (fun k => st.[k]) q0 j0
        /\ e = nstopj (fun k => lp0.[k]) (fun k => ls0.[k]) (fun k => queue.[k]) (fun k => en.[k]) q0 j0
        /\ to_uint off = to_uint nc * spx_n /\ inc = spx_n %/ 8 /\ w = 0).                                                       (* the refill decision *)
    * auto => &hr [#] -> -> -> -> -> -> -> hqb -> -> -> -> hj0 hj1 hq hok hc -> -> -> -> /=.                                     (* straight-line code *)
      rewrite /SLH64.protect_32 !to_uint_zeroextu64 /=.                                                                          (* indices *)
      rewrite /SLH64.protect_32 /= !neq01 and01 hqb /=.                                                                          (* the flags as conditions *)
      have hnc : to_uint queue{hr}.[to_uint q0] <= spx_len.                                                                      (* the next chain is at most len *)
      - move: hqb; rewrite /qbuilt => [#] _ hqn _ _ _ hall _ _.                                                                  (* the queue *)
        case: (to_uint q0 = to_uint nq_s{hr}) => [-> | hlt]; 1: by rewrite hqn W32.of_uintK modz_small /#.                       (* the dummy entry *)
        by have := hall (to_uint q0) _; smt(W32.to_uint_cmp).                                                                    (* a real entry *)
      rewrite /nposj /nstopj /fin /= hnc /= hj0 hj1 /=.                                                                          (* the model of the lane step *)
      rewrite W64.to_uintM to_uint_zeroextu64 W64.of_uintK (modz_small spx_n) 1:/# modz_small //.                                (* the offset nc * n *)
      by case: hn => [|[|]] ->; smt(W32.to_uint_cmp).                                                                            (* no overflow *)
    seq 1 : (lpos = lp0 /\ lstop = ls0 /\ lchain = lc0 /\ q = q0 /\ act = a0 /\ j = j0
        /\ qbuilt queue st en nq_s _st _en /\ seed = _ps /\ adrs_s = _a /\ nq = nq_s /\ one = W32.one /\ 0 <= j0 < 4
        /\ work = wput wk0 (to_uint lc0.[j0]) cu0 j0
        /\ go = (if fin (fun k => lp0.[k]) (fun k => ls0.[k]) j0 /\ q0 \ult nq_s then W32.one else W32.zero)
        /\ nc = queue.[to_uint q0]
        /\ c = (if fin (fun k => lp0.[k]) (fun k => ls0.[k]) j0 then nc else lc0.[j0])
        /\ p = nposj (fun k => lp0.[k]) (fun k => ls0.[k]) (fun k => queue.[k]) (fun k => st.[k]) q0 j0
        /\ e = nstopj (fun k => lp0.[k]) (fun k => ls0.[k]) (fun k => queue.[k]) (fun k => en.[k]) q0 j0
        /\ cur = if fin (fun k => lp0.[k]) (fun k => ls0.[k]) j0 then cget cu0 j0 work (to_uint nc) else cu0).                   (* slot nc loaded if finished *)
    * while (lpos = lp0 /\ lstop = ls0 /\ lchain = lc0 /\ q = q0 /\ act = a0 /\ j = j0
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
               then work.[to_uint nc * spx_n + (k - j0 * spx_n)] else cu0.[k]).                                                  (* first w words loaded *)
      - auto => &hr [#] -> -> -> -> -> -> hqb -> -> -> -> hj0 hj1 -> hfin -> -> hnc -> -> -> hoff -> hw0 hw1 hcur hw /=.         (* one word *)
        rewrite hqb hfin hnc hoff hj0 hj1 /=.                                                                                    (* frame *)
        split; 1: smt().                                                                                                         (* w + 1 <= n / 8 *)
        have hjn : j0 * spx_n + spx_n <= sk_bytes.                                                                               (* lane j inside cur *)
        + by rewrite /sk_bytes; case: hn => [|[|]] ->; smt().                                                                    (* j < 4 *)
        have hcn : to_uint queue{hr}.[to_uint q0] * spx_n + spx_n <= wots_lanes_bytes.                                           (* slot nc inside work *)
        + by rewrite /wots_lanes_bytes hwl; case: hn => [|[|]] ->; smt().                                                        (* nc <= len *)
        have h8 : 8 * (spx_n %/ 8) = spx_n by case: hn => [|[|]] ->.                                                             (* n is a multiple of 8 *)
        have hwb : wots_lanes_bytes <= 4096.                                                                                     (* work is small *)
        + by rewrite /wots_lanes_bytes hwl; case: hn => [|[|]] ->; smt().                                                        (* (len + 1) * n *)
        have hj0n : 0 <= j0 * spx_n by smt().                                                                                    (* the lane offset *)
        have hc0 : 0 <= to_uint queue{hr}.[to_uint q0] * spx_n by smt(W32.to_uint_cmp).                                          (* the slot offset *)
        have hofw : to_uint (off{hr} + W64.of_int (8 * w{hr})) = to_uint queue{hr}.[to_uint q0] * spx_n + 8 * w{hr}.             (* the word offset *)
        + by rewrite W64.to_uintD_small W64.of_uintK (modz_small (8 * w{hr})) /#.                                                (* no overflow *)
        move=> k hk.                                                                                                             (* a cur byte *)
        rewrite Array_sk_bytes.initiE 1:/# /= WArray_sk_bytes.get8_set64_directE; 1,2: smt().                                    (* read the word write *)
        case: (j0 * spx_n + 8 * w{hr} <= k < j0 * spx_n + 8 * w{hr} + 8) => hk8 /=.                                              (* in the new word or not *)
        + case: (Top.fin (fun k => lp0.[k]) (fun k => ls0.[k]) j0) => hF.                                                        (* lane j finished or not *)
          * rewrite hF /= hofw /get64_direct W8u8.pack8bE 1:/# W8u8.Pack.initiE 1:/# /=.                                         (* a byte of the slot word *)
            rewrite /init8 WArray_wots_lanes_bytes.initiE 1:/# /=.                                                               (* the work byte *)
            rewrite (_ : j0 * spx_n <= k < j0 * spx_n + 8 * (w{hr} + 1)) 1:/# /=.                                                (* in the loaded part *)
            congr; ring.                                                                                                         (* same index *)
          rewrite hF /= /get64_direct W8u8.pack8bE 1:/# W8u8.Pack.initiE 1:/# /=.                                                (* a byte of the lane word *)
          rewrite /init8 WArray_sk_bytes.initiE 1:/# /= hcur 1:/# hF /=.                                                         (* the old cur byte *)
          congr; ring.                                                                                                           (* same index *)
        rewrite /init8 /get8 WArray_sk_bytes.initiE 1:/# /= hcur //.                                                             (* an older byte *)
        smt().                                                                                                                   (* same range *)
      auto => &hr [#] -> -> -> -> -> -> -> hqb -> -> -> -> hj0 hj1 -> hfin -> -> hnc -> -> -> hoff -> -> /=.                     (* loop entry and exit *)
      rewrite hqb hfin hnc hoff hj0 hj1 /=.                                                                                      (* frame *)
      split; 1: smt().                                                                                                           (* entry: nothing loaded *)
      move=> cur0 w0 hw [#] hw0 hw1 hcur.                                                                                        (* exit state *)
      have h8 : 8 * (spx_n %/ 8) = spx_n by case: hn => [|[|]] ->.                                                               (* n is a multiple of 8 *)
      case: (Top.fin (fun k => lp0.[k]) (fun k => ls0.[k]) j0) => hF /=.                                                         (* lane j finished or not *)
      - apply Array_sk_bytes.tP => k hk.                                                                                         (* bytewise *)
        rewrite hF /= /cget Array_sk_bytes.initiE // /= hcur // hF /=.                                                           (* the loaded bytes *)
        smt().                                                                                                                   (* all n bytes *)
      apply Array_sk_bytes.tP => k hk.                                                                                           (* bytewise *)
      by rewrite hcur // hF.                                                                                                     (* cur unchanged *)
    by auto => &hr [#] -> -> -> -> -> -> hqb -> -> -> -> hj0 hj1 -> -> -> -> -> -> -> /=.                                        (* the new lane state is lstep *)
  auto => &hr [#] _ _ _ hse hqb hqs hw hidle hs ha /=.                                                                           (* loop entry and exit *)
  rewrite hqs hs ha /=.                                                                                                          (* the state before the loop *)
  split.                                                                                                                         (* entry: all lanes idle *)
  + split; 1: exact hqb.                                                                                                         (* queue built *)
    split; 1: smt(W32.to_uint_cmp).                                                                                              (* head 0 <= nq *)
    rewrite /lanes_ok /=.                                                                                                        (* the parts of lanes_ok *)
    split; 1: smt().                                                                                                             (* no lane stepped yet *)
    split.                                                                                                                       (* each lane idle *)
    * move=> k hk.                                                                                                               (* lane k *)
      by rewrite /lane_at; left; apply hidle; smt().                                                                             (* on the dummy chain *)
    split; 1: smt().                                                                                                             (* no lane stepped yet *)
    split.                                                                                                                       (* all on the dummy chain *)
    * by rewrite /ldistinct => j1 j2 hj1 hj2 _; have := hidle j1 hj1; smt().                                                     (* no real chain *)
    split; last by rewrite /bcnt StdBigop.Bigint.BIA.big_geq.                                                                    (* no busy lane counted *)
    rewrite /work_ok => c hc.                                                                                                    (* slot c *)
    have hsl : slot work{hr} c = cval _ch _st (to_list _ps) (adrs_of _a) c (to_uint _st.[c]).                                    (* holds the chain input *)
    * by rewrite hw // /cval /= chain0_from.                                                                                     (* zero steps *)
    split; 1: by move=> _; exact hsl.                                                                                            (* waiting: at its start *)
    move=> hnw _.                                                                                                                (* not waiting *)
    have hse' : to_uint _st.[c] = to_uint _en.[c].                                                                               (* then start = stop *)
    * case: (to_uint _st.[c] < to_uint _en.[c]) => hlt; 2: smt().                                                                (* start < stop *)
      move: hqb; rewrite /qbuilt => [#] _ _ _ _ _ _ _ hall.                                                                      (* would be queued *)
      have [k [hk hqk]] := hall c hc hlt.                                                                                        (* at index k *)
      by move: hnw; rewrite /waiting; smt().                                                                                     (* so waiting *)
    by rewrite hsl hse'.                                                                                                         (* at its stop *)
  move=> act0 cur0 j0 lchain0 lpos0 lstop0 q0 work0 hj [#] hqb' hj0 hj1 hq0 hok.                                                 (* exit state *)
  have hj4 : j0 = 4 by smt().                                                                                                    (* all four lanes stepped *)
  by rewrite -hj4.                                                                                                               (* the invariant at 4 *)
seq 2 : (qbuilt queue st en nq_s _st _en /\ seed = _ps /\ adrs_s = _a /\ to_uint q_s <= to_uint nq_s
    /\ lanes_ok _ch _st _en (to_list _ps) (adrs_of _a) queue nq_s
         {| ls_pos = lpos; ls_stop = lstop; ls_chain = lchain; ls_cur = cur; ls_work = work; ls_q = q_s; ls_act = act |} 4).
- by auto => &hr /=; rewrite /SLH64.protect_32.                                                                                  (* the head saved, act unprotected *)
seq 1 : (qbuilt queue st en nq_s _st _en /\ seed = _ps /\ adrs_s = _a /\ to_uint q_s <= to_uint nq_s
    /\ lanes_ok _ch _st _en (to_list _ps) (adrs_of _a) queue nq_s
         {| ls_pos = lpos; ls_stop = lstop; ls_chain = lchain; ls_cur = cur; ls_work = work; ls_q = q_s; ls_act = act |} 4
    /\ act = W32.zero).
- while (qbuilt queue st en nq_s _st _en /\ seed = _ps /\ adrs_s = _a /\ to_uint q_s <= to_uint nq_s
      /\ lanes_ok _ch _st _en (to_list _ps) (adrs_of _a) queue nq_s
           {| ls_pos = lpos; ls_stop = lstop; ls_chain = lchain; ls_cur = cur; ls_work = work; ls_q = q_s; ls_act = act |} 4).   (* all lanes at the start of a round *)
  + seq 2 : (qbuilt queue st en nq_s _st _en /\ seed = _ps /\ adrs_s = _a /\ to_uint q_s <= to_uint nq_s
        /\ lanes_ok _ch _st _en (to_list _ps) (adrs_of _a) queue nq_s
             {| ls_pos = lpos; ls_stop = lstop; ls_chain = lchain; ls_cur = cur; ls_work = work; ls_q = q_s; ls_act = act |} 4
        /\ forall l, 0 <= l < 4 => w67.[2 * l] = lchain.[l] /\ w67.[2 * l + 1] = lpos.[l]).                                      (* w67: the chain and hash address of each lane *)
    * while (qbuilt queue st en nq_s _st _en /\ seed = _ps /\ adrs_s = _a /\ to_uint q_s <= to_uint nq_s
          /\ lanes_ok _ch _st _en (to_list _ps) (adrs_of _a) queue nq_s
               {| ls_pos = lpos; ls_stop = lstop; ls_chain = lchain; ls_cur = cur; ls_work = work; ls_q = q_s; ls_act = act |} 4
          /\ 0 <= j <= 4 /\ forall l, 0 <= l < j => w67.[2 * l] = lchain.[l] /\ w67.[2 * l + 1] = lpos.[l]).                     (* first j lanes written *)
      - auto => &hr [#] hqb hs ha hq hok hj0 hj1 hw hj /=.                                                                       (* one lane *)
        rewrite hqb hs ha hq hok /=.                                                                                             (* frame *)
        split; 1: smt().                                                                                                         (* bounds *)
        move=> l hl'.                                                                                                            (* a lane up to j *)
        rewrite !Array8.get_setE 1..4:/#.                                                                                        (* read the writes *)
        smt().                                                                                                                   (* lane j or an older lane *)
      auto => &hr [#] hqb hs ha hq hok _ /=.                                                                                     (* loop entry and exit *)
      rewrite hqb hs ha hq hok /=.                                                                                               (* frame *)
      split; 1: smt().                                                                                                           (* entry: no lane written *)
      move=> j0 w67_0 hj [#] hj0 hj1 hw l hl'.                                                                                   (* exit state *)
      apply hw; smt().                                                                                                           (* all four lanes written *)
    seq 7 : (qbuilt queue st en nq_s _st _en /\ seed = _ps /\ adrs_s = _a /\ nq = nq_s /\ one = W32.one
        /\ 0 <= j <= 4 /\ to_uint q <= to_uint nq_s
        /\ lanes_ok _ch _st _en (to_list _ps) (adrs_of _a) queue nq_s
             {| ls_pos = lpos; ls_stop = lstop; ls_chain = lchain; ls_cur = cur; ls_work = work; ls_q = q; ls_act = act |} j).   (* the lane loop invariant at lane 0 *)
    * wp.                                                                                                                        (* the resets after the hash *)
      ecall (Hash.thash_x4_io_correct (to_list seed) adrs_s w67 cur).                                                            (* one hash in each lane (HashT) *)
      auto => &hr [#] hqb hs ha hq hok hw cur' hcur /=.                                                                          (* the hashed lanes *)
      rewrite hqb hq /=.                                                                                                         (* frame *)
      move: (lanes_hash _ch _st _en (to_list _ps) _a w67{hr} queue{hr} nq_s{hr} _ cur' _ hok).                                   (* lanes_hash *)
      - move=> l hl'.                                                                                                            (* lane l *)
        rewrite /= -hs -ha.                                                                                                      (* PK.seed and ADRS *)
        by have := hw l hl'; have := hcur l hl'.                                                                                 (* its addresses and hash *)
      by [].                                                                                                                     (* the lanes one step further *)
    seq 1 : (qbuilt queue st en nq_s _st _en /\ seed = _ps /\ adrs_s = _a /\ to_uint q <= to_uint nq_s
        /\ lanes_ok _ch _st _en (to_list _ps) (adrs_of _a) queue nq_s
             {| ls_pos = lpos; ls_stop = lstop; ls_chain = lchain; ls_cur = cur; ls_work = work; ls_q = q; ls_act = act |} 4).   (* all lanes stepped *)
    * while (qbuilt queue st en nq_s _st _en /\ seed = _ps /\ adrs_s = _a /\ nq = nq_s /\ one = W32.one
          /\ 0 <= j <= 4 /\ to_uint q <= to_uint nq_s
          /\ lanes_ok _ch _st _en (to_list _ps) (adrs_of _a) queue nq_s
               {| ls_pos = lpos; ls_stop = lstop; ls_chain = lchain; ls_cur = cur; ls_work = work; ls_q = q; ls_act = act |} j). (* lanes 0 .. j stepped *)
      - exists* lpos, lstop, lchain, cur, work, q, act, j.                                                                       (* the lanes before the step *)
        elim* => lp0 ls0 lc0 cu0 wk0 q0 a0 j0.                                                                                   (* as logical values *)
        conseq (_ : lpos = lp0 /\ lstop = ls0 /\ lchain = lc0 /\ cur = cu0 /\ work = wk0 /\ q = q0 /\ act = a0 /\ j = j0
            /\ qbuilt queue st en nq_s _st _en /\ seed = _ps /\ adrs_s = _a /\ nq = nq_s /\ one = W32.one /\ 0 <= j0 < 4
            /\ to_uint q0 <= to_uint nq_s
            /\ lanes_ok _ch _st _en (to_list _ps) (adrs_of _a) queue nq_s
                 {| ls_pos = lp0; ls_stop = ls0; ls_chain = lc0; ls_cur = cu0; ls_work = wk0; ls_q = q0; ls_act = a0 |} j0
            ==> qbuilt queue st en nq_s _st _en /\ seed = _ps /\ adrs_s = _a /\ nq = nq_s /\ one = W32.one /\ j = j0 + 1
            /\ {| ls_pos = lpos; ls_stop = lstop; ls_chain = lchain; ls_cur = cur; ls_work = work; ls_q = q; ls_act = act |}
               = lstep queue st en nq_s
                   {| ls_pos = lp0; ls_stop = ls0; ls_chain = lc0; ls_cur = cu0; ls_work = wk0; ls_q = q0; ls_act = a0 |} j0).   (* the body is lstep *)
        + by move=> &hr [#] <- <- <- <- <- <- <- <- *; smt().                                                                    (* pre: the same state *)
        + move=> &hr [#] <- <- <- <- <- <- <- <- hqb hse ha hnq hone hj0 hj1 hq hok hj4.                                         (* post: the state after lstep *)
          move=> act0 cur0 j1 lc' lp' ls' q1 wk' [#] _ _ _ _ _ -> hrec.                                                          (* the new lanes *)
          do 5! (split; 1: assumption).                                                                                          (* frame *)
          split; 1: smt().                                                                                                       (* j + 1 <= 4 *)
          split.                                                                                                                 (* the queue head stays below nq *)
          * have -> : q1 = nhead (fun k => lp0.[k]) (fun k => ls0.[k]) q0 nq_s{hr} j0.                                           (* the new head *)
            - by move/(congr1 (fun s => s.`ls_q)): hrec; rewrite /lstep /=.                                                      (* from lstep *)
            have := nhead_bounds (fun k => lp0.[k]) (fun k => ls0.[k]) q0 q0 nq_s{hr} j0 _ _; 1: smt().                          (* between q0 and nq *)
            - by move: hqb; rewrite /qbuilt; smt().                                                                              (* nq <= len *)
            smt().                                                                                                               (* so below nq *)
          rewrite hrec.                                                                                                          (* the lanes after the step *)
          by apply lane_step.                                                                                                    (* lane_step *)
        seq 11 : (lpos = lp0 /\ lstop = ls0 /\ lchain = lc0 /\ cur = cu0 /\ work = wk0 /\ q = q0 /\ act = a0 /\ j = j0
            /\ qbuilt queue st en nq_s _st _en /\ seed = _ps /\ adrs_s = _a /\ nq = nq_s /\ one = W32.one /\ 0 <= j0 < 4
            /\ to_uint q0 <= to_uint nq_s
            /\ lanes_ok _ch _st _en (to_list _ps) (adrs_of _a) queue nq_s
                 {| ls_pos = lp0; ls_stop = ls0; ls_chain = lc0; ls_cur = cu0; ls_work = wk0; ls_q = q0; ls_act = a0 |} j0
            /\ to_uint lc0.[j0] <= spx_len
            /\ p = adv (fun k => lp0.[k]) (fun k => ls0.[k]) j0 /\ e = ls0.[j0] /\ c = lc0.[j0]
            /\ to_uint off = to_uint lc0.[j0] * spx_n /\ inc = spx_n %/ 8 /\ w = 0).                                             (* lane j advanced, its slot offset *)
        + auto => &hr [#] -> -> -> -> -> -> -> -> hqb -> -> -> -> hj0 hj1 hq hok /=.                                             (* straight-line code *)
          have hc : to_uint lc0.[j0] <= spx_len.                                                                                 (* lane j's chain is at most len *)
          * move: hok; rewrite /lanes_ok /= => [#] _ hhi *.                                                                      (* lane j not yet stepped *)
            by have := hhi j0 _; [smt() | rewrite /lane_at; smt()].                                                              (* idle or real *)
          rewrite hqb hq hok hc /= /SLH64.protect_32 /adv /=.                                                                    (* the lane values *)
          split; 1: smt().                                                                                                       (* bounds *)
          rewrite W64.to_uintM to_uint_zeroextu64 W64.of_uintK.                                                                  (* the offset c * n *)
          rewrite (modz_small spx_n) 1:/#.                                                                                       (* n is small *)
          rewrite modz_small //.                                                                                                 (* so is c * n *)
          by case: hn => [|[|]] ->; smt(W32.to_uint_cmp).                                                                        (* c * n < 2^64 *)
        seq 1 : (lpos = lp0 /\ lstop = ls0 /\ lchain = lc0 /\ cur = cu0 /\ q = q0 /\ act = a0 /\ j = j0
            /\ qbuilt queue st en nq_s _st _en /\ seed = _ps /\ adrs_s = _a /\ nq = nq_s /\ one = W32.one /\ 0 <= j0 < 4
            /\ to_uint q0 <= to_uint nq_s
            /\ lanes_ok _ch _st _en (to_list _ps) (adrs_of _a) queue nq_s
                 {| ls_pos = lp0; ls_stop = ls0; ls_chain = lc0; ls_cur = cu0; ls_work = wk0; ls_q = q0; ls_act = a0 |} j0
            /\ to_uint lc0.[j0] <= spx_len
            /\ p = adv (fun k => lp0.[k]) (fun k => ls0.[k]) j0 /\ e = ls0.[j0] /\ c = lc0.[j0]
            /\ work = wput wk0 (to_uint lc0.[j0]) cu0 j0).                                                                       (* lane j saved to slot c *)
        + while (lpos = lp0 /\ lstop = ls0 /\ lchain = lc0 /\ cur = cu0 /\ q = q0 /\ act = a0 /\ j = j0
              /\ qbuilt queue st en nq_s _st _en /\ seed = _ps /\ adrs_s = _a /\ nq = nq_s /\ one = W32.one /\ 0 <= j0 < 4
              /\ to_uint q0 <= to_uint nq_s
              /\ lanes_ok _ch _st _en (to_list _ps) (adrs_of _a) queue nq_s
                   {| ls_pos = lp0; ls_stop = ls0; ls_chain = lc0; ls_cur = cu0; ls_work = wk0; ls_q = q0; ls_act = a0 |} j0
              /\ to_uint lc0.[j0] <= spx_len
              /\ p = adv (fun k => lp0.[k]) (fun k => ls0.[k]) j0 /\ e = ls0.[j0] /\ c = lc0.[j0]
              /\ to_uint off = to_uint lc0.[j0] * spx_n /\ inc = spx_n %/ 8 /\ 0 <= w <= inc
              /\ forall k, 0 <= k < wots_lanes_bytes => work.[k] =
                   if to_uint lc0.[j0] * spx_n <= k < to_uint lc0.[j0] * spx_n + 8 * w
                   then cu0.[j0 * spx_n + (k - to_uint lc0.[j0] * spx_n)] else wk0.[k]).                                         (* first w words copied *)
          * auto => &hr [#] -> -> -> -> -> -> -> hqb -> -> -> -> hj0 hj1 hq hok hc -> -> -> hoff -> hw0 hw1 hwk hw /=.           (* one word *)
            do 6! (split; 1: smt()).                                                                                             (* frame and bounds *)
            have hcn : to_uint lc0.[j0] * spx_n + spx_n <= wots_lanes_bytes.                                                     (* slot c inside work *)
            - by rewrite /wots_lanes_bytes hwl; case: hn => [|[|]] ->; smt().                                                    (* c <= len *)
            have hjn : j0 * spx_n + spx_n <= sk_bytes.                                                                           (* lane j inside cur *)
            - by rewrite /sk_bytes; case: hn => [|[|]] ->; smt().                                                                (* j < 4 *)
            have h8 : 8 * (spx_n %/ 8) = spx_n by case: hn => [|[|]] ->.                                                         (* n is a multiple of 8 *)
            have hwb : wots_lanes_bytes <= 4096.                                                                                 (* work is small *)
            - by rewrite /wots_lanes_bytes hwl; case: hn => [|[|]] ->; smt().                                                    (* (len + 1) * n *)
            have hc0 : 0 <= to_uint lc0.[j0] * spx_n by smt(W32.to_uint_cmp).                                                    (* the slot offset *)
            have hofw : to_uint (off{hr} + W64.of_int (8 * w{hr})) = to_uint lc0.[j0] * spx_n + 8 * w{hr}.                       (* the word offset *)
            - by rewrite W64.to_uintD_small W64.of_uintK (modz_small (8 * w{hr})) /#.                                            (* no overflow *)
            split; 1: smt().                                                                                                     (* w + 1 <= n / 8 *)
            move=> k hk.                                                                                                         (* a work byte *)
            rewrite Array_wots_lanes_bytes.initiE 1:/# /=.                                                                       (* read work *)
            rewrite hofw WArray_wots_lanes_bytes.get8_set64_directE; 1,2: smt().                                                 (* read the word write *)
            case: (to_uint lc0.[j0] * spx_n + 8 * w{hr} <= k < to_uint lc0.[j0] * spx_n + 8 * w{hr} + 8) => hk8 /=.              (* in the new word or not *)
            - rewrite /get64_direct W8u8.pack8bE 1:/# W8u8.Pack.initiE 1:/# /=.                                                  (* a byte of the read word *)
              rewrite /init8 WArray_sk_bytes.initiE 1:/# /=.                                                                     (* the cur byte *)
              rewrite (_ : to_uint lc0.[j0] * spx_n <= k < to_uint lc0.[j0] * spx_n + 8 * (w{hr} + 1)) 1:/# /=.                  (* in the copied part *)
              congr; ring.                                                                                                       (* same index *)
            rewrite /init8 /get8 WArray_wots_lanes_bytes.initiE 1:/# /= hwk //.                                                  (* an older byte *)
            smt().                                                                                                               (* same range *)
          auto => &hr [#] -> -> -> -> -> -> -> -> hqb -> -> -> -> hj0 hj1 hq hok hc -> -> -> hoff -> -> /=.                      (* loop entry and exit *)
          rewrite hqb hq hok hc hoff /=.                                                                                         (* frame *)
          split; 1: smt().                                                                                                       (* entry: nothing copied *)
          move=> w0 work0 hw [#] _ _ hw0 hw1' hwk'.                                                                              (* exit state *)
          split; 1: smt().                                                                                                       (* j < 4 *)
          apply Array_wots_lanes_bytes.tP => k hk.                                                                               (* bytewise *)
          rewrite /wput Array_wots_lanes_bytes.initiE // /= hwk' //.                                                             (* the copied bytes *)
          have -> : 8 * w0 = spx_n by case: hn => [|[|]] h; smt().                                                               (* all n bytes *)
          by [].                                                                                                                 (* wput *)
        seq 20 : (lpos = lp0 /\ lstop = ls0 /\ lchain = lc0 /\ cur = cu0 /\ q = q0 /\ act = a0 /\ j = j0
            /\ qbuilt queue st en nq_s _st _en /\ seed = _ps /\ adrs_s = _a /\ nq = nq_s /\ one = W32.one /\ 0 <= j0 < 4
            /\ work = wput wk0 (to_uint lc0.[j0]) cu0 j0
            /\ (fin <> W32.zero) = fin (fun k => lp0.[k]) (fun k => ls0.[k]) j0
            /\ go = (if fin (fun k => lp0.[k]) (fun k => ls0.[k]) j0 /\ q0 \ult nq_s then W32.one else W32.zero)
            /\ nc = queue.[to_uint q0] /\ to_uint nc <= spx_len
            /\ c = (if fin (fun k => lp0.[k]) (fun k => ls0.[k]) j0 then nc else lc0.[j0])
            /\ p = nposj (fun k => lp0.[k]) (fun k => ls0.[k]) (fun k => queue.[k]) (fun k => st.[k]) q0 j0
            /\ e = nstopj (fun k => lp0.[k]) (fun k => ls0.[k]) (fun k => queue.[k]) (fun k => en.[k]) q0 j0
            /\ to_uint off = to_uint nc * spx_n /\ inc = spx_n %/ 8 /\ w = 0).                                                   (* the refill decision *)
        + auto => &hr [#] -> -> -> -> -> -> -> hqb -> -> -> -> hj0 hj1 hq hok hc -> -> -> -> /=.                                 (* straight-line code *)
          rewrite /SLH64.protect_32 !to_uint_zeroextu64 /=.                                                                      (* indices *)
          rewrite /SLH64.protect_32 /= !neq01 and01 hqb /=.                                                                      (* the flags as conditions *)
          have hnc : to_uint queue{hr}.[to_uint q0] <= spx_len.                                                                  (* the next chain is at most len *)
          * move: hqb; rewrite /qbuilt => [#] _ hqn _ _ _ hall _ _.                                                              (* the queue *)
            case: (to_uint q0 = to_uint nq_s{hr}) => [-> | hlt]; 1: by rewrite hqn W32.of_uintK modz_small /#.                   (* the dummy entry *)
            by have := hall (to_uint q0) _; smt(W32.to_uint_cmp).                                                                (* a real entry *)
          rewrite /nposj /nstopj /fin /= hnc /= hj0 hj1 /=.                                                                      (* the model of the lane step *)
          rewrite W64.to_uintM to_uint_zeroextu64 W64.of_uintK (modz_small spx_n) 1:/# modz_small //.                            (* the offset nc * n *)
          by case: hn => [|[|]] ->; smt(W32.to_uint_cmp).                                                                        (* no overflow *)
        seq 1 : (lpos = lp0 /\ lstop = ls0 /\ lchain = lc0 /\ q = q0 /\ act = a0 /\ j = j0
            /\ qbuilt queue st en nq_s _st _en /\ seed = _ps /\ adrs_s = _a /\ nq = nq_s /\ one = W32.one /\ 0 <= j0 < 4
            /\ work = wput wk0 (to_uint lc0.[j0]) cu0 j0
            /\ go = (if fin (fun k => lp0.[k]) (fun k => ls0.[k]) j0 /\ q0 \ult nq_s then W32.one else W32.zero)
            /\ nc = queue.[to_uint q0]
            /\ c = (if fin (fun k => lp0.[k]) (fun k => ls0.[k]) j0 then nc else lc0.[j0])
            /\ p = nposj (fun k => lp0.[k]) (fun k => ls0.[k]) (fun k => queue.[k]) (fun k => st.[k]) q0 j0
            /\ e = nstopj (fun k => lp0.[k]) (fun k => ls0.[k]) (fun k => queue.[k]) (fun k => en.[k]) q0 j0
            /\ cur = if fin (fun k => lp0.[k]) (fun k => ls0.[k]) j0 then cget cu0 j0 work (to_uint nc) else cu0).               (* slot nc loaded if finished *)
        + while (lpos = lp0 /\ lstop = ls0 /\ lchain = lc0 /\ q = q0 /\ act = a0 /\ j = j0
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
                   then work.[to_uint nc * spx_n + (k - j0 * spx_n)] else cu0.[k]).                                              (* first w words loaded *)
          * auto => &hr [#] -> -> -> -> -> -> hqb -> -> -> -> hj0 hj1 -> hfin -> -> hnc -> -> -> hoff -> hw0 hw1 hcur hw /=.     (* one word *)
            rewrite hqb hfin hnc hoff hj0 hj1 /=.                                                                                (* frame *)
            split; 1: smt().                                                                                                     (* w + 1 <= n / 8 *)
            have hjn : j0 * spx_n + spx_n <= sk_bytes.                                                                           (* lane j inside cur *)
            - by rewrite /sk_bytes; case: hn => [|[|]] ->; smt().                                                                (* j < 4 *)
            have hcn : to_uint queue{hr}.[to_uint q0] * spx_n + spx_n <= wots_lanes_bytes.                                       (* slot nc inside work *)
            - by rewrite /wots_lanes_bytes hwl; case: hn => [|[|]] ->; smt().                                                    (* nc <= len *)
            have h8 : 8 * (spx_n %/ 8) = spx_n by case: hn => [|[|]] ->.                                                         (* n is a multiple of 8 *)
            have hwb : wots_lanes_bytes <= 4096.                                                                                 (* work is small *)
            - by rewrite /wots_lanes_bytes hwl; case: hn => [|[|]] ->; smt().                                                    (* (len + 1) * n *)
            have hj0n : 0 <= j0 * spx_n by smt().                                                                                (* the lane offset *)
            have hc0 : 0 <= to_uint queue{hr}.[to_uint q0] * spx_n by smt(W32.to_uint_cmp).                                      (* the slot offset *)
            have hofw : to_uint (off{hr} + W64.of_int (8 * w{hr})) = to_uint queue{hr}.[to_uint q0] * spx_n + 8 * w{hr}.         (* the word offset *)
            - by rewrite W64.to_uintD_small W64.of_uintK (modz_small (8 * w{hr})) /#.                                            (* no overflow *)
            move=> k hk.                                                                                                         (* a cur byte *)
            rewrite Array_sk_bytes.initiE 1:/# /= WArray_sk_bytes.get8_set64_directE; 1,2: smt().                                (* read the word write *)
            case: (j0 * spx_n + 8 * w{hr} <= k < j0 * spx_n + 8 * w{hr} + 8) => hk8 /=.                                          (* in the new word or not *)
            - case: (Top.fin (fun k => lp0.[k]) (fun k => ls0.[k]) j0) => hF.                                                    (* lane j finished or not *)
              * rewrite hF /= hofw /get64_direct W8u8.pack8bE 1:/# W8u8.Pack.initiE 1:/# /=.                                     (* a byte of the slot word *)
                rewrite /init8 WArray_wots_lanes_bytes.initiE 1:/# /=.                                                           (* the work byte *)
                rewrite (_ : j0 * spx_n <= k < j0 * spx_n + 8 * (w{hr} + 1)) 1:/# /=.                                            (* in the loaded part *)
                congr; ring.                                                                                                     (* same index *)
              rewrite hF /= /get64_direct W8u8.pack8bE 1:/# W8u8.Pack.initiE 1:/# /=.                                            (* a byte of the lane word *)
              rewrite /init8 WArray_sk_bytes.initiE 1:/# /= hcur 1:/# hF /=.                                                     (* the old cur byte *)
              congr; ring.                                                                                                       (* same index *)
            rewrite /init8 /get8 WArray_sk_bytes.initiE 1:/# /= hcur //.                                                         (* an older byte *)
            smt().                                                                                                               (* same range *)
          auto => &hr [#] -> -> -> -> -> -> -> hqb -> -> -> -> hj0 hj1 -> hfin -> -> hnc -> -> -> hoff -> -> /=.                 (* loop entry and exit *)
          rewrite hqb hfin hnc hoff hj0 hj1 /=.                                                                                  (* frame *)
          split; 1: smt().                                                                                                       (* entry: nothing loaded *)
          move=> cur0 w0 hw [#] hw0 hw1 hcur.                                                                                    (* exit state *)
          have h8 : 8 * (spx_n %/ 8) = spx_n by case: hn => [|[|]] ->.                                                           (* n is a multiple of 8 *)
          case: (Top.fin (fun k => lp0.[k]) (fun k => ls0.[k]) j0) => hF /=.                                                     (* lane j finished or not *)
          * apply Array_sk_bytes.tP => k hk.                                                                                     (* bytewise *)
            rewrite hF /= /cget Array_sk_bytes.initiE // /= hcur // hF /=.                                                       (* the loaded bytes *)
            smt().                                                                                                               (* all n bytes *)
          apply Array_sk_bytes.tP => k hk.                                                                                       (* bytewise *)
          by rewrite hcur // hF.                                                                                                 (* cur unchanged *)
        by auto => &hr [#] -> -> -> -> -> -> hqb -> -> -> -> hj0 hj1 -> -> -> -> -> -> -> /=.                                    (* the new lane state is lstep *)
      auto => &hr [#] hqb hs ha hnq hone hj0 hj1 hq hok /=.                                                                      (* loop entry and exit *)
      rewrite hqb hs ha hnq hone hj0 hj1 hq hok /=.                                                                              (* entry: the invariant *)
      move=> act0 cur0 j0 lchain0 lpos0 lstop0 q0 work0 hj [#] hj0' hj1' hq0 hok'.                                               (* exit state *)
      have hj4 : j0 = 4 by smt().                                                                                                (* all four lanes stepped *)
      by rewrite -hj4.                                                                                                           (* the invariant at 4 *)
    by auto => &hr /=; rewrite /SLH64.protect_32.                                                                                (* the head saved, act unprotected *)
  by auto.                                                                                                                       (* the invariant, and act = 0 on exit *)
seq 3 : ((forall c, 0 <= c < spx_len => slot work c = cval _ch _st (to_list _ps) (adrs_of _a) c (to_uint _en.[c]))
    /\ inc = wots_sig %/ 8 /\ i = 0).                                                                                            (* every slot holds its chain at its stop *)
- auto => &hr [#] _ _ _ _ hok hact /= c hc.                                                                                      (* no lane busy *)
  by have := lanes_done _ _ _ _ _ _ _ _ c hok hact hc.                                                                           (* lanes_done *)
have hws : wots_sig = spx_len * spx_n by rewrite /wots_sig.                                                                      (* the signature size *)
have h8 : 8 * (wots_sig %/ 8) = wots_sig.                                                                                        (* whole words *)
- by rewrite hws; case: hn => [|[|]] -> /#.                                                                                      (* n is a multiple of 8 *)
while ((forall c, 0 <= c < spx_len => slot work c = cval _ch _st (to_list _ps) (adrs_of _a) c (to_uint _en.[c]))
    /\ inc = wots_sig %/ 8 /\ 0 <= i <= inc /\ forall k, 0 <= k < 8 * i => chains.[k] = work.[k]).                               (* first i words copied back *)
- auto => &hr [#] hsl -> hi0 hi1 hcopy hi /=.                                                                                    (* one word *)
  split; 1: exact hsl.                                                                                                           (* the slots *)
  split; 1: smt().                                                                                                               (* bounds *)
  move=> k hk.                                                                                                                   (* a byte below the next word *)
  rewrite Array_wots_sig.initiE 1:/# /= WArray_wots_sig.get8_set64E 1,2:/#.                                                      (* read the word write *)
  case: (8 * i{hr} <= k < 8 * (i{hr} + 1)) => hk8 /=.                                                                            (* in the new word or not *)
  + rewrite WArray_wots_lanes_bytes.get64E W8u8.pack8bE 1:/# W8u8.Pack.initiE 1:/# /=.                                           (* a byte of the read word *)
    by rewrite /init8 WArray_wots_lanes_bytes.initiE /#.                                                                         (* the work byte *)
  by rewrite /init8 /get8 WArray_wots_sig.initiE 1:/# /= hcopy 1:/#.                                                             (* an older byte *)
auto => &hr [#] hsl -> -> /=.                                                                                                    (* loop entry and exit *)
split; 1: smt().                                                                                                                 (* entry: nothing copied *)
move=> chains0 i0 hi [#] _ hi0 hi1 hcopy c hc.                                                                                   (* exit state, chain c *)
rewrite -hsl // /slot.                                                                                                           (* its work slot *)
apply eq_in_mkseq => t ht /=.                                                                                                    (* bytewise *)
apply hcopy.                                                                                                                     (* copied *)
have : (c + 1) * spx_n <= spx_len * spx_n by apply StdOrder.IntOrder.ler_wpmul2r; smt().                                         (* slot c inside the signature *)
smt().                                                                                                                           (* in range *)
qed.

(* The same for the wrapper __wots_chains_refill_x4. *)
lemma wots_chains_refill_x4_wrap_correct (_ch : W8.t Array_wots_sig.t) (_st _en : W32.t Array_spx_len.t)
                                         (_ps : W8.t Array_spx_n.t) (_a : W32.t Array8.t) :
  hoare [ M.__wots_chains_refill_x4 :
       chains = _ch /\ start = _st /\ stop = _en /\ pkseed = _ps /\ adrs = _a
    /\ (forall c, 0 <= c < spx_len => to_uint _st.[c] <= to_uint _en.[c])
    ==>
       forall c, 0 <= c < spx_len =>
         mkseq (fun t => res.[c * spx_n + t]) spx_n = cval _ch _st (to_list _ps) (adrs_of _a) c (to_uint _en.[c]) ].
proof.
proc.                                                             (* replace the procedure by its body *)
wp.                                                               (* the copy of the result *)
by call (wots_chains_refill_x4_correct _ch _st _en _ps _a); auto. (* the one call *)
qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 7: wots_sign(M, SK.seed, PK.seed, ADRS): the len chain values,
   chain i advanced by the i-th digit of wots_digits M.

   formosa-xmss: Correctness_WOTS.wots_sign_seed_addr (__wots_sign ~
   WOTS.sign_seed): the closest one; the secret values come from the PRF as
   in SLH-DSA. *)

(* Termination: __wots_sign always terminates. *)
lemma wots_sign_terminates : islossless M.__wots_sign.
proof.
proc.              (* replace the procedure by its body *)
wp.                (* the copies of the result *)
call wots_sign_ll. (* the one call terminates *)
by auto.           (* the copies of the arguments *)
qed.

(* Correctness: if __wots_sign terminates, its result is the one of the
   specification (partial correctness). *)
lemma wots_sign_correct (_m _sk_seed _pk_seed : bytes) (_a : adrs) :
  hoare [ M.__wots_sign :
       to_list m = _m
    /\ to_list skseed = _sk_seed
    /\ to_list pkseed = _pk_seed
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = wots_sign R.p _m _sk_seed _pk_seed _a ].
proof.
proc.                                                                                                                  (* the wrapper *)
inline M.wots_sign.                                                                                                    (* and the signing body *)
wp.                                                                                                                    (* the copy of the signature *)
ecall (wots_chains_refill_x4_wrap_correct sig_wots0 start lengths pkseed0 adrs0).                                      (* the chains from 0 to the digits *)
while (0 <= j <= spx_len /\ pos = W32.zero /\ forall k, 0 <= k < j => start.[k] = W32.zero).                           (* every chain starts at 0 *)
- auto => &hr [#] hj0 hj1 -> hst hj /=.                                                                                (* one start set to 0 *)
  split; 1: smt().                                                                                                     (* j stays in range *)
  move=> k hk.                                                                                                         (* start k *)
  rewrite Array_spx_len.get_setE 1:/#.                                                                                 (* is the new or an old entry *)
  smt().                                                                                                               (* both 0 *)
wp.                                                                                                                    (* the loop counter *)
ecall (wots_sk_x4_wrap_correct skseed0 pkseed0 skadrs).                                                                (* the secret chain starts (PRF) *)
ecall (Adrs.setKeyPairAddress_correct (adrs_of skadrs) (to_uint kpa)).                                                 (* skADRS keypair address *)
ecall (Adrs.getKeyPairAddress_correct (adrs_of adrs0)).                                                                (* the keypair address of ADRS *)
ecall (Adrs.setTypeAndClear_correct (adrs_of skadrs) 5).                                                               (* skADRS type WOTS_PRF *)
ecall (Adrs.adrs_clone_correct adrs0).                                                                                 (* skADRS a copy of ADRS *)
ecall (Enc.wots_digits_correct (to_list m0)).                                                                          (* the base-w digits of the message *)
wp.                                                                                                                    (* the argument copies *)
skip.                                                                                                                  (* to the logic *)
move=> &hr [#] hm hsk hps ha /=.                                                                                       (* the arguments *)
move=> lens hlens _ -> ak5 hak5 kpa1 hkpa1 ak hak sk hsk'.                                                             (* the call results *)
split; 1: smt().                                                                                                       (* the loop invariant holds at entry *)
move=> j0 st0 hj [#] hj0 hj1 hst.                                                                                      (* the state after the loop *)
have hst0 : forall c, 0 <= c < spx_len => st0.[c] = W32.zero by smt().                                                 (* all starts are 0 *)
split; 1: by move=> c hc; rewrite hst0 //; smt(W32.to_uint_cmp).                                                       (* so start <= stop *)
move=> _ r hr.                                                                                                         (* the chain ends r *)
have hl := spx_len_bounds.                                                                                             (* len is 35..67 *)
have hn := Hash.spx_n_cases.                                                                                           (* n is 16, 24 or 32 *)
have hlgw : R.p.`lgw = 4 by smt(p_family).                                                                             (* lg w = 4 *)
have hlen : len R.p = spx_len.                                                                                         (* len of the spec *)
- rewrite /len /spx_len.                                                                                               (* is len1 + len2 *)
  have -> : len1 R.p = spx_len1 by rewrite /len1 /spx_len1 /spx_n /cdiv hlgw; smt(p_family).                           (* len_1 = 2n *)
  by rewrite /len2; smt(p_family Validate_Params.gen_len2_16 Validate_Params.gen_len2_24 Validate_Params.gen_len2_32). (* len_2 = 3 *)
have hsizeP : forall ps s a, size (PRF R.p ps s a) = spx_n.                                                            (* PRF gives n bytes *)
- by move=> ps s a; rewrite /PRF Hash.p_shake /= FIPS202_Bytes.size_shake256 /#.                                       (* SHAKE256 to n bytes *)
have hsizeC : forall x d ps a, size x = spx_n => 0 <= d => size a = 32 => size (chain R.p x 0 d ps a) = spx_n.         (* a chain keeps n bytes *)
- move=> x d ps a hx hd ha'.                                                                                           (* d steps *)
  case: (d = 0) => [-> | hd0]; 1: by rewrite chain0.                                                                   (* none: the input *)
  rewrite (_ : d = (d - 1) + 1) 1:/# chain_step //; 1: smt().                                                          (* else the last step *)
  by rewrite /F Hash.p_shake /= FIPS202_Bytes.size_shake256 /#.                                                        (* is SHAKE256 to n bytes *)
have hdig : forall c, 0 <= c < spx_len => to_uint lens.[c] = nth 0 (wots_digits R.p _m) c.                             (* the digits are the spec's *)
- move=> c hc.                                                                                                         (* digit c *)
  have := congr1 (fun l => nth 0 l c) _ _ hlens.                                                                       (* entry c of both lists *)
  rewrite /= (nth_map W32.zero) ?Array_spx_len.size_to_list 1:/#.                                                      (* of the mapped array *)
  rewrite /Array_spx_len.to_list nth_mkseq 1:/# /= => ->.                                                              (* is lens.[c] *)
  by rewrite -hm.                                                                                                      (* of the message _m *)
have hws : wots_sig = spx_len * spx_n by rewrite /wots_sig.                                                            (* the size of a signature *)
rewrite /wots_sign /= hlen.                                                                                            (* the spec signature *)
apply (eq_from_nth W8.zero).                                                                                           (* byte by byte *)
- rewrite Array_wots_sig.size_to_list (EclibExtra.size_flatten' spx_n).                                                (* len n bytes *)
  + move=> x /mapP [c [hc ->]] /=.                                                                                     (* each chain *)
    apply hsizeC; 1: exact hsizeP.                                                                                     (* has n bytes *)
    * by have := hdig c _; [smt(mem_range) | smt(W32.to_uint_cmp)].                                                    (* a digit is >= 0 *)
    by apply size_setChainAddress; rewrite -ha /= size_adrs_of.                                                        (* an ADRS is 32 bytes *)
  by rewrite size_map size_range /#.                                                                                   (* and there are len chains *)
move=> i; rewrite Array_wots_sig.size_to_list => hi.                                                                   (* byte i *)
pose c := i %/ spx_n.                                                                                                  (* of chain i div n *)
pose t := i %% spx_n.                                                                                                  (* at i mod n *)
have hct : i = c * spx_n + t by rewrite /c /t; smt(divz_eq).                                                           (* i = c n + t *)
have hc : 0 <= c < spx_len.                                                                                            (* c is a chain *)
- rewrite /c; split; 1: smt(divz_ge0).                                                                                 (* c >= 0 *)
  by move=> _; rewrite ltz_divLR /#.                                                                                   (* c < len, as i < len n *)
have ht : 0 <= t < spx_n by rewrite /t; smt(modz_ge0 ltz_pmod).                                                        (* t is a byte of it *)
rewrite (BitEncoding.BitChunking.nth_flatten W8.zero spx_n).                                                           (* byte t of chain c *)
- apply/List.allP => x /mapP [c' [hc' ->]] /=.                                                                         (* each chain *)
  apply hsizeC; 1: exact hsizeP.                                                                                       (* has n bytes *)
  + by have := hdig c' _; [smt(mem_range) | smt(W32.to_uint_cmp)].                                                     (* a digit is >= 0 *)
  by apply size_setChainAddress; rewrite -ha /= size_adrs_of.                                                          (* an ADRS is 32 bytes *)
rewrite -/c -/t.                                                                                                       (* as c and t *)
rewrite (nth_map 0 []) /=; 1: by rewrite size_range /#.                                                                (* the spec chain c *)
rewrite nth_range 1:/# /=.                                                                                             (* for chain index c *)
rewrite /Array_wots_sig.to_list nth_mkseq 1:/# /=.                                                                     (* byte i of r *)
have -> : r.[i] = nth W8.zero (cval sk st0 (to_list pkseed{hr}) (adrs_of adrs{hr}) c (to_uint lens.[c])) t.            (* is byte t of chain c of r *)
- by rewrite -(hr c hc) nth_mkseq //= hct.                                                                             (* by the refill *)
rewrite /cval hst0 // W32.to_uint0 /= hdig // -hps -ha /=.                                                             (* chain c from 0, digit c steps *)
congr; congr.                                                                                                          (* the same chain on the same input *)
apply (eq_from_nth W8.zero).                                                                                           (* the secret chain start *)
- by rewrite /chain_in size_mkseq hsizeP /#.                                                                           (* n bytes each *)
move=> k; rewrite /chain_in size_mkseq => hk.                                                                          (* byte k *)
rewrite nth_mkseq 1:/# /= (_ : c < spx_len) 1:/# /= hsk' 1,2:/#.                                                       (* byte k of the PRF output *)
rewrite -hsk /=.                                                                                                       (* SK.seed *)
congr.                                                                                                                 (* the same PRF *)
congr.                                                                                                                 (* on the same ADRS *)
rewrite adrs_of_chain_hash W32.to_uint0 W32.of_uintK modz_small 1:/#.                                                  (* chain address c, hash address 0 *)
rewrite hak hak5 hkpa1 /WOTS_PRF.                                                                                      (* of the secret-key ADRS *)
by rewrite keyed_hash0 1:size_adrs_of.                                                                                 (* whose hash address is already 0 *)
qed.

(* Completeness: __wots_sign always terminates, with the result of the
   specification (total correctness: wots_sign_terminates and
   wots_sign_correct together). *)
lemma wots_sign_complete (_m _sk_seed _pk_seed : bytes) (_a : adrs) :
  phoare [ M.__wots_sign :
       to_list m = _m
    /\ to_list skseed = _sk_seed
    /\ to_list pkseed = _pk_seed
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = wots_sign R.p _m _sk_seed _pk_seed _a ] = 1%r.
proof. by conseq wots_sign_terminates (wots_sign_correct _m _sk_seed _pk_seed _a). qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 8: wots_pkFromSig(sig, M, PK.seed, ADRS): the WOTS+ public key
   from a signature, each chain completed to w - 1 steps, then T_len.

   formosa-xmss: Correctness_WOTS.pk_from_sig_correct (__wots_pk_from_sig ~
   WOTS.pkFromSig); the signature is an array here, not a pointer into
   memory as there. *)

(* Termination: __wots_pkfromsig always terminates. *)
lemma wots_pkFromSig_terminates : islossless M.__wots_pkfromsig.
proof.
proc.                   (* replace the procedure by its body *)
wp.                     (* the copies of the result *)
call wots_pkfromsig_ll. (* the one call terminates *)
by auto.                (* the copies of the arguments *)
qed.

(* Every WOTS digit of an n-byte message is a base-w digit: 0 <= d < w = 16. *)
lemma wots_digits_range (_m : bytes) (c : int) :
  size _m = spx_n => 0 <= c < spx_len => 0 <= nth 0 (wots_digits R.p _m) c < 16.
proof.
move=> hm hc.                                                                                                                                (* an n-byte message, a chain index *)
have hn := Hash.spx_n_cases.                                                                                                                 (* n is 16, 24 or 32 *)
have hlgw : R.p.`lgw = 4 by smt(p_family).                                                                                                   (* lg w = 4 *)
have hl1 : len1 R.p = spx_len1 by rewrite /len1 /spx_len1 /spx_n /cdiv hlgw; smt(p_family).                                                  (* len_1 = 2n *)
have hl2 : len2 R.p = 3 by rewrite /len2; smt(p_family Validate_Params.gen_len2_16 Validate_Params.gen_len2_24 Validate_Params.gen_len2_32). (* len_2 = 3 *)
have hs1 : spx_len1 = 2 * spx_n by rewrite /spx_len1; smt().                                                                                 (* 2n digits of 4 bits *)
rewrite /wots_digits /= hlgw hl1 hl2.                                                                                                        (* message digits, then checksum digits *)
have hm1 : cdiv (spx_len1 * 4) 8 <= size _m by rewrite hs1 hm /cdiv; smt().                                                                  (* the message has the bytes for them *)
have hsz : size (base_2b _m 4 spx_len1) = spx_len1.                                                                                          (* there are len_1 message digits *)
- rewrite /base_2b base_2b_state //.                                                                                                         (* the closed form of base_2b *)
  by rewrite /= size_mkseq /#.                                                                                                               (* a sequence of len_1 *)
rewrite nth_cat hsz.                                                                                                                         (* digit c is in one of the two parts *)
case: (c < spx_len1) => hc1.                                                                                                                 (* a message digit *)
- by have := base_2b_range _m 4 spx_len1 c _ _ _ => //; smt().                                                                               (* is 4 bits *)
pose cs := toByte _ _.                                                                                                                       (* or a checksum digit *)
have := base_2b_range cs 4 3 (c - spx_len1) _ _ _ => //.                                                                                     (* also 4 bits *)
- smt(spx_len_bounds).                                                                                                                       (* one of the 3 *)
- by rewrite /cs size_toByte.                                                                                                                (* of the 2 checksum bytes *)
qed.

(* Correctness: if __wots_pkfromsig terminates, its result is the one of the
   specification (partial correctness). *)
lemma wots_pkFromSig_correct (_sig _m _pk_seed : bytes) (_a : adrs) :
  hoare [ M.__wots_pkfromsig :
       to_list sig_wots = _sig
    /\ to_list m = _m
    /\ to_list pkseed = _pk_seed
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = wots_pkFromSig R.p _sig _m _pk_seed _a ].
proof.
proc.                                                                                                                  (* the wrapper *)
inline M.wots_pkfromsig.                                                                                               (* and the body *)
wp.                                                                                                                    (* the copy of the result *)
ecall (Hash.T_len_correct (to_list pkseed0) (adrs_of wotspkADRS) (to_list sigvals)).                                   (* line 15: T_len of the chain ends (HashT) *)
wp.                                                                                                                    (* the msf *)
ecall (Adrs.setKeyPairAddress_correct (adrs_of wotspkADRS) (to_uint kpa)).                                             (* line 14: the key pair address (AdrsT) *)
ecall (Adrs.getKeyPairAddress_correct (adrs_of adrs0)).                                                                (* line 14: of ADRS (AdrsT) *)
ecall (Adrs.setTypeAndClear_correct (adrs_of wotspkADRS) 1).                                                           (* line 13: type WOTS_PK (AdrsT) *)
ecall (Adrs.adrs_clone_correct adrs0).                                                                                 (* line 12: a copy of ADRS (AdrsT) *)
wp.                                                                                                                    (* the msf *)
ecall (wots_chains_refill_x4_wrap_correct sigvals lengths stop pkseed0 adrs0).                                         (* lines 8-11: the chains from the digits to w - 1 *)
while (0 <= j <= spx_len /\ pos = W32.of_int 15 /\ forall k, 0 <= k < j => stop.[k] = W32.of_int 15).                  (* every chain stops at 15 *)
- auto => &hr [#] hj0 hj1 -> hst hj /=.                                                                                (* one stop set to 15 *)
  split; 1: smt().                                                                                                     (* j stays in range *)
  move=> k hk.                                                                                                         (* stop k *)
  rewrite Array_spx_len.get_setE 1:/#.                                                                                 (* is the new or an old entry *)
  smt().                                                                                                               (* both 15 *)
wp.                                                                                                                    (* the value 15 *)
while (0 <= j <= wots_sig /\ forall k, 0 <= k < j => sigvals.[k] = sig_wots0.[k]).                                     (* the copy of the signature *)
- auto => &hr [#] hj0 hj1 hsv hj /=.                                                                                   (* one byte copied *)
  split; 1: smt().                                                                                                     (* j stays in range *)
  move=> k hk.                                                                                                         (* byte k *)
  rewrite Array_wots_sig.get_setE 1:/#.                                                                                (* is the new or an old one *)
  smt().                                                                                                               (* both copies *)
wp.                                                                                                                    (* the loop counter *)
ecall (Enc.wots_digits_correct (to_list m0)).                                                                          (* lines 1-7: the base-w digits of the message (EncodingT) *)
wp.                                                                                                                    (* the argument copies *)
skip.                                                                                                                  (* to the logic *)
move=> &hr [#] hsig hm hps ha /=.                                                                                      (* the arguments *)
move=> lens hlens.                                                                                                     (* the digits *)
split; 1: smt().                                                                                                       (* the copy invariant holds at entry *)
move=> j0 sv hj [#] hj0 hj1 hsv.                                                                                       (* the state after the copy *)
have hsv0 : forall k, 0 <= k < wots_sig => sv.[k] = sig_wots{hr}.[k] by smt().                                         (* sv is the signature *)
split; 1: smt().                                                                                                       (* the stop invariant holds at entry *)
move=> j1 st hj' [#] hj1' hj2' hst.                                                                                    (* the state after the stops *)
have hst0 : forall c, 0 <= c < spx_len => st.[c] = W32.of_int 15 by smt().                                             (* all stops are 15 *)
have hl := spx_len_bounds.                                                                                             (* len is 35..67 *)
have hn := Hash.spx_n_cases.                                                                                           (* n is 16, 24 or 32 *)
have hlgw : R.p.`lgw = 4 by smt(p_family).                                                                             (* lg w = 4 *)
have hdig : forall c, 0 <= c < spx_len => to_uint lens.[c] = nth 0 (wots_digits R.p _m) c.                             (* the digits are the spec's *)
- move=> c hc.                                                                                                         (* digit c *)
  have := congr1 (fun l => nth 0 l c) _ _ hlens.                                                                       (* entry c of both lists *)
  rewrite /= (nth_map W32.zero) ?Array_spx_len.size_to_list 1:/#.                                                      (* of the mapped array *)
  rewrite /Array_spx_len.to_list nth_mkseq 1:/# /= => ->.                                                              (* is lens.[c] *)
  by rewrite -hm.                                                                                                      (* of the message _m *)
have hdr : forall c, 0 <= c < spx_len => 0 <= nth 0 (wots_digits R.p _m) c < 16.                                       (* every digit is below w *)
- by move=> c hc; apply wots_digits_range => //; rewrite -hm /= Array_spx_n.size_to_list.                              (* of an n-byte message *)
split; 1: by move=> c hc; rewrite hst0 // hdig // W32.of_uintK modz_small /#.                                          (* so start <= stop *)
move=> _ r hr _ -> ak1 hak1 kpa hkpa ak hak pk hpk.                                                                    (* the call results *)
rewrite hpk /wots_pkFromSig /=.                                                                                        (* T_len against the spec's T_l *)
congr.                                                                                                                 (* T_l of the same arguments *)
- by rewrite -hps.                                                                                                     (* PK.seed *)
- by rewrite hak hak1 hkpa -ha.                                                                                        (* the public-key ADRS (lines 12-14) *)
have hpn : R.p.`n = spx_n by smt(p_family).                                                                            (* n of the spec *)
have hw : w R.p - 1 = 15 by rewrite /w hlgw.                                                                           (* w - 1 = 15 *)
have hlen : len R.p = spx_len.                                                                                         (* len of the spec *)
- rewrite /len /spx_len.                                                                                               (* is len1 + len2 *)
  have -> : len1 R.p = spx_len1 by rewrite /len1 /spx_len1 /spx_n /cdiv hlgw; smt(p_family).                           (* len_1 = 2n *)
  by rewrite /len2; smt(p_family Validate_Params.gen_len2_16 Validate_Params.gen_len2_24 Validate_Params.gen_len2_32). (* len_2 = 3 *)
have hsizeC : forall x i d ps a, size x = spx_n => 0 <= d => size a = 32 => size (chain R.p x i d ps a) = spx_n.       (* a chain keeps n bytes *)
- move=> x i d ps a hx hd ha'.                                                                                         (* d steps from i *)
  case: (d = 0) => [-> | hd0]; 1: by rewrite chain0_from.                                                              (* none: the input *)
  rewrite (_ : d = (d - 1) + 1) 1:/# chain_step_from //; 1: smt().                                                     (* else the last step *)
  by rewrite /F Hash.p_shake /= FIPS202_Bytes.size_shake256 /#.                                                        (* is SHAKE256 to n bytes *)
have hws : wots_sig = spx_len * spx_n by rewrite /wots_sig.                                                            (* the size of a signature *)
have hss : forall c, 0 <= c < spx_len => size (slice _sig (c * spx_n) ((c + 1) * spx_n)) = spx_n.                      (* each signature block is n bytes *)
- move=> c hc; rewrite size_slice; 2: by ring.                                                                         (* (c + 1) n - c n *)
  by rewrite -hsig /= Array_wots_sig.size_to_list; smt().                                                              (* within the signature *)
rewrite hpn hw hlen.                                                                                                   (* the spec's constants *)
apply (eq_from_nth W8.zero).                                                                                           (* byte by byte *)
- rewrite Array_wots_sig.size_to_list (EclibExtra.size_flatten' spx_n).                                                (* len n bytes *)
  + move=> x /mapP [c [hc ->]] /=.                                                                                     (* each chain *)
    have hc' : 0 <= c < spx_len by smt(mem_range).                                                                     (* c is a chain *)
    apply hsizeC; 1: exact hss.                                                                                        (* has n bytes *)
    * smt().                                                                                                           (* 15 - digit >= 0 *)
    by apply size_setChainAddress; rewrite -ha /= size_adrs_of.                                                        (* an ADRS is 32 bytes *)
  by rewrite size_map size_range /#.                                                                                   (* and there are len chains *)
move=> i; rewrite Array_wots_sig.size_to_list => hi.                                                                   (* byte i *)
pose c := i %/ spx_n.                                                                                                  (* of chain i div n *)
pose t := i %% spx_n.                                                                                                  (* at i mod n *)
have hct : i = c * spx_n + t by rewrite /c /t; smt(divz_eq).                                                           (* i = c n + t *)
have hc : 0 <= c < spx_len.                                                                                            (* c is a chain *)
- rewrite /c; split; 1: smt(divz_ge0).                                                                                 (* c >= 0 *)
  by move=> _; rewrite ltz_divLR /#.                                                                                   (* c < len, as i < len n *)
have ht : 0 <= t < spx_n by rewrite /t; smt(modz_ge0 ltz_pmod).                                                        (* t is a byte of it *)
rewrite (BitEncoding.BitChunking.nth_flatten W8.zero spx_n).                                                           (* byte t of chain c *)
- apply/List.allP => x /mapP [c' [hc' ->]] /=.                                                                         (* each chain *)
  have hc'' : 0 <= c' < spx_len by smt(mem_range).                                                                     (* c' is a chain *)
  apply hsizeC; 1: exact hss.                                                                                          (* has n bytes *)
  + smt().                                                                                                             (* 15 - digit >= 0 *)
  by apply size_setChainAddress; rewrite -ha /= size_adrs_of.                                                          (* an ADRS is 32 bytes *)
rewrite -/c -/t.                                                                                                       (* as c and t *)
rewrite (nth_map 0 []) /=; 1: by rewrite size_range /#.                                                                (* the spec chain c *)
rewrite nth_range 1:/# /=.                                                                                             (* for chain index c *)
rewrite /Array_wots_sig.to_list nth_mkseq 1:/# /=.                                                                     (* byte i of r *)
have -> : r.[i] = nth W8.zero (cval sv lens (to_list pkseed{hr}) (adrs_of adrs{hr}) c (to_uint st.[c])) t.             (* is byte t of chain c of r *)
- by rewrite -(hr c hc) nth_mkseq //= hct.                                                                             (* by the refill *)
rewrite /cval hst0 // W32.of_uintK modz_small 1:// hdig // -hps -ha /=.                                                (* chain c from its digit to 15 *)
congr; congr.                                                                                                          (* the same chain on the same input *)
apply (eq_from_nth W8.zero).                                                                                           (* the chain start *)
- by rewrite /chain_in size_mkseq hss /#.                                                                              (* n bytes each *)
move=> k; rewrite /chain_in size_mkseq => hk.                                                                          (* byte k *)
rewrite nth_mkseq 1:/# /= (_ : c < spx_len) 1:/# /=.                                                                   (* of the copy sv *)
rewrite /slice nth_take 1,2:/# nth_drop 1,2:/#.                                                                        (* against byte c n + k of the signature *)
have hck : 0 <= c * spx_n + k < wots_sig.                                                                              (* which is in range *)
- have h0 : 0 <= c * spx_n by apply StdOrder.IntOrder.mulr_ge0; smt().                                                 (* c n >= 0 *)
  have h1 : (c + 1) * spx_n <= spx_len * spx_n by apply StdOrder.IntOrder.ler_pmul2r; smt().                           (* c n + n <= len n *)
  by rewrite hws; smt().                                                                                               (* so c n + k is in the signature *)
rewrite hsv0 // -hsig /Array_wots_sig.to_list nth_mkseq //.                                                            (* the copy is the signature *)
qed.

(* Completeness: __wots_pkfromsig always terminates, with the result of the
   specification (total correctness: wots_pkFromSig_terminates and
   wots_pkFromSig_correct together). *)
lemma wots_pkFromSig_complete (_sig _m _pk_seed : bytes) (_a : adrs) :
  phoare [ M.__wots_pkfromsig :
       to_list sig_wots = _sig
    /\ to_list m = _m
    /\ to_list pkseed = _pk_seed
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = wots_pkFromSig R.p _sig _m _pk_seed _a ] = 1%r.
proof. by conseq wots_pkFromSig_terminates (wots_pkFromSig_correct _sig _m _pk_seed _a). qed.

end WotsShakeT.

(* ==================================================================== *)
(* Wots, for the SHA2 parameter sets with n = 16 (SLH-DSA-SHA2-128s/f). *)
abstract theory WotsSha2sT.

clone import BaseSha2sT.BaseSha2sT as B.

(* The lemmas of AdrsT, EncodingT and HashT, about this same model M. *)
clone AdrsT.AdrsSha2sT         as Adrs with theory B <- B.
clone EncodingT.EncodingSha2sT as Enc  with theory B <- B.
clone HashT.HashSha2sT         as Hash with theory B <- B.
import R.
import Array_adrsc_fors WArray_adrsc_fors Array_fors_kpad8_bytes
 WArray_fors_kpad8_bytes Array_fors_roots Array_fors_sig WArray_fors_sig
 Array_fors_tree_bytes Array_ht_sig Array_idx_leaf_len Array_idx_tree_len
 Array_md_len Array_mgf1_out256 Array_spx_k Array_spx_m Array_spx_sig
 Array_xmss_sig WArray_xmss_sig Array_xmss_stack_bytes WArray_xmss_stack_bytes
 Array_xmss_tree_bytes WArray_xmss_tree_bytes.

(* ------------------------------------------------------------------ *)
(* Supporting lemmas: the chain procedures always terminate. *)

(* The len secret values (wots_sk_x8) always terminate: eight lanes of PRF
   per batch, for 5 batches (len = 35). *)
lemma wots_sk_x8_ll : islossless M.wots_sk_x8.
proof.
proc.                                                (* replace the procedure by its body *)
while (true) (inc - i).                              (* the copy out: variant inc - i *)
- by move=> z; auto => /#.                           (* one word: the variant decreases *)
wp.                                                  (* the counter of the copy *)
while (0 <= to_uint batch <= 5) (5 - to_uint batch). (* the batches: variant 5 - batch *)
- move=> z.                                          (* one batch; z is the variant before it *)
  wp.                                                (* the batch counter, the copy of the lanes *)
  call Hash.f_x8_ll.                                 (* the eight PRFs terminate (HashT) *)
  wp.                                                (* the lanes *)
  call Adrs.adrsc_x8_set_chain_addr_ll.              (* the chain addresses terminate (AdrsT) *)
  auto => &hr [#] hb0 hb1 hlt hz.                    (* batch below 5 *)
  move: hlt; rewrite W64.ultE /= => hlt.             (* as integers *)
  rewrite W64.to_uintD_small /=; smt().              (* batch + 1: no overflow, the variant decreases *)
wp.                                                  (* batch <- 0 *)
call Adrs.adrsc_x8_ll.                               (* the compressed addresses terminate (AdrsT) *)
call Hash.sha256_x8_state_cache_ll.                  (* the cached state terminates (HashT) *)
while (true) (8 - j).                                (* SK.seed in every lane: variant 8 - j *)
- move=> z.                                          (* one lane *)
  wp.                                                (* the lane *)
  call Hash.copy_nbytes_ll.                          (* the copy terminates (HashT) *)
  by auto => /#.                                     (* the variant decreases *)
auto => />.                                          (* the loop conditions *)
move=> j.                                            (* after the lane loop *)
split; 1: smt().                                     (* it ends *)
move=> _.                                            (* then (batch = 0 met the invariant) *)
move=> b.                                            (* after the batch loop *)
rewrite W64.ultE /=.                                 (* as integers *)
smt().                                               (* it ends, and so does the copy out *)
qed.

(* The chains of pkGen (wots_chains_x8) always terminate: w - 1 steps of
   eight lanes per batch, for 5 batches. *)
lemma wots_chains_x8_ll : islossless M.wots_chains_x8.
proof.
proc.                                                (* replace the procedure by its body *)
while (true) (inc - i).                              (* the copy out: variant inc - i *)
- by move=> z; auto => /#.                           (* one word: the variant decreases *)
wp.                                                  (* the counter of the copy *)
while (0 <= to_uint batch <= 5) (5 - to_uint batch). (* the batches: variant 5 - batch *)
- move=> z.                                          (* one batch; z is the variant before it *)
  wp.                                                (* the batch counter *)
  while (0 <= to_uint pos <= 15) (15 - to_uint pos). (* the w - 1 steps: variant 15 - pos *)
  + move=> z'.                                       (* one step; z' is the variant before it *)
    wp.                                              (* the step counter, the copy of the lanes *)
    call Hash.f_x8_io_ll.                            (* the eight Fs terminate (HashT) *)
    wp.                                              (* the lanes *)
    call Adrs.adrsc_x8_set_hash_addr_ll.             (* the hash addresses terminate (AdrsT) *)
    auto => &hr [#] hp0 hp1 hlt hz.                  (* pos below 15 *)
    move: hlt; rewrite W32.ultE /= => hlt.           (* as integers *)
    rewrite W32.to_uintD_small /=; smt().            (* pos + 1: no overflow, the variant decreases *)
  wp.                                                (* pos <- 0, the offset *)
  call Adrs.adrsc_x8_set_chain_addr_ll.              (* the chain addresses terminate (AdrsT) *)
  auto => &hr [#] hb0 hb1 hlt hz.                    (* batch below 5 *)
  move: hlt; rewrite W64.ultE /= => hlt.             (* as integers *)
  move=> p.                                          (* after the steps (pos = 0 met the invariant) *)
  rewrite W32.ultE /=.                               (* as integers *)
  split; 1: smt().                                   (* the step loop ends *)
  move=> _ _.                                        (* then *)
  rewrite W64.to_uintD_small /=; smt().              (* batch + 1: no overflow, the variant decreases *)
wp.                                                  (* batch <- 0 *)
call Adrs.adrsc_x8_ll.                               (* the compressed addresses terminate (AdrsT) *)
call Hash.sha256_x8_state_cache_ll.                  (* the cached state terminates (HashT) *)
while (true) (inc - i).                              (* the zero padding: variant inc - i *)
- by move=> z; auto => /#.                           (* one word: the variant decreases *)
wp.                                                  (* its counter *)
while (true) (inc - i).                              (* the copy in: variant inc - i *)
- by move=> z; auto => /#.                           (* one word: the variant decreases *)
auto => />.                                          (* the loop conditions *)
move=> i.                                            (* after the copy in *)
split; 1: smt().                                     (* it ends *)
move=> _ i0.                                         (* after the padding *)
split; 1: smt().                                     (* it ends *)
move=> _ b.                                          (* after the batch loop *)
rewrite W64.ultE /=.                                 (* as integers *)
smt().                                               (* it ends, and so does the copy out *)
qed.

(* Their wrappers: the secret values ... *)
lemma wots_sk_x8_wrap_ll : islossless M.__wots_sk_x8.
proof.
proc.               (* replace the procedure by its body *)
wp.                 (* the copies of the result *)
call wots_sk_x8_ll. (* the one call terminates *)
by auto.            (* the copies of the arguments *)
qed.

(* ... and the chains of pkGen. *)
lemma wots_chains_x8_wrap_ll : islossless M.__wots_chains_x8.
proof.
proc.                   (* replace the procedure by its body *)
wp.                     (* the copies of the result *)
call wots_chains_x8_ll. (* the one call terminates *)
by auto.                (* the copies of the arguments *)
qed.

(* pkGen without its wrapper always terminates: ADRS operations, the
   secret values, the chains and T_len, in sequence. *)
lemma wots_pkgen_ll : islossless M.wots_pkgen.
proof.
proc.                                   (* replace the procedure by its body *)
wp.                                     (* the copy of the result *)
call Hash.T_len_terminates.             (* T_len terminates (HashT) *)
wp.                                     (* the public-key ADRS *)
call Adrs.setKeyPairAddress_terminates. (* setKeyPairAddress terminates (AdrsT) *)
call Adrs.getKeyPairAddress_terminates. (* getKeyPairAddress terminates (AdrsT) *)
call Adrs.setTypeAndClear_terminates.   (* setTypeAndClear terminates (AdrsT) *)
wp.                                     (* the chains *)
call wots_chains_x8_wrap_ll.            (* the chains terminate *)
wp.                                     (* the secret values *)
call wots_sk_x8_wrap_ll.                (* the secret values terminate *)
call Adrs.setKeyPairAddress_terminates. (* setKeyPairAddress terminates (AdrsT) *)
call Adrs.getKeyPairAddress_terminates. (* getKeyPairAddress terminates (AdrsT) *)
call Adrs.setTypeAndClear_terminates.   (* setTypeAndClear terminates (AdrsT) *)
call Adrs.adrs_clone_ll.                (* the copy of ADRS terminates (AdrsT) *)
by auto.                                (* the rest are assignments *)
qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 6: wots_pkGen(SK.seed, PK.seed, ADRS): the WOTS+ public key,
   T_len of the len chain ends from the PRF-derived secret values.

   formosa-xmss: Correctness_WOTS.pkgen_correct (__wots_pkgen ~ WOTS.pkGen),
   with expand_seed_correct for the secret values and
   GenChainProof.gen_chain_correct for the chains. SLH-DSA has no L-tree:
   the end is one T_len call. *)

(* Termination: __wots_pkgen always terminates. *)
lemma wots_pkGen_terminates : islossless M.__wots_pkgen.
proof.
proc.               (* replace the procedure by its body *)
wp.                 (* the copies of the result *)
call wots_pkgen_ll. (* the one call terminates *)
by auto.            (* the copies of the arguments *)
qed.

(* Correctness: if __wots_pkgen terminates, its result is the one of the
   specification (partial correctness). *)
lemma wots_pkGen_correct (_sk_seed _pk_seed : bytes) (_a : adrs) :
  hoare [ M.__wots_pkgen :
       to_list skseed = _sk_seed
    /\ cache_ok _pk_seed cache_single
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = wots_pkGen R.p _sk_seed _pk_seed _a ].
proof. admit. qed.

(* Completeness: __wots_pkgen always terminates, with the result of the
   specification (total correctness: wots_pkGen_terminates and
   wots_pkGen_correct together). *)
lemma wots_pkGen_complete (_sk_seed _pk_seed : bytes) (_a : adrs) :
  phoare [ M.__wots_pkgen :
       to_list skseed = _sk_seed
    /\ cache_ok _pk_seed cache_single
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = wots_pkGen R.p _sk_seed _pk_seed _a ] = 1%r.
proof. by conseq wots_pkGen_terminates (wots_pkGen_correct _sk_seed _pk_seed _a). qed.

(* ------------------------------------------------------------------ *)
(* The refill loop of the chains always terminates: as for SHAKE, with
   8 lanes and len = 35. The measure is the steps left in the lanes (lrem)
   and in the queue (qrem); a round lowers it by the number of busy lanes,
   which is act, nonzero while the loop runs. *)
lemma wots_chains_refill_x8_ll : islossless M.wots_chains_refill_x8.
proof.
proc.                                                                                                               (* the procedure body *)
while (true) (inc - i).                                                                                             (* the copy-out loop *)
- by move=> z; auto => /#.                                                                                          (* counts up to inc *)
wp.                                                                                                                 (* the last writes *)
while (to_uint q_s <= to_uint nq_s <= 35
    /\ queue.[to_uint nq_s] = W32.of_int 35
    /\ st.[35] = W32.zero /\ en.[35] = W32.zero
    /\ (forall k, to_uint q_s <= k < to_uint nq_s =>
          to_uint st.[to_uint queue.[k]] < to_uint en.[to_uint queue.[k]])
    /\ to_uint act = bcnt (fun k => lpos.[k]) (fun k => lstop.[k]) 8)
  (lrem (fun k => lpos.[k]) (fun k => lstop.[k]) 8
   + qrem (fun k => queue.[k]) (fun k => st.[k]) (fun k => en.[k]) (to_uint q_s) (to_uint nq_s)).                   (* the rounds: steps left drop by act *)
- move=> z.                                                                                                         (* the steps left before the round *)
  wp.                                                                                                               (* the end of the round *)
  exists* lpos, lstop, q_s.                                                                                         (* the lanes and the queue head ... *)
  elim* => lp0 ls0 qs0.                                                                                             (* ... before the round *)
  while (0 <= j <= 8 /\ nq = nq_s /\ q_s = qs0 /\ one = W32.one
      /\ to_uint qs0 <= to_uint q <= to_uint nq_s /\ to_uint nq_s <= 35
      /\ queue.[to_uint nq_s] = W32.of_int 35
      /\ st.[35] = W32.zero /\ en.[35] = W32.zero
      /\ (forall k, to_uint qs0 <= k < to_uint nq_s =>
            to_uint st.[to_uint queue.[k]] < to_uint en.[to_uint queue.[k]])
      /\ (forall k, j <= k < 8 => lpos.[k] = lp0.[k] /\ lstop.[k] = ls0.[k])
      /\ to_uint act = bcnt (fun k => lpos.[k]) (fun k => lstop.[k]) j /\ to_uint act <= j
      /\ lrem (fun k => lpos.[k]) (fun k => lstop.[k]) 8
         + qrem (fun k => queue.[k]) (fun k => st.[k]) (fun k => en.[k]) (to_uint q) (to_uint nq_s)
         + bcnt (fun k => lp0.[k]) (fun k => ls0.[k]) j = z
      /\ 1 <= bcnt (fun k => lp0.[k]) (fun k => ls0.[k]) 8)
    (8 - j).                                                                                                        (* the lanes of the round *)
  + move=> z0.                                                                                                      (* lanes left *)
    wp.                                                                                                             (* the lane updates *)
    while (true) (inc - w).                                                                                         (* the copy-in loop *)
    * by move=> z1; auto => /#.                                                                                     (* counts up to inc *)
    wp.                                                                                                             (* the queue head *)
    while (true) (inc - w).                                                                                         (* the copy-out loop *)
    * by move=> z1; auto => /#.                                                                                     (* counts up to inc *)
    auto => &hr [#] hj0 hj1 hnq hqs hone hq0 hq1 hns hqn hst hen hpos hlan hact hact4 hsum hb1 hj4 hz0 /=.          (* the lane body *)
    move=> w0.                                                                                                      (* first copy loop *)
    split; 1: smt().                                                                                                (* it exits *)
    move=> _ w1.                                                                                                    (* second copy loop *)
    split; 1: smt().                                                                                                (* it exits *)
    move=> _.                                                                                                       (* the lane step *)
    have hjr : 0 <= j{hr} < 8 by smt().                                                                             (* j is a lane *)
    have [hlp hls] := hlan j{hr} _; 1: smt().                                                                       (* lane j is as before the round *)
    rewrite /SLH64.protect_32 hone hnq /= !to_uint_zeroextu64 !neq01 and01.                                         (* the flags as conditions *)
    rewrite !(get_set8 _ j{hr}) //.                                                                                 (* the lanes as functions *)
    rewrite /SLH64.protect_32 /=.                                                                                   (* the queue head unprotected *)
    pose LP := "_.[_]" lpos{hr}.                                                                                    (* the lane positions ... *)
    pose LS := "_.[_]" lstop{hr}.                                                                                   (* ... and stops *)
    pose QU := "_.[_]" queue{hr}.                                                                                   (* the queue ... *)
    pose ST := "_.[_]" st{hr}.                                                                                      (* ... with the chain starts ... *)
    pose EN := "_.[_]" en{hr}.                                                                                      (* ... and stops *)
    rewrite -/(adv LP LS j{hr}) -/(fin LP LS j{hr}) -/(nhead LP LS q{hr} nq_s{hr} j{hr}).                           (* the step, at its stop, the new head *)
    rewrite -/(nposj LP LS QU ST q{hr} j{hr}) -/(nstopj LP LS QU EN q{hr} j{hr}).                                   (* lane j's new pos and stop *)
    rewrite -/(npos LP LS QU ST q{hr} j{hr}) -/(nstop LP LS QU EN q{hr} j{hr}).                                     (* the new lanes *)
    have hqok : qok QU ST EN qs0 nq_s{hr}.                                                                          (* the queue is well formed *)
    - rewrite /qok /QU /ST /EN hqn W32.of_uintK modz_small 1:/# hst hen /=.                                         (* the dummy chain is 0 and 0 *)
      split; 1: smt().                                                                                              (* nq is small *)
      exact hpos.                                                                                                   (* queued chains have steps *)
    move: hact hsum; rewrite -/LP -/LS -/QU -/ST -/EN => hact hsum.                                                 (* the counts in the same terms *)
    have c1 := nhead_bounds LP LS qs0 q{hr} nq_s{hr} j{hr} _ _; 1,2: smt().                                         (* the new head is in range *)
    have c2 := act_step LP LS QU ST EN q{hr} act{hr} j{hr} _ hact _; 1,2: smt().                                    (* act counts lanes 0 .. j *)
    have c3 := bcnt_le (npos LP LS QU ST q{hr} j{hr}) (nstop LP LS QU EN q{hr} j{hr}) (j{hr} + 1) _; 1: smt().      (* at most j + 1 of them *)
    have c4 := steps_lane LP LS QU ST EN qs0 q{hr} nq_s{hr} 8 j{hr} _ hqok _; 1,2: smt().                           (* the steps left drop by lane j's step *)
    have c5 := bcntS ("_.[_]" lp0) ("_.[_]" ls0) j{hr} _; 1: smt().                                                 (* the round's busy count, one lane on *)
    have hb : busy ("_.[_]" lp0) ("_.[_]" ls0) j{hr} = busy LP LS j{hr} by rewrite /busy /LP /LS hlp hls.           (* lane j is as before the round *)
    move: c4; rewrite /steps => c4.                                                                                 (* the measure as sums *)
    do! split; try done.                                                                                            (* most of the invariant *)
    - smt().                                                                                                        (* 0 <= j + 1 *)
    - smt().                                                                                                        (* j + 1 <= 8 *)
    - smt().                                                                                                        (* q0 <= the new head *)
    - smt().                                                                                                        (* the new head <= nq *)
    - move=> k hk.                                                                                                  (* the lanes after j ... *)
      rewrite (_ : k <> j{hr}) 1:/# /=.                                                                             (* ... are unchanged ... *)
      apply hlan.                                                                                                   (* ... so still as before *)
      smt().                                                                                                        (* the round *)
    - smt().                                                                                                        (* act <= j + 1 *)
    - smt().                                                                                                        (* the total is unchanged *)
    smt().                                                                                                          (* fewer lanes left *)
  wp.                                                                                                               (* the hash of the round *)
  call Hash.f_x8_io_ll.                                                                                             (* the 8-way hash terminates *)
  while (true) (8 - j).                                                                                             (* the address loop *)
  + by move=> z1; auto => /#.                                                                                       (* counts up to 8 *)
  auto => &hr [#] <- <- <- hq hn hqn hst hen hpos hact hne hz /=.                                                   (* the round from the invariant *)
  have hb0 : bcnt (fun k => lpos{hr}.[k]) (fun k => lstop{hr}.[k]) 0 = 0.                                           (* no lanes counted yet *)
  + by rewrite /bcnt StdBigop.Bigint.BIA.big_geq.                                                                   (* empty sum *)
  have hact0 : to_uint act{hr} <> 0.                                                                                (* the loop runs: act <> 0 *)
  + apply/negP => h.                                                                                                (* else act = 0 *)
    by apply hne; apply W32.to_uint_eq; rewrite h W32.to_uint0.                                                     (* contradiction *)
  move=> j0.                                                                                                        (* the address loop *)
  split; 1: smt().                                                                                                  (* it exits *)
  move=> _.                                                                                                         (* the lane loop *)
  split.                                                                                                            (* its invariant holds at j = 0 *)
  + have hb00 : bcnt ("_.[_]" lp0) ("_.[_]" ls0) 0 = 0.                                                             (* no lanes counted yet *)
    * by rewrite /bcnt StdBigop.Bigint.BIA.big_geq.                                                                 (* empty sum *)
    rewrite hb00 /=.                                                                                                (* the sum is the steps left *)
    do! split => //.                                                                                                (* the facts carried over *)
    case: (W32.to_uint_cmp act{hr}) => /= ha0 _.                                                                    (* act is a 32-bit value *)
    rewrite -hact.                                                                                                  (* some lane is busy: *)
    smt().                                                                                                          (* act <> 0 *)
  move=> act0 j1 lpos0 lstop0 q0.                                                                                   (* after the lane loop *)
  split; 1: smt().                                                                                                  (* it exits *)
  move=> hj1 [#] hj0 hj4 hq0 hq1 _ _ _ _ _ _ hact1 _ hsum hb1.                                                      (* its invariant *)
  have hj : j1 = 8 by smt().                                                                                        (* all 8 lanes done *)
  move: hact1 hsum; rewrite hj => hact1 hsum.                                                                       (* at j = 8 *)
  rewrite /SLH64.protect_32 hact1 hqn hst hen /=.                                                                   (* the outer invariant *)
  do! split => //.                                                                                                  (* the facts carried over *)
  - smt().                                                                                                          (* q_s <= q *)
  smt().                                                                                                            (* the steps left dropped by the busy count >= 1 *)
conseq (_ : true ==> to_uint q_s <= to_uint nq_s <= 35
    /\ queue.[to_uint nq_s] = W32.of_int 35
    /\ st.[35] = W32.zero /\ en.[35] = W32.zero
    /\ (forall k, to_uint q_s <= k < to_uint nq_s =>
          to_uint st.[to_uint queue.[k]] < to_uint en.[to_uint queue.[k]])
    /\ to_uint act = bcnt (fun k => lpos.[k]) (fun k => lstop.[k]) 8).                                              (* the setup establishes the invariant *)
- move=> _ _ act0 en0 lpos0 lstop0 nq_s0 q_s0 queue0 st0.                                                           (* the state after the setup *)
  split; 1: by case.                                                                                                (* the invariant *)
  move=> hI.                                                                                                        (* from the invariant *)
  split; 1: exact hI.                                                                                               (* the invariant *)
  move=> act1 lpos1 lstop1 q_s1.                                                                                    (* at the exit *)
  split.                                                                                                            (* no steps left means act = 0 *)
  + move=> [#] _ _ _ _ _ hq hact hv.                                                                                (* the invariant and measure <= 0 *)
    have := bcnt_le_lrem (fun k => lpos1.[k]) (fun k => lstop1.[k]) 8.                                              (* busy count <= lane steps *)
    have := qrem_ge0 (fun k => queue0.[k]) (fun k => st0.[k]) (fun k => en0.[k]) (to_uint q_s1) (to_uint nq_s0) hq. (* queue steps >= 0 *)
    move=> hq0 hb.                                                                                                  (* the bounds *)
    apply W32.to_uint_eq.                                                                                           (* as integers *)
    rewrite W32.to_uint0.                                                                                           (* act = 0 *)
    smt(bcnt_le_lrem lrem_ge0 W32.to_uint_cmp).                                                                     (* the busy count is 0 *)
  by move=> _ _ i0; smt().                                                                                          (* the copy-out loop exits *)
wp.                                                                                                                 (* the last writes *)
while (0 <= j <= 8 /\ nq = nq_s /\ q_s = W32.zero /\ one = W32.one
    /\ to_uint q <= to_uint nq_s /\ to_uint nq_s <= 35
    /\ queue.[to_uint nq_s] = W32.of_int 35
    /\ st.[35] = W32.zero /\ en.[35] = W32.zero
    /\ (forall k, 0 <= k < to_uint nq_s =>
          to_uint st.[to_uint queue.[k]] < to_uint en.[to_uint queue.[k]])
    /\ (forall k, j <= k < 8 => lpos.[k] = W32.zero /\ lstop.[k] = W32.zero)
    /\ to_uint act = bcnt (fun k => lpos.[k]) (fun k => lstop.[k]) j /\ to_uint act <= j)
  (8 - j).                                                                                                          (* the first round: the lanes start idle *)
+ move=> z0.                                                                                                        (* lanes left *)
  wp.                                                                                                               (* the lane updates *)
  while (true) (inc - w).                                                                                           (* the copy-in loop *)
  * by move=> z1; auto => /#.                                                                                       (* counts up to inc *)
  wp.                                                                                                               (* the queue head *)
  while (true) (inc - w).                                                                                           (* the copy-out loop *)
  * by move=> z1; auto => /#.                                                                                       (* counts up to inc *)
  auto => &hr [#] hj0 hj1 hnq hqs hone hq1 hns hqn hst hen hpos hlan hact hact4 hj4 hz0 /=.                         (* the lane body *)
  move=> w0.                                                                                                        (* first copy loop *)
  split; 1: smt().                                                                                                  (* it exits *)
  move=> _ w1.                                                                                                      (* second copy loop *)
  split; 1: smt().                                                                                                  (* it exits *)
  move=> _.                                                                                                         (* the lane step *)
  have hjr : 0 <= j{hr} < 8 by smt().                                                                               (* j is a lane *)
  have [hlp hls] := hlan j{hr} _; 1: smt().                                                                         (* lane j is idle *)
  rewrite /SLH64.protect_32 hone hnq /= !to_uint_zeroextu64 !neq01 and01.                                           (* the flags as conditions *)
  rewrite !(get_set8 _ j{hr}) //.                                                                                   (* the lanes as functions *)
  rewrite /SLH64.protect_32 /=.                                                                                     (* the queue head unprotected *)
  pose LP := "_.[_]" lpos{hr}.                                                                                      (* the lane positions ... *)
  pose LS := "_.[_]" lstop{hr}.                                                                                     (* ... and stops *)
  pose QU := "_.[_]" queue{hr}.                                                                                     (* the queue ... *)
  pose ST := "_.[_]" st{hr}.                                                                                        (* ... with the chain starts ... *)
  pose EN := "_.[_]" en{hr}.                                                                                        (* ... and stops *)
  rewrite -/(adv LP LS j{hr}) -/(fin LP LS j{hr}) -/(nhead LP LS q{hr} nq_s{hr} j{hr}).                             (* the step, at its stop, the new head *)
  rewrite -/(nposj LP LS QU ST q{hr} j{hr}) -/(nstopj LP LS QU EN q{hr} j{hr}).                                     (* lane j's new pos and stop *)
  rewrite -/(npos LP LS QU ST q{hr} j{hr}) -/(nstop LP LS QU EN q{hr} j{hr}).                                       (* the new lanes *)
  move: hact; rewrite -/LP -/LS => hact.                                                                            (* the count in the same terms *)
  have c1 := nhead_bounds LP LS W32.zero q{hr} nq_s{hr} j{hr} _ _; 1,2: smt(W32.to_uint0 W32.to_uint_cmp).          (* the new head is in range *)
  have c2 := act_step LP LS QU ST EN q{hr} act{hr} j{hr} _ hact _; 1,2: smt().                                      (* act counts lanes 0 .. j *)
  have c3 := bcnt_le (npos LP LS QU ST q{hr} j{hr}) (nstop LP LS QU EN q{hr} j{hr}) (j{hr} + 1) _; 1: smt().        (* at most j + 1 of them *)
  do! split; try done.                                                                                              (* most of the invariant *)
  - smt().                                                                                                          (* 0 <= j + 1 *)
  - smt().                                                                                                          (* j + 1 <= 8 *)
  - smt().                                                                                                          (* the new head <= nq *)
  - move=> k hk.                                                                                                    (* the lanes after j ... *)
    rewrite (_ : k <> j{hr}) 1:/# /=.                                                                               (* ... are unchanged ... *)
    apply hlan.                                                                                                     (* ... so still idle *)
    smt().                                                                                                          (* the round *)
  - smt().                                                                                                          (* act <= j + 1 *)
  smt().                                                                                                            (* fewer lanes left *)
wp.                                                                                                                 (* the queue head and act *)
call Adrs.adrsc_x8_ll.                                                                                              (* the compressed addresses terminate (AdrsT) *)
call Hash.sha256_x8_state_cache_ll.                                                                                 (* the cached state terminates (HashT) *)
wp.                                                                                                                 (* the lane setup *)
while (0 <= j <= 8 /\ forall k, 0 <= k < j => lpos.[k] = W32.zero /\ lstop.[k] = W32.zero) (8 - j).                 (* the lanes start idle *)
+ move=> z0.                                                                                                        (* lanes left *)
  wp.                                                                                                               (* the lane writes *)
  while (true) (inc - w).                                                                                           (* the clearing loop *)
  * by move=> z1; auto => /#.                                                                                       (* counts up to inc *)
  auto => &hr [#] hj0 hj1 hlan hj4 hz0 w0.                                                                          (* the lane body *)
  move=> w1.                                                                                                        (* the clearing loop *)
  split; 1: smt().                                                                                                  (* it exits *)
  move=> _.                                                                                                         (* lane j set idle *)
  do! split; 1,2,4: smt().                                                                                          (* bounds and fewer lanes left *)
  move=> k hk.                                                                                                      (* lanes 0 .. j ... *)
  rewrite !Array8.get_set_if.                                                                                       (* ... after the writes ... *)
  smt().                                                                                                            (* ... are idle *)
wp.                                                                                                                 (* the queue setup *)
while (true) (inc - i).                                                                                             (* the zero-fill loop *)
+ by move=> z; auto => /#.                                                                                          (* counts up to inc *)
wp.                                                                                                                 (* the copy-in *)
while (true) (inc - i).                                                                                             (* the copy-in loop *)
+ by move=> z; auto => /#.                                                                                          (* counts up to inc *)
wp.                                                                                                                 (* the queue end *)
while (0 <= i <= 35 /\ ms = W64.zero /\ one = W32.one /\ to_uint nq <= i
    /\ (forall k, 0 <= k < to_uint nq =>
          to_uint queue.[k] < i
          /\ to_uint st.[to_uint queue.[k]] < to_uint en.[to_uint queue.[k]]))
  (35 - i).                                                                                                         (* the queue fill: chains with steps *)
+ move=> z.                                                                                                         (* chains left *)
  auto => &hr [#] hi0 hi1 hms hone hnq hq hi hz /=.                                                                 (* the fill body *)
  rewrite /SLH64.protect_32 hone to_uint_zeroextu64 W32.ultE.                                                       (* the flag as a condition *)
  have hnqb : to_uint nq{hr} < 36 by smt().                                                                         (* nq is a queue slot *)
  have hib : i{hr} < 36 by smt().                                                                                   (* and so is i *)
  split; 2: smt().                                                                                                  (* fewer chains left *)
  do! split; 1,2: smt().                                                                                            (* i stays in bounds *)
  - exact hms.                                                                                                      (* ms is 0 *)
  - case: (to_uint start{hr}.[i{hr}] < to_uint stop{hr}.[i{hr}]) => hb /=.                                          (* chain i has steps or not *)
    + rewrite w32_incS 1:/#.                                                                                        (* it has: nq + 1 *)
      smt().                                                                                                        (* <= i + 1 *)
    smt().                                                                                                          (* it has not: nq <= i + 1 *)
  - move=> k hk.                                                                                                    (* the queued chains *)
    have hnq1 : to_uint (nq{hr} + if to_uint start{hr}.[i{hr}] < to_uint stop{hr}.[i{hr}] then W32.one else W32.zero)
              = to_uint nq{hr} + b2i (to_uint start{hr}.[i{hr}] < to_uint stop{hr}.[i{hr}]).                        (* the new nq *)
    + case: (to_uint start{hr}.[i{hr}] < to_uint stop{hr}.[i{hr}]) => hb.                                           (* chain i has steps or not *)
      * by rewrite w32_incS 1:/#.                                                                                   (* nq + 1 *)
      by rewrite w32_add0 /b2i.                                                                                     (* nq *)
    move: hk; rewrite hnq1 => hk.                                                                                   (* k below the new nq *)
    rewrite !Array36.get_set_if.                                                                                    (* the writes *)
    case: (k = to_uint nq{hr}) => hkn.                                                                              (* the new chain or an old one *)
    + have hb : to_uint start{hr}.[i{hr}] < to_uint stop{hr}.[i{hr}] by smt().                                      (* the new one has steps *)
      have -> /= : 0 <= to_uint nq{hr} < 36 by smt(W32.to_uint_cmp).                                                (* the write lands *)
      rewrite W32.of_uintK modz_small 1:/# /=.                                                                      (* it is chain i *)
      smt().                                                                                                        (* below i + 1, with start < stop *)
    have [hq1 hq2] := hq k _; 1: smt().                                                                             (* an old one: below i, with steps *)
    smt().                                                                                                          (* untouched by the writes at i *)
wp.                                                                                                                 (* the counters *)
while (true) (inc - i).                                                                                             (* the queue init loop *)
+ by move=> z; auto => /#.                                                                                          (* counts up to inc *)
auto => /=.                                                                                                         (* the start *)
move=> i0.                                                                                                          (* the queue init loop *)
split; 1: smt().                                                                                                    (* it exits *)
move=> _.                                                                                                           (* the fill loop *)
split; 1: smt().                                                                                                    (* its invariant holds at 0 *)
move=> en0 i1 nq0 queue0 st0.                                                                                       (* after the fill loop *)
split; 1: smt().                                                                                                    (* it exits *)
move=> hi1 [#] hi0 hi1' hnq hq i2.                                                                                  (* its invariant *)
split; 1: smt().                                                                                                    (* the copy-in loop exits *)
move=> _ i3.                                                                                                        (* the zero-fill loop *)
split; 1: smt().                                                                                                    (* it exits *)
move=> _.                                                                                                           (* the lane setup *)
split; 1: smt().                                                                                                    (* its invariant holds at 0 *)
move=> j0 lp0 ls0.                                                                                                  (* after the lane setup *)
split; 1: smt().                                                                                                    (* it exits *)
move=> hj [#] hj0 hj1 hlan.                                                                                         (* its invariant *)
have hnqb : to_uint nq0 < 36 by smt().                                                                              (* nq is a queue slot *)
have hset : queue0.[to_uint nq0 <- W32.of_int 35].[to_uint nq0] = W32.of_int 35.                                    (* the dummy chain ends the queue *)
+ by rewrite Array36.get_set_if /=; smt(W32.to_uint_cmp).                                                           (* the write lands *)
have hqk : forall k, 0 <= k < to_uint nq0 =>
    to_uint st0.[35 <- W32.zero].[to_uint queue0.[to_uint nq0 <- W32.of_int 35].[k]]
    < to_uint en0.[35 <- W32.zero].[to_uint queue0.[to_uint nq0 <- W32.of_int 35].[k]].                             (* queued chains still have steps *)
+ move=> k hk.                                                                                                      (* a queued chain *)
  have [hk1 hk2] := hq k hk.                                                                                        (* below len, with steps *)
  rewrite !Array36.get_set_if (_ : k <> to_uint nq0) 1:/# /=.                                                       (* untouched by the writes *)
  smt().                                                                                                            (* at len *)
rewrite /SLH64.protect_32 to_uint_zeroextu64 hset /=.                                                               (* the queue facts (the dummy chain's 0s by computation) *)
split.                                                                                                              (* the first round's invariant at j = 0 *)
+ do! split => //; 1,2: smt(W32.to_uint_cmp).                                                                       (* the facts *)
  - smt().                                                                                                          (* all lanes idle *)
  by rewrite /bcnt StdBigop.Bigint.BIA.big_geq.                                                                     (* no lanes counted *)
move=> act j lpos lstop q.                                                                                          (* after the first round *)
split; 1: smt().                                                                                                    (* it exits *)
move=> hj4 [#] hj0' hj1' hq0 hns hqk' hlz hact hact4.                                                               (* its invariant *)
have hj' : j = 8 by smt().                                                                                          (* all 8 lanes done *)
rewrite -hj'.                                                                                                       (* at j = 8 *)
do! split => //.                                                                                                    (* the facts *)
smt(W32.to_uint_cmp).                                                                                               (* the queued chains from q *)
qed.

(* The wrapper of the refill loop. *)
lemma wots_chains_refill_x8_wrap_ll : islossless M.__wots_chains_refill_x8.
proof.
proc.                          (* replace the procedure by its body *)
wp.                            (* the copies of the result *)
call wots_chains_refill_x8_ll. (* the one call terminates *)
by auto.                       (* the copies of the arguments *)
qed.

(* The body of __wots_sign. *)
lemma wots_sign_ll : islossless M.wots_sign.
proof.
proc.                                   (* replace the procedure by its body *)
wp.                                     (* the end *)
call wots_chains_refill_x8_wrap_ll.     (* the chains terminate *)
while (true) (35 - j).                  (* the start positions *)
- by move=> z; auto => /#.              (* counts up to len *)
wp.                                     (* the counters *)
call wots_sk_x8_wrap_ll.                (* the secret values terminate *)
call Adrs.setKeyPairAddress_terminates. (* setKeyPairAddress terminates (AdrsT) *)
call Adrs.getKeyPairAddress_terminates. (* getKeyPairAddress terminates (AdrsT) *)
call Adrs.setTypeAndClear_terminates.   (* setTypeAndClear terminates (AdrsT) *)
call Adrs.adrs_clone_ll.                (* the copy of ADRS terminates (AdrsT) *)
call Enc.wots_digits_terminates.        (* the digits terminate (EncodingT) *)
by auto => /#.                          (* the rest are assignments *)
qed.

(* The body of __wots_pkfromsig. *)
lemma wots_pkfromsig_ll : islossless M.wots_pkfromsig.
proof.
proc.                                   (* replace the procedure by its body *)
wp.                                     (* the end *)
call Hash.T_len_terminates.             (* T_len terminates (HashT) *)
wp.                                     (* the public-key ADRS *)
call Adrs.setKeyPairAddress_terminates. (* setKeyPairAddress terminates (AdrsT) *)
call Adrs.getKeyPairAddress_terminates. (* getKeyPairAddress terminates (AdrsT) *)
call Adrs.setTypeAndClear_terminates.   (* setTypeAndClear terminates (AdrsT) *)
call Adrs.adrs_clone_ll.                (* the copy of ADRS terminates (AdrsT) *)
wp.                                     (* the end of the chains *)
call wots_chains_refill_x8_wrap_ll.     (* the chains terminate *)
while (true) (35 - j).                  (* the stop positions *)
- by move=> z; auto => /#.              (* counts up to len *)
wp.                                     (* the counters *)
while (true) (560 - j).                 (* the copy of the signature *)
- by move=> z; auto => /#.              (* counts up to its size *)
wp.                                     (* the counters *)
call Enc.wots_digits_terminates.        (* the digits terminate (EncodingT) *)
by auto => /#.                          (* the rest are assignments *)
qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 7: wots_sign(M, SK.seed, PK.seed, ADRS): the len chain values,
   chain i advanced by the i-th digit of wots_digits M.

   formosa-xmss: Correctness_WOTS.wots_sign_seed_addr (__wots_sign ~
   WOTS.sign_seed): the closest one; the secret values come from the PRF as
   in SLH-DSA. *)

(* Termination: __wots_sign always terminates. *)
lemma wots_sign_terminates : islossless M.__wots_sign.
proof.
proc.              (* replace the procedure by its body *)
wp.                (* the copies of the result *)
call wots_sign_ll. (* the one call terminates *)
by auto.           (* the copies of the arguments *)
qed.

(* Correctness: if __wots_sign terminates, its result is the one of the
   specification (partial correctness). *)
lemma wots_sign_correct (_m _sk_seed _pk_seed : bytes) (_a : adrs) :
  hoare [ M.__wots_sign :
       to_list m = _m
    /\ to_list skseed = _sk_seed
    /\ cache_ok _pk_seed cache_single
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = wots_sign R.p _m _sk_seed _pk_seed _a ].
proof. admit. qed.

(* Completeness: __wots_sign always terminates, with the result of the
   specification (total correctness: wots_sign_terminates and
   wots_sign_correct together). *)
lemma wots_sign_complete (_m _sk_seed _pk_seed : bytes) (_a : adrs) :
  phoare [ M.__wots_sign :
       to_list m = _m
    /\ to_list skseed = _sk_seed
    /\ cache_ok _pk_seed cache_single
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = wots_sign R.p _m _sk_seed _pk_seed _a ] = 1%r.
proof. by conseq wots_sign_terminates (wots_sign_correct _m _sk_seed _pk_seed _a). qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 8: wots_pkFromSig(sig, M, PK.seed, ADRS): the WOTS+ public key
   from a signature, each chain completed to w - 1 steps, then T_len.

   formosa-xmss: Correctness_WOTS.pk_from_sig_correct (__wots_pk_from_sig ~
   WOTS.pkFromSig); the signature is an array here, not a pointer into
   memory as there. *)

(* Termination: __wots_pkfromsig always terminates. *)
lemma wots_pkFromSig_terminates : islossless M.__wots_pkfromsig.
proof.
proc.                   (* replace the procedure by its body *)
wp.                     (* the copies of the result *)
call wots_pkfromsig_ll. (* the one call terminates *)
by auto.                (* the copies of the arguments *)
qed.

(* Correctness: if __wots_pkfromsig terminates, its result is the one of the
   specification (partial correctness). *)
lemma wots_pkFromSig_correct (_sig _m _pk_seed : bytes) (_a : adrs) :
  hoare [ M.__wots_pkfromsig :
       to_list sig_wots = _sig
    /\ to_list m = _m
    /\ cache_ok _pk_seed cache_single
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = wots_pkFromSig R.p _sig _m _pk_seed _a ].
proof. admit. qed.

(* Completeness: __wots_pkfromsig always terminates, with the result of the
   specification (total correctness: wots_pkFromSig_terminates and
   wots_pkFromSig_correct together). *)
lemma wots_pkFromSig_complete (_sig _m _pk_seed : bytes) (_a : adrs) :
  phoare [ M.__wots_pkfromsig :
       to_list sig_wots = _sig
    /\ to_list m = _m
    /\ cache_ok _pk_seed cache_single
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = wots_pkFromSig R.p _sig _m _pk_seed _a ] = 1%r.
proof. by conseq wots_pkFromSig_terminates (wots_pkFromSig_correct _sig _m _pk_seed _a). qed.

end WotsSha2sT.

(* ==================================================================== *)
(* Wots, for the SHA2 parameter sets with n = 24 and 32 (SLH-DSA-
   SHA2-192s/f, -256s/f). *)
abstract theory WotsSha2lT.

clone import BaseSha2lT.BaseSha2lT as B.

(* The lemmas of AdrsT, EncodingT and HashT, about this same model M. *)
clone AdrsT.AdrsSha2lT         as Adrs with theory B <- B.
clone EncodingT.EncodingSha2lT as Enc  with theory B <- B.
clone HashT.HashSha2lT         as Hash with theory B <- B.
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
(* Supporting lemmas: the chain procedures always terminate. *)

(* n is 24 or 32 in this family ... *)
lemma spx_n_cases : spx_n = 24 \/ spx_n = 32.
proof.
rewrite /spx_n.                  (* unfold spx_n to a field of p *)
case: p_family => [|[|[|]]] ->.  (* one goal per parameter set *)
- by rewrite /slh_dsa_sha2_192s. (* sha2-192s: compute *)
- by rewrite /slh_dsa_sha2_192f. (* sha2-192f: compute *)
- by rewrite /slh_dsa_sha2_256s. (* sha2-256s: compute *)
- by rewrite /slh_dsa_sha2_256f. (* sha2-256f: compute *)
qed.

(* ... so len is 51 or 67 ... *)
lemma spx_len_cases : spx_len = 51 \/ spx_len = 67.
proof.
have := spx_n_cases.        (* n is 24 or 32 ... *)
rewrite /spx_len /spx_len1. (* ... and len = (8n + 3)/4 + 3 *)
smt().                      (* by cases *)
qed.

(* ... and the queue of the refill loop has len + 1 slots. *)
lemma wots_lanes_len : wots_lanes = spx_len + 1.
proof.
rewrite /wots_lanes. (* the size *)
smt(spx_len_cases).  (* by cases *)
qed.

(* The len secret values (wots_sk_x8) always terminate: eight lanes of PRF
   per batch, for (len + 7)/8 batches. *)
lemma wots_sk_x8_ll : islossless M.wots_sk_x8.
proof.
proc.                                                                                                    (* replace the procedure by its body *)
have hl := spx_len_cases.                                                                                (* len is 51 or 67 *)
have hN : to_uint (W64.of_int ((spx_len + 7) %/ 8 * 8 %/ 8)) = (spx_len + 7) %/ 8 * 8 %/ 8.              (* the batch count fits in 64 bits *)
- by rewrite W64.of_uintK modz_small; smt().                                                             (* it is below 2^64 *)
while (true) (inc - i).                                                                                  (* the copy out: variant inc - i *)
- by move=> z; auto => /#.                                                                               (* one word: the variant decreases *)
wp.                                                                                                      (* the counter of the copy *)
while (0 <= to_uint batch <= (spx_len + 7) %/ 8 * 8 %/ 8) ((spx_len + 7) %/ 8 * 8 %/ 8 - to_uint batch). (* the batches: variant count - batch *)
- move=> z.                                                                                              (* one batch; z is the variant before it *)
  wp.                                                                                                    (* the batch counter, the copy of the lanes *)
  call Hash.f_x8_ll.                                                                                     (* the eight PRFs terminate (HashT) *)
  wp.                                                                                                    (* the lanes *)
  call Adrs.adrsc_x8_set_chain_addr_ll.                                                                  (* the chain addresses terminate (AdrsT) *)
  auto => &hr [#] hb0 hb1 hlt hz.                                                                        (* batch below the count *)
  move: hlt; rewrite W64.ultE hN => hlt.                                                                 (* as integers *)
  rewrite W64.to_uintD_small /=; smt().                                                                  (* batch + 1: no overflow, the variant decreases *)
wp.                                                                                                      (* batch <- 0 *)
call Adrs.adrsc_x8_ll.                                                                                   (* the compressed addresses terminate (AdrsT) *)
call Hash.sha256_x8_state_cache_ll.                                                                      (* the cached state terminates (HashT) *)
while (true) (8 - j).                                                                                    (* SK.seed in every lane: variant 8 - j *)
- move=> z.                                                                                              (* one lane *)
  wp.                                                                                                    (* the lane *)
  call Hash.copy_nbytes_ll.                                                                              (* the copy terminates (HashT) *)
  by auto => /#.                                                                                         (* the variant decreases *)
auto => />.                                                                                              (* the loop conditions *)
move=> j.                                                                                                (* after the lane loop *)
split; 1: smt().                                                                                         (* it ends *)
move=> _.                                                                                                (* then *)
split; 1: smt().                                                                                         (* the batch invariant holds at 0 *)
move=> b.                                                                                                (* after the batch loop *)
rewrite W64.ultE hN.                                                                                     (* as integers *)
smt().                                                                                                   (* it ends, and so does the copy out *)
qed.

(* The chains of pkGen (wots_chains_x8) always terminate: w - 1 steps of
   eight lanes per batch, for (len + 7)/8 batches. *)
lemma wots_chains_x8_ll : islossless M.wots_chains_x8.
proof.
proc.                                                                                                    (* replace the procedure by its body *)
have hl := spx_len_cases.                                                                                (* len is 51 or 67 *)
have hN : to_uint (W64.of_int ((spx_len + 7) %/ 8 * 8 %/ 8)) = (spx_len + 7) %/ 8 * 8 %/ 8.              (* the batch count fits in 64 bits *)
- by rewrite W64.of_uintK modz_small; smt().                                                             (* it is below 2^64 *)
while (true) (inc - i).                                                                                  (* the copy out: variant inc - i *)
- by move=> z; auto => /#.                                                                               (* one word: the variant decreases *)
wp.                                                                                                      (* the counter of the copy *)
while (0 <= to_uint batch <= (spx_len + 7) %/ 8 * 8 %/ 8) ((spx_len + 7) %/ 8 * 8 %/ 8 - to_uint batch). (* the batches: variant count - batch *)
- move=> z.                                                                                              (* one batch; z is the variant before it *)
  wp.                                                                                                    (* the batch counter *)
  while (0 <= to_uint pos <= 15) (15 - to_uint pos).                                                     (* the w - 1 steps: variant 15 - pos *)
  + move=> z'.                                                                                           (* one step; z' is the variant before it *)
    wp.                                                                                                  (* the step counter, the copy of the lanes *)
    call Hash.f_x8_io_ll.                                                                                (* the eight Fs terminate (HashT) *)
    wp.                                                                                                  (* the lanes *)
    call Adrs.adrsc_x8_set_hash_addr_ll.                                                                 (* the hash addresses terminate (AdrsT) *)
    auto => &hr [#] hp0 hp1 hlt hz.                                                                      (* pos below 15 *)
    move: hlt; rewrite W32.ultE /= => hlt.                                                               (* as integers *)
    rewrite W32.to_uintD_small /=; smt().                                                                (* pos + 1: no overflow, the variant decreases *)
  wp.                                                                                                    (* pos <- 0, the offset *)
  call Adrs.adrsc_x8_set_chain_addr_ll.                                                                  (* the chain addresses terminate (AdrsT) *)
  auto => &hr [#] hb0 hb1 hlt hz.                                                                        (* batch below the count *)
  move: hlt; rewrite W64.ultE hN => hlt.                                                                 (* as integers *)
  move=> p.                                                                                              (* after the steps (pos = 0 met the invariant) *)
  rewrite W32.ultE /=.                                                                                   (* as integers *)
  split; 1: smt().                                                                                       (* the step loop ends *)
  move=> _ _.                                                                                            (* then *)
  rewrite W64.to_uintD_small /=; smt().                                                                  (* batch + 1: no overflow, the variant decreases *)
wp.                                                                                                      (* batch <- 0 *)
call Adrs.adrsc_x8_ll.                                                                                   (* the compressed addresses terminate (AdrsT) *)
call Hash.sha256_x8_state_cache_ll.                                                                      (* the cached state terminates (HashT) *)
while (true) (inc - i).                                                                                  (* the zero padding: variant inc - i *)
- by move=> z; auto => /#.                                                                               (* one word: the variant decreases *)
wp.                                                                                                      (* its counter *)
while (true) (inc - i).                                                                                  (* the copy in: variant inc - i *)
- by move=> z; auto => /#.                                                                               (* one word: the variant decreases *)
auto => />.                                                                                              (* the loop conditions *)
move=> i.                                                                                                (* after the copy in *)
split; 1: smt().                                                                                         (* it ends *)
move=> _ i0.                                                                                             (* after the padding *)
split; 1: smt().                                                                                         (* it ends *)
move=> _.                                                                                                (* then *)
split; 1: smt().                                                                                         (* the batch invariant holds at 0 *)
move=> b.                                                                                                (* after the batch loop *)
rewrite W64.ultE hN.                                                                                     (* as integers *)
smt().                                                                                                   (* it ends, and so does the copy out *)
qed.

(* Their wrappers: the secret values ... *)
lemma wots_sk_x8_wrap_ll : islossless M.__wots_sk_x8.
proof.
proc.               (* replace the procedure by its body *)
wp.                 (* the copies of the result *)
call wots_sk_x8_ll. (* the one call terminates *)
by auto.            (* the copies of the arguments *)
qed.

(* ... and the chains of pkGen. *)
lemma wots_chains_x8_wrap_ll : islossless M.__wots_chains_x8.
proof.
proc.                   (* replace the procedure by its body *)
wp.                     (* the copies of the result *)
call wots_chains_x8_ll. (* the one call terminates *)
by auto.                (* the copies of the arguments *)
qed.

(* pkGen without its wrapper always terminates: ADRS operations, the
   secret values, the chains and T_len, in sequence. *)
lemma wots_pkgen_ll : islossless M.wots_pkgen.
proof.
proc.                                   (* replace the procedure by its body *)
wp.                                     (* the copy of the result *)
call Hash.T_len_terminates.             (* T_len terminates (HashT) *)
wp.                                     (* the public-key ADRS *)
call Adrs.setKeyPairAddress_terminates. (* setKeyPairAddress terminates (AdrsT) *)
call Adrs.getKeyPairAddress_terminates. (* getKeyPairAddress terminates (AdrsT) *)
call Adrs.setTypeAndClear_terminates.   (* setTypeAndClear terminates (AdrsT) *)
wp.                                     (* the chains *)
call wots_chains_x8_wrap_ll.            (* the chains terminate *)
wp.                                     (* the secret values *)
call wots_sk_x8_wrap_ll.                (* the secret values terminate *)
call Adrs.setKeyPairAddress_terminates. (* setKeyPairAddress terminates (AdrsT) *)
call Adrs.getKeyPairAddress_terminates. (* getKeyPairAddress terminates (AdrsT) *)
call Adrs.setTypeAndClear_terminates.   (* setTypeAndClear terminates (AdrsT) *)
call Adrs.adrs_clone_ll.                (* the copy of ADRS terminates (AdrsT) *)
by auto.                                (* the rest are assignments *)
qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 6: wots_pkGen(SK.seed, PK.seed, ADRS): the WOTS+ public key,
   T_len of the len chain ends from the PRF-derived secret values.

   formosa-xmss: Correctness_WOTS.pkgen_correct (__wots_pkgen ~ WOTS.pkGen),
   with expand_seed_correct for the secret values and
   GenChainProof.gen_chain_correct for the chains. SLH-DSA has no L-tree:
   the end is one T_len call. *)

(* Termination: __wots_pkgen always terminates. *)
lemma wots_pkGen_terminates : islossless M.__wots_pkgen.
proof.
proc.               (* replace the procedure by its body *)
wp.                 (* the copies of the result *)
call wots_pkgen_ll. (* the one call terminates *)
by auto.            (* the copies of the arguments *)
qed.

(* Correctness: if __wots_pkgen terminates, its result is the one of the
   specification (partial correctness). *)
lemma wots_pkGen_correct (_sk_seed _pk_seed : bytes) (_a : adrs) :
  hoare [ M.__wots_pkgen :
       to_list skseed = _sk_seed
    /\ cache_ok _pk_seed cache_single
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = wots_pkGen R.p _sk_seed _pk_seed _a ].
proof. admit. qed.

(* Completeness: __wots_pkgen always terminates, with the result of the
   specification (total correctness: wots_pkGen_terminates and
   wots_pkGen_correct together). *)
lemma wots_pkGen_complete (_sk_seed _pk_seed : bytes) (_a : adrs) :
  phoare [ M.__wots_pkgen :
       to_list skseed = _sk_seed
    /\ cache_ok _pk_seed cache_single
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = wots_pkGen R.p _sk_seed _pk_seed _a ] = 1%r.
proof. by conseq wots_pkGen_terminates (wots_pkGen_correct _sk_seed _pk_seed _a). qed.

(* ------------------------------------------------------------------ *)
(* The refill loop of the chains always terminates: as for SHAKE, with
   8 lanes. The measure is the steps left in the lanes (lrem) and in the
   queue (qrem); a round lowers it by the number of busy lanes, which is
   act, nonzero while the loop runs. *)
lemma wots_chains_refill_x8_ll : islossless M.wots_chains_refill_x8.
proof.
proc.                                                                                                               (* the procedure body *)
have hl := spx_len_cases.                                                                                           (* len is 51 or 67 *)
have hwl := wots_lanes_len.                                                                                         (* the queue has len + 1 slots *)
while (true) (inc - i).                                                                                             (* the copy-out loop *)
- by move=> z; auto => /#.                                                                                          (* counts up to inc *)
wp.                                                                                                                 (* the last writes *)
while (to_uint q_s <= to_uint nq_s <= spx_len
    /\ queue.[to_uint nq_s] = W32.of_int spx_len
    /\ st.[spx_len] = W32.zero /\ en.[spx_len] = W32.zero
    /\ (forall k, to_uint q_s <= k < to_uint nq_s =>
          to_uint st.[to_uint queue.[k]] < to_uint en.[to_uint queue.[k]])
    /\ to_uint act = bcnt (fun k => lpos.[k]) (fun k => lstop.[k]) 8)
  (lrem (fun k => lpos.[k]) (fun k => lstop.[k]) 8
   + qrem (fun k => queue.[k]) (fun k => st.[k]) (fun k => en.[k]) (to_uint q_s) (to_uint nq_s)).                   (* the rounds: steps left drop by act *)
- move=> z.                                                                                                         (* the steps left before the round *)
  wp.                                                                                                               (* the end of the round *)
  exists* lpos, lstop, q_s.                                                                                         (* the lanes and the queue head ... *)
  elim* => lp0 ls0 qs0.                                                                                             (* ... before the round *)
  while (0 <= j <= 8 /\ nq = nq_s /\ q_s = qs0 /\ one = W32.one
      /\ to_uint qs0 <= to_uint q <= to_uint nq_s /\ to_uint nq_s <= spx_len
      /\ queue.[to_uint nq_s] = W32.of_int spx_len
      /\ st.[spx_len] = W32.zero /\ en.[spx_len] = W32.zero
      /\ (forall k, to_uint qs0 <= k < to_uint nq_s =>
            to_uint st.[to_uint queue.[k]] < to_uint en.[to_uint queue.[k]])
      /\ (forall k, j <= k < 8 => lpos.[k] = lp0.[k] /\ lstop.[k] = ls0.[k])
      /\ to_uint act = bcnt (fun k => lpos.[k]) (fun k => lstop.[k]) j /\ to_uint act <= j
      /\ lrem (fun k => lpos.[k]) (fun k => lstop.[k]) 8
         + qrem (fun k => queue.[k]) (fun k => st.[k]) (fun k => en.[k]) (to_uint q) (to_uint nq_s)
         + bcnt (fun k => lp0.[k]) (fun k => ls0.[k]) j = z
      /\ 1 <= bcnt (fun k => lp0.[k]) (fun k => ls0.[k]) 8)
    (8 - j).                                                                                                        (* the lanes of the round *)
  + move=> z0.                                                                                                      (* lanes left *)
    wp.                                                                                                             (* the lane updates *)
    while (true) (inc - w).                                                                                         (* the copy-in loop *)
    * by move=> z1; auto => /#.                                                                                     (* counts up to inc *)
    wp.                                                                                                             (* the queue head *)
    while (true) (inc - w).                                                                                         (* the copy-out loop *)
    * by move=> z1; auto => /#.                                                                                     (* counts up to inc *)
    auto => &hr [#] hj0 hj1 hnq hqs hone hq0 hq1 hns hqn hst hen hpos hlan hact hact4 hsum hb1 hj4 hz0 /=.          (* the lane body *)
    move=> w0.                                                                                                      (* first copy loop *)
    split; 1: smt().                                                                                                (* it exits *)
    move=> _ w1.                                                                                                    (* second copy loop *)
    split; 1: smt().                                                                                                (* it exits *)
    move=> _.                                                                                                       (* the lane step *)
    have hjr : 0 <= j{hr} < 8 by smt().                                                                             (* j is a lane *)
    have [hlp hls] := hlan j{hr} _; 1: smt().                                                                       (* lane j is as before the round *)
    rewrite /SLH64.protect_32 hone hnq /= !to_uint_zeroextu64 !neq01 and01.                                         (* the flags as conditions *)
    rewrite !(get_set8 _ j{hr}) //.                                                                                 (* the lanes as functions *)
    rewrite /SLH64.protect_32 /=.                                                                                   (* the queue head unprotected *)
    pose LP := "_.[_]" lpos{hr}.                                                                                    (* the lane positions ... *)
    pose LS := "_.[_]" lstop{hr}.                                                                                   (* ... and stops *)
    pose QU := "_.[_]" queue{hr}.                                                                                   (* the queue ... *)
    pose ST := "_.[_]" st{hr}.                                                                                      (* ... with the chain starts ... *)
    pose EN := "_.[_]" en{hr}.                                                                                      (* ... and stops *)
    rewrite -/(adv LP LS j{hr}) -/(fin LP LS j{hr}) -/(nhead LP LS q{hr} nq_s{hr} j{hr}).                           (* the step, at its stop, the new head *)
    rewrite -/(nposj LP LS QU ST q{hr} j{hr}) -/(nstopj LP LS QU EN q{hr} j{hr}).                                   (* lane j's new pos and stop *)
    rewrite -/(npos LP LS QU ST q{hr} j{hr}) -/(nstop LP LS QU EN q{hr} j{hr}).                                     (* the new lanes *)
    have hqok : qok QU ST EN qs0 nq_s{hr}.                                                                          (* the queue is well formed *)
    - rewrite /qok /QU /ST /EN hqn W32.of_uintK modz_small 1:/# hst hen /=.                                         (* the dummy chain is 0 and 0 *)
      split; 1: smt().                                                                                              (* nq is small *)
      exact hpos.                                                                                                   (* queued chains have steps *)
    move: hact hsum; rewrite -/LP -/LS -/QU -/ST -/EN => hact hsum.                                                 (* the counts in the same terms *)
    have c1 := nhead_bounds LP LS qs0 q{hr} nq_s{hr} j{hr} _ _; 1,2: smt().                                         (* the new head is in range *)
    have c2 := act_step LP LS QU ST EN q{hr} act{hr} j{hr} _ hact _; 1,2: smt().                                    (* act counts lanes 0 .. j *)
    have c3 := bcnt_le (npos LP LS QU ST q{hr} j{hr}) (nstop LP LS QU EN q{hr} j{hr}) (j{hr} + 1) _; 1: smt().      (* at most j + 1 of them *)
    have c4 := steps_lane LP LS QU ST EN qs0 q{hr} nq_s{hr} 8 j{hr} _ hqok _; 1,2: smt().                           (* the steps left drop by lane j's step *)
    have c5 := bcntS ("_.[_]" lp0) ("_.[_]" ls0) j{hr} _; 1: smt().                                                 (* the round's busy count, one lane on *)
    have hb : busy ("_.[_]" lp0) ("_.[_]" ls0) j{hr} = busy LP LS j{hr} by rewrite /busy /LP /LS hlp hls.           (* lane j is as before the round *)
    move: c4; rewrite /steps => c4.                                                                                 (* the measure as sums *)
    do! split; try done.                                                                                            (* most of the invariant *)
    - smt().                                                                                                        (* 0 <= j + 1 *)
    - smt().                                                                                                        (* j + 1 <= 8 *)
    - smt().                                                                                                        (* q0 <= the new head *)
    - smt().                                                                                                        (* the new head <= nq *)
    - move=> k hk.                                                                                                  (* the lanes after j ... *)
      rewrite (_ : k <> j{hr}) 1:/# /=.                                                                             (* ... are unchanged ... *)
      apply hlan.                                                                                                   (* ... so still as before *)
      smt().                                                                                                        (* the round *)
    - smt().                                                                                                        (* act <= j + 1 *)
    - smt().                                                                                                        (* the total is unchanged *)
    smt().                                                                                                          (* fewer lanes left *)
  wp.                                                                                                               (* the hash of the round *)
  call Hash.f_x8_io_ll.                                                                                             (* the 8-way hash terminates *)
  while (true) (8 - j).                                                                                             (* the address loop *)
  + by move=> z1; auto => /#.                                                                                       (* counts up to 8 *)
  auto => &hr [#] <- <- <- hq hn hqn hst hen hpos hact hne hz /=.                                                   (* the round from the invariant *)
  have hb0 : bcnt (fun k => lpos{hr}.[k]) (fun k => lstop{hr}.[k]) 0 = 0.                                           (* no lanes counted yet *)
  + by rewrite /bcnt StdBigop.Bigint.BIA.big_geq.                                                                   (* empty sum *)
  have hact0 : to_uint act{hr} <> 0.                                                                                (* the loop runs: act <> 0 *)
  + apply/negP => h.                                                                                                (* else act = 0 *)
    by apply hne; apply W32.to_uint_eq; rewrite h W32.to_uint0.                                                     (* contradiction *)
  move=> j0.                                                                                                        (* the address loop *)
  split; 1: smt().                                                                                                  (* it exits *)
  move=> _.                                                                                                         (* the lane loop *)
  split.                                                                                                            (* its invariant holds at j = 0 *)
  + have hb00 : bcnt ("_.[_]" lp0) ("_.[_]" ls0) 0 = 0.                                                             (* no lanes counted yet *)
    * by rewrite /bcnt StdBigop.Bigint.BIA.big_geq.                                                                 (* empty sum *)
    rewrite hb00 /=.                                                                                                (* the sum is the steps left *)
    do! split => //.                                                                                                (* the facts carried over *)
    case: (W32.to_uint_cmp act{hr}) => /= ha0 _.                                                                    (* act is a 32-bit value *)
    rewrite -hact.                                                                                                  (* some lane is busy: *)
    smt().                                                                                                          (* act <> 0 *)
  move=> act0 j1 lpos0 lstop0 q0.                                                                                   (* after the lane loop *)
  split; 1: smt().                                                                                                  (* it exits *)
  move=> hj1 [#] hj0 hj4 hq0 hq1 _ _ _ _ _ _ hact1 _ hsum hb1.                                                      (* its invariant *)
  have hj : j1 = 8 by smt().                                                                                        (* all 8 lanes done *)
  move: hact1 hsum; rewrite hj => hact1 hsum.                                                                       (* at j = 8 *)
  rewrite /SLH64.protect_32 hact1 hqn hst hen /=.                                                                   (* the outer invariant *)
  do! split => //.                                                                                                  (* the facts carried over *)
  - smt().                                                                                                          (* q_s <= q *)
  smt().                                                                                                            (* the steps left dropped by the busy count >= 1 *)
conseq (_ : true ==> to_uint q_s <= to_uint nq_s <= spx_len
    /\ queue.[to_uint nq_s] = W32.of_int spx_len
    /\ st.[spx_len] = W32.zero /\ en.[spx_len] = W32.zero
    /\ (forall k, to_uint q_s <= k < to_uint nq_s =>
          to_uint st.[to_uint queue.[k]] < to_uint en.[to_uint queue.[k]])
    /\ to_uint act = bcnt (fun k => lpos.[k]) (fun k => lstop.[k]) 8).                                              (* the setup establishes the invariant *)
- move=> _ _ act0 en0 lpos0 lstop0 nq_s0 q_s0 queue0 st0.                                                           (* the state after the setup *)
  split; 1: by case.                                                                                                (* the invariant *)
  move=> hI.                                                                                                        (* from the invariant *)
  split; 1: exact hI.                                                                                               (* the invariant *)
  move=> act1 lpos1 lstop1 q_s1.                                                                                    (* at the exit *)
  split.                                                                                                            (* no steps left means act = 0 *)
  + move=> [#] _ _ _ _ _ hq hact hv.                                                                                (* the invariant and measure <= 0 *)
    have := bcnt_le_lrem (fun k => lpos1.[k]) (fun k => lstop1.[k]) 8.                                              (* busy count <= lane steps *)
    have := qrem_ge0 (fun k => queue0.[k]) (fun k => st0.[k]) (fun k => en0.[k]) (to_uint q_s1) (to_uint nq_s0) hq. (* queue steps >= 0 *)
    move=> hq0 hb.                                                                                                  (* the bounds *)
    apply W32.to_uint_eq.                                                                                           (* as integers *)
    rewrite W32.to_uint0.                                                                                           (* act = 0 *)
    smt(bcnt_le_lrem lrem_ge0 W32.to_uint_cmp).                                                                     (* the busy count is 0 *)
  by move=> _ _ i0; smt().                                                                                          (* the copy-out loop exits *)
wp.                                                                                                                 (* the last writes *)
while (0 <= j <= 8 /\ nq = nq_s /\ q_s = W32.zero /\ one = W32.one
    /\ to_uint q <= to_uint nq_s /\ to_uint nq_s <= spx_len
    /\ queue.[to_uint nq_s] = W32.of_int spx_len
    /\ st.[spx_len] = W32.zero /\ en.[spx_len] = W32.zero
    /\ (forall k, 0 <= k < to_uint nq_s =>
          to_uint st.[to_uint queue.[k]] < to_uint en.[to_uint queue.[k]])
    /\ (forall k, j <= k < 8 => lpos.[k] = W32.zero /\ lstop.[k] = W32.zero)
    /\ to_uint act = bcnt (fun k => lpos.[k]) (fun k => lstop.[k]) j /\ to_uint act <= j)
  (8 - j).                                                                                                          (* the first round: the lanes start idle *)
+ move=> z0.                                                                                                        (* lanes left *)
  wp.                                                                                                               (* the lane updates *)
  while (true) (inc - w).                                                                                           (* the copy-in loop *)
  * by move=> z1; auto => /#.                                                                                       (* counts up to inc *)
  wp.                                                                                                               (* the queue head *)
  while (true) (inc - w).                                                                                           (* the copy-out loop *)
  * by move=> z1; auto => /#.                                                                                       (* counts up to inc *)
  auto => &hr [#] hj0 hj1 hnq hqs hone hq1 hns hqn hst hen hpos hlan hact hact4 hj4 hz0 /=.                         (* the lane body *)
  move=> w0.                                                                                                        (* first copy loop *)
  split; 1: smt().                                                                                                  (* it exits *)
  move=> _ w1.                                                                                                      (* second copy loop *)
  split; 1: smt().                                                                                                  (* it exits *)
  move=> _.                                                                                                         (* the lane step *)
  have hjr : 0 <= j{hr} < 8 by smt().                                                                               (* j is a lane *)
  have [hlp hls] := hlan j{hr} _; 1: smt().                                                                         (* lane j is idle *)
  rewrite /SLH64.protect_32 hone hnq /= !to_uint_zeroextu64 !neq01 and01.                                           (* the flags as conditions *)
  rewrite !(get_set8 _ j{hr}) //.                                                                                   (* the lanes as functions *)
  rewrite /SLH64.protect_32 /=.                                                                                     (* the queue head unprotected *)
  pose LP := "_.[_]" lpos{hr}.                                                                                      (* the lane positions ... *)
  pose LS := "_.[_]" lstop{hr}.                                                                                     (* ... and stops *)
  pose QU := "_.[_]" queue{hr}.                                                                                     (* the queue ... *)
  pose ST := "_.[_]" st{hr}.                                                                                        (* ... with the chain starts ... *)
  pose EN := "_.[_]" en{hr}.                                                                                        (* ... and stops *)
  rewrite -/(adv LP LS j{hr}) -/(fin LP LS j{hr}) -/(nhead LP LS q{hr} nq_s{hr} j{hr}).                             (* the step, at its stop, the new head *)
  rewrite -/(nposj LP LS QU ST q{hr} j{hr}) -/(nstopj LP LS QU EN q{hr} j{hr}).                                     (* lane j's new pos and stop *)
  rewrite -/(npos LP LS QU ST q{hr} j{hr}) -/(nstop LP LS QU EN q{hr} j{hr}).                                       (* the new lanes *)
  move: hact; rewrite -/LP -/LS => hact.                                                                            (* the count in the same terms *)
  have c1 := nhead_bounds LP LS W32.zero q{hr} nq_s{hr} j{hr} _ _; 1,2: smt(W32.to_uint0 W32.to_uint_cmp).          (* the new head is in range *)
  have c2 := act_step LP LS QU ST EN q{hr} act{hr} j{hr} _ hact _; 1,2: smt().                                      (* act counts lanes 0 .. j *)
  have c3 := bcnt_le (npos LP LS QU ST q{hr} j{hr}) (nstop LP LS QU EN q{hr} j{hr}) (j{hr} + 1) _; 1: smt().        (* at most j + 1 of them *)
  do! split; try done.                                                                                              (* most of the invariant *)
  - smt().                                                                                                          (* 0 <= j + 1 *)
  - smt().                                                                                                          (* j + 1 <= 8 *)
  - smt().                                                                                                          (* the new head <= nq *)
  - move=> k hk.                                                                                                    (* the lanes after j ... *)
    rewrite (_ : k <> j{hr}) 1:/# /=.                                                                               (* ... are unchanged ... *)
    apply hlan.                                                                                                     (* ... so still idle *)
    smt().                                                                                                          (* the round *)
  - smt().                                                                                                          (* act <= j + 1 *)
  smt().                                                                                                            (* fewer lanes left *)
wp.                                                                                                                 (* the queue head and act *)
call Adrs.adrsc_x8_ll.                                                                                              (* the compressed addresses terminate (AdrsT) *)
call Hash.sha256_x8_state_cache_ll.                                                                                 (* the cached state terminates (HashT) *)
wp.                                                                                                                 (* the lane setup *)
while (0 <= j <= 8 /\ forall k, 0 <= k < j => lpos.[k] = W32.zero /\ lstop.[k] = W32.zero) (8 - j).                 (* the lanes start idle *)
+ move=> z0.                                                                                                        (* lanes left *)
  wp.                                                                                                               (* the lane writes *)
  while (true) (inc - w).                                                                                           (* the clearing loop *)
  * by move=> z1; auto => /#.                                                                                       (* counts up to inc *)
  auto => &hr [#] hj0 hj1 hlan hj4 hz0 w0.                                                                          (* the lane body *)
  move=> w1.                                                                                                        (* the clearing loop *)
  split; 1: smt().                                                                                                  (* it exits *)
  move=> _.                                                                                                         (* lane j set idle *)
  do! split; 1,2,4: smt().                                                                                          (* bounds and fewer lanes left *)
  move=> k hk.                                                                                                      (* lanes 0 .. j ... *)
  rewrite !Array8.get_set_if.                                                                                       (* ... after the writes ... *)
  smt().                                                                                                            (* ... are idle *)
wp.                                                                                                                 (* the queue setup *)
while (true) (inc - i).                                                                                             (* the zero-fill loop *)
+ by move=> z; auto => /#.                                                                                          (* counts up to inc *)
wp.                                                                                                                 (* the copy-in *)
while (true) (inc - i).                                                                                             (* the copy-in loop *)
+ by move=> z; auto => /#.                                                                                          (* counts up to inc *)
wp.                                                                                                                 (* the queue end *)
while (0 <= i <= spx_len /\ ms = W64.zero /\ one = W32.one /\ to_uint nq <= i
    /\ (forall k, 0 <= k < to_uint nq =>
          to_uint queue.[k] < i
          /\ to_uint st.[to_uint queue.[k]] < to_uint en.[to_uint queue.[k]]))
  (spx_len - i).                                                                                                    (* the queue fill: chains with steps *)
+ move=> z.                                                                                                         (* chains left *)
  auto => &hr [#] hi0 hi1 hms hone hnq hq hi hz /=.                                                                 (* the fill body *)
  rewrite /SLH64.protect_32 hone to_uint_zeroextu64 W32.ultE.                                                       (* the flag as a condition *)
  have hnqb : to_uint nq{hr} < wots_lanes by smt().                                                                 (* nq is a queue slot *)
  have hib : i{hr} < wots_lanes by smt().                                                                           (* and so is i *)
  split; 2: smt().                                                                                                  (* fewer chains left *)
  do! split; 1,2: smt().                                                                                            (* i stays in bounds *)
  - exact hms.                                                                                                      (* ms is 0 *)
  - case: (to_uint start{hr}.[i{hr}] < to_uint stop{hr}.[i{hr}]) => hb /=.                                          (* chain i has steps or not *)
    + rewrite w32_incS 1:/#.                                                                                        (* it has: nq + 1 *)
      smt().                                                                                                        (* <= i + 1 *)
    smt().                                                                                                          (* it has not: nq <= i + 1 *)
  - move=> k hk.                                                                                                    (* the queued chains *)
    have hnq1 : to_uint (nq{hr} + if to_uint start{hr}.[i{hr}] < to_uint stop{hr}.[i{hr}] then W32.one else W32.zero)
              = to_uint nq{hr} + b2i (to_uint start{hr}.[i{hr}] < to_uint stop{hr}.[i{hr}]).                        (* the new nq *)
    + case: (to_uint start{hr}.[i{hr}] < to_uint stop{hr}.[i{hr}]) => hb.                                           (* chain i has steps or not *)
      * by rewrite w32_incS 1:/#.                                                                                   (* nq + 1 *)
      by rewrite w32_add0 /b2i.                                                                                     (* nq *)
    move: hk; rewrite hnq1 => hk.                                                                                   (* k below the new nq *)
    rewrite !Array_wots_lanes.get_set_if.                                                                           (* the writes *)
    case: (k = to_uint nq{hr}) => hkn.                                                                              (* the new chain or an old one *)
    + have hb : to_uint start{hr}.[i{hr}] < to_uint stop{hr}.[i{hr}] by smt().                                      (* the new one has steps *)
      have -> /= : 0 <= to_uint nq{hr} < wots_lanes by smt(W32.to_uint_cmp).                                        (* the write lands *)
      rewrite W32.of_uintK modz_small 1:/# /=.                                                                      (* it is chain i *)
      smt().                                                                                                        (* below i + 1, with start < stop *)
    have [hq1 hq2] := hq k _; 1: smt().                                                                             (* an old one: below i, with steps *)
    smt().                                                                                                          (* untouched by the writes at i *)
wp.                                                                                                                 (* the counters *)
while (true) (inc - i).                                                                                             (* the queue init loop *)
+ by move=> z; auto => /#.                                                                                          (* counts up to inc *)
auto => /=.                                                                                                         (* the start *)
move=> i0.                                                                                                          (* the queue init loop *)
split; 1: smt().                                                                                                    (* it exits *)
move=> _.                                                                                                           (* the fill loop *)
split; 1: smt().                                                                                                    (* its invariant holds at 0 *)
move=> en0 i1 nq0 queue0 st0.                                                                                       (* after the fill loop *)
split; 1: smt().                                                                                                    (* it exits *)
move=> hi1 [#] hi0 hi1' hnq hq i2.                                                                                  (* its invariant *)
split; 1: smt().                                                                                                    (* the copy-in loop exits *)
move=> _ i3.                                                                                                        (* the zero-fill loop *)
split; 1: smt().                                                                                                    (* it exits *)
move=> _.                                                                                                           (* the lane setup *)
split; 1: smt().                                                                                                    (* its invariant holds at 0 *)
move=> j0 lp0 ls0.                                                                                                  (* after the lane setup *)
split; 1: smt().                                                                                                    (* it exits *)
move=> hj [#] hj0 hj1 hlan.                                                                                         (* its invariant *)
have hnqb : to_uint nq0 < wots_lanes by smt().                                                                      (* nq is a queue slot *)
have hset : queue0.[to_uint nq0 <- W32.of_int spx_len].[to_uint nq0] = W32.of_int spx_len.                          (* the dummy chain ends the queue *)
+ by rewrite Array_wots_lanes.get_set_if /=; smt(W32.to_uint_cmp).                                                  (* the write lands *)
have hqk : forall k, 0 <= k < to_uint nq0 =>
    to_uint st0.[spx_len <- W32.zero].[to_uint queue0.[to_uint nq0 <- W32.of_int spx_len].[k]]
    < to_uint en0.[spx_len <- W32.zero].[to_uint queue0.[to_uint nq0 <- W32.of_int spx_len].[k]].                   (* queued chains still have steps *)
+ move=> k hk.                                                                                                      (* a queued chain *)
  have [hk1 hk2] := hq k hk.                                                                                        (* below len, with steps *)
  rewrite !Array_wots_lanes.get_set_if (_ : k <> to_uint nq0) 1:/# /=.                                              (* untouched by the writes *)
  smt().                                                                                                            (* at len *)
have hst : st0.[spx_len <- W32.zero].[spx_len] = W32.zero.                                                          (* the dummy chain starts at 0 *)
+ by rewrite Array_wots_lanes.get_set_if /= /#.                                                                     (* the write lands *)
have hen : en0.[spx_len <- W32.zero].[spx_len] = W32.zero.                                                          (* and stops at 0 *)
+ by rewrite Array_wots_lanes.get_set_if /= /#.                                                                     (* the write lands *)
rewrite /SLH64.protect_32 to_uint_zeroextu64 hset hst hen /=.                                                       (* the queue facts *)
split.                                                                                                              (* the first round's invariant at j = 0 *)
+ do! split => //; 1,2: smt(W32.to_uint_cmp).                                                                       (* the facts *)
  - smt().                                                                                                          (* all lanes idle *)
  by rewrite /bcnt StdBigop.Bigint.BIA.big_geq.                                                                     (* no lanes counted *)
move=> act j lpos lstop q.                                                                                          (* after the first round *)
split; 1: smt().                                                                                                    (* it exits *)
move=> hj4 [#] hj0' hj1' hq0 hns hqk' hlz hact hact4.                                                               (* its invariant *)
have hj' : j = 8 by smt().                                                                                          (* all 8 lanes done *)
rewrite -hj'.                                                                                                       (* at j = 8 *)
do! split => //.                                                                                                    (* the facts *)
smt(W32.to_uint_cmp).                                                                                               (* the queued chains from q *)
qed.

(* The wrapper of the refill loop. *)
lemma wots_chains_refill_x8_wrap_ll : islossless M.__wots_chains_refill_x8.
proof.
proc.                          (* replace the procedure by its body *)
wp.                            (* the copies of the result *)
call wots_chains_refill_x8_ll. (* the one call terminates *)
by auto.                       (* the copies of the arguments *)
qed.

(* The body of __wots_sign. *)
lemma wots_sign_ll : islossless M.wots_sign.
proof.
proc.                                   (* replace the procedure by its body *)
wp.                                     (* the end *)
call wots_chains_refill_x8_wrap_ll.     (* the chains terminate *)
while (true) (spx_len - j).             (* the start positions *)
- by move=> z; auto => /#.              (* counts up to len *)
wp.                                     (* the counters *)
call wots_sk_x8_wrap_ll.                (* the secret values terminate *)
call Adrs.setKeyPairAddress_terminates. (* setKeyPairAddress terminates (AdrsT) *)
call Adrs.getKeyPairAddress_terminates. (* getKeyPairAddress terminates (AdrsT) *)
call Adrs.setTypeAndClear_terminates.   (* setTypeAndClear terminates (AdrsT) *)
call Adrs.adrs_clone_ll.                (* the copy of ADRS terminates (AdrsT) *)
call Enc.wots_digits_terminates.        (* the digits terminate (EncodingT) *)
by auto => /#.                          (* the rest are assignments *)
qed.

(* The body of __wots_pkfromsig. *)
lemma wots_pkfromsig_ll : islossless M.wots_pkfromsig.
proof.
proc.                                   (* replace the procedure by its body *)
wp.                                     (* the end *)
call Hash.T_len_terminates.             (* T_len terminates (HashT) *)
wp.                                     (* the public-key ADRS *)
call Adrs.setKeyPairAddress_terminates. (* setKeyPairAddress terminates (AdrsT) *)
call Adrs.getKeyPairAddress_terminates. (* getKeyPairAddress terminates (AdrsT) *)
call Adrs.setTypeAndClear_terminates.   (* setTypeAndClear terminates (AdrsT) *)
call Adrs.adrs_clone_ll.                (* the copy of ADRS terminates (AdrsT) *)
wp.                                     (* the end of the chains *)
call wots_chains_refill_x8_wrap_ll.     (* the chains terminate *)
while (true) (spx_len - j).             (* the stop positions *)
- by move=> z; auto => /#.              (* counts up to len *)
wp.                                     (* the counters *)
while (true) (wots_sig - j).            (* the copy of the signature *)
- by move=> z; auto => /#.              (* counts up to its size *)
wp.                                     (* the counters *)
call Enc.wots_digits_terminates.        (* the digits terminate (EncodingT) *)
by auto => /#.                          (* the rest are assignments *)
qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 7: wots_sign(M, SK.seed, PK.seed, ADRS): the len chain values,
   chain i advanced by the i-th digit of wots_digits M.

   formosa-xmss: Correctness_WOTS.wots_sign_seed_addr (__wots_sign ~
   WOTS.sign_seed): the closest one; the secret values come from the PRF as
   in SLH-DSA. *)

(* Termination: __wots_sign always terminates. *)
lemma wots_sign_terminates : islossless M.__wots_sign.
proof.
proc.              (* replace the procedure by its body *)
wp.                (* the copies of the result *)
call wots_sign_ll. (* the one call terminates *)
by auto.           (* the copies of the arguments *)
qed.

(* Correctness: if __wots_sign terminates, its result is the one of the
   specification (partial correctness). *)
lemma wots_sign_correct (_m _sk_seed _pk_seed : bytes) (_a : adrs) :
  hoare [ M.__wots_sign :
       to_list m = _m
    /\ to_list skseed = _sk_seed
    /\ cache_ok _pk_seed cache_single
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = wots_sign R.p _m _sk_seed _pk_seed _a ].
proof. admit. qed.

(* Completeness: __wots_sign always terminates, with the result of the
   specification (total correctness: wots_sign_terminates and
   wots_sign_correct together). *)
lemma wots_sign_complete (_m _sk_seed _pk_seed : bytes) (_a : adrs) :
  phoare [ M.__wots_sign :
       to_list m = _m
    /\ to_list skseed = _sk_seed
    /\ cache_ok _pk_seed cache_single
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = wots_sign R.p _m _sk_seed _pk_seed _a ] = 1%r.
proof. by conseq wots_sign_terminates (wots_sign_correct _m _sk_seed _pk_seed _a). qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 8: wots_pkFromSig(sig, M, PK.seed, ADRS): the WOTS+ public key
   from a signature, each chain completed to w - 1 steps, then T_len.

   formosa-xmss: Correctness_WOTS.pk_from_sig_correct (__wots_pk_from_sig ~
   WOTS.pkFromSig); the signature is an array here, not a pointer into
   memory as there. *)

(* Termination: __wots_pkfromsig always terminates. *)
lemma wots_pkFromSig_terminates : islossless M.__wots_pkfromsig.
proof.
proc.                   (* replace the procedure by its body *)
wp.                     (* the copies of the result *)
call wots_pkfromsig_ll. (* the one call terminates *)
by auto.                (* the copies of the arguments *)
qed.

(* Correctness: if __wots_pkfromsig terminates, its result is the one of the
   specification (partial correctness). *)
lemma wots_pkFromSig_correct (_sig _m _pk_seed : bytes) (_a : adrs) :
  hoare [ M.__wots_pkfromsig :
       to_list sig_wots = _sig
    /\ to_list m = _m
    /\ cache_ok _pk_seed cache_single
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = wots_pkFromSig R.p _sig _m _pk_seed _a ].
proof. admit. qed.

(* Completeness: __wots_pkfromsig always terminates, with the result of the
   specification (total correctness: wots_pkFromSig_terminates and
   wots_pkFromSig_correct together). *)
lemma wots_pkFromSig_complete (_sig _m _pk_seed : bytes) (_a : adrs) :
  phoare [ M.__wots_pkfromsig :
       to_list sig_wots = _sig
    /\ to_list m = _m
    /\ cache_ok _pk_seed cache_single
    /\ adrs_of adrs = _a
    ==>
       to_list res.`1 = wots_pkFromSig R.p _sig _m _pk_seed _a ] = 1%r.
proof. by conseq wots_pkFromSig_terminates (wots_pkFromSig_correct _sig _m _pk_seed _a). qed.

end WotsSha2lT.
