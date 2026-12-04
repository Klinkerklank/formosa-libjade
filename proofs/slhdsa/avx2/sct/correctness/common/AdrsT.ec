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
   and 20 start from.

   formosa-xmss: Correctness_Address.zero_addr_res (__zero_address_; the
   same eight zero words). *)

(* Termination: __adrs_init always terminates. *)
lemma adrs_zero_terminates : islossless M.__adrs_init.
proof.
proc.                 (* replace the procedure by its body *)
while (true) (4 - i). (* loop rule: invariant true, variant 4 - i (two goals) *)
- move=> z.           (* goal 1, the loop body: z is the value of 4 - i before it *)
  auto.               (* zero 64-bit word i (ADRS words 2i, 2i+1); i grows by 1, and the body terminates *)
  smt().              (* so 4 - i ends below z *)
- auto.               (* goal 2, the code before the loop: i <- 0, terminates *)
  smt().              (* once 4 - i <= 0, i < 4 is false: the loop has stopped *)
qed.

(* Correctness: if __adrs_init terminates, its result is the one of the
   specification (partial correctness). *)
lemma adrs_zero_correct :
  hoare [ M.__adrs_init :
       true
    ==>
       adrs_of res = toByte 0 32 ].
proof.
proc.                                               (* replace the procedure by its body *)
unroll for 2.                                       (* write out the four iterations of the loop: no loop left *)
auto.                                               (* compute the final adrs backwards: the post as a formula over the start memory *)
move=> &hr _.                                       (* take the start memory hr; the precondition true is of no use *)
rewrite (clear64 _ 0) //.                           (* the 64-bit zero write at byte 0 clears words 0 and 1 *)
rewrite (clear64 _ 8) //.                           (* at byte 8: words 2 and 3 *)
rewrite (clear64 _ 16) //.                          (* at byte 16: words 4 and 5 *)
rewrite (clear64 _ 24) //=.                         (* at byte 24: words 6 and 7 *)
rewrite /adrs_of /to_list /mkseq -iotaredE /=.      (* adrs_of as the list of the eight words' encodings *)
rewrite !get_setE //=.                              (* every word is now zero, so each encoding is toByte 0 4 *)
rewrite !toByteE // /be_bytes /mkseq -!iotaredE /=. (* toByte 0 n is n zero bytes, on both sides *)
by rewrite /flatten /=.                             (* eight times four zero bytes are 32 zero bytes *)
qed.

(* Completeness: __adrs_init always terminates, with the result of the
   specification (total correctness: adrs_zero_terminates and
   adrs_zero_correct together). *)
lemma adrs_zero_complete :
  phoare [ M.__adrs_init :
       true
    ==>
       adrs_of res = toByte 0 32 ] = 1%r.
proof. by conseq adrs_zero_terminates (adrs_zero_correct). qed.

(* ------------------------------------------------------------------ *)
(* Table 1: ADRS.setLayerAddress(l) sets the layer address (bytes 0 to 3,
   word 0).

   formosa-xmss: none as a lemma (set_layer_addr is inlined in its proofs);
   the word layout is the one of RFC 8391, so the address lemmas of
   Correctness_Address carry over. *)

(* Termination: __adrs_set_layer_addr always terminates. *)
lemma setLayerAddress_terminates : islossless M.__adrs_set_layer_addr.
proof.
proc. (* replace the procedure by its body *)
auto. (* one word write, adrs[0] <- layer: straight-line code, which always terminates *)
qed.

(* Correctness: if __adrs_set_layer_addr terminates, its result is the one of the
   specification (partial correctness). *)
lemma setLayerAddress_correct (_a : adrs) (_l : int) :
  hoare [ M.__adrs_set_layer_addr :
       adrs_of adrs = _a
    /\ to_uint layer = _l
    ==>
       adrs_of res = setLayerAddress _a _l ].
proof.
proc.                                                            (* replace the procedure by its body *)
auto.                                                            (* compute the final adrs backwards: adrs.[0 <- layer] in the post *)
move=> &hr [<- <-].                                              (* take the start memory; replace _a and _l by what the pre says they are *)
rewrite /adrs_of /setLayerAddress /to_list /mkseq -iotaredE /=.  (* both sides as lists: the eight words' encodings, and setLayerAddress as slices of them *)
rewrite !get_setE //=.                                           (* word 0 is now layer, the other words are unchanged *)
rewrite /slice /flatten /=.                                      (* slice as take and drop, flatten as ++ *)
rewrite ?drop0 ?take_cat ?drop_cat ?size_toByte4 /=.             (* slice a 0 0 is empty; slice a 4 32 skips the 4 bytes of word 0 *)
by rewrite ?take0 ?drop0 ?take_oversize ?size_cat ?size_toByte4. (* drop the empty slice and keep the whole rest: both sides are equal *)
qed.

(* Completeness: __adrs_set_layer_addr always terminates, with the result of the
   specification (total correctness: setLayerAddress_terminates and
   setLayerAddress_correct together). *)
lemma setLayerAddress_complete (_a : adrs) (_l : int) :
  phoare [ M.__adrs_set_layer_addr :
       adrs_of adrs = _a
    /\ to_uint layer = _l
    ==>
       adrs_of res = setLayerAddress _a _l ] = 1%r.
proof. by conseq setLayerAddress_terminates (setLayerAddress_correct _a _l). qed.

(* ------------------------------------------------------------------ *)
(* Table 1: ADRS.setTreeAddress(t) sets the 12-byte tree address (bytes 4 to
   15, words 1 to 3, most significant word first).

   formosa-xmss: none (XMSS has a 64-bit tree address, set_tree_addr is
   inlined). *)

(* Termination: __adrs_set_tree_addr always terminates. *)
lemma setTreeAddress_terminates : islossless M.__adrs_set_tree_addr.
proof.
proc.                 (* replace the procedure by its body *)
while (true) (3 - i). (* loop rule: invariant true, variant 3 - i (two goals) *)
- move=> z.           (* goal 1, the loop body: z is the value of 3 - i before it *)
  auto.               (* copy tree word i to ADRS word 1 + i; i grows by 1, and the body terminates *)
  smt().              (* so 3 - i ends below z *)
- auto.               (* goal 2, the code before the loop: i <- 0, terminates *)
  smt().              (* once 3 - i <= 0, i < 3 is false: the loop has stopped *)
qed.

(* Correctness: if __adrs_set_tree_addr terminates, its result is the one of the
   specification (partial correctness). *)
lemma setTreeAddress_correct (_a : adrs) (_t : int) :
  hoare [ M.__adrs_set_tree_addr :
       adrs_of adrs = _a
    /\ tree_of tree = _t
    ==>
       adrs_of res = setTreeAddress _a _t ].
proof.
proc.                                                   (* replace the procedure by its body *)
unroll for ^while.                                      (* write out the three iterations of the loop: no loop left *)
auto.                                                   (* compute the final adrs backwards: the post over the start memory *)
move=> &hr [<- <-].                                     (* take the start memory; replace _a and _t by what the pre says they are *)
rewrite /setTreeAddress toByte_tree_of.                 (* spec side: toByte(t, 12) is the three tree words' encodings *)
rewrite /adrs_of /to_list /mkseq -iotaredE /=.          (* program side: adrs_of as the list of the eight words' encodings *)
rewrite !get_setE //=.                                  (* words 1 to 3 are now the tree words, the others unchanged *)
rewrite /slice /flatten /=.                             (* slice as take and drop, flatten as ++ *)
rewrite drop0 take_size_cat ?size_toByte4 //.           (* slice a 0 4 is the encoding of word 0 *)
rewrite !drop_cat !size_toByte4 /=.                     (* slice a 16 32 skips the 16 bytes of words 0 to 3 ... *)
rewrite drop0 take_oversize ?size_cat ?size_toByte4 //. (* ... and keeps all 16 bytes of words 4 to 7 *)
by rewrite -!catA.                                      (* both sides are the same list, up to the bracketing of ++ *)
qed.

(* Completeness: __adrs_set_tree_addr always terminates, with the result of the
   specification (total correctness: setTreeAddress_terminates and
   setTreeAddress_correct together). *)
lemma setTreeAddress_complete (_a : adrs) (_t : int) :
  phoare [ M.__adrs_set_tree_addr :
       adrs_of adrs = _a
    /\ tree_of tree = _t
    ==>
       adrs_of res = setTreeAddress _a _t ] = 1%r.
proof. by conseq setTreeAddress_terminates (setTreeAddress_correct _a _t). qed.

(* ------------------------------------------------------------------ *)
(* Table 1: ADRS.setTypeAndClear(Y) sets the type (bytes 16 to 19, word 4)
   and clears the last 12 bytes (words 5 to 7).

   formosa-xmss: none (set_type does not clear in RFC 8391; the proof is a
   word-by-word computation as in Correctness_Address). *)

(* Termination: __adrs_set_type_and_clear always terminates. *)
lemma setTypeAndClear_terminates : islossless M.__adrs_set_type_and_clear.
proof.
proc.                 (* replace the procedure by its body *)
wp.                   (* consume the type assignment after the loop: the loop is now last *)
while (true) (4 - i). (* loop rule: invariant true, variant 4 - i (two goals) *)
- move=> z.           (* goal 1, the loop body: z is the value of 4 - i before it *)
  auto.               (* zero 64-bit word i (ADRS words 2i, 2i+1); i grows by 1, and the body terminates *)
  smt().              (* so 4 - i ends below z *)
- auto.               (* goal 2, the code before the loop: i <- 2, terminates *)
  smt().              (* once 4 - i <= 0, i < 4 is false: the loop has stopped *)
qed.

(* Correctness: if __adrs_set_type_and_clear terminates, its result is the one of the
   specification (partial correctness). *)
lemma setTypeAndClear_correct (_a : adrs) (_y : int) :
  hoare [ M.__adrs_set_type_and_clear :
       adrs_of adrs = _a
    /\ t = _y
    /\ 0 <= _y < W32.modulus
    ==>
       adrs_of res = setTypeAndClear _a _y ].
proof.
proc.                                                                                            (* replace the procedure by its body *)
unroll for ^while.                                                                               (* write out the two iterations of the loop (i = 2, 3): no loop left *)
auto.                                                                                            (* compute the final adrs backwards: the post over the start memory *)
move=> &hr [<- [<- hy]].                                                                         (* take the start memory; replace _a and _y; hy: 0 <= t < 2^32 *)
rewrite (clear64 _ 16) //.                                                                       (* the 64-bit zero write at byte 16 clears words 4 and 5 *)
rewrite (clear64 _ 24) //=.                                                                      (* at byte 24: words 6 and 7 *)
rewrite /adrs_of /setTypeAndClear /to_list /mkseq -iotaredE /= !get_setE //= /slice /flatten /=. (* both sides as lists: word 4 is the type, words 5 to 7 are zero *)
rewrite drop0 !take_cat !size_toByte4 /= take0 cats0.                                            (* slice a 0 16 keeps words 0 to 3 *)
rewrite W32.of_uintK (modz_small t{hr}) 1:/#.                                                    (* the type fits in a word: to_uint (of_int t) = t *)
rewrite !toByte0 //.                                                                             (* toByte 0 n is n zero bytes, on both sides *)
by rewrite !cat_nseq // cats0 -!catA.                                                            (* three times four zero bytes are twelve: both sides are equal *)
qed.

(* Completeness: __adrs_set_type_and_clear always terminates, with the result of the
   specification (total correctness: setTypeAndClear_terminates and
   setTypeAndClear_correct together). *)
lemma setTypeAndClear_complete (_a : adrs) (_y : int) :
  phoare [ M.__adrs_set_type_and_clear :
       adrs_of adrs = _a
    /\ t = _y
    /\ 0 <= _y < W32.modulus
    ==>
       adrs_of res = setTypeAndClear _a _y ] = 1%r.
proof. by conseq setTypeAndClear_terminates (setTypeAndClear_correct _a _y). qed.

(* ------------------------------------------------------------------ *)
(* Table 1: ADRS.setKeyPairAddress(i) sets the key pair address (bytes 20 to
   23, word 5).

   formosa-xmss: none (RFC 8391's set_ots_addr is the same word; inlined
   there). *)

(* Termination: __adrs_set_key_pair_addr always terminates. *)
lemma setKeyPairAddress_terminates : islossless M.__adrs_set_key_pair_addr.
proof.
proc. (* replace the procedure by its body *)
auto. (* one word write, adrs[5] <- keypair: straight-line code, which always terminates *)
qed.

(* Correctness: if __adrs_set_key_pair_addr terminates, its result is the one of the
   specification (partial correctness). *)
lemma setKeyPairAddress_correct (_a : adrs) (_i : int) :
  hoare [ M.__adrs_set_key_pair_addr :
       adrs_of adrs = _a
    /\ to_uint keypair = _i
    ==>
       adrs_of res = setKeyPairAddress _a _i ].
proof.
proc.                                                             (* replace the procedure by its body *)
auto.                                                             (* compute the final adrs backwards: adrs.[5 <- keypair] in the post *)
move=> &hr [<- <-].                                               (* take the start memory; replace _a and _i by what the pre says they are *)
rewrite /adrs_of /setKeyPairAddress /to_list /mkseq -iotaredE /=. (* both sides as lists: the eight words' encodings, and setKeyPairAddress as slices of them *)
rewrite !get_setE //=.                                            (* word 5 is now keypair, the other words are unchanged *)
rewrite /slice /flatten /=.                                       (* slice as take and drop, flatten as ++ *)
rewrite ?drop0 ?take_cat ?drop_cat ?size_toByte4 /=.              (* slice a 0 20 keeps words 0 to 4; slice a 24 32 skips the 24 bytes of words 0 to 5 *)
rewrite ?take0 ?drop0 ?take_oversize ?size_cat ?size_toByte4 //.  (* drop the empty take/drop and keep the whole rest *)
by rewrite ?cats0 -?catA.                                         (* both sides are the same list, up to [] and the bracketing of ++ *)
qed.

(* Completeness: __adrs_set_key_pair_addr always terminates, with the result of the
   specification (total correctness: setKeyPairAddress_terminates and
   setKeyPairAddress_correct together). *)
lemma setKeyPairAddress_complete (_a : adrs) (_i : int) :
  phoare [ M.__adrs_set_key_pair_addr :
       adrs_of adrs = _a
    /\ to_uint keypair = _i
    ==>
       adrs_of res = setKeyPairAddress _a _i ] = 1%r.
proof. by conseq setKeyPairAddress_terminates (setKeyPairAddress_correct _a _i). qed.

(* ------------------------------------------------------------------ *)
(* Table 1: ADRS.setTreeHeight(z), that is setChainAddress(z): bytes 24 to
   27, word 6. The implementation's __adrs_set_chain_addr writes the same
   word, but no extracted procedure calls it (the WOTS+ chains set the chain
   address in their x4/x8 lanes), so this lemma covers both.

   formosa-xmss: none (set_tree_height is inlined). *)

(* Termination: __adrs_set_tree_height always terminates. *)
lemma setTreeHeight_terminates : islossless M.__adrs_set_tree_height.
proof.
proc. (* replace the procedure by its body *)
auto. (* one word write, adrs[6] <- height: straight-line code, which always terminates *)
qed.

(* Correctness: if __adrs_set_tree_height terminates, its result is the one of the
   specification (partial correctness). *)
lemma setTreeHeight_correct (_a : adrs) (_z : int) :
  hoare [ M.__adrs_set_tree_height :
       adrs_of adrs = _a
    /\ to_uint height = _z
    ==>
       adrs_of res = setTreeHeight _a _z ].
proof.
proc.                                                            (* replace the procedure by its body *)
auto.                                                            (* compute the final adrs backwards: adrs.[6 <- height] in the post *)
move=> &hr [<- <-].                                              (* take the start memory; replace _a and _z by what the pre says they are *)
rewrite /adrs_of /setChainAddress /to_list /mkseq -iotaredE /=.  (* both sides as lists: the eight words' encodings, and setTreeHeight (= setChainAddress) as slices of them *)
rewrite !get_setE //=.                                           (* word 6 is now height, the other words are unchanged *)
rewrite /slice /flatten /=.                                      (* slice as take and drop, flatten as ++ *)
rewrite ?drop0 ?take_cat ?drop_cat ?size_toByte4 /=.             (* slice a 0 24 keeps words 0 to 5; slice a 28 32 skips the 28 bytes of words 0 to 6 *)
rewrite ?take0 ?drop0 ?take_oversize ?size_cat ?size_toByte4 //. (* drop the empty take/drop and keep the whole rest *)
by rewrite ?cats0 -?catA.                                        (* both sides are the same list, up to [] and the bracketing of ++ *)
qed.

(* Completeness: __adrs_set_tree_height always terminates, with the result of the
   specification (total correctness: setTreeHeight_terminates and
   setTreeHeight_correct together). *)
lemma setTreeHeight_complete (_a : adrs) (_z : int) :
  phoare [ M.__adrs_set_tree_height :
       adrs_of adrs = _a
    /\ to_uint height = _z
    ==>
       adrs_of res = setTreeHeight _a _z ] = 1%r.
proof. by conseq setTreeHeight_terminates (setTreeHeight_correct _a _z). qed.

(* ------------------------------------------------------------------ *)
(* Table 1: ADRS.setTreeIndex(i), that is setHashAddress(i): bytes 28 to 31,
   word 7. As for setTreeHeight, this lemma also covers setHashAddress.

   formosa-xmss: none (set_tree_index is inlined). *)

(* Termination: __adrs_set_tree_index always terminates. *)
lemma setTreeIndex_terminates : islossless M.__adrs_set_tree_index.
proof.
proc. (* replace the procedure by its body *)
auto. (* one word write, adrs[7] <- treeindex: straight-line code, which always terminates *)
qed.

(* Correctness: if __adrs_set_tree_index terminates, its result is the one of the
   specification (partial correctness). *)
lemma setTreeIndex_correct (_a : adrs) (_i : int) :
  hoare [ M.__adrs_set_tree_index :
       adrs_of adrs = _a
    /\ to_uint treeindex = _i
    ==>
       adrs_of res = setTreeIndex _a _i ].
proof.
proc.                                                            (* replace the procedure by its body *)
auto.                                                            (* compute the final adrs backwards: adrs.[7 <- treeindex] in the post *)
move=> &hr [<- <-].                                              (* take the start memory; replace _a and _i by what the pre says they are *)
rewrite /adrs_of /setHashAddress /to_list /mkseq -iotaredE /=.   (* both sides as lists: the eight words' encodings, and setTreeIndex (= setHashAddress) as slices of them *)
rewrite !get_setE //=.                                           (* word 7 is now treeindex, the other words are unchanged *)
rewrite /slice /flatten /=.                                      (* slice as take and drop, flatten as ++ *)
rewrite ?drop0 ?take_cat ?drop_cat ?size_toByte4 /=.             (* slice a 0 28 keeps the 28 bytes of words 0 to 6; nothing follows word 7 *)
rewrite ?take0 ?drop0 ?take_oversize ?size_cat ?size_toByte4 //. (* drop the empty take/drop and keep the whole rest *)
by rewrite ?cats0 -?catA.                                        (* both sides are the same list, up to [] and the bracketing of ++ *)
qed.

(* Completeness: __adrs_set_tree_index always terminates, with the result of the
   specification (total correctness: setTreeIndex_terminates and
   setTreeIndex_correct together). *)
lemma setTreeIndex_complete (_a : adrs) (_i : int) :
  phoare [ M.__adrs_set_tree_index :
       adrs_of adrs = _a
    /\ to_uint treeindex = _i
    ==>
       adrs_of res = setTreeIndex _a _i ] = 1%r.
proof. by conseq setTreeIndex_terminates (setTreeIndex_correct _a _i). qed.

(* ------------------------------------------------------------------ *)
(* Table 1: ADRS.getKeyPairAddress() reads the key pair address. *)

(* Termination: __adrs_get_key_pair_addr always terminates. *)
lemma getKeyPairAddress_terminates : islossless M.__adrs_get_key_pair_addr.
proof.
proc. (* replace the procedure by its body *)
auto. (* one word read, adrs[5]: straight-line code, which always terminates *)
qed.

(* Correctness: if __adrs_get_key_pair_addr terminates, its result is the one of the
   specification (partial correctness). *)
lemma getKeyPairAddress_correct (_a : adrs) :
  hoare [ M.__adrs_get_key_pair_addr :
       adrs_of adrs = _a
    ==>
       to_uint res = getKeyPairAddress _a ].
proof.
proc.                                                                                (* replace the procedure by its body *)
auto.                                                                                (* the result is adrs.[5] *)
move=> &hr <-.                                                                       (* take the start memory; replace _a by adrs_of adrs *)
rewrite /adrs_of /getKeyPairAddress /to_list /mkseq -iotaredE /= /slice /flatten /=. (* both sides as lists of the eight words' encodings *)
rewrite !drop_cat !size_toByte4 /= drop0 take_cat size_toByte4 /= take0 cats0.       (* the slice of bytes 20 .. 23 is the encoding of word 5 *)
rewrite toInt_toByte // modz_small //.                                               (* toInt undoes toByte, modulo 256^4 ... *)
by move: (W32.to_uint_cmp adrs{hr}.[5]) => /= /#.                                    (* ... and a word is already below 2^32 *)
qed.

(* Completeness: __adrs_get_key_pair_addr always terminates, with the result of the
   specification (total correctness: getKeyPairAddress_terminates and
   getKeyPairAddress_correct together). *)
lemma getKeyPairAddress_complete (_a : adrs) :
  phoare [ M.__adrs_get_key_pair_addr :
       adrs_of adrs = _a
    ==>
       to_uint res = getKeyPairAddress _a ] = 1%r.
proof. by conseq getKeyPairAddress_terminates (getKeyPairAddress_correct _a). qed.

(* ------------------------------------------------------------------ *)
(* Table 1: ADRS.getTreeIndex() reads the tree index.

   formosa-xmss: Address.get_tree_index (an op, no lemma about the code). *)

(* Termination: __adrs_get_tree_index always terminates. *)
lemma getTreeIndex_terminates : islossless M.__adrs_get_tree_index.
proof.
proc. (* replace the procedure by its body *)
auto. (* one word read, adrs[7]: straight-line code, which always terminates *)
qed.

(* Correctness: if __adrs_get_tree_index terminates, its result is the one of the
   specification (partial correctness). *)
lemma getTreeIndex_correct (_a : adrs) :
  hoare [ M.__adrs_get_tree_index :
       adrs_of adrs = _a
    ==>
       to_uint res = getTreeIndex _a ].
proof.
proc.                                                                           (* replace the procedure by its body *)
auto.                                                                           (* the result is adrs.[7] *)
move=> &hr <-.                                                                  (* take the start memory; replace _a by adrs_of adrs *)
rewrite /adrs_of /getTreeIndex /to_list /mkseq -iotaredE /= /slice /flatten /=. (* both sides as lists of the eight words' encodings *)
rewrite !drop_cat !size_toByte4 /= drop0 cats0 take_oversize ?size_toByte4 //.  (* the slice of bytes 28 .. 31 is the encoding of word 7 *)
rewrite toInt_toByte // modz_small //.                                          (* toInt undoes toByte, modulo 256^4 ... *)
by move: (W32.to_uint_cmp adrs{hr}.[7]) => /= /#.                               (* ... and a word is already below 2^32 *)
qed.

(* Completeness: __adrs_get_tree_index always terminates, with the result of the
   specification (total correctness: getTreeIndex_terminates and
   getTreeIndex_correct together). *)
lemma getTreeIndex_complete (_a : adrs) :
  phoare [ M.__adrs_get_tree_index :
       adrs_of adrs = _a
    ==>
       to_uint res = getTreeIndex _a ] = 1%r.
proof. by conseq getTreeIndex_terminates (getTreeIndex_correct _a). qed.

(* ------------------------------------------------------------------ *)
(* Section 4.2: ADRS as the 32-byte string the specification hashes: every
   word byte-swapped to big-endian (the specification's ADRS is that byte
   string already).

   formosa-xmss: Correctness_Address.addr_to_bytes_correctness
   (__addr_to_bytes, the same eight big-endian words): reusable almost as
   is. *)

(* Termination: __adrs_to_bytes always terminates. *)
lemma adrs_toBytes_terminates : islossless M.__adrs_to_bytes.
proof.
proc.                 (* replace the procedure by its body *)
while (true) (8 - i). (* loop rule: invariant true, variant 8 - i (two goals) *)
- move=> z.           (* goal 1, the loop body: z is the value of 8 - i before it *)
  auto.               (* write ADRS word i byte-swapped to bytes 4i .. 4i+3; i grows by 1, and the body terminates *)
  smt().              (* so 8 - i ends below z *)
- auto.               (* goal 2, the code before the loop: i <- 0, terminates *)
  smt().              (* once 8 - i <= 0, i < 8 is false: the loop has stopped *)
qed.

(* Correctness: if __adrs_to_bytes terminates, its result is the one of the
   specification (partial correctness). *)
lemma adrs_toBytes_correct (_a : adrs) :
  hoare [ M.__adrs_to_bytes :
       adrs_of adrs = _a
    ==>
       to_list res = _a ].
proof.
proc.                                          (* replace the procedure by its body *)
unroll for ^while.                             (* write out the eight iterations of the loop: no loop left *)
auto.                                          (* compute the final bytes backwards: the post over the start memory *)
move=> &hr <-.                                 (* take the start memory; replace _a by adrs_of adrs *)
do 8! rewrite store32 //=.                     (* each 32-bit store writes the four bytes of its word *)
rewrite !bswap32_bits8 //=.                    (* the stored words are byte-swapped: their bytes in reverse order *)
rewrite /adrs_of /to_list /mkseq -iotaredE /=. (* both sides as explicit lists *)
rewrite !toByte_w32.                           (* each word's toByte encoding is its big-endian bytes *)
by rewrite !get_setE //= /w32_be /flatten /=.  (* the 32 bytes match one by one *)
qed.

(* Completeness: __adrs_to_bytes always terminates, with the result of the
   specification (total correctness: adrs_toBytes_terminates and
   adrs_toBytes_correct together). *)
lemma adrs_toBytes_complete (_a : adrs) :
  phoare [ M.__adrs_to_bytes :
       adrs_of adrs = _a
    ==>
       to_list res = _a ] = 1%r.
proof. by conseq adrs_toBytes_terminates (adrs_toBytes_correct _a). qed.

(* ------------------------------------------------------------------ *)
(* Supporting lemmas, for WotsT, XmssT, HtT and ForsT. *)

(* The copy of an ADRS always terminates: four 64-bit words. *)
lemma adrs_clone_ll : islossless M.__adrs_clone.
proof.
proc.                      (* replace the procedure by its body *)
while (true) (4 - i).      (* the words: variant 4 - i *)
- by move=> z; auto => /#. (* one word: the variant decreases *)
by auto => /#.             (* the loop ends *)
qed.

(* The copy of an ADRS is that ADRS. *)
lemma adrs_clone_correct (_a : W32.t Array8.t) :
  hoare [ M.__adrs_clone : adrs = _a ==> res = _a ].
proof.
proc.                                                                                  (* replace the procedure by its body *)
while (adrs = _a /\ 0 <= i <= 4 /\ forall j, 0 <= j < 2 * i => adrs_new.[j] = _a.[j]). (* words below 2i are copied *)
- auto => &hr [#] -> hi0 _ hprev hi4 /=.                                               (* one 64-bit word *)
  rewrite (copy64 _a adrs_new{hr} i{hr}) 1:/#.                                         (* it sets words 2i and 2i + 1 (AdrsProps) *)
  split; 1: smt().                                                                     (* the counter stays in range *)
  move=> j hj.                                                                         (* word j below 2(i + 1) *)
  rewrite !get_setE 1,2:/#.                                                            (* as ifs *)
  smt().                                                                               (* a new word, or an old one by the invariant *)
auto => &hr -> /=.                                                                     (* the loop entry and exit *)
split; 1: smt().                                                                       (* the invariant holds at entry *)
move=> a i hi [#] _ hi4 h.                                                             (* at exit, i = 4 *)
apply Array8.tP => j hj.                                                               (* compare word by word *)
smt().                                                                                 (* all 8 words are copied *)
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
   and 20 start from.

   formosa-xmss: Correctness_Address.zero_addr_res (__zero_address_; the
   same eight zero words). *)

(* Termination: __adrs_init always terminates. *)
lemma adrs_zero_terminates : islossless M.__adrs_init.
proof.
proc.                 (* replace the procedure by its body *)
while (true) (4 - i). (* loop rule: invariant true, variant 4 - i (two goals) *)
- move=> z.           (* goal 1, the loop body: z is the value of 4 - i before it *)
  auto.               (* zero 64-bit word i (ADRS words 2i, 2i+1); i grows by 1, and the body terminates *)
  smt().              (* so 4 - i ends below z *)
- auto.               (* goal 2, the code before the loop: i <- 0, terminates *)
  smt().              (* once 4 - i <= 0, i < 4 is false: the loop has stopped *)
qed.

(* Correctness: if __adrs_init terminates, its result is the one of the
   specification (partial correctness). *)
lemma adrs_zero_correct :
  hoare [ M.__adrs_init :
       true
    ==>
       adrs_of res = toByte 0 32 ].
proof.
proc.                                               (* replace the procedure by its body *)
unroll for 2.                                       (* write out the four iterations of the loop: no loop left *)
auto.                                               (* compute the final adrs backwards: the post as a formula over the start memory *)
move=> &hr _.                                       (* take the start memory hr; the precondition true is of no use *)
rewrite (clear64 _ 0) //.                           (* the 64-bit zero write at byte 0 clears words 0 and 1 *)
rewrite (clear64 _ 8) //.                           (* at byte 8: words 2 and 3 *)
rewrite (clear64 _ 16) //.                          (* at byte 16: words 4 and 5 *)
rewrite (clear64 _ 24) //=.                         (* at byte 24: words 6 and 7 *)
rewrite /adrs_of /to_list /mkseq -iotaredE /=.      (* adrs_of as the list of the eight words' encodings *)
rewrite !get_setE //=.                              (* every word is now zero, so each encoding is toByte 0 4 *)
rewrite !toByteE // /be_bytes /mkseq -!iotaredE /=. (* toByte 0 n is n zero bytes, on both sides *)
by rewrite /flatten /=.                             (* eight times four zero bytes are 32 zero bytes *)
qed.

(* Completeness: __adrs_init always terminates, with the result of the
   specification (total correctness: adrs_zero_terminates and
   adrs_zero_correct together). *)
lemma adrs_zero_complete :
  phoare [ M.__adrs_init :
       true
    ==>
       adrs_of res = toByte 0 32 ] = 1%r.
proof. by conseq adrs_zero_terminates (adrs_zero_correct). qed.

(* ------------------------------------------------------------------ *)
(* Table 1: ADRS.setLayerAddress(l) sets the layer address (bytes 0 to 3,
   word 0).

   formosa-xmss: none as a lemma (set_layer_addr is inlined in its proofs);
   the word layout is the one of RFC 8391, so the address lemmas of
   Correctness_Address carry over. *)

(* Termination: __adrs_set_layer_addr always terminates. *)
lemma setLayerAddress_terminates : islossless M.__adrs_set_layer_addr.
proof.
proc. (* replace the procedure by its body *)
auto. (* one word write, adrs[0] <- layer: straight-line code, which always terminates *)
qed.

(* Correctness: if __adrs_set_layer_addr terminates, its result is the one of the
   specification (partial correctness). *)
lemma setLayerAddress_correct (_a : adrs) (_l : int) :
  hoare [ M.__adrs_set_layer_addr :
       adrs_of adrs = _a
    /\ to_uint layer = _l
    ==>
       adrs_of res = setLayerAddress _a _l ].
proof.
proc.                                                            (* replace the procedure by its body *)
auto.                                                            (* compute the final adrs backwards: adrs.[0 <- layer] in the post *)
move=> &hr [<- <-].                                              (* take the start memory; replace _a and _l by what the pre says they are *)
rewrite /adrs_of /setLayerAddress /to_list /mkseq -iotaredE /=.  (* both sides as lists: the eight words' encodings, and setLayerAddress as slices of them *)
rewrite !get_setE //=.                                           (* word 0 is now layer, the other words are unchanged *)
rewrite /slice /flatten /=.                                      (* slice as take and drop, flatten as ++ *)
rewrite ?drop0 ?take_cat ?drop_cat ?size_toByte4 /=.             (* slice a 0 0 is empty; slice a 4 32 skips the 4 bytes of word 0 *)
by rewrite ?take0 ?drop0 ?take_oversize ?size_cat ?size_toByte4. (* drop the empty slice and keep the whole rest: both sides are equal *)
qed.

(* Completeness: __adrs_set_layer_addr always terminates, with the result of the
   specification (total correctness: setLayerAddress_terminates and
   setLayerAddress_correct together). *)
lemma setLayerAddress_complete (_a : adrs) (_l : int) :
  phoare [ M.__adrs_set_layer_addr :
       adrs_of adrs = _a
    /\ to_uint layer = _l
    ==>
       adrs_of res = setLayerAddress _a _l ] = 1%r.
proof. by conseq setLayerAddress_terminates (setLayerAddress_correct _a _l). qed.

(* ------------------------------------------------------------------ *)
(* Table 1: ADRS.setTreeAddress(t) sets the 12-byte tree address (bytes 4 to
   15, words 1 to 3, most significant word first).

   formosa-xmss: none (XMSS has a 64-bit tree address, set_tree_addr is
   inlined). *)

(* Termination: __adrs_set_tree_addr always terminates. *)
lemma setTreeAddress_terminates : islossless M.__adrs_set_tree_addr.
proof.
proc.                 (* replace the procedure by its body *)
while (true) (3 - i). (* loop rule: invariant true, variant 3 - i (two goals) *)
- move=> z.           (* goal 1, the loop body: z is the value of 3 - i before it *)
  auto.               (* copy tree word i to ADRS word 1 + i; i grows by 1, and the body terminates *)
  smt().              (* so 3 - i ends below z *)
- auto.               (* goal 2, the code before the loop: i <- 0, terminates *)
  smt().              (* once 3 - i <= 0, i < 3 is false: the loop has stopped *)
qed.

(* Correctness: if __adrs_set_tree_addr terminates, its result is the one of the
   specification (partial correctness). *)
lemma setTreeAddress_correct (_a : adrs) (_t : int) :
  hoare [ M.__adrs_set_tree_addr :
       adrs_of adrs = _a
    /\ tree_of tree = _t
    ==>
       adrs_of res = setTreeAddress _a _t ].
proof.
proc.                                                   (* replace the procedure by its body *)
unroll for ^while.                                      (* write out the three iterations of the loop: no loop left *)
auto.                                                   (* compute the final adrs backwards: the post over the start memory *)
move=> &hr [<- <-].                                     (* take the start memory; replace _a and _t by what the pre says they are *)
rewrite /setTreeAddress toByte_tree_of.                 (* spec side: toByte(t, 12) is the three tree words' encodings *)
rewrite /adrs_of /to_list /mkseq -iotaredE /=.          (* program side: adrs_of as the list of the eight words' encodings *)
rewrite !get_setE //=.                                  (* words 1 to 3 are now the tree words, the others unchanged *)
rewrite /slice /flatten /=.                             (* slice as take and drop, flatten as ++ *)
rewrite drop0 take_size_cat ?size_toByte4 //.           (* slice a 0 4 is the encoding of word 0 *)
rewrite !drop_cat !size_toByte4 /=.                     (* slice a 16 32 skips the 16 bytes of words 0 to 3 ... *)
rewrite drop0 take_oversize ?size_cat ?size_toByte4 //. (* ... and keeps all 16 bytes of words 4 to 7 *)
by rewrite -!catA.                                      (* both sides are the same list, up to the bracketing of ++ *)
qed.

(* Completeness: __adrs_set_tree_addr always terminates, with the result of the
   specification (total correctness: setTreeAddress_terminates and
   setTreeAddress_correct together). *)
lemma setTreeAddress_complete (_a : adrs) (_t : int) :
  phoare [ M.__adrs_set_tree_addr :
       adrs_of adrs = _a
    /\ tree_of tree = _t
    ==>
       adrs_of res = setTreeAddress _a _t ] = 1%r.
proof. by conseq setTreeAddress_terminates (setTreeAddress_correct _a _t). qed.

(* ------------------------------------------------------------------ *)
(* Table 1: ADRS.setTypeAndClear(Y) sets the type (bytes 16 to 19, word 4)
   and clears the last 12 bytes (words 5 to 7).

   formosa-xmss: none (set_type does not clear in RFC 8391; the proof is a
   word-by-word computation as in Correctness_Address). *)

(* Termination: __adrs_set_type_and_clear always terminates. *)
lemma setTypeAndClear_terminates : islossless M.__adrs_set_type_and_clear.
proof.
proc.                 (* replace the procedure by its body *)
wp.                   (* consume the type assignment after the loop: the loop is now last *)
while (true) (4 - i). (* loop rule: invariant true, variant 4 - i (two goals) *)
- move=> z.           (* goal 1, the loop body: z is the value of 4 - i before it *)
  auto.               (* zero 64-bit word i (ADRS words 2i, 2i+1); i grows by 1, and the body terminates *)
  smt().              (* so 4 - i ends below z *)
- auto.               (* goal 2, the code before the loop: i <- 2, terminates *)
  smt().              (* once 4 - i <= 0, i < 4 is false: the loop has stopped *)
qed.

(* Correctness: if __adrs_set_type_and_clear terminates, its result is the one of the
   specification (partial correctness). *)
lemma setTypeAndClear_correct (_a : adrs) (_y : int) :
  hoare [ M.__adrs_set_type_and_clear :
       adrs_of adrs = _a
    /\ t = _y
    /\ 0 <= _y < W32.modulus
    ==>
       adrs_of res = setTypeAndClear _a _y ].
proof.
proc.                                                                                            (* replace the procedure by its body *)
unroll for ^while.                                                                               (* write out the two iterations of the loop (i = 2, 3): no loop left *)
auto.                                                                                            (* compute the final adrs backwards: the post over the start memory *)
move=> &hr [<- [<- hy]].                                                                         (* take the start memory; replace _a and _y; hy: 0 <= t < 2^32 *)
rewrite (clear64 _ 16) //.                                                                       (* the 64-bit zero write at byte 16 clears words 4 and 5 *)
rewrite (clear64 _ 24) //=.                                                                      (* at byte 24: words 6 and 7 *)
rewrite /adrs_of /setTypeAndClear /to_list /mkseq -iotaredE /= !get_setE //= /slice /flatten /=. (* both sides as lists: word 4 is the type, words 5 to 7 are zero *)
rewrite drop0 !take_cat !size_toByte4 /= take0 cats0.                                            (* slice a 0 16 keeps words 0 to 3 *)
rewrite W32.of_uintK (modz_small t{hr}) 1:/#.                                                    (* the type fits in a word: to_uint (of_int t) = t *)
rewrite !toByte0 //.                                                                             (* toByte 0 n is n zero bytes, on both sides *)
by rewrite !cat_nseq // cats0 -!catA.                                                            (* three times four zero bytes are twelve: both sides are equal *)
qed.

(* Completeness: __adrs_set_type_and_clear always terminates, with the result of the
   specification (total correctness: setTypeAndClear_terminates and
   setTypeAndClear_correct together). *)
lemma setTypeAndClear_complete (_a : adrs) (_y : int) :
  phoare [ M.__adrs_set_type_and_clear :
       adrs_of adrs = _a
    /\ t = _y
    /\ 0 <= _y < W32.modulus
    ==>
       adrs_of res = setTypeAndClear _a _y ] = 1%r.
proof. by conseq setTypeAndClear_terminates (setTypeAndClear_correct _a _y). qed.

(* ------------------------------------------------------------------ *)
(* Table 1: ADRS.setKeyPairAddress(i) sets the key pair address (bytes 20 to
   23, word 5).

   formosa-xmss: none (RFC 8391's set_ots_addr is the same word; inlined
   there). *)

(* Termination: __adrs_set_key_pair_addr always terminates. *)
lemma setKeyPairAddress_terminates : islossless M.__adrs_set_key_pair_addr.
proof.
proc. (* replace the procedure by its body *)
auto. (* one word write, adrs[5] <- keypair: straight-line code, which always terminates *)
qed.

(* Correctness: if __adrs_set_key_pair_addr terminates, its result is the one of the
   specification (partial correctness). *)
lemma setKeyPairAddress_correct (_a : adrs) (_i : int) :
  hoare [ M.__adrs_set_key_pair_addr :
       adrs_of adrs = _a
    /\ to_uint keypair = _i
    ==>
       adrs_of res = setKeyPairAddress _a _i ].
proof.
proc.                                                             (* replace the procedure by its body *)
auto.                                                             (* compute the final adrs backwards: adrs.[5 <- keypair] in the post *)
move=> &hr [<- <-].                                               (* take the start memory; replace _a and _i by what the pre says they are *)
rewrite /adrs_of /setKeyPairAddress /to_list /mkseq -iotaredE /=. (* both sides as lists: the eight words' encodings, and setKeyPairAddress as slices of them *)
rewrite !get_setE //=.                                            (* word 5 is now keypair, the other words are unchanged *)
rewrite /slice /flatten /=.                                       (* slice as take and drop, flatten as ++ *)
rewrite ?drop0 ?take_cat ?drop_cat ?size_toByte4 /=.              (* slice a 0 20 keeps words 0 to 4; slice a 24 32 skips the 24 bytes of words 0 to 5 *)
rewrite ?take0 ?drop0 ?take_oversize ?size_cat ?size_toByte4 //.  (* drop the empty take/drop and keep the whole rest *)
by rewrite ?cats0 -?catA.                                         (* both sides are the same list, up to [] and the bracketing of ++ *)
qed.

(* Completeness: __adrs_set_key_pair_addr always terminates, with the result of the
   specification (total correctness: setKeyPairAddress_terminates and
   setKeyPairAddress_correct together). *)
lemma setKeyPairAddress_complete (_a : adrs) (_i : int) :
  phoare [ M.__adrs_set_key_pair_addr :
       adrs_of adrs = _a
    /\ to_uint keypair = _i
    ==>
       adrs_of res = setKeyPairAddress _a _i ] = 1%r.
proof. by conseq setKeyPairAddress_terminates (setKeyPairAddress_correct _a _i). qed.

(* ------------------------------------------------------------------ *)
(* Table 1: ADRS.setTreeHeight(z), that is setChainAddress(z): bytes 24 to
   27, word 6. The implementation's __adrs_set_chain_addr writes the same
   word, but no extracted procedure calls it (the WOTS+ chains set the chain
   address in their x4/x8 lanes), so this lemma covers both.

   formosa-xmss: none (set_tree_height is inlined). *)

(* Termination: __adrs_set_tree_height always terminates. *)
lemma setTreeHeight_terminates : islossless M.__adrs_set_tree_height.
proof.
proc. (* replace the procedure by its body *)
auto. (* one word write, adrs[6] <- height: straight-line code, which always terminates *)
qed.

(* Correctness: if __adrs_set_tree_height terminates, its result is the one of the
   specification (partial correctness). *)
lemma setTreeHeight_correct (_a : adrs) (_z : int) :
  hoare [ M.__adrs_set_tree_height :
       adrs_of adrs = _a
    /\ to_uint height = _z
    ==>
       adrs_of res = setTreeHeight _a _z ].
proof.
proc.                                                            (* replace the procedure by its body *)
auto.                                                            (* compute the final adrs backwards: adrs.[6 <- height] in the post *)
move=> &hr [<- <-].                                              (* take the start memory; replace _a and _z by what the pre says they are *)
rewrite /adrs_of /setChainAddress /to_list /mkseq -iotaredE /=.  (* both sides as lists: the eight words' encodings, and setTreeHeight (= setChainAddress) as slices of them *)
rewrite !get_setE //=.                                           (* word 6 is now height, the other words are unchanged *)
rewrite /slice /flatten /=.                                      (* slice as take and drop, flatten as ++ *)
rewrite ?drop0 ?take_cat ?drop_cat ?size_toByte4 /=.             (* slice a 0 24 keeps words 0 to 5; slice a 28 32 skips the 28 bytes of words 0 to 6 *)
rewrite ?take0 ?drop0 ?take_oversize ?size_cat ?size_toByte4 //. (* drop the empty take/drop and keep the whole rest *)
by rewrite ?cats0 -?catA.                                        (* both sides are the same list, up to [] and the bracketing of ++ *)
qed.

(* Completeness: __adrs_set_tree_height always terminates, with the result of the
   specification (total correctness: setTreeHeight_terminates and
   setTreeHeight_correct together). *)
lemma setTreeHeight_complete (_a : adrs) (_z : int) :
  phoare [ M.__adrs_set_tree_height :
       adrs_of adrs = _a
    /\ to_uint height = _z
    ==>
       adrs_of res = setTreeHeight _a _z ] = 1%r.
proof. by conseq setTreeHeight_terminates (setTreeHeight_correct _a _z). qed.

(* ------------------------------------------------------------------ *)
(* Table 1: ADRS.setTreeIndex(i), that is setHashAddress(i): bytes 28 to 31,
   word 7. As for setTreeHeight, this lemma also covers setHashAddress.

   formosa-xmss: none (set_tree_index is inlined). *)

(* Termination: __adrs_set_tree_index always terminates. *)
lemma setTreeIndex_terminates : islossless M.__adrs_set_tree_index.
proof.
proc. (* replace the procedure by its body *)
auto. (* one word write, adrs[7] <- treeindex: straight-line code, which always terminates *)
qed.

(* Correctness: if __adrs_set_tree_index terminates, its result is the one of the
   specification (partial correctness). *)
lemma setTreeIndex_correct (_a : adrs) (_i : int) :
  hoare [ M.__adrs_set_tree_index :
       adrs_of adrs = _a
    /\ to_uint treeindex = _i
    ==>
       adrs_of res = setTreeIndex _a _i ].
proof.
proc.                                                            (* replace the procedure by its body *)
auto.                                                            (* compute the final adrs backwards: adrs.[7 <- treeindex] in the post *)
move=> &hr [<- <-].                                              (* take the start memory; replace _a and _i by what the pre says they are *)
rewrite /adrs_of /setHashAddress /to_list /mkseq -iotaredE /=.   (* both sides as lists: the eight words' encodings, and setTreeIndex (= setHashAddress) as slices of them *)
rewrite !get_setE //=.                                           (* word 7 is now treeindex, the other words are unchanged *)
rewrite /slice /flatten /=.                                      (* slice as take and drop, flatten as ++ *)
rewrite ?drop0 ?take_cat ?drop_cat ?size_toByte4 /=.             (* slice a 0 28 keeps the 28 bytes of words 0 to 6; nothing follows word 7 *)
rewrite ?take0 ?drop0 ?take_oversize ?size_cat ?size_toByte4 //. (* drop the empty take/drop and keep the whole rest *)
by rewrite ?cats0 -?catA.                                        (* both sides are the same list, up to [] and the bracketing of ++ *)
qed.

(* Completeness: __adrs_set_tree_index always terminates, with the result of the
   specification (total correctness: setTreeIndex_terminates and
   setTreeIndex_correct together). *)
lemma setTreeIndex_complete (_a : adrs) (_i : int) :
  phoare [ M.__adrs_set_tree_index :
       adrs_of adrs = _a
    /\ to_uint treeindex = _i
    ==>
       adrs_of res = setTreeIndex _a _i ] = 1%r.
proof. by conseq setTreeIndex_terminates (setTreeIndex_correct _a _i). qed.

(* ------------------------------------------------------------------ *)
(* Table 1: ADRS.getKeyPairAddress() reads the key pair address. *)

(* Termination: __adrs_get_key_pair_addr always terminates. *)
lemma getKeyPairAddress_terminates : islossless M.__adrs_get_key_pair_addr.
proof.
proc. (* replace the procedure by its body *)
auto. (* one word read, adrs[5]: straight-line code, which always terminates *)
qed.

(* Correctness: if __adrs_get_key_pair_addr terminates, its result is the one of the
   specification (partial correctness). *)
lemma getKeyPairAddress_correct (_a : adrs) :
  hoare [ M.__adrs_get_key_pair_addr :
       adrs_of adrs = _a
    ==>
       to_uint res = getKeyPairAddress _a ].
proof.
proc.                                                                                (* replace the procedure by its body *)
auto.                                                                                (* the result is adrs.[5] *)
move=> &hr <-.                                                                       (* take the start memory; replace _a by adrs_of adrs *)
rewrite /adrs_of /getKeyPairAddress /to_list /mkseq -iotaredE /= /slice /flatten /=. (* both sides as lists of the eight words' encodings *)
rewrite !drop_cat !size_toByte4 /= drop0 take_cat size_toByte4 /= take0 cats0.       (* the slice of bytes 20 .. 23 is the encoding of word 5 *)
rewrite toInt_toByte // modz_small //.                                               (* toInt undoes toByte, modulo 256^4 ... *)
by move: (W32.to_uint_cmp adrs{hr}.[5]) => /= /#.                                    (* ... and a word is already below 2^32 *)
qed.

(* Completeness: __adrs_get_key_pair_addr always terminates, with the result of the
   specification (total correctness: getKeyPairAddress_terminates and
   getKeyPairAddress_correct together). *)
lemma getKeyPairAddress_complete (_a : adrs) :
  phoare [ M.__adrs_get_key_pair_addr :
       adrs_of adrs = _a
    ==>
       to_uint res = getKeyPairAddress _a ] = 1%r.
proof. by conseq getKeyPairAddress_terminates (getKeyPairAddress_correct _a). qed.

(* ------------------------------------------------------------------ *)
(* Table 1: ADRS.getTreeIndex() reads the tree index.

   formosa-xmss: Address.get_tree_index (an op, no lemma about the code). *)

(* Termination: __adrs_get_tree_index always terminates. *)
lemma getTreeIndex_terminates : islossless M.__adrs_get_tree_index.
proof.
proc. (* replace the procedure by its body *)
auto. (* one word read, adrs[7]: straight-line code, which always terminates *)
qed.

(* Correctness: if __adrs_get_tree_index terminates, its result is the one of the
   specification (partial correctness). *)
lemma getTreeIndex_correct (_a : adrs) :
  hoare [ M.__adrs_get_tree_index :
       adrs_of adrs = _a
    ==>
       to_uint res = getTreeIndex _a ].
proof.
proc.                                                                           (* replace the procedure by its body *)
auto.                                                                           (* the result is adrs.[7] *)
move=> &hr <-.                                                                  (* take the start memory; replace _a by adrs_of adrs *)
rewrite /adrs_of /getTreeIndex /to_list /mkseq -iotaredE /= /slice /flatten /=. (* both sides as lists of the eight words' encodings *)
rewrite !drop_cat !size_toByte4 /= drop0 cats0 take_oversize ?size_toByte4 //.  (* the slice of bytes 28 .. 31 is the encoding of word 7 *)
rewrite toInt_toByte // modz_small //.                                          (* toInt undoes toByte, modulo 256^4 ... *)
by move: (W32.to_uint_cmp adrs{hr}.[7]) => /= /#.                               (* ... and a word is already below 2^32 *)
qed.

(* Completeness: __adrs_get_tree_index always terminates, with the result of the
   specification (total correctness: getTreeIndex_terminates and
   getTreeIndex_correct together). *)
lemma getTreeIndex_complete (_a : adrs) :
  phoare [ M.__adrs_get_tree_index :
       adrs_of adrs = _a
    ==>
       to_uint res = getTreeIndex _a ] = 1%r.
proof. by conseq getTreeIndex_terminates (getTreeIndex_correct _a). qed.

(* ------------------------------------------------------------------ *)
(* Section 11.2: ADRS^c, the 22-byte compressed address of the SHA2
   instantiations: layer byte, 8 tree address bytes, type byte, last 12
   bytes.

   formosa-xmss: none (RFC 8391 does not compress addresses). *)

(* Termination: __adrs_compress always terminates. *)
lemma compress_terminates : islossless M.__adrs_compress.
proof.
proc. (* replace the procedure by its body *)
auto. (* byte and word copies into ADRS^c: straight-line code, which always terminates *)
qed.

(* Correctness: if __adrs_compress terminates, its result is the one of the
   specification (partial correctness). *)
lemma compress_correct (_a : adrs) :
  hoare [ M.__adrs_compress :
       adrs_of adrs = _a
    ==>
       to_list res = compress _a ].
proof.
proc.                                                                                            (* replace the procedure by its body *)
auto.                                                                                            (* compute the final ADRS^c backwards: the post over the start memory *)
move=> &hr <-.                                                                                   (* take the start memory; replace _a by adrs_of adrs *)
rewrite !store32_22 //=.                                                                         (* each 32-bit store writes the four bytes of its word *)
rewrite !truncateu8_bits8 !bswap32_bits8 //=.                                                    (* byte stores keep the low byte; stored words are byte-swapped *)
rewrite /compress /adrs_of /to_list /mkseq -!iotaredE /= !toByte_w32 /w32_be /flatten /slice /=. (* both sides as explicit lists: the 22 written bytes, and compress as bytes 3, 8 .. 15, 19, 20 .. 31 *)
by rewrite /rev /catrev /=.                                                                      (* compute the big-endian byte order of each word: the bytes match one by one *)
qed.

(* Completeness: __adrs_compress always terminates, with the result of the
   specification (total correctness: compress_terminates and
   compress_correct together). *)
lemma compress_complete (_a : adrs) :
  phoare [ M.__adrs_compress :
       adrs_of adrs = _a
    ==>
       to_list res = compress _a ] = 1%r.
proof. by conseq compress_terminates (compress_correct _a). qed.

(* ------------------------------------------------------------------ *)
(* Supporting lemmas, for WotsT, XmssT, HtT and ForsT. *)

(* The copy of an ADRS always terminates: four 64-bit words. *)
lemma adrs_clone_ll : islossless M.__adrs_clone.
proof.
proc.                      (* replace the procedure by its body *)
while (true) (4 - i).      (* the words: variant 4 - i *)
- by move=> z; auto => /#. (* one word: the variant decreases *)
by auto => /#.             (* the loop ends *)
qed.

(* The copy of an ADRS is that ADRS. *)
lemma adrs_clone_correct (_a : W32.t Array8.t) :
  hoare [ M.__adrs_clone : adrs = _a ==> res = _a ].
proof.
proc.                                                                                  (* replace the procedure by its body *)
while (adrs = _a /\ 0 <= i <= 4 /\ forall j, 0 <= j < 2 * i => adrs_new.[j] = _a.[j]). (* words below 2i are copied *)
- auto => &hr [#] -> hi0 _ hprev hi4 /=.                                               (* one 64-bit word *)
  rewrite (copy64 _a adrs_new{hr} i{hr}) 1:/#.                                         (* it sets words 2i and 2i + 1 (AdrsProps) *)
  split; 1: smt().                                                                     (* the counter stays in range *)
  move=> j hj.                                                                         (* word j below 2(i + 1) *)
  rewrite !get_setE 1,2:/#.                                                            (* as ifs *)
  smt().                                                                               (* a new word, or an old one by the invariant *)
auto => &hr -> /=.                                                                     (* the loop entry and exit *)
split; 1: smt().                                                                       (* the invariant holds at entry *)
move=> a i hi [#] _ hi4 h.                                                             (* at exit, i = 4 *)
apply Array8.tP => j hj.                                                               (* compare word by word *)
smt().                                                                                 (* all 8 words are copied *)
qed.

(* The compressed ADRS in eight lanes always terminates: one compression,
   then seven copies of it. *)
lemma adrsc_x8_ll : islossless M.__adrsc_x8.
proof.
proc.                      (* replace the procedure by its body *)
while (true) (8 - j).      (* the copies: variant 8 - j *)
- by move=> z; auto => /#. (* one copy: the variant decreases *)
wp.                        (* the first lane and its words *)
call compress_terminates.  (* the compression terminates *)
by auto => /#.             (* the loop ends *)
qed.

(* Setting the chain address of the eight lanes always terminates ... *)
lemma adrsc_x8_set_chain_addr_ll : islossless M.__adrsc_x8_set_chain_addr.
proof.
proc.                      (* replace the procedure by its body *)
while (true) (8 - j).      (* the lanes: variant 8 - j *)
- by move=> z; auto => /#. (* one lane: the variant decreases *)
by auto => /#.             (* the loop ends *)
qed.

(* ... and so does setting their hash address. *)
lemma adrsc_x8_set_hash_addr_ll : islossless M.__adrsc_x8_set_hash_addr.
proof.
proc.                      (* replace the procedure by its body *)
while (true) (8 - j).      (* the lanes: variant 8 - j *)
- by move=> z; auto => /#. (* one lane: the variant decreases *)
by auto => /#.             (* the loop ends *)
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
   and 20 start from.

   formosa-xmss: Correctness_Address.zero_addr_res (__zero_address_; the
   same eight zero words). *)

(* Termination: __adrs_init always terminates. *)
lemma adrs_zero_terminates : islossless M.__adrs_init.
proof.
proc.                 (* replace the procedure by its body *)
while (true) (4 - i). (* loop rule: invariant true, variant 4 - i (two goals) *)
- move=> z.           (* goal 1, the loop body: z is the value of 4 - i before it *)
  auto.               (* zero 64-bit word i (ADRS words 2i, 2i+1); i grows by 1, and the body terminates *)
  smt().              (* so 4 - i ends below z *)
- auto.               (* goal 2, the code before the loop: i <- 0, terminates *)
  smt().              (* once 4 - i <= 0, i < 4 is false: the loop has stopped *)
qed.

(* Correctness: if __adrs_init terminates, its result is the one of the
   specification (partial correctness). *)
lemma adrs_zero_correct :
  hoare [ M.__adrs_init :
       true
    ==>
       adrs_of res = toByte 0 32 ].
proof.
proc.                                               (* replace the procedure by its body *)
unroll for 2.                                       (* write out the four iterations of the loop: no loop left *)
auto.                                               (* compute the final adrs backwards: the post as a formula over the start memory *)
move=> &hr _.                                       (* take the start memory hr; the precondition true is of no use *)
rewrite (clear64 _ 0) //.                           (* the 64-bit zero write at byte 0 clears words 0 and 1 *)
rewrite (clear64 _ 8) //.                           (* at byte 8: words 2 and 3 *)
rewrite (clear64 _ 16) //.                          (* at byte 16: words 4 and 5 *)
rewrite (clear64 _ 24) //=.                         (* at byte 24: words 6 and 7 *)
rewrite /adrs_of /to_list /mkseq -iotaredE /=.      (* adrs_of as the list of the eight words' encodings *)
rewrite !get_setE //=.                              (* every word is now zero, so each encoding is toByte 0 4 *)
rewrite !toByteE // /be_bytes /mkseq -!iotaredE /=. (* toByte 0 n is n zero bytes, on both sides *)
by rewrite /flatten /=.                             (* eight times four zero bytes are 32 zero bytes *)
qed.

(* Completeness: __adrs_init always terminates, with the result of the
   specification (total correctness: adrs_zero_terminates and
   adrs_zero_correct together). *)
lemma adrs_zero_complete :
  phoare [ M.__adrs_init :
       true
    ==>
       adrs_of res = toByte 0 32 ] = 1%r.
proof. by conseq adrs_zero_terminates (adrs_zero_correct). qed.

(* ------------------------------------------------------------------ *)
(* Table 1: ADRS.setLayerAddress(l) sets the layer address (bytes 0 to 3,
   word 0).

   formosa-xmss: none as a lemma (set_layer_addr is inlined in its proofs);
   the word layout is the one of RFC 8391, so the address lemmas of
   Correctness_Address carry over. *)

(* Termination: __adrs_set_layer_addr always terminates. *)
lemma setLayerAddress_terminates : islossless M.__adrs_set_layer_addr.
proof.
proc. (* replace the procedure by its body *)
auto. (* one word write, adrs[0] <- layer: straight-line code, which always terminates *)
qed.

(* Correctness: if __adrs_set_layer_addr terminates, its result is the one of the
   specification (partial correctness). *)
lemma setLayerAddress_correct (_a : adrs) (_l : int) :
  hoare [ M.__adrs_set_layer_addr :
       adrs_of adrs = _a
    /\ to_uint layer = _l
    ==>
       adrs_of res = setLayerAddress _a _l ].
proof.
proc.                                                            (* replace the procedure by its body *)
auto.                                                            (* compute the final adrs backwards: adrs.[0 <- layer] in the post *)
move=> &hr [<- <-].                                              (* take the start memory; replace _a and _l by what the pre says they are *)
rewrite /adrs_of /setLayerAddress /to_list /mkseq -iotaredE /=.  (* both sides as lists: the eight words' encodings, and setLayerAddress as slices of them *)
rewrite !get_setE //=.                                           (* word 0 is now layer, the other words are unchanged *)
rewrite /slice /flatten /=.                                      (* slice as take and drop, flatten as ++ *)
rewrite ?drop0 ?take_cat ?drop_cat ?size_toByte4 /=.             (* slice a 0 0 is empty; slice a 4 32 skips the 4 bytes of word 0 *)
by rewrite ?take0 ?drop0 ?take_oversize ?size_cat ?size_toByte4. (* drop the empty slice and keep the whole rest: both sides are equal *)
qed.

(* Completeness: __adrs_set_layer_addr always terminates, with the result of the
   specification (total correctness: setLayerAddress_terminates and
   setLayerAddress_correct together). *)
lemma setLayerAddress_complete (_a : adrs) (_l : int) :
  phoare [ M.__adrs_set_layer_addr :
       adrs_of adrs = _a
    /\ to_uint layer = _l
    ==>
       adrs_of res = setLayerAddress _a _l ] = 1%r.
proof. by conseq setLayerAddress_terminates (setLayerAddress_correct _a _l). qed.

(* ------------------------------------------------------------------ *)
(* Table 1: ADRS.setTreeAddress(t) sets the 12-byte tree address (bytes 4 to
   15, words 1 to 3, most significant word first).

   formosa-xmss: none (XMSS has a 64-bit tree address, set_tree_addr is
   inlined). *)

(* Termination: __adrs_set_tree_addr always terminates. *)
lemma setTreeAddress_terminates : islossless M.__adrs_set_tree_addr.
proof.
proc.                 (* replace the procedure by its body *)
while (true) (3 - i). (* loop rule: invariant true, variant 3 - i (two goals) *)
- move=> z.           (* goal 1, the loop body: z is the value of 3 - i before it *)
  auto.               (* copy tree word i to ADRS word 1 + i; i grows by 1, and the body terminates *)
  smt().              (* so 3 - i ends below z *)
- auto.               (* goal 2, the code before the loop: i <- 0, terminates *)
  smt().              (* once 3 - i <= 0, i < 3 is false: the loop has stopped *)
qed.

(* Correctness: if __adrs_set_tree_addr terminates, its result is the one of the
   specification (partial correctness). *)
lemma setTreeAddress_correct (_a : adrs) (_t : int) :
  hoare [ M.__adrs_set_tree_addr :
       adrs_of adrs = _a
    /\ tree_of tree = _t
    ==>
       adrs_of res = setTreeAddress _a _t ].
proof.
proc.                                                   (* replace the procedure by its body *)
unroll for ^while.                                      (* write out the three iterations of the loop: no loop left *)
auto.                                                   (* compute the final adrs backwards: the post over the start memory *)
move=> &hr [<- <-].                                     (* take the start memory; replace _a and _t by what the pre says they are *)
rewrite /setTreeAddress toByte_tree_of.                 (* spec side: toByte(t, 12) is the three tree words' encodings *)
rewrite /adrs_of /to_list /mkseq -iotaredE /=.          (* program side: adrs_of as the list of the eight words' encodings *)
rewrite !get_setE //=.                                  (* words 1 to 3 are now the tree words, the others unchanged *)
rewrite /slice /flatten /=.                             (* slice as take and drop, flatten as ++ *)
rewrite drop0 take_size_cat ?size_toByte4 //.           (* slice a 0 4 is the encoding of word 0 *)
rewrite !drop_cat !size_toByte4 /=.                     (* slice a 16 32 skips the 16 bytes of words 0 to 3 ... *)
rewrite drop0 take_oversize ?size_cat ?size_toByte4 //. (* ... and keeps all 16 bytes of words 4 to 7 *)
by rewrite -!catA.                                      (* both sides are the same list, up to the bracketing of ++ *)
qed.

(* Completeness: __adrs_set_tree_addr always terminates, with the result of the
   specification (total correctness: setTreeAddress_terminates and
   setTreeAddress_correct together). *)
lemma setTreeAddress_complete (_a : adrs) (_t : int) :
  phoare [ M.__adrs_set_tree_addr :
       adrs_of adrs = _a
    /\ tree_of tree = _t
    ==>
       adrs_of res = setTreeAddress _a _t ] = 1%r.
proof. by conseq setTreeAddress_terminates (setTreeAddress_correct _a _t). qed.

(* ------------------------------------------------------------------ *)
(* Table 1: ADRS.setTypeAndClear(Y) sets the type (bytes 16 to 19, word 4)
   and clears the last 12 bytes (words 5 to 7).

   formosa-xmss: none (set_type does not clear in RFC 8391; the proof is a
   word-by-word computation as in Correctness_Address). *)

(* Termination: __adrs_set_type_and_clear always terminates. *)
lemma setTypeAndClear_terminates : islossless M.__adrs_set_type_and_clear.
proof.
proc.                 (* replace the procedure by its body *)
wp.                   (* consume the type assignment after the loop: the loop is now last *)
while (true) (4 - i). (* loop rule: invariant true, variant 4 - i (two goals) *)
- move=> z.           (* goal 1, the loop body: z is the value of 4 - i before it *)
  auto.               (* zero 64-bit word i (ADRS words 2i, 2i+1); i grows by 1, and the body terminates *)
  smt().              (* so 4 - i ends below z *)
- auto.               (* goal 2, the code before the loop: i <- 2, terminates *)
  smt().              (* once 4 - i <= 0, i < 4 is false: the loop has stopped *)
qed.

(* Correctness: if __adrs_set_type_and_clear terminates, its result is the one of the
   specification (partial correctness). *)
lemma setTypeAndClear_correct (_a : adrs) (_y : int) :
  hoare [ M.__adrs_set_type_and_clear :
       adrs_of adrs = _a
    /\ t = _y
    /\ 0 <= _y < W32.modulus
    ==>
       adrs_of res = setTypeAndClear _a _y ].
proof.
proc.                                                                                            (* replace the procedure by its body *)
unroll for ^while.                                                                               (* write out the two iterations of the loop (i = 2, 3): no loop left *)
auto.                                                                                            (* compute the final adrs backwards: the post over the start memory *)
move=> &hr [<- [<- hy]].                                                                         (* take the start memory; replace _a and _y; hy: 0 <= t < 2^32 *)
rewrite (clear64 _ 16) //.                                                                       (* the 64-bit zero write at byte 16 clears words 4 and 5 *)
rewrite (clear64 _ 24) //=.                                                                      (* at byte 24: words 6 and 7 *)
rewrite /adrs_of /setTypeAndClear /to_list /mkseq -iotaredE /= !get_setE //= /slice /flatten /=. (* both sides as lists: word 4 is the type, words 5 to 7 are zero *)
rewrite drop0 !take_cat !size_toByte4 /= take0 cats0.                                            (* slice a 0 16 keeps words 0 to 3 *)
rewrite W32.of_uintK (modz_small t{hr}) 1:/#.                                                    (* the type fits in a word: to_uint (of_int t) = t *)
rewrite !toByte0 //.                                                                             (* toByte 0 n is n zero bytes, on both sides *)
by rewrite !cat_nseq // cats0 -!catA.                                                            (* three times four zero bytes are twelve: both sides are equal *)
qed.

(* Completeness: __adrs_set_type_and_clear always terminates, with the result of the
   specification (total correctness: setTypeAndClear_terminates and
   setTypeAndClear_correct together). *)
lemma setTypeAndClear_complete (_a : adrs) (_y : int) :
  phoare [ M.__adrs_set_type_and_clear :
       adrs_of adrs = _a
    /\ t = _y
    /\ 0 <= _y < W32.modulus
    ==>
       adrs_of res = setTypeAndClear _a _y ] = 1%r.
proof. by conseq setTypeAndClear_terminates (setTypeAndClear_correct _a _y). qed.

(* ------------------------------------------------------------------ *)
(* Table 1: ADRS.setKeyPairAddress(i) sets the key pair address (bytes 20 to
   23, word 5).

   formosa-xmss: none (RFC 8391's set_ots_addr is the same word; inlined
   there). *)

(* Termination: __adrs_set_key_pair_addr always terminates. *)
lemma setKeyPairAddress_terminates : islossless M.__adrs_set_key_pair_addr.
proof.
proc. (* replace the procedure by its body *)
auto. (* one word write, adrs[5] <- keypair: straight-line code, which always terminates *)
qed.

(* Correctness: if __adrs_set_key_pair_addr terminates, its result is the one of the
   specification (partial correctness). *)
lemma setKeyPairAddress_correct (_a : adrs) (_i : int) :
  hoare [ M.__adrs_set_key_pair_addr :
       adrs_of adrs = _a
    /\ to_uint keypair = _i
    ==>
       adrs_of res = setKeyPairAddress _a _i ].
proof.
proc.                                                             (* replace the procedure by its body *)
auto.                                                             (* compute the final adrs backwards: adrs.[5 <- keypair] in the post *)
move=> &hr [<- <-].                                               (* take the start memory; replace _a and _i by what the pre says they are *)
rewrite /adrs_of /setKeyPairAddress /to_list /mkseq -iotaredE /=. (* both sides as lists: the eight words' encodings, and setKeyPairAddress as slices of them *)
rewrite !get_setE //=.                                            (* word 5 is now keypair, the other words are unchanged *)
rewrite /slice /flatten /=.                                       (* slice as take and drop, flatten as ++ *)
rewrite ?drop0 ?take_cat ?drop_cat ?size_toByte4 /=.              (* slice a 0 20 keeps words 0 to 4; slice a 24 32 skips the 24 bytes of words 0 to 5 *)
rewrite ?take0 ?drop0 ?take_oversize ?size_cat ?size_toByte4 //.  (* drop the empty take/drop and keep the whole rest *)
by rewrite ?cats0 -?catA.                                         (* both sides are the same list, up to [] and the bracketing of ++ *)
qed.

(* Completeness: __adrs_set_key_pair_addr always terminates, with the result of the
   specification (total correctness: setKeyPairAddress_terminates and
   setKeyPairAddress_correct together). *)
lemma setKeyPairAddress_complete (_a : adrs) (_i : int) :
  phoare [ M.__adrs_set_key_pair_addr :
       adrs_of adrs = _a
    /\ to_uint keypair = _i
    ==>
       adrs_of res = setKeyPairAddress _a _i ] = 1%r.
proof. by conseq setKeyPairAddress_terminates (setKeyPairAddress_correct _a _i). qed.

(* ------------------------------------------------------------------ *)
(* Table 1: ADRS.setTreeHeight(z), that is setChainAddress(z): bytes 24 to
   27, word 6. The implementation's __adrs_set_chain_addr writes the same
   word, but no extracted procedure calls it (the WOTS+ chains set the chain
   address in their x4/x8 lanes), so this lemma covers both.

   formosa-xmss: none (set_tree_height is inlined). *)

(* Termination: __adrs_set_tree_height always terminates. *)
lemma setTreeHeight_terminates : islossless M.__adrs_set_tree_height.
proof.
proc. (* replace the procedure by its body *)
auto. (* one word write, adrs[6] <- height: straight-line code, which always terminates *)
qed.

(* Correctness: if __adrs_set_tree_height terminates, its result is the one of the
   specification (partial correctness). *)
lemma setTreeHeight_correct (_a : adrs) (_z : int) :
  hoare [ M.__adrs_set_tree_height :
       adrs_of adrs = _a
    /\ to_uint height = _z
    ==>
       adrs_of res = setTreeHeight _a _z ].
proof.
proc.                                                            (* replace the procedure by its body *)
auto.                                                            (* compute the final adrs backwards: adrs.[6 <- height] in the post *)
move=> &hr [<- <-].                                              (* take the start memory; replace _a and _z by what the pre says they are *)
rewrite /adrs_of /setChainAddress /to_list /mkseq -iotaredE /=.  (* both sides as lists: the eight words' encodings, and setTreeHeight (= setChainAddress) as slices of them *)
rewrite !get_setE //=.                                           (* word 6 is now height, the other words are unchanged *)
rewrite /slice /flatten /=.                                      (* slice as take and drop, flatten as ++ *)
rewrite ?drop0 ?take_cat ?drop_cat ?size_toByte4 /=.             (* slice a 0 24 keeps words 0 to 5; slice a 28 32 skips the 28 bytes of words 0 to 6 *)
rewrite ?take0 ?drop0 ?take_oversize ?size_cat ?size_toByte4 //. (* drop the empty take/drop and keep the whole rest *)
by rewrite ?cats0 -?catA.                                        (* both sides are the same list, up to [] and the bracketing of ++ *)
qed.

(* Completeness: __adrs_set_tree_height always terminates, with the result of the
   specification (total correctness: setTreeHeight_terminates and
   setTreeHeight_correct together). *)
lemma setTreeHeight_complete (_a : adrs) (_z : int) :
  phoare [ M.__adrs_set_tree_height :
       adrs_of adrs = _a
    /\ to_uint height = _z
    ==>
       adrs_of res = setTreeHeight _a _z ] = 1%r.
proof. by conseq setTreeHeight_terminates (setTreeHeight_correct _a _z). qed.

(* ------------------------------------------------------------------ *)
(* Table 1: ADRS.setTreeIndex(i), that is setHashAddress(i): bytes 28 to 31,
   word 7. As for setTreeHeight, this lemma also covers setHashAddress.

   formosa-xmss: none (set_tree_index is inlined). *)

(* Termination: __adrs_set_tree_index always terminates. *)
lemma setTreeIndex_terminates : islossless M.__adrs_set_tree_index.
proof.
proc. (* replace the procedure by its body *)
auto. (* one word write, adrs[7] <- treeindex: straight-line code, which always terminates *)
qed.

(* Correctness: if __adrs_set_tree_index terminates, its result is the one of the
   specification (partial correctness). *)
lemma setTreeIndex_correct (_a : adrs) (_i : int) :
  hoare [ M.__adrs_set_tree_index :
       adrs_of adrs = _a
    /\ to_uint treeindex = _i
    ==>
       adrs_of res = setTreeIndex _a _i ].
proof.
proc.                                                            (* replace the procedure by its body *)
auto.                                                            (* compute the final adrs backwards: adrs.[7 <- treeindex] in the post *)
move=> &hr [<- <-].                                              (* take the start memory; replace _a and _i by what the pre says they are *)
rewrite /adrs_of /setHashAddress /to_list /mkseq -iotaredE /=.   (* both sides as lists: the eight words' encodings, and setTreeIndex (= setHashAddress) as slices of them *)
rewrite !get_setE //=.                                           (* word 7 is now treeindex, the other words are unchanged *)
rewrite /slice /flatten /=.                                      (* slice as take and drop, flatten as ++ *)
rewrite ?drop0 ?take_cat ?drop_cat ?size_toByte4 /=.             (* slice a 0 28 keeps the 28 bytes of words 0 to 6; nothing follows word 7 *)
rewrite ?take0 ?drop0 ?take_oversize ?size_cat ?size_toByte4 //. (* drop the empty take/drop and keep the whole rest *)
by rewrite ?cats0 -?catA.                                        (* both sides are the same list, up to [] and the bracketing of ++ *)
qed.

(* Completeness: __adrs_set_tree_index always terminates, with the result of the
   specification (total correctness: setTreeIndex_terminates and
   setTreeIndex_correct together). *)
lemma setTreeIndex_complete (_a : adrs) (_i : int) :
  phoare [ M.__adrs_set_tree_index :
       adrs_of adrs = _a
    /\ to_uint treeindex = _i
    ==>
       adrs_of res = setTreeIndex _a _i ] = 1%r.
proof. by conseq setTreeIndex_terminates (setTreeIndex_correct _a _i). qed.

(* ------------------------------------------------------------------ *)
(* Table 1: ADRS.getKeyPairAddress() reads the key pair address. *)

(* Termination: __adrs_get_key_pair_addr always terminates. *)
lemma getKeyPairAddress_terminates : islossless M.__adrs_get_key_pair_addr.
proof.
proc. (* replace the procedure by its body *)
auto. (* one word read, adrs[5]: straight-line code, which always terminates *)
qed.

(* Correctness: if __adrs_get_key_pair_addr terminates, its result is the one of the
   specification (partial correctness). *)
lemma getKeyPairAddress_correct (_a : adrs) :
  hoare [ M.__adrs_get_key_pair_addr :
       adrs_of adrs = _a
    ==>
       to_uint res = getKeyPairAddress _a ].
proof.
proc.                                                                                (* replace the procedure by its body *)
auto.                                                                                (* the result is adrs.[5] *)
move=> &hr <-.                                                                       (* take the start memory; replace _a by adrs_of adrs *)
rewrite /adrs_of /getKeyPairAddress /to_list /mkseq -iotaredE /= /slice /flatten /=. (* both sides as lists of the eight words' encodings *)
rewrite !drop_cat !size_toByte4 /= drop0 take_cat size_toByte4 /= take0 cats0.       (* the slice of bytes 20 .. 23 is the encoding of word 5 *)
rewrite toInt_toByte // modz_small //.                                               (* toInt undoes toByte, modulo 256^4 ... *)
by move: (W32.to_uint_cmp adrs{hr}.[5]) => /= /#.                                    (* ... and a word is already below 2^32 *)
qed.

(* Completeness: __adrs_get_key_pair_addr always terminates, with the result of the
   specification (total correctness: getKeyPairAddress_terminates and
   getKeyPairAddress_correct together). *)
lemma getKeyPairAddress_complete (_a : adrs) :
  phoare [ M.__adrs_get_key_pair_addr :
       adrs_of adrs = _a
    ==>
       to_uint res = getKeyPairAddress _a ] = 1%r.
proof. by conseq getKeyPairAddress_terminates (getKeyPairAddress_correct _a). qed.

(* ------------------------------------------------------------------ *)
(* Table 1: ADRS.getTreeIndex() reads the tree index.

   formosa-xmss: Address.get_tree_index (an op, no lemma about the code). *)

(* Termination: __adrs_get_tree_index always terminates. *)
lemma getTreeIndex_terminates : islossless M.__adrs_get_tree_index.
proof.
proc. (* replace the procedure by its body *)
auto. (* one word read, adrs[7]: straight-line code, which always terminates *)
qed.

(* Correctness: if __adrs_get_tree_index terminates, its result is the one of the
   specification (partial correctness). *)
lemma getTreeIndex_correct (_a : adrs) :
  hoare [ M.__adrs_get_tree_index :
       adrs_of adrs = _a
    ==>
       to_uint res = getTreeIndex _a ].
proof.
proc.                                                                           (* replace the procedure by its body *)
auto.                                                                           (* the result is adrs.[7] *)
move=> &hr <-.                                                                  (* take the start memory; replace _a by adrs_of adrs *)
rewrite /adrs_of /getTreeIndex /to_list /mkseq -iotaredE /= /slice /flatten /=. (* both sides as lists of the eight words' encodings *)
rewrite !drop_cat !size_toByte4 /= drop0 cats0 take_oversize ?size_toByte4 //.  (* the slice of bytes 28 .. 31 is the encoding of word 7 *)
rewrite toInt_toByte // modz_small //.                                          (* toInt undoes toByte, modulo 256^4 ... *)
by move: (W32.to_uint_cmp adrs{hr}.[7]) => /= /#.                               (* ... and a word is already below 2^32 *)
qed.

(* Completeness: __adrs_get_tree_index always terminates, with the result of the
   specification (total correctness: getTreeIndex_terminates and
   getTreeIndex_correct together). *)
lemma getTreeIndex_complete (_a : adrs) :
  phoare [ M.__adrs_get_tree_index :
       adrs_of adrs = _a
    ==>
       to_uint res = getTreeIndex _a ] = 1%r.
proof. by conseq getTreeIndex_terminates (getTreeIndex_correct _a). qed.

(* ------------------------------------------------------------------ *)
(* Section 11.2: ADRS^c, the 22-byte compressed address of the SHA2
   instantiations: layer byte, 8 tree address bytes, type byte, last 12
   bytes.

   formosa-xmss: none (RFC 8391 does not compress addresses). *)

(* Termination: __adrs_compress always terminates. *)
lemma compress_terminates : islossless M.__adrs_compress.
proof.
proc. (* replace the procedure by its body *)
auto. (* byte and word copies into ADRS^c: straight-line code, which always terminates *)
qed.

(* Correctness: if __adrs_compress terminates, its result is the one of the
   specification (partial correctness). *)
lemma compress_correct (_a : adrs) :
  hoare [ M.__adrs_compress :
       adrs_of adrs = _a
    ==>
       to_list res = compress _a ].
proof.
proc.                                                                                            (* replace the procedure by its body *)
auto.                                                                                            (* compute the final ADRS^c backwards: the post over the start memory *)
move=> &hr <-.                                                                                   (* take the start memory; replace _a by adrs_of adrs *)
rewrite !store32_22 //=.                                                                         (* each 32-bit store writes the four bytes of its word *)
rewrite !truncateu8_bits8 !bswap32_bits8 //=.                                                    (* byte stores keep the low byte; stored words are byte-swapped *)
rewrite /compress /adrs_of /to_list /mkseq -!iotaredE /= !toByte_w32 /w32_be /flatten /slice /=. (* both sides as explicit lists: the 22 written bytes, and compress as bytes 3, 8 .. 15, 19, 20 .. 31 *)
by rewrite /rev /catrev /=.                                                                      (* compute the big-endian byte order of each word: the bytes match one by one *)
qed.

(* Completeness: __adrs_compress always terminates, with the result of the
   specification (total correctness: compress_terminates and
   compress_correct together). *)
lemma compress_complete (_a : adrs) :
  phoare [ M.__adrs_compress :
       adrs_of adrs = _a
    ==>
       to_list res = compress _a ] = 1%r.
proof. by conseq compress_terminates (compress_correct _a). qed.

(* ------------------------------------------------------------------ *)
(* Supporting lemmas, for WotsT, XmssT, HtT and ForsT. *)

(* The copy of an ADRS always terminates: four 64-bit words. *)
lemma adrs_clone_ll : islossless M.__adrs_clone.
proof.
proc.                      (* replace the procedure by its body *)
while (true) (4 - i).      (* the words: variant 4 - i *)
- by move=> z; auto => /#. (* one word: the variant decreases *)
by auto => /#.             (* the loop ends *)
qed.

(* The copy of an ADRS is that ADRS. *)
lemma adrs_clone_correct (_a : W32.t Array8.t) :
  hoare [ M.__adrs_clone : adrs = _a ==> res = _a ].
proof.
proc.                                                                                  (* replace the procedure by its body *)
while (adrs = _a /\ 0 <= i <= 4 /\ forall j, 0 <= j < 2 * i => adrs_new.[j] = _a.[j]). (* words below 2i are copied *)
- auto => &hr [#] -> hi0 _ hprev hi4 /=.                                               (* one 64-bit word *)
  rewrite (copy64 _a adrs_new{hr} i{hr}) 1:/#.                                         (* it sets words 2i and 2i + 1 (AdrsProps) *)
  split; 1: smt().                                                                     (* the counter stays in range *)
  move=> j hj.                                                                         (* word j below 2(i + 1) *)
  rewrite !get_setE 1,2:/#.                                                            (* as ifs *)
  smt().                                                                               (* a new word, or an old one by the invariant *)
auto => &hr -> /=.                                                                     (* the loop entry and exit *)
split; 1: smt().                                                                       (* the invariant holds at entry *)
move=> a i hi [#] _ hi4 h.                                                             (* at exit, i = 4 *)
apply Array8.tP => j hj.                                                               (* compare word by word *)
smt().                                                                                 (* all 8 words are copied *)
qed.

(* The compressed ADRS in eight lanes always terminates: one compression,
   then seven copies of it. *)
lemma adrsc_x8_ll : islossless M.__adrsc_x8.
proof.
proc.                      (* replace the procedure by its body *)
while (true) (8 - j).      (* the copies: variant 8 - j *)
- by move=> z; auto => /#. (* one copy: the variant decreases *)
wp.                        (* the first lane and its words *)
call compress_terminates.  (* the compression terminates *)
by auto => /#.             (* the loop ends *)
qed.

(* Setting the chain address of the eight lanes always terminates ... *)
lemma adrsc_x8_set_chain_addr_ll : islossless M.__adrsc_x8_set_chain_addr.
proof.
proc.                      (* replace the procedure by its body *)
while (true) (8 - j).      (* the lanes: variant 8 - j *)
- by move=> z; auto => /#. (* one lane: the variant decreases *)
by auto => /#.             (* the loop ends *)
qed.

(* ... and so does setting their hash address. *)
lemma adrsc_x8_set_hash_addr_ll : islossless M.__adrsc_x8_set_hash_addr.
proof.
proc.                      (* replace the procedure by its body *)
while (true) (8 - j).      (* the lanes: variant 8 - j *)
- by move=> z; auto => /#. (* one lane: the variant decreases *)
by auto => /#.             (* the loop ends *)
qed.

end AdrsSha2lT.
