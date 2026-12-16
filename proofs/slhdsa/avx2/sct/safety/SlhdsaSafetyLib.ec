(* Word lemmas for the safety proofs of SLH-DSA (safety<set>.ec): the facts
   about values that the safety checks of the index computations need. *)
require import AllCore IntDiv.
from Jasmin require import JModel_x86 JByte_array Jcheck.

(* 1 shifted left by e (the x86 SHL, e below 64). *)
lemma shl1_64 (e : W32.t) : to_uint e < 64 =>
  to_uint (SHL_64 W64.one (truncateu8 e)).`6 = 2 ^ to_uint e.
proof.
move=> he.
rewrite /SHL_64 /shift_mask /=.
have ht : to_uint (truncateu8 e) = to_uint e.
- rewrite W4u8.to_uint_truncateu8 modz_small.
  - by smt(W32.to_uint_cmp).
  by done.
rewrite ht (modz_small (to_uint e)).
- by smt(W32.to_uint_cmp).
case: (to_uint e = 0) => h0.
- by rewrite h0 expr0 /= /flags_w /rflags_undefined /=.
rewrite /rflags_OF /= W64.to_uint_shl.
- by smt(W32.to_uint_cmp).
have h63 : 2 ^ to_uint e <= 2 ^ 63.
- apply StdOrder.IntOrder.ler_weexpn2l => //.
  by smt(W32.to_uint_cmp).
move: h63.
rewrite (_ : 2 ^ 63 = 9223372036854775808) 1:// => h63.
have h0e : 0 <= 2 ^ to_uint e.
- by apply StdOrder.IntOrder.expr_ge0.
rewrite W64.to_uint1 /= modz_small //.
by smt().
qed.

(* The modulus of __forest_label: 2^(k - z) / 2 is not 0 (k = a + 1,
   z <= a). *)
lemma shl1_shr1_nz (k : int) (z : W32.t) : to_uint z < k < 64 =>
  to_uint ((SHL_64 W64.one (truncateu8 (W32.of_int k - z))).`6 `>>` W8.one) <> 0.
proof.
move=> [hz hk].
have hk0 : 0 <= k.
- by smt(W32.to_uint_cmp).
have he : to_uint (W32.of_int k - z) = k - to_uint z.
- rewrite W32.to_uintB.
  - by rewrite W32.uleE W32.of_uintK modz_small /#.
  by rewrite W32.of_uintK modz_small /#.
have hs := shl1_64 (W32.of_int k - z) _.
- rewrite he.
  by smt(W32.to_uint_cmp).
rewrite /(`>>`) W8.to_uint1 /= W64.to_uint_shr 1:// hs he.
rewrite (_ : k - to_uint z = (k - to_uint z - 1) + 1) 1:/# exprS 1:/# /=.
rewrite mulKz 1://.
by smt(StdOrder.IntOrder.expr_gt0).
qed.

(* One byte inside a valid memory region [p, p + n) is valid: the byte
   reads of the message and context loops (smt does not do the arithmetic
   with ptr_modulus = 2^64 itself, hence the explicit transitivity). *)
lemma is_valid_byte mv (p n o : W64.t) :
  is_valid ptr_modulus mv (to_uint p) (to_uint n) => o \ult n =>
  is_valid ptr_modulus mv (to_uint (p + o)) 1.
proof.
rewrite W64.ultE /is_valid => [[hv [h0 hl]]] ho.
have hpo : to_uint p + to_uint o < ptr_modulus.
- apply (StdOrder.IntOrder.ltr_trans (to_uint p + to_uint n)).
  - by rewrite StdOrder.IntOrder.ltr_add2l.
  by exact hl.
have e : to_uint (p + o) = to_uint p + to_uint o.
- by rewrite W64.to_uintD_small.
rewrite e.
have [ho0 _] := W64.to_uint_cmp o.
split.
- move=> i hi.
  apply hv.
  by smt().
split.
- by apply StdOrder.IntOrder.addr_ge0.
apply (StdOrder.IntOrder.ler_lt_trans (to_uint p + to_uint n)).
- by smt().
by exact hl.
qed.

(* Writes into a byte array through a sub-array that never lose an
   initialised range: an initialised chunk, or the chunk read back from the
   same place (xmss_node puts the children it hashed back unchanged). *)
abstract theory SubInitKeep.

clone import SubByteArray as SB.
import Asmall Abig.

lemma is_init_set_sub_init t i k l :
  Abig.is_init t k l =>
  Abig.is_init (set_sub t i (Asmall.init_arr (W8.of_int 255))) k l.
proof.
move=> h.
rewrite /is_init => j hj1 hj2.
rewrite is_init_cell_set.
case: (i <= j < Asmall.size + i /\ 0 <= j < Abig.size) => _.
- by apply (Asmall.init_arrP witness).
by apply h.
qed.

lemma set_sub_get_sub t i : set_sub t i (get_sub t i) = t.
proof.
apply Abig.ext_eq => k hk.
rewrite get8_set_sub.
by smt(get8_get_sub).
qed.

end SubInitKeep.
