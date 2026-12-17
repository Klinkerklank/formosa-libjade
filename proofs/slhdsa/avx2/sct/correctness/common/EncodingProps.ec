(* EncodingProps.ec: supporting lemmas of EncodingT.ec: base_2b as its
   closed form, and what the word operations of the base_b loops compute
   on integers. They hold for every family, so they are stated once,
   outside the family theories. *)

require import AllCore List IntDiv StdOrder.
from Jasmin require import JModel_x86.
require import Bytes FIPS205_Encoding FIPS205_Encoding_Props.
import IntOrder.

(* base_2b(X, b, n) is the list of its n closed-form digits. *)
lemma base_2bE (x : bytes) (b n : int) :
  0 < b => 0 <= n => cdiv (n * b) 8 <= size x =>
  base_2b x b n = mkseq (digit x b) n.
proof.
  move=> hb hn hsz.                  (* b is positive; x is long enough *)
  by rewrite /base_2b base_2b_state. (* the loop state of Algorithm 4, in closed form *)
qed.

(* Every digit of base_2b(X, b, n) is below 2^b. *)
lemma base_2b_range (x : bytes) (b n j : int) :
  0 < b => 0 <= j < n => cdiv (n * b) 8 <= size x =>
  0 <= nth 0 (base_2b x b n) j < 2 ^ b.
proof.
  move=> hb hj hsz.                                     (* a digit index within the n digits *)
  rewrite nth_base_2b // /digit /=.                     (* digit j in closed form: a value mod 2^b *)
  by smt(modz_ge0 ltz_pmod StdOrder.IntOrder.expr_gt0). (* so it lies in [0, 2^b) *)
qed.

(* The result of a 64-bit right shift: shifted by the count mod 64. *)
lemma shr64_res (v : W64.t) (i : W8.t) :
  (SHR_64 v i).`6 = v `>>>` (W8.to_uint i %% 64).
proof.
  rewrite /SHR_64 /W64.shift_mask /flags_w /rflags_OF /=. (* unfold the shift and its flags *)
  case: (to_uint i %% 64 = 0) => h /=.                    (* a zero count, or not *)

  (* a zero count: shifting by 0 leaves v unchanged *)
  - rewrite h.
    apply W64.wordP => j hj. (* bit by bit *)
    by rewrite W64.shrwE /= hj.

  (* otherwise the result is v >>> count *)
  - done.
qed.

(* Appending a byte to a 32-bit accumulator: total * 256 + byte, as the
   implementation computes it with a shift and an or. *)
lemma to_uint_acc8 (t : W32.t) (y : W8.t) :
  W32.to_uint ((t `<<` W8.of_int 8) `|` W4u8.zeroextu32 y)
  = (W32.to_uint t * 256 + W8.to_uint y) %% W32.modulus.
proof.
  have hy := W8.to_uint_cmp y.              (* the byte is below 256 *)
  move: hy => /= hy.
  rewrite W32.shl_shlw // W32.orw_disjoint. (* the or is a sum, when the bits are disjoint *)

  (* the bits are disjoint: t << 8 has none below 8, the byte none above *)
  - apply W32.wordP => j hj.
    rewrite W32.andwE W32.shlwE /W4u8.zeroextu32 W32.of_intwE /= hj /=.
    case: (j < 8) => hj8.
    - by rewrite W32.get_out 1:/#.                (* bit j < 8 of t << 8 is zero *)
    - have h2j : 256 <= 2 ^ j.                    (* bit j >= 8 of the byte is zero: *)
      - rewrite (_ : 256 = 2 ^ 8) //.
        by rewrite StdOrder.IntOrder.ler_weexpn2l /#.
      have hm : W8.to_uint y %% W32.modulus = W8.to_uint y.
      - by rewrite modz_small /#.                 (* the byte is below 2^32 *)
      by rewrite /W32.int_bit hm divz_small 1:/#. (* the byte is below 2^j *)

  (* the sum, as integers *)
  - rewrite W32.to_uintD W32.to_uint_shl // /W4u8.zeroextu32 W32.of_uintK /=.
    rewrite (modz_small (W8.to_uint y)) 1:/#. (* the byte is below 2^32 *)
    by rewrite modzDml.                       (* reduce mod 2^32 once *)
qed.

(* The digit the base_b loops write: the 32-bit accumulator t shifted
   right by s bits and cut to its b low bits. *)
lemma digit_word (t s : W32.t) (b : int) :
  0 <= W32.to_uint s < 64 => 0 <= b <= 32 =>
  W32.to_uint (truncateu32 ((SHR_64 (zeroextu64 t) (truncateu8 s)).`6 `&` W64.of_int (2 ^ b - 1)))
  = W32.to_uint t %/ 2 ^ (W32.to_uint s) %% 2 ^ b.
