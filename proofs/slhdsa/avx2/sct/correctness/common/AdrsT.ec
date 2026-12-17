(* AdrsT.ec: the functional correctness of the ADRS member functions (FIPS
   205 Table 1 and section 11.2).

   The address is eight 32-bit words in the implementation and the 32-byte
   string of their big-endian encodings in the specification (adrs_of).

   Every specification function f gets three lemmas about the Jasmin
   procedure that implements it:
     f_terminates : the procedure is lossless (it always terminates);
     f_correct    : a hoare judgment: if it terminates, the result is f's;
     f_complete   : a phoare judgment = 1: it terminates with f's result.
   f_complete follows from the other two (conseq f_terminates f_correct).

   The specification is FIPS 205 as FIPS205_Address.ec.
   The implementation is src/slhdsa/avx2/sct/common/adrs/adrs.jinc.
   Each family of parameter sets has its own generic model (Base<F>T), so
   the lemmas are stated once per family: <Layer>ShakeT, <Layer>Sha2sT and
   <Layer>Sha2lT. The Sha2s and Sha2l code is the same Jasmin source; their
   models differ only where SHA-512 replaces SHA-256 (H, T_l, H_msg and
   PRF_msg for n = 24 and 32). *)

require import AllCore List IntDiv.
from Jasmin require import JModel_x86.
require import Array1 Array2 Array3 Array4 Array5 Array6 Array7 Array8 Array12
 Array16 Array22 Array24 Array25 Array32 Array35 Array36 Array38 Array40
 Array48 Array54 Array64 Array68 Array80 Array88 Array96 Array128 Array176
 Array192 Array256 Array560 Array576 Array582 Array640 Array4480 WArray16
 WArray22 WArray32 WArray38 WArray48 WArray54 WArray64 WArray80 WArray88
 WArray96 WArray128 WArray176 WArray192 WArray200 WArray256 WArray512
 WArray560 WArray576 WArray582 WArray640 WArray800 WArray1280 WArray2048
 WArray2560 WArray4480.
require import Bytes FIPS205_Params FIPS205_Encoding FIPS205_Address FIPS205_Hash.
require import FIPS205_Address_Props SlhdsaRepr AdrsProps.
require BaseShakeT BaseSha2sT BaseSha2lT.

(* ==================================================================== *)
(* Adrs, for the SHAKE parameter sets (SLH-DSA-SHAKE-128s/f, -192s/f,
   -256s/f). *)
abstract theory AdrsShakeT.

clone import BaseShakeT.BaseShakeT as B.
import R.
import Array_fors_kpad_bytes WArray_fors_kpad_bytes Array_fors_roots
 WArray_fors_roots Array_fors_sig WArray_fors_sig Array_fors_tree_bytes
 Array_ht_sig Array_idx_leaf_len Array_idx_tree_len Array_lanes2_bytes
 WArray_lanes2_bytes Array_md_len Array_seeds_bytes Array_sk_bytes
 WArray_sk_bytes Array_spx_k Array_spx_len Array_spx_len1 Array_spx_m
 Array_spx_n WArray_spx_n Array_spx_sig Array_wots_lanes
 Array_wots_lanes_bytes WArray_wots_lanes_bytes Array_wots_sig WArray_wots_sig
 Array_wots_sig4 WArray_wots_sig4 Array_xmss_sig Array_xmss_tree_bytes.

(* ------------------------------------------------------------------ *)
(* ADRS <- toByte(0, 32): the zero address that Algorithms 12, 13, 18, 19
   and 20 start from. *)

(* (SHAKE) Termination: __adrs_init always terminates. *)
lemma adrs_init_terminates : islossless M.__adrs_init.
proof.
  proc.         (* replace M.__adrs_init by its body *)
  unroll for 2. (* write out the four iterations of the loop *)
  by auto.      (* only simple assignments remain *)
qed.

(* (SHAKE) Correctness: if __adrs_init terminates, its result is the one of
   the specification (partial correctness).

   Implementation: M.__adrs_init (Jasmin).
   Specification:  toByte (FIPS205_Encoding). *)
lemma adrs_init_correct :
  hoare [ M.__adrs_init :
       true
    ==>
       adrs_of res = toByte 0 32 ].
