(*
 * Correctness of the ADRS functions of SLH-DSA-SHAKE-128f against the
 * address operators of FIPS205_Address.
 *
 * author: Dennis op 't Roodt 2026-11-26 (d.n.e.o.t.roodt@tue.nl)
 *)

require import AllCore List IntDiv.
from Jasmin require import JModel_x86.
require import Array3 Array8 Array32 WArray32.
require import Bytes FIPS180_SHA2 FIPS205_Encoding FIPS205_Address FIPS205_Address_Props.
require import Slhdsashake128f.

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

(* ------------------------------------------------------------------ *)
(* The all-zero address: toByte(0, 32)                                *)

lemma __adrs_init_ll : islossless M.__adrs_init.
proof. by proc; unroll for 2; auto. qed.

lemma __adrs_init_correct :
  hoare [M.__adrs_init : true ==> adrs_bytes res = toByte 0 32].
proof.
proc.
unroll for 2.
auto.
move=> &hr _.
rewrite (clear64 _ 0) // (clear64 _ 8) // (clear64 _ 16) // (clear64 _ 24) //=.
rewrite toByteE // /be_bytes /adrs_bytes /to_list /mkseq -iotaredE /=.
by rewrite !get_setE //= /w32_be /= !W4u8.get_zero.
qed.

lemma __adrs_init_ph :
  phoare [M.__adrs_init : true ==> adrs_bytes res = toByte 0 32] = 1%r
  by conseq __adrs_init_ll __adrs_init_correct.

(* ------------------------------------------------------------------ *)
(* Copying an address                                                 *)

lemma __adrs_clone_ll : islossless M.__adrs_clone.
proof. by proc; unroll for 2; auto. qed.

lemma __adrs_clone_correct (_a : W32.t Array8.t) :
  hoare [M.__adrs_clone : adrs = _a ==> res = _a].
proof.
proc.
unroll for 2.
auto.
move=> &hr ->.
rewrite (copy64 _ _a 0) // (copy64 _ _a 8) // (copy64 _ _a 16) // (copy64 _ _a 24) //=.
apply Array8.tP => k hk.
by rewrite !get_setE //; smt().
qed.

lemma __adrs_clone_ph (_a : W32.t Array8.t) :
  phoare [M.__adrs_clone : adrs = _a ==> res = _a] = 1%r
  by conseq __adrs_clone_ll (__adrs_clone_correct _a).

(* ------------------------------------------------------------------ *)
(* setLayerAddress                                                    *)

lemma __adrs_set_layer_addr_ll : islossless M.__adrs_set_layer_addr.
proof. by proc; auto. qed.

lemma __adrs_set_layer_addr_correct (_a : W32.t Array8.t) (_l : W32.t) :
  hoare [M.__adrs_set_layer_addr :
           adrs = _a /\ layer = _l
           ==>
           adrs_bytes res = setLayerAddress (adrs_bytes _a) (W32.to_uint _l)].
proof.
proc.
auto.
move=> &hr [-> ->].
rewrite /adrs_bytes /setLayerAddress toByte_w32.
rewrite /to_list /mkseq -iotaredE /=.
by rewrite !get_setE.
qed.

lemma __adrs_set_layer_addr_ph (_a : W32.t Array8.t) (_l : W32.t) :
  phoare [M.__adrs_set_layer_addr :
           adrs = _a /\ layer = _l
           ==>
           adrs_bytes res = setLayerAddress (adrs_bytes _a) (W32.to_uint _l)] = 1%r
  by conseq __adrs_set_layer_addr_ll (__adrs_set_layer_addr_correct _a _l).

(* ------------------------------------------------------------------ *)
(* setTreeAddress                                                     *)

lemma __adrs_set_tree_addr_ll : islossless M.__adrs_set_tree_addr.
proof. by proc; unroll for 2; auto. qed.

lemma __adrs_set_tree_addr_correct (_a : W32.t Array8.t) (_t : W32.t Array3.t) :
  hoare [M.__adrs_set_tree_addr :
           adrs = _a /\ tree = _t
           ==>
           adrs_bytes res = setTreeAddress (adrs_bytes _a) (tree_int _t)].
proof.
proc.
unroll for 2.
auto.
move=> &hr [-> ->].
rewrite /adrs_bytes /setTreeAddress toByte_tree.
rewrite /to_list /mkseq -iotaredE /=.
by rewrite !get_setE.
qed.

