(* AdrsProps.ec: supporting lemmas of AdrsT.ec, about the 32-bit words of
   ADRS in the implementation. They hold for every family, so they are
   stated once, outside the family theories. *)

require import AllCore List IntDiv.
from Jasmin require import JModel_x86.
require import Array3 Array8 Array22 Array32 WArray22 WArray32.
require import Bytes FIPS180_SHA2 FIPS205_Encoding FIPS205_Address FIPS205_Address_Props SlhdsaRepr.

(* A 64-bit write of zero at byte offset o, read back as 32-bit words,
   clears the two words o/4 and o/4 + 1 (__adrs_init and
   __adrs_set_type_and_clear clear ADRS 64 bits at a time). *)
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

(* A 64-bit copy of word o of a into b, read back as 32-bit words, sets
   the two words 2o and 2o + 1 of b to those of a (__adrs_clone copies
   ADRS 64 bits at a time). *)
lemma copy64 (a b : W32.t Array8.t) (o : int) :
  0 <= o < 4 =>
  Array8.init (fun i => WArray32.get32
    (WArray32.set64_direct (WArray32.init32 (fun j => b.[j])) (8 * o)
       (WArray32.get64_direct (WArray32.init32 (fun j => a.[j])) (8 * o))) i)
  = b.[2 * o <- a.[2 * o]].[2 * o + 1 <- a.[2 * o + 1]].
proof.
move=> ho.                                                                                                  (* o is one of the four 64-bit words *)
apply Array8.tP => k hk.                                                                                    (* compare the arrays word by word: word k *)
rewrite initiE //=.                                                                                         (* word k of the left array *)
rewrite !get_setE //; 1,2: smt().                                                                           (* word k of the right array, as ifs; smt: 2o, 2o + 1 are in range *)
apply W4u8.wordP => j hj.                                                                                   (* compare the words byte by byte: byte j *)
rewrite WArray32.get32E.                                                                                    (* a 32-bit read is four byte reads *)
rewrite W4u8.pack4bE //.                                                                                    (* take byte j of those four *)
rewrite W4u8.Pack.initiE //=.                                                                               (* it is byte 4k + j of the byte view *)
rewrite /WArray32.set64_direct WArray32.initiE 1:/# /=.                                                     (* that byte after the write *)
rewrite /WArray32.init32 WArray32.initiE 1:/# /=.                                                           (* and before the write *)
have [-> ->] : (4 * k + j) %/ 4 = k /\ (4 * k + j) %% 4 = j by smt().                                       (* byte 4k + j is byte j of word k *)
case: (8 * o <= 4 * k + j < 8 * o + 8) => hin /=.                                                           (* inside the written word or not *)
- rewrite WArray32.get64E W8u8.pack8bE 1:/# W8u8.Pack.initiE 1:/# /=.                                       (* inside: byte 4k + j - 8o of the read word *)
  rewrite WArray32.initiE 1:/# /=.                                                                          (* which is byte 4k + j of a *)
  have [-> ->] : (8 * o + (4 * k + j - 8 * o)) %/ 4 = k /\ (8 * o + (4 * k + j - 8 * o)) %% 4 = j by smt(). (* byte j of word k *)
  smt().                                                                                                    (* and k is 2o or 2o + 1 *)
smt().                                                                                                      (* outside: k is neither, b is unchanged *)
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

(* tree_of as a formula: word 0 is the most significant. *)
lemma tree_ofE (t : W32.t Array3.t) :
  tree_of t = (W32.to_uint t.[0] * 4294967296 + W32.to_uint t.[1]) * 4294967296 + W32.to_uint t.[2].
proof.
by rewrite /tree_of /to_list /mkseq -iotaredE /=. (* the foldl over three words, written out *)
qed.

(* toByte(t, 12) of FIPS 205, applied to the value of a tree address, is
   the 4-byte encodings of its three words, one after the other: what
   ADRS words 1 to 3 hold. *)
lemma toByte_tree_of (t : W32.t Array3.t) :
  toByte (tree_of t) 12
  = toByte (W32.to_uint t.[0]) 4 ++ toByte (W32.to_uint t.[1]) 4 ++ toByte (W32.to_uint t.[2]) 4.
