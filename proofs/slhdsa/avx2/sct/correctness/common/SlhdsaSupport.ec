(* SlhdsaSupport.ec: supporting lemmas that several SLH-DSA layers reuse.
   They are about words and integers only, not about the Jasmin model M,
   so this is a plain file (no <Layer>ShakeT/Sha2sT/Sha2lT theories), like
   SlhdsaRepr.ec. *)

require import AllCore.
from Jasmin require import JModel_x86.

(* ------------------------------------------------------------------ *)
(* Word loops `while (offset \ult len)` with the variant
   to_uint len - to_uint offset: one step shrinks the variant (ult_incr), and
   the loop stops once the variant is <= 0 (ult_stop). For 64-bit words
   (offsets into memory, HashT) and 32-bit words (the layer index, HtT). *)

(* Adding one to a 64-bit offset below its length shrinks the loop variant
   len - offset: the offset cannot wrap around, as it is below len < 2^64. *)
lemma ult_incr (x y : W64.t) :
  x \ult y => to_uint y - to_uint (x + W64.one) < to_uint y - to_uint x.
proof.
  rewrite W64.ultE. move=> hlt.                (* x < y as integers, call it hlt *)
  rewrite W64.to_uintD_small /=.               (* x + 1 does not wrap around ... *)
  - move: (W64.to_uint_cmp y) => /=. by smt(). (* ... as x < y < 2^64 *)
  - by smt().                                  (* and then y - (x + 1) < y - x *)
qed.

(* A 64-bit word loop with variant len - offset stops once the variant is
   <= 0. *)
lemma ult_stop (x y : W64.t) :
  to_uint y - to_uint x <= 0 => ! (x \ult y).
proof.
  rewrite W64.ultE. (* x < y as integers *)
  by smt().         (* contradicts y - x <= 0 *)
qed.

(* Adding n > 0 to a 64-bit offset below its length shrinks the loop variant
   len - offset, when len + n still fits in 64 bits: then offset + n does not
   wrap around either. For loops that step by n (j <- j + 16 in SHA-256). *)
lemma ult_incrn (x y : W64.t) (n : int) :
  0 < n => to_uint y + n <= W64.modulus => x \ult y =>
  to_uint y - to_uint (x + W64.of_int n) < to_uint y - to_uint x.
proof.
  move=> hn hy. rewrite W64.ultE. move=> hlt. (* x < y as integers, call it hlt *)
  have hn' : to_uint (W64.of_int n) = n.      (* n fits in 64 bits ... *)
  - rewrite W64.to_uint_small.
    - move: hy hlt (W64.to_uint_cmp x) => /=.
      by smt().                               (* ... as 0 <= x < y and y + n <= 2^64 *)
    - done.
  rewrite W64.to_uintD_small hn'.             (* x + n does not wrap around ... *)
  - move: hy => /=. by smt().                 (* ... as x + n < y + n <= 2^64 *)
  - by smt().                                 (* and then y - (x + n) < y - x *)
qed.

(* The same for a constant length m, with the variant m - to_uint offset
   (the form auto leaves once to_uint (W64.of_int m) is simplified to m):
   adding n > 0 shrinks it (ult_incrc), and the loop stops once it is <= 0
   (ult_stopc). For the SHA-2 loops over the words of a block. *)
lemma ult_incrc (x : W64.t) (m n : int) :
  0 < n => 0 <= m => m + n <= W64.modulus => x \ult W64.of_int m =>
  m - to_uint (x + W64.of_int n) < m - to_uint x.
proof.
  move=> hn hm hmn hlt.                  (* the bounds, call them hn hm hmn hlt *)
  have hm' : to_uint (W64.of_int m) = m. (* m fits in 64 bits ... *)
  - rewrite W64.to_uint_small.
    - move: hmn => /=. by smt().         (* ... as 0 <= m < m + n <= 2^64 *)
    - done.
  rewrite -hm'.                          (* back to to_uint (W64.of_int m) *)
  apply (ult_incrn _ _ n hn _ hlt).      (* ult_incrn for y = W64.of_int m *)
  by rewrite hm'.                        (* m + n <= 2^64 *)
