(*
 * The representation of ADRS in the SLH-DSA implementations (eight 32-bit
 * words) as the byte string of FIPS205_Address, and facts about it.
 *
 * author: Dennis op 't Roodt 2026-11-26 (d.n.e.o.t.roodt@tue.nl)
 *)

require import AllCore List IntDiv.
from Jasmin require import JModel_x86.
require import Array3 Array8 Array32 WArray32.
require import Bytes FIPS180_SHA2 FIPS205_Encoding FIPS205_Address FIPS205_Address_Props.

(* ------------------------------------------------------------------ *)
(* The representation of an address                                   *)

(* The implementation keeps ADRS as eight 32-bit words and byte-swaps
   them only when it hashes the address (__adrs_to_bytes). The
   specification's address is the 32-byte string: word i, big-endian, is
   bytes 4i .. 4i+3. *)
op adrs_bytes (a : W32.t Array8.t) : bytes = flatten (map w32_be (to_list a)).

(* toByte(x, 4) of FIPS 205 is the big-endian encoding of a 32-bit word. *)
lemma toByte_w32 (w : W32.t) : toByte (W32.to_uint w) 4 = w32_be w.
proof.
rewrite toByteE // /be_bytes /w32_be.
rewrite /mkseq -iotaredE /=.
by rewrite !W4u8.bits8_div.
qed.

(* toInt(X, 4) of FIPS 205 reads the four big-endian bytes of a word back
   as its value. *)
lemma toInt_w32 (w : W32.t) : toInt (w32_be w) 4 = W32.to_uint w.
proof.
rewrite -toByte_w32 toInt_toByte // modz_small //.
by move: (W32.to_uint_cmp w) => /= /#.
qed.

(* Bytes 4k .. 4k+3 of an address are word k, big-endian. *)
lemma adrs_bytes_slice (a : W32.t Array8.t) (k : int) :
  0 <= k < 8 => slice (adrs_bytes a) (4 * k) (4 * k + 4) = w32_be a.[k].
proof.
move=> hk.
have : k = 0 \/ k = 1 \/ k = 2 \/ k = 3 \/ k = 4 \/ k = 5 \/ k = 6 \/ k = 7 by smt().
rewrite /adrs_bytes /to_list /mkseq -iotaredE /=.
by move=> [|[|[|[|[|[|[|]]]]]]] ->; rewrite /w32_be /=.
qed.

(* A big-endian encoding in m + n bytes is the encoding of the high part
   in m bytes followed by the encoding of x in n bytes. *)
lemma be_bytes_cat (m n x : int) :
  0 <= m => 0 <= n =>
  be_bytes (m + n) x = be_bytes m (x %/ 256 ^ n) ++ be_bytes n x.
proof.
move=> hm hn.
apply (eq_from_nth W8.zero).
+ by rewrite size_cat !size_be_bytes /#.
move=> i; rewrite size_be_bytes => hi.
rewrite nth_cat size_be_bytes /be_bytes.
case: (i < max 0 m) => him.
+ rewrite !nth_mkseq 1,2:/# /=.
  have -> : m + n - 1 - i = n + (m - 1 - i) by ring.
  by rewrite exprD_nneg 1,2:/# divz_mul // StdOrder.IntOrder.expr_ge0.
rewrite !nth_mkseq 1,2:/# /=.
by have -> : n - 1 - (i - max 0 m) = m + n - 1 - i by smt().
qed.

(* The tree address: three 32-bit words, most significant first. *)
op tree_int (tr : W32.t Array3.t) : int =
  (W32.to_uint tr.[0] * 2 ^ 32 + W32.to_uint tr.[1]) * 2 ^ 32 + W32.to_uint tr.[2].

lemma toByte_tree (tr : W32.t Array3.t) :
  toByte (tree_int tr) 12 = w32_be tr.[0] ++ w32_be tr.[1] ++ w32_be tr.[2].
proof.
rewrite toByteE // (be_bytes_cat 8 4) // (be_bytes_cat 4 4) // -!toByteE //=.
move: (W32.to_uint_cmp tr.[0]) => /= [b00 b01].
move: (W32.to_uint_cmp tr.[1]) => /= [b10 b11].
move: (W32.to_uint_cmp tr.[2]) => /= [b20 b21].
have e2 : tree_int tr %% 4294967296 = W32.to_uint tr.[2].
+ by rewrite /tree_int /= modzMDl modz_small /#.
have e1 : tree_int tr %/ 4294967296 %% 4294967296 = W32.to_uint tr.[1].
+ rewrite /tree_int /= divzMDl // (divz_small (W32.to_uint tr.[2])) 1:/# /=.
  by rewrite modzMDl modz_small /#.
