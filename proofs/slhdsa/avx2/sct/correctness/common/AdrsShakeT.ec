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

(* Here we prove that __adrs_init always terminates. *)
lemma __adrs_init_ll : islossless M.__adrs_init.
proof.
proc.                 (* replace the procedure by its body *)
unroll for 2.         (* write out the four iterations of the loop *)
auto.                 (* straight-line assignments always terminate *)
qed.

(* Here we prove that if __adrs_init terminates, its output is correct:
   the all-zero address toByte(0, 32) of FIPS 205. *)
lemma __adrs_init_correct :
  hoare [M.__adrs_init : true ==> adrs_bytes res = toByte 0 32].
proof.
proc.                                   (* replace the procedure by its body *)
unroll for 2.                           (* write out the four iterations of the loop *)
auto.                                   (* compute what must hold before the assignments *)
move=> &hr _.                           (* take the start memory; no precondition to use *)
rewrite (clear64 _ 0) //.               (* the 64-bit write at offset 0 clears words 0, 1 *)
rewrite (clear64 _ 8) //.               (* at offset 8: words 2, 3 *)
rewrite (clear64 _ 16) //.              (* at offset 16: words 4, 5 *)
rewrite (clear64 _ 24) //=.             (* at offset 24: words 6, 7 *)
rewrite toByteE // /be_bytes.           (* toByte(0, 32) as its 32 big-endian bytes *)
rewrite /adrs_bytes /to_list /mkseq -iotaredE /=.  (* both sides as explicit lists *)
by rewrite !get_setE //= /w32_be /= !W4u8.get_zero.  (* every byte is zero on both sides *)
qed.

(* Here we prove the overall statement: __adrs_init terminates and its
   output is correct w.r.t. the specification. *)
lemma __adrs_init_ph :
  phoare [M.__adrs_init : true ==> adrs_bytes res = toByte 0 32] = 1%r.
proof.
by conseq __adrs_init_ll __adrs_init_correct.  (* combine termination and correctness *)
qed.

(* ------------------------------------------------------------------ *)
(* Copying an address                                                 *)

(* Here we prove that __adrs_clone always terminates. *)
lemma __adrs_clone_ll : islossless M.__adrs_clone.
proof.
proc.                 (* replace the procedure by its body *)
unroll for 2.         (* write out the four iterations of the loop *)
auto.                 (* straight-line assignments always terminate *)
qed.

(* Here we prove that if __adrs_clone terminates, its output is correct:
   an exact copy of the address. *)
lemma __adrs_clone_correct (_a : W32.t Array8.t) :
  hoare [M.__adrs_clone : adrs = _a ==> res = _a].
proof.
proc.                                   (* replace the procedure by its body *)
unroll for 2.                           (* write out the four iterations of the loop *)
auto.                                   (* compute what must hold before the assignments *)
move=> &hr ->.                          (* take the start memory, where adrs = _a *)
rewrite (copy64 _ _a 0) //.             (* the 64-bit copy at offset 0 copies words 0, 1 *)
rewrite (copy64 _ _a 8) //.             (* at offset 8: words 2, 3 *)
rewrite (copy64 _ _a 16) //.            (* at offset 16: words 4, 5 *)
rewrite (copy64 _ _a 24) //=.           (* at offset 24: words 6, 7 *)
apply Array8.tP => k hk.                (* compare the arrays word by word: word k *)
by rewrite !get_setE //; smt().         (* every word was overwritten by _a's *)
qed.

(* Here we prove the overall statement: __adrs_clone terminates and its
   output is correct w.r.t. the specification. *)
lemma __adrs_clone_ph (_a : W32.t Array8.t) :
  phoare [M.__adrs_clone : adrs = _a ==> res = _a] = 1%r.
proof.
by conseq __adrs_clone_ll (__adrs_clone_correct _a).  (* combine termination and correctness *)
qed.

(* ------------------------------------------------------------------ *)
(* setLayerAddress                                                    *)

(* Here we prove that __adrs_set_layer_addr always terminates. *)
lemma __adrs_set_layer_addr_ll : islossless M.__adrs_set_layer_addr.
proof.
proc.                 (* replace the procedure by its body *)
auto.                 (* one assignment always terminates *)
qed.

(* Here we prove that if __adrs_set_layer_addr terminates, its output is
   correct: setLayerAddress of FIPS 205 on the bytes of the address. *)
lemma __adrs_set_layer_addr_correct (_a : W32.t Array8.t) (_l : W32.t) :
  hoare [M.__adrs_set_layer_addr :
           adrs = _a /\ layer = _l
           ==>
           adrs_bytes res = setLayerAddress (adrs_bytes _a) (W32.to_uint _l)].
