(* EncodingT.ec: the functional correctness of base_2b and the WOTS+ digits
   (FIPS 205 Algorithms 2 to 4).


   Every specification function f gets three lemmas about the Jasmin
   procedure that implements it:
     f_terminates : the procedure is lossless (it always terminates);
     f_correct    : a hoare judgment: if it terminates, the result is f's;
     f_complete   : a phoare judgment = 1: it terminates with f's result.
   f_complete follows from the other two (conseq f_terminates f_correct).

   The specification is FIPS 205 as FIPS205_Encoding.ec and FIPS205_WOTS.ec.
   The implementation is src/slhdsa/avx2/sct/common/misc/baseb.jinc and the
   checksum of wots/wots_{shake,sha2}.jinc.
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
require BaseShakeT BaseSha2sT BaseSha2lT.

(* toInt and toByte (Algorithms 2 and 3) have no procedure of their own:
   the implementation computes them inline (in __indices_to_regs, which the
   lemma split_digest of InternalT covers, and in the ADRS setters, whose
   lemmas of AdrsT relate the words to toByte through adrs_of). *)

(* ==================================================================== *)
(* Encoding, for the SHAKE parameter sets (SLH-DSA-SHAKE-128s/f, -192s/f,
   -256s/f). *)
abstract theory EncodingShakeT.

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

(* ------------------------------------------------------------------ *)
(* Algorithm 4: base_2b(M, lg_w, len_1): the len_1 base-w digits of the
   n-byte message a WOTS+ key signs (Algorithms 7 and 8, line 2).

   formosa-xmss: Correctness_WOTS.base_w_results_64 (64 digits of 32 bytes,
   w = 16): adapt the length to len_1 = 2n. *)

(* (SHAKE) Termination: baseb_wots_m____base_b always terminates. *)
lemma base_2b_wots_msg_terminates : islossless M.baseb_wots_m____base_b.
proof.
  proc. (* replace M.baseb_wots_m____base_b by its body *)

  while (true) (spx_len1 - out). (* the digit loop: one message digit per round *)

  (* while: code in the digit loop *)
  - move=> z. wp.

    while (true) (4 - to_uint bits). (* the byte loop: read bytes until 4 bits are buffered *)

    (* while: code in the byte loop *)
    - move=> z0. auto.
      move=> &hr [h <-]. exact (ult_incrc32n _ 4 8 _ _ _ h). (* bits grows by 8 and stays below 2^32, so the variant shrinks *)

    (* while: code before the byte loop *)
    auto. move=> &hr [_ <-] b0. split.
    - by apply ult_stopc32.  (* the byte loop stops once its variant is <= 0 *)
    move=> _. exact lt_incr. (* out grows by one, so the variant shrinks *)

  (* while: code before the digit loop *)
  auto. move=> _ _ o0.
  exact lt_stop. (* the digit loop stops once its variant is <= 0 *)
qed.

(* (SHAKE) Correctness: if baseb_wots_m____base_b terminates, its result is
   the one of the specification (partial correctness). *)
lemma base_2b_wots_msg_correct (_x : bytes) :
  hoare [ M.baseb_wots_m____base_b :
       to_list input = _x
    ==>
       map W32.to_uint (to_list res) = base_2b _x R.p.`lgw (len1 R.p) ].
proof. admit. qed.

(* (SHAKE) Completeness: baseb_wots_m____base_b always terminates, with the
   result of the specification (total correctness:
   base_2b_wots_msg_terminates and base_2b_wots_msg_correct together). *)
lemma base_2b_wots_msg_complete (_x : bytes) :
  phoare [ M.baseb_wots_m____base_b :
       to_list input = _x
    ==>
       map W32.to_uint (to_list res) = base_2b _x R.p.`lgw (len1 R.p) ] = 1%r.
proof.
  by conseq base_2b_wots_msg_terminates (base_2b_wots_msg_correct _x).
qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 4: base_2b(toByte(csum, 2), lg_w, len_2): the len_2 = 3 base-w
   digits of the checksum (Algorithms 7 and 8, line 7).

   formosa-xmss: Correctness_WOTS.base_w_results_3 (3 digits of 2 bytes):
   reusable almost as is. *)

