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
move=> hb hn hsz.
by rewrite /base_2b base_2b_state.
qed.

(* The result of a 64-bit right shift: shifted by the count mod 64. *)
lemma shr64_res (v : W64.t) (i : W8.t) :
  (SHR_64 v i).`6 = v `>>>` (W8.to_uint i %% 64).
proof.
rewrite /SHR_64 /W64.shift_mask /flags_w /rflags_OF /=. (* unfold the shift and its flags *)
case: (to_uint i %% 64 = 0) => h /=.                     (* a zero count, or not *)
- rewrite h.                                             (* shifting by 0 ... *)
  apply W64.wordP => j hj.                               (* ... compared bit by bit ... *)
  by rewrite W64.shrwE /= hj.                            (* ... leaves v unchanged *)
- by [].                                                 (* otherwise the result is v >>> count *)
qed.

(* Appending a byte to a 32-bit accumulator: total * 256 + byte, as the
   implementation computes it with a shift and an or. *)
lemma to_uint_acc8 (t : W32.t) (y : W8.t) :
  W32.to_uint ((t `<<` W8.of_int 8) `|` W4u8.zeroextu32 y)
  = (W32.to_uint t * 256 + W8.to_uint y) %% W32.modulus.
proof.
rewrite W32.shl_shlw // W32.orw_disjoint.
- apply W32.wordP => j hj.
  rewrite W32.andwE W32.shlwE /W4u8.zeroextu32 W32.of_intwE /= hj /=.
  case: (j < 8) => hj8.
  + by rewrite W32.get_out 1:/#.
  + have h2j : 256 <= 2 ^ j by rewrite (_ : 256 = 2 ^ 8) // StdOrder.IntOrder.ler_weexpn2l /#.
    have hy2 : 0 <= W8.to_uint y < 2 ^ j by move: (W8.to_uint_cmp y) => /= /#.
    have hm : W8.to_uint y %% W32.modulus = W8.to_uint y by apply modz_small; move: (W8.to_uint_cmp y) => /= /#.
    by rewrite /W32.int_bit hm divz_small 1:/#.
- rewrite W32.to_uintD W32.to_uint_shl // /W4u8.zeroextu32 W32.of_uintK /=.
  rewrite (modz_small (W8.to_uint y)); 1: by move: (W8.to_uint_cmp y) => /= /#.
  by rewrite modzDml.
qed.

(* The digit the base_b loops write: the 32-bit accumulator t shifted
   right by s bits and cut to its b low bits. *)
lemma digit_word (t s : W32.t) (b : int) :
  0 <= W32.to_uint s < 64 => 0 <= b <= 32 =>
  W32.to_uint (truncateu32 ((SHR_64 (zeroextu64 t) (truncateu8 s)).`6 `&` W64.of_int (2 ^ b - 1)))
  = W32.to_uint t %/ 2 ^ (W32.to_uint s) %% 2 ^ b.
proof.
move=> hs hb.
rewrite shr64_res.
rewrite /W4u8.truncateu8 W8.of_uintK (modz_small (W32.to_uint s)) 1:/# (modz_small (W32.to_uint s) 64) 1:/#.
rewrite /W2u32.truncateu32 W32.of_uintK W64.to_uint_and_mod 1:/#.
rewrite W64.to_uint_shr 1:/# /W2u32.zeroextu64 W64.of_uintK.
rewrite (modz_small (W32.to_uint t)); 1: by move: (W32.to_uint_cmp t) => /= /#.
have h2b : 0 < 2 ^ b <= W32.modulus by rewrite /= (_ : 4294967296 = 2 ^ 32) // StdOrder.IntOrder.expr_gt0 // StdOrder.IntOrder.ler_weexpn2l /#.
apply modz_small.
have h1 := modz_ge0 (W32.to_uint t %/ 2 ^ W32.to_uint s) (2 ^ b) _; 1: smt().
have h2 := ltz_pmod (W32.to_uint t %/ 2 ^ W32.to_uint s) (2 ^ b) _; 1: smt().
move: h2b => /=; smt().
qed.

(* Cutting the accumulator to 32 bits keeps every b-bit window that ends
   below bit 32. *)
lemma mod32_window (x s b : int) :
  0 <= s => 0 <= b => s + b <= 32 =>
  x %% 2 ^ 32 %/ 2 ^ s %% 2 ^ b = x %/ 2 ^ s %% 2 ^ b.
proof.
move=> hs hb hsb.
rewrite (_ : W32.modulus = 2 ^ 32) // modz_pow2_div 1:/#.
by rewrite modz_mod_pow2; congr; smt().
qed.

(* Every digit of base_2b(X, b, n) is below 2^b. *)
lemma base_2b_range (x : bytes) (b n j : int) :
  0 < b => 0 <= j < n => cdiv (n * b) 8 <= size x =>
  0 <= nth 0 (base_2b x b n) j < 2 ^ b.
proof.
move=> hb hj hsz.                                    (* a digit index within the n digits *)
rewrite nth_base_2b // /digit /=.                    (* digit j in closed form: a value mod 2^b *)
smt(modz_ge0 ltz_pmod StdOrder.IntOrder.expr_gt0).   (* so it lies in [0, 2^b) *)
qed.
