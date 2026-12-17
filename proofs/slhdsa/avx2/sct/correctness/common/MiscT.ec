(* MiscT.ec: the functional correctness of the small helper procedures
   from the Jasmin standard library that several layers use.

   Every procedure f gets three lemmas:
     f_terminates : the procedure is lossless (it always terminates);
     f_correct    : a hoare judgment: if it terminates, the result is the
                    expected one;
     f_complete   : a phoare judgment = 1: it terminates with that result.
   f_complete follows from the other two (conseq f_terminates f_correct).

   The implementation is src/slhdsa/avx2/sct/common/stdlib/memcpy/memcpy.jinc
   and src/slhdsa/avx2/sct/common/stdlib/memcmp/memcmp.jinc.
   Each family of parameter sets has its own generic model (Base<F>T), so
   the lemmas are stated once per family: <Layer>ShakeT, <Layer>Sha2sT and
   <Layer>Sha2lT. *)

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
require import SlhdsaRepr SlhdsaSupport.
require BaseShakeT BaseSha2sT BaseSha2lT.

(* ==================================================================== *)
(* Two facts about bytes for __memcmp: an OR is zero exactly when both
   bytes are, and an XOR is zero exactly when the bytes are equal. *)
lemma or0 (x y : W8.t) : (x `|` y = W8.zero) <=> (x = W8.zero /\ y = W8.zero).
proof.
  split.

  (* =>: every bit of x and of y is zero *)
  - move=> hz.
    split.
    - apply W8.wordP => i hi.          (* bit i of x ... *)
      have : (x `|` y).[i] = W8.zero.[i].
      - by rewrite hz.                 (* ... the OR has no bit i ... *)
      by rewrite W8.orwE W8.zerowE /#. (* ... so x has none *)
    - apply W8.wordP => i hi.          (* bit i of y ... *)
      have : (x `|` y).[i] = W8.zero.[i].
      - by rewrite hz.                 (* ... the OR has no bit i ... *)
      by rewrite W8.orwE W8.zerowE /#. (* ... so y has none *)

  (* <=: 0 | 0 = 0 *)
  - move=> [-> ->].
    by rewrite W8.orw0.
qed.

lemma xor0 (x y : W8.t) : (x `^` y = W8.zero) <=> (x = y).
proof.
  split.

  (* =>: no bit differs *)
  - move=> hz.
    apply W8.wordP => i hi.           (* bit i ... *)
    have : (x `^` y).[i] = W8.zero.[i].
    - by rewrite hz.                  (* ... the XOR has no bit i ... *)
    by rewrite W8.xorwE W8.zerowE /#. (* ... so x and y agree there *)

  (* <=: x ^ x = 0 *)
  - move=> ->.
    by rewrite W8.xorwK.
qed.

(* ==================================================================== *)
(* Misc, for the SHAKE parameter sets (SLH-DSA-SHAKE-128s/f, -192s/f,
   -256s/f). *)
abstract theory MiscShakeT.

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

(* n is a multiple of 8, so __copy_nbytes copies whole 64-bit words. *)
lemma spx_n_words : spx_n %% 8 = 0.
proof.
  rewrite /spx_n.                       (* unfold spx_n to a field of p *)
  case: p_family => [|[|[|[|[|]]]]] ->. (* one goal per parameter set *)
  - by rewrite /slh_dsa_shake_128s.     (* shake128s: compute *)
  - by rewrite /slh_dsa_shake_128f.     (* shake128f: compute *)
  - by rewrite /slh_dsa_shake_192s.     (* shake192s: compute *)
  - by rewrite /slh_dsa_shake_192f.     (* shake192f: compute *)
  - by rewrite /slh_dsa_shake_256s.     (* shake256s: compute *)
  - by rewrite /slh_dsa_shake_256f.     (* shake256f: compute *)
qed.

(* ------------------------------------------------------------------ *)
(* __copy_nbytes(out, in): copy the n bytes of in to out, one 64-bit word
   at a time. *)