(* (SHAKE) Termination: baseb_wots_c____base_b always terminates. *)
lemma base_2b_wots_csum_terminates : islossless M.baseb_wots_c____base_b.
proof.
  proc. (* replace M.baseb_wots_c____base_b by its body *)

  while (true) (3 - out). (* the digit loop: one checksum digit per round *)

  (* while: code in the digit loop *)
  - move=> z. wp.

    while (true) (4 - to_uint bits). (* the byte loop: read bytes until 4 bits are buffered *)

    (* while: code in the byte loop *)
    - move=> z0. auto.
      move=> &hr [h <-]. exact (ult_incrc32n _ 4 8 _ _ _ h). (* bits grows by 8 and stays below 2^32, so the variant shrinks *)

    (* while: code before the byte loop *)
    auto. move=> &hr [_ <-] b0. split.
    - by apply ult_stopc32.  (* the byte loop stops once its variant is <= 0 *)
    move=> _. exact lt_incr. (* out grows by one, so the variant shrinks *)

  (* while: code before the digit loop *)
  auto. move=> _ _ o0.
  exact lt_stop. (* the digit loop stops once its variant is <= 0 *)
qed.

(* (SHAKE) Correctness: if baseb_wots_c____base_b terminates, its result is
   the one of the specification (partial correctness). *)
lemma base_2b_wots_csum_correct (_x : bytes) :
  hoare [ M.baseb_wots_c____base_b :
       to_list input = _x
    ==>
       map W32.to_uint (to_list res) = base_2b _x R.p.`lgw (len2 R.p) ].
proof. admit. qed.

(* (SHAKE) Completeness: baseb_wots_c____base_b always terminates, with the
   result of the specification (total correctness:
   base_2b_wots_csum_terminates and base_2b_wots_csum_correct together). *)
lemma base_2b_wots_csum_complete (_x : bytes) :
  phoare [ M.baseb_wots_c____base_b :
       to_list input = _x
    ==>
       map W32.to_uint (to_list res) = base_2b _x R.p.`lgw (len2 R.p) ] = 1%r.
proof.
  by conseq base_2b_wots_csum_terminates (base_2b_wots_csum_correct _x).
qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 4: base_2b(md, a, k): the k FORS indices of a bits each
   (Algorithms 16 and 17, line 2 resp. 1).

   formosa-xmss: none (XMSS has no FORS); the loop structure is the one of
   Correctness_WOTS.base_w_results_64 with b = a instead of 4. *)

(* (SHAKE) Termination: baseb_fors____base_b always terminates. *)
lemma base_2b_fors_terminates : islossless M.baseb_fors____base_b.
proof.
  have ha : 0 <= spx_a < 15. (* a, the FORS tree height, is at most 14 in every parameter set *)
  - split.
    - exact ge0_spx_a.
    move: le14_spx_a. by smt().
  proc.                      (* replace M.baseb_fors____base_b by its body *)

  while (true) (spx_k - out). (* the digit loop: one FORS index per round *)

  (* while: code in the digit loop *)
  - move=> z. wp.

    while (true) (spx_a - to_uint bits). (* the byte loop: read bytes until a bits are buffered *)

    (* while: code in the byte loop *)
    - move=> z0. auto.
      move=> &hr [h <-]. apply (ult_incrc32n _ spx_a 8 _ _ _ h). (* bits grows by 8 ... *)
      - done.                                                    (* ... a positive step ... *)
      - by case: ha.                                             (* ... below the bound 0 <= a ... *)
      move: ha => /=. by smt().                                  (* ... with a + 8 < 2^32, so the variant shrinks *)

    (* while: code before the byte loop *)
    auto. move=> &hr [_ <-] b0. split.
    - apply ult_stopc32. move: ha => /=. by smt(). (* the byte loop stops once its variant is <= 0 *)
    move=> _. exact lt_incr.                       (* out grows by one, so the variant shrinks *)

  (* while: code before the digit loop *)
  auto. move=> _ _ o0.
  exact lt_stop. (* the digit loop stops once its variant is <= 0 *)
qed.

(* (SHAKE) Correctness: if baseb_fors____base_b terminates, its result is the
   one of the specification (partial correctness). *)
lemma base_2b_fors_correct (_x : bytes) :
  hoare [ M.baseb_fors____base_b :
       to_list input = _x
    ==>
       map W32.to_uint (to_list res) = base_2b _x R.p.`a R.p.`k ].
