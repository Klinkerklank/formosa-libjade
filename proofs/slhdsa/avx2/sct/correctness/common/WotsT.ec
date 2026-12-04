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
require import FIPS205_Address_Props SlhdsaRepr AdrsProps.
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

(* One lane of the update loop. The lane j at pos p0 and stop e0 takes its
   step (p1 = p0 + 1 if p0 < e0); at its stop (p1 = e0) it takes the chain
   at the head of the queue (index q), or the dummy chain when the queue is
   empty (q = nq), whose start and stop are 0. Then:
   - the steps of the lanes and of the queue together drop by one exactly
     when the lane had a step to take: the sum with the count of the
     original busy lanes stays z;
   - act counts the busy lanes among 0 .. j. *)
lemma lane_step (lp ls lp0 ls0 qu st en lp' ls' : int -> W32.t)
                (q nq qs0 act p1 np ne q' act' : W32.t) (n j z : int) :
  0 <= j < n => n <= 8 =>
  to_uint qs0 <= to_uint q <= to_uint nq => to_uint nq < 4294967295 =>
  st (to_uint (qu (to_uint nq))) = W32.zero => en (to_uint (qu (to_uint nq))) = W32.zero =>
  (forall k, to_uint qs0 <= k < to_uint nq =>
     to_uint (st (to_uint (qu k))) < to_uint (en (to_uint (qu k)))) =>
  lp j = lp0 j => ls j = ls0 j =>
  to_uint act = bcnt lp ls j => to_uint act <= j =>
  lrem lp ls n + qrem qu st en (to_uint q) (to_uint nq) + bcnt lp0 ls0 j = z =>
  p1 = lp j + (if lp j \ult ls j then W32.one else W32.zero) =>
  np = (if p1 = ls j then st (to_uint (qu (to_uint q))) else p1) =>
  ne = (if p1 = ls j then en (to_uint (qu (to_uint q))) else ls j) =>
  q' = q + (if p1 = ls j /\ q \ult nq then W32.one else W32.zero) =>
  (forall k, lp' k = if k = j then np else lp k) =>
  (forall k, ls' k = if k = j then ne else ls k) =>
  act' = act + (if np \ult ne then W32.one else W32.zero) =>
     to_uint qs0 <= to_uint q' <= to_uint nq
  /\ to_uint act' = bcnt lp' ls' (j + 1) /\ to_uint act' <= j + 1
  /\ lrem lp' ls' n + qrem qu st en (to_uint q') (to_uint nq) + bcnt lp0 ls0 (j + 1) = z.
proof.
move=> hj hn [hq0 hq1] hnqb hst hen hpos hlp hls hact hact4 hsum hp1 hnp hne hq' hlp' hls' hact'.                                                                                       (* the state before and after the lane *)
have hb' : bcnt lp' ls' (j + 1) = bcnt lp ls j + b2i (to_uint np < to_uint ne).                                                                                                         (* the busy count of lanes 0 .. j *)
- rewrite /bcnt StdBigop.Bigint.BIA.big_int_recr 1:/# /= hlp' hls' /=.                                                                                                                  (* lane j last *)
  congr.                                                                                                                                                                                (* lanes 0 .. j - 1: *)
  apply StdBigop.Bigint.BIA.eq_big_int => k hk /=.                                                                                                                                      (* lane k < j ... *)
  by rewrite hlp' hls' (_ : k <> j) 1:/#.                                                                                                                                               (* ... is unchanged *)
have hb0 : bcnt lp0 ls0 (j + 1) = bcnt lp0 ls0 j + b2i (to_uint (lp j) < to_uint (ls j)).                                                                                               (* the original busy count, one lane on *)
- by rewrite /bcnt StdBigop.Bigint.BIA.big_int_recr 1:/# /= hlp hls.                                                                                                                    (* lane j as it was *)
have hl' : lrem lp' ls' n = lrem lp ls n - max 0 (to_uint (ls j) - to_uint (lp j)) + max 0 (to_uint ne - to_uint np).                                                                   (* the lane steps: lane j replaced *)
- rewrite /lrem (bigi_set (fun k => max 0 (to_uint (ls k) - to_uint (lp k))) (fun k => max 0 (to_uint (ls' k) - to_uint (lp' k))) n j) 1:/# /=.                                         (* one term changes *)
  + by move=> k _ hk; rewrite hlp' hls' /= hk.                                                                                                                                          (* the other lanes are unchanged *)
  by rewrite hlp' hls'.                                                                                                                                                                 (* lane j's new term *)
have hac : to_uint act' = to_uint act + b2i (to_uint np < to_uint ne).                                                                                                                  (* act counts lane j if busy *)
- rewrite hact' W32.ultE.                                                                                                                                                               (* as integers *)
  case: (to_uint np < to_uint ne) => h /=.                                                                                                                                              (* busy or not *)
  + by rewrite w32_incS /#.                                                                                                                                                             (* busy: act + 1, no overflow *)
  by rewrite /b2i.                                                                                                                                                                      (* not busy: act *)
case: (W32.to_uint_cmp (lp j)) => /= hcj0 hcj.                                                                                                                                          (* pos is a 32-bit value *)
case: (W32.to_uint_cmp (ls j)) => /= hce0 hce.                                                                                                                                          (* and so is stop *)
have hp1t : to_uint p1 = to_uint (lp j) + b2i (to_uint (lp j) < to_uint (ls j)).                                                                                                        (* the step: pos + 1 if busy *)
- rewrite hp1 W32.ultE.                                                                                                                                                                 (* as integers *)
  case: (to_uint (lp j) < to_uint (ls j)) => h /=.                                                                                                                                      (* busy or not *)
  + by rewrite w32_incS /#.                                                                                                                                                             (* busy: pos < stop, so pos + 1 does not overflow *)
  by rewrite /b2i.                                                                                                                                                                      (* not busy: pos *)
case: (p1 = ls j) => hfin.                                                                                                                                                              (* at its stop or not *)
- have hfe : to_uint (lp j) + b2i (to_uint (lp j) < to_uint (ls j)) = to_uint (ls j) by rewrite -hp1t hfin.                                                                             (* at its stop: its steps are used up *)
  case: (q \ult nq) => hav.                                                                                                                                                             (* a chain left in the queue or not *)
  + have hav' : to_uint q < to_uint nq by rewrite -W32.ultE.                                                                                                                            (* a chain left: q < nq *)
    have hqt : to_uint q' = to_uint q + 1 by rewrite hq' hfin hav /= w32_incS /#.                                                                                                       (* the lane takes it: q + 1 *)
    have hpq := hpos (to_uint q) _; 1: smt().                                                                                                                                           (* it has steps to take *)
    have hqr : qrem qu st en (to_uint q) (to_uint nq) = to_uint (en (to_uint (qu (to_uint q)))) - to_uint (st (to_uint (qu (to_uint q)))) + qrem qu st en (to_uint q + 1) (to_uint nq). (* its steps leave the queue ... *)
    * by rewrite /qrem StdBigop.Bigint.BIA.big_ltn 1:/#.                                                                                                                                (* ... the first term of the sum *)
    move: hnp hne; rewrite hfin /= => hnp hne.                                                                                                                                          (* ... and go to the lane *)
    rewrite hqt hb' hac hl' hb0 hnp hne.                                                                                                                                                (* the new sums *)
    smt().                                                                                                                                                                              (* the total is unchanged, less the step taken *)
  have hqq : to_uint q = to_uint nq.                                                                                                                                                    (* the queue is empty: q = nq *)
  * by move: hav; rewrite W32.ultE /#.                                                                                                                                                  (* q <= nq and not q < nq *)
  have hqt : to_uint q' = to_uint q by rewrite hq' hav /= ?w32_add0.                                                                                                                    (* q stays *)
  move: hnp hne; rewrite hfin /= hqq hst hen => hnp hne.                                                                                                                                (* the lane takes the dummy chain: 0 and 0 *)
  rewrite hqt hb' hac hl' hb0 hnp hne W32.to_uint0 /=.                                                                                                                                  (* the new sums *)
  smt().                                                                                                                                                                                (* the total is unchanged, less the step taken *)
have hqt : to_uint q' = to_uint q by rewrite hq' hfin /= ?w32_add0.                                                                                                                     (* not at its stop: q stays *)
move: hnp hne; rewrite hfin /= => hnp hne.                                                                                                                                              (* the lane keeps its chain *)
rewrite hqt hb' hac hl' hb0 hnp hne.                                                                                                                                                    (* the new sums *)
smt().                                                                                                                                                                                  (* the total is unchanged, less the step taken *)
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
    pose p1 := lpos{hr}.[j{hr}] + (if lpos{hr}.[j{hr}] \ult lstop{hr}.[j{hr}] then W32.one else W32.zero).          (* the step *)
    pose np := if p1 = lstop{hr}.[j{hr}] then st{hr}.[to_uint queue{hr}.[to_uint q{hr}]] else p1.                   (* the new pos *)
    pose ne := if p1 = lstop{hr}.[j{hr}] then en{hr}.[to_uint queue{hr}.[to_uint q{hr}]] else lstop{hr}.[j{hr}].    (* the new stop *)
    have := lane_step (fun k => lpos{hr}.[k]) (fun k => lstop{hr}.[k]) (fun k => lp0.[k])
      (fun k => ls0.[k]) (fun k => queue{hr}.[k]) (fun k => st{hr}.[k]) (fun k => en{hr}.[k])
      (fun k => if k = j{hr} then np else lpos{hr}.[k])
      (fun k => if k = j{hr} then ne else lstop{hr}.[k]) q{hr} nq_s{hr} qs0 act{hr} p1 np ne
      (q{hr} + if p1 = lstop{hr}.[j{hr}] /\ q{hr} \ult nq_s{hr} then W32.one else W32.zero)
      (act{hr} + if np \ult ne then W32.one else W32.zero) 4 j{hr} z
      hjr _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _.                                                                      (* one lane step *)
    - done.                                                                                                         (* 4 lanes *)
    - smt().                                                                                                        (* the queue head is in range *)
    - smt().                                                                                                        (* nq is small *)
    - by rewrite /= hqn W32.of_uintK modz_small 1:/# hst.                                                           (* the dummy chain starts at 0 *)
    - by rewrite /= hqn W32.of_uintK modz_small 1:/# hen.                                                           (* and stops at 0 *)
    - exact hpos.                                                                                                   (* queued chains have steps *)
    - done.                                                                                                         (* lane j's pos is as before *)
    - done.                                                                                                         (* lane j's stop is as before *)
    - done.                                                                                                         (* act counts lanes 0 .. j - 1 *)
    - done.                                                                                                         (* act <= j *)
    - done.                                                                                                         (* the sum so far *)
    - done.                                                                                                         (* the step *)
    - done.                                                                                                         (* the new pos *)
    - done.                                                                                                         (* the new stop *)
    - done.                                                                                                         (* the new queue head *)
    - done.                                                                                                         (* the new pos array *)
    - done.                                                                                                         (* the new stop array *)
    - done.                                                                                                         (* the new act *)
    rewrite /SLH64.protect_32 /= -/np -/ne.                                                                         (* the goal in the same terms *)
    move=> [#] c1 c2 c3 c4 c5.                                                                                      (* the lane-step facts *)
    do! split; try done.                                                                                            (* most of the invariant *)
    - smt().                                                                                                        (* 0 <= j + 1 *)
    - smt().                                                                                                        (* j + 1 <= 4 *)
    - move=> k hk.                                                                                                  (* the lanes after j ... *)
      rewrite (_ : k <> j{hr}) 1:/# /=.                                                                             (* ... are unchanged ... *)
      apply hlan.                                                                                                   (* ... so still as before *)
      smt().                                                                                                        (* the round *)
    - smt().                                                                                                        (* fewer lanes left *)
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
  pose p1 := lpos{hr}.[j{hr}] + (if lpos{hr}.[j{hr}] \ult lstop{hr}.[j{hr}] then W32.one else W32.zero).            (* the step *)
  pose np := if p1 = lstop{hr}.[j{hr}] then st{hr}.[to_uint queue{hr}.[to_uint q{hr}]] else p1.                     (* the new pos *)
  pose ne := if p1 = lstop{hr}.[j{hr}] then en{hr}.[to_uint queue{hr}.[to_uint q{hr}]] else lstop{hr}.[j{hr}].      (* the new stop *)
  have := lane_step (fun k => lpos{hr}.[k]) (fun k => lstop{hr}.[k]) (fun _ => W32.zero)
    (fun _ => W32.zero) (fun k => queue{hr}.[k]) (fun k => st{hr}.[k]) (fun k => en{hr}.[k])
    (fun k => if k = j{hr} then np else lpos{hr}.[k])
    (fun k => if k = j{hr} then ne else lstop{hr}.[k]) q{hr} nq_s{hr} W32.zero act{hr} p1 np ne
    (q{hr} + if p1 = lstop{hr}.[j{hr}] /\ q{hr} \ult nq_s{hr} then W32.one else W32.zero)
    (act{hr} + if np \ult ne then W32.one else W32.zero) 4 j{hr}
    (lrem (fun k => lpos{hr}.[k]) (fun k => lstop{hr}.[k]) 4
     + qrem (fun k => queue{hr}.[k]) (fun k => st{hr}.[k]) (fun k => en{hr}.[k])
         (to_uint q{hr}) (to_uint nq_s{hr})
     + bcnt (fun _ => W32.zero) (fun _ => W32.zero) j{hr})
    hjr _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _.                                                                        (* one lane step, from idle lanes *)
  - done.                                                                                                           (* 4 lanes *)
  - smt(W32.to_uint0 W32.to_uint_cmp).                                                                              (* the queue head is in range *)
  - smt().                                                                                                          (* nq is small *)
  - by rewrite /= hqn W32.of_uintK modz_small 1:/# hst.                                                             (* the dummy chain starts at 0 *)
  - by rewrite /= hqn W32.of_uintK modz_small 1:/# hen.                                                             (* and stops at 0 *)
  - by move=> k hk; apply hpos; smt(W32.to_uint0).                                                                  (* queued chains have steps *)
  - by rewrite /= hlp.                                                                                              (* lane j's pos is 0 *)
  - by rewrite /= hls.                                                                                              (* lane j's stop is 0 *)
  - done.                                                                                                           (* act counts lanes 0 .. j - 1 *)
  - done.                                                                                                           (* act <= j *)
  - done.                                                                                                           (* the sum (not used here) *)
  - done.                                                                                                           (* the step *)
  - done.                                                                                                           (* the new pos *)
  - done.                                                                                                           (* the new stop *)
  - done.                                                                                                           (* the new queue head *)
  - done.                                                                                                           (* the new pos array *)
  - done.                                                                                                           (* the new stop array *)
  - done.                                                                                                           (* the new act *)
  rewrite /SLH64.protect_32 /= -/np -/ne.                                                                           (* the goal in the same terms *)
  move=> [#] c1 c2 c3 c4 c5.                                                                                        (* the lane-step facts *)
  do! split; try done.                                                                                              (* most of the invariant *)
  - smt().                                                                                                          (* 0 <= j + 1 *)
  - smt().                                                                                                          (* j + 1 <= 4 *)
  - move=> k hk.                                                                                                    (* the lanes after j ... *)
    rewrite (_ : k <> j{hr}) 1:/# /=.                                                                               (* ... are unchanged ... *)
    apply hlan.                                                                                                     (* ... so still idle *)
    smt().                                                                                                          (* the round *)
  - smt().                                                                                                          (* fewer lanes left *)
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
proof. admit. qed.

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
proof. admit. qed.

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
    pose p1 := lpos{hr}.[j{hr}] + (if lpos{hr}.[j{hr}] \ult lstop{hr}.[j{hr}] then W32.one else W32.zero).          (* the step *)
    pose np := if p1 = lstop{hr}.[j{hr}] then st{hr}.[to_uint queue{hr}.[to_uint q{hr}]] else p1.                   (* the new pos *)
    pose ne := if p1 = lstop{hr}.[j{hr}] then en{hr}.[to_uint queue{hr}.[to_uint q{hr}]] else lstop{hr}.[j{hr}].    (* the new stop *)
    have := lane_step (fun k => lpos{hr}.[k]) (fun k => lstop{hr}.[k]) (fun k => lp0.[k])
      (fun k => ls0.[k]) (fun k => queue{hr}.[k]) (fun k => st{hr}.[k]) (fun k => en{hr}.[k])
      (fun k => if k = j{hr} then np else lpos{hr}.[k])
      (fun k => if k = j{hr} then ne else lstop{hr}.[k]) q{hr} nq_s{hr} qs0 act{hr} p1 np ne
      (q{hr} + if p1 = lstop{hr}.[j{hr}] /\ q{hr} \ult nq_s{hr} then W32.one else W32.zero)
      (act{hr} + if np \ult ne then W32.one else W32.zero) 8 j{hr} z
      hjr _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _.                                                                      (* one lane step *)
    - done.                                                                                                         (* 8 lanes *)
    - smt().                                                                                                        (* the queue head is in range *)
    - smt().                                                                                                        (* nq is small *)
    - by rewrite /= hqn W32.of_uintK modz_small 1:/# hst.                                                           (* the dummy chain starts at 0 *)
    - by rewrite /= hqn W32.of_uintK modz_small 1:/# hen.                                                           (* and stops at 0 *)
    - exact hpos.                                                                                                   (* queued chains have steps *)
    - done.                                                                                                         (* lane j's pos is as before *)
    - done.                                                                                                         (* lane j's stop is as before *)
    - done.                                                                                                         (* act counts lanes 0 .. j - 1 *)
    - done.                                                                                                         (* act <= j *)
    - done.                                                                                                         (* the sum so far *)
    - done.                                                                                                         (* the step *)
    - done.                                                                                                         (* the new pos *)
    - done.                                                                                                         (* the new stop *)
    - done.                                                                                                         (* the new queue head *)
    - done.                                                                                                         (* the new pos array *)
    - done.                                                                                                         (* the new stop array *)
    - done.                                                                                                         (* the new act *)
    rewrite /SLH64.protect_32 /= -/np -/ne.                                                                         (* the goal in the same terms *)
    move=> [#] c1 c2 c3 c4 c5.                                                                                      (* the lane-step facts *)
    do! split; try done.                                                                                            (* most of the invariant *)
    - smt().                                                                                                        (* 0 <= j + 1 *)
    - smt().                                                                                                        (* j + 1 <= 8 *)
    - move=> k hk.                                                                                                  (* the lanes after j ... *)
      rewrite (_ : k <> j{hr}) 1:/# /=.                                                                             (* ... are unchanged ... *)
      apply hlan.                                                                                                   (* ... so still as before *)
      smt().                                                                                                        (* the round *)
    - smt().                                                                                                        (* fewer lanes left *)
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
  pose p1 := lpos{hr}.[j{hr}] + (if lpos{hr}.[j{hr}] \ult lstop{hr}.[j{hr}] then W32.one else W32.zero).            (* the step *)
  pose np := if p1 = lstop{hr}.[j{hr}] then st{hr}.[to_uint queue{hr}.[to_uint q{hr}]] else p1.                     (* the new pos *)
  pose ne := if p1 = lstop{hr}.[j{hr}] then en{hr}.[to_uint queue{hr}.[to_uint q{hr}]] else lstop{hr}.[j{hr}].      (* the new stop *)
  have := lane_step (fun k => lpos{hr}.[k]) (fun k => lstop{hr}.[k]) (fun _ => W32.zero)
    (fun _ => W32.zero) (fun k => queue{hr}.[k]) (fun k => st{hr}.[k]) (fun k => en{hr}.[k])
    (fun k => if k = j{hr} then np else lpos{hr}.[k])
    (fun k => if k = j{hr} then ne else lstop{hr}.[k]) q{hr} nq_s{hr} W32.zero act{hr} p1 np ne
    (q{hr} + if p1 = lstop{hr}.[j{hr}] /\ q{hr} \ult nq_s{hr} then W32.one else W32.zero)
    (act{hr} + if np \ult ne then W32.one else W32.zero) 8 j{hr}
    (lrem (fun k => lpos{hr}.[k]) (fun k => lstop{hr}.[k]) 8
     + qrem (fun k => queue{hr}.[k]) (fun k => st{hr}.[k]) (fun k => en{hr}.[k])
         (to_uint q{hr}) (to_uint nq_s{hr})
     + bcnt (fun _ => W32.zero) (fun _ => W32.zero) j{hr})
    hjr _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _.                                                                        (* one lane step, from idle lanes *)
  - done.                                                                                                           (* 8 lanes *)
  - smt(W32.to_uint0 W32.to_uint_cmp).                                                                              (* the queue head is in range *)
  - smt().                                                                                                          (* nq is small *)
  - by rewrite /= hqn W32.of_uintK modz_small 1:/# hst.                                                             (* the dummy chain starts at 0 *)
  - by rewrite /= hqn W32.of_uintK modz_small 1:/# hen.                                                             (* and stops at 0 *)
  - by move=> k hk; apply hpos; smt(W32.to_uint0).                                                                  (* queued chains have steps *)
  - by rewrite /= hlp.                                                                                              (* lane j's pos is 0 *)
  - by rewrite /= hls.                                                                                              (* lane j's stop is 0 *)
  - done.                                                                                                           (* act counts lanes 0 .. j - 1 *)
  - done.                                                                                                           (* act <= j *)
  - done.                                                                                                           (* the sum (not used here) *)
  - done.                                                                                                           (* the step *)
  - done.                                                                                                           (* the new pos *)
  - done.                                                                                                           (* the new stop *)
  - done.                                                                                                           (* the new queue head *)
  - done.                                                                                                           (* the new pos array *)
  - done.                                                                                                           (* the new stop array *)
  - done.                                                                                                           (* the new act *)
  rewrite /SLH64.protect_32 /= -/np -/ne.                                                                           (* the goal in the same terms *)
  move=> [#] c1 c2 c3 c4 c5.                                                                                        (* the lane-step facts *)
  do! split; try done.                                                                                              (* most of the invariant *)
  - smt().                                                                                                          (* 0 <= j + 1 *)
  - smt().                                                                                                          (* j + 1 <= 8 *)
  - move=> k hk.                                                                                                    (* the lanes after j ... *)
    rewrite (_ : k <> j{hr}) 1:/# /=.                                                                               (* ... are unchanged ... *)
    apply hlan.                                                                                                     (* ... so still idle *)
    smt().                                                                                                          (* the round *)
  - smt().                                                                                                          (* fewer lanes left *)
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
    pose p1 := lpos{hr}.[j{hr}] + (if lpos{hr}.[j{hr}] \ult lstop{hr}.[j{hr}] then W32.one else W32.zero).          (* the step *)
    pose np := if p1 = lstop{hr}.[j{hr}] then st{hr}.[to_uint queue{hr}.[to_uint q{hr}]] else p1.                   (* the new pos *)
    pose ne := if p1 = lstop{hr}.[j{hr}] then en{hr}.[to_uint queue{hr}.[to_uint q{hr}]] else lstop{hr}.[j{hr}].    (* the new stop *)
    have := lane_step (fun k => lpos{hr}.[k]) (fun k => lstop{hr}.[k]) (fun k => lp0.[k])
      (fun k => ls0.[k]) (fun k => queue{hr}.[k]) (fun k => st{hr}.[k]) (fun k => en{hr}.[k])
      (fun k => if k = j{hr} then np else lpos{hr}.[k])
      (fun k => if k = j{hr} then ne else lstop{hr}.[k]) q{hr} nq_s{hr} qs0 act{hr} p1 np ne
      (q{hr} + if p1 = lstop{hr}.[j{hr}] /\ q{hr} \ult nq_s{hr} then W32.one else W32.zero)
      (act{hr} + if np \ult ne then W32.one else W32.zero) 8 j{hr} z
      hjr _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _.                                                                      (* one lane step *)
    - done.                                                                                                         (* 8 lanes *)
    - smt().                                                                                                        (* the queue head is in range *)
    - smt().                                                                                                        (* nq is small *)
    - by rewrite /= hqn W32.of_uintK modz_small 1:/# hst.                                                           (* the dummy chain starts at 0 *)
    - by rewrite /= hqn W32.of_uintK modz_small 1:/# hen.                                                           (* and stops at 0 *)
    - exact hpos.                                                                                                   (* queued chains have steps *)
    - done.                                                                                                         (* lane j's pos is as before *)
    - done.                                                                                                         (* lane j's stop is as before *)
    - done.                                                                                                         (* act counts lanes 0 .. j - 1 *)
    - done.                                                                                                         (* act <= j *)
    - done.                                                                                                         (* the sum so far *)
    - done.                                                                                                         (* the step *)
    - done.                                                                                                         (* the new pos *)
    - done.                                                                                                         (* the new stop *)
    - done.                                                                                                         (* the new queue head *)
    - done.                                                                                                         (* the new pos array *)
    - done.                                                                                                         (* the new stop array *)
    - done.                                                                                                         (* the new act *)
    rewrite /SLH64.protect_32 /= -/np -/ne.                                                                         (* the goal in the same terms *)
    move=> [#] c1 c2 c3 c4 c5.                                                                                      (* the lane-step facts *)
    do! split; try done.                                                                                            (* most of the invariant *)
    - smt().                                                                                                        (* 0 <= j + 1 *)
    - smt().                                                                                                        (* j + 1 <= 8 *)
    - move=> k hk.                                                                                                  (* the lanes after j ... *)
      rewrite (_ : k <> j{hr}) 1:/# /=.                                                                             (* ... are unchanged ... *)
      apply hlan.                                                                                                   (* ... so still as before *)
      smt().                                                                                                        (* the round *)
    - smt().                                                                                                        (* fewer lanes left *)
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
  pose p1 := lpos{hr}.[j{hr}] + (if lpos{hr}.[j{hr}] \ult lstop{hr}.[j{hr}] then W32.one else W32.zero).            (* the step *)
  pose np := if p1 = lstop{hr}.[j{hr}] then st{hr}.[to_uint queue{hr}.[to_uint q{hr}]] else p1.                     (* the new pos *)
  pose ne := if p1 = lstop{hr}.[j{hr}] then en{hr}.[to_uint queue{hr}.[to_uint q{hr}]] else lstop{hr}.[j{hr}].      (* the new stop *)
  have := lane_step (fun k => lpos{hr}.[k]) (fun k => lstop{hr}.[k]) (fun _ => W32.zero)
    (fun _ => W32.zero) (fun k => queue{hr}.[k]) (fun k => st{hr}.[k]) (fun k => en{hr}.[k])
    (fun k => if k = j{hr} then np else lpos{hr}.[k])
    (fun k => if k = j{hr} then ne else lstop{hr}.[k]) q{hr} nq_s{hr} W32.zero act{hr} p1 np ne
    (q{hr} + if p1 = lstop{hr}.[j{hr}] /\ q{hr} \ult nq_s{hr} then W32.one else W32.zero)
    (act{hr} + if np \ult ne then W32.one else W32.zero) 8 j{hr}
    (lrem (fun k => lpos{hr}.[k]) (fun k => lstop{hr}.[k]) 8
     + qrem (fun k => queue{hr}.[k]) (fun k => st{hr}.[k]) (fun k => en{hr}.[k])
         (to_uint q{hr}) (to_uint nq_s{hr})
     + bcnt (fun _ => W32.zero) (fun _ => W32.zero) j{hr})
    hjr _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _.                                                                        (* one lane step, from idle lanes *)
  - done.                                                                                                           (* 8 lanes *)
  - smt(W32.to_uint0 W32.to_uint_cmp).                                                                              (* the queue head is in range *)
  - smt().                                                                                                          (* nq is small *)
  - by rewrite /= hqn W32.of_uintK modz_small 1:/# hst.                                                             (* the dummy chain starts at 0 *)
  - by rewrite /= hqn W32.of_uintK modz_small 1:/# hen.                                                             (* and stops at 0 *)
  - by move=> k hk; apply hpos; smt(W32.to_uint0).                                                                  (* queued chains have steps *)
  - by rewrite /= hlp.                                                                                              (* lane j's pos is 0 *)
  - by rewrite /= hls.                                                                                              (* lane j's stop is 0 *)
  - done.                                                                                                           (* act counts lanes 0 .. j - 1 *)
  - done.                                                                                                           (* act <= j *)
  - done.                                                                                                           (* the sum (not used here) *)
  - done.                                                                                                           (* the step *)
  - done.                                                                                                           (* the new pos *)
  - done.                                                                                                           (* the new stop *)
  - done.                                                                                                           (* the new queue head *)
  - done.                                                                                                           (* the new pos array *)
  - done.                                                                                                           (* the new stop array *)
  - done.                                                                                                           (* the new act *)
  rewrite /SLH64.protect_32 /= -/np -/ne.                                                                           (* the goal in the same terms *)
  move=> [#] c1 c2 c3 c4 c5.                                                                                        (* the lane-step facts *)
  do! split; try done.                                                                                              (* most of the invariant *)
  - smt().                                                                                                          (* 0 <= j + 1 *)
  - smt().                                                                                                          (* j + 1 <= 8 *)
  - move=> k hk.                                                                                                    (* the lanes after j ... *)
    rewrite (_ : k <> j{hr}) 1:/# /=.                                                                               (* ... are unchanged ... *)
    apply hlan.                                                                                                     (* ... so still idle *)
    smt().                                                                                                          (* the round *)
  - smt().                                                                                                          (* fewer lanes left *)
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
