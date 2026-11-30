(*
 * Correctness of the ADRS functions of the SHAKE parameter sets against
 * the address operators of FIPS205_Address, over the generic model
 * SlhdsaShakeT (every SHAKE set instantiates it: <set>/instances<set>.ec).
 *
 * author: Dennis op 't Roodt 2026-11-26 (d.n.e.o.t.roodt@tue.nl)
 *)

require import AllCore List IntDiv.
from Jasmin require import JModel_x86.
require import Array3 Array8 Array32 WArray32.
require import Bytes FIPS180_SHA2 FIPS205_Encoding FIPS205_Address FIPS205_Address_Props.
require import AdrsBytes.
require SlhdsaShakeT.

abstract theory AdrsShakeT.

clone import SlhdsaShakeT.SlhdsaShakeT as R.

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

end AdrsShakeT.