proof. admit. qed.

(* (SHAKE) Completeness: baseb_fors____base_b always terminates, with the
   result of the specification (total correctness: base_2b_fors_terminates
   and base_2b_fors_correct together). *)
lemma base_2b_fors_complete (_x : bytes) :
  phoare [ M.baseb_fors____base_b :
       to_list input = _x
    ==>
       map W32.to_uint (to_list res) = base_2b _x R.p.`a R.p.`k ] = 1%r.
proof.
  by conseq base_2b_fors_terminates (base_2b_fors_correct _x).
qed.

(* ------------------------------------------------------------------ *)
(* Algorithms 7 and 8, lines 1 to 7: the len base-w digits that Algorithms 7
   and 8 sign: those of the message, then those of the shifted checksum
   (lines 1 to 7). The implementation computes them in __chain_lengths, from
   base_2b and __csum.

   formosa-xmss: Correctness_WOTS.wots_checksum_results (__csum ~
   WOTS.checksum) and the two base_w lemmas; XMSS composes them inside
   pk_from_sig_correct. *)

(* (SHAKE) Termination: __csum always terminates. A supporting lemma
   only: no specification function. *)
lemma csum_terminates : islossless M.__csum.
proof.
  proc. (* replace M.__csum by its body *)
  wp.

  while (true) (spx_len1 - i). (* the checksum loop over the len_1 message digits *)

  (* while: code in the checksum loop *)
  - move=> z. auto.
    move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before the checksum loop *)
  auto. move=> _ _ i0.
  exact lt_stop. (* the checksum loop stops once its variant is <= 0 *)
qed.

(* (SHAKE) Termination: __chain_lengths always terminates. *)
lemma wots_digits_terminates : islossless M.__chain_lengths.
proof.
  proc.                                  (* replace M.__chain_lengths by its body *)
  wp. call base_2b_wots_csum_terminates. (* ENCODING: base_2b of the checksum always terminates *)

  while (true) (inc - k). (* the byte loop over the checksum bytes *)

  (* while: code in the byte loop *)
  - move=> z. auto.
    move=> &hr [_ <-] /=. exact lt_incr. (* k grows by one, so the variant shrinks *)

  (* while: code before the byte loop *)
  wp. call csum_terminates.             (* ENCODING: __csum always terminates *)
  wp. call base_2b_wots_msg_terminates. (* ENCODING: base_2b of the message always terminates *)
  auto. move=> _ _ k0.
  exact lt_stop.                        (* the byte loop stops once its variant is <= 0 *)
qed.

(* (SHAKE) Correctness: if __chain_lengths terminates, its result is the one
   of the specification (partial correctness). *)
lemma wots_digits_correct (_msg : bytes) :
  hoare [ M.__chain_lengths :
       to_list msg = _msg
    ==>
       map W32.to_uint (to_list res) = wots_digits R.p _msg ].
proof. admit. qed.

(* (SHAKE) Completeness: __chain_lengths always terminates, with the result
   of the specification (total correctness: wots_digits_terminates and
   wots_digits_correct together). *)
lemma wots_digits_complete (_msg : bytes) :
  phoare [ M.__chain_lengths :
       to_list msg = _msg
    ==>
       map W32.to_uint (to_list res) = wots_digits R.p _msg ] = 1%r.
proof.
  by conseq wots_digits_terminates (wots_digits_correct _msg).
qed.

end EncodingShakeT.

(* ==================================================================== *)
(* Encoding, for the SHA2 parameter sets with n = 16 (SLH-DSA-SHA2-128s/f). *)
abstract theory EncodingSha2sT.

clone import BaseSha2sT.BaseSha2sT as B.
import R.
import Array_adrsc_fors WArray_adrsc_fors Array_fors_kpad8_bytes
 WArray_fors_kpad8_bytes Array_fors_roots Array_fors_sig WArray_fors_sig
 Array_fors_tree_bytes Array_ht_sig Array_idx_leaf_len Array_idx_tree_len
 Array_md_len Array_mgf1_out256 Array_spx_k Array_spx_m Array_spx_sig
 Array_xmss_sig WArray_xmss_sig Array_xmss_stack_bytes WArray_xmss_stack_bytes
 Array_xmss_tree_bytes WArray_xmss_tree_bytes.