have e0 : tree_int tr %/ 4294967296 %/ 4294967296 %% 4294967296 = W32.to_uint tr.[0].
+ rewrite /tree_int /= divzMDl // (divz_small (W32.to_uint tr.[2])) 1:/# /=.
  by rewrite divzMDl // (divz_small (W32.to_uint tr.[1])) 1:/# /= modz_small /#.
rewrite -(toByte_mod (tree_int tr %/ 4294967296 %/ 4294967296) 4) // e0 toByte_w32.
rewrite -(toByte_mod (tree_int tr %/ 4294967296) 4) // e1 toByte_w32.
by rewrite -(toByte_mod (tree_int tr) 4) // e2 toByte_w32.
qed.

(* A 64-bit write of zero at byte offset o, read back as 32-bit words,
   clears the two words o/4 and o/4 + 1. *)
lemma clear64 (a : W32.t Array8.t) (o : int) :
  o = 0 \/ o = 8 \/ o = 16 \/ o = 24 =>
  Array8.init (fun i => WArray32.get32
    (WArray32.set64_direct (WArray32.init32 (fun j => a.[j])) o W64.zero) i)
  = a.[o %/ 4 <- W32.zero].[o %/ 4 + 1 <- W32.zero].
proof.
move=> ho.
apply Array8.tP => k hk.
rewrite initiE //= !get_setE //; 1,2: smt().
apply W4u8.wordP => j hj.
rewrite WArray32.get32E W4u8.pack4bE // W4u8.Pack.initiE //=.
rewrite /WArray32.set64_direct WArray32.initiE 1:/# /=.
rewrite /WArray32.init32 WArray32.initiE 1:/# /=.
have [-> ->] : (4 * k + j) %/ 4 = k /\ (4 * k + j) %% 4 = j by smt().
by case: ho => [|[|[|]]] ->; smt(W8u8.get_zero W4u8.get_zero).
qed.

(* A 64-bit copy at byte offset o from a into b, read back as 32-bit
   words, copies the two words o/4 and o/4 + 1. *)
lemma copy64 (b a : W32.t Array8.t) (o : int) :
  o = 0 \/ o = 8 \/ o = 16 \/ o = 24 =>
  Array8.init (fun i => WArray32.get32
    (WArray32.set64_direct (WArray32.init32 (fun j => b.[j])) o
       (WArray32.get64_direct (WArray32.init32 (fun j => a.[j])) o)) i)
  = b.[o %/ 4 <- a.[o %/ 4]].[o %/ 4 + 1 <- a.[o %/ 4 + 1]].
proof.
move=> ho.
apply Array8.tP => k hk.
rewrite initiE //= !get_setE //; 1,2: smt().
apply W4u8.wordP => j hj.
rewrite WArray32.get32E W4u8.pack4bE // W4u8.Pack.initiE //=.
rewrite /WArray32.set64_direct WArray32.initiE 1:/# /=.
have [h1 h2] : (4 * k + j) %/ 4 = k /\ (4 * k + j) %% 4 = j by smt().
case: (o <= 4 * k + j < o + 8) => hin /=.
+ rewrite WArray32.get64E W8u8.pack8bE 1:/# W8u8.Pack.initiE 1:/# /=.
  rewrite /WArray32.init32 WArray32.initiE 1:/# /=.
  have -> : o + (4 * k + j - o) = 4 * k + j by ring.
  by rewrite h1 h2; case: ho => [|[|[|]]] ho; smt().
rewrite /WArray32.init32 WArray32.initiE 1:/# /= h1 h2.
by case: ho => [|[|[|]]] ho; smt().
qed.

(* BSWAP_32 reverses the bytes of a word. *)
lemma bswap32_bits8 (w : W32.t) (j : int) :
  0 <= j < 4 => BSWAP_32 w \bits8 j = w \bits8 (3 - j).
proof.
move=> hj.
have : j = 0 \/ j = 1 \/ j = 2 \/ j = 3 by smt().
by move=> [|[|[|]]] ->;
  rewrite /BSWAP_32 /(\o) /= /W4u8.Pack.to_list /mkseq -iotaredE /= !W4u8.get_unpack8.
qed.

(* A 32-bit store at byte offset o, read back as bytes, writes the four
   bytes of the word, least significant first, at o .. o+3. *)
lemma store32 (b : W8.t Array32.t) (o : int) (w : W32.t) :
  0 <= o <= 28 =>
  Array32.init (WArray32.get8
    (WArray32.set32_direct (WArray32.init8 (Array32."_.[_]" b)) o w))
  = b.[o <- w \bits8 0].[o + 1 <- w \bits8 1].[o + 2 <- w \bits8 2].[o + 3 <- w \bits8 3].
proof.
move=> ho.
apply Array32.tP => k hk.
rewrite initiE //= WArray32.get8_set32_directE 1,2:/#.
rewrite /WArray32.init8 /WArray32.get8 WArray32.initiE //= !get_setE 1..4:/#.
smt().
qed.