proof.
proc.                                   (* replace the procedure by its body *)
auto.                                   (* compute what must hold before the assignment *)
move=> &hr [-> ->].                     (* take the start memory: adrs = _a, layer = _l *)
rewrite /adrs_bytes /setLayerAddress.   (* unfold the representation and the spec *)
rewrite toByte_w32.                     (* the spec's toByte(l, 4) is the word's bytes *)
rewrite /to_list /mkseq -iotaredE /=.   (* both sides as explicit lists of words *)
by rewrite !get_setE.                   (* read the updated array: only word 0 changed *)
qed.

(* Here we prove the overall statement: __adrs_set_layer_addr terminates
   and its output is correct w.r.t. the specification. *)
lemma __adrs_set_layer_addr_ph (_a : W32.t Array8.t) (_l : W32.t) :
  phoare [M.__adrs_set_layer_addr :
           adrs = _a /\ layer = _l
           ==>
           adrs_bytes res = setLayerAddress (adrs_bytes _a) (W32.to_uint _l)] = 1%r.
proof.
by conseq __adrs_set_layer_addr_ll (__adrs_set_layer_addr_correct _a _l).
                                        (* combine termination and correctness *)
qed.

(* ------------------------------------------------------------------ *)
(* setTreeAddress                                                     *)

(* Here we prove that __adrs_set_tree_addr always terminates. *)
lemma __adrs_set_tree_addr_ll : islossless M.__adrs_set_tree_addr.
proof.
proc.                 (* replace the procedure by its body *)
unroll for 2.         (* write out the three iterations of the loop *)
auto.                 (* straight-line assignments always terminate *)
qed.

(* Here we prove that if __adrs_set_tree_addr terminates, its output is
   correct: setTreeAddress of FIPS 205 on the bytes of the address, with
   the tree address the integer of its three words. *)
lemma __adrs_set_tree_addr_correct (_a : W32.t Array8.t) (_t : W32.t Array3.t) :
  hoare [M.__adrs_set_tree_addr :
           adrs = _a /\ tree = _t
           ==>
           adrs_bytes res = setTreeAddress (adrs_bytes _a) (tree_int _t)].
proof.
proc.                                   (* replace the procedure by its body *)
unroll for 2.                           (* write out the three iterations of the loop *)
auto.                                   (* compute what must hold before the assignments *)
move=> &hr [-> ->].                     (* take the start memory: adrs = _a, tree = _t *)
rewrite /adrs_bytes /setTreeAddress.    (* unfold the representation and the spec *)
rewrite toByte_tree.                    (* the spec's toByte(t, 12) is the three words' bytes *)
rewrite /to_list /mkseq -iotaredE /=.   (* both sides as explicit lists of words *)
by rewrite !get_setE.                   (* read the updated array: words 1 .. 3 changed *)
qed.

(* Here we prove the overall statement: __adrs_set_tree_addr terminates
   and its output is correct w.r.t. the specification. *)
lemma __adrs_set_tree_addr_ph (_a : W32.t Array8.t) (_t : W32.t Array3.t) :
  phoare [M.__adrs_set_tree_addr :
           adrs = _a /\ tree = _t
           ==>
           adrs_bytes res = setTreeAddress (adrs_bytes _a) (tree_int _t)] = 1%r.
proof.
by conseq __adrs_set_tree_addr_ll (__adrs_set_tree_addr_correct _a _t).
                                        (* combine termination and correctness *)
qed.

(* ------------------------------------------------------------------ *)
(* setTypeAndClear                                                    *)

(* Here we prove that __adrs_set_type_and_clear always terminates. *)
lemma __adrs_set_type_and_clear_ll : islossless M.__adrs_set_type_and_clear.
proof.
proc.                 (* replace the procedure by its body *)
unroll for 2.         (* write out the two iterations of the loop *)
auto.                 (* straight-line assignments always terminate *)
qed.

(* Here we prove that if __adrs_set_type_and_clear terminates, its output
   is correct: setTypeAndClear of FIPS 205 on the bytes of the address. *)
lemma __adrs_set_type_and_clear_correct (_a : W32.t Array8.t) (_t : int) :
  hoare [M.__adrs_set_type_and_clear :
           adrs = _a /\ t = _t
           ==>
           adrs_bytes res = setTypeAndClear (adrs_bytes _a) _t].