(* ------------------------------------------------------------------ *)
(* Algorithm 4: base_2b(M, lg_w, len_1): the len_1 base-w digits of the
   n-byte message a WOTS+ key signs (Algorithms 7 and 8, line 2).

   formosa-xmss: Correctness_WOTS.base_w_results_64 (64 digits of 32 bytes,
   w = 16): adapt the length to len_1 = 2n. *)

(* (SHA2-128) Termination: baseb_wots_m____base_b always terminates. *)
lemma base_2b_wots_msg_terminates : islossless M.baseb_wots_m____base_b.
proof.
  proc. (* replace M.baseb_wots_m____base_b by its body *)

  while (true) (32 - out). (* the digit loop: one message digit per round *)

  (* while: code in the digit loop *)
  - move=> z. wp.

    while (true) (4 - to_uint bits). (* the byte loop: read bytes until 4 bits are buffered *)

    (* while: code in the byte loop *)
    - move=> z0. auto.
      move=> &hr [h <-]. exact (ult_incrc32n _ 4 8 _ _ _ h). (* bits grows by 8 and stays below 2^32, so the variant shrinks *)

    (* while: code before the byte loop *)
    auto. move=> &hr [_ <-] b0. split.
    - by apply ult_stopc32.  (* the byte loop stops once its variant is <= 0 *)
    move=> _. exact lt_incr. (* out grows by one, so the variant shrinks *)

  (* while: code before the digit loop *)
  auto. move=> _ _ o0.
  exact lt_stop. (* the digit loop stops once its variant is <= 0 *)
qed.

(* (SHA2-128) Correctness: if baseb_wots_m____base_b terminates, its result
   is the one of the specification (partial correctness). *)
lemma base_2b_wots_msg_correct (_x : bytes) :
  hoare [ M.baseb_wots_m____base_b :
       to_list input = _x
    ==>
       map W32.to_uint (to_list res) = base_2b _x R.p.`lgw (len1 R.p) ].
proof. admit. qed.

(* (SHA2-128) Completeness: baseb_wots_m____base_b always terminates, with
   the result of the specification (total correctness:
   base_2b_wots_msg_terminates and base_2b_wots_msg_correct together). *)
lemma base_2b_wots_msg_complete (_x : bytes) :
  phoare [ M.baseb_wots_m____base_b :
       to_list input = _x
    ==>
       map W32.to_uint (to_list res) = base_2b _x R.p.`lgw (len1 R.p) ] = 1%r.
proof.
  by conseq base_2b_wots_msg_terminates (base_2b_wots_msg_correct _x).
qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 4: base_2b(toByte(csum, 2), lg_w, len_2): the len_2 = 3 base-w
   digits of the checksum (Algorithms 7 and 8, line 7).

   formosa-xmss: Correctness_WOTS.base_w_results_3 (3 digits of 2 bytes):
   reusable almost as is. *)

(* (SHA2-128) Termination: baseb_wots_c____base_b always terminates. *)
lemma base_2b_wots_csum_terminates : islossless M.baseb_wots_c____base_b.
proof.
  proc. (* replace M.baseb_wots_c____base_b by its body *)

  while (true) (3 - out). (* the digit loop: one checksum digit per round *)

  (* while: code in the digit loop *)
  - move=> z. wp.

    while (true) (4 - to_uint bits). (* the byte loop: read bytes until 4 bits are buffered *)

    (* while: code in the byte loop *)
    - move=> z0. auto.
      move=> &hr [h <-]. exact (ult_incrc32n _ 4 8 _ _ _ h). (* bits grows by 8 and stays below 2^32, so the variant shrinks *)

    (* while: code before the byte loop *)
    auto. move=> &hr [_ <-] b0. split.
    - by apply ult_stopc32.  (* the byte loop stops once its variant is <= 0 *)
    move=> _. exact lt_incr. (* out grows by one, so the variant shrinks *)

  (* while: code before the digit loop *)
  auto. move=> _ _ o0.
  exact lt_stop. (* the digit loop stops once its variant is <= 0 *)
qed.

(* (SHA2-128) Correctness: if baseb_wots_c____base_b terminates, its result
   is the one of the specification (partial correctness). *)