proof.
  move=> hs hb.                                                     (* the shift count and the digit width *)
  have ht := W32.to_uint_cmp t.                                     (* t is below 2^32 *)
  move: ht => /= ht.
  rewrite shr64_res.                                                (* the shift by s mod 64 ... *)
  rewrite /W4u8.truncateu8 W8.of_uintK (modz_small (W32.to_uint s)) 1:/#.
  rewrite (modz_small (W32.to_uint s) 64) 1:/#.                     (* ... which is s *)
  rewrite /W2u32.truncateu32 W32.of_uintK W64.to_uint_and_mod 1:/#. (* the mask: mod 2^b *)
  rewrite W64.to_uint_shr 1:/# /W2u32.zeroextu64 W64.of_uintK.      (* the shift: div 2^s *)
  rewrite (modz_small (W32.to_uint t)) 1:/#.                        (* t fits in 64 bits *)
  have h2b : 0 < 2 ^ b <= 4294967296.                               (* 2^b fits in 32 bits *)
  - rewrite (_ : 4294967296 = 2 ^ 32) //.
    by rewrite StdOrder.IntOrder.expr_gt0 // StdOrder.IntOrder.ler_weexpn2l /#.
  apply modz_small.                                                 (* the digit is below 2^32: *)
  have h1 := modz_ge0 (W32.to_uint t %/ 2 ^ W32.to_uint s) (2 ^ b) _.
  - by smt().                                                       (* it is nonnegative ... *)
  have h2 := ltz_pmod (W32.to_uint t %/ 2 ^ W32.to_uint s) (2 ^ b) _.
  - by smt().                                                       (* ... and below 2^b *)
  by smt().
qed.

(* Cutting the accumulator to 32 bits keeps every b-bit window that ends
   below bit 32. *)
lemma mod32_window (x s b : int) :
  0 <= s => 0 <= b => s + b <= 32 =>
  x %% 2 ^ 32 %/ 2 ^ s %% 2 ^ b = x %/ 2 ^ s %% 2 ^ b.
proof.
  move=> hs hb hsb.           (* the window lies below bit 32 *)
  rewrite modz_pow2_div 1:/#. (* cutting, then shifting, is shifting, then cutting *)
  rewrite modz_mod_pow2.      (* two cuts are the smaller one *)
  congr.
  by smt().                   (* min (32 - s) b = b *)
qed.

(* The checksum of Algorithm 7, lines 1 to 5, after the first i digits of
   d: the sum of w - 1 - d[j], for j < i (w = 16). *)
op csum_spec (d : int list) (i : int) : int =
  foldl (fun (c j : int) => c + 16 - 1 - nth 0 d j) 0 (range 0 i).

(* One more digit adds w - 1 - d[i]. *)
lemma csum_specS (d : int list) (i : int) :
  0 <= i => csum_spec d (i + 1) = csum_spec d i + 15 - nth 0 d i.
proof.
  move=> hi.
  by rewrite /csum_spec rangeSr // -cats1 foldl_cat. (* the last step of the fold *)
qed.