lemma __adrs_set_tree_addr_ph (_a : W32.t Array8.t) (_t : W32.t Array3.t) :
  phoare [M.__adrs_set_tree_addr :
           adrs = _a /\ tree = _t
           ==>
           adrs_bytes res = setTreeAddress (adrs_bytes _a) (tree_int _t)] = 1%r
  by conseq __adrs_set_tree_addr_ll (__adrs_set_tree_addr_correct _a _t).

(* ------------------------------------------------------------------ *)
(* setTypeAndClear                                                    *)

lemma __adrs_set_type_and_clear_ll : islossless M.__adrs_set_type_and_clear.
proof. by proc; unroll for 2; auto. qed.

lemma __adrs_set_type_and_clear_correct (_a : W32.t Array8.t) (_t : int) :
  hoare [M.__adrs_set_type_and_clear :
           adrs = _a /\ t = _t
           ==>
           adrs_bytes res = setTypeAndClear (adrs_bytes _a) _t].
proof.
proc.
unroll for 2.
auto.
move=> &hr [-> ->].
rewrite (clear64 _a 16) // /= (clear64 _ 24) //=.
have ht : toByte _t 4 = w32_be (W32.of_int _t).
+ rewrite -toByte_w32 W32.of_uintK -(toByte_mod _t 4) //.
rewrite /adrs_bytes /setTypeAndClear ht toByteE // /be_bytes.
rewrite /to_list /mkseq -iotaredE /=.
by rewrite !get_setE //= /w32_be /= !W4u8.get_zero.
qed.

lemma __adrs_set_type_and_clear_ph (_a : W32.t Array8.t) (_t : int) :
  phoare [M.__adrs_set_type_and_clear :
           adrs = _a /\ t = _t
           ==>
           adrs_bytes res = setTypeAndClear (adrs_bytes _a) _t] = 1%r
  by conseq __adrs_set_type_and_clear_ll (__adrs_set_type_and_clear_correct _a _t).

(* ------------------------------------------------------------------ *)
(* setKeyPairAddress                                                  *)

lemma __adrs_set_key_pair_addr_ll : islossless M.__adrs_set_key_pair_addr.
proof. by proc; auto. qed.

lemma __adrs_set_key_pair_addr_correct (_a : W32.t Array8.t) (_i : W32.t) :
  hoare [M.__adrs_set_key_pair_addr :
           adrs = _a /\ keypair = _i
           ==>
           adrs_bytes res = setKeyPairAddress (adrs_bytes _a) (W32.to_uint _i)].
proof.
proc.
auto.
move=> &hr [-> ->].
rewrite /adrs_bytes /setKeyPairAddress toByte_w32.
rewrite /to_list /mkseq -iotaredE /=.
by rewrite !get_setE.
qed.

lemma __adrs_set_key_pair_addr_ph (_a : W32.t Array8.t) (_i : W32.t) :
  phoare [M.__adrs_set_key_pair_addr :
           adrs = _a /\ keypair = _i
           ==>
           adrs_bytes res = setKeyPairAddress (adrs_bytes _a) (W32.to_uint _i)] = 1%r
  by conseq __adrs_set_key_pair_addr_ll (__adrs_set_key_pair_addr_correct _a _i).

(* ------------------------------------------------------------------ *)
(* setTreeHeight (setChainAddress)                                    *)

lemma __adrs_set_tree_height_ll : islossless M.__adrs_set_tree_height.
proof. by proc; auto. qed.

lemma __adrs_set_tree_height_correct (_a : W32.t Array8.t) (_i : W32.t) :
  hoare [M.__adrs_set_tree_height :
           adrs = _a /\ height = _i
           ==>
           adrs_bytes res = setTreeHeight (adrs_bytes _a) (W32.to_uint _i)].
proof.
proc.
auto.
move=> &hr [-> ->].
rewrite /adrs_bytes /setChainAddress toByte_w32.
rewrite /to_list /mkseq -iotaredE /=.
by rewrite !get_setE.
qed.

lemma __adrs_set_tree_height_ph (_a : W32.t Array8.t) (_i : W32.t) :
  phoare [M.__adrs_set_tree_height :
           adrs = _a /\ height = _i
           ==>
           adrs_bytes res = setTreeHeight (adrs_bytes _a) (W32.to_uint _i)] = 1%r
  by conseq __adrs_set_tree_height_ll (__adrs_set_tree_height_correct _a _i).

