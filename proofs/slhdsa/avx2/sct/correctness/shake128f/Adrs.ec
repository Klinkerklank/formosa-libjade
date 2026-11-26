(*
 * Correctness of the ADRS functions of SLH-DSA-SHAKE-128f against the
 * address operators of FIPS205_Address.
 *
 * author: Dennis op 't Roodt 2026-11-26 (d.n.e.o.t.roodt@tue.nl)
 *)

require import AllCore List IntDiv.
from Jasmin require import JModel_x86.
require import Array8 WArray32.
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

(* A 64-bit write of zero at byte offset o, read back as 32-bit words,
   clears the two words o/4 and o/4 + 1. *)
lemma clear64 (a : W32.t Array8.t) (o : int) :
  o = 16 \/ o = 24 =>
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
by case: ho => ->; smt(W8u8.get_zero W4u8.get_zero).
qed.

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