lemma base_2b_wots_csum_correct (_x : bytes) :
  hoare [ M.baseb_wots_c____base_b :
       to_list input = _x
    ==>
       map W32.to_uint (to_list res) = base_2b _x R.p.`lgw (len2 R.p) ].
proof. admit. qed.

(* (SHA2-128) Completeness: baseb_wots_c____base_b always terminates, with
   the result of the specification (total correctness:
   base_2b_wots_csum_terminates and base_2b_wots_csum_correct together). *)
lemma base_2b_wots_csum_complete (_x : bytes) :
  phoare [ M.baseb_wots_c____base_b :
       to_list input = _x
    ==>
       map W32.to_uint (to_list res) = base_2b _x R.p.`lgw (len2 R.p) ] = 1%r.
proof.
  by conseq base_2b_wots_csum_terminates (base_2b_wots_csum_correct _x).
qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 4: base_2b(md, a, k): the k FORS indices of a bits each
   (Algorithms 16 and 17, line 2 resp. 1).

   formosa-xmss: none (XMSS has no FORS); the loop structure is the one of
   Correctness_WOTS.base_w_results_64 with b = a instead of 4. *)

(* (SHA2-128) Termination: baseb_fors____base_b always terminates. *)
lemma base_2b_fors_terminates : islossless M.baseb_fors____base_b.
proof.
  have ha : 0 <= spx_a < 15. (* a, the FORS tree height, is at most 14 in every parameter set *)
  - split.
    - exact ge0_spx_a.
    move: le14_spx_a. by smt().
  proc.                      (* replace M.baseb_fors____base_b by its body *)

  while (true) (spx_k - out). (* the digit loop: one FORS index per round *)

  (* while: code in the digit loop *)
  - move=> z. wp.

    while (true) (spx_a - to_uint bits). (* the byte loop: read bytes until a bits are buffered *)

    (* while: code in the byte loop *)
    - move=> z0. auto.
      move=> &hr [h <-]. apply (ult_incrc32n _ spx_a 8 _ _ _ h). (* bits grows by 8 ... *)
      - done.                                                    (* ... a positive step ... *)
      - by case: ha.                                             (* ... below the bound 0 <= a ... *)
      move: ha => /=. by smt().                                  (* ... with a + 8 < 2^32, so the variant shrinks *)

    (* while: code before the byte loop *)
    auto. move=> &hr [_ <-] b0. split.
    - apply ult_stopc32. move: ha => /=. by smt(). (* the byte loop stops once its variant is <= 0 *)
    move=> _. exact lt_incr.                       (* out grows by one, so the variant shrinks *)

  (* while: code before the digit loop *)
  auto. move=> _ _ o0.
  exact lt_stop. (* the digit loop stops once its variant is <= 0 *)
qed.

(* (SHA2-128) Correctness: if baseb_fors____base_b terminates, its result is
   the one of the specification (partial correctness). *)
lemma base_2b_fors_correct (_x : bytes) :
  hoare [ M.baseb_fors____base_b :
       to_list input = _x
    ==>
       map W32.to_uint (to_list res) = base_2b _x R.p.`a R.p.`k ].
proof. admit. qed.

(* (SHA2-128) Completeness: baseb_fors____base_b always terminates, with the
   result of the specification (total correctness: base_2b_fors_terminates
   and base_2b_fors_correct together). *)
lemma base_2b_fors_complete (_x : bytes) :
  phoare [ M.baseb_fors____base_b :
       to_list input = _x
    ==>
       map W32.to_uint (to_list res) = base_2b _x R.p.`a R.p.`k ] = 1%r.
proof.
  by conseq base_2b_fors_terminates (base_2b_fors_correct _x).
qed.

(* ------------------------------------------------------------------ *)
(* Algorithms 7 and 8, lines 1 to 7: the len base-w digits that Algorithms 7
   and 8 sign: those of the message, then those of the shifted checksum
   (lines 1 to 7). The implementation computes them in __chain_lengths, from
   base_2b and __csum.

   formosa-xmss: Correctness_WOTS.wots_checksum_results (__csum ~
   WOTS.checksum) and the two base_w lemmas; XMSS composes them inside
   pk_from_sig_correct. *)

(* (SHA2-128) Termination: __csum always terminates. A supporting lemma
   only: no specification function. *)