proof.
rewrite toByteE //.                                                                (* toByte is be_bytes *)
rewrite (be_bytes_cat 8 4) //.                                                     (* 12 bytes = high 8 bytes ++ low 4 bytes *)
rewrite (be_bytes_cat 4 4) //.                                                     (* 8 bytes = high 4 bytes ++ low 4 bytes *)
rewrite -!toByteE //=.                                                             (* back to toByte, three times 4 bytes *)
move: (W32.to_uint_cmp t.[0]) => /= [b00 b01].                                     (* word 0 is below 2^32 *)
move: (W32.to_uint_cmp t.[1]) => /= [b10 b11].                                     (* word 1 is below 2^32 *)
move: (W32.to_uint_cmp t.[2]) => /= [b20 b21].                                     (* word 2 is below 2^32 *)
have e2 : tree_of t %% 4294967296 = W32.to_uint t.[2].                             (* the low 32 bits are word 2 *)
+ rewrite tree_ofE.                                                                (* the tree address as a formula *)
  rewrite modzMDl.                                                                 (* (q * 2^32 + r) mod 2^32 = r mod 2^32 *)
  by rewrite modz_small /#.                                                        (* r is already below 2^32 *)
have e1 : tree_of t %/ 4294967296 %% 4294967296 = W32.to_uint t.[1].               (* the middle 32 bits are word 1 *)
+ rewrite tree_ofE.                                                                (* the tree address as a formula *)
  rewrite divzMDl //.                                                              (* (q * 2^32 + r) / 2^32 = q + r / 2^32 *)
  rewrite (divz_small (W32.to_uint t.[2])) 1:/# /=.                                (* r / 2^32 = 0 *)
  rewrite modzMDl.                                                                 (* drop the top word modulo 2^32 *)
  by rewrite modz_small /#.                                                        (* word 1 is below 2^32 *)
have e0 : tree_of t %/ 4294967296 %/ 4294967296 %% 4294967296 = W32.to_uint t.[0]. (* the high 32 bits are word 0 *)
+ rewrite tree_ofE.                                                                (* the tree address as a formula *)
  rewrite divzMDl //.                                                              (* first division by 2^32 *)
  rewrite (divz_small (W32.to_uint t.[2])) 1:/# /=.                                (* drops word 2 *)
  rewrite divzMDl //.                                                              (* second division by 2^32 *)
  rewrite (divz_small (W32.to_uint t.[1])) 1:/# /=.                                (* drops word 1 *)
  by rewrite modz_small /#.                                                        (* word 0 is below 2^32 *)
rewrite -(toByte_mod (tree_of t %/ 4294967296 %/ 4294967296) 4) //=.               (* toByte only sees the value mod 2^32 ... *)
rewrite e0.                                                                        (* ... which is word 0 *)
rewrite -(toByte_mod (tree_of t %/ 4294967296) 4) //=.                             (* likewise for word 1 *)
rewrite e1.                                                                        (* which is word 1 *)
rewrite -(toByte_mod (tree_of t) 4) //=.                                           (* and for word 2 *)
by rewrite e2.                                                                     (* which is word 2 *)
qed.

(* toByte(x, 4) of FIPS 205, applied to the value of a 32-bit word, gives
   the four bytes of that word, big-endian. *)
lemma toByte_w32 (w : W32.t) : toByte (W32.to_uint w) 4 = w32_be w.
proof.
rewrite toByteE //.          (* toByte is be_bytes, the big-endian encoding *)
rewrite /be_bytes /w32_be.   (* unfold both encodings *)
rewrite /mkseq -iotaredE /=. (* both sides become explicit 4-byte lists *)
by rewrite !W4u8.bits8_div.  (* byte i of w is to_uint w / 2^(8i), as on the left *)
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

(* A 32-bit store at byte offset o of a 22-byte array (ADRS^c), read back
   as bytes, writes the four bytes of the word, least significant first,
   at o .. o+3. *)
lemma store32_22 (b : W8.t Array22.t) (o : int) (w : W32.t) :
  0 <= o <= 18 =>
  Array22.init (WArray22.get8
    (WArray22.set32_direct (WArray22.init8 (fun i => b.[i])) o w))
  = b.[o <- w \bits8 0].[o + 1 <- w \bits8 1].[o + 2 <- w \bits8 2].[o + 3 <- w \bits8 3].
proof.
move=> ho.                                                  (* assume the store fits: 0 <= o <= 18 *)
apply Array22.tP => k hk.                                   (* compare the arrays byte by byte: byte k *)
rewrite initiE //=.                                         (* byte k of the left array *)
rewrite WArray22.get8_set32_directE 1,2:/#.                 (* a byte of the stored word, or unchanged *)
rewrite /WArray22.init8 /WArray22.get8 WArray22.initiE //=. (* the unchanged byte of b *)
rewrite !get_setE 1..4:/#.                                  (* byte k of the right array, as ifs *)
smt().                                                      (* both sides pick the same byte *)
qed.