qed.

lemma ult_stopc (x : W64.t) (m : int) :
  0 <= m < W64.modulus => m - to_uint x <= 0 => ! (x \ult W64.of_int m).
proof.
  move=> hm. rewrite W64.ultE W64.to_uint_small. (* x < m as integers ... *)
  - exact hm.                                    (* ... as m fits in 64 bits *)
  - by smt().                                    (* contradicts m - x <= 0 *)
qed.

(* ------------------------------------------------------------------ *)
(* Word loops `while (y \ule x)` that count x down, with the variant
   to_uint x: one step x - n with 0 < n <= y shrinks the variant (ule_decr),
   and the loop stops once the variant is <= 0, as y > 0 (ule_stop). For the
   remaining message length (in_len - 64) and the length bytes written from
   the end of a block (idx_W - 1) in SHA-2. *)

(* Subtracting n from x with 0 < n <= y <= x shrinks the variant x: x - n
   does not wrap around. *)
lemma ule_decr (x y : W64.t) (n : int) :
  0 < n <= to_uint y => y \ule x => to_uint (x - W64.of_int n) < to_uint x.
proof.
  move=> hn. rewrite W64.uleE. move=> hle. (* y <= x as integers, call it hle *)
  have hn' : to_uint (W64.of_int n) = n.   (* n fits in 64 bits ... *)
  - rewrite W64.to_uint_small.
    - move: hn (W64.to_uint_cmp y) => /=.
      by smt().                            (* ... as 0 < n <= y < 2^64 *)
    - done.
  rewrite W64.to_uintB.                    (* x - n does not wrap around ... *)
  - rewrite W64.uleE hn'. by smt().        (* ... as n <= y <= x *)
  - rewrite hn'. by smt().                 (* and then x - n < x *)
qed.

(* A 64-bit word loop `while (y \ule x)` with variant x stops once the
   variant is <= 0, when y > 0. *)
lemma ule_stop (x y : W64.t) :
  0 < to_uint y => to_uint x <= 0 => ! (y \ule x).
proof.
  rewrite W64.uleE. (* y <= x as integers *)
  by smt().         (* contradicts x <= 0 < y *)
qed.

(* Adding one to a 32-bit index below its bound shrinks the loop variant
   bound - index: the index cannot wrap around, as it is below bound < 2^32. *)
lemma ult_incr32 (x y : W32.t) :
  x \ult y => to_uint y - to_uint (x + W32.one) < to_uint y - to_uint x.
proof.
  rewrite W32.ultE. move=> hlt.                (* x < y as integers, call it hlt *)
  rewrite W32.to_uintD_small /=.               (* x + 1 does not wrap around ... *)
  - move: (W32.to_uint_cmp y) => /=. by smt(). (* ... as x < y < 2^32 *)
  - by smt().                                  (* and then y - (x + 1) < y - x *)
qed.

(* Adding four to a 32-bit index at least four below its bound shrinks the
   loop variant bound - index: the index cannot wrap around, as index + 4 <=
   bound < 2^32. For loops that handle four items at once (fors_node). *)
lemma ult_incr4_32 (x y : W32.t) :
  x \ult y => W32.of_int 4 \ule y - x =>
  to_uint y - to_uint (x + W32.of_int 4) < to_uint y - to_uint x.
proof.
  move=> hlt.                                        (* x < y, call it hlt *)
  have hd : to_uint (y - x) = to_uint y - to_uint x. (* y - x does not wrap around ... *)
  - rewrite W32.to_uintB //. move: hlt.
    rewrite W32.ultE W32.uleE. by smt().             (* ... as x <= y *)
  rewrite W32.uleE hd /= => h4.                      (* 4 <= y - x as integers, call it h4 *)
  rewrite W32.to_uintD_small /=.                     (* x + 4 does not wrap around ... *)
  - move: (W32.to_uint_cmp y) => /=. by smt().       (* ... as x + 4 <= y < 2^32 *)
  - by smt().                                        (* and then y - (x + 4) < y - x *)