lemma csum_terminates : islossless M.__csum.
proof.
  proc. (* replace M.__csum by its body *)
  wp.

  while (true) (32 - i). (* the checksum loop over the len_1 message digits *)

  (* while: code in the checksum loop *)
  - move=> z. auto.
    move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before the checksum loop *)
  auto. move=> _ _ i0.
  exact lt_stop. (* the checksum loop stops once its variant is <= 0 *)
qed.

(* (SHA2-128) Termination: __chain_lengths always terminates. *)
lemma wots_digits_terminates : islossless M.__chain_lengths.
proof.
  proc.                                  (* replace M.__chain_lengths by its body *)
  wp. call base_2b_wots_csum_terminates. (* ENCODING: base_2b of the checksum always terminates *)

  while (true) (inc - k). (* the byte loop over the checksum bytes *)

  (* while: code in the byte loop *)
  - move=> z. auto.
    move=> &hr [_ <-] /=. exact lt_incr. (* k grows by one, so the variant shrinks *)

  (* while: code before the byte loop *)
  wp. call csum_terminates.             (* ENCODING: __csum always terminates *)
  wp. call base_2b_wots_msg_terminates. (* ENCODING: base_2b of the message always terminates *)
  auto. move=> _ _ k0.
  exact lt_stop.                        (* the byte loop stops once its variant is <= 0 *)
qed.

(* (SHA2-128) Correctness: if __chain_lengths terminates, its result is the
   one of the specification (partial correctness). *)
lemma wots_digits_correct (_msg : bytes) :
  hoare [ M.__chain_lengths :
       to_list msg = _msg
    ==>
       map W32.to_uint (to_list res) = wots_digits R.p _msg ].
proof. admit. qed.

(* (SHA2-128) Completeness: __chain_lengths always terminates, with the
   result of the specification (total correctness: wots_digits_terminates and
   wots_digits_correct together). *)
lemma wots_digits_complete (_msg : bytes) :
  phoare [ M.__chain_lengths :
       to_list msg = _msg
    ==>
       map W32.to_uint (to_list res) = wots_digits R.p _msg ] = 1%r.
proof.
  by conseq wots_digits_terminates (wots_digits_correct _msg).
qed.

end EncodingSha2sT.

(* ==================================================================== *)
(* Encoding, for the SHA2 parameter sets with n = 24 and 32 (SLH-DSA-
   SHA2-192s/f, -256s/f). *)
abstract theory EncodingSha2lT.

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

(* ------------------------------------------------------------------ *)
(* Algorithm 4: base_2b(M, lg_w, len_1): the len_1 base-w digits of the
   n-byte message a WOTS+ key signs (Algorithms 7 and 8, line 2).

   formosa-xmss: Correctness_WOTS.base_w_results_64 (64 digits of 32 bytes,
   w = 16): adapt the length to len_1 = 2n. *)

(* (SHA2-192/256) Termination: baseb_wots_m____base_b always terminates. *)
lemma base_2b_wots_msg_terminates : islossless M.baseb_wots_m____base_b.
proof.
  proc. (* replace M.baseb_wots_m____base_b by its body *)

  while (true) (spx_len1 - out). (* the digit loop: one message digit per round *)

  (* while: code in the digit loop *)
  - move=> z. wp.

    while (true) (4 - to_uint bits). (* the byte loop: read bytes until 4 bits are buffered *)

    (* while: code in the byte loop *)
    - move=> z0. auto.
      move=> &hr [h <-]. exact (ult_incrc32n _ 4 8 _ _ _ h). (* bits grows by 8 and stays below 2^32, so the variant shrinks *)

    (* while: code before the byte loop *)
    auto. move=> &hr [_ <-] b0. split.
    - by apply ult_stopc32.  (* the byte loop stops once its variant is <= 0 *)
    move=> _. exact lt_incr. (* out grows by one, so the variant shrinks *)

  (* while: code before the digit loop *)
  auto. move=> _ _ o0.
  exact lt_stop. (* the digit loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Correctness: if baseb_wots_m____base_b terminates, its
   result is the one of the specification (partial correctness). *)