(* Truncating a word to 8 bits keeps its least significant byte. *)
lemma truncateu8_bits8 (w : W32.t) : truncateu8 w = w \bits8 0.
proof.
by rewrite /truncateu8 W4u8.bits8_div //=. (* both are to_uint w, cut to 8 bits *)
qed.

(* Byte j of the ADRS bytes is byte 3 - j mod 4 of word j / 4: each word
   is stored big-endian. *)
lemma nth_adrs_of (a : W32.t Array8.t) (j : int) :
  0 <= j < 32 => nth W8.zero (adrs_of a) j = a.[j %/ 4] \bits8 (3 - j %% 4).
proof.
move=> hj.                                                                              (* j is one of the 32 bytes *)
rewrite /adrs_of (BitEncoding.BitChunking.nth_flatten W8.zero 4).                       (* byte j mod 4 of the j / 4-th encoding *)
- apply/List.allP => l /mapP [w [_ ->]].                                                (* each encoding ... *)
  beta.                                                                                 (* ... of a word w ... *)
  by rewrite size_toByte4.                                                              (* ... has 4 bytes *)
rewrite (nth_map W32.zero) 1:Array8.size_to_list 1:/#.                                  (* the encoding of word j / 4 *)
beta.                                                                                   (* applied *)
have -> : nth W32.zero (to_list a) (j %/ 4) = a.[j %/ 4].                               (* word j / 4 of the list is a.[j / 4] *)
- rewrite -Array8.get_to_list.       (* the list of a at j / 4 ... *)
  apply nth_change_dfl.              (* ... whatever the default ... *)
  by rewrite Array8.size_to_list /#. (* ... as j / 4 is in range *)
rewrite toByte_w32 /w32_be nth_rev.                                                     (* the bytes of the word, reversed *)
- by rewrite W4u8.size_to_list /#.                                                      (* j mod 4 is in range *)
rewrite W4u8.size_to_list.                                                              (* the word has 4 bytes *)
by rewrite W4u8.nth_to_list /#.                                                         (* byte 3 - j mod 4 *)
qed.

(* The ADRS bytes are 32 bytes. *)
lemma size_adrs_of (a : W32.t Array8.t) : size (adrs_of a) = 32.
proof.
by rewrite /adrs_of /to_list /mkseq -iotaredE /flatten /= !size_cat !size_toByte4. (* eight times 4 bytes *)
qed.

(* Byte t of the 256-bit load of the eight ADRS words is byte t mod 4 of
   word t / 4 (little-endian words). *)
lemma get256_adrs_bits8 (a : W32.t Array8.t) (t : int) :
  0 <= t < 32 =>
  WArray32.get256_direct (WArray32.init32 (fun i => a.[i])) 0 \bits8 t = a.[t %/ 4] \bits8 (t %% 4).
proof.
move=> ht.                                                            (* t is a byte of the load *)
rewrite /get256_direct W32u8.pack32bE 1:// W32u8.Pack.initiE 1:// /=. (* byte t of the byte view *)
by rewrite /init32 WArray32.initiE 1:/#.                              (* is byte t mod 4 of word t / 4 *)
qed.

(* The address of lane j of the x4/x8 hashes: ADRS with word 6 (chain
   address) and word 7 (hash address) replaced. *)
lemma adrs_of_chain_hash (a : W32.t Array8.t) (c h : W32.t) :
  adrs_of a.[6 <- c].[7 <- h]
  = setHashAddress (setChainAddress (adrs_of a) (W32.to_uint c)) (W32.to_uint h).
proof.
rewrite /adrs_of /setChainAddress /setHashAddress /to_list /mkseq -iotaredE /=. (* both sides as lists *)
rewrite !get_setE //=.                                                          (* words 6 and 7 are c and h *)
rewrite /slice /flatten /=.                                                     (* slice as take and drop, flatten as ++ *)
rewrite ?drop0 ?take_cat ?drop_cat ?size_toByte4 /=.                            (* the slices of the words *)
rewrite !take0 !drop0 !cats0 !size_cat !size_toByte4 /=.                        (* keep words 0 .. 5 *)
rewrite take0 cats0.                                                            (* drop the old hash address *)
by rewrite -!catA.                                                              (* the same list *)
qed.

(* Setting the hash address twice keeps the second. *)
lemma setHashAddress_twice (x : W8.t list) (j k : int) :
  size x = 32 => setHashAddress (setHashAddress x j) k = setHashAddress x k.
proof.
move=> hx.                                (* an address of 32 bytes *)
rewrite /setHashAddress /slice /= !drop0. (* bytes 0 .. 27, then the new word *)
rewrite take_cat size_take 1:// hx /=.    (* the first 28 bytes of the first update *)
by rewrite take0 cats0.                   (* are those of x *)
qed.