qed.

(* Adding eight to a 32-bit index at least eight below its bound shrinks the
   loop variant bound - index: the index cannot wrap around, as index + 8 <=
   bound < 2^32. For loops that handle eight items at once (SHA2 fors_node). *)
lemma ult_incr8_32 (x y : W32.t) :
  x \ult y => W32.of_int 8 \ule y - x =>
  to_uint y - to_uint (x + W32.of_int 8) < to_uint y - to_uint x.
proof.
  move=> hlt.                                        (* x < y, call it hlt *)
  have hd : to_uint (y - x) = to_uint y - to_uint x. (* y - x does not wrap around ... *)
  - rewrite W32.to_uintB //. move: hlt.
    rewrite W32.ultE W32.uleE. by smt().             (* ... as x <= y *)
  rewrite W32.uleE hd /= => h8.                      (* 8 <= y - x as integers, call it h8 *)
  rewrite W32.to_uintD_small /=.                     (* x + 8 does not wrap around ... *)
  - move: (W32.to_uint_cmp y) => /=. by smt().       (* ... as x + 8 <= y < 2^32 *)
  - by smt().                                        (* and then y - (x + 8) < y - x *)
qed.

(* A 32-bit word loop with variant bound - index stops once the variant is
   <= 0. *)
lemma ult_stop32 (x y : W32.t) :
  to_uint y - to_uint x <= 0 => ! (x \ult y).
proof.
  rewrite W32.ultE. (* x < y as integers *)
  by smt().         (* contradicts y - x <= 0 *)
qed.

(* A 32-bit word below the word of a nonnegative bound n is at most n, as
   an integer: for preconditions such as z <= a on a loop index (fors_sign). *)
lemma ult_of_int32 (x : W32.t) (n : int) :
  0 <= n => x \ult W32.of_int n => to_uint x <= n.
proof.
  move=> hn. rewrite W32.ultE W32.of_uintK.      (* x < n mod 2^32 as integers *)
  move=> h. have hm := le_modz n W32.modulus hn. (* n mod 2^32 <= n *)
  move: h hm => /=. by smt().                    (* so x < n *)
qed.

(* The same as ult_incr32 and ult_stop32 for a constant bound m, with the
   variant m - to_uint index (the form auto leaves once to_uint (W32.of_int
   m) is simplified to m). For the chain-step loops of WOTS+ (pos < w - 1). *)
lemma ult_incrc32 (x : W32.t) (m : int) :
  0 <= m < W32.modulus => x \ult W32.of_int m =>
  m - to_uint (x + W32.one) < m - to_uint x.
proof.
  move=> hm hlt.                         (* the bounds, call them hm hlt *)
  have hm' : to_uint (W32.of_int m) = m. (* m fits in 32 bits *)
  - by rewrite W32.to_uint_small.
  rewrite -hm'.                          (* back to to_uint (W32.of_int m) *)
  exact (ult_incr32 _ _ hlt).            (* ult_incr32 for y = W32.of_int m *)
qed.

lemma ult_stopc32 (x : W32.t) (m : int) :
  0 <= m < W32.modulus => m - to_uint x <= 0 => ! (x \ult W32.of_int m).
proof.
  move=> hm. rewrite W32.ultE W32.to_uint_small. (* x < m as integers ... *)
  - exact hm.                                    (* ... as m fits in 32 bits *)
  - by smt().                                    (* contradicts m - x <= 0 *)
qed.