proof.
  proc.                                               (* replace M.__adrs_init by its body *)
  unroll for 2.                                       (* write out the four iterations of the loop *)
  auto.                                               (* compute the final adrs backwards *)
  move=> &hr _.                                       (* the precondition true is of no use *)
  rewrite (clear64 _ 0) //.                           (* the 64-bit zero write at byte 0 clears words 0 and 1 *)
  rewrite (clear64 _ 8) //.                           (* at byte 8: words 2 and 3 *)
  rewrite (clear64 _ 16) //.                          (* at byte 16: words 4 and 5 *)
  rewrite (clear64 _ 24) //=.                         (* at byte 24: words 6 and 7 *)
  rewrite /adrs_of /to_list /mkseq -iotaredE /=.      (* adrs_of as the list of the eight words' encodings *)
  rewrite !get_setE //=.                              (* every word is now zero, so each encoding is toByte 0 4 *)
  rewrite !toByteE // /be_bytes /mkseq -!iotaredE /=. (* toByte 0 n is n zero bytes, on both sides *)
  by rewrite /flatten /=.                             (* eight times four zero bytes are 32 zero bytes *)
qed.

(* (SHAKE) Completeness: __adrs_init always terminates, with the result of
   the specification (total correctness: adrs_init_terminates and
   adrs_init_correct together). *)
lemma adrs_init_complete :
  phoare [ M.__adrs_init :
       true
    ==>
       adrs_of res = toByte 0 32 ] = 1%r.
proof.
  by conseq adrs_init_terminates (adrs_init_correct).
qed.

(* ------------------------------------------------------------------ *)
(* Table 1: ADRS.setLayerAddress(l) sets the layer address (bytes 0 to 3,
   word 0). *)

(* (SHAKE) Termination: __adrs_set_layer_addr always terminates. *)
lemma adrs_set_layer_addr_terminates : islossless M.__adrs_set_layer_addr.
proof.
  proc.    (* replace M.__adrs_set_layer_addr by its body *)
  by auto. (* only a simple assignment remains *)
qed.

(* (SHAKE) Correctness: if __adrs_set_layer_addr terminates, its result is
   the one of the specification (partial correctness).

   Implementation: M.__adrs_set_layer_addr (Jasmin).
   Specification:  setLayerAddress (FIPS205_Address). *)
lemma adrs_set_layer_addr_correct (_a : adrs) (_l : int) :
  hoare [ M.__adrs_set_layer_addr :
       adrs_of adrs = _a
    /\ to_uint layer = _l
    ==>
       adrs_of res = setLayerAddress _a _l ].
proof.
  proc.                                                            (* replace M.__adrs_set_layer_addr by its body *)
  auto.                                                            (* compute the final adrs backwards: adrs.[0 <- layer] *)
  move=> &hr [<- <-].                                              (* replace _a and _l by what the pre says they are *)
  rewrite /adrs_of /setLayerAddress /to_list /mkseq -iotaredE /=.  (* both sides as lists of the eight words' encodings *)
  rewrite !get_setE //=.                                           (* word 0 is now layer, the other words are unchanged *)
  rewrite /slice /flatten /=.                                      (* slice as take and drop, flatten as ++ *)
  rewrite ?drop0 ?take_cat ?drop_cat ?size_toByte4 /=.             (* slice a 0 0 is empty; slice a 4 32 skips word 0 *)
  by rewrite ?take0 ?drop0 ?take_oversize ?size_cat ?size_toByte4. (* drop the empty slice and keep the whole rest *)
qed.

(* (SHAKE) Completeness: __adrs_set_layer_addr always terminates, with the
   result of the specification (total correctness: adrs_set_layer_addr_terminates
   and adrs_set_layer_addr_correct together). *)
lemma adrs_set_layer_addr_complete (_a : adrs) (_l : int) :
  phoare [ M.__adrs_set_layer_addr :
       adrs_of adrs = _a
    /\ to_uint layer = _l
    ==>
       adrs_of res = setLayerAddress _a _l ] = 1%r.
proof.
  by conseq adrs_set_layer_addr_terminates (adrs_set_layer_addr_correct _a _l).
qed.

(* ------------------------------------------------------------------ *)
(* Table 1: ADRS.setTreeAddress(t) sets the 12-byte tree address (bytes 4 to
   15, words 1 to 3, most significant word first). *)

(* (SHAKE) Termination: __adrs_set_tree_addr always terminates. *)
lemma adrs_set_tree_addr_terminates : islossless M.__adrs_set_tree_addr.
proof.
  proc.         (* replace M.__adrs_set_tree_addr by its body *)
  unroll for 2. (* write out the three iterations of the loop *)
  by auto.      (* only simple assignments remain *)
qed.

(* (SHAKE) Correctness: if __adrs_set_tree_addr terminates, its result is the
   one of the specification (partial correctness).

   Implementation: M.__adrs_set_tree_addr (Jasmin).
   Specification:  setTreeAddress (FIPS205_Address). *)
lemma adrs_set_tree_addr_correct (_a : adrs) (_t : int) :
  hoare [ M.__adrs_set_tree_addr :
       adrs_of adrs = _a
    /\ tree_of tree = _t
    ==>
       adrs_of res = setTreeAddress _a _t ].
proof.
  proc.                                                   (* replace M.__adrs_set_tree_addr by its body *)
  unroll for ^while.                                      (* write out the three iterations of the loop *)
  auto.                                                   (* compute the final adrs backwards *)
  move=> &hr [<- <-].                                     (* replace _a and _t by what the pre says they are *)
  rewrite /setTreeAddress toByte_tree_of.                 (* toByte(t, 12) is the three tree words' encodings *)
  rewrite /adrs_of /to_list /mkseq -iotaredE /=.          (* adrs_of as the list of the eight words' encodings *)
  rewrite !get_setE //=.                                  (* words 1 to 3 are now the tree words, the others unchanged *)
  rewrite /slice /flatten /=.                             (* slice as take and drop, flatten as ++ *)
  rewrite drop0 take_size_cat ?size_toByte4 //.           (* slice a 0 4 is the encoding of word 0 *)
  rewrite !drop_cat !size_toByte4 /=.                     (* slice a 16 32 skips the 16 bytes of words 0 to 3 ... *)
  rewrite drop0 take_oversize ?size_cat ?size_toByte4 //. (* ... and keeps all 16 bytes of words 4 to 7 *)
  by rewrite -!catA.                                      (* the same list, up to the bracketing of ++ *)
qed.

(* (SHAKE) Completeness: __adrs_set_tree_addr always terminates, with the
   result of the specification (total correctness: adrs_set_tree_addr_terminates
   and adrs_set_tree_addr_correct together). *)
lemma adrs_set_tree_addr_complete (_a : adrs) (_t : int) :
  phoare [ M.__adrs_set_tree_addr :
       adrs_of adrs = _a
    /\ tree_of tree = _t
    ==>
       adrs_of res = setTreeAddress _a _t ] = 1%r.
proof.
  by conseq adrs_set_tree_addr_terminates (adrs_set_tree_addr_correct _a _t).
qed.

(* ------------------------------------------------------------------ *)
(* Table 1: ADRS.setTypeAndClear(Y) sets the type (bytes 16 to 19, word 4)
   and clears the last 12 bytes (words 5 to 7). *)

(* (SHAKE) Termination: __adrs_set_type_and_clear always terminates. *)
lemma adrs_set_type_and_clear_terminates : islossless M.__adrs_set_type_and_clear.
proof.
  proc.         (* replace M.__adrs_set_type_and_clear by its body *)
  unroll for 2. (* write out the two iterations of the loop *)
  by auto.      (* only simple assignments remain *)
qed.

(* (SHAKE) Correctness: if __adrs_set_type_and_clear terminates, its result
   is the one of the specification (partial correctness).

   Implementation: M.__adrs_set_type_and_clear (Jasmin).
   Specification:  setTypeAndClear (FIPS205_Address). *)
lemma adrs_set_type_and_clear_correct (_a : adrs) (_y : int) :
  hoare [ M.__adrs_set_type_and_clear :
       adrs_of adrs = _a
    /\ t = _y
    /\ 0 <= _y < W32.modulus
    ==>
       adrs_of res = setTypeAndClear _a _y ].
proof.
  proc.                                                           (* replace M.__adrs_set_type_and_clear by its body *)
  unroll for ^while.                                              (* write out the two iterations of the loop (i = 2, 3) *)
  auto.                                                           (* compute the final adrs backwards *)
  move=> &hr [<- [<- hy]].                                        (* replace _a and _y; hy: 0 <= t < 2^32 *)
  rewrite (clear64 _ 16) //.                                      (* the 64-bit zero write at byte 16 clears words 4 and 5 *)
  rewrite (clear64 _ 24) //=.                                     (* at byte 24: words 6 and 7 *)
  rewrite /adrs_of /setTypeAndClear /to_list /mkseq -iotaredE /=. (* both sides as lists of the eight words' encodings *)
  rewrite !get_setE //=.                                          (* word 4 is the type, words 5 to 7 are zero *)
  rewrite /slice /flatten /=.                                     (* slice as take and drop, flatten as ++ *)
  rewrite drop0 !take_cat !size_toByte4 /= take0 cats0.           (* slice a 0 16 keeps words 0 to 3 *)
  rewrite W32.of_uintK (modz_small t{hr}).                        (* the type fits in a word: to_uint (of_int t) = t ... *)
  - by done.                                                      (* ... as 0 <= t < 2^32 *)
  - rewrite !toByte0 //.                                          (* toByte 0 n is n zero bytes, on both sides *)
    by rewrite !cat_nseq // cats0 -!catA.                         (* three times four zero bytes are twelve *)
qed.

(* (SHAKE) Completeness: __adrs_set_type_and_clear always terminates, with
   the result of the specification (total correctness:
   adrs_set_type_and_clear_terminates and adrs_set_type_and_clear_correct together). *)
lemma adrs_set_type_and_clear_complete (_a : adrs) (_y : int) :
  phoare [ M.__adrs_set_type_and_clear :
       adrs_of adrs = _a
    /\ t = _y
    /\ 0 <= _y < W32.modulus
    ==>
       adrs_of res = setTypeAndClear _a _y ] = 1%r.
proof.
  by conseq adrs_set_type_and_clear_terminates (adrs_set_type_and_clear_correct _a _y).
qed.

(* ------------------------------------------------------------------ *)
(* Table 1: ADRS.setKeyPairAddress(i) sets the key pair address (bytes 20 to
   23, word 5). *)

(* (SHAKE) Termination: __adrs_set_key_pair_addr always terminates. *)
lemma adrs_set_key_pair_addr_terminates : islossless M.__adrs_set_key_pair_addr.
proof.
  proc.    (* replace M.__adrs_set_key_pair_addr by its body *)
  by auto. (* only a simple assignment remains *)
qed.

(* (SHAKE) Correctness: if __adrs_set_key_pair_addr terminates, its result is
   the one of the specification (partial correctness).

   Implementation: M.__adrs_set_key_pair_addr (Jasmin).
   Specification:  setKeyPairAddress (FIPS205_Address). *)
lemma adrs_set_key_pair_addr_correct (_a : adrs) (_i : int) :
  hoare [ M.__adrs_set_key_pair_addr :
       adrs_of adrs = _a
    /\ to_uint keypair = _i
    ==>
       adrs_of res = setKeyPairAddress _a _i ].
proof.
  proc.                                                             (* replace M.__adrs_set_key_pair_addr by its body *)
  auto.                                                             (* compute the final adrs backwards: adrs.[5 <- keypair] *)
  move=> &hr [<- <-].                                               (* replace _a and the index by what the pre says they are *)
  rewrite /adrs_of /setKeyPairAddress /to_list /mkseq -iotaredE /=. (* both sides as lists of the eight words' encodings *)
  rewrite !get_setE //=.                                            (* word 5 is now keypair, the other words are unchanged *)
  rewrite /slice /flatten /=.                                       (* slice as take and drop, flatten as ++ *)
  rewrite ?drop0 ?take_cat ?drop_cat ?size_toByte4 /=.              (* the slices before and after word 5 *)
  rewrite ?take0 ?drop0 ?take_oversize ?size_cat ?size_toByte4 //.  (* drop the empty take/drop and keep the whole rest *)
  by rewrite ?cats0 -?catA.                                         (* the same list, up to [] and the bracketing of ++ *)
qed.

(* (SHAKE) Completeness: __adrs_set_key_pair_addr always terminates, with the
   result of the specification (total correctness:
   adrs_set_key_pair_addr_terminates and adrs_set_key_pair_addr_correct together). *)
lemma adrs_set_key_pair_addr_complete (_a : adrs) (_i : int) :
  phoare [ M.__adrs_set_key_pair_addr :
       adrs_of adrs = _a
    /\ to_uint keypair = _i
    ==>
       adrs_of res = setKeyPairAddress _a _i ] = 1%r.
proof.
  by conseq adrs_set_key_pair_addr_terminates (adrs_set_key_pair_addr_correct _a _i).
qed.

(* ------------------------------------------------------------------ *)
(* Table 1: ADRS.setTreeHeight(z), that is setChainAddress(z): bytes 24 to
   27, word 6. The implementation's __adrs_set_chain_addr writes the same
   word, but no extracted procedure calls it (the WOTS+ chains set the chain
   address in their x4/x8 lanes), so this lemma covers both. *)

(* (SHAKE) Termination: __adrs_set_tree_height always terminates. *)
lemma adrs_set_tree_height_terminates : islossless M.__adrs_set_tree_height.
proof.
  proc.    (* replace M.__adrs_set_tree_height by its body *)
  by auto. (* only a simple assignment remains *)
qed.

(* (SHAKE) Correctness: if __adrs_set_tree_height terminates, its result is
   the one of the specification (partial correctness).

   Implementation: M.__adrs_set_tree_height (Jasmin).
   Specification:  setTreeHeight (FIPS205_Address). *)
lemma adrs_set_tree_height_correct (_a : adrs) (_z : int) :
  hoare [ M.__adrs_set_tree_height :
       adrs_of adrs = _a
    /\ to_uint height = _z
    ==>
       adrs_of res = setTreeHeight _a _z ].
proof.
  proc.                                                            (* replace M.__adrs_set_tree_height by its body *)
  auto.                                                            (* compute the final adrs backwards: adrs.[6 <- height] *)
  move=> &hr [<- <-].                                              (* replace _a and the index by what the pre says they are *)
  rewrite /adrs_of /setChainAddress /to_list /mkseq -iotaredE /=.  (* both sides as lists of the eight words' encodings *)
  rewrite !get_setE //=.                                           (* word 6 is now height, the other words are unchanged *)
  rewrite /slice /flatten /=.                                      (* slice as take and drop, flatten as ++ *)
  rewrite ?drop0 ?take_cat ?drop_cat ?size_toByte4 /=.             (* the slices before and after word 6 *)
  rewrite ?take0 ?drop0 ?take_oversize ?size_cat ?size_toByte4 //. (* drop the empty take/drop and keep the whole rest *)
  by rewrite ?cats0 -?catA.                                        (* the same list, up to [] and the bracketing of ++ *)
qed.

(* (SHAKE) Completeness: __adrs_set_tree_height always terminates, with the
   result of the specification (total correctness: adrs_set_tree_height_terminates
   and adrs_set_tree_height_correct together). *)
lemma adrs_set_tree_height_complete (_a : adrs) (_z : int) :
  phoare [ M.__adrs_set_tree_height :
       adrs_of adrs = _a
    /\ to_uint height = _z
    ==>
       adrs_of res = setTreeHeight _a _z ] = 1%r.
proof.
  by conseq adrs_set_tree_height_terminates (adrs_set_tree_height_correct _a _z).
qed.

(* ------------------------------------------------------------------ *)
(* Table 1: ADRS.setTreeIndex(i), that is setHashAddress(i): bytes 28 to 31,
   word 7. As for setTreeHeight, this lemma also covers setHashAddress. *)

(* (SHAKE) Termination: __adrs_set_tree_index always terminates. *)
lemma adrs_set_tree_index_terminates : islossless M.__adrs_set_tree_index.
proof.
  proc.    (* replace M.__adrs_set_tree_index by its body *)
  by auto. (* only a simple assignment remains *)
qed.

(* (SHAKE) Correctness: if __adrs_set_tree_index terminates, its result is
   the one of the specification (partial correctness).

   Implementation: M.__adrs_set_tree_index (Jasmin).
   Specification:  setTreeIndex (FIPS205_Address). *)
lemma adrs_set_tree_index_correct (_a : adrs) (_i : int) :
  hoare [ M.__adrs_set_tree_index :
       adrs_of adrs = _a
    /\ to_uint treeindex = _i
    ==>
       adrs_of res = setTreeIndex _a _i ].
proof.
  proc.                                                            (* replace M.__adrs_set_tree_index by its body *)
  auto.                                                            (* compute the final adrs backwards: adrs.[7 <- treeindex] *)
  move=> &hr [<- <-].                                              (* replace _a and the index by what the pre says they are *)
  rewrite /adrs_of /setHashAddress /to_list /mkseq -iotaredE /=.   (* both sides as lists of the eight words' encodings *)
  rewrite !get_setE //=.                                           (* word 7 is now treeindex, the other words are unchanged *)
  rewrite /slice /flatten /=.                                      (* slice as take and drop, flatten as ++ *)
  rewrite ?drop0 ?take_cat ?drop_cat ?size_toByte4 /=.             (* the slices before and after word 7 *)
  rewrite ?take0 ?drop0 ?take_oversize ?size_cat ?size_toByte4 //. (* drop the empty take/drop and keep the whole rest *)
  by rewrite ?cats0 -?catA.                                        (* the same list, up to [] and the bracketing of ++ *)
qed.

(* (SHAKE) Completeness: __adrs_set_tree_index always terminates, with the
   result of the specification (total correctness: adrs_set_tree_index_terminates
   and adrs_set_tree_index_correct together). *)
lemma adrs_set_tree_index_complete (_a : adrs) (_i : int) :
  phoare [ M.__adrs_set_tree_index :
       adrs_of adrs = _a
    /\ to_uint treeindex = _i
    ==>
       adrs_of res = setTreeIndex _a _i ] = 1%r.
proof.
  by conseq adrs_set_tree_index_terminates (adrs_set_tree_index_correct _a _i).
qed.

(* ------------------------------------------------------------------ *)
(* Table 1: ADRS.getKeyPairAddress() reads the key pair address. *)

(* (SHAKE) Termination: __adrs_get_key_pair_addr always terminates. *)
lemma adrs_get_key_pair_addr_terminates : islossless M.__adrs_get_key_pair_addr.
proof.
  proc.    (* replace M.__adrs_get_key_pair_addr by its body *)
  by auto. (* only a simple assignment remains *)
qed.

(* (SHAKE) Correctness: if __adrs_get_key_pair_addr terminates, its result is
   the one of the specification (partial correctness).

   Implementation: M.__adrs_get_key_pair_addr (Jasmin).
   Specification:  getKeyPairAddress (FIPS205_Address). *)
lemma adrs_get_key_pair_addr_correct (_a : adrs) :
  hoare [ M.__adrs_get_key_pair_addr :
       adrs_of adrs = _a
    ==>
       to_uint res = getKeyPairAddress _a ].
proof.
  proc.                                                             (* replace M.__adrs_get_key_pair_addr by its body *)
  auto.                                                             (* the result is adrs.[5] *)
  move=> &hr <-.                                                    (* replace _a by adrs_of adrs *)
  rewrite /adrs_of /getKeyPairAddress /to_list /mkseq -iotaredE /=. (* both sides as lists of the eight words' encodings *)
  rewrite /slice /flatten /=.                                       (* slice as take and drop, flatten as ++ *)
  rewrite !drop_cat !size_toByte4 /= drop0.                         (* bytes 20 .. 23 start with word 5 ... *)
  rewrite take_cat size_toByte4 /= take0 cats0.                     (* ... and are the encoding of word 5 *)
  rewrite toInt_toByte // modz_small //.                            (* toInt undoes toByte, modulo 256^4 ... *)
  by move: (W32.to_uint_cmp adrs{hr}.[5]) => /=.                    (* ... and a word is already below 2^32 *)
qed.

(* (SHAKE) Completeness: __adrs_get_key_pair_addr always terminates, with the
   result of the specification (total correctness:
   adrs_get_key_pair_addr_terminates and adrs_get_key_pair_addr_correct together). *)
lemma adrs_get_key_pair_addr_complete (_a : adrs) :
  phoare [ M.__adrs_get_key_pair_addr :
       adrs_of adrs = _a
    ==>
       to_uint res = getKeyPairAddress _a ] = 1%r.
proof.
  by conseq adrs_get_key_pair_addr_terminates (adrs_get_key_pair_addr_correct _a).
qed.

(* ------------------------------------------------------------------ *)
(* Table 1: ADRS.getTreeIndex() reads the tree index. *)

(* (SHAKE) Termination: __adrs_get_tree_index always terminates. *)
lemma adrs_get_tree_index_terminates : islossless M.__adrs_get_tree_index.
proof.
  proc.    (* replace M.__adrs_get_tree_index by its body *)
  by auto. (* only a simple assignment remains *)
qed.

(* (SHAKE) Correctness: if __adrs_get_tree_index terminates, its result is
   the one of the specification (partial correctness).

   Implementation: M.__adrs_get_tree_index (Jasmin).
   Specification:  getTreeIndex (FIPS205_Address). *)
lemma adrs_get_tree_index_correct (_a : adrs) :
  hoare [ M.__adrs_get_tree_index :
       adrs_of adrs = _a
    ==>
       to_uint res = getTreeIndex _a ].
proof.
  proc.                                                        (* replace M.__adrs_get_tree_index by its body *)
  auto.                                                        (* the result is adrs.[7] *)
  move=> &hr <-.                                               (* replace _a by adrs_of adrs *)
  rewrite /adrs_of /getTreeIndex /to_list /mkseq -iotaredE /=. (* both sides as lists of the eight words' encodings *)
  rewrite /slice /flatten /=.                                  (* slice as take and drop, flatten as ++ *)
  rewrite !drop_cat !size_toByte4 /= drop0 cats0.              (* bytes 28 .. 31 start with word 7 ... *)
  rewrite take_oversize ?size_toByte4 //.                      (* ... and are the encoding of word 7 *)
  rewrite toInt_toByte // modz_small //.                       (* toInt undoes toByte, modulo 256^4 ... *)
  by move: (W32.to_uint_cmp adrs{hr}.[7]) => /=.               (* ... and a word is already below 2^32 *)
qed.

(* (SHAKE) Completeness: __adrs_get_tree_index always terminates, with the
   result of the specification (total correctness: adrs_get_tree_index_terminates
   and adrs_get_tree_index_correct together). *)
lemma adrs_get_tree_index_complete (_a : adrs) :
  phoare [ M.__adrs_get_tree_index :
       adrs_of adrs = _a
    ==>
       to_uint res = getTreeIndex _a ] = 1%r.
proof.
  by conseq adrs_get_tree_index_terminates (adrs_get_tree_index_correct _a).
qed.

(* ------------------------------------------------------------------ *)
(* Section 4.2: ADRS as the 32-byte string the specification hashes: every
   word byte-swapped to big-endian (the specification's ADRS is that byte
   string already). *)

(* (SHAKE) Termination: __adrs_to_bytes always terminates. *)
lemma adrs_to_bytes_terminates : islossless M.__adrs_to_bytes.
proof.
  proc.         (* replace M.__adrs_to_bytes by its body *)
  unroll for 2. (* write out the eight iterations of the loop *)
  by auto.      (* only simple assignments remain *)
qed.

(* (SHAKE) Correctness: if __adrs_to_bytes terminates, its result is the one
   of the specification (partial correctness).

   Implementation: M.__adrs_to_bytes (Jasmin).
   Specification:  none: FIPS205_Address keeps ADRS as its 32 bytes already. *)
lemma adrs_to_bytes_correct (_a : adrs) :
  hoare [ M.__adrs_to_bytes :
       adrs_of adrs = _a
    ==>
       to_list res = _a ].
proof.
  proc.                                          (* replace M.__adrs_to_bytes by its body *)
  unroll for ^while.                             (* write out the eight iterations of the loop *)
  auto.                                          (* compute the final bytes backwards *)
  move=> &hr <-.                                 (* replace _a by adrs_of adrs *)
  do 8! rewrite store32 //=.                     (* each 32-bit store writes the four bytes of its word *)
  rewrite !bswap32_bits8 //=.                    (* the stored words are byte-swapped: their bytes in reverse order *)
  rewrite /adrs_of /to_list /mkseq -iotaredE /=. (* both sides as explicit lists *)
  rewrite !toByte_w32.                           (* each word's toByte encoding is its big-endian bytes *)
  by rewrite !get_setE //= /w32_be /flatten /=.  (* the 32 bytes match one by one *)
qed.

(* (SHAKE) Completeness: __adrs_to_bytes always terminates, with the result
   of the specification (total correctness: adrs_to_bytes_terminates and
   adrs_to_bytes_correct together). *)
lemma adrs_to_bytes_complete (_a : adrs) :
  phoare [ M.__adrs_to_bytes :
       adrs_of adrs = _a
    ==>
       to_list res = _a ] = 1%r.
proof.
  by conseq adrs_to_bytes_terminates (adrs_to_bytes_correct _a).
qed.

(* ------------------------------------------------------------------ *)
(* ADRS copy: the implementation copies an address word by word (four
   64-bit words) where the specification just reuses the value, so the
   copy has the same address as the original. *)

(* (SHAKE) Termination: __adrs_clone always terminates. *)
lemma adrs_clone_terminates : islossless M.__adrs_clone.
proof.
  proc.         (* replace M.__adrs_clone by its body *)
  unroll for 2. (* write out the four 64-bit copies of the loop *)
  by auto.      (* only simple assignments remain *)
qed.

(* (SHAKE) Correctness: if __adrs_clone terminates, its result is the same
   address as its argument (partial correctness).

   Implementation: M.__adrs_clone (Jasmin).
   Specification:  none: the result is the argument address. *)
lemma adrs_clone_correct (_a : adrs) :
  hoare [ M.__adrs_clone :
       adrs_of adrs = _a
    ==>
       adrs_of res = _a ].
proof.
  proc. (* replace M.__adrs_clone by its body *)

  while (0 <= i <= 4 /\ forall j, 0 <= j < 2 * i => adrs_new.[j] = adrs.[j]). (* the copy loop: words below 2i are copied *)

  (* while: code in the copy loop *)
  - auto. move=> &hr [[[hi0 hi4] hprev] hlt] /=.
    rewrite (copy64 adrs{hr} adrs_new{hr} i{hr}). (* one 64-bit copy sets words 2i and 2i + 1 ... *)
    - by done.                                    (* ... as 0 <= i < 4 *)
    - split.
      - by smt().                                 (* the counter stays in range *)
      - move=> j hj.                              (* word j below 2(i + 1) ... *)
        rewrite !get_setE 1,2:/#.                 (* ... as ifs *)
        by smt().                                 (* a new word, or an old one by the invariant *)

  (* while: code before the copy loop *)
  - auto. move=> &hr <- /=. split.
    - by smt().                         (* the invariant holds at entry, with i = 0 *)
    - move=> an i0 hexit [[hi0 hi4] h]. (* at exit, i = 4 ... *)
      congr.                            (* ... so compare the words ... *)
      apply Array8.tP => j hj.
      by smt().                         (* ... all 8 of them are copied *)
qed.

(* (SHAKE) Completeness: __adrs_clone always terminates, with the same
   address as its argument (total correctness: adrs_clone_terminates and
   adrs_clone_correct together). *)
lemma adrs_clone_complete (_a : adrs) :
  phoare [ M.__adrs_clone :
       adrs_of adrs = _a
    ==>
       adrs_of res = _a ] = 1%r.
proof.
  by conseq adrs_clone_terminates (adrs_clone_correct _a).
qed.

end AdrsShakeT.

(* ==================================================================== *)
(* Adrs, for the SHA2 parameter sets with n = 16 (SLH-DSA-SHA2-128s/f). *)
abstract theory AdrsSha2sT.

clone import BaseSha2sT.BaseSha2sT as B.
import R.
import Array_adrsc_fors WArray_adrsc_fors Array_fors_kpad8_bytes
 WArray_fors_kpad8_bytes Array_fors_roots Array_fors_sig WArray_fors_sig
 Array_fors_tree_bytes Array_ht_sig Array_idx_leaf_len Array_idx_tree_len
 Array_md_len Array_mgf1_out256 Array_spx_k Array_spx_m Array_spx_sig
 Array_xmss_sig WArray_xmss_sig Array_xmss_stack_bytes WArray_xmss_stack_bytes
 Array_xmss_tree_bytes WArray_xmss_tree_bytes.

(* ------------------------------------------------------------------ *)
(* ADRS <- toByte(0, 32): the zero address that Algorithms 12, 13, 18, 19
   and 20 start from. *)

(* (SHA2-128) Termination: __adrs_init always terminates. *)
lemma adrs_init_terminates : islossless M.__adrs_init.
proof.
  proc.         (* replace M.__adrs_init by its body *)
  unroll for 2. (* write out the four iterations of the loop *)
  by auto.      (* only simple assignments remain *)
qed.

(* (SHA2-128) Correctness: if __adrs_init terminates, its result is the one
   of the specification (partial correctness).

   Implementation: M.__adrs_init (Jasmin).
   Specification:  toByte (FIPS205_Encoding). *)
lemma adrs_init_correct :
  hoare [ M.__adrs_init :
       true
    ==>
       adrs_of res = toByte 0 32 ].
proof.
  proc.                                               (* replace M.__adrs_init by its body *)
  unroll for 2.                                       (* write out the four iterations of the loop *)
  auto.                                               (* compute the final adrs backwards *)
  move=> &hr _.                                       (* the precondition true is of no use *)
  rewrite (clear64 _ 0) //.                           (* the 64-bit zero write at byte 0 clears words 0 and 1 *)
  rewrite (clear64 _ 8) //.                           (* at byte 8: words 2 and 3 *)
  rewrite (clear64 _ 16) //.                          (* at byte 16: words 4 and 5 *)
  rewrite (clear64 _ 24) //=.                         (* at byte 24: words 6 and 7 *)
  rewrite /adrs_of /to_list /mkseq -iotaredE /=.      (* adrs_of as the list of the eight words' encodings *)
  rewrite !get_setE //=.                              (* every word is now zero, so each encoding is toByte 0 4 *)
  rewrite !toByteE // /be_bytes /mkseq -!iotaredE /=. (* toByte 0 n is n zero bytes, on both sides *)
  by rewrite /flatten /=.                             (* eight times four zero bytes are 32 zero bytes *)
qed.

(* (SHA2-128) Completeness: __adrs_init always terminates, with the result of
   the specification (total correctness: adrs_init_terminates and
   adrs_init_correct together). *)
lemma adrs_init_complete :
  phoare [ M.__adrs_init :
       true
    ==>
       adrs_of res = toByte 0 32 ] = 1%r.
proof.
  by conseq adrs_init_terminates (adrs_init_correct).
qed.

(* ------------------------------------------------------------------ *)
(* Table 1: ADRS.setLayerAddress(l) sets the layer address (bytes 0 to 3,
   word 0). *)

(* (SHA2-128) Termination: __adrs_set_layer_addr always terminates. *)
lemma adrs_set_layer_addr_terminates : islossless M.__adrs_set_layer_addr.
proof.
  proc.    (* replace M.__adrs_set_layer_addr by its body *)
  by auto. (* only a simple assignment remains *)
qed.

(* (SHA2-128) Correctness: if __adrs_set_layer_addr terminates, its result is
   the one of the specification (partial correctness).

   Implementation: M.__adrs_set_layer_addr (Jasmin).
   Specification:  setLayerAddress (FIPS205_Address). *)
lemma adrs_set_layer_addr_correct (_a : adrs) (_l : int) :
  hoare [ M.__adrs_set_layer_addr :
       adrs_of adrs = _a
    /\ to_uint layer = _l
    ==>
       adrs_of res = setLayerAddress _a _l ].
proof.
  proc.                                                            (* replace M.__adrs_set_layer_addr by its body *)
  auto.                                                            (* compute the final adrs backwards: adrs.[0 <- layer] *)
  move=> &hr [<- <-].                                              (* replace _a and _l by what the pre says they are *)
  rewrite /adrs_of /setLayerAddress /to_list /mkseq -iotaredE /=.  (* both sides as lists of the eight words' encodings *)
  rewrite !get_setE //=.                                           (* word 0 is now layer, the other words are unchanged *)
  rewrite /slice /flatten /=.                                      (* slice as take and drop, flatten as ++ *)
  rewrite ?drop0 ?take_cat ?drop_cat ?size_toByte4 /=.             (* slice a 0 0 is empty; slice a 4 32 skips word 0 *)
  by rewrite ?take0 ?drop0 ?take_oversize ?size_cat ?size_toByte4. (* drop the empty slice and keep the whole rest *)
qed.

(* (SHA2-128) Completeness: __adrs_set_layer_addr always terminates, with the
   result of the specification (total correctness: adrs_set_layer_addr_terminates
   and adrs_set_layer_addr_correct together). *)
lemma adrs_set_layer_addr_complete (_a : adrs) (_l : int) :
  phoare [ M.__adrs_set_layer_addr :
       adrs_of adrs = _a
    /\ to_uint layer = _l
    ==>
       adrs_of res = setLayerAddress _a _l ] = 1%r.
proof.
  by conseq adrs_set_layer_addr_terminates (adrs_set_layer_addr_correct _a _l).
qed.

(* ------------------------------------------------------------------ *)
(* Table 1: ADRS.setTreeAddress(t) sets the 12-byte tree address (bytes 4 to
   15, words 1 to 3, most significant word first). *)

(* (SHA2-128) Termination: __adrs_set_tree_addr always terminates. *)
lemma adrs_set_tree_addr_terminates : islossless M.__adrs_set_tree_addr.
proof.
  proc.         (* replace M.__adrs_set_tree_addr by its body *)
  unroll for 2. (* write out the three iterations of the loop *)
  by auto.      (* only simple assignments remain *)
qed.

(* (SHA2-128) Correctness: if __adrs_set_tree_addr terminates, its result is
   the one of the specification (partial correctness).

   Implementation: M.__adrs_set_tree_addr (Jasmin).
   Specification:  setTreeAddress (FIPS205_Address). *)
lemma adrs_set_tree_addr_correct (_a : adrs) (_t : int) :
  hoare [ M.__adrs_set_tree_addr :
       adrs_of adrs = _a
    /\ tree_of tree = _t
    ==>
       adrs_of res = setTreeAddress _a _t ].
proof.
  proc.                                                   (* replace M.__adrs_set_tree_addr by its body *)
  unroll for ^while.                                      (* write out the three iterations of the loop *)
  auto.                                                   (* compute the final adrs backwards *)
  move=> &hr [<- <-].                                     (* replace _a and _t by what the pre says they are *)
  rewrite /setTreeAddress toByte_tree_of.                 (* toByte(t, 12) is the three tree words' encodings *)
  rewrite /adrs_of /to_list /mkseq -iotaredE /=.          (* adrs_of as the list of the eight words' encodings *)
  rewrite !get_setE //=.                                  (* words 1 to 3 are now the tree words, the others unchanged *)
  rewrite /slice /flatten /=.                             (* slice as take and drop, flatten as ++ *)
  rewrite drop0 take_size_cat ?size_toByte4 //.           (* slice a 0 4 is the encoding of word 0 *)
  rewrite !drop_cat !size_toByte4 /=.                     (* slice a 16 32 skips the 16 bytes of words 0 to 3 ... *)
  rewrite drop0 take_oversize ?size_cat ?size_toByte4 //. (* ... and keeps all 16 bytes of words 4 to 7 *)
  by rewrite -!catA.                                      (* the same list, up to the bracketing of ++ *)
qed.

(* (SHA2-128) Completeness: __adrs_set_tree_addr always terminates, with the
   result of the specification (total correctness: adrs_set_tree_addr_terminates
   and adrs_set_tree_addr_correct together). *)
lemma adrs_set_tree_addr_complete (_a : adrs) (_t : int) :
  phoare [ M.__adrs_set_tree_addr :
       adrs_of adrs = _a
    /\ tree_of tree = _t
    ==>
       adrs_of res = setTreeAddress _a _t ] = 1%r.
proof.
  by conseq adrs_set_tree_addr_terminates (adrs_set_tree_addr_correct _a _t).
qed.

(* ------------------------------------------------------------------ *)
(* Table 1: ADRS.setTypeAndClear(Y) sets the type (bytes 16 to 19, word 4)
   and clears the last 12 bytes (words 5 to 7). *)

(* (SHA2-128) Termination: __adrs_set_type_and_clear always terminates. *)
lemma adrs_set_type_and_clear_terminates : islossless M.__adrs_set_type_and_clear.
proof.
  proc.         (* replace M.__adrs_set_type_and_clear by its body *)
  unroll for 2. (* write out the two iterations of the loop *)
  by auto.      (* only simple assignments remain *)
qed.

(* (SHA2-128) Correctness: if __adrs_set_type_and_clear terminates, its
   result is the one of the specification (partial correctness).

   Implementation: M.__adrs_set_type_and_clear (Jasmin).
   Specification:  setTypeAndClear (FIPS205_Address). *)
lemma adrs_set_type_and_clear_correct (_a : adrs) (_y : int) :
  hoare [ M.__adrs_set_type_and_clear :
       adrs_of adrs = _a
    /\ t = _y
    /\ 0 <= _y < W32.modulus
    ==>
       adrs_of res = setTypeAndClear _a _y ].
proof.
  proc.                                                           (* replace M.__adrs_set_type_and_clear by its body *)
  unroll for ^while.                                              (* write out the two iterations of the loop (i = 2, 3) *)
  auto.                                                           (* compute the final adrs backwards *)
  move=> &hr [<- [<- hy]].                                        (* replace _a and _y; hy: 0 <= t < 2^32 *)
  rewrite (clear64 _ 16) //.                                      (* the 64-bit zero write at byte 16 clears words 4 and 5 *)
  rewrite (clear64 _ 24) //=.                                     (* at byte 24: words 6 and 7 *)
  rewrite /adrs_of /setTypeAndClear /to_list /mkseq -iotaredE /=. (* both sides as lists of the eight words' encodings *)
  rewrite !get_setE //=.                                          (* word 4 is the type, words 5 to 7 are zero *)
  rewrite /slice /flatten /=.                                     (* slice as take and drop, flatten as ++ *)
  rewrite drop0 !take_cat !size_toByte4 /= take0 cats0.           (* slice a 0 16 keeps words 0 to 3 *)
  rewrite W32.of_uintK (modz_small t{hr}).                        (* the type fits in a word: to_uint (of_int t) = t ... *)
  - by done.                                                      (* ... as 0 <= t < 2^32 *)
  - rewrite !toByte0 //.                                          (* toByte 0 n is n zero bytes, on both sides *)
    by rewrite !cat_nseq // cats0 -!catA.                         (* three times four zero bytes are twelve *)
qed.

(* (SHA2-128) Completeness: __adrs_set_type_and_clear always terminates, with
   the result of the specification (total correctness:
   adrs_set_type_and_clear_terminates and adrs_set_type_and_clear_correct together). *)
lemma adrs_set_type_and_clear_complete (_a : adrs) (_y : int) :
  phoare [ M.__adrs_set_type_and_clear :
       adrs_of adrs = _a
    /\ t = _y
    /\ 0 <= _y < W32.modulus
    ==>
       adrs_of res = setTypeAndClear _a _y ] = 1%r.
proof.
  by conseq adrs_set_type_and_clear_terminates (adrs_set_type_and_clear_correct _a _y).
qed.

(* ------------------------------------------------------------------ *)
(* Table 1: ADRS.setKeyPairAddress(i) sets the key pair address (bytes 20 to
   23, word 5). *)

(* (SHA2-128) Termination: __adrs_set_key_pair_addr always terminates. *)
lemma adrs_set_key_pair_addr_terminates : islossless M.__adrs_set_key_pair_addr.
proof.
  proc.    (* replace M.__adrs_set_key_pair_addr by its body *)
  by auto. (* only a simple assignment remains *)
qed.

(* (SHA2-128) Correctness: if __adrs_set_key_pair_addr terminates, its result
   is the one of the specification (partial correctness).

   Implementation: M.__adrs_set_key_pair_addr (Jasmin).
   Specification:  setKeyPairAddress (FIPS205_Address). *)
lemma adrs_set_key_pair_addr_correct (_a : adrs) (_i : int) :
  hoare [ M.__adrs_set_key_pair_addr :
       adrs_of adrs = _a
    /\ to_uint keypair = _i
    ==>
       adrs_of res = setKeyPairAddress _a _i ].
proof.
  proc.                                                             (* replace M.__adrs_set_key_pair_addr by its body *)
  auto.                                                             (* compute the final adrs backwards: adrs.[5 <- keypair] *)
  move=> &hr [<- <-].                                               (* replace _a and the index by what the pre says they are *)
  rewrite /adrs_of /setKeyPairAddress /to_list /mkseq -iotaredE /=. (* both sides as lists of the eight words' encodings *)
  rewrite !get_setE //=.                                            (* word 5 is now keypair, the other words are unchanged *)
  rewrite /slice /flatten /=.                                       (* slice as take and drop, flatten as ++ *)
  rewrite ?drop0 ?take_cat ?drop_cat ?size_toByte4 /=.              (* the slices before and after word 5 *)
  rewrite ?take0 ?drop0 ?take_oversize ?size_cat ?size_toByte4 //.  (* drop the empty take/drop and keep the whole rest *)
  by rewrite ?cats0 -?catA.                                         (* the same list, up to [] and the bracketing of ++ *)
qed.

(* (SHA2-128) Completeness: __adrs_set_key_pair_addr always terminates, with
   the result of the specification (total correctness:
   adrs_set_key_pair_addr_terminates and adrs_set_key_pair_addr_correct together). *)
lemma adrs_set_key_pair_addr_complete (_a : adrs) (_i : int) :
  phoare [ M.__adrs_set_key_pair_addr :
       adrs_of adrs = _a
    /\ to_uint keypair = _i
    ==>
       adrs_of res = setKeyPairAddress _a _i ] = 1%r.
proof.
  by conseq adrs_set_key_pair_addr_terminates (adrs_set_key_pair_addr_correct _a _i).
qed.

(* ------------------------------------------------------------------ *)
(* Table 1: ADRS.setTreeHeight(z), that is setChainAddress(z): bytes 24 to
   27, word 6. The implementation's __adrs_set_chain_addr writes the same
   word, but no extracted procedure calls it (the WOTS+ chains set the chain
   address in their x4/x8 lanes), so this lemma covers both. *)

(* (SHA2-128) Termination: __adrs_set_tree_height always terminates. *)
lemma adrs_set_tree_height_terminates : islossless M.__adrs_set_tree_height.
proof.
  proc.    (* replace M.__adrs_set_tree_height by its body *)
  by auto. (* only a simple assignment remains *)
qed.

(* (SHA2-128) Correctness: if __adrs_set_tree_height terminates, its result
   is the one of the specification (partial correctness).

   Implementation: M.__adrs_set_tree_height (Jasmin).
   Specification:  setTreeHeight (FIPS205_Address). *)
lemma adrs_set_tree_height_correct (_a : adrs) (_z : int) :
  hoare [ M.__adrs_set_tree_height :
       adrs_of adrs = _a
    /\ to_uint height = _z
    ==>
       adrs_of res = setTreeHeight _a _z ].
proof.
  proc.                                                            (* replace M.__adrs_set_tree_height by its body *)
  auto.                                                            (* compute the final adrs backwards: adrs.[6 <- height] *)
  move=> &hr [<- <-].                                              (* replace _a and the index by what the pre says they are *)
  rewrite /adrs_of /setChainAddress /to_list /mkseq -iotaredE /=.  (* both sides as lists of the eight words' encodings *)
  rewrite !get_setE //=.                                           (* word 6 is now height, the other words are unchanged *)
  rewrite /slice /flatten /=.                                      (* slice as take and drop, flatten as ++ *)
  rewrite ?drop0 ?take_cat ?drop_cat ?size_toByte4 /=.             (* the slices before and after word 6 *)
  rewrite ?take0 ?drop0 ?take_oversize ?size_cat ?size_toByte4 //. (* drop the empty take/drop and keep the whole rest *)
  by rewrite ?cats0 -?catA.                                        (* the same list, up to [] and the bracketing of ++ *)
qed.

(* (SHA2-128) Completeness: __adrs_set_tree_height always terminates, with
   the result of the specification (total correctness:
   adrs_set_tree_height_terminates and adrs_set_tree_height_correct together). *)
lemma adrs_set_tree_height_complete (_a : adrs) (_z : int) :
  phoare [ M.__adrs_set_tree_height :
       adrs_of adrs = _a
    /\ to_uint height = _z
    ==>
       adrs_of res = setTreeHeight _a _z ] = 1%r.
proof.
  by conseq adrs_set_tree_height_terminates (adrs_set_tree_height_correct _a _z).
qed.

(* ------------------------------------------------------------------ *)
(* Table 1: ADRS.setTreeIndex(i), that is setHashAddress(i): bytes 28 to 31,
   word 7. As for setTreeHeight, this lemma also covers setHashAddress. *)

(* (SHA2-128) Termination: __adrs_set_tree_index always terminates. *)
lemma adrs_set_tree_index_terminates : islossless M.__adrs_set_tree_index.
proof.
  proc.    (* replace M.__adrs_set_tree_index by its body *)
  by auto. (* only a simple assignment remains *)
qed.

(* (SHA2-128) Correctness: if __adrs_set_tree_index terminates, its result is
   the one of the specification (partial correctness).

   Implementation: M.__adrs_set_tree_index (Jasmin).
   Specification:  setTreeIndex (FIPS205_Address). *)
lemma adrs_set_tree_index_correct (_a : adrs) (_i : int) :
  hoare [ M.__adrs_set_tree_index :
       adrs_of adrs = _a
    /\ to_uint treeindex = _i
    ==>
       adrs_of res = setTreeIndex _a _i ].
proof.
  proc.                                                            (* replace M.__adrs_set_tree_index by its body *)
  auto.                                                            (* compute the final adrs backwards: adrs.[7 <- treeindex] *)
  move=> &hr [<- <-].                                              (* replace _a and the index by what the pre says they are *)
  rewrite /adrs_of /setHashAddress /to_list /mkseq -iotaredE /=.   (* both sides as lists of the eight words' encodings *)
  rewrite !get_setE //=.                                           (* word 7 is now treeindex, the other words are unchanged *)
  rewrite /slice /flatten /=.                                      (* slice as take and drop, flatten as ++ *)
  rewrite ?drop0 ?take_cat ?drop_cat ?size_toByte4 /=.             (* the slices before and after word 7 *)
  rewrite ?take0 ?drop0 ?take_oversize ?size_cat ?size_toByte4 //. (* drop the empty take/drop and keep the whole rest *)
  by rewrite ?cats0 -?catA.                                        (* the same list, up to [] and the bracketing of ++ *)
qed.

(* (SHA2-128) Completeness: __adrs_set_tree_index always terminates, with the
   result of the specification (total correctness: adrs_set_tree_index_terminates
   and adrs_set_tree_index_correct together). *)
lemma adrs_set_tree_index_complete (_a : adrs) (_i : int) :
  phoare [ M.__adrs_set_tree_index :
       adrs_of adrs = _a
    /\ to_uint treeindex = _i
    ==>
       adrs_of res = setTreeIndex _a _i ] = 1%r.
proof.
  by conseq adrs_set_tree_index_terminates (adrs_set_tree_index_correct _a _i).
qed.

(* ------------------------------------------------------------------ *)
(* Table 1: ADRS.getKeyPairAddress() reads the key pair address. *)

(* (SHA2-128) Termination: __adrs_get_key_pair_addr always terminates. *)
lemma adrs_get_key_pair_addr_terminates : islossless M.__adrs_get_key_pair_addr.
proof.
  proc.    (* replace M.__adrs_get_key_pair_addr by its body *)
  by auto. (* only a simple assignment remains *)
qed.

(* (SHA2-128) Correctness: if __adrs_get_key_pair_addr terminates, its result
   is the one of the specification (partial correctness).

   Implementation: M.__adrs_get_key_pair_addr (Jasmin).
   Specification:  getKeyPairAddress (FIPS205_Address). *)
lemma adrs_get_key_pair_addr_correct (_a : adrs) :
  hoare [ M.__adrs_get_key_pair_addr :
       adrs_of adrs = _a
    ==>
       to_uint res = getKeyPairAddress _a ].
proof.
  proc.                                                             (* replace M.__adrs_get_key_pair_addr by its body *)
  auto.                                                             (* the result is adrs.[5] *)
  move=> &hr <-.                                                    (* replace _a by adrs_of adrs *)
  rewrite /adrs_of /getKeyPairAddress /to_list /mkseq -iotaredE /=. (* both sides as lists of the eight words' encodings *)
  rewrite /slice /flatten /=.                                       (* slice as take and drop, flatten as ++ *)
  rewrite !drop_cat !size_toByte4 /= drop0.                         (* bytes 20 .. 23 start with word 5 ... *)
  rewrite take_cat size_toByte4 /= take0 cats0.                     (* ... and are the encoding of word 5 *)
  rewrite toInt_toByte // modz_small //.                            (* toInt undoes toByte, modulo 256^4 ... *)
  by move: (W32.to_uint_cmp adrs{hr}.[5]) => /=.                    (* ... and a word is already below 2^32 *)
qed.

(* (SHA2-128) Completeness: __adrs_get_key_pair_addr always terminates, with
   the result of the specification (total correctness:
   adrs_get_key_pair_addr_terminates and adrs_get_key_pair_addr_correct together). *)
lemma adrs_get_key_pair_addr_complete (_a : adrs) :
  phoare [ M.__adrs_get_key_pair_addr :
       adrs_of adrs = _a
    ==>
       to_uint res = getKeyPairAddress _a ] = 1%r.
proof.
  by conseq adrs_get_key_pair_addr_terminates (adrs_get_key_pair_addr_correct _a).
qed.

(* ------------------------------------------------------------------ *)
(* Table 1: ADRS.getTreeIndex() reads the tree index. *)

(* (SHA2-128) Termination: __adrs_get_tree_index always terminates. *)
lemma adrs_get_tree_index_terminates : islossless M.__adrs_get_tree_index.
proof.
  proc.    (* replace M.__adrs_get_tree_index by its body *)
  by auto. (* only a simple assignment remains *)
qed.

(* (SHA2-128) Correctness: if __adrs_get_tree_index terminates, its result is
   the one of the specification (partial correctness).

   Implementation: M.__adrs_get_tree_index (Jasmin).
   Specification:  getTreeIndex (FIPS205_Address). *)
lemma adrs_get_tree_index_correct (_a : adrs) :
  hoare [ M.__adrs_get_tree_index :
       adrs_of adrs = _a
    ==>
       to_uint res = getTreeIndex _a ].
proof.
  proc.                                                        (* replace M.__adrs_get_tree_index by its body *)
  auto.                                                        (* the result is adrs.[7] *)
  move=> &hr <-.                                               (* replace _a by adrs_of adrs *)
  rewrite /adrs_of /getTreeIndex /to_list /mkseq -iotaredE /=. (* both sides as lists of the eight words' encodings *)
  rewrite /slice /flatten /=.                                  (* slice as take and drop, flatten as ++ *)
  rewrite !drop_cat !size_toByte4 /= drop0 cats0.              (* bytes 28 .. 31 start with word 7 ... *)
  rewrite take_oversize ?size_toByte4 //.                      (* ... and are the encoding of word 7 *)
  rewrite toInt_toByte // modz_small //.                       (* toInt undoes toByte, modulo 256^4 ... *)
  by move: (W32.to_uint_cmp adrs{hr}.[7]) => /=.               (* ... and a word is already below 2^32 *)
qed.

(* (SHA2-128) Completeness: __adrs_get_tree_index always terminates, with the
   result of the specification (total correctness: adrs_get_tree_index_terminates
   and adrs_get_tree_index_correct together). *)
lemma adrs_get_tree_index_complete (_a : adrs) :
  phoare [ M.__adrs_get_tree_index :
       adrs_of adrs = _a
    ==>
       to_uint res = getTreeIndex _a ] = 1%r.
proof.
  by conseq adrs_get_tree_index_terminates (adrs_get_tree_index_correct _a).
qed.

(* ------------------------------------------------------------------ *)
(* Section 11.2: ADRS^c, the 22-byte compressed address of the SHA2
   instantiations: layer byte, 8 tree address bytes, type byte, last 12
   bytes. *)

(* (SHA2-128) Termination: __adrs_compress always terminates. *)
lemma adrs_compress_terminates : islossless M.__adrs_compress.
proof.
  proc.    (* replace M.__adrs_compress by its body *)
  by auto. (* only simple assignments remain *)
qed.

(* (SHA2-128) Correctness: if __adrs_compress terminates, its result is the
   one of the specification (partial correctness).

   Implementation: M.__adrs_compress (Jasmin).
   Specification:  compress (FIPS205_Address). *)
lemma adrs_compress_correct (_a : adrs) :
  hoare [ M.__adrs_compress :
       adrs_of adrs = _a
    ==>
       to_list res = compress _a ].
proof.
  proc.                                                     (* replace M.__adrs_compress by its body *)
  auto.                                                     (* compute the final ADRS^c backwards *)
  move=> &hr <-.                                            (* replace _a by adrs_of adrs *)
  rewrite !store32_22 //=.                                  (* each 32-bit store writes the four bytes of its word *)
  rewrite !truncateu8_bits8 !bswap32_bits8 //=.             (* byte stores keep the low byte; stored words are byte-swapped *)
  rewrite /compress /adrs_of /to_list /mkseq -!iotaredE /=. (* both sides as explicit lists ... *)
  rewrite !toByte_w32 /w32_be /flatten /slice /=.           (* ... compress as bytes 3, 8 .. 15, 19, 20 .. 31 *)
  by rewrite /rev /catrev /=.                               (* the big-endian byte order of each word: the bytes match one by one *)
qed.

(* (SHA2-128) Completeness: __adrs_compress always terminates, with the
   result of the specification (total correctness: adrs_compress_terminates and
   adrs_compress_correct together). *)
lemma adrs_compress_complete (_a : adrs) :
  phoare [ M.__adrs_compress :
       adrs_of adrs = _a
    ==>
       to_list res = compress _a ] = 1%r.
proof.
  by conseq adrs_compress_terminates (adrs_compress_correct _a).
qed.

(* ------------------------------------------------------------------ *)
(* ADRS copy: the implementation copies an address word by word (four
   64-bit words) where the specification just reuses the value, so the
   copy has the same address as the original. *)

(* (SHA2-128) Termination: __adrs_clone always terminates. *)
lemma adrs_clone_terminates : islossless M.__adrs_clone.
proof.
  proc.         (* replace M.__adrs_clone by its body *)
  unroll for 2. (* write out the four 64-bit copies of the loop *)
  by auto.      (* only simple assignments remain *)
qed.

(* (SHA2-128) Correctness: if __adrs_clone terminates, its result is the same
   address as its argument (partial correctness).

   Implementation: M.__adrs_clone (Jasmin).
   Specification:  none: the result is the argument address. *)
lemma adrs_clone_correct (_a : adrs) :
  hoare [ M.__adrs_clone :
       adrs_of adrs = _a
    ==>
       adrs_of res = _a ].
proof.
  proc. (* replace M.__adrs_clone by its body *)

  while (0 <= i <= 4 /\ forall j, 0 <= j < 2 * i => adrs_new.[j] = adrs.[j]). (* the copy loop: words below 2i are copied *)

  (* while: code in the copy loop *)
  - auto. move=> &hr [[[hi0 hi4] hprev] hlt] /=.
    rewrite (copy64 adrs{hr} adrs_new{hr} i{hr}). (* one 64-bit copy sets words 2i and 2i + 1 ... *)
    - by done.                                    (* ... as 0 <= i < 4 *)
    - split.
      - by smt().                                 (* the counter stays in range *)
      - move=> j hj.                              (* word j below 2(i + 1) ... *)
        rewrite !get_setE 1,2:/#.                 (* ... as ifs *)
        by smt().                                 (* a new word, or an old one by the invariant *)

  (* while: code before the copy loop *)
  - auto. move=> &hr <- /=. split.
    - by smt().                         (* the invariant holds at entry, with i = 0 *)
    - move=> an i0 hexit [[hi0 hi4] h]. (* at exit, i = 4 ... *)
      congr.                            (* ... so compare the words ... *)
      apply Array8.tP => j hj.
      by smt().                         (* ... all 8 of them are copied *)
qed.

(* (SHA2-128) Completeness: __adrs_clone always terminates, with the same
   address as its argument (total correctness: adrs_clone_terminates and
   adrs_clone_correct together). *)
lemma adrs_clone_complete (_a : adrs) :
  phoare [ M.__adrs_clone :
       adrs_of adrs = _a
    ==>
       adrs_of res = _a ] = 1%r.
proof.
  by conseq adrs_clone_terminates (adrs_clone_correct _a).
qed.

(* ------------------------------------------------------------------ *)
(* Eight compressed addresses at once (SHA2 only: eight SHA-256 states in
   parallel): adrsc_x8 writes the compressed address ADRS^c of adrs into
   all eight lanes, adrsc_x8_set_tree_index gives lane j the tree index
   first + j, adrsc_x8_set_chain_addr gives lane j the chain address
   8 batch + j, and adrsc_x8_set_hash_addr writes one hash address into all
   eight lanes. *)

(* (SHA2-128) Termination: __adrsc_x8 always terminates. *)
lemma adrsc_x8_terminates : islossless M.__adrsc_x8.
proof.
  proc.                          (* replace M.__adrsc_x8 by its body *)
  unroll for 8. wp.              (* write out the copies into lanes 1 .. 7 *)
  call adrs_compress_terminates. (* ADRS: adrs_compress (lane 0) always terminates *)
  by auto.                       (* only simple assignments remain *)
qed.

(* (SHA2-128) Termination: __adrsc_x8_set_tree_index always terminates. *)
lemma adrsc_x8_set_tree_index_terminates : islossless M.__adrsc_x8_set_tree_index.
proof.
  proc.         (* replace M.__adrsc_x8_set_tree_index by its body *)
  unroll for 2. (* write out the tree indices of the eight lanes *)
  by auto.      (* only simple assignments remain *)
qed.

(* (SHA2-128) Termination: __adrsc_x8_set_chain_addr always terminates. *)
lemma adrsc_x8_set_chain_addr_terminates : islossless M.__adrsc_x8_set_chain_addr.
proof.
  proc.         (* replace M.__adrsc_x8_set_chain_addr by its body *)
  unroll for 4. (* write out the chain addresses of the eight lanes *)
  by auto.      (* only simple assignments remain *)
qed.

(* (SHA2-128) Termination: __adrsc_x8_set_hash_addr always terminates. *)
lemma adrsc_x8_set_hash_addr_terminates : islossless M.__adrsc_x8_set_hash_addr.
proof.
  proc.         (* replace M.__adrsc_x8_set_hash_addr by its body *)
  unroll for 4. (* write out the hash address into the eight lanes *)
  by auto.      (* only simple assignments remain *)
qed.

(* (SHA2-128) Termination: __adrsc_x8_set_keypair_addr always terminates. *)
lemma adrsc_x8_set_keypair_addr_terminates : islossless M.__adrsc_x8_set_keypair_addr.
proof.
  proc.         (* replace M.__adrsc_x8_set_keypair_addr by its body *)
  unroll for 2. (* write out the key pair addresses of the eight lanes *)
  by auto.      (* only simple assignments remain *)
qed.

(* (SHA2-128) Termination: __adrsc_x8_set_same_chain_addr always terminates. *)
lemma adrsc_x8_set_same_chain_addr_terminates : islossless M.__adrsc_x8_set_same_chain_addr.
proof.
  proc.         (* replace M.__adrsc_x8_set_same_chain_addr by its body *)
  unroll for 4. (* write out the chain address into the eight lanes *)
  by auto.      (* only simple assignments remain *)
qed.

end AdrsSha2sT.

(* ==================================================================== *)
(* Adrs, for the SHA2 parameter sets with n = 24 and 32 (SLH-DSA-
   SHA2-192s/f, -256s/f). *)
abstract theory AdrsSha2lT.

clone import BaseSha2lT.BaseSha2lT as B.
import R.
import Array_adrsc_2n WArray_adrsc_2n Array_adrsc_fors WArray_adrsc_fors
 Array_adrsc_n WArray_adrsc_n Array_adrsc_wots WArray_adrsc_wots
 Array_fors_kpad_bytes WArray_fors_kpad_bytes Array_fors_roots Array_fors_sig
 WArray_fors_sig Array_fors_tree_bytes Array_hmac512_bytes
 WArray_hmac512_bytes Array_ht_sig Array_idx_leaf_len Array_idx_tree_len
 Array_lanes2_bytes WArray_lanes2_bytes Array_md_len Array_mgf1_seed512
 Array_seeds_bytes Array_sk_bytes WArray_sk_bytes Array_spx_k Array_spx_len
 Array_spx_len1 Array_spx_m Array_spx_n WArray_spx_n Array_spx_sig
 Array_wots_lanes Array_wots_lanes8_bytes WArray_wots_lanes8_bytes
 Array_wots_lanes_bytes WArray_wots_lanes_bytes Array_wots_sig WArray_wots_sig
 Array_wots_sig8 WArray_wots_sig8 Array_xmss_sig WArray_xmss_sig
 Array_xmss_stack_bytes WArray_xmss_stack_bytes Array_xmss_tree_bytes
 WArray_xmss_tree_bytes.

(* ------------------------------------------------------------------ *)
(* ADRS <- toByte(0, 32): the zero address that Algorithms 12, 13, 18, 19
   and 20 start from. *)

(* (SHA2-192/256) Termination: __adrs_init always terminates. *)
lemma adrs_init_terminates : islossless M.__adrs_init.
proof.
  proc.         (* replace M.__adrs_init by its body *)
  unroll for 2. (* write out the four iterations of the loop *)
  by auto.      (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Correctness: if __adrs_init terminates, its result is the
   one of the specification (partial correctness).

   Implementation: M.__adrs_init (Jasmin).
   Specification:  toByte (FIPS205_Encoding). *)
lemma adrs_init_correct :
  hoare [ M.__adrs_init :
       true
    ==>
       adrs_of res = toByte 0 32 ].
proof.
  proc.                                               (* replace M.__adrs_init by its body *)
  unroll for 2.                                       (* write out the four iterations of the loop *)
  auto.                                               (* compute the final adrs backwards *)
  move=> &hr _.                                       (* the precondition true is of no use *)
  rewrite (clear64 _ 0) //.                           (* the 64-bit zero write at byte 0 clears words 0 and 1 *)
  rewrite (clear64 _ 8) //.                           (* at byte 8: words 2 and 3 *)
  rewrite (clear64 _ 16) //.                          (* at byte 16: words 4 and 5 *)
  rewrite (clear64 _ 24) //=.                         (* at byte 24: words 6 and 7 *)
  rewrite /adrs_of /to_list /mkseq -iotaredE /=.      (* adrs_of as the list of the eight words' encodings *)
  rewrite !get_setE //=.                              (* every word is now zero, so each encoding is toByte 0 4 *)
  rewrite !toByteE // /be_bytes /mkseq -!iotaredE /=. (* toByte 0 n is n zero bytes, on both sides *)
  by rewrite /flatten /=.                             (* eight times four zero bytes are 32 zero bytes *)
qed.

(* (SHA2-192/256) Completeness: __adrs_init always terminates, with the
   result of the specification (total correctness: adrs_init_terminates and
   adrs_init_correct together). *)
lemma adrs_init_complete :
  phoare [ M.__adrs_init :
       true
    ==>
       adrs_of res = toByte 0 32 ] = 1%r.
proof.
  by conseq adrs_init_terminates (adrs_init_correct).
qed.

(* ------------------------------------------------------------------ *)
(* Table 1: ADRS.setLayerAddress(l) sets the layer address (bytes 0 to 3,
   word 0). *)

(* (SHA2-192/256) Termination: __adrs_set_layer_addr always terminates. *)
lemma adrs_set_layer_addr_terminates : islossless M.__adrs_set_layer_addr.
proof.
  proc.    (* replace M.__adrs_set_layer_addr by its body *)
  by auto. (* only a simple assignment remains *)
qed.

(* (SHA2-192/256) Correctness: if __adrs_set_layer_addr terminates, its
   result is the one of the specification (partial correctness).

   Implementation: M.__adrs_set_layer_addr (Jasmin).
   Specification:  setLayerAddress (FIPS205_Address). *)
lemma adrs_set_layer_addr_correct (_a : adrs) (_l : int) :
  hoare [ M.__adrs_set_layer_addr :
       adrs_of adrs = _a
    /\ to_uint layer = _l
    ==>
       adrs_of res = setLayerAddress _a _l ].
proof.
  proc.                                                            (* replace M.__adrs_set_layer_addr by its body *)
  auto.                                                            (* compute the final adrs backwards: adrs.[0 <- layer] *)
  move=> &hr [<- <-].                                              (* replace _a and _l by what the pre says they are *)
  rewrite /adrs_of /setLayerAddress /to_list /mkseq -iotaredE /=.  (* both sides as lists of the eight words' encodings *)
  rewrite !get_setE //=.                                           (* word 0 is now layer, the other words are unchanged *)
  rewrite /slice /flatten /=.                                      (* slice as take and drop, flatten as ++ *)
  rewrite ?drop0 ?take_cat ?drop_cat ?size_toByte4 /=.             (* slice a 0 0 is empty; slice a 4 32 skips word 0 *)
  by rewrite ?take0 ?drop0 ?take_oversize ?size_cat ?size_toByte4. (* drop the empty slice and keep the whole rest *)
qed.

(* (SHA2-192/256) Completeness: __adrs_set_layer_addr always terminates, with
   the result of the specification (total correctness:
   adrs_set_layer_addr_terminates and adrs_set_layer_addr_correct together). *)
lemma adrs_set_layer_addr_complete (_a : adrs) (_l : int) :
  phoare [ M.__adrs_set_layer_addr :
       adrs_of adrs = _a
    /\ to_uint layer = _l
    ==>
       adrs_of res = setLayerAddress _a _l ] = 1%r.
proof.
  by conseq adrs_set_layer_addr_terminates (adrs_set_layer_addr_correct _a _l).
qed.

(* ------------------------------------------------------------------ *)
(* Table 1: ADRS.setTreeAddress(t) sets the 12-byte tree address (bytes 4 to
   15, words 1 to 3, most significant word first). *)

(* (SHA2-192/256) Termination: __adrs_set_tree_addr always terminates. *)
lemma adrs_set_tree_addr_terminates : islossless M.__adrs_set_tree_addr.
proof.
  proc.         (* replace M.__adrs_set_tree_addr by its body *)
  unroll for 2. (* write out the three iterations of the loop *)
  by auto.      (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Correctness: if __adrs_set_tree_addr terminates, its result
   is the one of the specification (partial correctness).

   Implementation: M.__adrs_set_tree_addr (Jasmin).
   Specification:  setTreeAddress (FIPS205_Address). *)
lemma adrs_set_tree_addr_correct (_a : adrs) (_t : int) :
  hoare [ M.__adrs_set_tree_addr :
       adrs_of adrs = _a
    /\ tree_of tree = _t
    ==>
       adrs_of res = setTreeAddress _a _t ].
proof.
  proc.                                                   (* replace M.__adrs_set_tree_addr by its body *)
  unroll for ^while.                                      (* write out the three iterations of the loop *)
  auto.                                                   (* compute the final adrs backwards *)
  move=> &hr [<- <-].                                     (* replace _a and _t by what the pre says they are *)
  rewrite /setTreeAddress toByte_tree_of.                 (* toByte(t, 12) is the three tree words' encodings *)
  rewrite /adrs_of /to_list /mkseq -iotaredE /=.          (* adrs_of as the list of the eight words' encodings *)
  rewrite !get_setE //=.                                  (* words 1 to 3 are now the tree words, the others unchanged *)
  rewrite /slice /flatten /=.                             (* slice as take and drop, flatten as ++ *)
  rewrite drop0 take_size_cat ?size_toByte4 //.           (* slice a 0 4 is the encoding of word 0 *)
  rewrite !drop_cat !size_toByte4 /=.                     (* slice a 16 32 skips the 16 bytes of words 0 to 3 ... *)
  rewrite drop0 take_oversize ?size_cat ?size_toByte4 //. (* ... and keeps all 16 bytes of words 4 to 7 *)
  by rewrite -!catA.                                      (* the same list, up to the bracketing of ++ *)
qed.

(* (SHA2-192/256) Completeness: __adrs_set_tree_addr always terminates, with
   the result of the specification (total correctness:
   adrs_set_tree_addr_terminates and adrs_set_tree_addr_correct together). *)
lemma adrs_set_tree_addr_complete (_a : adrs) (_t : int) :
  phoare [ M.__adrs_set_tree_addr :
       adrs_of adrs = _a
    /\ tree_of tree = _t
    ==>
       adrs_of res = setTreeAddress _a _t ] = 1%r.
proof.
  by conseq adrs_set_tree_addr_terminates (adrs_set_tree_addr_correct _a _t).
qed.

(* ------------------------------------------------------------------ *)
(* Table 1: ADRS.setTypeAndClear(Y) sets the type (bytes 16 to 19, word 4)
   and clears the last 12 bytes (words 5 to 7). *)

(* (SHA2-192/256) Termination: __adrs_set_type_and_clear always terminates. *)
lemma adrs_set_type_and_clear_terminates : islossless M.__adrs_set_type_and_clear.
proof.
  proc.         (* replace M.__adrs_set_type_and_clear by its body *)
  unroll for 2. (* write out the two iterations of the loop *)
  by auto.      (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Correctness: if __adrs_set_type_and_clear terminates, its
   result is the one of the specification (partial correctness).

   Implementation: M.__adrs_set_type_and_clear (Jasmin).
   Specification:  setTypeAndClear (FIPS205_Address). *)
lemma adrs_set_type_and_clear_correct (_a : adrs) (_y : int) :
  hoare [ M.__adrs_set_type_and_clear :
       adrs_of adrs = _a
    /\ t = _y
    /\ 0 <= _y < W32.modulus
    ==>
       adrs_of res = setTypeAndClear _a _y ].
proof.
  proc.                                                           (* replace M.__adrs_set_type_and_clear by its body *)
  unroll for ^while.                                              (* write out the two iterations of the loop (i = 2, 3) *)
  auto.                                                           (* compute the final adrs backwards *)
  move=> &hr [<- [<- hy]].                                        (* replace _a and _y; hy: 0 <= t < 2^32 *)
  rewrite (clear64 _ 16) //.                                      (* the 64-bit zero write at byte 16 clears words 4 and 5 *)
  rewrite (clear64 _ 24) //=.                                     (* at byte 24: words 6 and 7 *)
  rewrite /adrs_of /setTypeAndClear /to_list /mkseq -iotaredE /=. (* both sides as lists of the eight words' encodings *)
  rewrite !get_setE //=.                                          (* word 4 is the type, words 5 to 7 are zero *)
  rewrite /slice /flatten /=.                                     (* slice as take and drop, flatten as ++ *)
  rewrite drop0 !take_cat !size_toByte4 /= take0 cats0.           (* slice a 0 16 keeps words 0 to 3 *)
  rewrite W32.of_uintK (modz_small t{hr}).                        (* the type fits in a word: to_uint (of_int t) = t ... *)
  - by done.                                                      (* ... as 0 <= t < 2^32 *)
  - rewrite !toByte0 //.                                          (* toByte 0 n is n zero bytes, on both sides *)
    by rewrite !cat_nseq // cats0 -!catA.                         (* three times four zero bytes are twelve *)
qed.

(* (SHA2-192/256) Completeness: __adrs_set_type_and_clear always terminates,
   with the result of the specification (total correctness:
   adrs_set_type_and_clear_terminates and adrs_set_type_and_clear_correct together). *)
lemma adrs_set_type_and_clear_complete (_a : adrs) (_y : int) :
  phoare [ M.__adrs_set_type_and_clear :
       adrs_of adrs = _a
    /\ t = _y
    /\ 0 <= _y < W32.modulus
    ==>
       adrs_of res = setTypeAndClear _a _y ] = 1%r.
proof.
  by conseq adrs_set_type_and_clear_terminates (adrs_set_type_and_clear_correct _a _y).
qed.

(* ------------------------------------------------------------------ *)
(* Table 1: ADRS.setKeyPairAddress(i) sets the key pair address (bytes 20 to
   23, word 5). *)

(* (SHA2-192/256) Termination: __adrs_set_key_pair_addr always terminates. *)
lemma adrs_set_key_pair_addr_terminates : islossless M.__adrs_set_key_pair_addr.
proof.
  proc.    (* replace M.__adrs_set_key_pair_addr by its body *)
  by auto. (* only a simple assignment remains *)
qed.

(* (SHA2-192/256) Correctness: if __adrs_set_key_pair_addr terminates, its
   result is the one of the specification (partial correctness).

   Implementation: M.__adrs_set_key_pair_addr (Jasmin).
   Specification:  setKeyPairAddress (FIPS205_Address). *)
lemma adrs_set_key_pair_addr_correct (_a : adrs) (_i : int) :
  hoare [ M.__adrs_set_key_pair_addr :
       adrs_of adrs = _a
    /\ to_uint keypair = _i
    ==>
       adrs_of res = setKeyPairAddress _a _i ].
proof.
  proc.                                                             (* replace M.__adrs_set_key_pair_addr by its body *)
  auto.                                                             (* compute the final adrs backwards: adrs.[5 <- keypair] *)
  move=> &hr [<- <-].                                               (* replace _a and the index by what the pre says they are *)
  rewrite /adrs_of /setKeyPairAddress /to_list /mkseq -iotaredE /=. (* both sides as lists of the eight words' encodings *)
  rewrite !get_setE //=.                                            (* word 5 is now keypair, the other words are unchanged *)
  rewrite /slice /flatten /=.                                       (* slice as take and drop, flatten as ++ *)
  rewrite ?drop0 ?take_cat ?drop_cat ?size_toByte4 /=.              (* the slices before and after word 5 *)
  rewrite ?take0 ?drop0 ?take_oversize ?size_cat ?size_toByte4 //.  (* drop the empty take/drop and keep the whole rest *)
  by rewrite ?cats0 -?catA.                                         (* the same list, up to [] and the bracketing of ++ *)
qed.

(* (SHA2-192/256) Completeness: __adrs_set_key_pair_addr always terminates,
   with the result of the specification (total correctness:
   adrs_set_key_pair_addr_terminates and adrs_set_key_pair_addr_correct together). *)
lemma adrs_set_key_pair_addr_complete (_a : adrs) (_i : int) :
  phoare [ M.__adrs_set_key_pair_addr :
       adrs_of adrs = _a
    /\ to_uint keypair = _i
    ==>
       adrs_of res = setKeyPairAddress _a _i ] = 1%r.
proof.
  by conseq adrs_set_key_pair_addr_terminates (adrs_set_key_pair_addr_correct _a _i).
qed.

(* ------------------------------------------------------------------ *)
(* Table 1: ADRS.setTreeHeight(z), that is setChainAddress(z): bytes 24 to
   27, word 6. The implementation's __adrs_set_chain_addr writes the same
   word, but no extracted procedure calls it (the WOTS+ chains set the chain
   address in their x4/x8 lanes), so this lemma covers both. *)

(* (SHA2-192/256) Termination: __adrs_set_tree_height always terminates. *)
lemma adrs_set_tree_height_terminates : islossless M.__adrs_set_tree_height.
proof.
  proc.    (* replace M.__adrs_set_tree_height by its body *)
  by auto. (* only a simple assignment remains *)
qed.

(* (SHA2-192/256) Correctness: if __adrs_set_tree_height terminates, its
   result is the one of the specification (partial correctness).

   Implementation: M.__adrs_set_tree_height (Jasmin).
   Specification:  setTreeHeight (FIPS205_Address). *)
lemma adrs_set_tree_height_correct (_a : adrs) (_z : int) :
  hoare [ M.__adrs_set_tree_height :
       adrs_of adrs = _a
    /\ to_uint height = _z
    ==>
       adrs_of res = setTreeHeight _a _z ].
proof.
  proc.                                                            (* replace M.__adrs_set_tree_height by its body *)
  auto.                                                            (* compute the final adrs backwards: adrs.[6 <- height] *)
  move=> &hr [<- <-].                                              (* replace _a and the index by what the pre says they are *)
  rewrite /adrs_of /setChainAddress /to_list /mkseq -iotaredE /=.  (* both sides as lists of the eight words' encodings *)
  rewrite !get_setE //=.                                           (* word 6 is now height, the other words are unchanged *)
  rewrite /slice /flatten /=.                                      (* slice as take and drop, flatten as ++ *)
  rewrite ?drop0 ?take_cat ?drop_cat ?size_toByte4 /=.             (* the slices before and after word 6 *)
  rewrite ?take0 ?drop0 ?take_oversize ?size_cat ?size_toByte4 //. (* drop the empty take/drop and keep the whole rest *)
  by rewrite ?cats0 -?catA.                                        (* the same list, up to [] and the bracketing of ++ *)
qed.

(* (SHA2-192/256) Completeness: __adrs_set_tree_height always terminates,
   with the result of the specification (total correctness:
   adrs_set_tree_height_terminates and adrs_set_tree_height_correct together). *)
lemma adrs_set_tree_height_complete (_a : adrs) (_z : int) :
  phoare [ M.__adrs_set_tree_height :
       adrs_of adrs = _a
    /\ to_uint height = _z
    ==>
       adrs_of res = setTreeHeight _a _z ] = 1%r.
proof.
  by conseq adrs_set_tree_height_terminates (adrs_set_tree_height_correct _a _z).
qed.

(* ------------------------------------------------------------------ *)
(* Table 1: ADRS.setTreeIndex(i), that is setHashAddress(i): bytes 28 to 31,
   word 7. As for setTreeHeight, this lemma also covers setHashAddress. *)

(* (SHA2-192/256) Termination: __adrs_set_tree_index always terminates. *)
lemma adrs_set_tree_index_terminates : islossless M.__adrs_set_tree_index.
proof.
  proc.    (* replace M.__adrs_set_tree_index by its body *)
  by auto. (* only a simple assignment remains *)
qed.

(* (SHA2-192/256) Correctness: if __adrs_set_tree_index terminates, its
   result is the one of the specification (partial correctness).

   Implementation: M.__adrs_set_tree_index (Jasmin).
   Specification:  setTreeIndex (FIPS205_Address). *)
lemma adrs_set_tree_index_correct (_a : adrs) (_i : int) :
  hoare [ M.__adrs_set_tree_index :
       adrs_of adrs = _a
    /\ to_uint treeindex = _i
    ==>
       adrs_of res = setTreeIndex _a _i ].
proof.
  proc.                                                            (* replace M.__adrs_set_tree_index by its body *)
  auto.                                                            (* compute the final adrs backwards: adrs.[7 <- treeindex] *)
  move=> &hr [<- <-].                                              (* replace _a and the index by what the pre says they are *)
  rewrite /adrs_of /setHashAddress /to_list /mkseq -iotaredE /=.   (* both sides as lists of the eight words' encodings *)
  rewrite !get_setE //=.                                           (* word 7 is now treeindex, the other words are unchanged *)
  rewrite /slice /flatten /=.                                      (* slice as take and drop, flatten as ++ *)
  rewrite ?drop0 ?take_cat ?drop_cat ?size_toByte4 /=.             (* the slices before and after word 7 *)
  rewrite ?take0 ?drop0 ?take_oversize ?size_cat ?size_toByte4 //. (* drop the empty take/drop and keep the whole rest *)
  by rewrite ?cats0 -?catA.                                        (* the same list, up to [] and the bracketing of ++ *)
qed.

(* (SHA2-192/256) Completeness: __adrs_set_tree_index always terminates, with
   the result of the specification (total correctness:
   adrs_set_tree_index_terminates and adrs_set_tree_index_correct together). *)
lemma adrs_set_tree_index_complete (_a : adrs) (_i : int) :
  phoare [ M.__adrs_set_tree_index :
       adrs_of adrs = _a
    /\ to_uint treeindex = _i
    ==>
       adrs_of res = setTreeIndex _a _i ] = 1%r.
proof.
  by conseq adrs_set_tree_index_terminates (adrs_set_tree_index_correct _a _i).
qed.

(* ------------------------------------------------------------------ *)
(* Table 1: ADRS.getKeyPairAddress() reads the key pair address. *)

(* (SHA2-192/256) Termination: __adrs_get_key_pair_addr always terminates. *)
lemma adrs_get_key_pair_addr_terminates : islossless M.__adrs_get_key_pair_addr.
proof.
  proc.    (* replace M.__adrs_get_key_pair_addr by its body *)
  by auto. (* only a simple assignment remains *)
qed.

(* (SHA2-192/256) Correctness: if __adrs_get_key_pair_addr terminates, its
   result is the one of the specification (partial correctness).

   Implementation: M.__adrs_get_key_pair_addr (Jasmin).
   Specification:  getKeyPairAddress (FIPS205_Address). *)
lemma adrs_get_key_pair_addr_correct (_a : adrs) :
  hoare [ M.__adrs_get_key_pair_addr :
       adrs_of adrs = _a
    ==>
       to_uint res = getKeyPairAddress _a ].
proof.
  proc.                                                             (* replace M.__adrs_get_key_pair_addr by its body *)
  auto.                                                             (* the result is adrs.[5] *)
  move=> &hr <-.                                                    (* replace _a by adrs_of adrs *)
  rewrite /adrs_of /getKeyPairAddress /to_list /mkseq -iotaredE /=. (* both sides as lists of the eight words' encodings *)
  rewrite /slice /flatten /=.                                       (* slice as take and drop, flatten as ++ *)
  rewrite !drop_cat !size_toByte4 /= drop0.                         (* bytes 20 .. 23 start with word 5 ... *)
  rewrite take_cat size_toByte4 /= take0 cats0.                     (* ... and are the encoding of word 5 *)
  rewrite toInt_toByte // modz_small //.                            (* toInt undoes toByte, modulo 256^4 ... *)
  by move: (W32.to_uint_cmp adrs{hr}.[5]) => /= /#.                 (* ... and a word is already below 2^32 *)
qed.

(* (SHA2-192/256) Completeness: __adrs_get_key_pair_addr always terminates,
   with the result of the specification (total correctness:
   adrs_get_key_pair_addr_terminates and adrs_get_key_pair_addr_correct together). *)
lemma adrs_get_key_pair_addr_complete (_a : adrs) :
  phoare [ M.__adrs_get_key_pair_addr :
       adrs_of adrs = _a
    ==>
       to_uint res = getKeyPairAddress _a ] = 1%r.
proof.
  by conseq adrs_get_key_pair_addr_terminates (adrs_get_key_pair_addr_correct _a).
qed.

(* ------------------------------------------------------------------ *)
(* Table 1: ADRS.getTreeIndex() reads the tree index. *)

(* (SHA2-192/256) Termination: __adrs_get_tree_index always terminates. *)
lemma adrs_get_tree_index_terminates : islossless M.__adrs_get_tree_index.
proof.
  proc.    (* replace M.__adrs_get_tree_index by its body *)
  by auto. (* only a simple assignment remains *)
qed.

(* (SHA2-192/256) Correctness: if __adrs_get_tree_index terminates, its
   result is the one of the specification (partial correctness).

   Implementation: M.__adrs_get_tree_index (Jasmin).
   Specification:  getTreeIndex (FIPS205_Address). *)
lemma adrs_get_tree_index_correct (_a : adrs) :
  hoare [ M.__adrs_get_tree_index :
       adrs_of adrs = _a
    ==>
       to_uint res = getTreeIndex _a ].
proof.
  proc.                                                        (* replace M.__adrs_get_tree_index by its body *)
  auto.                                                        (* the result is adrs.[7] *)
  move=> &hr <-.                                               (* replace _a by adrs_of adrs *)
  rewrite /adrs_of /getTreeIndex /to_list /mkseq -iotaredE /=. (* both sides as lists of the eight words' encodings *)
  rewrite /slice /flatten /=.                                  (* slice as take and drop, flatten as ++ *)
  rewrite !drop_cat !size_toByte4 /= drop0 cats0.              (* bytes 28 .. 31 start with word 7 ... *)
  rewrite take_oversize ?size_toByte4 //.                      (* ... and are the encoding of word 7 *)
  rewrite toInt_toByte // modz_small //.                       (* toInt undoes toByte, modulo 256^4 ... *)
  by move: (W32.to_uint_cmp adrs{hr}.[7]) => /= /#.            (* ... and a word is already below 2^32 *)
qed.

(* (SHA2-192/256) Completeness: __adrs_get_tree_index always terminates, with
   the result of the specification (total correctness:
   adrs_get_tree_index_terminates and adrs_get_tree_index_correct together). *)
lemma adrs_get_tree_index_complete (_a : adrs) :
  phoare [ M.__adrs_get_tree_index :
       adrs_of adrs = _a
    ==>
       to_uint res = getTreeIndex _a ] = 1%r.
proof.
  by conseq adrs_get_tree_index_terminates (adrs_get_tree_index_correct _a).
qed.

(* ------------------------------------------------------------------ *)
(* Section 11.2: ADRS^c, the 22-byte compressed address of the SHA2
   instantiations: layer byte, 8 tree address bytes, type byte, last 12
   bytes. *)

(* (SHA2-192/256) Termination: __adrs_compress always terminates. *)
lemma adrs_compress_terminates : islossless M.__adrs_compress.
proof.
  proc.    (* replace M.__adrs_compress by its body *)
  by auto. (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Correctness: if __adrs_compress terminates, its result is
   the one of the specification (partial correctness).

   Implementation: M.__adrs_compress (Jasmin).
   Specification:  compress (FIPS205_Address). *)
lemma adrs_compress_correct (_a : adrs) :
  hoare [ M.__adrs_compress :
       adrs_of adrs = _a
    ==>
       to_list res = compress _a ].
proof.
  proc.                                                     (* replace M.__adrs_compress by its body *)
  auto.                                                     (* compute the final ADRS^c backwards *)
  move=> &hr <-.                                            (* replace _a by adrs_of adrs *)
  rewrite !store32_22 //=.                                  (* each 32-bit store writes the four bytes of its word *)
  rewrite !truncateu8_bits8 !bswap32_bits8 //=.             (* byte stores keep the low byte; stored words are byte-swapped *)
  rewrite /compress /adrs_of /to_list /mkseq -!iotaredE /=. (* both sides as explicit lists ... *)
  rewrite !toByte_w32 /w32_be /flatten /slice /=.           (* ... compress as bytes 3, 8 .. 15, 19, 20 .. 31 *)
  by rewrite /rev /catrev /=.                               (* the big-endian byte order of each word: the bytes match one by one *)
qed.

(* (SHA2-192/256) Completeness: __adrs_compress always terminates, with the
   result of the specification (total correctness: adrs_compress_terminates and
   adrs_compress_correct together). *)
lemma adrs_compress_complete (_a : adrs) :
  phoare [ M.__adrs_compress :
       adrs_of adrs = _a
    ==>
       to_list res = compress _a ] = 1%r.
proof.
  by conseq adrs_compress_terminates (adrs_compress_correct _a).
qed.

(* ------------------------------------------------------------------ *)
(* ADRS copy: the implementation copies an address word by word (four
   64-bit words) where the specification just reuses the value, so the
   copy has the same address as the original. *)

(* (SHA2-192/256) Termination: __adrs_clone always terminates. *)
lemma adrs_clone_terminates : islossless M.__adrs_clone.
proof.
  proc.         (* replace M.__adrs_clone by its body *)
  unroll for 2. (* write out the four 64-bit copies of the loop *)
  by auto.      (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Correctness: if __adrs_clone terminates, its result is the same
   address as its argument (partial correctness).

   Implementation: M.__adrs_clone (Jasmin).
   Specification:  none: the result is the argument address. *)
lemma adrs_clone_correct (_a : adrs) :
  hoare [ M.__adrs_clone :
       adrs_of adrs = _a
    ==>
       adrs_of res = _a ].
proof.
  proc. (* replace M.__adrs_clone by its body *)

  while (0 <= i <= 4 /\ forall j, 0 <= j < 2 * i => adrs_new.[j] = adrs.[j]). (* the copy loop: words below 2i are copied *)

  (* while: code in the copy loop *)
  - auto. move=> &hr [[[hi0 hi4] hprev] hlt] /=.
    rewrite (copy64 adrs{hr} adrs_new{hr} i{hr}). (* one 64-bit copy sets words 2i and 2i + 1 ... *)
    - by done.                                    (* ... as 0 <= i < 4 *)
    - split.
      - by smt().                                 (* the counter stays in range *)
      - move=> j hj.                              (* word j below 2(i + 1) ... *)
        rewrite !get_setE 1,2:/#.                 (* ... as ifs *)
        by smt().                                 (* a new word, or an old one by the invariant *)

  (* while: code before the copy loop *)
  - auto. move=> &hr <- /=. split.
    - by smt().                         (* the invariant holds at entry, with i = 0 *)
    - move=> an i0 hexit [[hi0 hi4] h]. (* at exit, i = 4 ... *)
      congr.                            (* ... so compare the words ... *)
      apply Array8.tP => j hj.
      by smt().                         (* ... all 8 of them are copied *)
qed.

(* (SHA2-192/256) Completeness: __adrs_clone always terminates, with the same
   address as its argument (total correctness: adrs_clone_terminates and
   adrs_clone_correct together). *)
lemma adrs_clone_complete (_a : adrs) :
  phoare [ M.__adrs_clone :
       adrs_of adrs = _a
    ==>
       adrs_of res = _a ] = 1%r.
proof.
  by conseq adrs_clone_terminates (adrs_clone_correct _a).
qed.

(* ------------------------------------------------------------------ *)
(* Eight compressed addresses at once (SHA2 only: eight SHA-256 states in
   parallel): adrsc_x8 writes the compressed address ADRS^c of adrs into
   all eight lanes, adrsc_x8_set_tree_index gives lane j the tree index
   first + j, adrsc_x8_set_chain_addr gives lane j the chain address
   8 batch + j, and adrsc_x8_set_hash_addr writes one hash address into all
   eight lanes. *)

(* (SHA2-192/256) Termination: __adrsc_x8 always terminates. *)
lemma adrsc_x8_terminates : islossless M.__adrsc_x8.
proof.
  proc.                          (* replace M.__adrsc_x8 by its body *)
  unroll for 8. wp.              (* write out the copies into lanes 1 .. 7 *)
  call adrs_compress_terminates. (* ADRS: adrs_compress (lane 0) always terminates *)
  by auto.                       (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: __adrsc_x8_set_tree_index always terminates. *)
lemma adrsc_x8_set_tree_index_terminates : islossless M.__adrsc_x8_set_tree_index.
proof.
  proc.         (* replace M.__adrsc_x8_set_tree_index by its body *)
  unroll for 2. (* write out the tree indices of the eight lanes *)
  by auto.      (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: __adrsc_x8_set_chain_addr always terminates. *)
lemma adrsc_x8_set_chain_addr_terminates : islossless M.__adrsc_x8_set_chain_addr.
proof.
  proc.         (* replace M.__adrsc_x8_set_chain_addr by its body *)
  unroll for 4. (* write out the chain addresses of the eight lanes *)
  by auto.      (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: __adrsc_x8_set_hash_addr always terminates. *)
lemma adrsc_x8_set_hash_addr_terminates : islossless M.__adrsc_x8_set_hash_addr.
proof.
  proc.         (* replace M.__adrsc_x8_set_hash_addr by its body *)
  unroll for 4. (* write out the hash address into the eight lanes *)
  by auto.      (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: __adrsc_x8_set_keypair_addr always terminates. *)
lemma adrsc_x8_set_keypair_addr_terminates : islossless M.__adrsc_x8_set_keypair_addr.
proof.
  proc.         (* replace M.__adrsc_x8_set_keypair_addr by its body *)
  unroll for 2. (* write out the key pair addresses of the eight lanes *)
  by auto.      (* only simple assignments remain *)
qed.

(* (SHA2-192/256) Termination: __adrsc_x8_set_same_chain_addr always terminates. *)
lemma adrsc_x8_set_same_chain_addr_terminates : islossless M.__adrsc_x8_set_same_chain_addr.
proof.
  proc.         (* replace M.__adrsc_x8_set_same_chain_addr by its body *)
  unroll for 4. (* write out the chain address into the eight lanes *)
  by auto.      (* only simple assignments remain *)
qed.

end AdrsSha2lT.
