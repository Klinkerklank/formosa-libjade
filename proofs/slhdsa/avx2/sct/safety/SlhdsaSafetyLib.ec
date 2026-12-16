(* Word lemmas for the safety proofs of SLH-DSA (safety<set>.ec): the facts
   about values that the safety checks of the index computations need. *)
require import AllCore IntDiv.
from Jasmin require import JModel_x86.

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