(* Adding n > 0 to x below the constant bound m shrinks the variant
   m - to_uint x, as long as m + n fits in 32 bits: x + n does not wrap
   around. For the bit buffers of base_2b, which grow by 8 bits a byte. *)
lemma ult_incrc32n (x : W32.t) (m n : int) :
  0 < n => 0 <= m => m + n < W32.modulus => x \ult W32.of_int m =>
  m - to_uint (x + W32.of_int n) < m - to_uint x.
proof.
  move=> hn hm hmn.                        (* the bounds, call them hn hm hmn *)
  move: hmn => /= hmn.                     (* 2^32 as a number *)
  rewrite W32.ultE W32.to_uint_small /=.   (* x < m as integers ... *)
  - by smt().                              (* ... as m fits in 32 bits *)
  - move=> hlt.
    have hn' : to_uint (W32.of_int n) = n. (* n fits in 32 bits ... *)
    - rewrite W32.to_uint_small /=.
      - by smt().                          (* ... as 0 < n < m + n < 2^32 *)
      - done.
    rewrite W32.to_uintD_small hn' /=.     (* x + n does not wrap around ... *)
    - by smt().                            (* ... as x + n < m + n < 2^32 *)
    - by smt().                            (* so the variant drops by n *)
qed.

(* 32-bit word loops `while (x \ule y)` that also run for x = y use the
   variant y + 1 - x: one step shrinks it as long as y is below the largest
   word, so x + 1 cannot wrap around (ule_incr32), and the loop stops once
   the variant is <= 0 (ule_stop32). For the layer loop of fors_node. *)

(* Adding one to a 32-bit index at most a bound below 2^32 - 1 shrinks the
   loop variant bound + 1 - index. *)
lemma ule_incr32 (x y : W32.t) :
  x \ule y => to_uint y < W32.modulus - 1 =>
  to_uint y + 1 - to_uint (x + W32.one) < to_uint y + 1 - to_uint x.
proof.
  rewrite W32.uleE. move=> hle hy. (* x <= y < 2^32 - 1 as integers *)
  rewrite W32.to_uintD_small /=.   (* x + 1 does not wrap around ... *)
  - move: hy => /=. by smt().      (* ... as x <= y < 2^32 - 1 *)
  - by smt().                      (* and then y + 1 - (x + 1) < y + 1 - x *)
qed.

(* A 32-bit word loop with variant bound + 1 - index stops once the variant
   is <= 0. *)
lemma ule_stop32 (x y : W32.t) :
  to_uint y + 1 - to_uint x <= 0 => ! (x \ule y).
proof.
  rewrite W32.uleE. (* x <= y as integers *)
  by smt().         (* contradicts y + 1 - x <= 0 *)
qed.

(* ------------------------------------------------------------------ *)
(* Integer loops `while (i < n)` with the variant n - i: one step shrinks
   the variant (lt_incr), and the loop stops once the variant is <= 0
   (lt_stop). For the byte loops of InternalT (__indices_to_regs). *)

(* Adding one to an integer counter shrinks the loop variant n - i. *)
lemma lt_incr (i n : int) : n - (i + 1) < n - i.
proof. by smt(). qed.

(* An integer loop with variant n - i stops once the variant is <= 0. *)
lemma lt_stop (i n : int) : n - i <= 0 => ! (i < n).
proof. by smt(). qed.

(* The same for a loop whose bound evaluates to 0 (a loop that never runs):
   simplification turns the variant 0 - i into -i. *)
lemma lt_stop0 (i : int) : - i <= 0 => ! (i < 0).
proof. by smt(). qed.

(* Integer loops `while (0 < i)` that count i down, with the variant i: one
   step shrinks the variant (lt_decr), and the loop stops once the variant is
   <= 0 (gt0_stop). For the state rotation of SHA-2. *)
lemma lt_decr (i : int) : i - 1 < i.
proof. by smt(). qed.

lemma gt0_stop (i : int) : i <= 0 => ! (0 < i).
proof. by smt(). qed.
