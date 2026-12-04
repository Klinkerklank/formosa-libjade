(* EncodingT.ec: the functional correctness of base_2b and the WOTS+ digits
   (FIPS 205 Algorithms 2 to 4).


   Every specification function f gets three lemmas about the Jasmin
   procedure that implements it:
     f_terminates : the procedure is lossless (it always terminates);
     f_correct    : a hoare judgment: if it terminates, the result is f's;
     f_complete   : a phoare judgment = 1: it terminates with f's result.
   f_complete follows from the other two (conseq f_terminates f_correct).

   The specification is FIPS 205 as FIPS205_Encoding.ec and FIPS205_WOTS.ec.
   The implementation is src/slhdsa/avx2/sct/common/misc/baseb.jinc and the
   checksum of wots/wots_{shake,sha2}.jinc.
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
require import FIPS205_WOTS FIPS205_XMSS FIPS205_Hypertree FIPS205_FORS FIPS205_Internal.
require import FIPS205_Encoding_Props FIPS205_Address_Props Validate_Params SlhdsaRepr EncodingProps.
require BaseShakeT BaseSha2sT BaseSha2lT.

(* toInt and toByte (Algorithms 2 and 3) have no procedure of their own:
   the implementation computes them inline (in __indices_to_regs, which the
   lemma split_digest of InternalT covers, and in the ADRS setters, whose
   lemmas of AdrsT relate the words to toByte through adrs_of). *)

(* ==================================================================== *)
(* Encoding, for the SHAKE parameter sets (SLH-DSA-SHAKE-128s/f, -192s/f,
   -256s/f). *)
abstract theory EncodingShakeT.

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
(* Algorithm 4: base_2b(M, lg_w, len_1): the len_1 base-w digits of the
   n-byte message a WOTS+ key signs (Algorithms 7 and 8, line 2).

   formosa-xmss: Correctness_WOTS.base_w_results_64 (64 digits of 32 bytes,
   w = 16): adapt the length to len_1 = 2n. *)

(* Termination: baseb_wots_m____base_b always terminates. *)
lemma base_2b_wots_msg_terminates : islossless M.baseb_wots_m____base_b.
proof.
proc.                                                    (* replace the procedure by its body *)
while (true) (spx_len1 - out).                           (* outer loop: one digit per pass, variant spx_len1 - out *)
- move=> z.                                              (* goal 1, the outer body: z is the value of spx_len1 - out before it *)
  wp.                                                    (* consume the code after the inner loop: the inner loop is now last *)
  while (true) (4 - to_uint bits).                       (* inner loop: read bytes until 4 bits are buffered *)
  + move=> z0.                                           (* inner goal 1, the inner body: z0 is the value of 4 - to_uint bits *)
    auto.                                                (* the body adds 8 to bits, and terminates *)
    move=> &hr [hb <-].                                  (* hb: bits < 4, as words *)
    rewrite W32.ultE /= in hb.                           (* hb as integers: to_uint bits < 4 *)
    rewrite W32.to_uintD_small /=; smt(W32.to_uint_cmp). (* bits + 8 does not wrap around, so the variant drops by 8 *)
  + auto.                                                (* inner goal 2: the inner loop has stopped *)
    move=> &hr [_ <-] b.                                 (* b: the value of bits when it stops *)
    rewrite W32.ultE /=.                                 (* the loop condition as integers *)
    smt().                                               (* variant <= 0 stops the loop; out + 1 lowers the outer variant *)
- auto.                                                  (* goal 2, the code before the outer loop: out <- 0, terminates *)
  smt().                                                 (* once spx_len1 - out <= 0, out < spx_len1 is false: the loop has stopped *)
qed.

(* Correctness: if baseb_wots_m____base_b terminates, its result is the one of the
   specification (partial correctness). *)
lemma base_2b_wots_msg_correct (_x : bytes) :
  hoare [ M.baseb_wots_m____base_b :
       to_list input = _x
    ==>
       map W32.to_uint (to_list res) = base_2b _x R.p.`lgw (len1 R.p) ].
proof.
have hlgw : R.p.`lgw = 4 by smt(p_family).                                                                                                           (* lg_w = 4 in every parameter set *)
have hlen1 : len1 R.p = spx_len1 by rewrite /len1 /spx_len1 /spx_n /cdiv hlgw; smt(p_family).                                                        (* len_1 is the model's spx_len1 *)
have hn : 0 < spx_n <= 32 by rewrite /spx_n; smt(p_family).                                                                                          (* n is at most 32 *)
have hl1 : spx_len1 = 2 * spx_n by rewrite /spx_len1; smt().                                                                                         (* len_1 = 2n: two digits per byte *)
proc.                                                                                                                                                (* replace the procedure by its body *)
while (0 <= out <= spx_len1
    /\ to_list input = _x
    /\ W64.to_uint in_0 = cdiv (out * 4) 8
    /\ W32.to_uint bits = 8 * cdiv (out * 4) 8 - out * 4
    /\ W32.to_uint total = be_int (take (cdiv (out * 4) 8) _x) %% 2 ^ 32
    /\ (forall k, 0 <= k < out => W32.to_uint baseb.[k] = digit _x 4 k)).                                                                            (* outer invariant: after out digits, in_0, bits and total are the state of Algorithm 4 (base_2b_state), and the out digits written are the spec's *)
- wp.                                                                                                                                                (* the outer body: consume the digit computation after the inner loop *)
  while (0 <= out < spx_len1
      /\ to_list input = _x
      /\ cdiv (out * 4) 8 <= W64.to_uint in_0 <= cdiv ((out + 1) * 4) 8
      /\ W32.to_uint bits = 8 * W64.to_uint in_0 - out * 4
      /\ W32.to_uint total = be_int (take (W64.to_uint in_0) _x) %% 2 ^ 32
      /\ (forall k, 0 <= k < out => W32.to_uint baseb.[k] = digit _x 4 k)).                                                                          (* inner invariant: between cdiv(out b, 8) and cdiv((out + 1) b, 8) bytes read, total their big-endian value mod 2^32 *)
  + auto.                                                                                                                                            (* the inner body: one more byte *)
    move=> &hr [[#] ho0 hoN hx hin0 hin1 hbits htot hk hb].                                                                                          (* the inner invariant, and hb: bits < b *)
    have hsx : size _x = spx_n by rewrite -hx size_to_list; smt().                                                                                   (* the input has spx_n bytes *)
    rewrite W32.ultE /= in hb.                                                                                                                       (* hb as integers *)
    have hlt : W64.to_uint in_0{hr} < cdiv ((out{hr} + 1) * 4) 8 by rewrite /cdiv; smt().                                                            (* fewer than b bits buffered: the byte to read is still part of this digit *)
    have hcn : cdiv ((out{hr} + 1) * 4) 8 <= spx_n by rewrite /cdiv; smt().                                                                          (* ... and inside the input *)
    have hi1 : W64.to_uint (in_0{hr} + W64.one) = W64.to_uint in_0{hr} + 1 by rewrite W64.to_uintD_small /=; smt().                                  (* in_0 + 1 does not wrap around *)
    have hb8 : W32.to_uint (bits{hr} + W32.of_int 8) = W32.to_uint bits{hr} + 8 by rewrite W32.to_uintD_small /=; smt().                             (* bits + 8 does not wrap around *)
    have hget : nth W8.zero _x (W64.to_uint in_0{hr}) = input{hr}.[W64.to_uint in_0{hr}] by rewrite -hx /to_list nth_mkseq //; smt(W64.to_uint_cmp). (* the byte read is byte in_0 of the input *)
    rewrite /= hi1 hb8 to_uint_acc8 htot -hget (be_int_take_succ _x) 1:/#.                                                                           (* total * 256 + byte, and be_int of one more byte *)
    do! split => //; 1..3: smt().                                                                                                                    (* the bounds and bits follow; the total is left *)
    by rewrite (_ : W32.modulus = 4294967296) // -modzDml modzMml modzDml mulzC.                                                                     (* reducing mod 2^32 before or after appending the byte is the same *)
  + skip.                                                                                                                                            (* between the loops: no code left *)
    move=> &hr [[#] ho0 hoN0 hx hin hbits htot hk] hoN.                                                                                              (* the outer invariant, and out < N *)
    have hmono : cdiv (out{hr} * 4) 8 <= cdiv ((out{hr} + 1) * 4) 8 by rewrite /cdiv; apply leq_div2r => /#.                                         (* the bytes needed grow with the digits *)
    split.                                                                                                                                           (* entering the inner loop, and leaving it *)
    * rewrite hin.                                                                                                                                   (* entering: in_0 is cdiv(out b, 8) ... *)
      by do! split => //.                                                                                                                            (* ... so the inner invariant holds *)
    * move=> b1 i1 t1 hb [#] _ _ _ hi0 hi1 hb1 ht1 _ /=.                                                                                             (* leaving: bits, in_0, total when the inner loop stops *)
      rewrite W32.ultE /= in hb.                                                                                                                     (* hb: bits >= b, as integers *)
      have hi : W64.to_uint i1 = cdiv ((out{hr} + 1) * 4) 8 by move: hi1 hb; rewrite hb1 /cdiv; smt().                                               (* so exactly cdiv((out + 1) b, 8) bytes are read *)
      have hbs : W32.to_uint (b1 - W32.of_int 4) = W32.to_uint b1 - 4 by rewrite W32.to_uintB ?W32.uleE /=; smt().                                   (* bits - b does not wrap around *)
      have hsb : 0 <= W32.to_uint (b1 - W32.of_int 4) < 8 by rewrite hbs hb1 hi /cdiv; smt().                                                        (* the bits left over: fewer than 8 *)
      have hdig := digit_word t1 (b1 - W32.of_int 4) 4 _ _; 1,2: smt().                                                                              (* the word written is total / 2^(bits - b) mod 2^b *)
      rewrite /= in hdig.                                                                                                                            (* with the mask 2^b - 1 computed *)
      split; 1: smt().                                                                                                                               (* out + 1 <= N *)
      split; 1: done.                                                                                                                                (* the input is unchanged *)
      split; 1: done.                                                                                                                                (* in_0 is cdiv((out + 1) b, 8) *)
      split; 1: by rewrite hbs hb1 hi; ring.                                                                                                         (* bits is 8 in_0 - (out + 1) b *)
      split; 1: by rewrite ht1 -hi.                                                                                                                  (* total is unchanged *)
      move=> k hk1.                                                                                                                                  (* digit k of the output *)
      rewrite get_setE 1:/#.                                                                                                                         (* the one just written, or an earlier one *)
      case: (k = out{hr}) => hko; last by apply hk => /#.                                                                                            (* an earlier one: the invariant *)
      rewrite hdig ht1 hbs hb1 hi hko /FIPS205_Encoding_Props.digit /=.                                                                              (* the new one: both sides as integers *)
      have -> : 8 * cdiv ((out{hr} + 1) * 4) 8 - out{hr} * 4 - 4 = 8 * cdiv ((out{hr} + 1) * 4) 8 - (out{hr} + 1) * 4 by ring.                       (* the same shift on both sides *)
      rewrite (_ : 16 = 2 ^ 4) // (_ : 4294967296 = 2 ^ 32) // mod32_window //; smt().                                                               (* the window lies below bit 32, so cutting total to 32 bits changes nothing *)
- auto.                                                                                                                                              (* the code before the outer loop *)
  move=> &hr hx.                                                                                                                                     (* the start memory, and the input is _x *)
  split; 1: by rewrite /cdiv /= /be_int take0 /=; smt().                                                                                             (* no digits yet: nothing read, total 0 *)
  move=> bb b0 i0 o0 t0 hstop [#] ho0 hoN _ _ _ _ hdk.                                                                                               (* after the outer loop: out = N *)
  have hsx : size _x = spx_n by rewrite -hx size_to_list; smt().                                                                                     (* the input has spx_n bytes *)
  rewrite hlgw hlen1 (base_2bE _x 4 spx_len1) //.                                                                                                    (* the spec's base_2b as its N closed-form digits *)
  + rewrite hsx hl1 /cdiv; smt().                                                                                                                    (* the input holds the bytes base_2b reads *)
  apply (eq_from_nth 0); 1: by rewrite size_map size_to_list size_mkseq; smt().                                                                      (* equal lists: same size ... *)
  move=> j; rewrite size_map size_to_list => hj.                                                                                                     (* ... and the same digit j *)
  rewrite (nth_map W32.zero) 1:size_to_list 1:/# nth_mkseq 1:/#.                                                                                     (* digit j of the output array *)
  rewrite nth_mkseq 1:/# /=.                                                                                                                         (* digit j of the spec *)
  by apply hdk => /#.                                                                                                                                (* the invariant at out = N *)
qed.

(* Completeness: baseb_wots_m____base_b always terminates, with the result of the
   specification (total correctness: base_2b_wots_msg_terminates and
   base_2b_wots_msg_correct together). *)
lemma base_2b_wots_msg_complete (_x : bytes) :
  phoare [ M.baseb_wots_m____base_b :
       to_list input = _x
    ==>
       map W32.to_uint (to_list res) = base_2b _x R.p.`lgw (len1 R.p) ] = 1%r.
proof. by conseq base_2b_wots_msg_terminates (base_2b_wots_msg_correct _x). qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 4: base_2b(toByte(csum, 2), lg_w, len_2): the len_2 = 3 base-w
   digits of the checksum (Algorithms 7 and 8, line 7).

   formosa-xmss: Correctness_WOTS.base_w_results_3 (3 digits of 2 bytes):
   reusable almost as is. *)

(* Termination: baseb_wots_c____base_b always terminates. *)
lemma base_2b_wots_csum_terminates : islossless M.baseb_wots_c____base_b.
proof.
proc.                                                    (* replace the procedure by its body *)
while (true) (3 - out).                                  (* outer loop: one digit per pass, variant 3 - out *)
- move=> z.                                              (* goal 1, the outer body: z is the value of 3 - out before it *)
  wp.                                                    (* consume the code after the inner loop: the inner loop is now last *)
  while (true) (4 - to_uint bits).                       (* inner loop: read bytes until 4 bits are buffered *)
  + move=> z0.                                           (* inner goal 1, the inner body: z0 is the value of 4 - to_uint bits *)
    auto.                                                (* the body adds 8 to bits, and terminates *)
    move=> &hr [hb <-].                                  (* hb: bits < 4, as words *)
    rewrite W32.ultE /= in hb.                           (* hb as integers: to_uint bits < 4 *)
    rewrite W32.to_uintD_small /=; smt(W32.to_uint_cmp). (* bits + 8 does not wrap around, so the variant drops by 8 *)
  + auto.                                                (* inner goal 2: the inner loop has stopped *)
    move=> &hr [_ <-] b.                                 (* b: the value of bits when it stops *)
    rewrite W32.ultE /=.                                 (* the loop condition as integers *)
    smt().                                               (* variant <= 0 stops the loop; out + 1 lowers the outer variant *)
- auto.                                                  (* goal 2, the code before the outer loop: out <- 0, terminates *)
  smt().                                                 (* once 3 - out <= 0, out < 3 is false: the loop has stopped *)
qed.

(* Correctness: if baseb_wots_c____base_b terminates, its result is the one of the
   specification (partial correctness). *)
lemma base_2b_wots_csum_correct (_x : bytes) :
  hoare [ M.baseb_wots_c____base_b :
       to_list input = _x
    ==>
       map W32.to_uint (to_list res) = base_2b _x R.p.`lgw (len2 R.p) ].
proof.
have hlgw : R.p.`lgw = 4 by smt(p_family).                                                                                                           (* lg_w = 4 in every parameter set *)
have hlen1 : len2 R.p = 3 by rewrite /len2; smt(p_family gen_len2_16 gen_len2_24 gen_len2_32).                                                       (* len_2 = 3 in every parameter set (Validate_Params) *)
proc.                                                                                                                                                (* replace the procedure by its body *)
while (0 <= out <= 3
    /\ to_list input = _x
    /\ W64.to_uint in_0 = cdiv (out * 4) 8
    /\ W32.to_uint bits = 8 * cdiv (out * 4) 8 - out * 4
    /\ W32.to_uint total = be_int (take (cdiv (out * 4) 8) _x) %% 2 ^ 32
    /\ (forall k, 0 <= k < out => W32.to_uint baseb.[k] = digit _x 4 k)).                                                                            (* outer invariant: after out digits, in_0, bits and total are the state of Algorithm 4 (base_2b_state), and the out digits written are the spec's *)
- wp.                                                                                                                                                (* the outer body: consume the digit computation after the inner loop *)
  while (0 <= out < 3
      /\ to_list input = _x
      /\ cdiv (out * 4) 8 <= W64.to_uint in_0 <= cdiv ((out + 1) * 4) 8
      /\ W32.to_uint bits = 8 * W64.to_uint in_0 - out * 4
      /\ W32.to_uint total = be_int (take (W64.to_uint in_0) _x) %% 2 ^ 32
      /\ (forall k, 0 <= k < out => W32.to_uint baseb.[k] = digit _x 4 k)).                                                                          (* inner invariant: between cdiv(out b, 8) and cdiv((out + 1) b, 8) bytes read, total their big-endian value mod 2^32 *)
  + auto.                                                                                                                                            (* the inner body: one more byte *)
    move=> &hr [[#] ho0 hoN hx hin0 hin1 hbits htot hk hb].                                                                                          (* the inner invariant, and hb: bits < b *)
    have hsx : size _x = 2 by rewrite -hx size_to_list; smt().                                                                                       (* the input has 2 bytes *)
    rewrite W32.ultE /= in hb.                                                                                                                       (* hb as integers *)
    have hlt : W64.to_uint in_0{hr} < cdiv ((out{hr} + 1) * 4) 8 by rewrite /cdiv; smt().                                                            (* fewer than b bits buffered: the byte to read is still part of this digit *)
    have hcn : cdiv ((out{hr} + 1) * 4) 8 <= 2 by rewrite /cdiv; smt().                                                                              (* ... and inside the input *)
    have hi1 : W64.to_uint (in_0{hr} + W64.one) = W64.to_uint in_0{hr} + 1 by rewrite W64.to_uintD_small /=; smt().                                  (* in_0 + 1 does not wrap around *)
    have hb8 : W32.to_uint (bits{hr} + W32.of_int 8) = W32.to_uint bits{hr} + 8 by rewrite W32.to_uintD_small /=; smt().                             (* bits + 8 does not wrap around *)
    have hget : nth W8.zero _x (W64.to_uint in_0{hr}) = input{hr}.[W64.to_uint in_0{hr}] by rewrite -hx /to_list nth_mkseq //; smt(W64.to_uint_cmp). (* the byte read is byte in_0 of the input *)
    rewrite /= hi1 hb8 to_uint_acc8 htot -hget (be_int_take_succ _x) 1:/#.                                                                           (* total * 256 + byte, and be_int of one more byte *)
    do! split => //; 1..3: smt().                                                                                                                    (* the bounds and bits follow; the total is left *)
    by rewrite (_ : W32.modulus = 4294967296) // -modzDml modzMml modzDml mulzC.                                                                     (* reducing mod 2^32 before or after appending the byte is the same *)
  + skip.                                                                                                                                            (* between the loops: no code left *)
    move=> &hr [[#] ho0 hoN0 hx hin hbits htot hk] hoN.                                                                                              (* the outer invariant, and out < N *)
    have hmono : cdiv (out{hr} * 4) 8 <= cdiv ((out{hr} + 1) * 4) 8 by rewrite /cdiv; apply leq_div2r => /#.                                         (* the bytes needed grow with the digits *)
    split.                                                                                                                                           (* entering the inner loop, and leaving it *)
    * rewrite hin.                                                                                                                                   (* entering: in_0 is cdiv(out b, 8) ... *)
      by do! split => //.                                                                                                                            (* ... so the inner invariant holds *)
    * move=> b1 i1 t1 hb [#] _ _ _ hi0 hi1 hb1 ht1 _ /=.                                                                                             (* leaving: bits, in_0, total when the inner loop stops *)
      rewrite W32.ultE /= in hb.                                                                                                                     (* hb: bits >= b, as integers *)
      have hi : W64.to_uint i1 = cdiv ((out{hr} + 1) * 4) 8 by move: hi1 hb; rewrite hb1 /cdiv; smt().                                               (* so exactly cdiv((out + 1) b, 8) bytes are read *)
      have hbs : W32.to_uint (b1 - W32.of_int 4) = W32.to_uint b1 - 4 by rewrite W32.to_uintB ?W32.uleE /=; smt().                                   (* bits - b does not wrap around *)
      have hsb : 0 <= W32.to_uint (b1 - W32.of_int 4) < 8 by rewrite hbs hb1 hi /cdiv; smt().                                                        (* the bits left over: fewer than 8 *)
      have hdig := digit_word t1 (b1 - W32.of_int 4) 4 _ _; 1,2: smt().                                                                              (* the word written is total / 2^(bits - b) mod 2^b *)
      rewrite /= in hdig.                                                                                                                            (* with the mask 2^b - 1 computed *)
      split; 1: smt().                                                                                                                               (* out + 1 <= N *)
      split; 1: done.                                                                                                                                (* the input is unchanged *)
      split; 1: done.                                                                                                                                (* in_0 is cdiv((out + 1) b, 8) *)
      split; 1: by rewrite hbs hb1 hi; ring.                                                                                                         (* bits is 8 in_0 - (out + 1) b *)
      split; 1: by rewrite ht1 -hi.                                                                                                                  (* total is unchanged *)
      move=> k hk1.                                                                                                                                  (* digit k of the output *)
      rewrite get_setE 1:/#.                                                                                                                         (* the one just written, or an earlier one *)
      case: (k = out{hr}) => hko; last by apply hk => /#.                                                                                            (* an earlier one: the invariant *)
      rewrite hdig ht1 hbs hb1 hi hko /FIPS205_Encoding_Props.digit /=.                                                                              (* the new one: both sides as integers *)
      have -> : 8 * cdiv ((out{hr} + 1) * 4) 8 - out{hr} * 4 - 4 = 8 * cdiv ((out{hr} + 1) * 4) 8 - (out{hr} + 1) * 4 by ring.                       (* the same shift on both sides *)
      rewrite (_ : 16 = 2 ^ 4) // (_ : 4294967296 = 2 ^ 32) // mod32_window //; smt().                                                               (* the window lies below bit 32, so cutting total to 32 bits changes nothing *)
- auto.                                                                                                                                              (* the code before the outer loop *)
  move=> &hr hx.                                                                                                                                     (* the start memory, and the input is _x *)
  split; 1: by rewrite /cdiv /= /be_int take0 /=; smt().                                                                                             (* no digits yet: nothing read, total 0 *)
  move=> bb b0 i0 o0 t0 hstop [#] ho0 hoN _ _ _ _ hdk.                                                                                               (* after the outer loop: out = N *)
  have hsx : size _x = 2 by rewrite -hx size_to_list; smt().                                                                                         (* the input has 2 bytes *)
  rewrite hlgw hlen1 (base_2bE _x 4 3) //.                                                                                                           (* the spec's base_2b as its N closed-form digits *)
  + rewrite hsx /cdiv; smt().                                                                                                                        (* the input holds the bytes base_2b reads *)
  apply (eq_from_nth 0); 1: by rewrite size_map size_to_list size_mkseq; smt().                                                                      (* equal lists: same size ... *)
  move=> j; rewrite size_map size_to_list => hj.                                                                                                     (* ... and the same digit j *)
  rewrite (nth_map W32.zero) 1:size_to_list 1:/# nth_mkseq 1:/#.                                                                                     (* digit j of the output array *)
  rewrite nth_mkseq 1:/# /=.                                                                                                                         (* digit j of the spec *)
  by apply hdk => /#.                                                                                                                                (* the invariant at out = N *)
qed.

(* Completeness: baseb_wots_c____base_b always terminates, with the result of the
   specification (total correctness: base_2b_wots_csum_terminates and
   base_2b_wots_csum_correct together). *)
lemma base_2b_wots_csum_complete (_x : bytes) :
  phoare [ M.baseb_wots_c____base_b :
       to_list input = _x
    ==>
       map W32.to_uint (to_list res) = base_2b _x R.p.`lgw (len2 R.p) ] = 1%r.
proof. by conseq base_2b_wots_csum_terminates (base_2b_wots_csum_correct _x). qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 4: base_2b(md, a, k): the k FORS indices of a bits each
   (Algorithms 16 and 17, line 2 resp. 1).

   formosa-xmss: none (XMSS has no FORS); the loop structure is the one of
   Correctness_WOTS.base_w_results_64 with b = a instead of 4. *)

(* Termination: baseb_fors____base_b always terminates. *)
lemma base_2b_fors_terminates : islossless M.baseb_fors____base_b.
proof.
have ha : 0 < spx_a <= 14 by rewrite /spx_a; smt(p_family).         (* a, the FORS tree height, is at most 14 in every parameter set *)
proc.                                                               (* replace the procedure by its body *)
while (true) (spx_k - out).                                         (* outer loop: one digit per pass, variant spx_k - out *)
- move=> z.                                                         (* goal 1, the outer body: z is the value of spx_k - out before it *)
  wp.                                                               (* consume the code after the inner loop: the inner loop is now last *)
  while (true) (spx_a - to_uint bits).                              (* inner loop: read bytes until a bits are buffered *)
  + move=> z0.                                                      (* inner goal 1, the inner body: z0 is the value of spx_a - to_uint bits *)
    auto.                                                           (* the body adds 8 to bits, and terminates *)
    move=> &hr [hb <-].                                             (* hb: bits < a, as words *)
    rewrite W32.ultE W32.of_uintK (modz_small spx_a) 1:/# /= in hb. (* hb as integers: to_uint bits < a *)
    rewrite W32.to_uintD_small /=; smt(W32.to_uint_cmp).            (* bits + 8 does not wrap around, so the variant drops by 8 *)
  + auto.                                                           (* inner goal 2: the inner loop has stopped *)
    move=> &hr [_ <-] b.                                            (* b: the value of bits when it stops *)
    rewrite W32.ultE W32.of_uintK (modz_small spx_a) 1:/# /=.       (* the loop condition as integers *)
    smt().                                                          (* variant <= 0 stops the loop; out + 1 lowers the outer variant *)
- auto.                                                             (* goal 2, the code before the outer loop: out <- 0, terminates *)
  smt().                                                            (* once spx_k - out <= 0, out < spx_k is false: the loop has stopped *)
qed.

(* Correctness: if baseb_fors____base_b terminates, its result is the one of the
   specification (partial correctness). *)
lemma base_2b_fors_correct (_x : bytes) :
  hoare [ M.baseb_fors____base_b :
       to_list input = _x
    ==>
       map W32.to_uint (to_list res) = base_2b _x R.p.`a R.p.`k ].
proof.
have ha : 0 < spx_a <= 14 by rewrite /spx_a; smt(p_family).                                                                                                  (* a, the FORS tree height, is at most 14 in every parameter set *)
have hk0 : 0 < spx_k by rewrite /spx_k; smt(p_family).                                                                                                       (* k is positive *)
have hlgw : R.p.`a = spx_a by rewrite /spx_a.                                                                                                                (* the spec's a is the model's spx_a *)
have hlen1 : R.p.`k = spx_k by rewrite /spx_k.                                                                                                               (* the spec's k is the model's spx_k *)
have hmd : md_len = cdiv (spx_k * spx_a) 8 by rewrite /md_len /cdiv.                                                                                         (* md holds the k a bits of the indices *)
have hmdb : 0 < md_len <= 64 by rewrite /md_len /spx_k /spx_a; smt(p_family).                                                                                (* md is at most 64 bytes *)
proc.                                                                                                                                                        (* replace the procedure by its body *)
while (0 <= out <= spx_k
    /\ to_list input = _x
    /\ W64.to_uint in_0 = cdiv (out * spx_a) 8
    /\ W32.to_uint bits = 8 * cdiv (out * spx_a) 8 - out * spx_a
    /\ W32.to_uint total = be_int (take (cdiv (out * spx_a) 8) _x) %% 2 ^ 32
    /\ (forall k, 0 <= k < out => W32.to_uint baseb.[k] = digit _x spx_a k)).                                                                                (* outer invariant: after out digits, in_0, bits and total are the state of Algorithm 4 (base_2b_state), and the out digits written are the spec's *)
- wp.                                                                                                                                                        (* the outer body: consume the digit computation after the inner loop *)
  while (0 <= out < spx_k
      /\ to_list input = _x
      /\ cdiv (out * spx_a) 8 <= W64.to_uint in_0 <= cdiv ((out + 1) * spx_a) 8
      /\ W32.to_uint bits = 8 * W64.to_uint in_0 - out * spx_a
      /\ W32.to_uint total = be_int (take (W64.to_uint in_0) _x) %% 2 ^ 32
      /\ (forall k, 0 <= k < out => W32.to_uint baseb.[k] = digit _x spx_a k)).                                                                              (* inner invariant: between cdiv(out b, 8) and cdiv((out + 1) b, 8) bytes read, total their big-endian value mod 2^32 *)
  + auto.                                                                                                                                                    (* the inner body: one more byte *)
    move=> &hr [[#] ho0 hoN hx hin0 hin1 hbits htot hk hb].                                                                                                  (* the inner invariant, and hb: bits < b *)
    have hsx : size _x = md_len by rewrite -hx size_to_list; smt().                                                                                          (* the input has md_len bytes *)
    rewrite W32.ultE W32.of_uintK (modz_small spx_a) 1:/# /= in hb.                                                                                          (* hb: bits < a, as integers *)
    have hlt : W64.to_uint in_0{hr} < cdiv ((out{hr} + 1) * spx_a) 8 by rewrite /cdiv; smt().                                                                (* fewer than b bits buffered: the byte to read is still part of this digit *)
    have hcn : cdiv ((out{hr} + 1) * spx_a) 8 <= md_len by rewrite hmd /cdiv; apply leq_div2r => /#.                                                         (* ... and inside the input *)
    have hi1 : W64.to_uint (in_0{hr} + W64.one) = W64.to_uint in_0{hr} + 1 by rewrite W64.to_uintD_small /=; smt().                                          (* in_0 + 1 does not wrap around *)
    have hb8 : W32.to_uint (bits{hr} + W32.of_int 8) = W32.to_uint bits{hr} + 8 by rewrite W32.to_uintD_small /=; smt().                                     (* bits + 8 does not wrap around *)
    have hget : nth W8.zero _x (W64.to_uint in_0{hr}) = input{hr}.[W64.to_uint in_0{hr}] by rewrite -hx /to_list nth_mkseq //; smt(W64.to_uint_cmp).         (* the byte read is byte in_0 of the input *)
    rewrite /= hi1 hb8 to_uint_acc8 htot -hget (be_int_take_succ _x) 1:/#.                                                                                   (* total * 256 + byte, and be_int of one more byte *)
    do! split => //; 1..3: smt().                                                                                                                            (* the bounds and bits follow; the total is left *)
    by rewrite (_ : W32.modulus = 4294967296) // -modzDml modzMml modzDml mulzC.                                                                             (* reducing mod 2^32 before or after appending the byte is the same *)
  + skip.                                                                                                                                                    (* between the loops: no code left *)
    move=> &hr [[#] ho0 hoN0 hx hin hbits htot hk] hoN.                                                                                                      (* the outer invariant, and out < N *)
    have hmono : cdiv (out{hr} * spx_a) 8 <= cdiv ((out{hr} + 1) * spx_a) 8 by rewrite /cdiv; apply leq_div2r => /#.                                         (* the bytes needed grow with the digits *)
    split.                                                                                                                                                   (* entering the inner loop, and leaving it *)
    * rewrite hin.                                                                                                                                           (* entering: in_0 is cdiv(out b, 8) ... *)
      by do! split => //.                                                                                                                                    (* ... so the inner invariant holds *)
    * move=> b1 i1 t1 hb [#] _ _ _ hi0 hi1 hb1 ht1 _ /=.                                                                                                     (* leaving: bits, in_0, total when the inner loop stops *)
      rewrite W32.ultE W32.of_uintK (modz_small spx_a) 1:/# /= in hb.                                                                                        (* hb: bits < a, as integers *)
      have hi : W64.to_uint i1 = cdiv ((out{hr} + 1) * spx_a) 8 by move: hi1 hb; rewrite hb1 /cdiv; smt().                                                   (* so exactly cdiv((out + 1) b, 8) bytes are read *)
      have hbs : W32.to_uint (b1 - W32.of_int spx_a) = W32.to_uint b1 - spx_a by rewrite W32.to_uintB ?W32.uleE ?W32.of_uintK ?(modz_small spx_a) /=; smt(). (* bits - b does not wrap around *)
      have hsb : 0 <= W32.to_uint (b1 - W32.of_int spx_a) < 8 by rewrite hbs hb1 hi /cdiv; smt().                                                            (* the bits left over: fewer than 8 *)
      have hdig := digit_word t1 (b1 - W32.of_int spx_a) spx_a _ _; 1,2: smt().                                                                              (* the word written is total / 2^(bits - b) mod 2^b *)
      rewrite /= in hdig.                                                                                                                                    (* with the mask 2^b - 1 computed *)
      split; 1: smt().                                                                                                                                       (* out + 1 <= N *)
      split; 1: done.                                                                                                                                        (* the input is unchanged *)
      split; 1: done.                                                                                                                                        (* in_0 is cdiv((out + 1) b, 8) *)
      split; 1: by rewrite hbs hb1 hi; ring.                                                                                                                 (* bits is 8 in_0 - (out + 1) b *)
      split; 1: by rewrite ht1 -hi.                                                                                                                          (* total is unchanged *)
      move=> k hk1.                                                                                                                                          (* digit k of the output *)
      rewrite get_setE 1:/#.                                                                                                                                 (* the one just written, or an earlier one *)
      case: (k = out{hr}) => hko; last by apply hk => /#.                                                                                                    (* an earlier one: the invariant *)
      rewrite /spx_t pow2E 1:/# hdig ht1 hbs hb1 hi hko /FIPS205_Encoding_Props.digit /=.                                                                    (* the new one: the mask is 2^a - 1; both sides as integers *)
      have -> : 8 * cdiv ((out{hr} + 1) * spx_a) 8 - out{hr} * spx_a - spx_a = 8 * cdiv ((out{hr} + 1) * spx_a) 8 - (out{hr} + 1) * spx_a by ring.           (* the same shift on both sides *)
      rewrite (_ : 4294967296 = 2 ^ 32) // mod32_window //; smt().                                                                                           (* the window lies below bit 32, so cutting total to 32 bits changes nothing *)
- auto.                                                                                                                                                      (* the code before the outer loop *)
  move=> &hr hx.                                                                                                                                             (* the start memory, and the input is _x *)
  split; 1: by rewrite /cdiv /= /be_int take0 /=; smt().                                                                                                     (* no digits yet: nothing read, total 0 *)
  move=> bb b0 i0 o0 t0 hstop [#] ho0 hoN _ _ _ _ hdk.                                                                                                       (* after the outer loop: out = N *)
  have hsx : size _x = md_len by rewrite -hx size_to_list; smt().                                                                                            (* the input has md_len bytes *)
  rewrite hlgw hlen1 (base_2bE _x spx_a spx_k) //.                                                                                                           (* the spec's base_2b as its N closed-form digits *)
  + smt().                                                                                                                                                   (* 0 < a *)
  + by rewrite hsx hmd.                                                                                                                                      (* the input holds the bytes base_2b reads *)
  apply (eq_from_nth 0); 1: by rewrite size_map size_to_list size_mkseq; smt().                                                                              (* equal lists: same size ... *)
  move=> j; rewrite size_map size_to_list => hj.                                                                                                             (* ... and the same digit j *)
  rewrite (nth_map W32.zero) 1:size_to_list 1:/# nth_mkseq 1:/#.                                                                                             (* digit j of the output array *)
  rewrite nth_mkseq 1:/# /=.                                                                                                                                 (* digit j of the spec *)
  by apply hdk => /#.                                                                                                                                        (* the invariant at out = N *)
qed.

(* Completeness: baseb_fors____base_b always terminates, with the result of the
   specification (total correctness: base_2b_fors_terminates and
   base_2b_fors_correct together). *)
lemma base_2b_fors_complete (_x : bytes) :
  phoare [ M.baseb_fors____base_b :
       to_list input = _x
    ==>
       map W32.to_uint (to_list res) = base_2b _x R.p.`a R.p.`k ] = 1%r.
proof. by conseq base_2b_fors_terminates (base_2b_fors_correct _x). qed.

(* ------------------------------------------------------------------ *)
(* Algorithms 7 and 8, lines 1 to 7: the len base-w digits that Algorithms 7
   and 8 sign: those of the message, then those of the shifted checksum
   (lines 1 to 7). The implementation computes them in __chain_lengths, from
   base_2b and __csum.

   formosa-xmss: Correctness_WOTS.wots_checksum_results (__csum ~
   WOTS.checksum) and the two base_w lemmas; XMSS composes them inside
   pk_from_sig_correct. *)

(* Termination: __chain_lengths always terminates. *)
lemma wots_digits_terminates : islossless M.__chain_lengths.
proof.
proc.                                 (* replace the procedure by its body *)
wp.                                   (* consume the copy of the checksum digits into lengths *)
call base_2b_wots_csum_terminates.    (* base_2b of the checksum bytes terminates *)
while (true) (inc - k).               (* loop over the inc = 2 checksum bytes, variant inc - k *)
- move=> z.                           (* goal 1, the loop body: z is the value of inc - k before it *)
  auto.                               (* one byte of the checksum: straight-line code *)
  smt().                              (* k grows by 1, so inc - k ends below z *)
- wp.                                 (* goal 2: consume inc <- 2 and k <- 0 *)
  inline M.__csum.                    (* __csum has no lemma of its own: replace the call by its body *)
  wp.                                 (* consume the shift after the checksum loop *)
  while (true) (spx_len1 - i).        (* the checksum loop over the len_1 digits, variant len_1 - i *)
  + move=> z.                         (* its body: z is the value of len_1 - i before it *)
    auto.                             (* one subtraction: straight-line code *)
    smt().                            (* i grows by 1, so len_1 - i ends below z *)
  + wp.                               (* the code before the checksum loop *)
    call base_2b_wots_msg_terminates. (* base_2b of the message terminates *)
    auto.                             (* the remaining assignments *)
    smt().                            (* both loops stop once their variants run out *)
qed.

(* Correctness: if __chain_lengths terminates, its result is the one of the
   specification (partial correctness). *)
lemma wots_digits_correct (_msg : bytes) :
  hoare [ M.__chain_lengths :
       to_list msg = _msg
    ==>
       map W32.to_uint (to_list res) = wots_digits R.p _msg ].
proof.
have hlgw : R.p.`lgw = 4 by smt(p_family).                                                                                                                                                                                                                                                    (* lg_w = 4 in every parameter set *)
have hlen1 : len1 R.p = spx_len1 by rewrite /len1 /spx_len1 /spx_n /cdiv hlgw; smt(p_family).                                                                                                                                                                                                 (* len_1 is the model's spx_len1 *)
have hlen2 : len2 R.p = 3 by rewrite /len2; smt(p_family gen_len2_16 gen_len2_24 gen_len2_32).                                                                                                                                                                                                (* len_2 = 3 (Validate_Params) *)
have hn : 0 < spx_n <= 32 by rewrite /spx_n; smt(p_family).                                                                                                                                                                                                                                   (* n is at most 32 *)
have hl1 : spx_len1 = 2 * spx_n by rewrite /spx_len1; smt().                                                                                                                                                                                                                                  (* len_1 = 2n *)
have hw : w R.p = 16 by rewrite /w hlgw.                                                                                                                                                                                                                                                      (* w = 16 *)
proc.                                                                                                                                                                                                                                                                                         (* replace the procedure by its body *)
seq 3 : (to_list msg = _msg
    /\ map W32.to_uint (to_list aux) = base_2b _msg 4 spx_len1
    /\ (forall i, 0 <= i < spx_len1 => lengths.[i] = aux.[i])).                                                                                                                                                                                                                               (* 1. the message digits: aux is base_2b(M, 4, len_1), copied into lengths[0 .. len_1) *)
+ wp.                                                                                                                                                                                                                                                                                         (* consume the copy into lengths *)
  call (base_2b_wots_msg_correct _msg).                                                                                                                                                                                                                                                       (* the lemma of base_2b on the message *)
  auto => &hr hx.                                                                                                                                                                                                                                                                             (* the arguments: msg is the message *)
  split; 1: done.                                                                                                                                                                                                                                                                             (* its precondition holds *)
  move=> hx' r hr.                                                                                                                                                                                                                                                                            (* r: the digits it returns *)
  rewrite -hlgw -hlen1 hr /=.                                                                                                                                                                                                                                                                 (* they are base_2b(M, lg_w, len_1) *)
  split; 1: done.                                                                                                                                                                                                                                                                             (* the message is unchanged *)
  move=> i hi.                                                                                                                                                                                                                                                                                (* position i of lengths ... *)
  by rewrite initiE 1:/# /= hi.                                                                                                                                                                                                                                                               (* ... is digit i *)
seq 1 : (#pre /\ W32.to_uint csum = 16 * foldl (fun (c i : int) => c + 16 - 1 - nth 0 (base_2b _msg 4 spx_len1) i) 0 (range 0 spx_len1)).                                                                                                                                                     (* 2. the checksum: 16 times the sum of w - 1 - digit (Algorithm 7, lines 1 to 6) *)
+ inline M.__csum.                                                                                                                                                                                                                                                                            (* __csum has no lemma of its own: its body *)
  wp.                                                                                                                                                                                                                                                                                         (* consume the shift after its loop *)
  while (0 <= i <= spx_len1
      /\ to_list msg = _msg
      /\ map W32.to_uint (to_list aux) = base_2b _msg 4 spx_len1
      /\ (forall j, 0 <= j < spx_len1 => lengths.[j] = aux.[j])
      /\ msg0 = Array_spx_len1.init (fun j => lengths.[0 + j])
      /\ 0 <= foldl (fun (c j : int) => c + 16 - 1 - nth 0 (base_2b _msg 4 spx_len1) j) 0 (range 0 i) <= 15 * i
      /\ W32.to_uint csum0 = 15 * (spx_len1 - i) + foldl (fun (c j : int) => c + 16 - 1 - nth 0 (base_2b _msg 4 spx_len1) j) 0 (range 0 i)).                                                                                                                                                  (* invariant: csum0 = 15 (len_1 - i) + the spec's partial sum, which lies in [0, 15 i] *)
  - auto.                                                                                                                                                                                                                                                                                     (* the loop body: one subtraction *)
    move=> &hr [[#] hi0 hiN hx hD hl hm0 hS0 hS1 hc] hiN'.                                                                                                                                                                                                                                    (* the invariant, and i < len_1 *)
    have hsx : size _msg = spx_n by rewrite -hx size_to_list; smt().                                                                                                                                                                                                                          (* the message has n bytes *)
    have hdr := base_2b_range _msg 4 spx_len1 i{hr} _ _ _; 1,2: smt().                                                                                                                                                                                                                        (* digit i lies in [0, 16) ... *)
    + by rewrite hsx hl1 /cdiv; smt().                                                                                                                                                                                                                                                        (* ... as the message holds the bytes base_2b reads *)
    have hstep : foldl (fun (c j : int) => c + 15 - nth 0 (base_2b _msg 4 spx_len1) j) 0 (range 0 (i{hr} + 1)) = foldl (fun (c j : int) => c + 15 - nth 0 (base_2b _msg 4 spx_len1) j) 0 (range 0 i{hr}) + 15 - nth 0 (base_2b _msg 4 spx_len1) i{hr} by rewrite rangeSr // -cats1 foldl_cat. (* the spec's sum gains 15 - digit i *)
    have hai : W32.to_uint aux{hr}.[i{hr}] = nth 0 (base_2b _msg 4 spx_len1) i{hr} by rewrite -hD (nth_map W32.zero) 1:size_to_list 1:/# /to_list nth_mkseq 1:/#.                                                                                                                             (* aux[i] is digit i *)
    have hd : W32.to_uint msg0{hr}.[i{hr}] = nth 0 (base_2b _msg 4 spx_len1) i{hr} by rewrite hm0 initiE 1:/# /= hl 1:/# hai.                                                                                                                                                                 (* so is the word subtracted *)
    rewrite /= hstep W32.to_uintB ?W32.uleE hd hc; 1: smt().                                                                                                                                                                                                                                  (* csum0 - digit does not wrap around *)
    smt().                                                                                                                                                                                                                                                                                    (* the invariant for i + 1 *)
  - auto.                                                                                                                                                                                                                                                                                     (* before and after the loop *)
    move=> &hr [hx [hD hl]] /=.                                                                                                                                                                                                                                                               (* the state after step 1 *)
    split.                                                                                                                                                                                                                                                                                    (* entering, and leaving *)
    + rewrite range_geq //= W32.of_uintK modz_small; smt().                                                                                                                                                                                                                                   (* entering: csum0 = 15 len_1, the sum is empty *)
    + move=> c0 i0 hstop [#] hi0 hiN _ _ _ _ hS0 hS1 hc.                                                                                                                                                                                                                                      (* leaving: i = len_1 *)
      have hi : i0 = spx_len1 by smt().                                                                                                                                                                                                                                                       (* the loop ran len_1 times *)
      split; 1: done.                                                                                                                                                                                                                                                                         (* step 1's facts still hold *)
      rewrite W32.shl_shlw // W32.to_uint_shl // hc hi /=.                                                                                                                                                                                                                                    (* the shift by 4 multiplies by 16 ... *)
      rewrite modz_small; smt().                                                                                                                                                                                                                                                              (* ... below 2^32, as the sum is at most 15 len_1 *)
seq 3 : (#pre /\ to_list csum_basew = toByte (W32.to_uint csum) 2).                                                                                                                                                                                                                           (* 3. the checksum as two big-endian bytes *)
+ while (#pre
      /\ inc = 2
      /\ 0 <= k <= 2
      /\ (forall j, 0 <= j < k => csum_basew.[1 - j] = W8.of_int (W32.to_uint csum %/ 256 ^ j))).                                                                                                                                                                                             (* invariant: byte 1 - j is csum / 256^j for the k bytes written *)
  - auto.                                                                                                                                                                                                                                                                                     (* the loop body: one byte *)
    move=> &hr [#] hx hD hl hc hinc hk0 hk2 hj hk /=.                                                                                                                                                                                                                                         (* the invariant, and k < 2 *)
    have hbyte : truncateu8 ((csum{hr} `>>` W8.of_int (k{hr} * 8)) `&` W32.of_int 255) = W8.of_int (W32.to_uint csum{hr} %/ 256 ^ k{hr}).                                                                                                                                                     (* the byte stored is csum / 256^k *)
    + rewrite W32.shr_shrw 1:/# (_ : 255 = 2 ^ 8 - 1) // W32.and_mod // /W4u8.truncateu8 W32.of_uintK W32.to_uint_shr 1:/#.                                                                                                                                                                   (* shift and mask as integers *)
      rewrite (modz_small (W32.to_uint csum{hr} %/ 2 ^ (k{hr} * 8) %% W8.modulus) W32.modulus); 1: smt(modz_ge0 ltz_pmod).                                                                                                                                                                    (* the byte is below 2^32 *)
      by rewrite W8.of_int_mod mulzC exprM.                                                                                                                                                                                                                                                   (* and of_int takes it mod 256; 2^(8k) = 256^k *)
    do! split => //; 1,2: smt().                                                                                                                                                                                                                                                              (* the bounds; the bytes are left *)
    move=> j hj1.                                                                                                                                                                                                                                                                             (* byte 1 - j *)
    rewrite get_setE 1:/#.                                                                                                                                                                                                                                                                    (* the one just stored, or an earlier one *)
    case: (1 - j = 1 - k{hr}) => hjk; first by rewrite hbyte; congr; smt().                                                                                                                                                                                                                   (* the one just stored: hbyte *)
    by apply hj => /#.                                                                                                                                                                                                                                                                        (* an earlier one: the invariant *)
  - auto.                                                                                                                                                                                                                                                                                     (* before and after the loop *)
    move=> &hr [#] hx hD hl hc /=.                                                                                                                                                                                                                                                            (* the state after step 2 *)
    split; 1: smt().                                                                                                                                                                                                                                                                          (* entering: inc = 2, no byte yet *)
    move=> bw k0 hstop [#] _ _ _ _ hk0 hk2 hj.                                                                                                                                                                                                                                                (* leaving: k = 2 *)
    split; 1: done.                                                                                                                                                                                                                                                                           (* the earlier facts still hold *)
    rewrite toByteE // /be_bytes /mkseq -iotaredE /= /to_list /mkseq -iotaredE /=.                                                                                                                                                                                                            (* toByte(csum, 2) as its two bytes *)
    split.                                                                                                                                                                                                                                                                                    (* byte 0 and byte 1 *)
    + by rewrite (hj 1) 1:/# expr1.                                                                                                                                                                                                                                                           (* byte 0: csum / 256 *)
    + by rewrite (hj 0) 1:/# expr0.                                                                                                                                                                                                                                                           (* byte 1: csum *)
wp.                                                                                                                                                                                                                                                                                           (* 4. consume the copy of the checksum digits into lengths *)
call (base_2b_wots_csum_correct (toByte (16 * foldl (fun (c i : int) => c + 16 - 1 - nth 0 (base_2b _msg 4 spx_len1) i) 0 (range 0 spx_len1)) 2)).                                                                                                                                            (* the lemma of base_2b on the checksum bytes *)
auto => &hr [#] hx hD hl hc hb /=.                                                                                                                                                                                                                                                            (* the state after step 3 *)
split; 1: by rewrite hb hc.                                                                                                                                                                                                                                                                   (* its precondition: the bytes are toByte(csum, 2) *)
move=> _ r hr.                                                                                                                                                                                                                                                                                (* r: the three checksum digits *)
rewrite hlgw hlen2 in hr.                                                                                                                                                                                                                                                                     (* they are base_2b(toByte(csum, 2), 4, 3) *)
rewrite /wots_digits hlgw hlen1 hlen2 hw /cdiv /=.                                                                                                                                                                                                                                            (* the spec: the message digits, then the checksum digits *)
rewrite mulzC -hr -hD -map_cat.                                                                                                                                                                                                                                                               (* both digit lists as the words of aux ++ r *)
congr.                                                                                                                                                                                                                                                                                        (* compare the word lists *)
apply (eq_from_nth W32.zero); 1: by rewrite size_cat !size_to_list; smt().                                                                                                                                                                                                                    (* same size, len_1 + 3 ... *)
move=> j; rewrite size_to_list => hj.                                                                                                                                                                                                                                                         (* ... and the same word j *)
have hsl : spx_len = spx_len1 + 3 by rewrite /spx_len.                                                                                                                                                                                                                                        (* len = len_1 + 3 *)
rewrite /to_list nth_mkseq 1:/# /= initiE 1:/# /= nth_cat size_mkseq.                                                                                                                                                                                                                         (* word j of lengths, and of aux ++ r *)
case: (j < spx_len1) => hjl.                                                                                                                                                                                                                                                                  (* a message digit, or a checksum digit *)
+ rewrite ifF 1:/# ifT 1:/# nth_mkseq 1:/# /= hl /#.                                                                                                                                                                                                                                          (* a message digit: aux[j] *)
+ rewrite ifT 1:/# ifF 1:/# nth_mkseq 1:/# /#.                                                                                                                                                                                                                                                (* a checksum digit: r[j - len_1] *)
qed.

(* Completeness: __chain_lengths always terminates, with the result of the
   specification (total correctness: wots_digits_terminates and
   wots_digits_correct together). *)
lemma wots_digits_complete (_msg : bytes) :
  phoare [ M.__chain_lengths :
       to_list msg = _msg
    ==>
       map W32.to_uint (to_list res) = wots_digits R.p _msg ] = 1%r.
proof. by conseq wots_digits_terminates (wots_digits_correct _msg). qed.

end EncodingShakeT.

(* ==================================================================== *)
(* Encoding, for the SHA2 parameter sets with n = 16 (SLH-DSA-SHA2-128s/f). *)
abstract theory EncodingSha2sT.

clone import BaseSha2sT.BaseSha2sT as B.
import R.
import Array_adrsc_fors WArray_adrsc_fors Array_fors_kpad8_bytes
 WArray_fors_kpad8_bytes Array_fors_roots Array_fors_sig WArray_fors_sig
 Array_fors_tree_bytes Array_ht_sig Array_idx_leaf_len Array_idx_tree_len
 Array_md_len Array_mgf1_out256 Array_spx_k Array_spx_m Array_spx_sig
 Array_xmss_sig WArray_xmss_sig Array_xmss_stack_bytes WArray_xmss_stack_bytes
 Array_xmss_tree_bytes WArray_xmss_tree_bytes.

(* ------------------------------------------------------------------ *)
(* Algorithm 4: base_2b(M, lg_w, len_1): the len_1 base-w digits of the
   n-byte message a WOTS+ key signs (Algorithms 7 and 8, line 2).

   formosa-xmss: Correctness_WOTS.base_w_results_64 (64 digits of 32 bytes,
   w = 16): adapt the length to len_1 = 2n. *)

(* Termination: baseb_wots_m____base_b always terminates. *)
lemma base_2b_wots_msg_terminates : islossless M.baseb_wots_m____base_b.
proof.
proc.                                                    (* replace the procedure by its body *)
while (true) (32 - out).                                 (* outer loop: one digit per pass, variant 32 - out (len_1 = 32 for n = 16) *)
- move=> z.                                              (* goal 1, the outer body: z is the value of 32 - out before it *)
  wp.                                                    (* consume the code after the inner loop: the inner loop is now last *)
  while (true) (4 - to_uint bits).                       (* inner loop: read bytes until 4 bits are buffered *)
  + move=> z0.                                           (* inner goal 1, the inner body: z0 is the value of 4 - to_uint bits *)
    auto.                                                (* the body adds 8 to bits, and terminates *)
    move=> &hr [hb <-].                                  (* hb: bits < 4, as words *)
    rewrite W32.ultE /= in hb.                           (* hb as integers: to_uint bits < 4 *)
    rewrite W32.to_uintD_small /=; smt(W32.to_uint_cmp). (* bits + 8 does not wrap around, so the variant drops by 8 *)
  + auto.                                                (* inner goal 2: the inner loop has stopped *)
    move=> &hr [_ <-] b.                                 (* b: the value of bits when it stops *)
    rewrite W32.ultE /=.                                 (* the loop condition as integers *)
    smt().                                               (* variant <= 0 stops the loop; out + 1 lowers the outer variant *)
- auto.                                                  (* goal 2, the code before the outer loop: out <- 0, terminates *)
  smt().                                                 (* once 32 - out <= 0, out < 32 is false: the loop has stopped *)
qed.

(* Correctness: if baseb_wots_m____base_b terminates, its result is the one of the
   specification (partial correctness). *)
lemma base_2b_wots_msg_correct (_x : bytes) :
  hoare [ M.baseb_wots_m____base_b :
       to_list input = _x
    ==>
       map W32.to_uint (to_list res) = base_2b _x R.p.`lgw (len1 R.p) ].
proof.
have hlgw : R.p.`lgw = 4 by smt(p_family).                                                                                                           (* lg_w = 4 in every parameter set *)
have hlen1 : len1 R.p = 32 by rewrite /len1 /cdiv hlgw; smt(p_family).                                                                               (* len_1 = 32 for n = 16 *)
proc.                                                                                                                                                (* replace the procedure by its body *)
while (0 <= out <= 32
    /\ to_list input = _x
    /\ W64.to_uint in_0 = cdiv (out * 4) 8
    /\ W32.to_uint bits = 8 * cdiv (out * 4) 8 - out * 4
    /\ W32.to_uint total = be_int (take (cdiv (out * 4) 8) _x) %% 2 ^ 32
    /\ (forall k, 0 <= k < out => W32.to_uint baseb.[k] = digit _x 4 k)).                                                                            (* outer invariant: after out digits, in_0, bits and total are the state of Algorithm 4 (base_2b_state), and the out digits written are the spec's *)
- wp.                                                                                                                                                (* the outer body: consume the digit computation after the inner loop *)
  while (0 <= out < 32
      /\ to_list input = _x
      /\ cdiv (out * 4) 8 <= W64.to_uint in_0 <= cdiv ((out + 1) * 4) 8
      /\ W32.to_uint bits = 8 * W64.to_uint in_0 - out * 4
      /\ W32.to_uint total = be_int (take (W64.to_uint in_0) _x) %% 2 ^ 32
      /\ (forall k, 0 <= k < out => W32.to_uint baseb.[k] = digit _x 4 k)).                                                                          (* inner invariant: between cdiv(out b, 8) and cdiv((out + 1) b, 8) bytes read, total their big-endian value mod 2^32 *)
  + auto.                                                                                                                                            (* the inner body: one more byte *)
    move=> &hr [[#] ho0 hoN hx hin0 hin1 hbits htot hk hb].                                                                                          (* the inner invariant, and hb: bits < b *)
    have hsx : size _x = 16 by rewrite -hx size_to_list; smt().                                                                                      (* the input has 16 bytes *)
    rewrite W32.ultE /= in hb.                                                                                                                       (* hb as integers *)
    have hlt : W64.to_uint in_0{hr} < cdiv ((out{hr} + 1) * 4) 8 by rewrite /cdiv; smt().                                                            (* fewer than b bits buffered: the byte to read is still part of this digit *)
    have hcn : cdiv ((out{hr} + 1) * 4) 8 <= 16 by rewrite /cdiv; smt().                                                                             (* ... and inside the input *)
    have hi1 : W64.to_uint (in_0{hr} + W64.one) = W64.to_uint in_0{hr} + 1 by rewrite W64.to_uintD_small /=; smt().                                  (* in_0 + 1 does not wrap around *)
    have hb8 : W32.to_uint (bits{hr} + W32.of_int 8) = W32.to_uint bits{hr} + 8 by rewrite W32.to_uintD_small /=; smt().                             (* bits + 8 does not wrap around *)
    have hget : nth W8.zero _x (W64.to_uint in_0{hr}) = input{hr}.[W64.to_uint in_0{hr}] by rewrite -hx /to_list nth_mkseq //; smt(W64.to_uint_cmp). (* the byte read is byte in_0 of the input *)
    rewrite /= hi1 hb8 to_uint_acc8 htot -hget (be_int_take_succ _x) 1:/#.                                                                           (* total * 256 + byte, and be_int of one more byte *)
    do! split => //; 1..3: smt().                                                                                                                    (* the bounds and bits follow; the total is left *)
    by rewrite (_ : W32.modulus = 4294967296) // -modzDml modzMml modzDml mulzC.                                                                     (* reducing mod 2^32 before or after appending the byte is the same *)
  + skip.                                                                                                                                            (* between the loops: no code left *)
    move=> &hr [[#] ho0 hoN0 hx hin hbits htot hk] hoN.                                                                                              (* the outer invariant, and out < N *)
    have hmono : cdiv (out{hr} * 4) 8 <= cdiv ((out{hr} + 1) * 4) 8 by rewrite /cdiv; apply leq_div2r => /#.                                         (* the bytes needed grow with the digits *)
    split.                                                                                                                                           (* entering the inner loop, and leaving it *)
    * rewrite hin.                                                                                                                                   (* entering: in_0 is cdiv(out b, 8) ... *)
      by do! split => //.                                                                                                                            (* ... so the inner invariant holds *)
    * move=> b1 i1 t1 hb [#] _ _ _ hi0 hi1 hb1 ht1 _ /=.                                                                                             (* leaving: bits, in_0, total when the inner loop stops *)
      rewrite W32.ultE /= in hb.                                                                                                                     (* hb: bits >= b, as integers *)
      have hi : W64.to_uint i1 = cdiv ((out{hr} + 1) * 4) 8 by move: hi1 hb; rewrite hb1 /cdiv; smt().                                               (* so exactly cdiv((out + 1) b, 8) bytes are read *)
      have hbs : W32.to_uint (b1 - W32.of_int 4) = W32.to_uint b1 - 4 by rewrite W32.to_uintB ?W32.uleE /=; smt().                                   (* bits - b does not wrap around *)
      have hsb : 0 <= W32.to_uint (b1 - W32.of_int 4) < 8 by rewrite hbs hb1 hi /cdiv; smt().                                                        (* the bits left over: fewer than 8 *)
      have hdig := digit_word t1 (b1 - W32.of_int 4) 4 _ _; 1,2: smt().                                                                              (* the word written is total / 2^(bits - b) mod 2^b *)
      rewrite /= in hdig.                                                                                                                            (* with the mask 2^b - 1 computed *)
      split; 1: smt().                                                                                                                               (* out + 1 <= N *)
      split; 1: done.                                                                                                                                (* the input is unchanged *)
      split; 1: done.                                                                                                                                (* in_0 is cdiv((out + 1) b, 8) *)
      split; 1: by rewrite hbs hb1 hi; ring.                                                                                                         (* bits is 8 in_0 - (out + 1) b *)
      split; 1: by rewrite ht1 -hi.                                                                                                                  (* total is unchanged *)
      move=> k hk1.                                                                                                                                  (* digit k of the output *)
      rewrite get_setE 1:/#.                                                                                                                         (* the one just written, or an earlier one *)
      case: (k = out{hr}) => hko; last by apply hk => /#.                                                                                            (* an earlier one: the invariant *)
      rewrite hdig ht1 hbs hb1 hi hko /FIPS205_Encoding_Props.digit /=.                                                                              (* the new one: both sides as integers *)
      have -> : 8 * cdiv ((out{hr} + 1) * 4) 8 - out{hr} * 4 - 4 = 8 * cdiv ((out{hr} + 1) * 4) 8 - (out{hr} + 1) * 4 by ring.                       (* the same shift on both sides *)
      rewrite (_ : 16 = 2 ^ 4) // (_ : 4294967296 = 2 ^ 32) // mod32_window //; smt().                                                               (* the window lies below bit 32, so cutting total to 32 bits changes nothing *)
- auto.                                                                                                                                              (* the code before the outer loop *)
  move=> &hr hx.                                                                                                                                     (* the start memory, and the input is _x *)
  split; 1: by rewrite /cdiv /= /be_int take0 /=; smt().                                                                                             (* no digits yet: nothing read, total 0 *)
  move=> bb b0 i0 o0 t0 hstop [#] ho0 hoN _ _ _ _ hdk.                                                                                               (* after the outer loop: out = N *)
  have hsx : size _x = 16 by rewrite -hx size_to_list; smt().                                                                                        (* the input has 16 bytes *)
  rewrite hlgw hlen1 (base_2bE _x 4 32) //.                                                                                                          (* the spec's base_2b as its N closed-form digits *)
  + rewrite hsx /cdiv; smt().                                                                                                                        (* the input holds the bytes base_2b reads *)
  apply (eq_from_nth 0); 1: by rewrite size_map size_to_list size_mkseq; smt().                                                                      (* equal lists: same size ... *)
  move=> j; rewrite size_map size_to_list => hj.                                                                                                     (* ... and the same digit j *)
  rewrite (nth_map W32.zero) 1:size_to_list 1:/# nth_mkseq 1:/#.                                                                                     (* digit j of the output array *)
  rewrite nth_mkseq 1:/# /=.                                                                                                                         (* digit j of the spec *)
  by apply hdk => /#.                                                                                                                                (* the invariant at out = N *)
qed.

(* Completeness: baseb_wots_m____base_b always terminates, with the result of the
   specification (total correctness: base_2b_wots_msg_terminates and
   base_2b_wots_msg_correct together). *)
lemma base_2b_wots_msg_complete (_x : bytes) :
  phoare [ M.baseb_wots_m____base_b :
       to_list input = _x
    ==>
       map W32.to_uint (to_list res) = base_2b _x R.p.`lgw (len1 R.p) ] = 1%r.
proof. by conseq base_2b_wots_msg_terminates (base_2b_wots_msg_correct _x). qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 4: base_2b(toByte(csum, 2), lg_w, len_2): the len_2 = 3 base-w
   digits of the checksum (Algorithms 7 and 8, line 7).

   formosa-xmss: Correctness_WOTS.base_w_results_3 (3 digits of 2 bytes):
   reusable almost as is. *)

(* Termination: baseb_wots_c____base_b always terminates. *)
lemma base_2b_wots_csum_terminates : islossless M.baseb_wots_c____base_b.
proof.
proc.                                                    (* replace the procedure by its body *)
while (true) (3 - out).                                  (* outer loop: one digit per pass, variant 3 - out *)
- move=> z.                                              (* goal 1, the outer body: z is the value of 3 - out before it *)
  wp.                                                    (* consume the code after the inner loop: the inner loop is now last *)
  while (true) (4 - to_uint bits).                       (* inner loop: read bytes until 4 bits are buffered *)
  + move=> z0.                                           (* inner goal 1, the inner body: z0 is the value of 4 - to_uint bits *)
    auto.                                                (* the body adds 8 to bits, and terminates *)
    move=> &hr [hb <-].                                  (* hb: bits < 4, as words *)
    rewrite W32.ultE /= in hb.                           (* hb as integers: to_uint bits < 4 *)
    rewrite W32.to_uintD_small /=; smt(W32.to_uint_cmp). (* bits + 8 does not wrap around, so the variant drops by 8 *)
  + auto.                                                (* inner goal 2: the inner loop has stopped *)
    move=> &hr [_ <-] b.                                 (* b: the value of bits when it stops *)
    rewrite W32.ultE /=.                                 (* the loop condition as integers *)
    smt().                                               (* variant <= 0 stops the loop; out + 1 lowers the outer variant *)
- auto.                                                  (* goal 2, the code before the outer loop: out <- 0, terminates *)
  smt().                                                 (* once 3 - out <= 0, out < 3 is false: the loop has stopped *)
qed.

(* Correctness: if baseb_wots_c____base_b terminates, its result is the one of the
   specification (partial correctness). *)
lemma base_2b_wots_csum_correct (_x : bytes) :
  hoare [ M.baseb_wots_c____base_b :
       to_list input = _x
    ==>
       map W32.to_uint (to_list res) = base_2b _x R.p.`lgw (len2 R.p) ].
proof.
have hlgw : R.p.`lgw = 4 by smt(p_family).                                                                                                           (* lg_w = 4 in every parameter set *)
have hlen1 : len2 R.p = 3 by rewrite /len2; smt(p_family gen_len2_16 gen_len2_24 gen_len2_32).                                                       (* len_2 = 3 in every parameter set (Validate_Params) *)
proc.                                                                                                                                                (* replace the procedure by its body *)
while (0 <= out <= 3
    /\ to_list input = _x
    /\ W64.to_uint in_0 = cdiv (out * 4) 8
    /\ W32.to_uint bits = 8 * cdiv (out * 4) 8 - out * 4
    /\ W32.to_uint total = be_int (take (cdiv (out * 4) 8) _x) %% 2 ^ 32
    /\ (forall k, 0 <= k < out => W32.to_uint baseb.[k] = digit _x 4 k)).                                                                            (* outer invariant: after out digits, in_0, bits and total are the state of Algorithm 4 (base_2b_state), and the out digits written are the spec's *)
- wp.                                                                                                                                                (* the outer body: consume the digit computation after the inner loop *)
  while (0 <= out < 3
      /\ to_list input = _x
      /\ cdiv (out * 4) 8 <= W64.to_uint in_0 <= cdiv ((out + 1) * 4) 8
      /\ W32.to_uint bits = 8 * W64.to_uint in_0 - out * 4
      /\ W32.to_uint total = be_int (take (W64.to_uint in_0) _x) %% 2 ^ 32
      /\ (forall k, 0 <= k < out => W32.to_uint baseb.[k] = digit _x 4 k)).                                                                          (* inner invariant: between cdiv(out b, 8) and cdiv((out + 1) b, 8) bytes read, total their big-endian value mod 2^32 *)
  + auto.                                                                                                                                            (* the inner body: one more byte *)
    move=> &hr [[#] ho0 hoN hx hin0 hin1 hbits htot hk hb].                                                                                          (* the inner invariant, and hb: bits < b *)
    have hsx : size _x = 2 by rewrite -hx size_to_list; smt().                                                                                       (* the input has 2 bytes *)
    rewrite W32.ultE /= in hb.                                                                                                                       (* hb as integers *)
    have hlt : W64.to_uint in_0{hr} < cdiv ((out{hr} + 1) * 4) 8 by rewrite /cdiv; smt().                                                            (* fewer than b bits buffered: the byte to read is still part of this digit *)
    have hcn : cdiv ((out{hr} + 1) * 4) 8 <= 2 by rewrite /cdiv; smt().                                                                              (* ... and inside the input *)
    have hi1 : W64.to_uint (in_0{hr} + W64.one) = W64.to_uint in_0{hr} + 1 by rewrite W64.to_uintD_small /=; smt().                                  (* in_0 + 1 does not wrap around *)
    have hb8 : W32.to_uint (bits{hr} + W32.of_int 8) = W32.to_uint bits{hr} + 8 by rewrite W32.to_uintD_small /=; smt().                             (* bits + 8 does not wrap around *)
    have hget : nth W8.zero _x (W64.to_uint in_0{hr}) = input{hr}.[W64.to_uint in_0{hr}] by rewrite -hx /to_list nth_mkseq //; smt(W64.to_uint_cmp). (* the byte read is byte in_0 of the input *)
    rewrite /= hi1 hb8 to_uint_acc8 htot -hget (be_int_take_succ _x) 1:/#.                                                                           (* total * 256 + byte, and be_int of one more byte *)
    do! split => //; 1..3: smt().                                                                                                                    (* the bounds and bits follow; the total is left *)
    by rewrite (_ : W32.modulus = 4294967296) // -modzDml modzMml modzDml mulzC.                                                                     (* reducing mod 2^32 before or after appending the byte is the same *)
  + skip.                                                                                                                                            (* between the loops: no code left *)
    move=> &hr [[#] ho0 hoN0 hx hin hbits htot hk] hoN.                                                                                              (* the outer invariant, and out < N *)
    have hmono : cdiv (out{hr} * 4) 8 <= cdiv ((out{hr} + 1) * 4) 8 by rewrite /cdiv; apply leq_div2r => /#.                                         (* the bytes needed grow with the digits *)
    split.                                                                                                                                           (* entering the inner loop, and leaving it *)
    * rewrite hin.                                                                                                                                   (* entering: in_0 is cdiv(out b, 8) ... *)
      by do! split => //.                                                                                                                            (* ... so the inner invariant holds *)
    * move=> b1 i1 t1 hb [#] _ _ _ hi0 hi1 hb1 ht1 _ /=.                                                                                             (* leaving: bits, in_0, total when the inner loop stops *)
      rewrite W32.ultE /= in hb.                                                                                                                     (* hb: bits >= b, as integers *)
      have hi : W64.to_uint i1 = cdiv ((out{hr} + 1) * 4) 8 by move: hi1 hb; rewrite hb1 /cdiv; smt().                                               (* so exactly cdiv((out + 1) b, 8) bytes are read *)
      have hbs : W32.to_uint (b1 - W32.of_int 4) = W32.to_uint b1 - 4 by rewrite W32.to_uintB ?W32.uleE /=; smt().                                   (* bits - b does not wrap around *)
      have hsb : 0 <= W32.to_uint (b1 - W32.of_int 4) < 8 by rewrite hbs hb1 hi /cdiv; smt().                                                        (* the bits left over: fewer than 8 *)
      have hdig := digit_word t1 (b1 - W32.of_int 4) 4 _ _; 1,2: smt().                                                                              (* the word written is total / 2^(bits - b) mod 2^b *)
      rewrite /= in hdig.                                                                                                                            (* with the mask 2^b - 1 computed *)
      split; 1: smt().                                                                                                                               (* out + 1 <= N *)
      split; 1: done.                                                                                                                                (* the input is unchanged *)
      split; 1: done.                                                                                                                                (* in_0 is cdiv((out + 1) b, 8) *)
      split; 1: by rewrite hbs hb1 hi; ring.                                                                                                         (* bits is 8 in_0 - (out + 1) b *)
      split; 1: by rewrite ht1 -hi.                                                                                                                  (* total is unchanged *)
      move=> k hk1.                                                                                                                                  (* digit k of the output *)
      rewrite get_setE 1:/#.                                                                                                                         (* the one just written, or an earlier one *)
      case: (k = out{hr}) => hko; last by apply hk => /#.                                                                                            (* an earlier one: the invariant *)
      rewrite hdig ht1 hbs hb1 hi hko /FIPS205_Encoding_Props.digit /=.                                                                              (* the new one: both sides as integers *)
      have -> : 8 * cdiv ((out{hr} + 1) * 4) 8 - out{hr} * 4 - 4 = 8 * cdiv ((out{hr} + 1) * 4) 8 - (out{hr} + 1) * 4 by ring.                       (* the same shift on both sides *)
      rewrite (_ : 16 = 2 ^ 4) // (_ : 4294967296 = 2 ^ 32) // mod32_window //; smt().                                                               (* the window lies below bit 32, so cutting total to 32 bits changes nothing *)
- auto.                                                                                                                                              (* the code before the outer loop *)
  move=> &hr hx.                                                                                                                                     (* the start memory, and the input is _x *)
  split; 1: by rewrite /cdiv /= /be_int take0 /=; smt().                                                                                             (* no digits yet: nothing read, total 0 *)
  move=> bb b0 i0 o0 t0 hstop [#] ho0 hoN _ _ _ _ hdk.                                                                                               (* after the outer loop: out = N *)
  have hsx : size _x = 2 by rewrite -hx size_to_list; smt().                                                                                         (* the input has 2 bytes *)
  rewrite hlgw hlen1 (base_2bE _x 4 3) //.                                                                                                           (* the spec's base_2b as its N closed-form digits *)
  + rewrite hsx /cdiv; smt().                                                                                                                        (* the input holds the bytes base_2b reads *)
  apply (eq_from_nth 0); 1: by rewrite size_map size_to_list size_mkseq; smt().                                                                      (* equal lists: same size ... *)
  move=> j; rewrite size_map size_to_list => hj.                                                                                                     (* ... and the same digit j *)
  rewrite (nth_map W32.zero) 1:size_to_list 1:/# nth_mkseq 1:/#.                                                                                     (* digit j of the output array *)
  rewrite nth_mkseq 1:/# /=.                                                                                                                         (* digit j of the spec *)
  by apply hdk => /#.                                                                                                                                (* the invariant at out = N *)
qed.

(* Completeness: baseb_wots_c____base_b always terminates, with the result of the
   specification (total correctness: base_2b_wots_csum_terminates and
   base_2b_wots_csum_correct together). *)
lemma base_2b_wots_csum_complete (_x : bytes) :
  phoare [ M.baseb_wots_c____base_b :
       to_list input = _x
    ==>
       map W32.to_uint (to_list res) = base_2b _x R.p.`lgw (len2 R.p) ] = 1%r.
proof. by conseq base_2b_wots_csum_terminates (base_2b_wots_csum_correct _x). qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 4: base_2b(md, a, k): the k FORS indices of a bits each
   (Algorithms 16 and 17, line 2 resp. 1).

   formosa-xmss: none (XMSS has no FORS); the loop structure is the one of
   Correctness_WOTS.base_w_results_64 with b = a instead of 4. *)

(* Termination: baseb_fors____base_b always terminates. *)
lemma base_2b_fors_terminates : islossless M.baseb_fors____base_b.
proof.
have ha : 0 < spx_a <= 14 by rewrite /spx_a; smt(p_family).         (* a, the FORS tree height, is at most 14 in every parameter set *)
proc.                                                               (* replace the procedure by its body *)
while (true) (spx_k - out).                                         (* outer loop: one digit per pass, variant spx_k - out *)
- move=> z.                                                         (* goal 1, the outer body: z is the value of spx_k - out before it *)
  wp.                                                               (* consume the code after the inner loop: the inner loop is now last *)
  while (true) (spx_a - to_uint bits).                              (* inner loop: read bytes until a bits are buffered *)
  + move=> z0.                                                      (* inner goal 1, the inner body: z0 is the value of spx_a - to_uint bits *)
    auto.                                                           (* the body adds 8 to bits, and terminates *)
    move=> &hr [hb <-].                                             (* hb: bits < a, as words *)
    rewrite W32.ultE W32.of_uintK (modz_small spx_a) 1:/# /= in hb. (* hb as integers: to_uint bits < a *)
    rewrite W32.to_uintD_small /=; smt(W32.to_uint_cmp).            (* bits + 8 does not wrap around, so the variant drops by 8 *)
  + auto.                                                           (* inner goal 2: the inner loop has stopped *)
    move=> &hr [_ <-] b.                                            (* b: the value of bits when it stops *)
    rewrite W32.ultE W32.of_uintK (modz_small spx_a) 1:/# /=.       (* the loop condition as integers *)
    smt().                                                          (* variant <= 0 stops the loop; out + 1 lowers the outer variant *)
- auto.                                                             (* goal 2, the code before the outer loop: out <- 0, terminates *)
  smt().                                                            (* once spx_k - out <= 0, out < spx_k is false: the loop has stopped *)
qed.

(* Correctness: if baseb_fors____base_b terminates, its result is the one of the
   specification (partial correctness). *)
lemma base_2b_fors_correct (_x : bytes) :
  hoare [ M.baseb_fors____base_b :
       to_list input = _x
    ==>
       map W32.to_uint (to_list res) = base_2b _x R.p.`a R.p.`k ].
proof.
have ha : 0 < spx_a <= 14 by rewrite /spx_a; smt(p_family).                                                                                                  (* a, the FORS tree height, is at most 14 in every parameter set *)
have hk0 : 0 < spx_k by rewrite /spx_k; smt(p_family).                                                                                                       (* k is positive *)
have hlgw : R.p.`a = spx_a by rewrite /spx_a.                                                                                                                (* the spec's a is the model's spx_a *)
have hlen1 : R.p.`k = spx_k by rewrite /spx_k.                                                                                                               (* the spec's k is the model's spx_k *)
have hmd : md_len = cdiv (spx_k * spx_a) 8 by rewrite /md_len /cdiv.                                                                                         (* md holds the k a bits of the indices *)
have hmdb : 0 < md_len <= 64 by rewrite /md_len /spx_k /spx_a; smt(p_family).                                                                                (* md is at most 64 bytes *)
proc.                                                                                                                                                        (* replace the procedure by its body *)
while (0 <= out <= spx_k
    /\ to_list input = _x
    /\ W64.to_uint in_0 = cdiv (out * spx_a) 8
    /\ W32.to_uint bits = 8 * cdiv (out * spx_a) 8 - out * spx_a
    /\ W32.to_uint total = be_int (take (cdiv (out * spx_a) 8) _x) %% 2 ^ 32
    /\ (forall k, 0 <= k < out => W32.to_uint baseb.[k] = digit _x spx_a k)).                                                                                (* outer invariant: after out digits, in_0, bits and total are the state of Algorithm 4 (base_2b_state), and the out digits written are the spec's *)
- wp.                                                                                                                                                        (* the outer body: consume the digit computation after the inner loop *)
  while (0 <= out < spx_k
      /\ to_list input = _x
      /\ cdiv (out * spx_a) 8 <= W64.to_uint in_0 <= cdiv ((out + 1) * spx_a) 8
      /\ W32.to_uint bits = 8 * W64.to_uint in_0 - out * spx_a
      /\ W32.to_uint total = be_int (take (W64.to_uint in_0) _x) %% 2 ^ 32
      /\ (forall k, 0 <= k < out => W32.to_uint baseb.[k] = digit _x spx_a k)).                                                                              (* inner invariant: between cdiv(out b, 8) and cdiv((out + 1) b, 8) bytes read, total their big-endian value mod 2^32 *)
  + auto.                                                                                                                                                    (* the inner body: one more byte *)
    move=> &hr [[#] ho0 hoN hx hin0 hin1 hbits htot hk hb].                                                                                                  (* the inner invariant, and hb: bits < b *)
    have hsx : size _x = md_len by rewrite -hx size_to_list; smt().                                                                                          (* the input has md_len bytes *)
    rewrite W32.ultE W32.of_uintK (modz_small spx_a) 1:/# /= in hb.                                                                                          (* hb: bits < a, as integers *)
    have hlt : W64.to_uint in_0{hr} < cdiv ((out{hr} + 1) * spx_a) 8 by rewrite /cdiv; smt().                                                                (* fewer than b bits buffered: the byte to read is still part of this digit *)
    have hcn : cdiv ((out{hr} + 1) * spx_a) 8 <= md_len by rewrite hmd /cdiv; apply leq_div2r => /#.                                                         (* ... and inside the input *)
    have hi1 : W64.to_uint (in_0{hr} + W64.one) = W64.to_uint in_0{hr} + 1 by rewrite W64.to_uintD_small /=; smt().                                          (* in_0 + 1 does not wrap around *)
    have hb8 : W32.to_uint (bits{hr} + W32.of_int 8) = W32.to_uint bits{hr} + 8 by rewrite W32.to_uintD_small /=; smt().                                     (* bits + 8 does not wrap around *)
    have hget : nth W8.zero _x (W64.to_uint in_0{hr}) = input{hr}.[W64.to_uint in_0{hr}] by rewrite -hx /to_list nth_mkseq //; smt(W64.to_uint_cmp).         (* the byte read is byte in_0 of the input *)
    rewrite /= hi1 hb8 to_uint_acc8 htot -hget (be_int_take_succ _x) 1:/#.                                                                                   (* total * 256 + byte, and be_int of one more byte *)
    do! split => //; 1..3: smt().                                                                                                                            (* the bounds and bits follow; the total is left *)
    by rewrite (_ : W32.modulus = 4294967296) // -modzDml modzMml modzDml mulzC.                                                                             (* reducing mod 2^32 before or after appending the byte is the same *)
  + skip.                                                                                                                                                    (* between the loops: no code left *)
    move=> &hr [[#] ho0 hoN0 hx hin hbits htot hk] hoN.                                                                                                      (* the outer invariant, and out < N *)
    have hmono : cdiv (out{hr} * spx_a) 8 <= cdiv ((out{hr} + 1) * spx_a) 8 by rewrite /cdiv; apply leq_div2r => /#.                                         (* the bytes needed grow with the digits *)
    split.                                                                                                                                                   (* entering the inner loop, and leaving it *)
    * rewrite hin.                                                                                                                                           (* entering: in_0 is cdiv(out b, 8) ... *)
      by do! split => //.                                                                                                                                    (* ... so the inner invariant holds *)
    * move=> b1 i1 t1 hb [#] _ _ _ hi0 hi1 hb1 ht1 _ /=.                                                                                                     (* leaving: bits, in_0, total when the inner loop stops *)
      rewrite W32.ultE W32.of_uintK (modz_small spx_a) 1:/# /= in hb.                                                                                        (* hb: bits < a, as integers *)
      have hi : W64.to_uint i1 = cdiv ((out{hr} + 1) * spx_a) 8 by move: hi1 hb; rewrite hb1 /cdiv; smt().                                                   (* so exactly cdiv((out + 1) b, 8) bytes are read *)
      have hbs : W32.to_uint (b1 - W32.of_int spx_a) = W32.to_uint b1 - spx_a by rewrite W32.to_uintB ?W32.uleE ?W32.of_uintK ?(modz_small spx_a) /=; smt(). (* bits - b does not wrap around *)
      have hsb : 0 <= W32.to_uint (b1 - W32.of_int spx_a) < 8 by rewrite hbs hb1 hi /cdiv; smt().                                                            (* the bits left over: fewer than 8 *)
      have hdig := digit_word t1 (b1 - W32.of_int spx_a) spx_a _ _; 1,2: smt().                                                                              (* the word written is total / 2^(bits - b) mod 2^b *)
      rewrite /= in hdig.                                                                                                                                    (* with the mask 2^b - 1 computed *)
      split; 1: smt().                                                                                                                                       (* out + 1 <= N *)
      split; 1: done.                                                                                                                                        (* the input is unchanged *)
      split; 1: done.                                                                                                                                        (* in_0 is cdiv((out + 1) b, 8) *)
      split; 1: by rewrite hbs hb1 hi; ring.                                                                                                                 (* bits is 8 in_0 - (out + 1) b *)
      split; 1: by rewrite ht1 -hi.                                                                                                                          (* total is unchanged *)
      move=> k hk1.                                                                                                                                          (* digit k of the output *)
      rewrite get_setE 1:/#.                                                                                                                                 (* the one just written, or an earlier one *)
      case: (k = out{hr}) => hko; last by apply hk => /#.                                                                                                    (* an earlier one: the invariant *)
      rewrite /spx_t pow2E 1:/# hdig ht1 hbs hb1 hi hko /FIPS205_Encoding_Props.digit /=.                                                                    (* the new one: the mask is 2^a - 1; both sides as integers *)
      have -> : 8 * cdiv ((out{hr} + 1) * spx_a) 8 - out{hr} * spx_a - spx_a = 8 * cdiv ((out{hr} + 1) * spx_a) 8 - (out{hr} + 1) * spx_a by ring.           (* the same shift on both sides *)
      rewrite (_ : 4294967296 = 2 ^ 32) // mod32_window //; smt().                                                                                           (* the window lies below bit 32, so cutting total to 32 bits changes nothing *)
- auto.                                                                                                                                                      (* the code before the outer loop *)
  move=> &hr hx.                                                                                                                                             (* the start memory, and the input is _x *)
  split; 1: by rewrite /cdiv /= /be_int take0 /=; smt().                                                                                                     (* no digits yet: nothing read, total 0 *)
  move=> bb b0 i0 o0 t0 hstop [#] ho0 hoN _ _ _ _ hdk.                                                                                                       (* after the outer loop: out = N *)
  have hsx : size _x = md_len by rewrite -hx size_to_list; smt().                                                                                            (* the input has md_len bytes *)
  rewrite hlgw hlen1 (base_2bE _x spx_a spx_k) //.                                                                                                           (* the spec's base_2b as its N closed-form digits *)
  + smt().                                                                                                                                                   (* 0 < a *)
  + by rewrite hsx hmd.                                                                                                                                      (* the input holds the bytes base_2b reads *)
  apply (eq_from_nth 0); 1: by rewrite size_map size_to_list size_mkseq; smt().                                                                              (* equal lists: same size ... *)
  move=> j; rewrite size_map size_to_list => hj.                                                                                                             (* ... and the same digit j *)
  rewrite (nth_map W32.zero) 1:size_to_list 1:/# nth_mkseq 1:/#.                                                                                             (* digit j of the output array *)
  rewrite nth_mkseq 1:/# /=.                                                                                                                                 (* digit j of the spec *)
  by apply hdk => /#.                                                                                                                                        (* the invariant at out = N *)
qed.

(* Completeness: baseb_fors____base_b always terminates, with the result of the
   specification (total correctness: base_2b_fors_terminates and
   base_2b_fors_correct together). *)
lemma base_2b_fors_complete (_x : bytes) :
  phoare [ M.baseb_fors____base_b :
       to_list input = _x
    ==>
       map W32.to_uint (to_list res) = base_2b _x R.p.`a R.p.`k ] = 1%r.
proof. by conseq base_2b_fors_terminates (base_2b_fors_correct _x). qed.

(* ------------------------------------------------------------------ *)
(* Algorithms 7 and 8, lines 1 to 7: the len base-w digits that Algorithms 7
   and 8 sign: those of the message, then those of the shifted checksum
   (lines 1 to 7). The implementation computes them in __chain_lengths, from
   base_2b and __csum.

   formosa-xmss: Correctness_WOTS.wots_checksum_results (__csum ~
   WOTS.checksum) and the two base_w lemmas; XMSS composes them inside
   pk_from_sig_correct. *)

(* Termination: __chain_lengths always terminates. *)
lemma wots_digits_terminates : islossless M.__chain_lengths.
proof.
proc.                                 (* replace the procedure by its body *)
wp.                                   (* consume the copy of the checksum digits into lengths *)
call base_2b_wots_csum_terminates.    (* base_2b of the checksum bytes terminates *)
while (true) (inc - k).               (* loop over the inc = 2 checksum bytes, variant inc - k *)
- move=> z.                           (* goal 1, the loop body: z is the value of inc - k before it *)
  auto.                               (* one byte of the checksum: straight-line code *)
  smt().                              (* k grows by 1, so inc - k ends below z *)
- wp.                                 (* goal 2: consume inc <- 2 and k <- 0 *)
  inline M.__csum.                    (* __csum has no lemma of its own: replace the call by its body *)
  wp.                                 (* consume the shift after the checksum loop *)
  while (true) (32 - i).              (* the checksum loop over the len_1 digits, variant 32 - i (len_1 = 32 for n = 16) *)
  + move=> z.                         (* its body: z is the value of len_1 - i before it *)
    auto.                             (* one subtraction: straight-line code *)
    smt().                            (* i grows by 1, so len_1 - i ends below z *)
  + wp.                               (* the code before the checksum loop *)
    call base_2b_wots_msg_terminates. (* base_2b of the message terminates *)
    auto.                             (* the remaining assignments *)
    smt().                            (* both loops stop once their variants run out *)
qed.

(* Correctness: if __chain_lengths terminates, its result is the one of the
   specification (partial correctness). *)
lemma wots_digits_correct (_msg : bytes) :
  hoare [ M.__chain_lengths :
       to_list msg = _msg
    ==>
       map W32.to_uint (to_list res) = wots_digits R.p _msg ].
proof.
have hlgw : R.p.`lgw = 4 by smt(p_family).                                                                                                                                                                                                                                  (* lg_w = 4 in every parameter set *)
have hlen1 : len1 R.p = 32 by rewrite /len1 /cdiv hlgw; smt(p_family).                                                                                                                                                                                                      (* len_1 = 32 for n = 16 *)
have hlen2 : len2 R.p = 3 by rewrite /len2; smt(p_family gen_len2_16 gen_len2_24 gen_len2_32).                                                                                                                                                                              (* len_2 = 3 (Validate_Params) *)
have hw : w R.p = 16 by rewrite /w hlgw.                                                                                                                                                                                                                                    (* w = 16 *)
proc.                                                                                                                                                                                                                                                                       (* replace the procedure by its body *)
seq 3 : (to_list msg = _msg
    /\ map W32.to_uint (to_list aux) = base_2b _msg 4 32
    /\ (forall i, 0 <= i < 32 => lengths.[i] = aux.[i])).                                                                                                                                                                                                                   (* 1. the message digits: aux is base_2b(M, 4, len_1), copied into lengths[0 .. len_1) *)
+ wp.                                                                                                                                                                                                                                                                       (* consume the copy into lengths *)
  call (base_2b_wots_msg_correct _msg).                                                                                                                                                                                                                                     (* the lemma of base_2b on the message *)
  auto => &hr hx.                                                                                                                                                                                                                                                           (* the arguments: msg is the message *)
  split; 1: done.                                                                                                                                                                                                                                                           (* its precondition holds *)
  move=> hx' r hr.                                                                                                                                                                                                                                                          (* r: the digits it returns *)
  rewrite -hlgw -hlen1 hr /=.                                                                                                                                                                                                                                               (* they are base_2b(M, lg_w, len_1) *)
  split; 1: done.                                                                                                                                                                                                                                                           (* the message is unchanged *)
  move=> i hi.                                                                                                                                                                                                                                                              (* position i of lengths ... *)
  by rewrite initiE 1:/# /= hi.                                                                                                                                                                                                                                             (* ... is digit i *)
seq 1 : (#pre /\ W32.to_uint csum = 16 * foldl (fun (c i : int) => c + 16 - 1 - nth 0 (base_2b _msg 4 32) i) 0 (range 0 32)).                                                                                                                                               (* 2. the checksum: 16 times the sum of w - 1 - digit (Algorithm 7, lines 1 to 6) *)
+ inline M.__csum.                                                                                                                                                                                                                                                          (* __csum has no lemma of its own: its body *)
  wp.                                                                                                                                                                                                                                                                       (* consume the shift after its loop *)
  while (0 <= i <= 32
      /\ to_list msg = _msg
      /\ map W32.to_uint (to_list aux) = base_2b _msg 4 32
      /\ (forall j, 0 <= j < 32 => lengths.[j] = aux.[j])
      /\ msg0 = Array32.init (fun j => lengths.[0 + j])
      /\ 0 <= foldl (fun (c j : int) => c + 16 - 1 - nth 0 (base_2b _msg 4 32) j) 0 (range 0 i) <= 15 * i
      /\ W32.to_uint csum0 = 15 * (32 - i) + foldl (fun (c j : int) => c + 16 - 1 - nth 0 (base_2b _msg 4 32) j) 0 (range 0 i)).                                                                                                                                            (* invariant: csum0 = 15 (len_1 - i) + the spec's partial sum, which lies in [0, 15 i] *)
  - auto.                                                                                                                                                                                                                                                                   (* the loop body: one subtraction *)
    move=> &hr [[#] hi0 hiN hx hD hl hm0 hS0 hS1 hc] hiN'.                                                                                                                                                                                                                  (* the invariant, and i < len_1 *)
    have hsx : size _msg = 16 by rewrite -hx size_to_list; smt().                                                                                                                                                                                                           (* the message has n bytes *)
    have hdr := base_2b_range _msg 4 32 i{hr} _ _ _; 1,2: smt().                                                                                                                                                                                                            (* digit i lies in [0, 16) ... *)
    + by rewrite hsx /cdiv; smt().                                                                                                                                                                                                                                          (* ... as the message holds the bytes base_2b reads *)
    have hstep : foldl (fun (c j : int) => c + 15 - nth 0 (base_2b _msg 4 32) j) 0 (range 0 (i{hr} + 1)) = foldl (fun (c j : int) => c + 15 - nth 0 (base_2b _msg 4 32) j) 0 (range 0 i{hr}) + 15 - nth 0 (base_2b _msg 4 32) i{hr} by rewrite rangeSr // -cats1 foldl_cat. (* the spec's sum gains 15 - digit i *)
    have hai : W32.to_uint aux{hr}.[i{hr}] = nth 0 (base_2b _msg 4 32) i{hr} by rewrite -hD (nth_map W32.zero) 1:size_to_list 1:/# /to_list nth_mkseq 1:/#.                                                                                                                 (* aux[i] is digit i *)
    have hd : W32.to_uint msg0{hr}.[i{hr}] = nth 0 (base_2b _msg 4 32) i{hr} by rewrite hm0 initiE 1:/# /= hl 1:/# hai.                                                                                                                                                     (* so is the word subtracted *)
    rewrite /= hstep W32.to_uintB ?W32.uleE hd hc; 1: smt().                                                                                                                                                                                                                (* csum0 - digit does not wrap around *)
    smt().                                                                                                                                                                                                                                                                  (* the invariant for i + 1 *)
  - auto.                                                                                                                                                                                                                                                                   (* before and after the loop *)
    move=> &hr [hx [hD hl]] /=.                                                                                                                                                                                                                                             (* the state after step 1 *)
    split.                                                                                                                                                                                                                                                                  (* entering, and leaving *)
    + rewrite range_geq //= W32.of_uintK modz_small; smt().                                                                                                                                                                                                                 (* entering: csum0 = 15 len_1, the sum is empty *)
    + move=> c0 i0 hstop [#] hi0 hiN _ _ _ _ hS0 hS1 hc.                                                                                                                                                                                                                    (* leaving: i = len_1 *)
      have hi : i0 = 32 by smt().                                                                                                                                                                                                                                           (* the loop ran len_1 times *)
      split; 1: done.                                                                                                                                                                                                                                                       (* step 1's facts still hold *)
      rewrite W32.shl_shlw // W32.to_uint_shl // hc hi /=.                                                                                                                                                                                                                  (* the shift by 4 multiplies by 16 ... *)
      rewrite modz_small; smt().                                                                                                                                                                                                                                            (* ... below 2^32, as the sum is at most 15 len_1 *)
seq 3 : (#pre /\ to_list csum_basew = toByte (W32.to_uint csum) 2).                                                                                                                                                                                                         (* 3. the checksum as two big-endian bytes *)
+ while (#pre
      /\ inc = 2
      /\ 0 <= k <= 2
      /\ (forall j, 0 <= j < k => csum_basew.[1 - j] = W8.of_int (W32.to_uint csum %/ 256 ^ j))).                                                                                                                                                                           (* invariant: byte 1 - j is csum / 256^j for the k bytes written *)
  - auto.                                                                                                                                                                                                                                                                   (* the loop body: one byte *)
    move=> &hr [#] hx hD hl hc hinc hk0 hk2 hj hk /=.                                                                                                                                                                                                                       (* the invariant, and k < 2 *)
    have hbyte : truncateu8 ((csum{hr} `>>` W8.of_int (k{hr} * 8)) `&` W32.of_int 255) = W8.of_int (W32.to_uint csum{hr} %/ 256 ^ k{hr}).                                                                                                                                   (* the byte stored is csum / 256^k *)
    + rewrite W32.shr_shrw 1:/# (_ : 255 = 2 ^ 8 - 1) // W32.and_mod // /W4u8.truncateu8 W32.of_uintK W32.to_uint_shr 1:/#.                                                                                                                                                 (* shift and mask as integers *)
      rewrite (modz_small (W32.to_uint csum{hr} %/ 2 ^ (k{hr} * 8) %% W8.modulus) W32.modulus); 1: smt(modz_ge0 ltz_pmod).                                                                                                                                                  (* the byte is below 2^32 *)
      by rewrite W8.of_int_mod mulzC exprM.                                                                                                                                                                                                                                 (* and of_int takes it mod 256; 2^(8k) = 256^k *)
    do! split => //; 1,2: smt().                                                                                                                                                                                                                                            (* the bounds; the bytes are left *)
    move=> j hj1.                                                                                                                                                                                                                                                           (* byte 1 - j *)
    rewrite get_setE 1:/#.                                                                                                                                                                                                                                                  (* the one just stored, or an earlier one *)
    case: (1 - j = 1 - k{hr}) => hjk; first by rewrite hbyte; congr; smt().                                                                                                                                                                                                 (* the one just stored: hbyte *)
    by apply hj => /#.                                                                                                                                                                                                                                                      (* an earlier one: the invariant *)
  - auto.                                                                                                                                                                                                                                                                   (* before and after the loop *)
    move=> &hr [#] hx hD hl hc /=.                                                                                                                                                                                                                                          (* the state after step 2 *)
    split; 1: smt().                                                                                                                                                                                                                                                        (* entering: inc = 2, no byte yet *)
    move=> bw k0 hstop [#] _ _ _ _ hk0 hk2 hj.                                                                                                                                                                                                                              (* leaving: k = 2 *)
    split; 1: done.                                                                                                                                                                                                                                                         (* the earlier facts still hold *)
    rewrite toByteE // /be_bytes /mkseq -iotaredE /= /to_list /mkseq -iotaredE /=.                                                                                                                                                                                          (* toByte(csum, 2) as its two bytes *)
    split.                                                                                                                                                                                                                                                                  (* byte 0 and byte 1 *)
    + by rewrite (hj 1) 1:/# expr1.                                                                                                                                                                                                                                         (* byte 0: csum / 256 *)
    + by rewrite (hj 0) 1:/# expr0.                                                                                                                                                                                                                                         (* byte 1: csum *)
wp.                                                                                                                                                                                                                                                                         (* 4. consume the copy of the checksum digits into lengths *)
call (base_2b_wots_csum_correct (toByte (16 * foldl (fun (c i : int) => c + 16 - 1 - nth 0 (base_2b _msg 4 32) i) 0 (range 0 32)) 2)).                                                                                                                                      (* the lemma of base_2b on the checksum bytes *)
auto => &hr [#] hx hD hl hc hb /=.                                                                                                                                                                                                                                          (* the state after step 3 *)
split; 1: by rewrite hb hc.                                                                                                                                                                                                                                                 (* its precondition: the bytes are toByte(csum, 2) *)
move=> _ r hr.                                                                                                                                                                                                                                                              (* r: the three checksum digits *)
rewrite hlgw hlen2 in hr.                                                                                                                                                                                                                                                   (* they are base_2b(toByte(csum, 2), 4, 3) *)
rewrite /wots_digits hlgw hlen1 hlen2 hw /cdiv /=.                                                                                                                                                                                                                          (* the spec: the message digits, then the checksum digits *)
rewrite mulzC -hr -hD -map_cat.                                                                                                                                                                                                                                             (* both digit lists as the words of aux ++ r *)
congr.                                                                                                                                                                                                                                                                      (* compare the word lists *)
apply (eq_from_nth W32.zero); 1: by rewrite size_cat !size_to_list; smt().                                                                                                                                                                                                  (* same size, len_1 + 3 ... *)
move=> j; rewrite size_to_list => hj.                                                                                                                                                                                                                                       (* ... and the same word j *)
rewrite /to_list nth_mkseq 1:/# /= initiE 1:/# /= nth_cat size_mkseq.                                                                                                                                                                                                       (* word j of lengths, and of aux ++ r *)
case: (j < 32) => hjl.                                                                                                                                                                                                                                                      (* a message digit, or a checksum digit *)
+ rewrite ifF 1:/# ifT 1:/# nth_mkseq 1:/# /= hl /#.                                                                                                                                                                                                                        (* a message digit: aux[j] *)
+ rewrite ifT 1:/# ifF 1:/# nth_mkseq 1:/# /#.                                                                                                                                                                                                                              (* a checksum digit: r[j - len_1] *)
qed.

(* Completeness: __chain_lengths always terminates, with the result of the
   specification (total correctness: wots_digits_terminates and
   wots_digits_correct together). *)
lemma wots_digits_complete (_msg : bytes) :
  phoare [ M.__chain_lengths :
       to_list msg = _msg
    ==>
       map W32.to_uint (to_list res) = wots_digits R.p _msg ] = 1%r.
proof. by conseq wots_digits_terminates (wots_digits_correct _msg). qed.

end EncodingSha2sT.

(* ==================================================================== *)
(* Encoding, for the SHA2 parameter sets with n = 24 and 32 (SLH-DSA-
   SHA2-192s/f, -256s/f). *)
abstract theory EncodingSha2lT.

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
(* Algorithm 4: base_2b(M, lg_w, len_1): the len_1 base-w digits of the
   n-byte message a WOTS+ key signs (Algorithms 7 and 8, line 2).

   formosa-xmss: Correctness_WOTS.base_w_results_64 (64 digits of 32 bytes,
   w = 16): adapt the length to len_1 = 2n. *)

(* Termination: baseb_wots_m____base_b always terminates. *)
lemma base_2b_wots_msg_terminates : islossless M.baseb_wots_m____base_b.
proof.
proc.                                                    (* replace the procedure by its body *)
while (true) (spx_len1 - out).                           (* outer loop: one digit per pass, variant spx_len1 - out *)
- move=> z.                                              (* goal 1, the outer body: z is the value of spx_len1 - out before it *)
  wp.                                                    (* consume the code after the inner loop: the inner loop is now last *)
  while (true) (4 - to_uint bits).                       (* inner loop: read bytes until 4 bits are buffered *)
  + move=> z0.                                           (* inner goal 1, the inner body: z0 is the value of 4 - to_uint bits *)
    auto.                                                (* the body adds 8 to bits, and terminates *)
    move=> &hr [hb <-].                                  (* hb: bits < 4, as words *)
    rewrite W32.ultE /= in hb.                           (* hb as integers: to_uint bits < 4 *)
    rewrite W32.to_uintD_small /=; smt(W32.to_uint_cmp). (* bits + 8 does not wrap around, so the variant drops by 8 *)
  + auto.                                                (* inner goal 2: the inner loop has stopped *)
    move=> &hr [_ <-] b.                                 (* b: the value of bits when it stops *)
    rewrite W32.ultE /=.                                 (* the loop condition as integers *)
    smt().                                               (* variant <= 0 stops the loop; out + 1 lowers the outer variant *)
- auto.                                                  (* goal 2, the code before the outer loop: out <- 0, terminates *)
  smt().                                                 (* once spx_len1 - out <= 0, out < spx_len1 is false: the loop has stopped *)
qed.

(* Correctness: if baseb_wots_m____base_b terminates, its result is the one of the
   specification (partial correctness). *)
lemma base_2b_wots_msg_correct (_x : bytes) :
  hoare [ M.baseb_wots_m____base_b :
       to_list input = _x
    ==>
       map W32.to_uint (to_list res) = base_2b _x R.p.`lgw (len1 R.p) ].
proof.
have hlgw : R.p.`lgw = 4 by smt(p_family).                                                                                                           (* lg_w = 4 in every parameter set *)
have hlen1 : len1 R.p = spx_len1 by rewrite /len1 /spx_len1 /spx_n /cdiv hlgw; smt(p_family).                                                        (* len_1 is the model's spx_len1 *)
have hn : 0 < spx_n <= 32 by rewrite /spx_n; smt(p_family).                                                                                          (* n is at most 32 *)
have hl1 : spx_len1 = 2 * spx_n by rewrite /spx_len1; smt().                                                                                         (* len_1 = 2n: two digits per byte *)
proc.                                                                                                                                                (* replace the procedure by its body *)
while (0 <= out <= spx_len1
    /\ to_list input = _x
    /\ W64.to_uint in_0 = cdiv (out * 4) 8
    /\ W32.to_uint bits = 8 * cdiv (out * 4) 8 - out * 4
    /\ W32.to_uint total = be_int (take (cdiv (out * 4) 8) _x) %% 2 ^ 32
    /\ (forall k, 0 <= k < out => W32.to_uint baseb.[k] = digit _x 4 k)).                                                                            (* outer invariant: after out digits, in_0, bits and total are the state of Algorithm 4 (base_2b_state), and the out digits written are the spec's *)
- wp.                                                                                                                                                (* the outer body: consume the digit computation after the inner loop *)
  while (0 <= out < spx_len1
      /\ to_list input = _x
      /\ cdiv (out * 4) 8 <= W64.to_uint in_0 <= cdiv ((out + 1) * 4) 8
      /\ W32.to_uint bits = 8 * W64.to_uint in_0 - out * 4
      /\ W32.to_uint total = be_int (take (W64.to_uint in_0) _x) %% 2 ^ 32
      /\ (forall k, 0 <= k < out => W32.to_uint baseb.[k] = digit _x 4 k)).                                                                          (* inner invariant: between cdiv(out b, 8) and cdiv((out + 1) b, 8) bytes read, total their big-endian value mod 2^32 *)
  + auto.                                                                                                                                            (* the inner body: one more byte *)
    move=> &hr [[#] ho0 hoN hx hin0 hin1 hbits htot hk hb].                                                                                          (* the inner invariant, and hb: bits < b *)
    have hsx : size _x = spx_n by rewrite -hx size_to_list; smt().                                                                                   (* the input has spx_n bytes *)
    rewrite W32.ultE /= in hb.                                                                                                                       (* hb as integers *)
    have hlt : W64.to_uint in_0{hr} < cdiv ((out{hr} + 1) * 4) 8 by rewrite /cdiv; smt().                                                            (* fewer than b bits buffered: the byte to read is still part of this digit *)
    have hcn : cdiv ((out{hr} + 1) * 4) 8 <= spx_n by rewrite /cdiv; smt().                                                                          (* ... and inside the input *)
    have hi1 : W64.to_uint (in_0{hr} + W64.one) = W64.to_uint in_0{hr} + 1 by rewrite W64.to_uintD_small /=; smt().                                  (* in_0 + 1 does not wrap around *)
    have hb8 : W32.to_uint (bits{hr} + W32.of_int 8) = W32.to_uint bits{hr} + 8 by rewrite W32.to_uintD_small /=; smt().                             (* bits + 8 does not wrap around *)
    have hget : nth W8.zero _x (W64.to_uint in_0{hr}) = input{hr}.[W64.to_uint in_0{hr}] by rewrite -hx /to_list nth_mkseq //; smt(W64.to_uint_cmp). (* the byte read is byte in_0 of the input *)
    rewrite /= hi1 hb8 to_uint_acc8 htot -hget (be_int_take_succ _x) 1:/#.                                                                           (* total * 256 + byte, and be_int of one more byte *)
    do! split => //; 1..3: smt().                                                                                                                    (* the bounds and bits follow; the total is left *)
    by rewrite (_ : W32.modulus = 4294967296) // -modzDml modzMml modzDml mulzC.                                                                     (* reducing mod 2^32 before or after appending the byte is the same *)
  + skip.                                                                                                                                            (* between the loops: no code left *)
    move=> &hr [[#] ho0 hoN0 hx hin hbits htot hk] hoN.                                                                                              (* the outer invariant, and out < N *)
    have hmono : cdiv (out{hr} * 4) 8 <= cdiv ((out{hr} + 1) * 4) 8 by rewrite /cdiv; apply leq_div2r => /#.                                         (* the bytes needed grow with the digits *)
    split.                                                                                                                                           (* entering the inner loop, and leaving it *)
    * rewrite hin.                                                                                                                                   (* entering: in_0 is cdiv(out b, 8) ... *)
      by do! split => //.                                                                                                                            (* ... so the inner invariant holds *)
    * move=> b1 i1 t1 hb [#] _ _ _ hi0 hi1 hb1 ht1 _ /=.                                                                                             (* leaving: bits, in_0, total when the inner loop stops *)
      rewrite W32.ultE /= in hb.                                                                                                                     (* hb: bits >= b, as integers *)
      have hi : W64.to_uint i1 = cdiv ((out{hr} + 1) * 4) 8 by move: hi1 hb; rewrite hb1 /cdiv; smt().                                               (* so exactly cdiv((out + 1) b, 8) bytes are read *)
      have hbs : W32.to_uint (b1 - W32.of_int 4) = W32.to_uint b1 - 4 by rewrite W32.to_uintB ?W32.uleE /=; smt().                                   (* bits - b does not wrap around *)
      have hsb : 0 <= W32.to_uint (b1 - W32.of_int 4) < 8 by rewrite hbs hb1 hi /cdiv; smt().                                                        (* the bits left over: fewer than 8 *)
      have hdig := digit_word t1 (b1 - W32.of_int 4) 4 _ _; 1,2: smt().                                                                              (* the word written is total / 2^(bits - b) mod 2^b *)
      rewrite /= in hdig.                                                                                                                            (* with the mask 2^b - 1 computed *)
      split; 1: smt().                                                                                                                               (* out + 1 <= N *)
      split; 1: done.                                                                                                                                (* the input is unchanged *)
      split; 1: done.                                                                                                                                (* in_0 is cdiv((out + 1) b, 8) *)
      split; 1: by rewrite hbs hb1 hi; ring.                                                                                                         (* bits is 8 in_0 - (out + 1) b *)
      split; 1: by rewrite ht1 -hi.                                                                                                                  (* total is unchanged *)
      move=> k hk1.                                                                                                                                  (* digit k of the output *)
      rewrite get_setE 1:/#.                                                                                                                         (* the one just written, or an earlier one *)
      case: (k = out{hr}) => hko; last by apply hk => /#.                                                                                            (* an earlier one: the invariant *)
      rewrite hdig ht1 hbs hb1 hi hko /FIPS205_Encoding_Props.digit /=.                                                                              (* the new one: both sides as integers *)
      have -> : 8 * cdiv ((out{hr} + 1) * 4) 8 - out{hr} * 4 - 4 = 8 * cdiv ((out{hr} + 1) * 4) 8 - (out{hr} + 1) * 4 by ring.                       (* the same shift on both sides *)
      rewrite (_ : 16 = 2 ^ 4) // (_ : 4294967296 = 2 ^ 32) // mod32_window //; smt().                                                               (* the window lies below bit 32, so cutting total to 32 bits changes nothing *)
- auto.                                                                                                                                              (* the code before the outer loop *)
  move=> &hr hx.                                                                                                                                     (* the start memory, and the input is _x *)
  split; 1: by rewrite /cdiv /= /be_int take0 /=; smt().                                                                                             (* no digits yet: nothing read, total 0 *)
  move=> bb b0 i0 o0 t0 hstop [#] ho0 hoN _ _ _ _ hdk.                                                                                               (* after the outer loop: out = N *)
  have hsx : size _x = spx_n by rewrite -hx size_to_list; smt().                                                                                     (* the input has spx_n bytes *)
  rewrite hlgw hlen1 (base_2bE _x 4 spx_len1) //.                                                                                                    (* the spec's base_2b as its N closed-form digits *)
  + rewrite hsx hl1 /cdiv; smt().                                                                                                                    (* the input holds the bytes base_2b reads *)
  apply (eq_from_nth 0); 1: by rewrite size_map size_to_list size_mkseq; smt().                                                                      (* equal lists: same size ... *)
  move=> j; rewrite size_map size_to_list => hj.                                                                                                     (* ... and the same digit j *)
  rewrite (nth_map W32.zero) 1:size_to_list 1:/# nth_mkseq 1:/#.                                                                                     (* digit j of the output array *)
  rewrite nth_mkseq 1:/# /=.                                                                                                                         (* digit j of the spec *)
  by apply hdk => /#.                                                                                                                                (* the invariant at out = N *)
qed.

(* Completeness: baseb_wots_m____base_b always terminates, with the result of the
   specification (total correctness: base_2b_wots_msg_terminates and
   base_2b_wots_msg_correct together). *)
lemma base_2b_wots_msg_complete (_x : bytes) :
  phoare [ M.baseb_wots_m____base_b :
       to_list input = _x
    ==>
       map W32.to_uint (to_list res) = base_2b _x R.p.`lgw (len1 R.p) ] = 1%r.
proof. by conseq base_2b_wots_msg_terminates (base_2b_wots_msg_correct _x). qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 4: base_2b(toByte(csum, 2), lg_w, len_2): the len_2 = 3 base-w
   digits of the checksum (Algorithms 7 and 8, line 7).

   formosa-xmss: Correctness_WOTS.base_w_results_3 (3 digits of 2 bytes):
   reusable almost as is. *)

(* Termination: baseb_wots_c____base_b always terminates. *)
lemma base_2b_wots_csum_terminates : islossless M.baseb_wots_c____base_b.
proof.
proc.                                                    (* replace the procedure by its body *)
while (true) (3 - out).                                  (* outer loop: one digit per pass, variant 3 - out *)
- move=> z.                                              (* goal 1, the outer body: z is the value of 3 - out before it *)
  wp.                                                    (* consume the code after the inner loop: the inner loop is now last *)
  while (true) (4 - to_uint bits).                       (* inner loop: read bytes until 4 bits are buffered *)
  + move=> z0.                                           (* inner goal 1, the inner body: z0 is the value of 4 - to_uint bits *)
    auto.                                                (* the body adds 8 to bits, and terminates *)
    move=> &hr [hb <-].                                  (* hb: bits < 4, as words *)
    rewrite W32.ultE /= in hb.                           (* hb as integers: to_uint bits < 4 *)
    rewrite W32.to_uintD_small /=; smt(W32.to_uint_cmp). (* bits + 8 does not wrap around, so the variant drops by 8 *)
  + auto.                                                (* inner goal 2: the inner loop has stopped *)
    move=> &hr [_ <-] b.                                 (* b: the value of bits when it stops *)
    rewrite W32.ultE /=.                                 (* the loop condition as integers *)
    smt().                                               (* variant <= 0 stops the loop; out + 1 lowers the outer variant *)
- auto.                                                  (* goal 2, the code before the outer loop: out <- 0, terminates *)
  smt().                                                 (* once 3 - out <= 0, out < 3 is false: the loop has stopped *)
qed.

(* Correctness: if baseb_wots_c____base_b terminates, its result is the one of the
   specification (partial correctness). *)
lemma base_2b_wots_csum_correct (_x : bytes) :
  hoare [ M.baseb_wots_c____base_b :
       to_list input = _x
    ==>
       map W32.to_uint (to_list res) = base_2b _x R.p.`lgw (len2 R.p) ].
proof.
have hlgw : R.p.`lgw = 4 by smt(p_family).                                                                                                           (* lg_w = 4 in every parameter set *)
have hlen1 : len2 R.p = 3 by rewrite /len2; smt(p_family gen_len2_16 gen_len2_24 gen_len2_32).                                                       (* len_2 = 3 in every parameter set (Validate_Params) *)
proc.                                                                                                                                                (* replace the procedure by its body *)
while (0 <= out <= 3
    /\ to_list input = _x
    /\ W64.to_uint in_0 = cdiv (out * 4) 8
    /\ W32.to_uint bits = 8 * cdiv (out * 4) 8 - out * 4
    /\ W32.to_uint total = be_int (take (cdiv (out * 4) 8) _x) %% 2 ^ 32
    /\ (forall k, 0 <= k < out => W32.to_uint baseb.[k] = digit _x 4 k)).                                                                            (* outer invariant: after out digits, in_0, bits and total are the state of Algorithm 4 (base_2b_state), and the out digits written are the spec's *)
- wp.                                                                                                                                                (* the outer body: consume the digit computation after the inner loop *)
  while (0 <= out < 3
      /\ to_list input = _x
      /\ cdiv (out * 4) 8 <= W64.to_uint in_0 <= cdiv ((out + 1) * 4) 8
      /\ W32.to_uint bits = 8 * W64.to_uint in_0 - out * 4
      /\ W32.to_uint total = be_int (take (W64.to_uint in_0) _x) %% 2 ^ 32
      /\ (forall k, 0 <= k < out => W32.to_uint baseb.[k] = digit _x 4 k)).                                                                          (* inner invariant: between cdiv(out b, 8) and cdiv((out + 1) b, 8) bytes read, total their big-endian value mod 2^32 *)
  + auto.                                                                                                                                            (* the inner body: one more byte *)
    move=> &hr [[#] ho0 hoN hx hin0 hin1 hbits htot hk hb].                                                                                          (* the inner invariant, and hb: bits < b *)
    have hsx : size _x = 2 by rewrite -hx size_to_list; smt().                                                                                       (* the input has 2 bytes *)
    rewrite W32.ultE /= in hb.                                                                                                                       (* hb as integers *)
    have hlt : W64.to_uint in_0{hr} < cdiv ((out{hr} + 1) * 4) 8 by rewrite /cdiv; smt().                                                            (* fewer than b bits buffered: the byte to read is still part of this digit *)
    have hcn : cdiv ((out{hr} + 1) * 4) 8 <= 2 by rewrite /cdiv; smt().                                                                              (* ... and inside the input *)
    have hi1 : W64.to_uint (in_0{hr} + W64.one) = W64.to_uint in_0{hr} + 1 by rewrite W64.to_uintD_small /=; smt().                                  (* in_0 + 1 does not wrap around *)
    have hb8 : W32.to_uint (bits{hr} + W32.of_int 8) = W32.to_uint bits{hr} + 8 by rewrite W32.to_uintD_small /=; smt().                             (* bits + 8 does not wrap around *)
    have hget : nth W8.zero _x (W64.to_uint in_0{hr}) = input{hr}.[W64.to_uint in_0{hr}] by rewrite -hx /to_list nth_mkseq //; smt(W64.to_uint_cmp). (* the byte read is byte in_0 of the input *)
    rewrite /= hi1 hb8 to_uint_acc8 htot -hget (be_int_take_succ _x) 1:/#.                                                                           (* total * 256 + byte, and be_int of one more byte *)
    do! split => //; 1..3: smt().                                                                                                                    (* the bounds and bits follow; the total is left *)
    by rewrite (_ : W32.modulus = 4294967296) // -modzDml modzMml modzDml mulzC.                                                                     (* reducing mod 2^32 before or after appending the byte is the same *)
  + skip.                                                                                                                                            (* between the loops: no code left *)
    move=> &hr [[#] ho0 hoN0 hx hin hbits htot hk] hoN.                                                                                              (* the outer invariant, and out < N *)
    have hmono : cdiv (out{hr} * 4) 8 <= cdiv ((out{hr} + 1) * 4) 8 by rewrite /cdiv; apply leq_div2r => /#.                                         (* the bytes needed grow with the digits *)
    split.                                                                                                                                           (* entering the inner loop, and leaving it *)
    * rewrite hin.                                                                                                                                   (* entering: in_0 is cdiv(out b, 8) ... *)
      by do! split => //.                                                                                                                            (* ... so the inner invariant holds *)
    * move=> b1 i1 t1 hb [#] _ _ _ hi0 hi1 hb1 ht1 _ /=.                                                                                             (* leaving: bits, in_0, total when the inner loop stops *)
      rewrite W32.ultE /= in hb.                                                                                                                     (* hb: bits >= b, as integers *)
      have hi : W64.to_uint i1 = cdiv ((out{hr} + 1) * 4) 8 by move: hi1 hb; rewrite hb1 /cdiv; smt().                                               (* so exactly cdiv((out + 1) b, 8) bytes are read *)
      have hbs : W32.to_uint (b1 - W32.of_int 4) = W32.to_uint b1 - 4 by rewrite W32.to_uintB ?W32.uleE /=; smt().                                   (* bits - b does not wrap around *)
      have hsb : 0 <= W32.to_uint (b1 - W32.of_int 4) < 8 by rewrite hbs hb1 hi /cdiv; smt().                                                        (* the bits left over: fewer than 8 *)
      have hdig := digit_word t1 (b1 - W32.of_int 4) 4 _ _; 1,2: smt().                                                                              (* the word written is total / 2^(bits - b) mod 2^b *)
      rewrite /= in hdig.                                                                                                                            (* with the mask 2^b - 1 computed *)
      split; 1: smt().                                                                                                                               (* out + 1 <= N *)
      split; 1: done.                                                                                                                                (* the input is unchanged *)
      split; 1: done.                                                                                                                                (* in_0 is cdiv((out + 1) b, 8) *)
      split; 1: by rewrite hbs hb1 hi; ring.                                                                                                         (* bits is 8 in_0 - (out + 1) b *)
      split; 1: by rewrite ht1 -hi.                                                                                                                  (* total is unchanged *)
      move=> k hk1.                                                                                                                                  (* digit k of the output *)
      rewrite get_setE 1:/#.                                                                                                                         (* the one just written, or an earlier one *)
      case: (k = out{hr}) => hko; last by apply hk => /#.                                                                                            (* an earlier one: the invariant *)
      rewrite hdig ht1 hbs hb1 hi hko /FIPS205_Encoding_Props.digit /=.                                                                              (* the new one: both sides as integers *)
      have -> : 8 * cdiv ((out{hr} + 1) * 4) 8 - out{hr} * 4 - 4 = 8 * cdiv ((out{hr} + 1) * 4) 8 - (out{hr} + 1) * 4 by ring.                       (* the same shift on both sides *)
      rewrite (_ : 16 = 2 ^ 4) // (_ : 4294967296 = 2 ^ 32) // mod32_window //; smt().                                                               (* the window lies below bit 32, so cutting total to 32 bits changes nothing *)
- auto.                                                                                                                                              (* the code before the outer loop *)
  move=> &hr hx.                                                                                                                                     (* the start memory, and the input is _x *)
  split; 1: by rewrite /cdiv /= /be_int take0 /=; smt().                                                                                             (* no digits yet: nothing read, total 0 *)
  move=> bb b0 i0 o0 t0 hstop [#] ho0 hoN _ _ _ _ hdk.                                                                                               (* after the outer loop: out = N *)
  have hsx : size _x = 2 by rewrite -hx size_to_list; smt().                                                                                         (* the input has 2 bytes *)
  rewrite hlgw hlen1 (base_2bE _x 4 3) //.                                                                                                           (* the spec's base_2b as its N closed-form digits *)
  + rewrite hsx /cdiv; smt().                                                                                                                        (* the input holds the bytes base_2b reads *)
  apply (eq_from_nth 0); 1: by rewrite size_map size_to_list size_mkseq; smt().                                                                      (* equal lists: same size ... *)
  move=> j; rewrite size_map size_to_list => hj.                                                                                                     (* ... and the same digit j *)
  rewrite (nth_map W32.zero) 1:size_to_list 1:/# nth_mkseq 1:/#.                                                                                     (* digit j of the output array *)
  rewrite nth_mkseq 1:/# /=.                                                                                                                         (* digit j of the spec *)
  by apply hdk => /#.                                                                                                                                (* the invariant at out = N *)
qed.

(* Completeness: baseb_wots_c____base_b always terminates, with the result of the
   specification (total correctness: base_2b_wots_csum_terminates and
   base_2b_wots_csum_correct together). *)
lemma base_2b_wots_csum_complete (_x : bytes) :
  phoare [ M.baseb_wots_c____base_b :
       to_list input = _x
    ==>
       map W32.to_uint (to_list res) = base_2b _x R.p.`lgw (len2 R.p) ] = 1%r.
proof. by conseq base_2b_wots_csum_terminates (base_2b_wots_csum_correct _x). qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 4: base_2b(md, a, k): the k FORS indices of a bits each
   (Algorithms 16 and 17, line 2 resp. 1).

   formosa-xmss: none (XMSS has no FORS); the loop structure is the one of
   Correctness_WOTS.base_w_results_64 with b = a instead of 4. *)

(* Termination: baseb_fors____base_b always terminates. *)
lemma base_2b_fors_terminates : islossless M.baseb_fors____base_b.
proof.
have ha : 0 < spx_a <= 14 by rewrite /spx_a; smt(p_family).         (* a, the FORS tree height, is at most 14 in every parameter set *)
proc.                                                               (* replace the procedure by its body *)
while (true) (spx_k - out).                                         (* outer loop: one digit per pass, variant spx_k - out *)
- move=> z.                                                         (* goal 1, the outer body: z is the value of spx_k - out before it *)
  wp.                                                               (* consume the code after the inner loop: the inner loop is now last *)
  while (true) (spx_a - to_uint bits).                              (* inner loop: read bytes until a bits are buffered *)
  + move=> z0.                                                      (* inner goal 1, the inner body: z0 is the value of spx_a - to_uint bits *)
    auto.                                                           (* the body adds 8 to bits, and terminates *)
    move=> &hr [hb <-].                                             (* hb: bits < a, as words *)
    rewrite W32.ultE W32.of_uintK (modz_small spx_a) 1:/# /= in hb. (* hb as integers: to_uint bits < a *)
    rewrite W32.to_uintD_small /=; smt(W32.to_uint_cmp).            (* bits + 8 does not wrap around, so the variant drops by 8 *)
  + auto.                                                           (* inner goal 2: the inner loop has stopped *)
    move=> &hr [_ <-] b.                                            (* b: the value of bits when it stops *)
    rewrite W32.ultE W32.of_uintK (modz_small spx_a) 1:/# /=.       (* the loop condition as integers *)
    smt().                                                          (* variant <= 0 stops the loop; out + 1 lowers the outer variant *)
- auto.                                                             (* goal 2, the code before the outer loop: out <- 0, terminates *)
  smt().                                                            (* once spx_k - out <= 0, out < spx_k is false: the loop has stopped *)
qed.

(* Correctness: if baseb_fors____base_b terminates, its result is the one of the
   specification (partial correctness). *)
lemma base_2b_fors_correct (_x : bytes) :
  hoare [ M.baseb_fors____base_b :
       to_list input = _x
    ==>
       map W32.to_uint (to_list res) = base_2b _x R.p.`a R.p.`k ].
proof.
have ha : 0 < spx_a <= 14 by rewrite /spx_a; smt(p_family).                                                                                                  (* a, the FORS tree height, is at most 14 in every parameter set *)
have hk0 : 0 < spx_k by rewrite /spx_k; smt(p_family).                                                                                                       (* k is positive *)
have hlgw : R.p.`a = spx_a by rewrite /spx_a.                                                                                                                (* the spec's a is the model's spx_a *)
have hlen1 : R.p.`k = spx_k by rewrite /spx_k.                                                                                                               (* the spec's k is the model's spx_k *)
have hmd : md_len = cdiv (spx_k * spx_a) 8 by rewrite /md_len /cdiv.                                                                                         (* md holds the k a bits of the indices *)
have hmdb : 0 < md_len <= 64 by rewrite /md_len /spx_k /spx_a; smt(p_family).                                                                                (* md is at most 64 bytes *)
proc.                                                                                                                                                        (* replace the procedure by its body *)
while (0 <= out <= spx_k
    /\ to_list input = _x
    /\ W64.to_uint in_0 = cdiv (out * spx_a) 8
    /\ W32.to_uint bits = 8 * cdiv (out * spx_a) 8 - out * spx_a
    /\ W32.to_uint total = be_int (take (cdiv (out * spx_a) 8) _x) %% 2 ^ 32
    /\ (forall k, 0 <= k < out => W32.to_uint baseb.[k] = digit _x spx_a k)).                                                                                (* outer invariant: after out digits, in_0, bits and total are the state of Algorithm 4 (base_2b_state), and the out digits written are the spec's *)
- wp.                                                                                                                                                        (* the outer body: consume the digit computation after the inner loop *)
  while (0 <= out < spx_k
      /\ to_list input = _x
      /\ cdiv (out * spx_a) 8 <= W64.to_uint in_0 <= cdiv ((out + 1) * spx_a) 8
      /\ W32.to_uint bits = 8 * W64.to_uint in_0 - out * spx_a
      /\ W32.to_uint total = be_int (take (W64.to_uint in_0) _x) %% 2 ^ 32
      /\ (forall k, 0 <= k < out => W32.to_uint baseb.[k] = digit _x spx_a k)).                                                                              (* inner invariant: between cdiv(out b, 8) and cdiv((out + 1) b, 8) bytes read, total their big-endian value mod 2^32 *)
  + auto.                                                                                                                                                    (* the inner body: one more byte *)
    move=> &hr [[#] ho0 hoN hx hin0 hin1 hbits htot hk hb].                                                                                                  (* the inner invariant, and hb: bits < b *)
    have hsx : size _x = md_len by rewrite -hx size_to_list; smt().                                                                                          (* the input has md_len bytes *)
    rewrite W32.ultE W32.of_uintK (modz_small spx_a) 1:/# /= in hb.                                                                                          (* hb: bits < a, as integers *)
    have hlt : W64.to_uint in_0{hr} < cdiv ((out{hr} + 1) * spx_a) 8 by rewrite /cdiv; smt().                                                                (* fewer than b bits buffered: the byte to read is still part of this digit *)
    have hcn : cdiv ((out{hr} + 1) * spx_a) 8 <= md_len by rewrite hmd /cdiv; apply leq_div2r => /#.                                                         (* ... and inside the input *)
    have hi1 : W64.to_uint (in_0{hr} + W64.one) = W64.to_uint in_0{hr} + 1 by rewrite W64.to_uintD_small /=; smt().                                          (* in_0 + 1 does not wrap around *)
    have hb8 : W32.to_uint (bits{hr} + W32.of_int 8) = W32.to_uint bits{hr} + 8 by rewrite W32.to_uintD_small /=; smt().                                     (* bits + 8 does not wrap around *)
    have hget : nth W8.zero _x (W64.to_uint in_0{hr}) = input{hr}.[W64.to_uint in_0{hr}] by rewrite -hx /to_list nth_mkseq //; smt(W64.to_uint_cmp).         (* the byte read is byte in_0 of the input *)
    rewrite /= hi1 hb8 to_uint_acc8 htot -hget (be_int_take_succ _x) 1:/#.                                                                                   (* total * 256 + byte, and be_int of one more byte *)
    do! split => //; 1..3: smt().                                                                                                                            (* the bounds and bits follow; the total is left *)
    by rewrite (_ : W32.modulus = 4294967296) // -modzDml modzMml modzDml mulzC.                                                                             (* reducing mod 2^32 before or after appending the byte is the same *)
  + skip.                                                                                                                                                    (* between the loops: no code left *)
    move=> &hr [[#] ho0 hoN0 hx hin hbits htot hk] hoN.                                                                                                      (* the outer invariant, and out < N *)
    have hmono : cdiv (out{hr} * spx_a) 8 <= cdiv ((out{hr} + 1) * spx_a) 8 by rewrite /cdiv; apply leq_div2r => /#.                                         (* the bytes needed grow with the digits *)
    split.                                                                                                                                                   (* entering the inner loop, and leaving it *)
    * rewrite hin.                                                                                                                                           (* entering: in_0 is cdiv(out b, 8) ... *)
      by do! split => //.                                                                                                                                    (* ... so the inner invariant holds *)
    * move=> b1 i1 t1 hb [#] _ _ _ hi0 hi1 hb1 ht1 _ /=.                                                                                                     (* leaving: bits, in_0, total when the inner loop stops *)
      rewrite W32.ultE W32.of_uintK (modz_small spx_a) 1:/# /= in hb.                                                                                        (* hb: bits < a, as integers *)
      have hi : W64.to_uint i1 = cdiv ((out{hr} + 1) * spx_a) 8 by move: hi1 hb; rewrite hb1 /cdiv; smt().                                                   (* so exactly cdiv((out + 1) b, 8) bytes are read *)
      have hbs : W32.to_uint (b1 - W32.of_int spx_a) = W32.to_uint b1 - spx_a by rewrite W32.to_uintB ?W32.uleE ?W32.of_uintK ?(modz_small spx_a) /=; smt(). (* bits - b does not wrap around *)
      have hsb : 0 <= W32.to_uint (b1 - W32.of_int spx_a) < 8 by rewrite hbs hb1 hi /cdiv; smt().                                                            (* the bits left over: fewer than 8 *)
      have hdig := digit_word t1 (b1 - W32.of_int spx_a) spx_a _ _; 1,2: smt().                                                                              (* the word written is total / 2^(bits - b) mod 2^b *)
      rewrite /= in hdig.                                                                                                                                    (* with the mask 2^b - 1 computed *)
      split; 1: smt().                                                                                                                                       (* out + 1 <= N *)
      split; 1: done.                                                                                                                                        (* the input is unchanged *)
      split; 1: done.                                                                                                                                        (* in_0 is cdiv((out + 1) b, 8) *)
      split; 1: by rewrite hbs hb1 hi; ring.                                                                                                                 (* bits is 8 in_0 - (out + 1) b *)
      split; 1: by rewrite ht1 -hi.                                                                                                                          (* total is unchanged *)
      move=> k hk1.                                                                                                                                          (* digit k of the output *)
      rewrite get_setE 1:/#.                                                                                                                                 (* the one just written, or an earlier one *)
      case: (k = out{hr}) => hko; last by apply hk => /#.                                                                                                    (* an earlier one: the invariant *)
      rewrite /spx_t pow2E 1:/# hdig ht1 hbs hb1 hi hko /FIPS205_Encoding_Props.digit /=.                                                                    (* the new one: the mask is 2^a - 1; both sides as integers *)
      have -> : 8 * cdiv ((out{hr} + 1) * spx_a) 8 - out{hr} * spx_a - spx_a = 8 * cdiv ((out{hr} + 1) * spx_a) 8 - (out{hr} + 1) * spx_a by ring.           (* the same shift on both sides *)
      rewrite (_ : 4294967296 = 2 ^ 32) // mod32_window //; smt().                                                                                           (* the window lies below bit 32, so cutting total to 32 bits changes nothing *)
- auto.                                                                                                                                                      (* the code before the outer loop *)
  move=> &hr hx.                                                                                                                                             (* the start memory, and the input is _x *)
  split; 1: by rewrite /cdiv /= /be_int take0 /=; smt().                                                                                                     (* no digits yet: nothing read, total 0 *)
  move=> bb b0 i0 o0 t0 hstop [#] ho0 hoN _ _ _ _ hdk.                                                                                                       (* after the outer loop: out = N *)
  have hsx : size _x = md_len by rewrite -hx size_to_list; smt().                                                                                            (* the input has md_len bytes *)
  rewrite hlgw hlen1 (base_2bE _x spx_a spx_k) //.                                                                                                           (* the spec's base_2b as its N closed-form digits *)
  + smt().                                                                                                                                                   (* 0 < a *)
  + by rewrite hsx hmd.                                                                                                                                      (* the input holds the bytes base_2b reads *)
  apply (eq_from_nth 0); 1: by rewrite size_map size_to_list size_mkseq; smt().                                                                              (* equal lists: same size ... *)
  move=> j; rewrite size_map size_to_list => hj.                                                                                                             (* ... and the same digit j *)
  rewrite (nth_map W32.zero) 1:size_to_list 1:/# nth_mkseq 1:/#.                                                                                             (* digit j of the output array *)
  rewrite nth_mkseq 1:/# /=.                                                                                                                                 (* digit j of the spec *)
  by apply hdk => /#.                                                                                                                                        (* the invariant at out = N *)
qed.

(* Completeness: baseb_fors____base_b always terminates, with the result of the
   specification (total correctness: base_2b_fors_terminates and
   base_2b_fors_correct together). *)
lemma base_2b_fors_complete (_x : bytes) :
  phoare [ M.baseb_fors____base_b :
       to_list input = _x
    ==>
       map W32.to_uint (to_list res) = base_2b _x R.p.`a R.p.`k ] = 1%r.
proof. by conseq base_2b_fors_terminates (base_2b_fors_correct _x). qed.

(* ------------------------------------------------------------------ *)
(* Algorithms 7 and 8, lines 1 to 7: the len base-w digits that Algorithms 7
   and 8 sign: those of the message, then those of the shifted checksum
   (lines 1 to 7). The implementation computes them in __chain_lengths, from
   base_2b and __csum.

   formosa-xmss: Correctness_WOTS.wots_checksum_results (__csum ~
   WOTS.checksum) and the two base_w lemmas; XMSS composes them inside
   pk_from_sig_correct. *)

(* Termination: __chain_lengths always terminates. *)
lemma wots_digits_terminates : islossless M.__chain_lengths.
proof.
proc.                                 (* replace the procedure by its body *)
wp.                                   (* consume the copy of the checksum digits into lengths *)
call base_2b_wots_csum_terminates.    (* base_2b of the checksum bytes terminates *)
while (true) (inc - k).               (* loop over the inc = 2 checksum bytes, variant inc - k *)
- move=> z.                           (* goal 1, the loop body: z is the value of inc - k before it *)
  auto.                               (* one byte of the checksum: straight-line code *)
  smt().                              (* k grows by 1, so inc - k ends below z *)
- wp.                                 (* goal 2: consume inc <- 2 and k <- 0 *)
  inline M.__csum.                    (* __csum has no lemma of its own: replace the call by its body *)
  wp.                                 (* consume the shift after the checksum loop *)
  while (true) (spx_len1 - i).        (* the checksum loop over the len_1 digits, variant len_1 - i *)
  + move=> z.                         (* its body: z is the value of len_1 - i before it *)
    auto.                             (* one subtraction: straight-line code *)
    smt().                            (* i grows by 1, so len_1 - i ends below z *)
  + wp.                               (* the code before the checksum loop *)
    call base_2b_wots_msg_terminates. (* base_2b of the message terminates *)
    auto.                             (* the remaining assignments *)
    smt().                            (* both loops stop once their variants run out *)
qed.

(* Correctness: if __chain_lengths terminates, its result is the one of the
   specification (partial correctness). *)
lemma wots_digits_correct (_msg : bytes) :
  hoare [ M.__chain_lengths :
       to_list msg = _msg
    ==>
       map W32.to_uint (to_list res) = wots_digits R.p _msg ].
proof.
have hlgw : R.p.`lgw = 4 by smt(p_family).                                                                                                                                                                                                                                                    (* lg_w = 4 in every parameter set *)
have hlen1 : len1 R.p = spx_len1 by rewrite /len1 /spx_len1 /spx_n /cdiv hlgw; smt(p_family).                                                                                                                                                                                                 (* len_1 is the model's spx_len1 *)
have hlen2 : len2 R.p = 3 by rewrite /len2; smt(p_family gen_len2_16 gen_len2_24 gen_len2_32).                                                                                                                                                                                                (* len_2 = 3 (Validate_Params) *)
have hn : 0 < spx_n <= 32 by rewrite /spx_n; smt(p_family).                                                                                                                                                                                                                                   (* n is at most 32 *)
have hl1 : spx_len1 = 2 * spx_n by rewrite /spx_len1; smt().                                                                                                                                                                                                                                  (* len_1 = 2n *)
have hw : w R.p = 16 by rewrite /w hlgw.                                                                                                                                                                                                                                                      (* w = 16 *)
proc.                                                                                                                                                                                                                                                                                         (* replace the procedure by its body *)
seq 3 : (to_list msg = _msg
    /\ map W32.to_uint (to_list aux) = base_2b _msg 4 spx_len1
    /\ (forall i, 0 <= i < spx_len1 => lengths.[i] = aux.[i])).                                                                                                                                                                                                                               (* 1. the message digits: aux is base_2b(M, 4, len_1), copied into lengths[0 .. len_1) *)
+ wp.                                                                                                                                                                                                                                                                                         (* consume the copy into lengths *)
  call (base_2b_wots_msg_correct _msg).                                                                                                                                                                                                                                                       (* the lemma of base_2b on the message *)
  auto => &hr hx.                                                                                                                                                                                                                                                                             (* the arguments: msg is the message *)
  split; 1: done.                                                                                                                                                                                                                                                                             (* its precondition holds *)
  move=> hx' r hr.                                                                                                                                                                                                                                                                            (* r: the digits it returns *)
  rewrite -hlgw -hlen1 hr /=.                                                                                                                                                                                                                                                                 (* they are base_2b(M, lg_w, len_1) *)
  split; 1: done.                                                                                                                                                                                                                                                                             (* the message is unchanged *)
  move=> i hi.                                                                                                                                                                                                                                                                                (* position i of lengths ... *)
  by rewrite initiE 1:/# /= hi.                                                                                                                                                                                                                                                               (* ... is digit i *)
seq 1 : (#pre /\ W32.to_uint csum = 16 * foldl (fun (c i : int) => c + 16 - 1 - nth 0 (base_2b _msg 4 spx_len1) i) 0 (range 0 spx_len1)).                                                                                                                                                     (* 2. the checksum: 16 times the sum of w - 1 - digit (Algorithm 7, lines 1 to 6) *)
+ inline M.__csum.                                                                                                                                                                                                                                                                            (* __csum has no lemma of its own: its body *)
  wp.                                                                                                                                                                                                                                                                                         (* consume the shift after its loop *)
  while (0 <= i <= spx_len1
      /\ to_list msg = _msg
      /\ map W32.to_uint (to_list aux) = base_2b _msg 4 spx_len1
      /\ (forall j, 0 <= j < spx_len1 => lengths.[j] = aux.[j])
      /\ msg0 = Array_spx_len1.init (fun j => lengths.[0 + j])
      /\ 0 <= foldl (fun (c j : int) => c + 16 - 1 - nth 0 (base_2b _msg 4 spx_len1) j) 0 (range 0 i) <= 15 * i
      /\ W32.to_uint csum0 = 15 * (spx_len1 - i) + foldl (fun (c j : int) => c + 16 - 1 - nth 0 (base_2b _msg 4 spx_len1) j) 0 (range 0 i)).                                                                                                                                                  (* invariant: csum0 = 15 (len_1 - i) + the spec's partial sum, which lies in [0, 15 i] *)
  - auto.                                                                                                                                                                                                                                                                                     (* the loop body: one subtraction *)
    move=> &hr [[#] hi0 hiN hx hD hl hm0 hS0 hS1 hc] hiN'.                                                                                                                                                                                                                                    (* the invariant, and i < len_1 *)
    have hsx : size _msg = spx_n by rewrite -hx size_to_list; smt().                                                                                                                                                                                                                          (* the message has n bytes *)
    have hdr := base_2b_range _msg 4 spx_len1 i{hr} _ _ _; 1,2: smt().                                                                                                                                                                                                                        (* digit i lies in [0, 16) ... *)
    + by rewrite hsx hl1 /cdiv; smt().                                                                                                                                                                                                                                                        (* ... as the message holds the bytes base_2b reads *)
    have hstep : foldl (fun (c j : int) => c + 15 - nth 0 (base_2b _msg 4 spx_len1) j) 0 (range 0 (i{hr} + 1)) = foldl (fun (c j : int) => c + 15 - nth 0 (base_2b _msg 4 spx_len1) j) 0 (range 0 i{hr}) + 15 - nth 0 (base_2b _msg 4 spx_len1) i{hr} by rewrite rangeSr // -cats1 foldl_cat. (* the spec's sum gains 15 - digit i *)
    have hai : W32.to_uint aux{hr}.[i{hr}] = nth 0 (base_2b _msg 4 spx_len1) i{hr} by rewrite -hD (nth_map W32.zero) 1:size_to_list 1:/# /to_list nth_mkseq 1:/#.                                                                                                                             (* aux[i] is digit i *)
    have hd : W32.to_uint msg0{hr}.[i{hr}] = nth 0 (base_2b _msg 4 spx_len1) i{hr} by rewrite hm0 initiE 1:/# /= hl 1:/# hai.                                                                                                                                                                 (* so is the word subtracted *)
    rewrite /= hstep W32.to_uintB ?W32.uleE hd hc; 1: smt().                                                                                                                                                                                                                                  (* csum0 - digit does not wrap around *)
    smt().                                                                                                                                                                                                                                                                                    (* the invariant for i + 1 *)
  - auto.                                                                                                                                                                                                                                                                                     (* before and after the loop *)
    move=> &hr [hx [hD hl]] /=.                                                                                                                                                                                                                                                               (* the state after step 1 *)
    split.                                                                                                                                                                                                                                                                                    (* entering, and leaving *)
    + rewrite range_geq //= W32.of_uintK modz_small; smt().                                                                                                                                                                                                                                   (* entering: csum0 = 15 len_1, the sum is empty *)
    + move=> c0 i0 hstop [#] hi0 hiN _ _ _ _ hS0 hS1 hc.                                                                                                                                                                                                                                      (* leaving: i = len_1 *)
      have hi : i0 = spx_len1 by smt().                                                                                                                                                                                                                                                       (* the loop ran len_1 times *)
      split; 1: done.                                                                                                                                                                                                                                                                         (* step 1's facts still hold *)
      rewrite W32.shl_shlw // W32.to_uint_shl // hc hi /=.                                                                                                                                                                                                                                    (* the shift by 4 multiplies by 16 ... *)
      rewrite modz_small; smt().                                                                                                                                                                                                                                                              (* ... below 2^32, as the sum is at most 15 len_1 *)
seq 3 : (#pre /\ to_list csum_basew = toByte (W32.to_uint csum) 2).                                                                                                                                                                                                                           (* 3. the checksum as two big-endian bytes *)
+ while (#pre
      /\ inc = 2
      /\ 0 <= k <= 2
      /\ (forall j, 0 <= j < k => csum_basew.[1 - j] = W8.of_int (W32.to_uint csum %/ 256 ^ j))).                                                                                                                                                                                             (* invariant: byte 1 - j is csum / 256^j for the k bytes written *)
  - auto.                                                                                                                                                                                                                                                                                     (* the loop body: one byte *)
    move=> &hr [#] hx hD hl hc hinc hk0 hk2 hj hk /=.                                                                                                                                                                                                                                         (* the invariant, and k < 2 *)
    have hbyte : truncateu8 ((csum{hr} `>>` W8.of_int (k{hr} * 8)) `&` W32.of_int 255) = W8.of_int (W32.to_uint csum{hr} %/ 256 ^ k{hr}).                                                                                                                                                     (* the byte stored is csum / 256^k *)
    + rewrite W32.shr_shrw 1:/# (_ : 255 = 2 ^ 8 - 1) // W32.and_mod // /W4u8.truncateu8 W32.of_uintK W32.to_uint_shr 1:/#.                                                                                                                                                                   (* shift and mask as integers *)
      rewrite (modz_small (W32.to_uint csum{hr} %/ 2 ^ (k{hr} * 8) %% W8.modulus) W32.modulus); 1: smt(modz_ge0 ltz_pmod).                                                                                                                                                                    (* the byte is below 2^32 *)
      by rewrite W8.of_int_mod mulzC exprM.                                                                                                                                                                                                                                                   (* and of_int takes it mod 256; 2^(8k) = 256^k *)
    do! split => //; 1,2: smt().                                                                                                                                                                                                                                                              (* the bounds; the bytes are left *)
    move=> j hj1.                                                                                                                                                                                                                                                                             (* byte 1 - j *)
    rewrite get_setE 1:/#.                                                                                                                                                                                                                                                                    (* the one just stored, or an earlier one *)
    case: (1 - j = 1 - k{hr}) => hjk; first by rewrite hbyte; congr; smt().                                                                                                                                                                                                                   (* the one just stored: hbyte *)
    by apply hj => /#.                                                                                                                                                                                                                                                                        (* an earlier one: the invariant *)
  - auto.                                                                                                                                                                                                                                                                                     (* before and after the loop *)
    move=> &hr [#] hx hD hl hc /=.                                                                                                                                                                                                                                                            (* the state after step 2 *)
    split; 1: smt().                                                                                                                                                                                                                                                                          (* entering: inc = 2, no byte yet *)
    move=> bw k0 hstop [#] _ _ _ _ hk0 hk2 hj.                                                                                                                                                                                                                                                (* leaving: k = 2 *)
    split; 1: done.                                                                                                                                                                                                                                                                           (* the earlier facts still hold *)
    rewrite toByteE // /be_bytes /mkseq -iotaredE /= /to_list /mkseq -iotaredE /=.                                                                                                                                                                                                            (* toByte(csum, 2) as its two bytes *)
    split.                                                                                                                                                                                                                                                                                    (* byte 0 and byte 1 *)
    + by rewrite (hj 1) 1:/# expr1.                                                                                                                                                                                                                                                           (* byte 0: csum / 256 *)
    + by rewrite (hj 0) 1:/# expr0.                                                                                                                                                                                                                                                           (* byte 1: csum *)
wp.                                                                                                                                                                                                                                                                                           (* 4. consume the copy of the checksum digits into lengths *)
call (base_2b_wots_csum_correct (toByte (16 * foldl (fun (c i : int) => c + 16 - 1 - nth 0 (base_2b _msg 4 spx_len1) i) 0 (range 0 spx_len1)) 2)).                                                                                                                                            (* the lemma of base_2b on the checksum bytes *)
auto => &hr [#] hx hD hl hc hb /=.                                                                                                                                                                                                                                                            (* the state after step 3 *)
split; 1: by rewrite hb hc.                                                                                                                                                                                                                                                                   (* its precondition: the bytes are toByte(csum, 2) *)
move=> _ r hr.                                                                                                                                                                                                                                                                                (* r: the three checksum digits *)
rewrite hlgw hlen2 in hr.                                                                                                                                                                                                                                                                     (* they are base_2b(toByte(csum, 2), 4, 3) *)
rewrite /wots_digits hlgw hlen1 hlen2 hw /cdiv /=.                                                                                                                                                                                                                                            (* the spec: the message digits, then the checksum digits *)
rewrite mulzC -hr -hD -map_cat.                                                                                                                                                                                                                                                               (* both digit lists as the words of aux ++ r *)
congr.                                                                                                                                                                                                                                                                                        (* compare the word lists *)
apply (eq_from_nth W32.zero); 1: by rewrite size_cat !size_to_list; smt().                                                                                                                                                                                                                    (* same size, len_1 + 3 ... *)
move=> j; rewrite size_to_list => hj.                                                                                                                                                                                                                                                         (* ... and the same word j *)
have hsl : spx_len = spx_len1 + 3 by rewrite /spx_len.                                                                                                                                                                                                                                        (* len = len_1 + 3 *)
rewrite /to_list nth_mkseq 1:/# /= initiE 1:/# /= nth_cat size_mkseq.                                                                                                                                                                                                                         (* word j of lengths, and of aux ++ r *)
case: (j < spx_len1) => hjl.                                                                                                                                                                                                                                                                  (* a message digit, or a checksum digit *)
+ rewrite ifF 1:/# ifT 1:/# nth_mkseq 1:/# /= hl /#.                                                                                                                                                                                                                                          (* a message digit: aux[j] *)
+ rewrite ifT 1:/# ifF 1:/# nth_mkseq 1:/# /#.                                                                                                                                                                                                                                                (* a checksum digit: r[j - len_1] *)
qed.

(* Completeness: __chain_lengths always terminates, with the result of the
   specification (total correctness: wots_digits_terminates and
   wots_digits_correct together). *)
lemma wots_digits_complete (_msg : bytes) :
  phoare [ M.__chain_lengths :
       to_list msg = _msg
    ==>
       map W32.to_uint (to_list res) = wots_digits R.p _msg ] = 1%r.
proof. by conseq wots_digits_terminates (wots_digits_correct _msg). qed.

end EncodingSha2lT.