proof.
proc.                                   (* replace the procedure by its body *)
unroll for 2.                           (* write out the two iterations of the loop *)
auto.                                   (* compute what must hold before the assignments *)
move=> &hr [-> ->].                     (* take the start memory: adrs = _a, t = _t *)
rewrite (clear64 _a 16) //=.            (* the 64-bit write at offset 16 clears words 4, 5 *)
rewrite (clear64 _ 24) //=.             (* at offset 24: words 6, 7 *)
have ht : toByte _t 4 = w32_be (W32.of_int _t).
                                        (* the type as bytes is the type word's bytes: *)
+ rewrite -toByte_w32 W32.of_uintK.     (* the word's value is _t mod 2^32 ... *)
  by rewrite -(toByte_mod _t 4).        (* ... and toByte only sees _t mod 256^4 *)
rewrite /adrs_bytes /setTypeAndClear.   (* unfold the representation and the spec *)
rewrite ht.                             (* the spec's type bytes are the type word's bytes *)
rewrite toByteE // /be_bytes.           (* the spec's toByte(0, 12) as 12 zero bytes *)
rewrite /to_list /mkseq -iotaredE /=.   (* both sides as explicit lists *)
by rewrite !get_setE //= /w32_be /= !W4u8.get_zero.  (* words 4 .. 7 match byte by byte *)
qed.

(* Here we prove the overall statement: __adrs_set_type_and_clear
   terminates and its output is correct w.r.t. the specification. *)
lemma __adrs_set_type_and_clear_ph (_a : W32.t Array8.t) (_t : int) :
  phoare [M.__adrs_set_type_and_clear :
           adrs = _a /\ t = _t
           ==>
           adrs_bytes res = setTypeAndClear (adrs_bytes _a) _t] = 1%r.
proof.
by conseq __adrs_set_type_and_clear_ll (__adrs_set_type_and_clear_correct _a _t).
                                        (* combine termination and correctness *)
qed.

(* ------------------------------------------------------------------ *)
(* setKeyPairAddress                                                  *)

(* Here we prove that __adrs_set_key_pair_addr always terminates. *)
lemma __adrs_set_key_pair_addr_ll : islossless M.__adrs_set_key_pair_addr.
proof.
proc.                 (* replace the procedure by its body *)
auto.                 (* one assignment always terminates *)
qed.

(* Here we prove that if __adrs_set_key_pair_addr terminates, its output
   is correct: setKeyPairAddress of FIPS 205 on the bytes of the address. *)
lemma __adrs_set_key_pair_addr_correct (_a : W32.t Array8.t) (_i : W32.t) :
  hoare [M.__adrs_set_key_pair_addr :
           adrs = _a /\ keypair = _i
           ==>
           adrs_bytes res = setKeyPairAddress (adrs_bytes _a) (W32.to_uint _i)].
proof.
proc.                                   (* replace the procedure by its body *)
auto.                                   (* compute what must hold before the assignment *)
move=> &hr [-> ->].                     (* take the start memory: adrs = _a, keypair = _i *)
rewrite /adrs_bytes /setKeyPairAddress. (* unfold the representation and the spec *)
rewrite toByte_w32.                     (* the spec's toByte(i, 4) is the word's bytes *)
rewrite /to_list /mkseq -iotaredE /=.   (* both sides as explicit lists of words *)
by rewrite !get_setE.                   (* read the updated array: only word 5 changed *)
qed.

(* Here we prove the overall statement: __adrs_set_key_pair_addr
   terminates and its output is correct w.r.t. the specification. *)
lemma __adrs_set_key_pair_addr_ph (_a : W32.t Array8.t) (_i : W32.t) :
  phoare [M.__adrs_set_key_pair_addr :
           adrs = _a /\ keypair = _i
           ==>
           adrs_bytes res = setKeyPairAddress (adrs_bytes _a) (W32.to_uint _i)] = 1%r.
proof.
by conseq __adrs_set_key_pair_addr_ll (__adrs_set_key_pair_addr_correct _a _i).
                                        (* combine termination and correctness *)
qed.

(* ------------------------------------------------------------------ *)
(* setTreeHeight (setChainAddress)                                    *)

(* Here we prove that __adrs_set_tree_height always terminates. *)
lemma __adrs_set_tree_height_ll : islossless M.__adrs_set_tree_height.
proof.
proc.                 (* replace the procedure by its body *)
auto.                 (* one assignment always terminates *)
qed.

(* Here we prove that if __adrs_set_tree_height terminates, its output is
   correct: setTreeHeight of FIPS 205 on the bytes of the address. *)
lemma __adrs_set_tree_height_correct (_a : W32.t Array8.t) (_i : W32.t) :
  hoare [M.__adrs_set_tree_height :
           adrs = _a /\ height = _i
           ==>
           adrs_bytes res = setTreeHeight (adrs_bytes _a) (W32.to_uint _i)].
proof.
proc.                                   (* replace the procedure by its body *)
auto.                                   (* compute what must hold before the assignment *)
move=> &hr [-> ->].                     (* take the start memory: adrs = _a, height = _i *)
rewrite /adrs_bytes /setChainAddress.   (* unfold the representation and the spec
                                           (setTreeHeight is a name for setChainAddress) *)
rewrite toByte_w32.                     (* the spec's toByte(i, 4) is the word's bytes *)
rewrite /to_list /mkseq -iotaredE /=.   (* both sides as explicit lists of words *)
by rewrite !get_setE.                   (* read the updated array: only word 6 changed *)
qed.

(* Here we prove the overall statement: __adrs_set_tree_height terminates
   and its output is correct w.r.t. the specification. *)
lemma __adrs_set_tree_height_ph (_a : W32.t Array8.t) (_i : W32.t) :
  phoare [M.__adrs_set_tree_height :
           adrs = _a /\ height = _i
           ==>
           adrs_bytes res = setTreeHeight (adrs_bytes _a) (W32.to_uint _i)] = 1%r.
proof.
by conseq __adrs_set_tree_height_ll (__adrs_set_tree_height_correct _a _i).
                                        (* combine termination and correctness *)
qed.

(* ------------------------------------------------------------------ *)
(* setTreeIndex (setHashAddress)                                      *)

(* Here we prove that __adrs_set_tree_index always terminates. *)
lemma __adrs_set_tree_index_ll : islossless M.__adrs_set_tree_index.
proof.
proc.                 (* replace the procedure by its body *)
auto.                 (* one assignment always terminates *)
qed.

(* Here we prove that if __adrs_set_tree_index terminates, its output is
   correct: setTreeIndex of FIPS 205 on the bytes of the address. *)
lemma __adrs_set_tree_index_correct (_a : W32.t Array8.t) (_i : W32.t) :
  hoare [M.__adrs_set_tree_index :
           adrs = _a /\ treeindex = _i
           ==>
           adrs_bytes res = setTreeIndex (adrs_bytes _a) (W32.to_uint _i)].
proof.
proc.                                   (* replace the procedure by its body *)
auto.                                   (* compute what must hold before the assignment *)
move=> &hr [-> ->].                     (* take the start memory: adrs = _a, treeindex = _i *)
rewrite /adrs_bytes /setHashAddress.    (* unfold the representation and the spec
                                           (setTreeIndex is a name for setHashAddress) *)
rewrite toByte_w32.                     (* the spec's toByte(i, 4) is the word's bytes *)
rewrite /to_list /mkseq -iotaredE /=.   (* both sides as explicit lists of words *)
by rewrite !get_setE.                   (* read the updated array: only word 7 changed *)
qed.

(* Here we prove the overall statement: __adrs_set_tree_index terminates
   and its output is correct w.r.t. the specification. *)
lemma __adrs_set_tree_index_ph (_a : W32.t Array8.t) (_i : W32.t) :
  phoare [M.__adrs_set_tree_index :
           adrs = _a /\ treeindex = _i
           ==>
           adrs_bytes res = setTreeIndex (adrs_bytes _a) (W32.to_uint _i)] = 1%r.
proof.
by conseq __adrs_set_tree_index_ll (__adrs_set_tree_index_correct _a _i).
                                        (* combine termination and correctness *)
qed.

(* ------------------------------------------------------------------ *)
(* getKeyPairAddress                                                  *)

(* Here we prove that __adrs_get_key_pair_addr always terminates. *)
lemma __adrs_get_key_pair_addr_ll : islossless M.__adrs_get_key_pair_addr.
proof.
proc.                 (* replace the procedure by its body *)
auto.                 (* one assignment always terminates *)
qed.

(* Here we prove that if __adrs_get_key_pair_addr terminates, its output is
   correct: the value getKeyPairAddress of FIPS 205 reads from the bytes. *)
lemma __adrs_get_key_pair_addr_correct (_a : W32.t Array8.t) :
  hoare [M.__adrs_get_key_pair_addr :
           adrs = _a
           ==>
           W32.to_uint res = getKeyPairAddress (adrs_bytes _a)].
proof.
proc.                                   (* replace the procedure by its body *)
auto.                                   (* compute what must hold before the assignment *)
move=> &hr ->.                          (* take the start memory, where adrs = _a *)
rewrite /getKeyPairAddress.             (* the spec reads bytes 20 .. 23 as an integer *)
rewrite (adrs_bytes_slice _a 5) //.     (* those bytes are word 5, big-endian *)
by rewrite toInt_w32.                   (* read back, they are word 5's value *)
qed.

(* Here we prove the overall statement: __adrs_get_key_pair_addr
   terminates and its output is correct w.r.t. the specification. *)
lemma __adrs_get_key_pair_addr_ph (_a : W32.t Array8.t) :
  phoare [M.__adrs_get_key_pair_addr :
           adrs = _a
           ==>
           W32.to_uint res = getKeyPairAddress (adrs_bytes _a)] = 1%r.
proof.
by conseq __adrs_get_key_pair_addr_ll (__adrs_get_key_pair_addr_correct _a).
                                        (* combine termination and correctness *)
qed.

(* ------------------------------------------------------------------ *)
(* getTreeIndex                                                       *)

(* Here we prove that __adrs_get_tree_index always terminates. *)
lemma __adrs_get_tree_index_ll : islossless M.__adrs_get_tree_index.
proof.
proc.                 (* replace the procedure by its body *)
auto.                 (* one assignment always terminates *)
qed.

(* Here we prove that if __adrs_get_tree_index terminates, its output is
   correct: the value getTreeIndex of FIPS 205 reads from the bytes. *)
lemma __adrs_get_tree_index_correct (_a : W32.t Array8.t) :
  hoare [M.__adrs_get_tree_index :
           adrs = _a
           ==>
           W32.to_uint res = getTreeIndex (adrs_bytes _a)].
proof.
proc.                                   (* replace the procedure by its body *)
auto.                                   (* compute what must hold before the assignment *)
move=> &hr ->.                          (* take the start memory, where adrs = _a *)
rewrite /getTreeIndex.                  (* the spec reads bytes 28 .. 31 as an integer *)
rewrite (adrs_bytes_slice _a 7) //.     (* those bytes are word 7, big-endian *)
by rewrite toInt_w32.                   (* read back, they are word 7's value *)
qed.

(* Here we prove the overall statement: __adrs_get_tree_index terminates
   and its output is correct w.r.t. the specification. *)
lemma __adrs_get_tree_index_ph (_a : W32.t Array8.t) :
  phoare [M.__adrs_get_tree_index :
           adrs = _a
           ==>
           W32.to_uint res = getTreeIndex (adrs_bytes _a)] = 1%r.
proof.
by conseq __adrs_get_tree_index_ll (__adrs_get_tree_index_correct _a).
                                        (* combine termination and correctness *)
qed.

(* ------------------------------------------------------------------ *)
(* ADRS as bytes                                                      *)

(* Here we prove that __adrs_to_bytes always terminates. *)
lemma __adrs_to_bytes_ll : islossless M.__adrs_to_bytes.
proof.
proc.                 (* replace the procedure by its body *)
unroll for 2.         (* write out the eight iterations of the loop *)
auto.                 (* straight-line assignments always terminate *)
qed.

(* Here we prove that if __adrs_to_bytes terminates, its output is correct:
   exactly the bytes adrs_bytes that stand for the address. *)
lemma __adrs_to_bytes_correct (_a : W32.t Array8.t) :
  hoare [M.__adrs_to_bytes : adrs = _a ==> to_list res = adrs_bytes _a].
proof.
proc.                                   (* replace the procedure by its body *)
unroll for 2.                           (* write out the eight iterations of the loop *)
auto.                                   (* compute what must hold before the assignments *)
move=> &hr ->.                          (* take the start memory, where adrs = _a *)
do 8! rewrite store32 //=.              (* each 32-bit store writes four bytes *)
rewrite !bswap32_bits8 //=.             (* the stored words are byte-swapped: reverse them *)
rewrite /adrs_bytes /to_list /mkseq -iotaredE /=.  (* both sides as explicit lists *)
by rewrite !get_setE //= /w32_be.       (* the 32 bytes match one by one *)
qed.

(* Here we prove the overall statement: __adrs_to_bytes terminates and its
   output is correct w.r.t. the specification. *)
lemma __adrs_to_bytes_ph (_a : W32.t Array8.t) :
  phoare [M.__adrs_to_bytes : adrs = _a ==> to_list res = adrs_bytes _a] = 1%r.
proof.
by conseq __adrs_to_bytes_ll (__adrs_to_bytes_correct _a).  (* combine termination and correctness *)
qed.

end AdrsShakeT.