lemma base_2b_wots_msg_correct (_x : bytes) :
  hoare [ M.baseb_wots_m____base_b :
       to_list input = _x
    ==>
       map W32.to_uint (to_list res) = base_2b _x R.p.`lgw (len1 R.p) ].
proof. admit. qed.

(* (SHA2-192/256) Completeness: baseb_wots_m____base_b always terminates,
   with the result of the specification (total correctness:
   base_2b_wots_msg_terminates and base_2b_wots_msg_correct together). *)
lemma base_2b_wots_msg_complete (_x : bytes) :
  phoare [ M.baseb_wots_m____base_b :
       to_list input = _x
    ==>
       map W32.to_uint (to_list res) = base_2b _x R.p.`lgw (len1 R.p) ] = 1%r.
proof.
  by conseq base_2b_wots_msg_terminates (base_2b_wots_msg_correct _x).
qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 4: base_2b(toByte(csum, 2), lg_w, len_2): the len_2 = 3 base-w
   digits of the checksum (Algorithms 7 and 8, line 7).

   formosa-xmss: Correctness_WOTS.base_w_results_3 (3 digits of 2 bytes):
   reusable almost as is. *)

(* (SHA2-192/256) Termination: baseb_wots_c____base_b always terminates. *)
lemma base_2b_wots_csum_terminates : islossless M.baseb_wots_c____base_b.
proof.
  proc. (* replace M.baseb_wots_c____base_b by its body *)

  while (true) (3 - out). (* the digit loop: one checksum digit per round *)

  (* while: code in the digit loop *)
  - move=> z. wp.

    while (true) (4 - to_uint bits). (* the byte loop: read bytes until 4 bits are buffered *)

    (* while: code in the byte loop *)
    - move=> z0. auto.
      move=> &hr [h <-]. exact (ult_incrc32n _ 4 8 _ _ _ h). (* bits grows by 8 and stays below 2^32, so the variant shrinks *)

    (* while: code before the byte loop *)
    auto. move=> &hr [_ <-] b0. split.
    - by apply ult_stopc32.  (* the byte loop stops once its variant is <= 0 *)
    move=> _. exact lt_incr. (* out grows by one, so the variant shrinks *)

  (* while: code before the digit loop *)
  auto. move=> _ _ o0.
  exact lt_stop. (* the digit loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Correctness: if baseb_wots_c____base_b terminates, its
   result is the one of the specification (partial correctness). *)
lemma base_2b_wots_csum_correct (_x : bytes) :
  hoare [ M.baseb_wots_c____base_b :
       to_list input = _x
    ==>
       map W32.to_uint (to_list res) = base_2b _x R.p.`lgw (len2 R.p) ].
proof. admit. qed.

(* (SHA2-192/256) Completeness: baseb_wots_c____base_b always terminates,
   with the result of the specification (total correctness:
   base_2b_wots_csum_terminates and base_2b_wots_csum_correct together). *)
lemma base_2b_wots_csum_complete (_x : bytes) :
  phoare [ M.baseb_wots_c____base_b :
       to_list input = _x
    ==>
       map W32.to_uint (to_list res) = base_2b _x R.p.`lgw (len2 R.p) ] = 1%r.
proof.
  by conseq base_2b_wots_csum_terminates (base_2b_wots_csum_correct _x).
qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 4: base_2b(md, a, k): the k FORS indices of a bits each
   (Algorithms 16 and 17, line 2 resp. 1).

   formosa-xmss: none (XMSS has no FORS); the loop structure is the one of
   Correctness_WOTS.base_w_results_64 with b = a instead of 4. *)

(* (SHA2-192/256) Termination: baseb_fors____base_b always terminates. *)
lemma base_2b_fors_terminates : islossless M.baseb_fors____base_b.
proof.
  have ha : 0 <= spx_a < 15. (* a, the FORS tree height, is at most 14 in every parameter set *)
  - split.
    - exact ge0_spx_a.
    move: le14_spx_a. by smt().
  proc.                      (* replace M.baseb_fors____base_b by its body *)

  while (true) (spx_k - out). (* the digit loop: one FORS index per round *)

  (* while: code in the digit loop *)
  - move=> z. wp.

    while (true) (spx_a - to_uint bits). (* the byte loop: read bytes until a bits are buffered *)

    (* while: code in the byte loop *)
    - move=> z0. auto.
      move=> &hr [h <-]. apply (ult_incrc32n _ spx_a 8 _ _ _ h). (* bits grows by 8 ... *)
      - done.                                                    (* ... a positive step ... *)
      - by case: ha.                                             (* ... below the bound 0 <= a ... *)
      move: ha => /=. by smt().                                  (* ... with a + 8 < 2^32, so the variant shrinks *)

    (* while: code before the byte loop *)
    auto. move=> &hr [_ <-] b0. split.
    - apply ult_stopc32. move: ha => /=. by smt(). (* the byte loop stops once its variant is <= 0 *)
    move=> _. exact lt_incr.                       (* out grows by one, so the variant shrinks *)

  (* while: code before the digit loop *)
  auto. move=> _ _ o0.
  exact lt_stop. (* the digit loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Correctness: if baseb_fors____base_b terminates, its result
   is the one of the specification (partial correctness). *)