(* ------------------------------------------------------------------ *)
(* setTreeIndex (setHashAddress)                                      *)

lemma __adrs_set_tree_index_ll : islossless M.__adrs_set_tree_index.
proof. by proc; auto. qed.

lemma __adrs_set_tree_index_correct (_a : W32.t Array8.t) (_i : W32.t) :
  hoare [M.__adrs_set_tree_index :
           adrs = _a /\ treeindex = _i
           ==>
           adrs_bytes res = setTreeIndex (adrs_bytes _a) (W32.to_uint _i)].
proof.
proc.
auto.
move=> &hr [-> ->].
rewrite /adrs_bytes /setHashAddress toByte_w32.
rewrite /to_list /mkseq -iotaredE /=.
by rewrite !get_setE.
qed.

lemma __adrs_set_tree_index_ph (_a : W32.t Array8.t) (_i : W32.t) :
  phoare [M.__adrs_set_tree_index :
           adrs = _a /\ treeindex = _i
           ==>
           adrs_bytes res = setTreeIndex (adrs_bytes _a) (W32.to_uint _i)] = 1%r
  by conseq __adrs_set_tree_index_ll (__adrs_set_tree_index_correct _a _i).

(* ------------------------------------------------------------------ *)
(* getKeyPairAddress                                                  *)

lemma __adrs_get_key_pair_addr_ll : islossless M.__adrs_get_key_pair_addr.
proof. by proc; auto. qed.

lemma __adrs_get_key_pair_addr_correct (_a : W32.t Array8.t) :
  hoare [M.__adrs_get_key_pair_addr :
           adrs = _a
           ==>
           W32.to_uint res = getKeyPairAddress (adrs_bytes _a)].
proof.
proc.
auto.
move=> &hr ->.
by rewrite /getKeyPairAddress (adrs_bytes_slice _a 5) // toInt_w32.
qed.

lemma __adrs_get_key_pair_addr_ph (_a : W32.t Array8.t) :
  phoare [M.__adrs_get_key_pair_addr :
           adrs = _a
           ==>
           W32.to_uint res = getKeyPairAddress (adrs_bytes _a)] = 1%r
  by conseq __adrs_get_key_pair_addr_ll (__adrs_get_key_pair_addr_correct _a).

(* ------------------------------------------------------------------ *)
(* getTreeIndex                                                       *)

lemma __adrs_get_tree_index_ll : islossless M.__adrs_get_tree_index.
proof. by proc; auto. qed.

lemma __adrs_get_tree_index_correct (_a : W32.t Array8.t) :
  hoare [M.__adrs_get_tree_index :
           adrs = _a
           ==>
           W32.to_uint res = getTreeIndex (adrs_bytes _a)].
proof.
proc.
auto.
move=> &hr ->.
by rewrite /getTreeIndex (adrs_bytes_slice _a 7) // toInt_w32.
qed.

lemma __adrs_get_tree_index_ph (_a : W32.t Array8.t) :
  phoare [M.__adrs_get_tree_index :
           adrs = _a
           ==>
           W32.to_uint res = getTreeIndex (adrs_bytes _a)] = 1%r
  by conseq __adrs_get_tree_index_ll (__adrs_get_tree_index_correct _a).

(* ------------------------------------------------------------------ *)
(* ADRS as bytes                                                      *)

lemma __adrs_to_bytes_ll : islossless M.__adrs_to_bytes.
proof. by proc; unroll for 2; auto. qed.

lemma __adrs_to_bytes_correct (_a : W32.t Array8.t) :
  hoare [M.__adrs_to_bytes : adrs = _a ==> to_list res = adrs_bytes _a].
proof.
proc.
unroll for 2.
auto.
move=> &hr ->.
do 8! rewrite store32 //=.
rewrite !bswap32_bits8 //=.
rewrite /adrs_bytes /to_list /mkseq -iotaredE /=.
by rewrite !get_setE //= /w32_be.
qed.

lemma __adrs_to_bytes_ph (_a : W32.t Array8.t) :
  phoare [M.__adrs_to_bytes : adrs = _a ==> to_list res = adrs_bytes _a] = 1%r
  by conseq __adrs_to_bytes_ll (__adrs_to_bytes_correct _a).
