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
require import SlhdsaRepr.
require BaseShakeT BaseSha2sT BaseSha2lT.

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

(* ------------------------------------------------------------------ *)
(* __copy_nbytes(out, in): copy the n bytes of in to out, one 64-bit word
   at a time. *)

(* (SHAKE) Termination: __copy_nbytes always terminates. *)
lemma copy_nbytes_terminates : islossless M.__copy_nbytes.
proof.
  proc.                   (* replace M.__copy_nbytes by its body *)
  while (true) (inc - i). (* loop variant inc - i will decrease *)

  (* case 1: the loop body *)
  - move=> z.             (* introduce z, the loop variant *)
    auto.                 (* only simple assignments remain *)
    by smt().             (* the variant decreases *)

  (* case 2: the code before the loop *)
  - auto.                 (* the code before the loop is only simple assignments *)
    by smt().             (* the loop stops once the variant is <= 0 *)
qed.

(* (SHAKE) Correctness: if __copy_nbytes terminates, its result is a copy of
   in (partial correctness). *)
lemma copy_nbytes_correct (_in : W8.t list) :
  hoare [ M.__copy_nbytes :
       to_list in_0 = _in
    ==>
       to_list res = _in ].
proof. admit. qed.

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
  proc.                     (* replace M.__memcmp by its body *)
  while (true) (spx_n - i). (* loop variant spx_n - i will decrease *)

  (* case 1: the loop body *)
  - move=> z.               (* introduce z, the loop variant *)
    auto.                   (* only simple assignments remain *)
    by smt().               (* the variant decreases *)

  (* case 2: the code before the loop *)
  - auto.                   (* the code before the loop is only simple assignments *)
    by smt().               (* the loop stops once the variant is <= 0 *)
qed.

(* (SHAKE) Correctness: if __memcmp terminates, its result is zero exactly
   when a and b are equal (partial correctness). *)
lemma memcmp_correct (_a _b : W8.t list) :
  hoare [ M.__memcmp :
       to_list a = _a
    /\ to_list b = _b
    ==>
       (res = W8.zero) <=> (_a = _b) ].
proof. admit. qed.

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
  proc.                   (* replace M.__copy_nbytes by its body *)
  while (true) (inc - i). (* loop variant inc - i will decrease *)

  (* case 1: the loop body *)
  - move=> z.             (* introduce z, the loop variant *)
    auto.                 (* only simple assignments remain *)
    by smt().             (* the variant decreases *)

  (* case 2: the code before the loop *)
  - auto.                 (* the code before the loop is only simple assignments *)
    by smt().             (* the loop stops once the variant is <= 0 *)
qed.

(* (SHA2-128) Correctness: if __copy_nbytes terminates, its result is a copy of
   in (partial correctness). *)
lemma copy_nbytes_correct (_in : W8.t list) :
  hoare [ M.__copy_nbytes :
       to_list in_0 = _in
    ==>
       to_list res = _in ].
proof. admit. qed.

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
  proc.                  (* replace M.__memcmp by its body *)
  while (true) (16 - i). (* loop variant 16 - i will decrease *)

  (* case 1: the loop body *)
  - move=> z.            (* introduce z, the loop variant *)
    auto.                (* only simple assignments remain *)
    by smt().            (* the variant decreases *)

  (* case 2: the code before the loop *)
  - auto.                (* the code before the loop is only simple assignments *)
    by smt().            (* the loop stops once the variant is <= 0 *)
qed.

(* (SHA2-128) Correctness: if __memcmp terminates, its result is zero exactly
   when a and b are equal (partial correctness). *)
lemma memcmp_correct (_a _b : W8.t list) :
  hoare [ M.__memcmp :
       to_list a = _a
    /\ to_list b = _b
    ==>
       (res = W8.zero) <=> (_a = _b) ].
proof. admit. qed.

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

(* ------------------------------------------------------------------ *)
(* __copy_nbytes(out, in): copy the n bytes of in to out, one 64-bit word
   at a time. *)

(* (SHA2-192/256) Termination: __copy_nbytes always terminates. *)
lemma copy_nbytes_terminates : islossless M.__copy_nbytes.
proof.
  proc.                   (* replace M.__copy_nbytes by its body *)
  while (true) (inc - i). (* loop variant inc - i will decrease *)

  (* case 1: the loop body *)
  - move=> z.             (* introduce z, the loop variant *)
    auto.                 (* only simple assignments remain *)
    by smt().             (* the variant decreases *)

  (* case 2: the code before the loop *)
  - auto.                 (* the code before the loop is only simple assignments *)
    by smt().             (* the loop stops once the variant is <= 0 *)
qed.

(* (SHA2-192/256) Correctness: if __copy_nbytes terminates, its result is a copy of
   in (partial correctness). *)
lemma copy_nbytes_correct (_in : W8.t list) :
  hoare [ M.__copy_nbytes :
       to_list in_0 = _in
    ==>
       to_list res = _in ].
proof. admit. qed.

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
  proc.                     (* replace M.__memcmp by its body *)
  while (true) (spx_n - i). (* loop variant spx_n - i will decrease *)

  (* case 1: the loop body *)
  - move=> z.               (* introduce z, the loop variant *)
    auto.                   (* only simple assignments remain *)
    by smt().               (* the variant decreases *)

  (* case 2: the code before the loop *)
  - auto.                   (* the code before the loop is only simple assignments *)
    by smt().               (* the loop stops once the variant is <= 0 *)
qed.

(* (SHA2-192/256) Correctness: if __memcmp terminates, its result is zero exactly
   when a and b are equal (partial correctness). *)
lemma memcmp_correct (_a _b : W8.t list) :
  hoare [ M.__memcmp :
       to_list a = _a
    /\ to_list b = _b
    ==>
       (res = W8.zero) <=> (_a = _b) ].
proof. admit. qed.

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