(* (SHAKE) Termination: __copy_nbytes always terminates. *)
lemma copy_nbytes_terminates : islossless M.__copy_nbytes.
proof.
  proc. (* replace M.__copy_nbytes by its body *)

  while (true) (inc - i). (* loop over the 64-bit words *)

  (* while: code in the copy loop *)
  - move=> z. auto.                   (* only simple assignments remain *)
    move=> &hr [_ <-]. exact lt_incr. (* the variant inc - i shrinks *)

  (* while: code before the copy loop *)
  - auto. move=> _ _ /= i0. (* only simple assignments remain *)
    exact lt_stop.          (* the loop stops once its variant is <= 0 *)
qed.

(* (SHAKE) Correctness: if __copy_nbytes terminates, its result is a copy of
   in (partial correctness).

   Implementation: M.__copy_nbytes (Jasmin).
   Specification:  none: a byte copy. *)
lemma copy_nbytes_correct (_in : W8.t list) :
  hoare [ M.__copy_nbytes :
       to_list in_0 = _in
    ==>
       to_list res = _in ].
proof.
  proc. (* replace M.__copy_nbytes by its body *)

  while (to_list in_0 = _in /\ inc = spx_n %/ 8 /\ 0 <= i <= inc
      /\ forall j, 0 <= j < 8 * i => out.[j] = in_0.[j]). (* the first i words are copied *)

  (* while: code in the copy loop *)
  - auto.                                       (* one 64-bit word *)
    move=> &hr [#] hin hinc hi0 _ hprev hlt /=. (* the invariant, i < inc *)
    rewrite hin hinc /=.                        (* the kept facts *)
    split.
    - by smt().                                 (* i + 1 <= inc *)
    - move=> j hj.                              (* byte j below 8 (i + 1) ... *)
      rewrite Array_spx_n.initiE 1:/# /=.
      rewrite WArray_spx_n.get8_set64E 1,2:/#.  (* ... is in the written word or not *)
      case: (8 * i{hr} <= j < 8 * (i{hr} + 1)) => hj8 /=.

      (* inside the written word: byte j - 8 i of the word read from in *)
      - rewrite WArray_spx_n.get64E W8u8.pack8bE 1:/# W8u8.Pack.initiE 1:/# /=.
        by rewrite /init8 WArray_spx_n.initiE 1:/# /= /#. (* which is in.[j] *)

      (* outside the written word: as before *)
      - by rewrite /init8 /get8 WArray_spx_n.initiE 1:/# /= hprev 1:/#.

  (* while: code before the copy loop *)
  - auto.
    move=> &hr hin /=.                 (* the input *)
    have hn := spx_n_words.            (* n is a multiple of 8 ... *)
    have hn0 := ge0_spx_n.             (* ... and nonnegative *)
    rewrite hin /=.
    split.
    - by smt().                        (* the invariant at i = 0 *)
    - move=> i out hi [#] hi0 hi1 hcp. (* at the exit, i = n / 8 ... *)
      rewrite -hin.
      congr.
      apply Array_spx_n.tP => j hj.    (* ... so every byte ... *)
      by rewrite hcp 1:/#.             (* ... is copied *)
qed.

(* (SHAKE) Completeness: __copy_nbytes always terminates, with a copy of in
   as its result (total correctness: copy_nbytes_terminates and
   copy_nbytes_correct together). *)
lemma copy_nbytes_complete (_in : W8.t list) :
  phoare [ M.__copy_nbytes :
       to_list in_0 = _in
    ==>
       to_list res = _in ] = 1%r.
proof.
  by conseq copy_nbytes_terminates (copy_nbytes_correct _in).
qed.

(* ------------------------------------------------------------------ *)
(* __memcmp(a, b): compare the n bytes of a and b in constant time: the OR
   of their bytewise XORs, which is zero exactly when a = b. *)

(* (SHAKE) Termination: __memcmp always terminates. *)
lemma memcmp_terminates : islossless M.__memcmp.
proof.
  proc. (* replace M.__memcmp by its body *)

  while (true) (spx_n - i). (* loop over the bytes *)

  (* while: code in the compare loop *)
  - move=> z. auto.                   (* only simple assignments remain *)
    move=> &hr [_ <-]. exact lt_incr. (* the variant spx_n - i shrinks *)

  (* while: code before the compare loop *)
  - auto. move=> _ _ /= i0. (* only simple assignments remain *)
    exact lt_stop.          (* the loop stops once its variant is <= 0 *)
qed.

(* (SHAKE) Correctness: if __memcmp terminates, its result is zero exactly
   when a and b are equal (partial correctness).

   Implementation: M.__memcmp (Jasmin).
   Specification:  none: the equality of the two byte lists. *)
lemma memcmp_correct (_a _b : W8.t list) :
  hoare [ M.__memcmp :
       to_list a = _a
    /\ to_list b = _b
    ==>
       (res = W8.zero) <=> (_a = _b) ].
proof.
  proc. (* replace M.__memcmp by its body *)

  while (to_list a = _a /\ to_list b = _b /\ 0 <= i <= spx_n
      /\ ((acc = W8.zero) <=> (forall k, 0 <= k < i => a.[k] = b.[k]))). (* acc = 0 iff the first i bytes agree *)

  (* while: code in the compare loop *)
  - auto.                                     (* byte i *)
    move=> &hr [#] ha hb hi0 hi1 hacc hlt /=. (* the invariant, i < n *)
    rewrite ha hb /=.                         (* the kept facts *)
    split.
    - by smt().                               (* i + 1 <= n *)
    - rewrite or0 xor0 hacc.                  (* acc | (a.[i] ^ b.[i]) = 0: bytes 0 .. i - 1 and i agree *)
      split.

      (* =>: the first i + 1 bytes agree *)
      - move=> [hk heq] k hk'.
        case: (k = i{hr}) => hki.
        - by rewrite hki.     (* byte i *)
        - by rewrite hk 1:/#. (* a byte before it *)

      (* <=: so do the first i, and byte i *)
      - move=> hk.
        split.
        - move=> k hk'.
          by rewrite hk 1:/#. (* the first i *)
        - by rewrite hk 1:/#. (* byte i *)

  (* while: code before the compare loop *)
  - auto.
    move=> &hr [ha hb] /=.              (* the inputs *)
    have hn := ge0_spx_n.               (* n is nonnegative *)
    rewrite ha hb /=.
    split.
    - by smt().                         (* acc = 0 and no byte compared yet *)
    - move=> acc i hi [#] hi0 hi1 hacc. (* at the exit, i = n *)
      rewrite hacc -ha -hb.
      split.

      (* =>: all n bytes agree, so the arrays and their lists do *)
      - move=> hk.
        congr.
        apply Array_spx_n.tP => k hk'.
        by rewrite hk 1:/#.

      (* <=: equal lists come from equal arrays *)
      - move=> /Array_spx_n.to_list_inj -> k hk.
        done.
qed.

(* (SHAKE) Completeness: __memcmp always terminates, with a result that is
   zero exactly when a and b are equal (total correctness: memcmp_terminates
   and memcmp_correct together). *)
lemma memcmp_complete (_a _b : W8.t list) :
  phoare [ M.__memcmp :
       to_list a = _a
    /\ to_list b = _b
    ==>
       (res = W8.zero) <=> (_a = _b) ] = 1%r.
proof.
  by conseq memcmp_terminates (memcmp_correct _a _b).
qed.

end MiscShakeT.

(* ==================================================================== *)
(* Misc, for the SHA2 parameter sets with n = 16 (SLH-DSA-SHA2-128s/f). *)
abstract theory MiscSha2sT.

clone import BaseSha2sT.BaseSha2sT as B.
import R.
import Array_adrsc_fors WArray_adrsc_fors Array_fors_kpad8_bytes
 WArray_fors_kpad8_bytes Array_fors_roots Array_fors_sig WArray_fors_sig
 Array_fors_tree_bytes Array_ht_sig Array_idx_leaf_len Array_idx_tree_len
 Array_md_len Array_mgf1_out256 Array_spx_k Array_spx_m Array_spx_sig
 Array_xmss_sig WArray_xmss_sig Array_xmss_stack_bytes WArray_xmss_stack_bytes
 Array_xmss_tree_bytes WArray_xmss_tree_bytes.

(* ------------------------------------------------------------------ *)
(* __copy_nbytes(out, in): copy the n bytes of in to out, one 64-bit word
   at a time. *)

(* (SHA2-128) Termination: __copy_nbytes always terminates. *)
lemma copy_nbytes_terminates : islossless M.__copy_nbytes.
proof.
  proc. (* replace M.__copy_nbytes by its body *)

  while (true) (inc - i). (* loop over the 64-bit words *)

  (* while: code in the copy loop *)
  - move=> z. auto.                   (* only simple assignments remain *)
    move=> &hr [_ <-]. exact lt_incr. (* the variant inc - i shrinks *)

  (* while: code before the copy loop *)
  - auto. move=> _ _ /= i0. (* only simple assignments remain *)
    exact lt_stop.          (* the loop stops once its variant is <= 0 *)
qed.

(* (SHA2-128) Correctness: if __copy_nbytes terminates, its result is a copy of
   in (partial correctness).

   Implementation: M.__copy_nbytes (Jasmin).
   Specification:  none: a byte copy. *)
lemma copy_nbytes_correct (_in : W8.t list) :
  hoare [ M.__copy_nbytes :
       to_list in_0 = _in
    ==>
       to_list res = _in ].
proof.
  proc. (* replace M.__copy_nbytes by its body *)

  while (to_list in_0 = _in /\ inc = 16 %/ 8 /\ 0 <= i <= inc
      /\ forall j, 0 <= j < 8 * i => out.[j] = in_0.[j]). (* the first i words are copied *)

  (* while: code in the copy loop *)
  - auto.                                       (* one 64-bit word *)
    move=> &hr [#] hin hinc hi0 _ hprev hlt /=. (* the invariant, i < inc *)
    rewrite hin hinc /=.                        (* the kept facts *)
    split.
    - by smt().                                 (* i + 1 <= inc *)
    - move=> j hj.                              (* byte j below 8 (i + 1) ... *)
      rewrite Array16.initiE 1:/# /=.
      rewrite WArray16.get8_set64E 1,2:/#.      (* ... is in the written word or not *)
      case: (8 * i{hr} <= j < 8 * (i{hr} + 1)) => hj8 /=.

      (* inside the written word: byte j - 8 i of the word read from in *)
      - rewrite WArray16.get64E W8u8.pack8bE 1:/# W8u8.Pack.initiE 1:/# /=.
        by rewrite /init8 WArray16.initiE 1:/# /= /#. (* which is in.[j] *)

      (* outside the written word: as before *)
      - by rewrite /init8 /get8 WArray16.initiE 1:/# /= hprev 1:/#.

  (* while: code before the copy loop *)
  - auto.
    move=> &hr hin /=.                 (* the input *)
    rewrite hin /=.
    split.
    - by smt().                        (* the invariant at i = 0 *)
    - move=> i out hi [#] hi0 hi1 hcp. (* at the exit, i = n / 8 ... *)
      rewrite -hin.
      congr.
      apply Array16.tP => j hj.        (* ... so every byte ... *)
      by rewrite hcp 1:/#.             (* ... is copied *)
qed.

(* (SHA2-128) Completeness: __copy_nbytes always terminates, with a copy of in
   as its result (total correctness: copy_nbytes_terminates and
   copy_nbytes_correct together). *)
lemma copy_nbytes_complete (_in : W8.t list) :
  phoare [ M.__copy_nbytes :
       to_list in_0 = _in
    ==>
       to_list res = _in ] = 1%r.
proof.
  by conseq copy_nbytes_terminates (copy_nbytes_correct _in).
qed.

(* ------------------------------------------------------------------ *)
(* __memcmp(a, b): compare the n bytes of a and b in constant time: the OR
   of their bytewise XORs, which is zero exactly when a = b. *)

(* (SHA2-128) Termination: __memcmp always terminates. *)
lemma memcmp_terminates : islossless M.__memcmp.
proof.
  proc.         (* replace M.__memcmp by its body *)
  unroll for 3. (* write out the sixteen iterations of the compare loop *)
  by auto.      (* only simple assignments remain *)
qed.

(* (SHA2-128) Correctness: if __memcmp terminates, its result is zero exactly
   when a and b are equal (partial correctness).

   Implementation: M.__memcmp (Jasmin).
   Specification:  none: the equality of the two byte lists. *)
lemma memcmp_correct (_a _b : W8.t list) :
  hoare [ M.__memcmp :
       to_list a = _a
    /\ to_list b = _b
    ==>
       (res = W8.zero) <=> (_a = _b) ].
proof.
  proc. (* replace M.__memcmp by its body *)

  while (to_list a = _a /\ to_list b = _b /\ 0 <= i <= 16
      /\ ((acc = W8.zero) <=> (forall k, 0 <= k < i => a.[k] = b.[k]))). (* acc = 0 iff the first i bytes agree *)

  (* while: code in the compare loop *)
  - auto.                                     (* byte i *)
    move=> &hr [#] ha hb hi0 hi1 hacc hlt /=. (* the invariant, i < n *)
    rewrite ha hb /=.                         (* the kept facts *)
    split.
    - by smt().                               (* i + 1 <= n *)
    - rewrite or0 xor0 hacc.                  (* acc | (a.[i] ^ b.[i]) = 0: bytes 0 .. i - 1 and i agree *)
      split.

      (* =>: the first i + 1 bytes agree *)
      - move=> [hk heq] k hk'.
        case: (k = i{hr}) => hki.
        - by rewrite hki.     (* byte i *)
        - by rewrite hk 1:/#. (* a byte before it *)

      (* <=: so do the first i, and byte i *)
      - move=> hk.
        split.
        - move=> k hk'.
          by rewrite hk 1:/#. (* the first i *)
        - by rewrite hk 1:/#. (* byte i *)

  (* while: code before the compare loop *)
  - auto.
    move=> &hr [ha hb] /=.              (* the inputs *)
    rewrite ha hb /=.
    split.
    - by smt().                         (* acc = 0 and no byte compared yet *)
    - move=> acc i hi [#] hi0 hi1 hacc. (* at the exit, i = n *)
      rewrite hacc -ha -hb.
      split.

      (* =>: all n bytes agree, so the arrays and their lists do *)
      - move=> hk.
        congr.
        apply Array16.tP => k hk'.
        by rewrite hk 1:/#.

      (* <=: equal lists come from equal arrays *)
      - move=> /Array16.to_list_inj -> k hk.
        done.
qed.

(* (SHA2-128) Completeness: __memcmp always terminates, with a result that is
   zero exactly when a and b are equal (total correctness: memcmp_terminates
   and memcmp_correct together). *)
lemma memcmp_complete (_a _b : W8.t list) :
  phoare [ M.__memcmp :
       to_list a = _a
    /\ to_list b = _b
    ==>
       (res = W8.zero) <=> (_a = _b) ] = 1%r.
proof.
  by conseq memcmp_terminates (memcmp_correct _a _b).
qed.

end MiscSha2sT.

(* ==================================================================== *)
(* Misc, for the SHA2 parameter sets with n = 24 and 32 (SLH-DSA-
   SHA2-192s/f, -256s/f). *)
abstract theory MiscSha2lT.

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

(* n is a multiple of 8, so __copy_nbytes copies whole 64-bit words. *)
lemma spx_n_words : spx_n %% 8 = 0.
proof.
  rewrite /spx_n.                  (* unfold spx_n to a field of p *)
  case: p_family => [|[|[|]]] ->.  (* one goal per parameter set *)
  - by rewrite /slh_dsa_sha2_192s. (* sha2192s: compute *)
  - by rewrite /slh_dsa_sha2_192f. (* sha2192f: compute *)
  - by rewrite /slh_dsa_sha2_256s. (* sha2256s: compute *)
  - by rewrite /slh_dsa_sha2_256f. (* sha2256f: compute *)
qed.

(* ------------------------------------------------------------------ *)
(* __copy_nbytes(out, in): copy the n bytes of in to out, one 64-bit word
   at a time. *)

(* (SHA2-192/256) Termination: __copy_nbytes always terminates. *)
lemma copy_nbytes_terminates : islossless M.__copy_nbytes.
proof.
  proc. (* replace M.__copy_nbytes by its body *)

  while (true) (inc - i). (* loop over the 64-bit words *)

  (* while: code in the copy loop *)
  - move=> z. auto.                   (* only simple assignments remain *)
    move=> &hr [_ <-]. exact lt_incr. (* the variant inc - i shrinks *)

  (* while: code before the copy loop *)
  - auto. move=> _ _ /= i0. (* only simple assignments remain *)
    exact lt_stop.          (* the loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Correctness: if __copy_nbytes terminates, its result is a copy of
   in (partial correctness).

   Implementation: M.__copy_nbytes (Jasmin).
   Specification:  none: a byte copy. *)
lemma copy_nbytes_correct (_in : W8.t list) :
  hoare [ M.__copy_nbytes :
       to_list in_0 = _in
    ==>
       to_list res = _in ].
proof.
  proc. (* replace M.__copy_nbytes by its body *)

  while (to_list in_0 = _in /\ inc = spx_n %/ 8 /\ 0 <= i <= inc
      /\ forall j, 0 <= j < 8 * i => out.[j] = in_0.[j]). (* the first i words are copied *)

  (* while: code in the copy loop *)
  - auto.                                       (* one 64-bit word *)
    move=> &hr [#] hin hinc hi0 _ hprev hlt /=. (* the invariant, i < inc *)
    rewrite hin hinc /=.                        (* the kept facts *)
    split.
    - by smt().                                 (* i + 1 <= inc *)
    - move=> j hj.                              (* byte j below 8 (i + 1) ... *)
      rewrite Array_spx_n.initiE 1:/# /=.
      rewrite WArray_spx_n.get8_set64E 1,2:/#.  (* ... is in the written word or not *)
      case: (8 * i{hr} <= j < 8 * (i{hr} + 1)) => hj8 /=.

      (* inside the written word: byte j - 8 i of the word read from in *)
      - rewrite WArray_spx_n.get64E W8u8.pack8bE 1:/# W8u8.Pack.initiE 1:/# /=.
        by rewrite /init8 WArray_spx_n.initiE 1:/# /= /#. (* which is in.[j] *)

      (* outside the written word: as before *)
      - by rewrite /init8 /get8 WArray_spx_n.initiE 1:/# /= hprev 1:/#.

  (* while: code before the copy loop *)
  - auto.
    move=> &hr hin /=.                 (* the input *)
    have hn := spx_n_words.            (* n is a multiple of 8 ... *)
    have hn0 := ge0_spx_n.             (* ... and nonnegative *)
    rewrite hin /=.
    split.
    - by smt().                        (* the invariant at i = 0 *)
    - move=> i out hi [#] hi0 hi1 hcp. (* at the exit, i = n / 8 ... *)
      rewrite -hin.
      congr.
      apply Array_spx_n.tP => j hj.    (* ... so every byte ... *)
      by rewrite hcp 1:/#.             (* ... is copied *)
qed.

(* (SHA2-192/256) Completeness: __copy_nbytes always terminates, with a copy of in
   as its result (total correctness: copy_nbytes_terminates and
   copy_nbytes_correct together). *)
lemma copy_nbytes_complete (_in : W8.t list) :
  phoare [ M.__copy_nbytes :
       to_list in_0 = _in
    ==>
       to_list res = _in ] = 1%r.
proof.
  by conseq copy_nbytes_terminates (copy_nbytes_correct _in).
qed.

(* ------------------------------------------------------------------ *)
(* __memcmp(a, b): compare the n bytes of a and b in constant time: the OR
   of their bytewise XORs, which is zero exactly when a = b. *)

(* (SHA2-192/256) Termination: __memcmp always terminates. *)
lemma memcmp_terminates : islossless M.__memcmp.
proof.
  proc. (* replace M.__memcmp by its body *)

  while (true) (spx_n - i). (* loop over the bytes *)

  (* while: code in the compare loop *)
  - move=> z. auto.                   (* only simple assignments remain *)
    move=> &hr [_ <-]. exact lt_incr. (* the variant spx_n - i shrinks *)

  (* while: code before the compare loop *)
  - auto. move=> _ _ /= i0. (* only simple assignments remain *)
    exact lt_stop.          (* the loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Correctness: if __memcmp terminates, its result is zero exactly
   when a and b are equal (partial correctness).

   Implementation: M.__memcmp (Jasmin).
   Specification:  none: the equality of the two byte lists. *)
lemma memcmp_correct (_a _b : W8.t list) :
  hoare [ M.__memcmp :
       to_list a = _a
    /\ to_list b = _b
    ==>
       (res = W8.zero) <=> (_a = _b) ].
proof.
  proc. (* replace M.__memcmp by its body *)

  while (to_list a = _a /\ to_list b = _b /\ 0 <= i <= spx_n
      /\ ((acc = W8.zero) <=> (forall k, 0 <= k < i => a.[k] = b.[k]))). (* acc = 0 iff the first i bytes agree *)

  (* while: code in the compare loop *)
  - auto.                                     (* byte i *)
    move=> &hr [#] ha hb hi0 hi1 hacc hlt /=. (* the invariant, i < n *)
    rewrite ha hb /=.                         (* the kept facts *)
    split.
    - by smt().                               (* i + 1 <= n *)
    - rewrite or0 xor0 hacc.                  (* acc | (a.[i] ^ b.[i]) = 0: bytes 0 .. i - 1 and i agree *)
      split.

      (* =>: the first i + 1 bytes agree *)
      - move=> [hk heq] k hk'.
        case: (k = i{hr}) => hki.
        - by rewrite hki.     (* byte i *)
        - by rewrite hk 1:/#. (* a byte before it *)

      (* <=: so do the first i, and byte i *)
      - move=> hk.
        split.
        - move=> k hk'.
          by rewrite hk 1:/#. (* the first i *)
        - by rewrite hk 1:/#. (* byte i *)

  (* while: code before the compare loop *)
  - auto.
    move=> &hr [ha hb] /=.              (* the inputs *)
    have hn := ge0_spx_n.               (* n is nonnegative *)
    rewrite ha hb /=.
    split.
    - by smt().                         (* acc = 0 and no byte compared yet *)
    - move=> acc i hi [#] hi0 hi1 hacc. (* at the exit, i = n *)
      rewrite hacc -ha -hb.
      split.

      (* =>: all n bytes agree, so the arrays and their lists do *)
      - move=> hk.
        congr.
        apply Array_spx_n.tP => k hk'.
        by rewrite hk 1:/#.

      (* <=: equal lists come from equal arrays *)
      - move=> /Array_spx_n.to_list_inj -> k hk.
        done.
qed.

(* (SHA2-192/256) Completeness: __memcmp always terminates, with a result that is
   zero exactly when a and b are equal (total correctness: memcmp_terminates
   and memcmp_correct together). *)
lemma memcmp_complete (_a _b : W8.t list) :
  phoare [ M.__memcmp :
       to_list a = _a
    /\ to_list b = _b
    ==>
       (res = W8.zero) <=> (_a = _b) ] = 1%r.
proof.
  by conseq memcmp_terminates (memcmp_correct _a _b).
qed.

end MiscSha2lT.