lemma base_2b_fors_correct (_x : bytes) :
  hoare [ M.baseb_fors____base_b :
       to_list input = _x
    ==>
       map W32.to_uint (to_list res) = base_2b _x R.p.`a R.p.`k ].
proof. admit. qed.

(* (SHA2-192/256) Completeness: baseb_fors____base_b always terminates, with
   the result of the specification (total correctness:
   base_2b_fors_terminates and base_2b_fors_correct together). *)
lemma base_2b_fors_complete (_x : bytes) :
  phoare [ M.baseb_fors____base_b :
       to_list input = _x
    ==>
       map W32.to_uint (to_list res) = base_2b _x R.p.`a R.p.`k ] = 1%r.
proof.
  by conseq base_2b_fors_terminates (base_2b_fors_correct _x).
qed.

(* ------------------------------------------------------------------ *)
(* Algorithms 7 and 8, lines 1 to 7: the len base-w digits that Algorithms 7
   and 8 sign: those of the message, then those of the shifted checksum
   (lines 1 to 7). The implementation computes them in __chain_lengths, from
   base_2b and __csum.

   formosa-xmss: Correctness_WOTS.wots_checksum_results (__csum ~
   WOTS.checksum) and the two base_w lemmas; XMSS composes them inside
   pk_from_sig_correct. *)

(* (SHA2-192/256) Termination: __csum always terminates. A supporting lemma
   only: no specification function. *)
lemma csum_terminates : islossless M.__csum.
proof.
  proc. (* replace M.__csum by its body *)
  wp.

  while (true) (spx_len1 - i). (* the checksum loop over the len_1 message digits *)

  (* while: code in the checksum loop *)
  - move=> z. auto.
    move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before the checksum loop *)
  auto. move=> _ _ i0.
  exact lt_stop. (* the checksum loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Termination: __chain_lengths always terminates. *)
lemma wots_digits_terminates : islossless M.__chain_lengths.
proof.
  proc.                                  (* replace M.__chain_lengths by its body *)
  wp. call base_2b_wots_csum_terminates. (* ENCODING: base_2b of the checksum always terminates *)

  while (true) (inc - k). (* the byte loop over the checksum bytes *)

  (* while: code in the byte loop *)
  - move=> z. auto.
    move=> &hr [_ <-] /=. exact lt_incr. (* k grows by one, so the variant shrinks *)

  (* while: code before the byte loop *)
  wp. call csum_terminates.             (* ENCODING: __csum always terminates *)
  wp. call base_2b_wots_msg_terminates. (* ENCODING: base_2b of the message always terminates *)
  auto. move=> _ _ k0.
  exact lt_stop.                        (* the byte loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Correctness: if __chain_lengths terminates, its result is
   the one of the specification (partial correctness). *)
lemma wots_digits_correct (_msg : bytes) :
  hoare [ M.__chain_lengths :
       to_list msg = _msg
    ==>
       map W32.to_uint (to_list res) = wots_digits R.p _msg ].
proof. admit. qed.

(* (SHA2-192/256) Completeness: __chain_lengths always terminates, with the
   result of the specification (total correctness: wots_digits_terminates and
   wots_digits_correct together). *)
lemma wots_digits_complete (_msg : bytes) :
  phoare [ M.__chain_lengths :
       to_list msg = _msg
    ==>
       map W32.to_uint (to_list res) = wots_digits R.p _msg ] = 1%r.
proof.
  by conseq wots_digits_terminates (wots_digits_correct _msg).
qed.

end EncodingSha2lT.
