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

(* toByte(x, 4) of FIPS 205, applied to the value of a 32-bit word, gives
   the four bytes of that word, big-endian. *)
lemma toByte_w32 (w : W32.t) : toByte (W32.to_uint w) 4 = w32_be w.
proof.
rewrite toByteE //.          (* toByte is be_bytes, the big-endian encoding *)
rewrite /be_bytes /w32_be.   (* unfold both encodings *)
rewrite /mkseq -iotaredE /=. (* both sides become explicit 4-byte lists *)
by rewrite !W4u8.bits8_div.  (* byte i of w is to_uint w / 2^(8i), as on the left *)
qed.

(* toInt(X, 4) of FIPS 205 reads the four big-endian bytes of a word back
   as the word's value. *)
lemma toInt_w32 (w : W32.t) : toInt (w32_be w) 4 = W32.to_uint w.
proof.
rewrite -toByte_w32.                   (* write the bytes as toByte (to_uint w) 4 *)
rewrite toInt_toByte //.               (* toInt undoes toByte, modulo 256^4 *)
rewrite modz_small //.                 (* the value is already below 256^4 ... *)
by move: (W32.to_uint_cmp w) => /= /#. (* ... because a word is below 2^32 *)
qed.

(* Bytes 4k .. 4k+3 of an address are word k, big-endian. *)
lemma adrs_bytes_slice (a : W32.t Array8.t) (k : int) :
  0 <= k < 8 => slice (adrs_bytes a) (4 * k) (4 * k + 4) = w32_be a.[k].
proof.
move=> hk.                                                                            (* assume 0 <= k < 8 *)
have : k = 0 \/ k = 1 \/ k = 2 \/ k = 3 \/ k = 4 \/ k = 5 \/ k = 6 \/ k = 7 by smt(). (* so k is one of 0 .. 7 *)
rewrite /adrs_bytes /to_list /mkseq -iotaredE /=.                                     (* the address as eight explicit words *)
move=> [|[|[|[|[|[|[|]]]]]]] ->.                                                      (* one goal per value of k *)
- by rewrite /w32_be /=.                                                              (* k = 0: compute the slice *)
- by rewrite /w32_be /=.                                                              (* k = 1 *)
- by rewrite /w32_be /=.                                                              (* k = 2 *)
- by rewrite /w32_be /=.                                                              (* k = 3 *)
- by rewrite /w32_be /=.                                                              (* k = 4 *)
- by rewrite /w32_be /=.                                                              (* k = 5 *)
- by rewrite /w32_be /=.                                                              (* k = 6 *)
- by rewrite /w32_be /=.                                                              (* k = 7 *)
qed.

(* A big-endian encoding in m + n bytes is the encoding of the high part
   in m bytes followed by the encoding of x in n bytes. *)
lemma be_bytes_cat (m n x : int) :
  0 <= m => 0 <= n =>
  be_bytes (m + n) x = be_bytes m (x %/ 256 ^ n) ++ be_bytes n x.
proof.
move=> hm hn.                                                (* assume m and n are nonnegative *)
apply (eq_from_nth W8.zero).                                 (* lists are equal if sizes and all bytes are *)
+ by rewrite size_cat !size_be_bytes /#.                     (* the sizes: m + n on both sides *)
move=> i.                                                    (* take a byte position i ... *)
rewrite size_be_bytes => hi.                                 (* ... with 0 <= i < m + n *)
rewrite nth_cat size_be_bytes.                               (* on the right: in the first part or the second? *)
rewrite /be_bytes.                                           (* unfold the encodings to mkseq *)
case: (i < max 0 m) => him.                                  (* split on the part byte i falls in *)
+ rewrite !nth_mkseq 1,2:/# /=.                              (* byte i of the high part *)
  have -> : m + n - 1 - i = n + (m - 1 - i) by ring.         (* split the exponent *)
  rewrite exprD_nneg 1,2:/#.                                 (* 256^(n + e) = 256^n * 256^e *)
  by rewrite divz_mul // StdOrder.IntOrder.expr_ge0.         (* x / (a * b) = x / a / b *)
rewrite !nth_mkseq 1,2:/# /=.                                (* byte i of the low part *)
by have -> : n - 1 - (i - max 0 m) = m + n - 1 - i by smt(). (* same exponent *)
qed.

(* The tree address: three 32-bit words, most significant first. *)
op tree_int (tr : W32.t Array3.t) : int =
  (W32.to_uint tr.[0] * 2 ^ 32 + W32.to_uint tr.[1]) * 2 ^ 32 + W32.to_uint tr.[2].

(* toByte(t, 12) of FIPS 205, applied to the value of a tree address, gives
   its three words, each big-endian. *)
lemma toByte_tree (tr : W32.t Array3.t) :
  toByte (tree_int tr) 12 = w32_be tr.[0] ++ w32_be tr.[1] ++ w32_be tr.[2].
proof.
rewrite toByteE //.                                                                   (* toByte is be_bytes *)
rewrite (be_bytes_cat 8 4) //.                                                        (* 12 bytes = high 8 bytes ++ low 4 bytes *)
rewrite (be_bytes_cat 4 4) //.                                                        (* 8 bytes = high 4 bytes ++ low 4 bytes *)
rewrite -!toByteE //=.                                                                (* back to toByte, three times 4 bytes *)
move: (W32.to_uint_cmp tr.[0]) => /= [b00 b01].                                       (* each word is below 2^32 *)
move: (W32.to_uint_cmp tr.[1]) => /= [b10 b11].
move: (W32.to_uint_cmp tr.[2]) => /= [b20 b21].
have e2 : tree_int tr %% 4294967296 = W32.to_uint tr.[2].                             (* the low 32 bits are word 2 *)
+ rewrite /tree_int /=.                                                               (* unfold the tree address *)
  rewrite modzMDl.                                                                    (* (q * 2^32 + r) mod 2^32 = r mod 2^32 *)
  by rewrite modz_small /#.                                                           (* r is already below 2^32 *)
have e1 : tree_int tr %/ 4294967296 %% 4294967296 = W32.to_uint tr.[1].               (* the middle 32 bits are word 1 *)
+ rewrite /tree_int /=.                                                               (* unfold the tree address *)
  rewrite divzMDl //.                                                                 (* (q * 2^32 + r) / 2^32 = q + r / 2^32 *)
  rewrite (divz_small (W32.to_uint tr.[2])) 1:/# /=.                                  (* r / 2^32 = 0 *)
  rewrite modzMDl.                                                                    (* drop the top word modulo 2^32 *)
  by rewrite modz_small /#.                                                           (* word 1 is below 2^32 *)
have e0 : tree_int tr %/ 4294967296 %/ 4294967296 %% 4294967296 = W32.to_uint tr.[0]. (* the high 32 bits are word 0 *)
+ rewrite /tree_int /=.                                                               (* unfold the tree address *)
  rewrite divzMDl //.                                                                 (* first division by 2^32 *)
  rewrite (divz_small (W32.to_uint tr.[2])) 1:/# /=.                                  (* drops word 2 *)
  rewrite divzMDl //.                                                                 (* second division by 2^32 *)
  rewrite (divz_small (W32.to_uint tr.[1])) 1:/# /=.                                  (* drops word 1 *)
  by rewrite modz_small /#.                                                           (* word 0 is below 2^32 *)
rewrite -(toByte_mod (tree_int tr %/ 4294967296 %/ 4294967296) 4) //.                 (* toByte only sees the value mod 2^32 ... *)
rewrite e0 toByte_w32.                                                                (* ... which is word 0: its bytes *)
rewrite -(toByte_mod (tree_int tr %/ 4294967296) 4) //.                               (* likewise for word 1 *)
rewrite e1 toByte_w32.
rewrite -(toByte_mod (tree_int tr) 4) //.                                             (* and for word 2 *)
by rewrite e2 toByte_w32.
qed.

(* ------------------------------------------------------------------ *)
(* Mixed-size accesses to an address                                   *)

(* A 64-bit write of zero at byte offset o, read back as 32-bit words,
   clears the two words o/4 and o/4 + 1. *)
lemma clear64 (a : W32.t Array8.t) (o : int) :
  o = 0 \/ o = 8 \/ o = 16 \/ o = 24 =>
  Array8.init (fun i => WArray32.get32
    (WArray32.set64_direct (WArray32.init32 (fun j => a.[j])) o W64.zero) i)
  = a.[o %/ 4 <- W32.zero].[o %/ 4 + 1 <- W32.zero].
proof.
move=> ho.                                                            (* o is one of the four offsets *)
apply Array8.tP => k hk.                                              (* compare the arrays word by word: word k *)
rewrite initiE //=.                                                   (* word k of the left array *)
rewrite !get_setE //; 1,2: smt().                                     (* word k of the right array, as ifs; smt: the indices o/4, o/4 + 1 are in range *)
apply W4u8.wordP => j hj.                                             (* compare the words byte by byte: byte j *)
rewrite WArray32.get32E.                                              (* a 32-bit read is four byte reads *)
rewrite W4u8.pack4bE //.                                              (* take byte j of those four *)
rewrite W4u8.Pack.initiE //=.                                         (* it is byte 4k + j of the byte view *)
rewrite /WArray32.set64_direct WArray32.initiE 1:/# /=.               (* that byte after the write *)
rewrite /WArray32.init32 WArray32.initiE 1:/# /=.                     (* and before the write *)
have [-> ->] : (4 * k + j) %/ 4 = k /\ (4 * k + j) %% 4 = j by smt(). (* byte 4k + j is byte j of word k *)
case: ho => [|[|[|]]] ->.                                             (* one goal per offset *)
- by smt(W8u8.get_zero W4u8.get_zero).                                (* o = 0: zero bytes where written *)
- by smt(W8u8.get_zero W4u8.get_zero).                                (* o = 8 *)
- by smt(W8u8.get_zero W4u8.get_zero).                                (* o = 16 *)
- by smt(W8u8.get_zero W4u8.get_zero).                                (* o = 24 *)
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
move=> ho.                                                            (* o is one of the four offsets *)
apply Array8.tP => k hk.                                              (* compare the arrays word by word: word k *)
rewrite initiE //=.                                                   (* word k of the left array *)
rewrite !get_setE //; 1,2: smt().                                     (* word k of the right array, as ifs; smt: the indices o/4, o/4 + 1 are in range *)
apply W4u8.wordP => j hj.                                             (* compare the words byte by byte: byte j *)
rewrite WArray32.get32E.                                              (* a 32-bit read is four byte reads *)
rewrite W4u8.pack4bE //.                                              (* take byte j of those four *)
rewrite W4u8.Pack.initiE //=.                                         (* it is byte 4k + j of the byte view *)
rewrite /WArray32.set64_direct WArray32.initiE 1:/# /=.               (* that byte after the copy *)
have [h1 h2] : (4 * k + j) %/ 4 = k /\ (4 * k + j) %% 4 = j by smt(). (* byte 4k + j is byte j of word k *)
case: (o <= 4 * k + j < o + 8) => hin /=.                             (* is the byte among the copied ones? *)
+ rewrite WArray32.get64E.                                            (* yes: a 64-bit read is eight byte reads *)
  rewrite W8u8.pack8bE 1:/#.                                          (* take the right one of those eight *)
  rewrite W8u8.Pack.initiE 1:/# /=.                                   (* it is a byte of a's byte view *)
  rewrite /WArray32.init32 WArray32.initiE 1:/# /=.                   (* that byte of a *)
  have -> : o + (4 * k + j - o) = 4 * k + j by ring.                  (* at the same position 4k + j *)
  rewrite h1 h2.                                                      (* byte j of a's word k *)
  by case: ho => [|[|[|]]] ho; smt().                                 (* k is o/4 or o/4 + 1, for each offset *)
rewrite /WArray32.init32 WArray32.initiE 1:/# /=.                     (* no: the byte of b is unchanged *)
rewrite h1 h2.                                                        (* byte j of b's word k *)
by case: ho => [|[|[|]]] ho; smt().                                   (* k is neither o/4 nor o/4 + 1 *)
qed.

(* BSWAP_32 reverses the four bytes of a word. *)
lemma bswap32_bits8 (w : W32.t) (j : int) :
  0 <= j < 4 => BSWAP_32 w \bits8 j = w \bits8 (3 - j).
proof.
move=> hj.                                                                                (* assume 0 <= j < 4 *)
have : j = 0 \/ j = 1 \/ j = 2 \/ j = 3 by smt().                                         (* so j is one of 0 .. 3 *)
move=> [|[|[|]]] ->.                                                                      (* one goal per value of j *)
- by rewrite /BSWAP_32 /(\o) /= /W4u8.Pack.to_list /mkseq -iotaredE /= !W4u8.get_unpack8. (* j = 0: unfold BSWAP_32 and compute *)
- by rewrite /BSWAP_32 /(\o) /= /W4u8.Pack.to_list /mkseq -iotaredE /= !W4u8.get_unpack8. (* j = 1 *)
- by rewrite /BSWAP_32 /(\o) /= /W4u8.Pack.to_list /mkseq -iotaredE /= !W4u8.get_unpack8. (* j = 2 *)
- by rewrite /BSWAP_32 /(\o) /= /W4u8.Pack.to_list /mkseq -iotaredE /= !W4u8.get_unpack8. (* j = 3 *)
qed.

(* A 32-bit store at byte offset o, read back as bytes, writes the four
   bytes of the word, least significant first, at o .. o+3. *)
lemma store32 (b : W8.t Array32.t) (o : int) (w : W32.t) :
  0 <= o <= 28 =>
  Array32.init (WArray32.get8
    (WArray32.set32_direct (WArray32.init8 (Array32."_.[_]" b)) o w))
  = b.[o <- w \bits8 0].[o + 1 <- w \bits8 1].[o + 2 <- w \bits8 2].[o + 3 <- w \bits8 3].
proof.
move=> ho.                                                  (* assume the store fits: 0 <= o <= 28 *)
apply Array32.tP => k hk.                                   (* compare the arrays byte by byte: byte k *)
rewrite initiE //=.                                         (* byte k of the left array *)
rewrite WArray32.get8_set32_directE 1,2:/#.                 (* a byte of the stored word, or unchanged *)
rewrite /WArray32.init8 /WArray32.get8 WArray32.initiE //=. (* the unchanged byte of b *)
rewrite !get_setE 1..4:/#.                                  (* byte k of the right array, as ifs *)
smt().                                                      (* both sides pick the same byte *)
qed.

(* Byte i of an address is byte 3 - i mod 4 of its word i / 4: the words
   are big-endian. *)
lemma nth_adrs_bytes (a : W32.t Array8.t) (i : int) :
  0 <= i < 32 => nth W8.zero (adrs_bytes a) i = a.[i %/ 4] \bits8 (3 - i %% 4).
proof.
move=> hi.                                                           (* a byte position in the address *)
rewrite /adrs_bytes (BitEncoding.BitChunking.nth_flatten W8.zero 4). (* in word i / 4, at byte i mod 4 *)
+ apply/List.allP => x /mapP [y [_ ->]].                             (* every word ... *)
  by rewrite /= /w32_be size_rev W4u8.size_to_list.                  (* ... has four bytes *)
rewrite (nth_map witness []) 1:size_to_list 1:/#.                    (* word i / 4 of the address ... *)
rewrite get_to_list.                                                 (* ... is a.[i / 4] *)
rewrite /w32_be nth_rev W4u8.size_to_list 1:/#.                      (* big-endian: byte 3 - i mod 4 of the word *)
by rewrite W4u8.nth_to_list /#.                                      (* as a byte of the word *)
qed.

(* An address has 32 bytes. *)
lemma size_adrs_bytes (a : W32.t Array8.t) : size (adrs_bytes a) = 32.
proof.
rewrite /adrs_bytes (size_flatten_ctt 4).                                   (* eight words of four bytes ... *)
+ by move=> x /mapP [y [_ ->]]; rewrite /w32_be size_rev W4u8.size_to_list. (* each word has four bytes *)
by rewrite size_map size_to_list.                                           (* ... and eight words *)
qed.
