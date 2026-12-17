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
require import FIPS205_Encoding_Props FIPS205_Address_Props Validate_Params
 SlhdsaRepr SlhdsaSupport EncodingProps.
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

(* The parameters the encoding proofs need: lg_w = 4 ... *)
lemma p_lgw : R.p.`lgw = 4.
proof.
  case: p_family => [|[|[|[|[|]]]]] ->. (* one goal per parameter set *)
  - by rewrite /slh_dsa_shake_128s.     (* shake128s: its field *)
  - by rewrite /slh_dsa_shake_128f.     (* shake128f: its field *)
  - by rewrite /slh_dsa_shake_192s.     (* shake192s: its field *)
  - by rewrite /slh_dsa_shake_192f.     (* shake192f: its field *)
  - by rewrite /slh_dsa_shake_256s.     (* shake256s: its field *)
  - by rewrite /slh_dsa_shake_256f.     (* shake256f: its field *)
qed.

(* len_1 is the model's spx_len1 ... *)
lemma len1E : len1 R.p = spx_len1.
proof.
  by rewrite /len1 /spx_len1 /spx_n /cdiv p_lgw. (* (8 n + 3) %/ 4 = 2 n *)
qed.

(* ... len_2 = 3 (Validate_Params) ... *)
lemma len2E : len2 R.p = 3.
proof.
  rewrite /len2.                        (* len_2 of the n of p *)
  case: p_family => [|[|[|[|[|]]]]] ->. (* one goal per parameter set *)
  - by rewrite gen_len2_16.             (* shake128s: n = 16 *)
  - by rewrite gen_len2_16.             (* shake128f: n = 16 *)
  - by rewrite gen_len2_24.             (* shake192s: n = 24 *)
  - by rewrite gen_len2_24.             (* shake192f: n = 24 *)
  - by rewrite gen_len2_32.             (* shake256s: n = 32 *)
  - by rewrite gen_len2_32.             (* shake256f: n = 32 *)
qed.

(* ... the inputs of the base_b loops are short (so their byte offsets do
   not wrap around) ... *)
lemma small_inputs : spx_n <= 32 /\ md_len <= 64.
proof.
  rewrite /md_len /spx_k /spx_a /spx_n. (* unfold to fields of p *)
  case: p_family => [|[|[|[|[|]]]]] ->. (* one goal per parameter set *)
  - by rewrite /slh_dsa_shake_128s.     (* shake128s: compute *)
  - by rewrite /slh_dsa_shake_128f.     (* shake128f: compute *)
  - by rewrite /slh_dsa_shake_192s.     (* shake192s: compute *)
  - by rewrite /slh_dsa_shake_192f.     (* shake192f: compute *)
  - by rewrite /slh_dsa_shake_256s.     (* shake256s: compute *)
  - by rewrite /slh_dsa_shake_256f.     (* shake256f: compute *)
qed.

(* ... and the FORS tree height a is positive. *)
lemma gt0_spx_a : 0 < spx_a.
proof.
  rewrite /spx_a.                       (* unfold spx_a to a field of p *)
  case: p_family => [|[|[|[|[|]]]]] ->. (* one goal per parameter set *)
  - by rewrite /slh_dsa_shake_128s.     (* shake128s: compute *)
  - by rewrite /slh_dsa_shake_128f.     (* shake128f: compute *)
  - by rewrite /slh_dsa_shake_192s.     (* shake192s: compute *)
  - by rewrite /slh_dsa_shake_192f.     (* shake192f: compute *)
  - by rewrite /slh_dsa_shake_256s.     (* shake256s: compute *)
  - by rewrite /slh_dsa_shake_256f.     (* shake256f: compute *)
qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 4: base_2b(M, lg_w, len_1): the len_1 base-w digits of the
   n-byte message a WOTS+ key signs (Algorithms 7 and 8, line 2). *)

(* (SHAKE) Termination: baseb_wots_m____base_b always terminates. *)
lemma base_2b_wots_msg_terminates : islossless M.baseb_wots_m____base_b.
proof.
  proc. (* replace M.baseb_wots_m____base_b by its body *)

  while (true) (spx_len1 - out). (* the digit loop: one message digit per round *)

  (* while: code in the digit loop *)
  - move=> z. wp.

    while (true) (4 - to_uint bits). (* the byte loop: read bytes until 4 bits are buffered *)

    (* while: code in the byte loop *)
    - move=> z0. auto.
      move=> &hr [h <-]. exact (ult_incrc32n _ 4 8 _ _ _ h). (* bits grows by 8 and stays below 2^32, so the variant shrinks *)

    (* while: code before the byte loop *)
    - auto. move=> &hr [_ <-] b0. split.
      - by apply ult_stopc32.    (* the byte loop stops once its variant is <= 0 *)
      - move=> _. exact lt_incr. (* out grows by one, so the variant shrinks *)

  (* while: code before the digit loop *)
  - auto. move=> _ _ o0.
    exact lt_stop. (* the digit loop stops once its variant is <= 0 *)
qed.

(* (SHAKE) Correctness: if baseb_wots_m____base_b terminates, its result is
   the one of the specification (partial correctness).

   Implementation: M.baseb_wots_m____base_b (Jasmin).
   Specification:  base_2b (FIPS205_Encoding). *)
lemma base_2b_wots_msg_correct (_x : bytes) :
  hoare [ M.baseb_wots_m____base_b :
       to_list input = _x
    ==>
       map W32.to_uint (to_list res) = base_2b _x R.p.`lgw (len1 R.p) ].
proof.
  have hn := ge0_spx_n.                     (* n is nonnegative *)
  have hs := small_inputs.                  (* the input is short *)
  have hsz : cdiv (spx_len1 * 4) 8 = spx_n. (* the input holds the 2 n digits *)
  - by rewrite /spx_len1 /cdiv /#.
  proc.                                     (* replace the procedure by its body *)

  (* the digit loop: after out digits, in_0 bytes are read, bits of them
     are not yet used, total holds the bytes read (mod 2^32), and the out
     digits written are the closed-form digits of the specification *)
  while (0 <= out <= spx_len1 /\ to_list input = _x
      /\ W64.to_uint in_0 = cdiv (out * 4) 8
      /\ W32.to_uint bits = 8 * cdiv (out * 4) 8 - out * 4
      /\ W32.to_uint total = be_int (take (cdiv (out * 4) 8) _x) %% 2 ^ 32
      /\ (forall k, 0 <= k < out => W32.to_uint baseb.[k] = digit _x 4 k)).

  (* while: code in the digit loop *)
  - wp.

    (* the byte loop: read bytes until b bits are buffered *)
    while (0 <= out < spx_len1 /\ to_list input = _x
        /\ cdiv (out * 4) 8 <= W64.to_uint in_0 <= cdiv ((out + 1) * 4) 8
        /\ W32.to_uint bits = 8 * W64.to_uint in_0 - out * 4
        /\ W32.to_uint total = be_int (take (W64.to_uint in_0) _x) %% 2 ^ 32
        /\ (forall k, 0 <= k < out => W32.to_uint baseb.[k] = digit _x 4 k)).

    (* while: code in the byte loop *)
    - auto.                                                   (* one more byte *)
      move=> &hr [[#] ho0 hoN hx hin0 hin1 hbits htot hk hb]. (* the invariant, and bits < b *)
      have hsx : size _x = spx_n.                             (* the input has n bytes *)
      - by rewrite -hx Array_spx_n.size_to_list.
      move: hb.
      rewrite W32.ultE /= => hb.                              (* bits < b, as integers *)
      have hlt : W64.to_uint in_0{hr} < cdiv ((out{hr} + 1) * 4) 8.
      - by rewrite /cdiv /#.                                  (* the byte still belongs to this digit ... *)
      have hcn : cdiv ((out{hr} + 1) * 4) 8 <= spx_n.
      - rewrite -hsz /cdiv.                                   (* ... and is inside the input *)
        by apply leq_div2r => /#.
      have hi1 : W64.to_uint (in_0{hr} + W64.one) = W64.to_uint in_0{hr} + 1.
      - by rewrite W64.to_uintD_small /= /#.                  (* in_0 + 1 does not wrap around *)
      have hb8 : W32.to_uint (bits{hr} + W32.of_int 8) = W32.to_uint bits{hr} + 8.
      - by rewrite W32.to_uintD_small /= /#.                  (* bits + 8 does not wrap around *)
      have hget : nth W8.zero _x (W64.to_uint in_0{hr}) = input{hr}.[W64.to_uint in_0{hr}].
      - have := W64.to_uint_cmp in_0{hr}.                     (* the byte read is byte in_0 of _x *)
        move=> hc.
        rewrite -hx (nth_change_dfl witness) 1:Array_spx_n.size_to_list 1:/#.
        by rewrite Array_spx_n.get_to_list.
      rewrite ho0 hoN hx hi1 hb8 to_uint_acc8 htot -hget (be_int_take_succ _x) 1:/# /=. (* total * 256 + byte *)
      split.
      - by smt().                                             (* the bytes read stay in range *)
      - split.
        - by smt().                                           (* bits grows by 8 *)
        - split.
          - by rewrite -modzDml modzMml modzDml mulzC.        (* mod 2^32 before or after the byte *)
          - exact hk.                                         (* the digits are unchanged *)

    (* while: code before the byte loop, and the digit after it *)
    - skip.
      move=> &hr [[#] ho0 hoN0 hx hin hbits htot hk] hoN.      (* the digit invariant, out < N *)
      have hmono : cdiv (out{hr} * 4) 8 <= cdiv ((out{hr} + 1) * 4) 8.
      - rewrite /cdiv.                                         (* the bytes needed grow with the digits *)
        by apply leq_div2r => /#.
      split.
      - rewrite ho0 hoN hx hin hbits htot hmono /=.            (* entering the byte loop *)
        exact hk.
      - move=> b1 i1 t1 hb [#] _ _ hx' hi0 hi1 hb1 ht1 _ /=.   (* leaving it: bits >= b *)
        move: hb.
        rewrite W32.ultE /= => hb.
        have hi : W64.to_uint i1 = cdiv ((out{hr} + 1) * 4) 8. (* exactly the bytes of the digit are read *)
        - move: hi1 hb.
          by rewrite hb1 /cdiv /#.
        have hbs : W32.to_uint (b1 - W32.of_int 4) = W32.to_uint b1 - 4.
        - by rewrite W32.to_uintB 1:W32.uleE /= /#.            (* bits - b does not wrap around *)
        have hsb : 0 <= W32.to_uint (b1 - W32.of_int 4) < 8.
        - by rewrite hbs hb1 hi /cdiv /#.                      (* fewer than 8 bits are left over *)
        have hdig := digit_word t1 (b1 - W32.of_int 4) 4 _ _.  (* the digit written: total / 2^(bits - b) mod 2^b *)
        - by smt().
        - by done.
        move: hdig => /= hdig.                                 (* simplify the digit fact *)
        rewrite hx ht1 hbs hb1 /=.                             (* the state after the round *)
        split.                                                 (* the counter bound, then the digits *)
        - by smt().                                            (* out + 1 <= N *)
        - rewrite hi /=.
          split.
          - by ring.                                           (* bits for out + 1 digits *)
          - move=> k hk1.                                      (* digit k ... *)
            rewrite Array_spx_len1.get_setE 1:/#.
            case: (k = out{hr}) => hko.

            (* ... the one just written *)
            - rewrite hdig ht1 hbs hb1 hi hko /FIPS205_Encoding_Props.digit /=.
              rewrite (_ : 8 * cdiv ((out{hr} + 1) * 4) 8 - out{hr} * 4 - 4 = 8 * cdiv ((out{hr} + 1) * 4) 8 - (out{hr} + 1) * 4).
              - by ring. (* the same shift on both sides *)
              - rewrite (_ : 16 = 2 ^ 4) // (_ : 4294967296 = 2 ^ 32) // mod32_window //. (* the 32-bit cut keeps the window *)
                - by smt().
                - by smt().

            (* ... an earlier one *)
            - by rewrite hk 1:/#.

  (* while: code before the digit loop, and the specification *)
  - auto.
    move=> &hr hx /=.
    split.
    - rewrite hx /cdiv /= /be_int take0 /=.                   (* no digit yet: nothing read *)
      by smt().
    - move=> bb b0 i0 o0 t0 hstop [#] ho0 hoN _ _ _ _ hdk.    (* at the exit, out = N *)
      have hsx : size _x = spx_n.
      - by rewrite -hx Array_spx_n.size_to_list.
      rewrite p_lgw len1E (base_2bE _x 4 spx_len1) //.        (* base_2b as its N closed-form digits ... *)
      - by rewrite hsx hsz.                                   (* ... as the input holds them *)
      - apply (eq_from_nth 0).                                (* compare digit by digit *)
        - by rewrite size_map Array_spx_len1.size_to_list size_mkseq.
        - move=> j.
          rewrite size_map Array_spx_len1.size_to_list => hj. (* digit j *)
          rewrite (nth_map W32.zero) 1:Array_spx_len1.size_to_list 1:/#.
          rewrite nth_mkseq 1:/# /= nth_mkseq 1:/# /=.
          by rewrite hdk /#.                                  (* the invariant at out = N *)
qed.

(* (SHAKE) Completeness: baseb_wots_m____base_b always terminates, with the
   result of the specification (total correctness:
   base_2b_wots_msg_terminates and base_2b_wots_msg_correct together). *)
lemma base_2b_wots_msg_complete (_x : bytes) :
  phoare [ M.baseb_wots_m____base_b :
       to_list input = _x
    ==>
       map W32.to_uint (to_list res) = base_2b _x R.p.`lgw (len1 R.p) ] = 1%r.
proof.
  by conseq base_2b_wots_msg_terminates (base_2b_wots_msg_correct _x).
qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 4: base_2b(toByte(csum, 2), lg_w, len_2): the len_2 = 3 base-w
   digits of the checksum (Algorithms 7 and 8, line 7). *)

(* (SHAKE) Termination: baseb_wots_c____base_b always terminates. *)
lemma base_2b_wots_csum_terminates : islossless M.baseb_wots_c____base_b.
proof.
  proc. (* replace M.baseb_wots_c____base_b by its body *)

  while (true) (3 - out). (* the digit loop: one checksum digit per round *)

  (* while: code in the digit loop *)
  - move=> z. wp.

    while (true) (4 - to_uint bits). (* the byte loop: read bytes until 4 bits are buffered *)

    (* while: code in the byte loop *)
    - move=> z0. auto.
      move=> &hr [h <-]. exact (ult_incrc32n _ 4 8 _ _ _ h). (* bits grows by 8 and stays below 2^32, so the variant shrinks *)

    (* while: code before the byte loop *)
    - auto. move=> &hr [_ <-] b0. split.
      - by apply ult_stopc32.    (* the byte loop stops once its variant is <= 0 *)
      - move=> _. exact lt_incr. (* out grows by one, so the variant shrinks *)

  (* while: code before the digit loop *)
  - auto. move=> _ _ o0.
    exact lt_stop. (* the digit loop stops once its variant is <= 0 *)
qed.

(* (SHAKE) Correctness: if baseb_wots_c____base_b terminates, its result is
   the one of the specification (partial correctness).

   Implementation: M.baseb_wots_c____base_b (Jasmin).
   Specification:  base_2b (FIPS205_Encoding). *)
lemma base_2b_wots_csum_correct (_x : bytes) :
  hoare [ M.baseb_wots_c____base_b :
       to_list input = _x
    ==>
       map W32.to_uint (to_list res) = base_2b _x R.p.`lgw (len2 R.p) ].
proof.
  have hsz : cdiv (3 * 4) 8 = 2. (* the input holds the 3 digits *)
  - by rewrite /cdiv.
  proc.                          (* replace the procedure by its body *)

  (* the digit loop: after out digits, in_0 bytes are read, bits of them
     are not yet used, total holds the bytes read (mod 2^32), and the out
     digits written are the closed-form digits of the specification *)
  while (0 <= out <= 3 /\ to_list input = _x
      /\ W64.to_uint in_0 = cdiv (out * 4) 8
      /\ W32.to_uint bits = 8 * cdiv (out * 4) 8 - out * 4
      /\ W32.to_uint total = be_int (take (cdiv (out * 4) 8) _x) %% 2 ^ 32
      /\ (forall k, 0 <= k < out => W32.to_uint baseb.[k] = digit _x 4 k)).

  (* while: code in the digit loop *)
  - wp.

    (* the byte loop: read bytes until b bits are buffered *)
    while (0 <= out < 3 /\ to_list input = _x
        /\ cdiv (out * 4) 8 <= W64.to_uint in_0 <= cdiv ((out + 1) * 4) 8
        /\ W32.to_uint bits = 8 * W64.to_uint in_0 - out * 4
        /\ W32.to_uint total = be_int (take (W64.to_uint in_0) _x) %% 2 ^ 32
        /\ (forall k, 0 <= k < out => W32.to_uint baseb.[k] = digit _x 4 k)).

    (* while: code in the byte loop *)
    - auto.                                                   (* one more byte *)
      move=> &hr [[#] ho0 hoN hx hin0 hin1 hbits htot hk hb]. (* the invariant, and bits < b *)
      have hsx : size _x = 2.                                 (* the input has 2 bytes *)
      - by rewrite -hx Array2.size_to_list.
      move: hb.
      rewrite W32.ultE /= => hb.                              (* bits < b, as integers *)
      have hlt : W64.to_uint in_0{hr} < cdiv ((out{hr} + 1) * 4) 8.
      - by rewrite /cdiv /#.                                  (* the byte still belongs to this digit ... *)
      have hcn : cdiv ((out{hr} + 1) * 4) 8 <= 2.
      - rewrite -hsz /cdiv.                                   (* ... and is inside the input *)
        by apply leq_div2r => /#.
      have hi1 : W64.to_uint (in_0{hr} + W64.one) = W64.to_uint in_0{hr} + 1.
      - by rewrite W64.to_uintD_small /= /#.                  (* in_0 + 1 does not wrap around *)
      have hb8 : W32.to_uint (bits{hr} + W32.of_int 8) = W32.to_uint bits{hr} + 8.
      - by rewrite W32.to_uintD_small /= /#.                  (* bits + 8 does not wrap around *)
      have hget : nth W8.zero _x (W64.to_uint in_0{hr}) = input{hr}.[W64.to_uint in_0{hr}].
      - have := W64.to_uint_cmp in_0{hr}.                     (* the byte read is byte in_0 of _x *)
        move=> hc.
        rewrite -hx (nth_change_dfl witness) 1:Array2.size_to_list 1:/#.
        by rewrite Array2.get_to_list.
      rewrite ho0 hoN hx hi1 hb8 to_uint_acc8 htot -hget (be_int_take_succ _x) 1:/# /=. (* total * 256 + byte *)
      split.
      - by smt().                                             (* the bytes read stay in range *)
      - split.
        - by smt().                                           (* bits grows by 8 *)
        - split.
          - by rewrite -modzDml modzMml modzDml mulzC.        (* mod 2^32 before or after the byte *)
          - exact hk.                                         (* the digits are unchanged *)

    (* while: code before the byte loop, and the digit after it *)
    - skip.
      move=> &hr [[#] ho0 hoN0 hx hin hbits htot hk] hoN.      (* the digit invariant, out < N *)
      have hmono : cdiv (out{hr} * 4) 8 <= cdiv ((out{hr} + 1) * 4) 8.
      - rewrite /cdiv.                                         (* the bytes needed grow with the digits *)
        by apply leq_div2r => /#.
      split.
      - rewrite ho0 hoN hx hin hbits htot hmono /=.            (* entering the byte loop *)
        exact hk.
      - move=> b1 i1 t1 hb [#] _ _ hx' hi0 hi1 hb1 ht1 _ /=.   (* leaving it: bits >= b *)
        move: hb.
        rewrite W32.ultE /= => hb.
        have hi : W64.to_uint i1 = cdiv ((out{hr} + 1) * 4) 8. (* exactly the bytes of the digit are read *)
        - move: hi1 hb.
          by rewrite hb1 /cdiv /#.
        have hbs : W32.to_uint (b1 - W32.of_int 4) = W32.to_uint b1 - 4.
        - by rewrite W32.to_uintB 1:W32.uleE /= /#.            (* bits - b does not wrap around *)
        have hsb : 0 <= W32.to_uint (b1 - W32.of_int 4) < 8.
        - by rewrite hbs hb1 hi /cdiv /#.                      (* fewer than 8 bits are left over *)
        have hdig := digit_word t1 (b1 - W32.of_int 4) 4 _ _.  (* the digit written: total / 2^(bits - b) mod 2^b *)
        - by smt().
        - by done.
        move: hdig => /= hdig.                                 (* simplify the digit fact *)
        rewrite hx ht1 hbs hb1 /=.                             (* the state after the round *)
        split.                                                 (* the counter bound, then the digits *)
        - by smt().                                            (* out + 1 <= N *)
        - rewrite hi /=.
          split.
          - by ring.                                           (* bits for out + 1 digits *)
          - move=> k hk1.                                      (* digit k ... *)
            rewrite Array3.get_setE 1:/#.
            case: (k = out{hr}) => hko.

            (* ... the one just written *)
            - rewrite hdig ht1 hbs hb1 hi hko /FIPS205_Encoding_Props.digit /=.
              rewrite (_ : 8 * cdiv ((out{hr} + 1) * 4) 8 - out{hr} * 4 - 4 = 8 * cdiv ((out{hr} + 1) * 4) 8 - (out{hr} + 1) * 4).
              - by ring. (* the same shift on both sides *)
              - rewrite (_ : 16 = 2 ^ 4) // (_ : 4294967296 = 2 ^ 32) // mod32_window //. (* the 32-bit cut keeps the window *)
                - by smt().
                - by smt().

            (* ... an earlier one *)
            - by rewrite hk 1:/#.

  (* while: code before the digit loop, and the specification *)
  - auto.
    move=> &hr hx /=.
    split.
    - rewrite hx /cdiv /= /be_int take0 /=.                (* no digit yet: nothing read *)
      by smt().
    - move=> bb b0 i0 o0 t0 hstop [#] ho0 hoN _ _ _ _ hdk. (* at the exit, out = N *)
      have hsx : size _x = 2.
      - by rewrite -hx Array2.size_to_list.
      rewrite p_lgw len2E (base_2bE _x 4 3) //.            (* base_2b as its N closed-form digits ... *)
      - by rewrite hsx hsz.                                (* ... as the input holds them *)
      - apply (eq_from_nth 0).                             (* compare digit by digit *)
        - by rewrite size_map Array3.size_to_list size_mkseq.
        - move=> j.
          rewrite size_map Array3.size_to_list => hj.      (* digit j *)
          rewrite (nth_map W32.zero) 1:Array3.size_to_list 1:/#.
          rewrite nth_mkseq 1:/# /= nth_mkseq 1:/# /=.
          by rewrite hdk /#.                               (* the invariant at out = N *)
qed.

(* (SHAKE) Completeness: baseb_wots_c____base_b always terminates, with the
   result of the specification (total correctness:
   base_2b_wots_csum_terminates and base_2b_wots_csum_correct together). *)
lemma base_2b_wots_csum_complete (_x : bytes) :
  phoare [ M.baseb_wots_c____base_b :
       to_list input = _x
    ==>
       map W32.to_uint (to_list res) = base_2b _x R.p.`lgw (len2 R.p) ] = 1%r.
proof.
  by conseq base_2b_wots_csum_terminates (base_2b_wots_csum_correct _x).
qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 4: base_2b(md, a, k): the k FORS indices of a bits each
   (Algorithms 16 and 17, line 2 resp. 1). *)

(* (SHAKE) Termination: baseb_fors____base_b always terminates. *)
lemma base_2b_fors_terminates : islossless M.baseb_fors____base_b.
proof.
  have ha : 0 <= spx_a < 15. (* a, the FORS tree height, is at most 14 in every parameter set *)
  - split.
    - exact ge0_spx_a.
    - move: le14_spx_a. by smt().
  proc.                      (* replace M.baseb_fors____base_b by its body *)

  while (true) (spx_k - out). (* the digit loop: one FORS index per round *)

  (* while: code in the digit loop *)
  - move=> z. wp.

    while (true) (spx_a - to_uint bits). (* the byte loop: read bytes until a bits are buffered *)

    (* while: code in the byte loop *)
    - move=> z0. auto.
      move=> &hr [h <-]. apply (ult_incrc32n _ spx_a 8 _ _ _ h). (* bits grows by 8 ... *)
      - done.                                                    (* ... a positive step ... *)
      - by case: ha.                                             (* ... below the bound 0 <= a ... *)
      - move: ha => /=. by smt().                                (* ... with a + 8 < 2^32, so the variant shrinks *)

    (* while: code before the byte loop *)
    - auto. move=> &hr [_ <-] b0. split.
      - apply ult_stopc32. move: ha => /=. by smt(). (* the byte loop stops once its variant is <= 0 *)
      - move=> _. exact lt_incr.                     (* out grows by one, so the variant shrinks *)

  (* while: code before the digit loop *)
  - auto. move=> _ _ o0.
    exact lt_stop. (* the digit loop stops once its variant is <= 0 *)
qed.

(* (SHAKE) Correctness: if baseb_fors____base_b terminates, its result is the
   one of the specification (partial correctness).

   Implementation: M.baseb_fors____base_b (Jasmin).
   Specification:  base_2b (FIPS205_Encoding). *)
lemma base_2b_fors_correct (_x : bytes) :
  hoare [ M.baseb_fors____base_b :
       to_list input = _x
    ==>
       map W32.to_uint (to_list res) = base_2b _x R.p.`a R.p.`k ].
proof.
  have hs := small_inputs.                    (* the input is short *)
  have ha := gt0_spx_a.                       (* 0 < a ... *)
  have ha14 := le14_spx_a.                    (* ... <= 14 *)
  have hk0 := ge0_spx_k.                      (* 0 <= k *)
  have hsz : cdiv (spx_k * spx_a) 8 = md_len. (* the input holds the k a bits *)
  - by rewrite /md_len /cdiv.
  proc.                                       (* replace the procedure by its body *)

  (* the digit loop: after out digits, in_0 bytes are read, bits of them
     are not yet used, total holds the bytes read (mod 2^32), and the out
     digits written are the closed-form digits of the specification *)
  while (0 <= out <= spx_k /\ to_list input = _x
      /\ W64.to_uint in_0 = cdiv (out * spx_a) 8
      /\ W32.to_uint bits = 8 * cdiv (out * spx_a) 8 - out * spx_a
      /\ W32.to_uint total = be_int (take (cdiv (out * spx_a) 8) _x) %% 2 ^ 32
      /\ (forall k, 0 <= k < out => W32.to_uint baseb.[k] = digit _x spx_a k)).

  (* while: code in the digit loop *)
  - wp.

    (* the byte loop: read bytes until b bits are buffered *)
    while (0 <= out < spx_k /\ to_list input = _x
        /\ cdiv (out * spx_a) 8 <= W64.to_uint in_0 <= cdiv ((out + 1) * spx_a) 8
        /\ W32.to_uint bits = 8 * W64.to_uint in_0 - out * spx_a
        /\ W32.to_uint total = be_int (take (W64.to_uint in_0) _x) %% 2 ^ 32
        /\ (forall k, 0 <= k < out => W32.to_uint baseb.[k] = digit _x spx_a k)).

    (* while: code in the byte loop *)
    - auto.                                                           (* one more byte *)
      move=> &hr [[#] ho0 hoN hx hin0 hin1 hbits htot hk hb].         (* the invariant, and bits < b *)
      have hsx : size _x = md_len.                                    (* the input has md_len bytes *)
      - by rewrite -hx Array_md_len.size_to_list.
      move: hb.
      rewrite W32.ultE W32.of_uintK (modz_small spx_a) 1:/# /= => hb. (* bits < b, as integers *)
      have hlt : W64.to_uint in_0{hr} < cdiv ((out{hr} + 1) * spx_a) 8.
      - by rewrite /cdiv /#.                                          (* the byte still belongs to this digit ... *)
      have hcn : cdiv ((out{hr} + 1) * spx_a) 8 <= md_len.
      - rewrite -hsz /cdiv.                                           (* ... and is inside the input *)
        by apply leq_div2r => /#.
      have hi1 : W64.to_uint (in_0{hr} + W64.one) = W64.to_uint in_0{hr} + 1.
      - by rewrite W64.to_uintD_small /= /#.                          (* in_0 + 1 does not wrap around *)
      have hb8 : W32.to_uint (bits{hr} + W32.of_int 8) = W32.to_uint bits{hr} + 8.
      - by rewrite W32.to_uintD_small /= /#.                          (* bits + 8 does not wrap around *)
      have hget : nth W8.zero _x (W64.to_uint in_0{hr}) = input{hr}.[W64.to_uint in_0{hr}].
      - have := W64.to_uint_cmp in_0{hr}.                             (* the byte read is byte in_0 of _x *)
        move=> hc.
        rewrite -hx (nth_change_dfl witness) 1:Array_md_len.size_to_list 1:/#.
        by rewrite Array_md_len.get_to_list.
      rewrite ho0 hoN hx hi1 hb8 to_uint_acc8 htot -hget (be_int_take_succ _x) 1:/# /=. (* total * 256 + byte *)
      split.
      - by smt().                                                     (* the bytes read stay in range *)
      - split.
        - by smt().                                                   (* bits grows by 8 *)
        - split.
          - by rewrite -modzDml modzMml modzDml mulzC.                (* mod 2^32 before or after the byte *)
          - exact hk.                                                 (* the digits are unchanged *)

    (* while: code before the byte loop, and the digit after it *)
    - skip.
      move=> &hr [[#] ho0 hoN0 hx hin hbits htot hk] hoN.             (* the digit invariant, out < N *)
      have hmono : cdiv (out{hr} * spx_a) 8 <= cdiv ((out{hr} + 1) * spx_a) 8.
      - rewrite /cdiv.                                                (* the bytes needed grow with the digits *)
        by apply leq_div2r => /#.
      split.
      - rewrite ho0 hoN hx hin hbits htot hmono /=.                   (* entering the byte loop *)
        exact hk.
      - move=> b1 i1 t1 hb [#] _ _ hx' hi0 hi1 hb1 ht1 _ /=.          (* leaving it: bits >= b *)
        move: hb.
        rewrite W32.ultE W32.of_uintK (modz_small spx_a) 1:/# /= => hb.
        have hi : W64.to_uint i1 = cdiv ((out{hr} + 1) * spx_a) 8.    (* exactly the bytes of the digit are read *)
        - move: hi1 hb.
          by rewrite hb1 /cdiv /#.
        have hbs : W32.to_uint (b1 - W32.of_int spx_a) = W32.to_uint b1 - spx_a.
        - by rewrite W32.to_uintB 1:W32.uleE W32.of_uintK (modz_small spx_a) 1:/# /= /#. (* bits - b does not wrap around *)
        have hsb : 0 <= W32.to_uint (b1 - W32.of_int spx_a) < 8.
        - by rewrite hbs hb1 hi /cdiv /#.                             (* fewer than 8 bits are left over *)
        have hdig := digit_word t1 (b1 - W32.of_int spx_a) spx_a _ _. (* the digit written: total / 2^(bits - b) mod 2^b *)
        - by smt().
        - by smt().
        move: hdig => /= hdig.
        rewrite /spx_t pow2E 1:/#.                                    (* the mask is 2^a - 1 *)
        rewrite hx ht1 hbs hb1 /=.
        split.
        - by smt().                                                   (* out + 1 <= N *)
        - rewrite hi /=.
          split.
          - by ring.                                                  (* bits for out + 1 digits *)
          - move=> k hk1.                                             (* digit k ... *)
            rewrite Array_spx_k.get_setE 1:/#.
            case: (k = out{hr}) => hko.

            (* ... the one just written *)
            - rewrite hdig ht1 hbs hb1 hi hko /FIPS205_Encoding_Props.digit /=.
              rewrite (_ : 8 * cdiv ((out{hr} + 1) * spx_a) 8 - out{hr} * spx_a - spx_a = 8 * cdiv ((out{hr} + 1) * spx_a) 8 - (out{hr} + 1) * spx_a).
              - by ring.                                              (* the same shift on both sides *)
              - rewrite (_ : 4294967296 = 2 ^ 32) // mod32_window //. (* the 32-bit cut keeps the window *)
                - by smt().
                - by smt().
                - rewrite /cdiv.                                      (* the window ends below bit 32 *)
                  by smt().

            (* ... an earlier one *)
            - by rewrite hk 1:/#.

  (* while: code before the digit loop, and the specification *)
  - auto.
    move=> &hr hx /=.
    split.
    - rewrite hx /cdiv /= /be_int take0 /=.                (* no digit yet: nothing read *)
      by smt().
    - move=> bb b0 i0 o0 t0 hstop [#] ho0 hoN _ _ _ _ hdk. (* at the exit, out = N *)
      have hsx : size _x = md_len.
      - by rewrite -hx Array_md_len.size_to_list.
      rewrite (_ : R.p.`a = spx_a) // (_ : R.p.`k = spx_k) // (base_2bE _x spx_a spx_k) //. (* base_2b as its N closed-form digits ... *)
      - by rewrite hsx hsz.                                (* ... as the input holds them *)
      - apply (eq_from_nth 0).                             (* compare digit by digit *)
        - by rewrite size_map Array_spx_k.size_to_list size_mkseq /#.
        - move=> j.
          rewrite size_map Array_spx_k.size_to_list => hj. (* digit j *)
          rewrite (nth_map W32.zero) 1:Array_spx_k.size_to_list 1:/#.
          rewrite nth_mkseq 1:/# /= nth_mkseq 1:/# /=.
          by rewrite hdk /#.                               (* the invariant at out = N *)
qed.

(* (SHAKE) Completeness: baseb_fors____base_b always terminates, with the
   result of the specification (total correctness: base_2b_fors_terminates
   and base_2b_fors_correct together). *)
lemma base_2b_fors_complete (_x : bytes) :
  phoare [ M.baseb_fors____base_b :
       to_list input = _x
    ==>
       map W32.to_uint (to_list res) = base_2b _x R.p.`a R.p.`k ] = 1%r.
proof.
  by conseq base_2b_fors_terminates (base_2b_fors_correct _x).
qed.

(* ------------------------------------------------------------------ *)
(* Algorithms 7 and 8, lines 1 to 7: the len base-w digits that Algorithms 7
   and 8 sign: those of the message, then those of the shifted checksum
   (lines 1 to 7). The implementation computes them in __chain_lengths, from
   base_2b and __csum. *)

(* (SHAKE) Termination: __csum always terminates. A supporting lemma
   only: no specification function. *)
lemma csum_terminates : islossless M.__csum.
proof.
  proc. (* replace M.__csum by its body *)
  wp.

  while (true) (spx_len1 - i). (* the checksum loop over the len_1 message digits *)

  (* while: code in the checksum loop *)
  - move=> z. auto.
    move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before the checksum loop *)
  - auto. move=> _ _ i0.
    exact lt_stop. (* the checksum loop stops once its variant is <= 0 *)
qed.

(* (SHAKE) Correctness: if __csum terminates, its result is the checksum of
   the len_1 digits, shifted left by 4 bits (Algorithm 7, line 6). A
   supporting lemma only: the checksum has no specification function of
   its own.

   Implementation: M.__csum (Jasmin).
   Specification:  none: csum_spec (EncodingProps) is the checksum of Algorithm 7, line 6. *)
lemma csum_correct (_d : int list) :
  hoare [ M.__csum :
       map W32.to_uint (to_list msg) = _d
    /\ (forall i, 0 <= i < spx_len1 => 0 <= nth 0 _d i < 16)
    ==>
       W32.to_uint res = 16 * csum_spec _d spx_len1 ].
proof.
  have hs := small_inputs.    (* n is at most 32 ... *)
  have hl1s : spx_len1 <= 64. (* ... so len_1 is at most 64 *)
  - by rewrite /spx_len1 /#.
  have hl1 := ge0_spx_len1.
  proc.                       (* replace M.__csum by its body *)
  wp.

  (* the checksum loop: csum = 15 (len_1 - i) + the spec's partial sum, which
     lies in [0, 15 i], so the subtractions do not wrap around *)
  while (0 <= i <= spx_len1 /\ map W32.to_uint (to_list msg) = _d
      /\ (forall i, 0 <= i < spx_len1 => 0 <= nth 0 _d i < 16)
      /\ 0 <= csum_spec _d i <= 15 * i
      /\ W32.to_uint csum = 15 * (spx_len1 - i) + csum_spec _d i).

  (* while: code in the checksum loop *)
  - auto.                                                    (* one subtraction *)
    move=> &hr [#] hi0 hi1 hd hr hs0 hs1 hc hlt /=.          (* the invariant, i < len_1 *)
    have hdi : W32.to_uint msg{hr}.[i{hr}] = nth 0 _d i{hr}. (* the word subtracted is digit i *)
    - rewrite -hd (nth_map W32.zero) 1:Array_spx_len1.size_to_list 1:/#.
      by rewrite (nth_change_dfl witness) 1:Array_spx_len1.size_to_list 1:/# Array_spx_len1.get_to_list.
    have hri := hr i{hr} _.                                  (* digit i is below 16 *)
    - by done.
    rewrite hd /= csum_specS 1:/#.                           (* the spec's sum gains 15 - digit i *)
    rewrite W32.to_uintB 1:W32.uleE 1:/# hdi hc.             (* csum - digit does not wrap around *)
    by smt().

  (* while: code before the checksum loop, and the shift after it *)
  - auto.
    move=> &hr [hd hr] /=.
    split.
    - rewrite hd /csum_spec range_geq //= W32.of_uintK modz_small 1:/#. (* csum = 15 len_1, empty sum *)
      by smt().
    - move=> c i hstop [#] hi0 hi1 _ _ hs0 hs1 hc.                      (* at the exit, i = len_1 *)
      rewrite W32.shl_shlw // W32.to_uint_shl //= hc.                   (* the shift by 4 multiplies by 16 ... *)
      rewrite (_ : i = spx_len1) 1:/#.
      rewrite modz_small.
      - by smt().                                                       (* ... below 2^32 *)
      - by ring.
qed.

(* (SHAKE) Termination: __chain_lengths always terminates. *)
lemma wots_digits_terminates : islossless M.__chain_lengths.
proof.
  proc.                                  (* replace M.__chain_lengths by its body *)
  wp. call base_2b_wots_csum_terminates. (* ENCODING: base_2b of the checksum always terminates *)

  while (true) (inc - k). (* the byte loop over the checksum bytes *)

  (* while: code in the byte loop *)
  - move=> z. auto.
    move=> &hr [_ <-] /=. exact lt_incr. (* k grows by one, so the variant shrinks *)

  (* while: code before the byte loop *)
  - wp. call csum_terminates.             (* ENCODING: __csum always terminates *)
    wp. call base_2b_wots_msg_terminates. (* ENCODING: base_2b of the message always terminates *)
    auto. move=> _ _ k0.
    exact lt_stop.                        (* the byte loop stops once its variant is <= 0 *)
qed.

(* (SHAKE) Correctness: if __chain_lengths terminates, its result is the one
   of the specification (partial correctness).

   Implementation: M.__chain_lengths (Jasmin).
   Specification:  wots_digits (FIPS205_WOTS). *)
lemma wots_digits_correct (_msg : bytes) :
  hoare [ M.__chain_lengths :
       to_list msg = _msg
    ==>
       map W32.to_uint (to_list res) = wots_digits R.p _msg ].
proof.
  have hn := ge0_spx_n.            (* n is nonnegative *)
  have hl1 : spx_len1 = 2 * spx_n. (* len_1 = 2 n *)
  - by rewrite /spx_len1 /#.
  proc.                            (* replace M.__chain_lengths by its body *)

  (* first the message digits: aux is base_2b(M, 4, len_1), copied into
     lengths[0 .. len_1) *)
  seq 3 : (to_list msg = _msg
        /\ map W32.to_uint (to_list aux) = base_2b _msg 4 spx_len1
        /\ (forall i, 0 <= i < spx_len1 => lengths.[i] = aux.[i])).
  - wp.
    ecall (base_2b_wots_msg_correct _msg).        (* ENCODING: base_2b of the message *)
    auto.                                         (* the code before the call *)
    move=> &hr hx /=.                             (* hx: msg is the message *)
    split.                                        (* its precondition, then its result *)
    - done.                                       (* its precondition: msg is the message *)
    - move=> _ r hr.                              (* r: the digits it returns *)
      rewrite p_lgw len1E in hr.
      rewrite hx hr /=.
      move=> i hi.                                (* position i of lengths ... *)
      by rewrite Array_spx_len.initiE 1:/# /= hi. (* ... is digit i *)

  (* then the checksum *)
  - seq 1 : (#pre /\ W32.to_uint csum = 16 * csum_spec (base_2b _msg 4 spx_len1) spx_len1).
    - ecall (csum_correct (base_2b _msg 4 spx_len1)). (* ENCODING: __csum *)
      skip.                                           (* nothing before the call *)
      move=> &hr [#] hx hd hla /=.                    (* the state after base_2b *)
      have hsx : size _msg = spx_n.                   (* the message has n bytes *)
      - by rewrite -hx Array_spx_n.size_to_list.
      have -> : Array_spx_len1.init (fun i => lengths{hr}.[0 + i]) = aux{hr}. (* its argument is aux *)
      - apply Array_spx_len1.tP => i hi.              (* element by element *)
        by rewrite Array_spx_len1.initiE 1:// /= hla.
      rewrite hx hd /=.                               (* the message and its digits *)
      split.                                          (* its precondition, then its result *)
      - move=> i hi.                                  (* the digits are below 16 *)
        apply (base_2b_range _msg 4 spx_len1 i).
        - done.
        - done.
        - by rewrite hsx /cdiv /#.
      - move=> _ c hc.
        by split.

    - (* then the checksum as two big-endian bytes: byte 1 - j is csum / 256^j
         for the k bytes written *)
      seq 3 : (#pre /\ to_list csum_basew = toByte (W32.to_uint csum) 2).
      - while (#pre /\ inc = 2 /\ 0 <= k <= 2
            /\ (forall j, 0 <= j < k => csum_basew.[1 - j] = W8.of_int (W32.to_uint csum %/ 256 ^ j))).

        (* while: code in the byte loop *)
        - auto.                                                         (* one byte *)
          move=> &hr [#] hx hd hla hc hinc hk0 hk2 hj hk /=.            (* the invariant, k < 2 *)
          have hbyte : truncateu8 ((csum{hr} `>>` W8.of_int (k{hr} * 8)) `&` W32.of_int 255)
                       = W8.of_int (W32.to_uint csum{hr} %/ 256 ^ k{hr}). (* the byte stored is csum / 256^k *)
          - rewrite W32.shr_shrw 1:/# (_ : 255 = 2 ^ 8 - 1) // W32.and_mod //. (* the mask is a mod 2^8 *)
            rewrite /W4u8.truncateu8 W32.of_uintK W32.to_uint_shr 1:/#. (* the truncation and the shift as integers *)
            rewrite (modz_small (W32.to_uint csum{hr} %/ 2 ^ (k{hr} * 8) %% W8.modulus) W32.modulus). (* drop the outer mod 2^32 *)
            - by smt(modz_ge0 ltz_pmod).                                (* the byte is below 2^32 *)
            - by rewrite W8.of_int_mod mulzC exprM.                     (* 2^(8k) = 256^k *)
          rewrite hx hd hc hinc /=.                                     (* the state after this byte *)
          split.                                                        (* the invariant again *)
          - exact hla.
          - split.
            - by smt().                                                 (* k + 1 <= 2 *)
            - move=> j hj1.                                             (* byte 1 - j ... *)
              rewrite Array2.get_setE 1:/#.
              case: (1 - j = 1 - k{hr}) => hjk.
              - by rewrite hbyte -hc (_ : j = k{hr}) 1:/#.              (* ... the one just stored *)
              - by rewrite hj 1:/# hc.                                  (* ... an earlier one *)

        (* while: code before the byte loop *)
        - auto.
          move=> &hr [#] hx hd hla hc /=.        (* the state before the byte loop *)
          rewrite hx hd hc /=.                   (* the message, digits and checksum *)
          split.                                 (* the invariant at entry, then the loop exit *)
          - split.                               (* the invariant at entry *)
            - exact hla.
            - by smt().                          (* no byte yet *)
          - move=> bw k0 hstop [#] _ hk0 hk2 hj. (* at the exit, k = 2 *)
            split.
            - exact hla.
            - rewrite toByteE // /be_bytes /mkseq -iotaredE /= /to_list /mkseq -iotaredE /=. (* toByte(csum, 2) *)
              split.
              - by rewrite (hj 1) 1:/# expr1.    (* byte 0: csum / 256 *)
              - by rewrite (hj 0) 1:/# expr0.    (* byte 1: csum *)

      (* then the checksum digits, copied into lengths[len_1 .. len) *)
      - wp.
        ecall (base_2b_wots_csum_correct (toByte (16 * csum_spec (base_2b _msg 4 spx_len1) spx_len1) 2)). (* ENCODING: base_2b of the checksum *)
        auto.                                                       (* the code before the call *)
        move=> &hr [#] hx hd hla hc hb /=.                          (* the state after the checksum bytes *)
        split.                                                      (* its precondition, then its result *)
        - by rewrite hb hc.                                         (* its precondition: the checksum bytes *)
        - move=> _ r hr.                                            (* r: the three checksum digits *)
          rewrite p_lgw len2E in hr.
          rewrite /wots_digits p_lgw len1E len2E /w p_lgw /cdiv /=. (* the spec: message digits, then checksum digits *)
          rewrite -/(csum_spec (base_2b _msg 4 spx_len1) spx_len1).
          rewrite mulzC -hr -hd -map_cat.                           (* both as the words of aux ++ r *)
          congr.
          apply (eq_from_nth W32.zero).                             (* compare word by word *)
          - by rewrite size_cat !size_to_list /#.
          - move=> j.
            rewrite size_to_list => hj.                             (* word j *)
            rewrite /to_list nth_mkseq 1:/# /= Array_spx_len.initiE 1:/# /= nth_cat size_mkseq.
            case: (j < spx_len1) => hjl.

            (* a message digit: aux[j] *)
            - rewrite ifF 1:/# ifT 1:/# nth_mkseq 1:/# /=.
              by rewrite hla /#.

            (* a checksum digit: r[j - len_1] *)
            - rewrite ifT 1:/# ifF 1:/# nth_mkseq 1:/#.
              by done.
qed.

(* (SHAKE) Completeness: __chain_lengths always terminates, with the result
   of the specification (total correctness: wots_digits_terminates and
   wots_digits_correct together). *)
lemma wots_digits_complete (_msg : bytes) :
  phoare [ M.__chain_lengths :
       to_list msg = _msg
    ==>
       map W32.to_uint (to_list res) = wots_digits R.p _msg ] = 1%r.
proof.
  by conseq wots_digits_terminates (wots_digits_correct _msg).
qed.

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

(* The parameters the encoding proofs need: lg_w = 4 ... *)
lemma p_lgw : R.p.`lgw = 4.
proof.
  case: p_family => [|] ->.        (* one goal per parameter set *)
  - by rewrite /slh_dsa_sha2_128s. (* sha2128s: its field *)
  - by rewrite /slh_dsa_sha2_128f. (* sha2128f: its field *)
qed.

(* len_1 = 32 ... *)
lemma len1E : len1 R.p = 32.
proof.
  rewrite /len1 p_lgw.                   (* cdiv (8 n) 4 *)
  case: p_family => [|] ->.              (* one goal per parameter set *)
  - by rewrite /slh_dsa_sha2_128s /cdiv. (* sha2128s: compute *)
  - by rewrite /slh_dsa_sha2_128f /cdiv. (* sha2128f: compute *)
qed.

(* ... len_2 = 3 (Validate_Params) ... *)
lemma len2E : len2 R.p = 3.
proof.
  rewrite /len2.            (* len_2 of the n of p *)
  case: p_family => [|] ->. (* one goal per parameter set *)
  - by rewrite gen_len2_16. (* sha2128s: n = 16 *)
  - by rewrite gen_len2_16. (* sha2128f: n = 16 *)
qed.

(* ... the inputs of the base_b loops are short (so their byte offsets do
   not wrap around) ... *)
lemma small_inputs : spx_n <= 32 /\ md_len <= 64.
proof.
  rewrite /md_len /spx_k /spx_a /spx_n. (* unfold to fields of p *)
  case: p_family => [|] ->.             (* one goal per parameter set *)
  - by rewrite /slh_dsa_sha2_128s.      (* sha2128s: compute *)
  - by rewrite /slh_dsa_sha2_128f.      (* sha2128f: compute *)
qed.

(* ... and the FORS tree height a is positive. *)
lemma gt0_spx_a : 0 < spx_a.
proof.
  rewrite /spx_a.                  (* unfold spx_a to a field of p *)
  case: p_family => [|] ->.        (* one goal per parameter set *)
  - by rewrite /slh_dsa_sha2_128s. (* sha2128s: compute *)
  - by rewrite /slh_dsa_sha2_128f. (* sha2128f: compute *)
qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 4: base_2b(M, lg_w, len_1): the len_1 base-w digits of the
   n-byte message a WOTS+ key signs (Algorithms 7 and 8, line 2). *)

(* (SHA2-128) Termination: baseb_wots_m____base_b always terminates. *)
lemma base_2b_wots_msg_terminates : islossless M.baseb_wots_m____base_b.
proof.
  proc. (* replace M.baseb_wots_m____base_b by its body *)

  while (true) (32 - out). (* the digit loop: one message digit per round *)

  (* while: code in the digit loop *)
  - move=> z. wp.

    while (true) (4 - to_uint bits). (* the byte loop: read bytes until 4 bits are buffered *)

    (* while: code in the byte loop *)
    - move=> z0. auto.
      move=> &hr [h <-]. exact (ult_incrc32n _ 4 8 _ _ _ h). (* bits grows by 8 and stays below 2^32, so the variant shrinks *)

    (* while: code before the byte loop *)
    - auto. move=> &hr [_ <-] b0. split.
      - by apply ult_stopc32.    (* the byte loop stops once its variant is <= 0 *)
      - move=> _. exact lt_incr. (* out grows by one, so the variant shrinks *)

  (* while: code before the digit loop *)
  - auto. move=> _ _ o0.
    exact lt_stop. (* the digit loop stops once its variant is <= 0 *)
qed.

(* (SHA2-128) Correctness: if baseb_wots_m____base_b terminates, its result
   is the one of the specification (partial correctness).

   Implementation: M.baseb_wots_m____base_b (Jasmin).
   Specification:  base_2b (FIPS205_Encoding). *)
lemma base_2b_wots_msg_correct (_x : bytes) :
  hoare [ M.baseb_wots_m____base_b :
       to_list input = _x
    ==>
       map W32.to_uint (to_list res) = base_2b _x R.p.`lgw (len1 R.p) ].
proof.
  have hs := small_inputs.         (* the input is short *)
  have hsz : cdiv (32 * 4) 8 = 16. (* the input holds the 2 n digits *)
  - by rewrite /cdiv /#.
  proc.                            (* replace the procedure by its body *)

  (* the digit loop: after out digits, in_0 bytes are read, bits of them
     are not yet used, total holds the bytes read (mod 2^32), and the out
     digits written are the closed-form digits of the specification *)
  while (0 <= out <= 32 /\ to_list input = _x
      /\ W64.to_uint in_0 = cdiv (out * 4) 8
      /\ W32.to_uint bits = 8 * cdiv (out * 4) 8 - out * 4
      /\ W32.to_uint total = be_int (take (cdiv (out * 4) 8) _x) %% 2 ^ 32
      /\ (forall k, 0 <= k < out => W32.to_uint baseb.[k] = digit _x 4 k)).

  (* while: code in the digit loop *)
  - wp.

    (* the byte loop: read bytes until b bits are buffered *)
    while (0 <= out < 32 /\ to_list input = _x
        /\ cdiv (out * 4) 8 <= W64.to_uint in_0 <= cdiv ((out + 1) * 4) 8
        /\ W32.to_uint bits = 8 * W64.to_uint in_0 - out * 4
        /\ W32.to_uint total = be_int (take (W64.to_uint in_0) _x) %% 2 ^ 32
        /\ (forall k, 0 <= k < out => W32.to_uint baseb.[k] = digit _x 4 k)).

    (* while: code in the byte loop *)
    - auto.                                                   (* one more byte *)
      move=> &hr [[#] ho0 hoN hx hin0 hin1 hbits htot hk hb]. (* the invariant, and bits < b *)
      have hsx : size _x = 16.                                (* the input has n bytes *)
      - by rewrite -hx Array16.size_to_list.
      move: hb.
      rewrite W32.ultE /= => hb.                              (* bits < b, as integers *)
      have hlt : W64.to_uint in_0{hr} < cdiv ((out{hr} + 1) * 4) 8.
      - by rewrite /cdiv /#.                                  (* the byte still belongs to this digit ... *)
      have hcn : cdiv ((out{hr} + 1) * 4) 8 <= 16.
      - rewrite -hsz /cdiv.                                   (* ... and is inside the input *)
        by apply leq_div2r => /#.
      have hi1 : W64.to_uint (in_0{hr} + W64.one) = W64.to_uint in_0{hr} + 1.
      - by rewrite W64.to_uintD_small /= /#.                  (* in_0 + 1 does not wrap around *)
      have hb8 : W32.to_uint (bits{hr} + W32.of_int 8) = W32.to_uint bits{hr} + 8.
      - by rewrite W32.to_uintD_small /= /#.                  (* bits + 8 does not wrap around *)
      have hget : nth W8.zero _x (W64.to_uint in_0{hr}) = input{hr}.[W64.to_uint in_0{hr}].
      - have := W64.to_uint_cmp in_0{hr}.                     (* the byte read is byte in_0 of _x *)
        move=> hc.
        rewrite -hx (nth_change_dfl witness) 1:Array16.size_to_list 1:/#.
        by rewrite Array16.get_to_list.
      rewrite ho0 hoN hx hi1 hb8 to_uint_acc8 htot -hget (be_int_take_succ _x) 1:/# /=. (* total * 256 + byte *)
      split.
      - by smt().                                             (* the bytes read stay in range *)
      - split.
        - by smt().                                           (* bits grows by 8 *)
        - split.
          - by rewrite -modzDml modzMml modzDml mulzC.        (* mod 2^32 before or after the byte *)
          - exact hk.                                         (* the digits are unchanged *)

    (* while: code before the byte loop, and the digit after it *)
    - skip.
      move=> &hr [[#] ho0 hoN0 hx hin hbits htot hk] hoN.      (* the digit invariant, out < N *)
      have hmono : cdiv (out{hr} * 4) 8 <= cdiv ((out{hr} + 1) * 4) 8.
      - rewrite /cdiv.                                         (* the bytes needed grow with the digits *)
        by apply leq_div2r => /#.
      split.
      - rewrite ho0 hoN hx hin hbits htot hmono /=.            (* entering the byte loop *)
        exact hk.
      - move=> b1 i1 t1 hb [#] _ _ hx' hi0 hi1 hb1 ht1 _ /=.   (* leaving it: bits >= b *)
        move: hb.
        rewrite W32.ultE /= => hb.
        have hi : W64.to_uint i1 = cdiv ((out{hr} + 1) * 4) 8. (* exactly the bytes of the digit are read *)
        - move: hi1 hb.
          by rewrite hb1 /cdiv /#.
        have hbs : W32.to_uint (b1 - W32.of_int 4) = W32.to_uint b1 - 4.
        - by rewrite W32.to_uintB 1:W32.uleE /= /#.            (* bits - b does not wrap around *)
        have hsb : 0 <= W32.to_uint (b1 - W32.of_int 4) < 8.
        - by rewrite hbs hb1 hi /cdiv /#.                      (* fewer than 8 bits are left over *)
        have hdig := digit_word t1 (b1 - W32.of_int 4) 4 _ _.  (* the digit written: total / 2^(bits - b) mod 2^b *)
        - by smt().
        - by done.
        move: hdig => /= hdig.                                 (* simplify the digit fact *)
        rewrite hx ht1 hbs hb1 /=.                             (* the state after the round *)
        split.                                                 (* the counter bound, then the digits *)
        - by smt().                                            (* out + 1 <= N *)
        - rewrite hi /=.
          split.
          - by ring.                                           (* bits for out + 1 digits *)
          - move=> k hk1.                                      (* digit k ... *)
            rewrite Array32.get_setE 1:/#.
            case: (k = out{hr}) => hko.

            (* ... the one just written *)
            - rewrite hdig ht1 hbs hb1 hi hko /FIPS205_Encoding_Props.digit /=.
              rewrite (_ : 8 * cdiv ((out{hr} + 1) * 4) 8 - out{hr} * 4 - 4 = 8 * cdiv ((out{hr} + 1) * 4) 8 - (out{hr} + 1) * 4).
              - by ring. (* the same shift on both sides *)
              - rewrite (_ : 16 = 2 ^ 4) // (_ : 4294967296 = 2 ^ 32) // mod32_window //. (* the 32-bit cut keeps the window *)
                - by smt().
                - by smt().

            (* ... an earlier one *)
            - by rewrite hk 1:/#.

  (* while: code before the digit loop, and the specification *)
  - auto.
    move=> &hr hx /=.
    split.
    - rewrite hx /cdiv /= /be_int take0 /=.                (* no digit yet: nothing read *)
      by smt().
    - move=> bb b0 i0 o0 t0 hstop [#] ho0 hoN _ _ _ _ hdk. (* at the exit, out = N *)
      have hsx : size _x = 16.
      - by rewrite -hx Array16.size_to_list.
      rewrite p_lgw len1E (base_2bE _x 4 32) //.           (* base_2b as its N closed-form digits ... *)
      - by rewrite hsx hsz.                                (* ... as the input holds them *)
      - apply (eq_from_nth 0).                             (* compare digit by digit *)
        - by rewrite size_map Array32.size_to_list size_mkseq /#.
        - move=> j.
          rewrite size_map Array32.size_to_list => hj.     (* digit j *)
          rewrite (nth_map W32.zero) 1:Array32.size_to_list 1:/#.
          rewrite nth_mkseq 1:/# /= nth_mkseq 1:/# /=.
          by rewrite hdk /#.                               (* the invariant at out = N *)
qed.

(* (SHA2-128) Completeness: baseb_wots_m____base_b always terminates, with
   the result of the specification (total correctness:
   base_2b_wots_msg_terminates and base_2b_wots_msg_correct together). *)
lemma base_2b_wots_msg_complete (_x : bytes) :
  phoare [ M.baseb_wots_m____base_b :
       to_list input = _x
    ==>
       map W32.to_uint (to_list res) = base_2b _x R.p.`lgw (len1 R.p) ] = 1%r.
proof.
  by conseq base_2b_wots_msg_terminates (base_2b_wots_msg_correct _x).
qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 4: base_2b(toByte(csum, 2), lg_w, len_2): the len_2 = 3 base-w
   digits of the checksum (Algorithms 7 and 8, line 7). *)

(* (SHA2-128) Termination: baseb_wots_c____base_b always terminates. *)
lemma base_2b_wots_csum_terminates : islossless M.baseb_wots_c____base_b.
proof.
  proc. (* replace M.baseb_wots_c____base_b by its body *)

  while (true) (3 - out). (* the digit loop: one checksum digit per round *)

  (* while: code in the digit loop *)
  - move=> z. wp.

    while (true) (4 - to_uint bits). (* the byte loop: read bytes until 4 bits are buffered *)

    (* while: code in the byte loop *)
    - move=> z0. auto.
      move=> &hr [h <-]. exact (ult_incrc32n _ 4 8 _ _ _ h). (* bits grows by 8 and stays below 2^32, so the variant shrinks *)

    (* while: code before the byte loop *)
    - auto. move=> &hr [_ <-] b0. split.
      - by apply ult_stopc32.    (* the byte loop stops once its variant is <= 0 *)
      - move=> _. exact lt_incr. (* out grows by one, so the variant shrinks *)

  (* while: code before the digit loop *)
  - auto. move=> _ _ o0.
    exact lt_stop. (* the digit loop stops once its variant is <= 0 *)
qed.

(* (SHA2-128) Correctness: if baseb_wots_c____base_b terminates, its result
   is the one of the specification (partial correctness).

   Implementation: M.baseb_wots_c____base_b (Jasmin).
   Specification:  base_2b (FIPS205_Encoding). *)
lemma base_2b_wots_csum_correct (_x : bytes) :
  hoare [ M.baseb_wots_c____base_b :
       to_list input = _x
    ==>
       map W32.to_uint (to_list res) = base_2b _x R.p.`lgw (len2 R.p) ].
proof.
  have hsz : cdiv (3 * 4) 8 = 2. (* the input holds the 3 digits *)
  - by rewrite /cdiv.
  proc.                          (* replace the procedure by its body *)

  (* the digit loop: after out digits, in_0 bytes are read, bits of them
     are not yet used, total holds the bytes read (mod 2^32), and the out
     digits written are the closed-form digits of the specification *)
  while (0 <= out <= 3 /\ to_list input = _x
      /\ W64.to_uint in_0 = cdiv (out * 4) 8
      /\ W32.to_uint bits = 8 * cdiv (out * 4) 8 - out * 4
      /\ W32.to_uint total = be_int (take (cdiv (out * 4) 8) _x) %% 2 ^ 32
      /\ (forall k, 0 <= k < out => W32.to_uint baseb.[k] = digit _x 4 k)).

  (* while: code in the digit loop *)
  - wp.

    (* the byte loop: read bytes until b bits are buffered *)
    while (0 <= out < 3 /\ to_list input = _x
        /\ cdiv (out * 4) 8 <= W64.to_uint in_0 <= cdiv ((out + 1) * 4) 8
        /\ W32.to_uint bits = 8 * W64.to_uint in_0 - out * 4
        /\ W32.to_uint total = be_int (take (W64.to_uint in_0) _x) %% 2 ^ 32
        /\ (forall k, 0 <= k < out => W32.to_uint baseb.[k] = digit _x 4 k)).

    (* while: code in the byte loop *)
    - auto.                                                   (* one more byte *)
      move=> &hr [[#] ho0 hoN hx hin0 hin1 hbits htot hk hb]. (* the invariant, and bits < b *)
      have hsx : size _x = 2.                                 (* the input has 2 bytes *)
      - by rewrite -hx Array2.size_to_list.
      move: hb.
      rewrite W32.ultE /= => hb.                              (* bits < b, as integers *)
      have hlt : W64.to_uint in_0{hr} < cdiv ((out{hr} + 1) * 4) 8.
      - by rewrite /cdiv /#.                                  (* the byte still belongs to this digit ... *)
      have hcn : cdiv ((out{hr} + 1) * 4) 8 <= 2.
      - rewrite -hsz /cdiv.                                   (* ... and is inside the input *)
        by apply leq_div2r => /#.
      have hi1 : W64.to_uint (in_0{hr} + W64.one) = W64.to_uint in_0{hr} + 1.
      - by rewrite W64.to_uintD_small /= /#.                  (* in_0 + 1 does not wrap around *)
      have hb8 : W32.to_uint (bits{hr} + W32.of_int 8) = W32.to_uint bits{hr} + 8.
      - by rewrite W32.to_uintD_small /= /#.                  (* bits + 8 does not wrap around *)
      have hget : nth W8.zero _x (W64.to_uint in_0{hr}) = input{hr}.[W64.to_uint in_0{hr}].
      - have := W64.to_uint_cmp in_0{hr}.                     (* the byte read is byte in_0 of _x *)
        move=> hc.
        rewrite -hx (nth_change_dfl witness) 1:Array2.size_to_list 1:/#.
        by rewrite Array2.get_to_list.
      rewrite ho0 hoN hx hi1 hb8 to_uint_acc8 htot -hget (be_int_take_succ _x) 1:/# /=. (* total * 256 + byte *)
      split.
      - by smt().                                             (* the bytes read stay in range *)
      - split.
        - by smt().                                           (* bits grows by 8 *)
        - split.
          - by rewrite -modzDml modzMml modzDml mulzC.        (* mod 2^32 before or after the byte *)
          - exact hk.                                         (* the digits are unchanged *)

    (* while: code before the byte loop, and the digit after it *)
    - skip.
      move=> &hr [[#] ho0 hoN0 hx hin hbits htot hk] hoN.      (* the digit invariant, out < N *)
      have hmono : cdiv (out{hr} * 4) 8 <= cdiv ((out{hr} + 1) * 4) 8.
      - rewrite /cdiv.                                         (* the bytes needed grow with the digits *)
        by apply leq_div2r => /#.
      split.
      - rewrite ho0 hoN hx hin hbits htot hmono /=.            (* entering the byte loop *)
        exact hk.
      - move=> b1 i1 t1 hb [#] _ _ hx' hi0 hi1 hb1 ht1 _ /=.   (* leaving it: bits >= b *)
        move: hb.
        rewrite W32.ultE /= => hb.
        have hi : W64.to_uint i1 = cdiv ((out{hr} + 1) * 4) 8. (* exactly the bytes of the digit are read *)
        - move: hi1 hb.
          by rewrite hb1 /cdiv /#.
        have hbs : W32.to_uint (b1 - W32.of_int 4) = W32.to_uint b1 - 4.
        - by rewrite W32.to_uintB 1:W32.uleE /= /#.            (* bits - b does not wrap around *)
        have hsb : 0 <= W32.to_uint (b1 - W32.of_int 4) < 8.
        - by rewrite hbs hb1 hi /cdiv /#.                      (* fewer than 8 bits are left over *)
        have hdig := digit_word t1 (b1 - W32.of_int 4) 4 _ _.  (* the digit written: total / 2^(bits - b) mod 2^b *)
        - by smt().
        - by done.
        move: hdig => /= hdig.                                 (* simplify the digit fact *)
        rewrite hx ht1 hbs hb1 /=.                             (* the state after the round *)
        split.                                                 (* the counter bound, then the digits *)
        - by smt().                                            (* out + 1 <= N *)
        - rewrite hi /=.
          split.
          - by ring.                                           (* bits for out + 1 digits *)
          - move=> k hk1.                                      (* digit k ... *)
            rewrite Array3.get_setE 1:/#.
            case: (k = out{hr}) => hko.

            (* ... the one just written *)
            - rewrite hdig ht1 hbs hb1 hi hko /FIPS205_Encoding_Props.digit /=.
              rewrite (_ : 8 * cdiv ((out{hr} + 1) * 4) 8 - out{hr} * 4 - 4 = 8 * cdiv ((out{hr} + 1) * 4) 8 - (out{hr} + 1) * 4).
              - by ring. (* the same shift on both sides *)
              - rewrite (_ : 16 = 2 ^ 4) // (_ : 4294967296 = 2 ^ 32) // mod32_window //. (* the 32-bit cut keeps the window *)
                - by smt().
                - by smt().

            (* ... an earlier one *)
            - by rewrite hk 1:/#.

  (* while: code before the digit loop, and the specification *)
  - auto.
    move=> &hr hx /=.
    split.
    - rewrite hx /cdiv /= /be_int take0 /=.                (* no digit yet: nothing read *)
      by smt().
    - move=> bb b0 i0 o0 t0 hstop [#] ho0 hoN _ _ _ _ hdk. (* at the exit, out = N *)
      have hsx : size _x = 2.
      - by rewrite -hx Array2.size_to_list.
      rewrite p_lgw len2E (base_2bE _x 4 3) //.            (* base_2b as its N closed-form digits ... *)
      - by rewrite hsx hsz.                                (* ... as the input holds them *)
      - apply (eq_from_nth 0).                             (* compare digit by digit *)
        - by rewrite size_map Array3.size_to_list size_mkseq /#.
        - move=> j.
          rewrite size_map Array3.size_to_list => hj.      (* digit j *)
          rewrite (nth_map W32.zero) 1:Array3.size_to_list 1:/#.
          rewrite nth_mkseq 1:/# /= nth_mkseq 1:/# /=.
          by rewrite hdk /#.                               (* the invariant at out = N *)
qed.

(* (SHA2-128) Completeness: baseb_wots_c____base_b always terminates, with
   the result of the specification (total correctness:
   base_2b_wots_csum_terminates and base_2b_wots_csum_correct together). *)
lemma base_2b_wots_csum_complete (_x : bytes) :
  phoare [ M.baseb_wots_c____base_b :
       to_list input = _x
    ==>
       map W32.to_uint (to_list res) = base_2b _x R.p.`lgw (len2 R.p) ] = 1%r.
proof.
  by conseq base_2b_wots_csum_terminates (base_2b_wots_csum_correct _x).
qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 4: base_2b(md, a, k): the k FORS indices of a bits each
   (Algorithms 16 and 17, line 2 resp. 1). *)

(* (SHA2-128) Termination: baseb_fors____base_b always terminates. *)
lemma base_2b_fors_terminates : islossless M.baseb_fors____base_b.
proof.
  have ha : 0 <= spx_a < 15. (* a, the FORS tree height, is at most 14 in every parameter set *)
  - split.
    - exact ge0_spx_a.
    - move: le14_spx_a. by smt().
  proc.                      (* replace M.baseb_fors____base_b by its body *)

  while (true) (spx_k - out). (* the digit loop: one FORS index per round *)

  (* while: code in the digit loop *)
  - move=> z. wp.

    while (true) (spx_a - to_uint bits). (* the byte loop: read bytes until a bits are buffered *)

    (* while: code in the byte loop *)
    - move=> z0. auto.
      move=> &hr [h <-]. apply (ult_incrc32n _ spx_a 8 _ _ _ h). (* bits grows by 8 ... *)
      - done.                                                    (* ... a positive step ... *)
      - by case: ha.                                             (* ... below the bound 0 <= a ... *)
      - move: ha => /=. by smt().                                (* ... with a + 8 < 2^32, so the variant shrinks *)

    (* while: code before the byte loop *)
    - auto. move=> &hr [_ <-] b0. split.
      - apply ult_stopc32. move: ha => /=. by smt(). (* the byte loop stops once its variant is <= 0 *)
      - move=> _. exact lt_incr.                     (* out grows by one, so the variant shrinks *)

  (* while: code before the digit loop *)
  - auto. move=> _ _ o0.
    exact lt_stop. (* the digit loop stops once its variant is <= 0 *)
qed.

(* (SHA2-128) Correctness: if baseb_fors____base_b terminates, its result is
   the one of the specification (partial correctness).

   Implementation: M.baseb_fors____base_b (Jasmin).
   Specification:  base_2b (FIPS205_Encoding). *)
lemma base_2b_fors_correct (_x : bytes) :
  hoare [ M.baseb_fors____base_b :
       to_list input = _x
    ==>
       map W32.to_uint (to_list res) = base_2b _x R.p.`a R.p.`k ].
proof.
  have hs := small_inputs.                    (* the input is short *)
  have ha := gt0_spx_a.                       (* 0 < a ... *)
  have ha14 := le14_spx_a.                    (* ... <= 14 *)
  have hk0 := ge0_spx_k.                      (* 0 <= k *)
  have hsz : cdiv (spx_k * spx_a) 8 = md_len. (* the input holds the k a bits *)
  - by rewrite /md_len /cdiv.
  proc.                                       (* replace the procedure by its body *)

  (* the digit loop: after out digits, in_0 bytes are read, bits of them
     are not yet used, total holds the bytes read (mod 2^32), and the out
     digits written are the closed-form digits of the specification *)
  while (0 <= out <= spx_k /\ to_list input = _x
      /\ W64.to_uint in_0 = cdiv (out * spx_a) 8
      /\ W32.to_uint bits = 8 * cdiv (out * spx_a) 8 - out * spx_a
      /\ W32.to_uint total = be_int (take (cdiv (out * spx_a) 8) _x) %% 2 ^ 32
      /\ (forall k, 0 <= k < out => W32.to_uint baseb.[k] = digit _x spx_a k)).

  (* while: code in the digit loop *)
  - wp.

    (* the byte loop: read bytes until b bits are buffered *)
    while (0 <= out < spx_k /\ to_list input = _x
        /\ cdiv (out * spx_a) 8 <= W64.to_uint in_0 <= cdiv ((out + 1) * spx_a) 8
        /\ W32.to_uint bits = 8 * W64.to_uint in_0 - out * spx_a
        /\ W32.to_uint total = be_int (take (W64.to_uint in_0) _x) %% 2 ^ 32
        /\ (forall k, 0 <= k < out => W32.to_uint baseb.[k] = digit _x spx_a k)).

    (* while: code in the byte loop *)
    - auto.                                                           (* one more byte *)
      move=> &hr [[#] ho0 hoN hx hin0 hin1 hbits htot hk hb].         (* the invariant, and bits < b *)
      have hsx : size _x = md_len.                                    (* the input has md_len bytes *)
      - by rewrite -hx Array_md_len.size_to_list.
      move: hb.
      rewrite W32.ultE W32.of_uintK (modz_small spx_a) 1:/# /= => hb. (* bits < b, as integers *)
      have hlt : W64.to_uint in_0{hr} < cdiv ((out{hr} + 1) * spx_a) 8.
      - by rewrite /cdiv /#.                                          (* the byte still belongs to this digit ... *)
      have hcn : cdiv ((out{hr} + 1) * spx_a) 8 <= md_len.
      - rewrite -hsz /cdiv.                                           (* ... and is inside the input *)
        by apply leq_div2r => /#.
      have hi1 : W64.to_uint (in_0{hr} + W64.one) = W64.to_uint in_0{hr} + 1.
      - by rewrite W64.to_uintD_small /= /#.                          (* in_0 + 1 does not wrap around *)
      have hb8 : W32.to_uint (bits{hr} + W32.of_int 8) = W32.to_uint bits{hr} + 8.
      - by rewrite W32.to_uintD_small /= /#.                          (* bits + 8 does not wrap around *)
      have hget : nth W8.zero _x (W64.to_uint in_0{hr}) = input{hr}.[W64.to_uint in_0{hr}].
      - have := W64.to_uint_cmp in_0{hr}.                             (* the byte read is byte in_0 of _x *)
        move=> hc.
        rewrite -hx (nth_change_dfl witness) 1:Array_md_len.size_to_list 1:/#.
        by rewrite Array_md_len.get_to_list.
      rewrite ho0 hoN hx hi1 hb8 to_uint_acc8 htot -hget (be_int_take_succ _x) 1:/# /=. (* total * 256 + byte *)
      split.
      - by smt().                                                     (* the bytes read stay in range *)
      - split.
        - by smt().                                                   (* bits grows by 8 *)
        - split.
          - by rewrite -modzDml modzMml modzDml mulzC.                (* mod 2^32 before or after the byte *)
          - exact hk.                                                 (* the digits are unchanged *)

    (* while: code before the byte loop, and the digit after it *)
    - skip.
      move=> &hr [[#] ho0 hoN0 hx hin hbits htot hk] hoN.             (* the digit invariant, out < N *)
      have hmono : cdiv (out{hr} * spx_a) 8 <= cdiv ((out{hr} + 1) * spx_a) 8.
      - rewrite /cdiv.                                                (* the bytes needed grow with the digits *)
        by apply leq_div2r => /#.
      split.
      - rewrite ho0 hoN hx hin hbits htot hmono /=.                   (* entering the byte loop *)
        exact hk.
      - move=> b1 i1 t1 hb [#] _ _ hx' hi0 hi1 hb1 ht1 _ /=.          (* leaving it: bits >= b *)
        move: hb.
        rewrite W32.ultE W32.of_uintK (modz_small spx_a) 1:/# /= => hb.
        have hi : W64.to_uint i1 = cdiv ((out{hr} + 1) * spx_a) 8.    (* exactly the bytes of the digit are read *)
        - move: hi1 hb.
          by rewrite hb1 /cdiv /#.
        have hbs : W32.to_uint (b1 - W32.of_int spx_a) = W32.to_uint b1 - spx_a.
        - by rewrite W32.to_uintB 1:W32.uleE W32.of_uintK (modz_small spx_a) 1:/# /= /#. (* bits - b does not wrap around *)
        have hsb : 0 <= W32.to_uint (b1 - W32.of_int spx_a) < 8.
        - by rewrite hbs hb1 hi /cdiv /#.                             (* fewer than 8 bits are left over *)
        have hdig := digit_word t1 (b1 - W32.of_int spx_a) spx_a _ _. (* the digit written: total / 2^(bits - b) mod 2^b *)
        - by smt().
        - by smt().
        move: hdig => /= hdig.
        rewrite /spx_t pow2E 1:/#.                                    (* the mask is 2^a - 1 *)
        rewrite hx ht1 hbs hb1 /=.
        split.
        - by smt().                                                   (* out + 1 <= N *)
        - rewrite hi /=.
          split.
          - by ring.                                                  (* bits for out + 1 digits *)
          - move=> k hk1.                                             (* digit k ... *)
            rewrite Array_spx_k.get_setE 1:/#.
            case: (k = out{hr}) => hko.

            (* ... the one just written *)
            - rewrite hdig ht1 hbs hb1 hi hko /FIPS205_Encoding_Props.digit /=.
              rewrite (_ : 8 * cdiv ((out{hr} + 1) * spx_a) 8 - out{hr} * spx_a - spx_a = 8 * cdiv ((out{hr} + 1) * spx_a) 8 - (out{hr} + 1) * spx_a).
              - by ring.                                              (* the same shift on both sides *)
              - rewrite (_ : 4294967296 = 2 ^ 32) // mod32_window //. (* the 32-bit cut keeps the window *)
                - by smt().
                - by smt().
                - rewrite /cdiv.                                      (* the window ends below bit 32 *)
                  by smt().

            (* ... an earlier one *)
            - by rewrite hk 1:/#.

  (* while: code before the digit loop, and the specification *)
  - auto.
    move=> &hr hx /=.
    split.
    - rewrite hx /cdiv /= /be_int take0 /=.                (* no digit yet: nothing read *)
      by smt().
    - move=> bb b0 i0 o0 t0 hstop [#] ho0 hoN _ _ _ _ hdk. (* at the exit, out = N *)
      have hsx : size _x = md_len.
      - by rewrite -hx Array_md_len.size_to_list.
      rewrite (_ : R.p.`a = spx_a) // (_ : R.p.`k = spx_k) // (base_2bE _x spx_a spx_k) //. (* base_2b as its N closed-form digits ... *)
      - by rewrite hsx hsz.                                (* ... as the input holds them *)
      - apply (eq_from_nth 0).                             (* compare digit by digit *)
        - by rewrite size_map Array_spx_k.size_to_list size_mkseq.
        - move=> j.
          rewrite size_map Array_spx_k.size_to_list => hj. (* digit j *)
          rewrite (nth_map W32.zero) 1:Array_spx_k.size_to_list 1:/#.
          rewrite nth_mkseq 1:/# /= nth_mkseq 1:/# /=.
          by rewrite hdk /#.                               (* the invariant at out = N *)
qed.

(* (SHA2-128) Completeness: baseb_fors____base_b always terminates, with the
   result of the specification (total correctness: base_2b_fors_terminates
   and base_2b_fors_correct together). *)
lemma base_2b_fors_complete (_x : bytes) :
  phoare [ M.baseb_fors____base_b :
       to_list input = _x
    ==>
       map W32.to_uint (to_list res) = base_2b _x R.p.`a R.p.`k ] = 1%r.
proof.
  by conseq base_2b_fors_terminates (base_2b_fors_correct _x).
qed.

(* ------------------------------------------------------------------ *)
(* Algorithms 7 and 8, lines 1 to 7: the len base-w digits that Algorithms 7
   and 8 sign: those of the message, then those of the shifted checksum
   (lines 1 to 7). The implementation computes them in __chain_lengths, from
   base_2b and __csum. *)

(* (SHA2-128) Termination: __csum always terminates. A supporting lemma
   only: no specification function. *)
lemma csum_terminates : islossless M.__csum.
proof.
  proc. (* replace M.__csum by its body *)
  wp.

  while (true) (32 - i). (* the checksum loop over the len_1 message digits *)

  (* while: code in the checksum loop *)
  - move=> z. auto.
    move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before the checksum loop *)
  - auto. move=> _ _ i0.
    exact lt_stop. (* the checksum loop stops once its variant is <= 0 *)
qed.

(* (SHA2-128) Correctness: if __csum terminates, its result is the checksum of
   the len_1 digits, shifted left by 4 bits (Algorithm 7, line 6). A
   supporting lemma only: the checksum has no specification function of
   its own.

   Implementation: M.__csum (Jasmin).
   Specification:  none: csum_spec (EncodingProps) is the checksum of Algorithm 7, line 6. *)
lemma csum_correct (_d : int list) :
  hoare [ M.__csum :
       map W32.to_uint (to_list msg) = _d
    /\ (forall i, 0 <= i < 32 => 0 <= nth 0 _d i < 16)
    ==>
       W32.to_uint res = 16 * csum_spec _d 32 ].
proof.
  proc. (* replace M.__csum by its body *)
  wp.

  (* the checksum loop: csum = 15 (len_1 - i) + the spec's partial sum, which
     lies in [0, 15 i], so the subtractions do not wrap around *)
  while (0 <= i <= 32 /\ map W32.to_uint (to_list msg) = _d
      /\ (forall i, 0 <= i < 32 => 0 <= nth 0 _d i < 16)
      /\ 0 <= csum_spec _d i <= 15 * i
      /\ W32.to_uint csum = 15 * (32 - i) + csum_spec _d i).

  (* while: code in the checksum loop *)
  - auto.                                                    (* one subtraction *)
    move=> &hr [#] hi0 hi1 hd hr hs0 hs1 hc hlt /=.          (* the invariant, i < len_1 *)
    have hdi : W32.to_uint msg{hr}.[i{hr}] = nth 0 _d i{hr}. (* the word subtracted is digit i *)
    - rewrite -hd (nth_map W32.zero) 1:Array32.size_to_list 1:/#.
      by rewrite (nth_change_dfl witness) 1:Array32.size_to_list 1:/# Array32.get_to_list.
    have hri := hr i{hr} _.                                  (* digit i is below 16 *)
    - by done.
    rewrite hd /= csum_specS 1:/#.                           (* the spec's sum gains 15 - digit i *)
    rewrite W32.to_uintB 1:W32.uleE 1:/# hdi hc.             (* csum - digit does not wrap around *)
    by smt().

  (* while: code before the checksum loop, and the shift after it *)
  - auto.
    move=> &hr [hd hr] /=.
    split.
    - by rewrite hd /csum_spec range_geq.             (* csum = 15 len_1, empty sum *)
    - move=> c i hstop [#] hi0 hi1 _ _ hs0 hs1 hc.    (* at the exit, i = len_1 *)
      rewrite W32.shl_shlw // W32.to_uint_shl //= hc. (* the shift by 4 multiplies by 16 ... *)
      rewrite (_ : i = 32) 1:/#.
      rewrite modz_small.
      - by smt().                                     (* ... below 2^32 *)
      - by ring.
qed.

(* (SHA2-128) Termination: __chain_lengths always terminates. *)
lemma wots_digits_terminates : islossless M.__chain_lengths.
proof.
  proc.                                  (* replace M.__chain_lengths by its body *)
  wp. call base_2b_wots_csum_terminates. (* ENCODING: base_2b of the checksum always terminates *)

  while (true) (inc - k). (* the byte loop over the checksum bytes *)

  (* while: code in the byte loop *)
  - move=> z. auto.
    move=> &hr [_ <-] /=. exact lt_incr. (* k grows by one, so the variant shrinks *)

  (* while: code before the byte loop *)
  - wp. call csum_terminates.             (* ENCODING: __csum always terminates *)
    wp. call base_2b_wots_msg_terminates. (* ENCODING: base_2b of the message always terminates *)
    auto. move=> _ _ k0.
    exact lt_stop.                        (* the byte loop stops once its variant is <= 0 *)
qed.

(* (SHA2-128) Correctness: if __chain_lengths terminates, its result is the
   one of the specification (partial correctness).

   Implementation: M.__chain_lengths (Jasmin).
   Specification:  wots_digits (FIPS205_WOTS). *)
lemma wots_digits_correct (_msg : bytes) :
  hoare [ M.__chain_lengths :
       to_list msg = _msg
    ==>
       map W32.to_uint (to_list res) = wots_digits R.p _msg ].
proof.
  proc. (* replace M.__chain_lengths by its body *)

  (* first the message digits: aux is base_2b(M, 4, len_1), copied into
     lengths[0 .. len_1) *)
  seq 3 : (to_list msg = _msg
        /\ map W32.to_uint (to_list aux) = base_2b _msg 4 32
        /\ (forall i, 0 <= i < 32 => lengths.[i] = aux.[i])).
  - wp.
    ecall (base_2b_wots_msg_correct _msg).  (* ENCODING: base_2b of the message *)
    auto.                                   (* the code before the call *)
    move=> &hr hx /=.                       (* hx: msg is the message *)
    split.                                  (* its precondition, then its result *)
    - done.                                 (* its precondition: msg is the message *)
    - move=> _ r hr.                        (* r: the digits it returns *)
      rewrite p_lgw len1E in hr.
      rewrite hx hr /=.
      move=> i hi.                          (* position i of lengths ... *)
      by rewrite Array35.initiE 1:/# /= hi. (* ... is digit i *)

  (* then the checksum *)
  - seq 1 : (#pre /\ W32.to_uint csum = 16 * csum_spec (base_2b _msg 4 32) 32).
    - ecall (csum_correct (base_2b _msg 4 32)).                        (* ENCODING: __csum *)
      skip.                                                            (* nothing before the call *)
      move=> &hr [#] hx hd hla /=.                                     (* the state after base_2b *)
      have hsx : size _msg = 16.                                       (* the message has n bytes *)
      - by rewrite -hx Array16.size_to_list.
      have -> : Array32.init (fun i => lengths{hr}.[0 + i]) = aux{hr}. (* its argument is aux *)
      - apply Array32.tP => i hi.                                      (* element by element *)
        by rewrite Array32.initiE 1:// /= hla.
      rewrite hx hd /=.                                                (* the message and its digits *)
      split.                                                           (* its precondition, then its result *)
      - move=> i hi.                                                   (* the digits are below 16 *)
        apply (base_2b_range _msg 4 32 i).
        - done.
        - done.
        - by rewrite hsx /cdiv.
      - move=> _ c hc.
        by split.

    - (* then the checksum as two big-endian bytes: byte 1 - j is csum / 256^j
         for the k bytes written *)
      seq 3 : (#pre /\ to_list csum_basew = toByte (W32.to_uint csum) 2).
      - while (#pre /\ inc = 2 /\ 0 <= k <= 2
            /\ (forall j, 0 <= j < k => csum_basew.[1 - j] = W8.of_int (W32.to_uint csum %/ 256 ^ j))).

        (* while: code in the byte loop *)
        - auto.                                                         (* one byte *)
          move=> &hr [#] hx hd hla hc hinc hk0 hk2 hj hk /=.            (* the invariant, k < 2 *)
          have hbyte : truncateu8 ((csum{hr} `>>` W8.of_int (k{hr} * 8)) `&` W32.of_int 255)
                       = W8.of_int (W32.to_uint csum{hr} %/ 256 ^ k{hr}). (* the byte stored is csum / 256^k *)
          - rewrite W32.shr_shrw 1:/# (_ : 255 = 2 ^ 8 - 1) // W32.and_mod //. (* the mask is a mod 2^8 *)
            rewrite /W4u8.truncateu8 W32.of_uintK W32.to_uint_shr 1:/#. (* the truncation and the shift as integers *)
            rewrite (modz_small (W32.to_uint csum{hr} %/ 2 ^ (k{hr} * 8) %% W8.modulus) W32.modulus). (* drop the outer mod 2^32 *)
            - by smt(modz_ge0 ltz_pmod).                                (* the byte is below 2^32 *)
            - by rewrite W8.of_int_mod mulzC exprM.                     (* 2^(8k) = 256^k *)
          rewrite hx hd hc hinc /=.                                     (* the state after this byte *)
          split.                                                        (* the invariant again *)
          - exact hla.
          - split.
            - by smt().                                                 (* k + 1 <= 2 *)
            - move=> j hj1.                                             (* byte 1 - j ... *)
              rewrite Array2.get_setE 1:/#.
              case: (1 - j = 1 - k{hr}) => hjk.
              - by rewrite hbyte -hc (_ : j = k{hr}) 1:/#.              (* ... the one just stored *)
              - by rewrite hj 1:/# hc.                                  (* ... an earlier one *)

        (* while: code before the byte loop *)
        - auto.
          move=> &hr [#] hx hd hla hc /=.        (* the state before the byte loop *)
          rewrite hx hd hc /=.                   (* the message, digits and checksum *)
          split.                                 (* the invariant at entry, then the loop exit *)
          - split.                               (* the invariant at entry *)
            - exact hla.
            - by smt().                          (* no byte yet *)
          - move=> bw k0 hstop [#] _ hk0 hk2 hj. (* at the exit, k = 2 *)
            split.
            - exact hla.
            - rewrite toByteE // /be_bytes /mkseq -iotaredE /= /to_list /mkseq -iotaredE /=. (* toByte(csum, 2) *)
              split.
              - by rewrite (hj 1) 1:/# expr1.    (* byte 0: csum / 256 *)
              - by rewrite (hj 0) 1:/# expr0.    (* byte 1: csum *)

      (* then the checksum digits, copied into lengths[len_1 .. len) *)
      - wp.
        ecall (base_2b_wots_csum_correct (toByte (16 * csum_spec (base_2b _msg 4 32) 32) 2)). (* ENCODING: base_2b of the checksum *)
        auto.                                                       (* the code before the call *)
        move=> &hr [#] hx hd hla hc hb /=.                          (* the state after the checksum bytes *)
        split.                                                      (* its precondition, then its result *)
        - by rewrite hb hc.                                         (* its precondition: the checksum bytes *)
        - move=> _ r hr.                                            (* r: the three checksum digits *)
          rewrite p_lgw len2E in hr.
          rewrite /wots_digits p_lgw len1E len2E /w p_lgw /cdiv /=. (* the spec: message digits, then checksum digits *)
          rewrite -/(csum_spec (base_2b _msg 4 32) 32).
          rewrite mulzC -hr -hd -map_cat.                           (* both as the words of aux ++ r *)
          congr.
          apply (eq_from_nth W32.zero).                             (* compare word by word *)
          - by rewrite size_cat !size_to_list /#.
          - move=> j.
            rewrite size_to_list => hj.                             (* word j *)
            rewrite /to_list nth_mkseq 1:/# /= Array35.initiE 1:/# /= nth_cat size_mkseq.
            case: (j < 32) => hjl.

            (* a message digit: aux[j] *)
            - rewrite ifF 1:/# ifT 1:/# nth_mkseq 1:/# /=.
              by rewrite hla /#.

            (* a checksum digit: r[j - len_1] *)
            - rewrite ifT 1:/# ifF 1:/# nth_mkseq 1:/#.
              by done.
qed.

(* (SHA2-128) Completeness: __chain_lengths always terminates, with the
   result of the specification (total correctness: wots_digits_terminates and
   wots_digits_correct together). *)
lemma wots_digits_complete (_msg : bytes) :
  phoare [ M.__chain_lengths :
       to_list msg = _msg
    ==>
       map W32.to_uint (to_list res) = wots_digits R.p _msg ] = 1%r.
proof.
  by conseq wots_digits_terminates (wots_digits_correct _msg).
qed.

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

(* The parameters the encoding proofs need: lg_w = 4 ... *)
lemma p_lgw : R.p.`lgw = 4.
proof.
  case: p_family => [|[|[|]]] ->.  (* one goal per parameter set *)
  - by rewrite /slh_dsa_sha2_192s. (* sha2192s: its field *)
  - by rewrite /slh_dsa_sha2_192f. (* sha2192f: its field *)
  - by rewrite /slh_dsa_sha2_256s. (* sha2256s: its field *)
  - by rewrite /slh_dsa_sha2_256f. (* sha2256f: its field *)
qed.

(* len_1 is the model's spx_len1 ... *)
lemma len1E : len1 R.p = spx_len1.
proof.
  by rewrite /len1 /spx_len1 /spx_n /cdiv p_lgw /#. (* (8 n + 3) %/ 4 = 2 n *)
qed.

(* ... len_2 = 3 (Validate_Params) ... *)
lemma len2E : len2 R.p = 3.
proof.
  rewrite /len2.                  (* len_2 of the n of p *)
  case: p_family => [|[|[|]]] ->. (* one goal per parameter set *)
  - by rewrite gen_len2_24.       (* sha2192s: n = 24 *)
  - by rewrite gen_len2_24.       (* sha2192f: n = 24 *)
  - by rewrite gen_len2_32.       (* sha2256s: n = 32 *)
  - by rewrite gen_len2_32.       (* sha2256f: n = 32 *)
qed.

(* ... the inputs of the base_b loops are short (so their byte offsets do
   not wrap around) ... *)
lemma small_inputs : spx_n <= 32 /\ md_len <= 64.
proof.
  rewrite /md_len /spx_k /spx_a /spx_n. (* unfold to fields of p *)
  case: p_family => [|[|[|]]] ->.       (* one goal per parameter set *)
  - by rewrite /slh_dsa_sha2_192s.      (* sha2192s: compute *)
  - by rewrite /slh_dsa_sha2_192f.      (* sha2192f: compute *)
  - by rewrite /slh_dsa_sha2_256s.      (* sha2256s: compute *)
  - by rewrite /slh_dsa_sha2_256f.      (* sha2256f: compute *)
qed.

(* ... and the FORS tree height a is positive. *)
lemma gt0_spx_a : 0 < spx_a.
proof.
  rewrite /spx_a.                  (* unfold spx_a to a field of p *)
  case: p_family => [|[|[|]]] ->.  (* one goal per parameter set *)
  - by rewrite /slh_dsa_sha2_192s. (* sha2192s: compute *)
  - by rewrite /slh_dsa_sha2_192f. (* sha2192f: compute *)
  - by rewrite /slh_dsa_sha2_256s. (* sha2256s: compute *)
  - by rewrite /slh_dsa_sha2_256f. (* sha2256f: compute *)
qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 4: base_2b(M, lg_w, len_1): the len_1 base-w digits of the
   n-byte message a WOTS+ key signs (Algorithms 7 and 8, line 2). *)

(* (SHA2-192/256) Termination: baseb_wots_m____base_b always terminates. *)
lemma base_2b_wots_msg_terminates : islossless M.baseb_wots_m____base_b.
proof.
  proc. (* replace M.baseb_wots_m____base_b by its body *)

  while (true) (spx_len1 - out). (* the digit loop: one message digit per round *)

  (* while: code in the digit loop *)
  - move=> z. wp.

    while (true) (4 - to_uint bits). (* the byte loop: read bytes until 4 bits are buffered *)

    (* while: code in the byte loop *)
    - move=> z0. auto.
      move=> &hr [h <-]. exact (ult_incrc32n _ 4 8 _ _ _ h). (* bits grows by 8 and stays below 2^32, so the variant shrinks *)

    (* while: code before the byte loop *)
    - auto. move=> &hr [_ <-] b0. split.
      - by apply ult_stopc32.    (* the byte loop stops once its variant is <= 0 *)
      - move=> _. exact lt_incr. (* out grows by one, so the variant shrinks *)

  (* while: code before the digit loop *)
  - auto. move=> _ _ o0.
    exact lt_stop. (* the digit loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Correctness: if baseb_wots_m____base_b terminates, its
   result is the one of the specification (partial correctness).

   Implementation: M.baseb_wots_m____base_b (Jasmin).
   Specification:  base_2b (FIPS205_Encoding). *)
lemma base_2b_wots_msg_correct (_x : bytes) :
  hoare [ M.baseb_wots_m____base_b :
       to_list input = _x
    ==>
       map W32.to_uint (to_list res) = base_2b _x R.p.`lgw (len1 R.p) ].
proof.
  have hn := ge0_spx_n.                     (* n is nonnegative *)
  have hs := small_inputs.                  (* the input is short *)
  have hsz : cdiv (spx_len1 * 4) 8 = spx_n. (* the input holds the 2 n digits *)
  - by rewrite /spx_len1 /cdiv /#.
  proc.                                     (* replace the procedure by its body *)

  (* the digit loop: after out digits, in_0 bytes are read, bits of them
     are not yet used, total holds the bytes read (mod 2^32), and the out
     digits written are the closed-form digits of the specification *)
  while (0 <= out <= spx_len1 /\ to_list input = _x
      /\ W64.to_uint in_0 = cdiv (out * 4) 8
      /\ W32.to_uint bits = 8 * cdiv (out * 4) 8 - out * 4
      /\ W32.to_uint total = be_int (take (cdiv (out * 4) 8) _x) %% 2 ^ 32
      /\ (forall k, 0 <= k < out => W32.to_uint baseb.[k] = digit _x 4 k)).

  (* while: code in the digit loop *)
  - wp.

    (* the byte loop: read bytes until b bits are buffered *)
    while (0 <= out < spx_len1 /\ to_list input = _x
        /\ cdiv (out * 4) 8 <= W64.to_uint in_0 <= cdiv ((out + 1) * 4) 8
        /\ W32.to_uint bits = 8 * W64.to_uint in_0 - out * 4
        /\ W32.to_uint total = be_int (take (W64.to_uint in_0) _x) %% 2 ^ 32
        /\ (forall k, 0 <= k < out => W32.to_uint baseb.[k] = digit _x 4 k)).

    (* while: code in the byte loop *)
    - auto.                                                   (* one more byte *)
      move=> &hr [[#] ho0 hoN hx hin0 hin1 hbits htot hk hb]. (* the invariant, and bits < b *)
      have hsx : size _x = spx_n.                             (* the input has n bytes *)
      - by rewrite -hx Array_spx_n.size_to_list.
      move: hb.
      rewrite W32.ultE /= => hb.                              (* bits < b, as integers *)
      have hlt : W64.to_uint in_0{hr} < cdiv ((out{hr} + 1) * 4) 8.
      - by rewrite /cdiv /#.                                  (* the byte still belongs to this digit ... *)
      have hcn : cdiv ((out{hr} + 1) * 4) 8 <= spx_n.
      - rewrite -hsz /cdiv.                                   (* ... and is inside the input *)
        by apply leq_div2r => /#.
      have hi1 : W64.to_uint (in_0{hr} + W64.one) = W64.to_uint in_0{hr} + 1.
      - by rewrite W64.to_uintD_small /= /#.                  (* in_0 + 1 does not wrap around *)
      have hb8 : W32.to_uint (bits{hr} + W32.of_int 8) = W32.to_uint bits{hr} + 8.
      - by rewrite W32.to_uintD_small /= /#.                  (* bits + 8 does not wrap around *)
      have hget : nth W8.zero _x (W64.to_uint in_0{hr}) = input{hr}.[W64.to_uint in_0{hr}].
      - have := W64.to_uint_cmp in_0{hr}.                     (* the byte read is byte in_0 of _x *)
        move=> hc.
        rewrite -hx (nth_change_dfl witness) 1:Array_spx_n.size_to_list 1:/#.
        by rewrite Array_spx_n.get_to_list.
      rewrite ho0 hoN hx hi1 hb8 to_uint_acc8 htot -hget (be_int_take_succ _x) 1:/# /=. (* total * 256 + byte *)
      split.
      - by smt().                                             (* the bytes read stay in range *)
      - split.
        - by smt().                                           (* bits grows by 8 *)
        - split.
          - by rewrite -modzDml modzMml modzDml mulzC.        (* mod 2^32 before or after the byte *)
          - exact hk.                                         (* the digits are unchanged *)

    (* while: code before the byte loop, and the digit after it *)
    - skip.
      move=> &hr [[#] ho0 hoN0 hx hin hbits htot hk] hoN.      (* the digit invariant, out < N *)
      have hmono : cdiv (out{hr} * 4) 8 <= cdiv ((out{hr} + 1) * 4) 8.
      - rewrite /cdiv.                                         (* the bytes needed grow with the digits *)
        by apply leq_div2r => /#.
      split.
      - rewrite ho0 hoN hx hin hbits htot hmono /=.            (* entering the byte loop *)
        exact hk.
      - move=> b1 i1 t1 hb [#] _ _ hx' hi0 hi1 hb1 ht1 _ /=.   (* leaving it: bits >= b *)
        move: hb.
        rewrite W32.ultE /= => hb.
        have hi : W64.to_uint i1 = cdiv ((out{hr} + 1) * 4) 8. (* exactly the bytes of the digit are read *)
        - move: hi1 hb.
          by rewrite hb1 /cdiv /#.
        have hbs : W32.to_uint (b1 - W32.of_int 4) = W32.to_uint b1 - 4.
        - by rewrite W32.to_uintB 1:W32.uleE /= /#.            (* bits - b does not wrap around *)
        have hsb : 0 <= W32.to_uint (b1 - W32.of_int 4) < 8.
        - by rewrite hbs hb1 hi /cdiv /#.                      (* fewer than 8 bits are left over *)
        have hdig := digit_word t1 (b1 - W32.of_int 4) 4 _ _.  (* the digit written: total / 2^(bits - b) mod 2^b *)
        - by smt().
        - by done.
        move: hdig => /= hdig.                                 (* simplify the digit fact *)
        rewrite hx ht1 hbs hb1 /=.                             (* the state after the round *)
        split.                                                 (* the counter bound, then the digits *)
        - by smt().                                            (* out + 1 <= N *)
        - rewrite hi /=.
          split.
          - by ring.                                           (* bits for out + 1 digits *)
          - move=> k hk1.                                      (* digit k ... *)
            rewrite Array_spx_len1.get_setE 1:/#.
            case: (k = out{hr}) => hko.

            (* ... the one just written *)
            - rewrite hdig ht1 hbs hb1 hi hko /FIPS205_Encoding_Props.digit /=.
              rewrite (_ : 8 * cdiv ((out{hr} + 1) * 4) 8 - out{hr} * 4 - 4 = 8 * cdiv ((out{hr} + 1) * 4) 8 - (out{hr} + 1) * 4).
              - by ring. (* the same shift on both sides *)
              - rewrite (_ : 16 = 2 ^ 4) // (_ : 4294967296 = 2 ^ 32) // mod32_window //. (* the 32-bit cut keeps the window *)
                - by smt().
                - by smt().

            (* ... an earlier one *)
            - by rewrite hk 1:/#.

  (* while: code before the digit loop, and the specification *)
  - auto.
    move=> &hr hx /=.
    split.
    - rewrite hx /cdiv /= /be_int take0 /=.                   (* no digit yet: nothing read *)
      by smt().
    - move=> bb b0 i0 o0 t0 hstop [#] ho0 hoN _ _ _ _ hdk.    (* at the exit, out = N *)
      have hsx : size _x = spx_n.
      - by rewrite -hx Array_spx_n.size_to_list.
      rewrite p_lgw len1E (base_2bE _x 4 spx_len1) //.        (* base_2b as its N closed-form digits ... *)
      - by rewrite hsx hsz.                                   (* ... as the input holds them *)
      - apply (eq_from_nth 0).                                (* compare digit by digit *)
        - by rewrite size_map Array_spx_len1.size_to_list size_mkseq.
        - move=> j.
          rewrite size_map Array_spx_len1.size_to_list => hj. (* digit j *)
          rewrite (nth_map W32.zero) 1:Array_spx_len1.size_to_list 1:/#.
          rewrite nth_mkseq 1:/# /= nth_mkseq 1:/# /=.
          by rewrite hdk /#.                                  (* the invariant at out = N *)
qed.

(* (SHA2-192/256) Completeness: baseb_wots_m____base_b always terminates,
   with the result of the specification (total correctness:
   base_2b_wots_msg_terminates and base_2b_wots_msg_correct together). *)
lemma base_2b_wots_msg_complete (_x : bytes) :
  phoare [ M.baseb_wots_m____base_b :
       to_list input = _x
    ==>
       map W32.to_uint (to_list res) = base_2b _x R.p.`lgw (len1 R.p) ] = 1%r.
proof.
  by conseq base_2b_wots_msg_terminates (base_2b_wots_msg_correct _x).
qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 4: base_2b(toByte(csum, 2), lg_w, len_2): the len_2 = 3 base-w
   digits of the checksum (Algorithms 7 and 8, line 7). *)

(* (SHA2-192/256) Termination: baseb_wots_c____base_b always terminates. *)
lemma base_2b_wots_csum_terminates : islossless M.baseb_wots_c____base_b.
proof.
  proc. (* replace M.baseb_wots_c____base_b by its body *)

  while (true) (3 - out). (* the digit loop: one checksum digit per round *)

  (* while: code in the digit loop *)
  - move=> z. wp.

    while (true) (4 - to_uint bits). (* the byte loop: read bytes until 4 bits are buffered *)

    (* while: code in the byte loop *)
    - move=> z0. auto.
      move=> &hr [h <-]. exact (ult_incrc32n _ 4 8 _ _ _ h). (* bits grows by 8 and stays below 2^32, so the variant shrinks *)

    (* while: code before the byte loop *)
    - auto. move=> &hr [_ <-] b0. split.
      - by apply ult_stopc32.    (* the byte loop stops once its variant is <= 0 *)
      - move=> _. exact lt_incr. (* out grows by one, so the variant shrinks *)

  (* while: code before the digit loop *)
  - auto. move=> _ _ o0.
    exact lt_stop. (* the digit loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Correctness: if baseb_wots_c____base_b terminates, its
   result is the one of the specification (partial correctness).

   Implementation: M.baseb_wots_c____base_b (Jasmin).
   Specification:  base_2b (FIPS205_Encoding). *)
lemma base_2b_wots_csum_correct (_x : bytes) :
  hoare [ M.baseb_wots_c____base_b :
       to_list input = _x
    ==>
       map W32.to_uint (to_list res) = base_2b _x R.p.`lgw (len2 R.p) ].
proof.
  have hsz : cdiv (3 * 4) 8 = 2. (* the input holds the 3 digits *)
  - by rewrite /cdiv.
  proc.                          (* replace the procedure by its body *)

  (* the digit loop: after out digits, in_0 bytes are read, bits of them
     are not yet used, total holds the bytes read (mod 2^32), and the out
     digits written are the closed-form digits of the specification *)
  while (0 <= out <= 3 /\ to_list input = _x
      /\ W64.to_uint in_0 = cdiv (out * 4) 8
      /\ W32.to_uint bits = 8 * cdiv (out * 4) 8 - out * 4
      /\ W32.to_uint total = be_int (take (cdiv (out * 4) 8) _x) %% 2 ^ 32
      /\ (forall k, 0 <= k < out => W32.to_uint baseb.[k] = digit _x 4 k)).

  (* while: code in the digit loop *)
  - wp.

    (* the byte loop: read bytes until b bits are buffered *)
    while (0 <= out < 3 /\ to_list input = _x
        /\ cdiv (out * 4) 8 <= W64.to_uint in_0 <= cdiv ((out + 1) * 4) 8
        /\ W32.to_uint bits = 8 * W64.to_uint in_0 - out * 4
        /\ W32.to_uint total = be_int (take (W64.to_uint in_0) _x) %% 2 ^ 32
        /\ (forall k, 0 <= k < out => W32.to_uint baseb.[k] = digit _x 4 k)).

    (* while: code in the byte loop *)
    - auto.                                                   (* one more byte *)
      move=> &hr [[#] ho0 hoN hx hin0 hin1 hbits htot hk hb]. (* the invariant, and bits < b *)
      have hsx : size _x = 2.                                 (* the input has 2 bytes *)
      - by rewrite -hx Array2.size_to_list.
      move: hb.
      rewrite W32.ultE /= => hb.                              (* bits < b, as integers *)
      have hlt : W64.to_uint in_0{hr} < cdiv ((out{hr} + 1) * 4) 8.
      - by rewrite /cdiv /#.                                  (* the byte still belongs to this digit ... *)
      have hcn : cdiv ((out{hr} + 1) * 4) 8 <= 2.
      - rewrite -hsz /cdiv.                                   (* ... and is inside the input *)
        by apply leq_div2r => /#.
      have hi1 : W64.to_uint (in_0{hr} + W64.one) = W64.to_uint in_0{hr} + 1.
      - by rewrite W64.to_uintD_small /= /#.                  (* in_0 + 1 does not wrap around *)
      have hb8 : W32.to_uint (bits{hr} + W32.of_int 8) = W32.to_uint bits{hr} + 8.
      - by rewrite W32.to_uintD_small /= /#.                  (* bits + 8 does not wrap around *)
      have hget : nth W8.zero _x (W64.to_uint in_0{hr}) = input{hr}.[W64.to_uint in_0{hr}].
      - have := W64.to_uint_cmp in_0{hr}.                     (* the byte read is byte in_0 of _x *)
        move=> hc.
        rewrite -hx (nth_change_dfl witness) 1:Array2.size_to_list 1:/#.
        by rewrite Array2.get_to_list.
      rewrite ho0 hoN hx hi1 hb8 to_uint_acc8 htot -hget (be_int_take_succ _x) 1:/# /=. (* total * 256 + byte *)
      split.
      - by smt().                                             (* the bytes read stay in range *)
      - split.
        - by smt().                                           (* bits grows by 8 *)
        - split.
          - by rewrite -modzDml modzMml modzDml mulzC.        (* mod 2^32 before or after the byte *)
          - exact hk.                                         (* the digits are unchanged *)

    (* while: code before the byte loop, and the digit after it *)
    - skip.
      move=> &hr [[#] ho0 hoN0 hx hin hbits htot hk] hoN.      (* the digit invariant, out < N *)
      have hmono : cdiv (out{hr} * 4) 8 <= cdiv ((out{hr} + 1) * 4) 8.
      - rewrite /cdiv.                                         (* the bytes needed grow with the digits *)
        by apply leq_div2r => /#.
      split.
      - rewrite ho0 hoN hx hin hbits htot hmono /=.            (* entering the byte loop *)
        exact hk.
      - move=> b1 i1 t1 hb [#] _ _ hx' hi0 hi1 hb1 ht1 _ /=.   (* leaving it: bits >= b *)
        move: hb.
        rewrite W32.ultE /= => hb.
        have hi : W64.to_uint i1 = cdiv ((out{hr} + 1) * 4) 8. (* exactly the bytes of the digit are read *)
        - move: hi1 hb.
          by rewrite hb1 /cdiv /#.
        have hbs : W32.to_uint (b1 - W32.of_int 4) = W32.to_uint b1 - 4.
        - by rewrite W32.to_uintB 1:W32.uleE /= /#.            (* bits - b does not wrap around *)
        have hsb : 0 <= W32.to_uint (b1 - W32.of_int 4) < 8.
        - by rewrite hbs hb1 hi /cdiv /#.                      (* fewer than 8 bits are left over *)
        have hdig := digit_word t1 (b1 - W32.of_int 4) 4 _ _.  (* the digit written: total / 2^(bits - b) mod 2^b *)
        - by smt().
        - by done.
        move: hdig => /= hdig.                                 (* simplify the digit fact *)
        rewrite hx ht1 hbs hb1 /=.                             (* the state after the round *)
        split.                                                 (* the counter bound, then the digits *)
        - by smt().                                            (* out + 1 <= N *)
        - rewrite hi /=.
          split.
          - by ring.                                           (* bits for out + 1 digits *)
          - move=> k hk1.                                      (* digit k ... *)
            rewrite Array3.get_setE 1:/#.
            case: (k = out{hr}) => hko.

            (* ... the one just written *)
            - rewrite hdig ht1 hbs hb1 hi hko /FIPS205_Encoding_Props.digit /=.
              rewrite (_ : 8 * cdiv ((out{hr} + 1) * 4) 8 - out{hr} * 4 - 4 = 8 * cdiv ((out{hr} + 1) * 4) 8 - (out{hr} + 1) * 4).
              - by ring. (* the same shift on both sides *)
              - rewrite (_ : 16 = 2 ^ 4) // (_ : 4294967296 = 2 ^ 32) // mod32_window //. (* the 32-bit cut keeps the window *)
                - by smt().
                - by smt().

            (* ... an earlier one *)
            - by rewrite hk 1:/#.

  (* while: code before the digit loop, and the specification *)
  - auto.
    move=> &hr hx /=.
    split.
    - rewrite hx /cdiv /= /be_int take0 /=.                (* no digit yet: nothing read *)
      by smt().
    - move=> bb b0 i0 o0 t0 hstop [#] ho0 hoN _ _ _ _ hdk. (* at the exit, out = N *)
      have hsx : size _x = 2.
      - by rewrite -hx Array2.size_to_list.
      rewrite p_lgw len2E (base_2bE _x 4 3) //.            (* base_2b as its N closed-form digits ... *)
      - by rewrite hsx hsz.                                (* ... as the input holds them *)
      - apply (eq_from_nth 0).                             (* compare digit by digit *)
        - by rewrite size_map Array3.size_to_list size_mkseq.
        - move=> j.
          rewrite size_map Array3.size_to_list => hj.      (* digit j *)
          rewrite (nth_map W32.zero) 1:Array3.size_to_list 1:/#.
          rewrite nth_mkseq 1:/# /= nth_mkseq 1:/# /=.
          by rewrite hdk /#.                               (* the invariant at out = N *)
qed.

(* (SHA2-192/256) Completeness: baseb_wots_c____base_b always terminates,
   with the result of the specification (total correctness:
   base_2b_wots_csum_terminates and base_2b_wots_csum_correct together). *)
lemma base_2b_wots_csum_complete (_x : bytes) :
  phoare [ M.baseb_wots_c____base_b :
       to_list input = _x
    ==>
       map W32.to_uint (to_list res) = base_2b _x R.p.`lgw (len2 R.p) ] = 1%r.
proof.
  by conseq base_2b_wots_csum_terminates (base_2b_wots_csum_correct _x).
qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 4: base_2b(md, a, k): the k FORS indices of a bits each
   (Algorithms 16 and 17, line 2 resp. 1). *)

(* (SHA2-192/256) Termination: baseb_fors____base_b always terminates. *)
lemma base_2b_fors_terminates : islossless M.baseb_fors____base_b.
proof.
  have ha : 0 <= spx_a < 15. (* a, the FORS tree height, is at most 14 in every parameter set *)
  - split.
    - exact ge0_spx_a.
    - move: le14_spx_a. by smt().
  proc.                      (* replace M.baseb_fors____base_b by its body *)

  while (true) (spx_k - out). (* the digit loop: one FORS index per round *)

  (* while: code in the digit loop *)
  - move=> z. wp.

    while (true) (spx_a - to_uint bits). (* the byte loop: read bytes until a bits are buffered *)

    (* while: code in the byte loop *)
    - move=> z0. auto.
      move=> &hr [h <-]. apply (ult_incrc32n _ spx_a 8 _ _ _ h). (* bits grows by 8 ... *)
      - done.                                                    (* ... a positive step ... *)
      - by case: ha.                                             (* ... below the bound 0 <= a ... *)
      - move: ha => /=. by smt().                                (* ... with a + 8 < 2^32, so the variant shrinks *)

    (* while: code before the byte loop *)
    - auto. move=> &hr [_ <-] b0. split.
      - apply ult_stopc32. move: ha => /=. by smt(). (* the byte loop stops once its variant is <= 0 *)
      - move=> _. exact lt_incr.                     (* out grows by one, so the variant shrinks *)

  (* while: code before the digit loop *)
  - auto. move=> _ _ o0.
    exact lt_stop. (* the digit loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Correctness: if baseb_fors____base_b terminates, its result
   is the one of the specification (partial correctness).

   Implementation: M.baseb_fors____base_b (Jasmin).
   Specification:  base_2b (FIPS205_Encoding). *)
lemma base_2b_fors_correct (_x : bytes) :
  hoare [ M.baseb_fors____base_b :
       to_list input = _x
    ==>
       map W32.to_uint (to_list res) = base_2b _x R.p.`a R.p.`k ].
proof.
  have hs := small_inputs.                    (* the input is short *)
  have ha := gt0_spx_a.                       (* 0 < a ... *)
  have ha14 := le14_spx_a.                    (* ... <= 14 *)
  have hk0 := ge0_spx_k.                      (* 0 <= k *)
  have hsz : cdiv (spx_k * spx_a) 8 = md_len. (* the input holds the k a bits *)
  - by rewrite /md_len /cdiv.
  proc.                                       (* replace the procedure by its body *)

  (* the digit loop: after out digits, in_0 bytes are read, bits of them
     are not yet used, total holds the bytes read (mod 2^32), and the out
     digits written are the closed-form digits of the specification *)
  while (0 <= out <= spx_k /\ to_list input = _x
      /\ W64.to_uint in_0 = cdiv (out * spx_a) 8
      /\ W32.to_uint bits = 8 * cdiv (out * spx_a) 8 - out * spx_a
      /\ W32.to_uint total = be_int (take (cdiv (out * spx_a) 8) _x) %% 2 ^ 32
      /\ (forall k, 0 <= k < out => W32.to_uint baseb.[k] = digit _x spx_a k)).

  (* while: code in the digit loop *)
  - wp.

    (* the byte loop: read bytes until b bits are buffered *)
    while (0 <= out < spx_k /\ to_list input = _x
        /\ cdiv (out * spx_a) 8 <= W64.to_uint in_0 <= cdiv ((out + 1) * spx_a) 8
        /\ W32.to_uint bits = 8 * W64.to_uint in_0 - out * spx_a
        /\ W32.to_uint total = be_int (take (W64.to_uint in_0) _x) %% 2 ^ 32
        /\ (forall k, 0 <= k < out => W32.to_uint baseb.[k] = digit _x spx_a k)).

    (* while: code in the byte loop *)
    - auto.                                                           (* one more byte *)
      move=> &hr [[#] ho0 hoN hx hin0 hin1 hbits htot hk hb].         (* the invariant, and bits < b *)
      have hsx : size _x = md_len.                                    (* the input has md_len bytes *)
      - by rewrite -hx Array_md_len.size_to_list.
      move: hb.
      rewrite W32.ultE W32.of_uintK (modz_small spx_a) 1:/# /= => hb. (* bits < b, as integers *)
      have hlt : W64.to_uint in_0{hr} < cdiv ((out{hr} + 1) * spx_a) 8.
      - by rewrite /cdiv /#.                                          (* the byte still belongs to this digit ... *)
      have hcn : cdiv ((out{hr} + 1) * spx_a) 8 <= md_len.
      - rewrite -hsz /cdiv.                                           (* ... and is inside the input *)
        by apply leq_div2r => /#.
      have hi1 : W64.to_uint (in_0{hr} + W64.one) = W64.to_uint in_0{hr} + 1.
      - by rewrite W64.to_uintD_small /= /#.                          (* in_0 + 1 does not wrap around *)
      have hb8 : W32.to_uint (bits{hr} + W32.of_int 8) = W32.to_uint bits{hr} + 8.
      - by rewrite W32.to_uintD_small /= /#.                          (* bits + 8 does not wrap around *)
      have hget : nth W8.zero _x (W64.to_uint in_0{hr}) = input{hr}.[W64.to_uint in_0{hr}].
      - have := W64.to_uint_cmp in_0{hr}.                             (* the byte read is byte in_0 of _x *)
        move=> hc.
        rewrite -hx (nth_change_dfl witness) 1:Array_md_len.size_to_list 1:/#.
        by rewrite Array_md_len.get_to_list.
      rewrite ho0 hoN hx hi1 hb8 to_uint_acc8 htot -hget (be_int_take_succ _x) 1:/# /=. (* total * 256 + byte *)
      split.
      - by smt().                                                     (* the bytes read stay in range *)
      - split.
        - by smt().                                                   (* bits grows by 8 *)
        - split.
          - by rewrite -modzDml modzMml modzDml mulzC.                (* mod 2^32 before or after the byte *)
          - exact hk.                                                 (* the digits are unchanged *)

    (* while: code before the byte loop, and the digit after it *)
    - skip.
      move=> &hr [[#] ho0 hoN0 hx hin hbits htot hk] hoN.             (* the digit invariant, out < N *)
      have hmono : cdiv (out{hr} * spx_a) 8 <= cdiv ((out{hr} + 1) * spx_a) 8.
      - rewrite /cdiv.                                                (* the bytes needed grow with the digits *)
        by apply leq_div2r => /#.
      split.
      - rewrite ho0 hoN hx hin hbits htot hmono /=.                   (* entering the byte loop *)
        exact hk.
      - move=> b1 i1 t1 hb [#] _ _ hx' hi0 hi1 hb1 ht1 _ /=.          (* leaving it: bits >= b *)
        move: hb.
        rewrite W32.ultE W32.of_uintK (modz_small spx_a) 1:/# /= => hb.
        have hi : W64.to_uint i1 = cdiv ((out{hr} + 1) * spx_a) 8.    (* exactly the bytes of the digit are read *)
        - move: hi1 hb.
          by rewrite hb1 /cdiv /#.
        have hbs : W32.to_uint (b1 - W32.of_int spx_a) = W32.to_uint b1 - spx_a.
        - by rewrite W32.to_uintB 1:W32.uleE W32.of_uintK (modz_small spx_a) 1:/# /= /#. (* bits - b does not wrap around *)
        have hsb : 0 <= W32.to_uint (b1 - W32.of_int spx_a) < 8.
        - by rewrite hbs hb1 hi /cdiv /#.                             (* fewer than 8 bits are left over *)
        have hdig := digit_word t1 (b1 - W32.of_int spx_a) spx_a _ _. (* the digit written: total / 2^(bits - b) mod 2^b *)
        - by smt().
        - by smt().
        move: hdig => /= hdig.
        rewrite /spx_t pow2E 1:/#.                                    (* the mask is 2^a - 1 *)
        rewrite hx ht1 hbs hb1 /=.
        split.
        - by smt().                                                   (* out + 1 <= N *)
        - rewrite hi /=.
          split.
          - by ring.                                                  (* bits for out + 1 digits *)
          - move=> k hk1.                                             (* digit k ... *)
            rewrite Array_spx_k.get_setE 1:/#.
            case: (k = out{hr}) => hko.

            (* ... the one just written *)
            - rewrite hdig ht1 hbs hb1 hi hko /FIPS205_Encoding_Props.digit /=.
              rewrite (_ : 8 * cdiv ((out{hr} + 1) * spx_a) 8 - out{hr} * spx_a - spx_a = 8 * cdiv ((out{hr} + 1) * spx_a) 8 - (out{hr} + 1) * spx_a).
              - by ring.                                              (* the same shift on both sides *)
              - rewrite (_ : 4294967296 = 2 ^ 32) // mod32_window //. (* the 32-bit cut keeps the window *)
                - by smt().
                - by smt().
                - rewrite /cdiv.                                      (* the window ends below bit 32 *)
                  by smt().

            (* ... an earlier one *)
            - by rewrite hk 1:/#.

  (* while: code before the digit loop, and the specification *)
  - auto.
    move=> &hr hx /=.
    split.
    - rewrite hx /cdiv /= /be_int take0 /=.                (* no digit yet: nothing read *)
      by smt().
    - move=> bb b0 i0 o0 t0 hstop [#] ho0 hoN _ _ _ _ hdk. (* at the exit, out = N *)
      have hsx : size _x = md_len.
      - by rewrite -hx Array_md_len.size_to_list.
      rewrite (_ : R.p.`a = spx_a) // (_ : R.p.`k = spx_k) // (base_2bE _x spx_a spx_k) //. (* base_2b as its N closed-form digits ... *)
      - by rewrite hsx hsz.                                (* ... as the input holds them *)
      - apply (eq_from_nth 0).                             (* compare digit by digit *)
        - by rewrite size_map Array_spx_k.size_to_list size_mkseq.
        - move=> j.
          rewrite size_map Array_spx_k.size_to_list => hj. (* digit j *)
          rewrite (nth_map W32.zero) 1:Array_spx_k.size_to_list 1:/#.
          rewrite nth_mkseq 1:/# /= nth_mkseq 1:/# /=.
          by rewrite hdk /#.                               (* the invariant at out = N *)
qed.

(* (SHA2-192/256) Completeness: baseb_fors____base_b always terminates, with
   the result of the specification (total correctness:
   base_2b_fors_terminates and base_2b_fors_correct together). *)
lemma base_2b_fors_complete (_x : bytes) :
  phoare [ M.baseb_fors____base_b :
       to_list input = _x
    ==>
       map W32.to_uint (to_list res) = base_2b _x R.p.`a R.p.`k ] = 1%r.
proof.
  by conseq base_2b_fors_terminates (base_2b_fors_correct _x).
qed.

(* ------------------------------------------------------------------ *)
(* Algorithms 7 and 8, lines 1 to 7: the len base-w digits that Algorithms 7
   and 8 sign: those of the message, then those of the shifted checksum
   (lines 1 to 7). The implementation computes them in __chain_lengths, from
   base_2b and __csum. *)

(* (SHA2-192/256) Termination: __csum always terminates. A supporting lemma
   only: no specification function. *)
lemma csum_terminates : islossless M.__csum.
proof.
  proc. (* replace M.__csum by its body *)
  wp.

  while (true) (spx_len1 - i). (* the checksum loop over the len_1 message digits *)

  (* while: code in the checksum loop *)
  - move=> z. auto.
    move=> &hr [_ <-] /=. exact lt_incr. (* i grows by one, so the variant shrinks *)

  (* while: code before the checksum loop *)
  - auto. move=> _ _ i0.
    exact lt_stop. (* the checksum loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Correctness: if __csum terminates, its result is the checksum of
   the len_1 digits, shifted left by 4 bits (Algorithm 7, line 6). A
   supporting lemma only: the checksum has no specification function of
   its own.

   Implementation: M.__csum (Jasmin).
   Specification:  none: csum_spec (EncodingProps) is the checksum of Algorithm 7, line 6. *)
lemma csum_correct (_d : int list) :
  hoare [ M.__csum :
       map W32.to_uint (to_list msg) = _d
    /\ (forall i, 0 <= i < spx_len1 => 0 <= nth 0 _d i < 16)
    ==>
       W32.to_uint res = 16 * csum_spec _d spx_len1 ].
proof.
  have hs := small_inputs.    (* n is at most 32 ... *)
  have hl1s : spx_len1 <= 64. (* ... so len_1 is at most 64 *)
  - by rewrite /spx_len1 /#.
  have hl1 := ge0_spx_len1.
  proc.                       (* replace M.__csum by its body *)
  wp.

  (* the checksum loop: csum = 15 (len_1 - i) + the spec's partial sum, which
     lies in [0, 15 i], so the subtractions do not wrap around *)
  while (0 <= i <= spx_len1 /\ map W32.to_uint (to_list msg) = _d
      /\ (forall i, 0 <= i < spx_len1 => 0 <= nth 0 _d i < 16)
      /\ 0 <= csum_spec _d i <= 15 * i
      /\ W32.to_uint csum = 15 * (spx_len1 - i) + csum_spec _d i).

  (* while: code in the checksum loop *)
  - auto.                                                    (* one subtraction *)
    move=> &hr [#] hi0 hi1 hd hr hs0 hs1 hc hlt /=.          (* the invariant, i < len_1 *)
    have hdi : W32.to_uint msg{hr}.[i{hr}] = nth 0 _d i{hr}. (* the word subtracted is digit i *)
    - rewrite -hd (nth_map W32.zero) 1:Array_spx_len1.size_to_list 1:/#.
      by rewrite (nth_change_dfl witness) 1:Array_spx_len1.size_to_list 1:/# Array_spx_len1.get_to_list.
    have hri := hr i{hr} _.                                  (* digit i is below 16 *)
    - by done.
    rewrite hd /= csum_specS 1:/#.                           (* the spec's sum gains 15 - digit i *)
    rewrite W32.to_uintB 1:W32.uleE 1:/# hdi hc.             (* csum - digit does not wrap around *)
    by smt().

  (* while: code before the checksum loop, and the shift after it *)
  - auto.
    move=> &hr [hd hr] /=.
    split.
    - rewrite hd /csum_spec range_geq //= W32.of_uintK modz_small 1:/#. (* csum = 15 len_1, empty sum *)
      by smt().
    - move=> c i hstop [#] hi0 hi1 _ _ hs0 hs1 hc.                      (* at the exit, i = len_1 *)
      rewrite W32.shl_shlw // W32.to_uint_shl //= hc.                   (* the shift by 4 multiplies by 16 ... *)
      rewrite (_ : i = spx_len1) 1:/#.
      rewrite modz_small.
      - by smt().                                                       (* ... below 2^32 *)
      - by ring.
qed.

(* (SHA2-192/256) Termination: __chain_lengths always terminates. *)
lemma wots_digits_terminates : islossless M.__chain_lengths.
proof.
  proc.                                  (* replace M.__chain_lengths by its body *)
  wp. call base_2b_wots_csum_terminates. (* ENCODING: base_2b of the checksum always terminates *)

  while (true) (inc - k). (* the byte loop over the checksum bytes *)

  (* while: code in the byte loop *)
  - move=> z. auto.
    move=> &hr [_ <-] /=. exact lt_incr. (* k grows by one, so the variant shrinks *)

  (* while: code before the byte loop *)
  - wp. call csum_terminates.             (* ENCODING: __csum always terminates *)
    wp. call base_2b_wots_msg_terminates. (* ENCODING: base_2b of the message always terminates *)
    auto. move=> _ _ k0.
    exact lt_stop.                        (* the byte loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Correctness: if __chain_lengths terminates, its result is
   the one of the specification (partial correctness).

   Implementation: M.__chain_lengths (Jasmin).
   Specification:  wots_digits (FIPS205_WOTS). *)
lemma wots_digits_correct (_msg : bytes) :
  hoare [ M.__chain_lengths :
       to_list msg = _msg
    ==>
       map W32.to_uint (to_list res) = wots_digits R.p _msg ].
proof.
  have hn := ge0_spx_n.            (* n is nonnegative *)
  have hl1 : spx_len1 = 2 * spx_n. (* len_1 = 2 n *)
  - by rewrite /spx_len1 /#.
  proc.                            (* replace M.__chain_lengths by its body *)

  (* first the message digits: aux is base_2b(M, 4, len_1), copied into
     lengths[0 .. len_1) *)
  seq 3 : (to_list msg = _msg
        /\ map W32.to_uint (to_list aux) = base_2b _msg 4 spx_len1
        /\ (forall i, 0 <= i < spx_len1 => lengths.[i] = aux.[i])).
  - wp.
    ecall (base_2b_wots_msg_correct _msg).        (* ENCODING: base_2b of the message *)
    auto.                                         (* the code before the call *)
    move=> &hr hx /=.                             (* hx: msg is the message *)
    split.                                        (* its precondition, then its result *)
    - done.                                       (* its precondition: msg is the message *)
    - move=> _ r hr.                              (* r: the digits it returns *)
      rewrite p_lgw len1E in hr.
      rewrite hx hr /=.
      move=> i hi.                                (* position i of lengths ... *)
      by rewrite Array_spx_len.initiE 1:/# /= hi. (* ... is digit i *)

  (* then the checksum *)
  - seq 1 : (#pre /\ W32.to_uint csum = 16 * csum_spec (base_2b _msg 4 spx_len1) spx_len1).
    - ecall (csum_correct (base_2b _msg 4 spx_len1)). (* ENCODING: __csum *)
      skip.                                           (* nothing before the call *)
      move=> &hr [#] hx hd hla /=.                    (* the state after base_2b *)
      have hsx : size _msg = spx_n.                   (* the message has n bytes *)
      - by rewrite -hx Array_spx_n.size_to_list.
      have -> : Array_spx_len1.init (fun i => lengths{hr}.[0 + i]) = aux{hr}. (* its argument is aux *)
      - apply Array_spx_len1.tP => i hi.              (* element by element *)
        by rewrite Array_spx_len1.initiE 1:// /= hla.
      rewrite hx hd /=.                               (* the message and its digits *)
      split.                                          (* its precondition, then its result *)
      - move=> i hi.                                  (* the digits are below 16 *)
        apply (base_2b_range _msg 4 spx_len1 i).
        - done.
        - done.
        - by rewrite hsx /cdiv /#.
      - move=> _ c hc.
        by split.

    - (* then the checksum as two big-endian bytes: byte 1 - j is csum / 256^j
         for the k bytes written *)
      seq 3 : (#pre /\ to_list csum_basew = toByte (W32.to_uint csum) 2).
      - while (#pre /\ inc = 2 /\ 0 <= k <= 2
            /\ (forall j, 0 <= j < k => csum_basew.[1 - j] = W8.of_int (W32.to_uint csum %/ 256 ^ j))).

        (* while: code in the byte loop *)
        - auto.                                                         (* one byte *)
          move=> &hr [#] hx hd hla hc hinc hk0 hk2 hj hk /=.            (* the invariant, k < 2 *)
          have hbyte : truncateu8 ((csum{hr} `>>` W8.of_int (k{hr} * 8)) `&` W32.of_int 255)
                       = W8.of_int (W32.to_uint csum{hr} %/ 256 ^ k{hr}). (* the byte stored is csum / 256^k *)
          - rewrite W32.shr_shrw 1:/# (_ : 255 = 2 ^ 8 - 1) // W32.and_mod //. (* the mask is a mod 2^8 *)
            rewrite /W4u8.truncateu8 W32.of_uintK W32.to_uint_shr 1:/#. (* the truncation and the shift as integers *)
            rewrite (modz_small (W32.to_uint csum{hr} %/ 2 ^ (k{hr} * 8) %% W8.modulus) W32.modulus). (* drop the outer mod 2^32 *)
            - by smt(modz_ge0 ltz_pmod).                                (* the byte is below 2^32 *)
            - by rewrite W8.of_int_mod mulzC exprM.                     (* 2^(8k) = 256^k *)
          rewrite hx hd hc hinc /=.                                     (* the state after this byte *)
          split.                                                        (* the invariant again *)
          - exact hla.
          - split.
            - by smt().                                                 (* k + 1 <= 2 *)
            - move=> j hj1.                                             (* byte 1 - j ... *)
              rewrite Array2.get_setE 1:/#.
              case: (1 - j = 1 - k{hr}) => hjk.
              - by rewrite hbyte -hc (_ : j = k{hr}) 1:/#.              (* ... the one just stored *)
              - by rewrite hj 1:/# hc.                                  (* ... an earlier one *)

        (* while: code before the byte loop *)
        - auto.
          move=> &hr [#] hx hd hla hc /=.        (* the state before the byte loop *)
          rewrite hx hd hc /=.                   (* the message, digits and checksum *)
          split.                                 (* the invariant at entry, then the loop exit *)
          - split.                               (* the invariant at entry *)
            - exact hla.
            - by smt().                          (* no byte yet *)
          - move=> bw k0 hstop [#] _ hk0 hk2 hj. (* at the exit, k = 2 *)
            split.
            - exact hla.
            - rewrite toByteE // /be_bytes /mkseq -iotaredE /= /to_list /mkseq -iotaredE /=. (* toByte(csum, 2) *)
              split.
              - by rewrite (hj 1) 1:/# expr1.    (* byte 0: csum / 256 *)
              - by rewrite (hj 0) 1:/# expr0.    (* byte 1: csum *)

      (* then the checksum digits, copied into lengths[len_1 .. len) *)
      - wp.
        ecall (base_2b_wots_csum_correct (toByte (16 * csum_spec (base_2b _msg 4 spx_len1) spx_len1) 2)). (* ENCODING: base_2b of the checksum *)
        auto.                                                       (* the code before the call *)
        move=> &hr [#] hx hd hla hc hb /=.                          (* the state after the checksum bytes *)
        split.                                                      (* its precondition, then its result *)
        - by rewrite hb hc.                                         (* its precondition: the checksum bytes *)
        - move=> _ r hr.                                            (* r: the three checksum digits *)
          rewrite p_lgw len2E in hr.
          rewrite /wots_digits p_lgw len1E len2E /w p_lgw /cdiv /=. (* the spec: message digits, then checksum digits *)
          rewrite -/(csum_spec (base_2b _msg 4 spx_len1) spx_len1).
          rewrite mulzC -hr -hd -map_cat.                           (* both as the words of aux ++ r *)
          congr.
          apply (eq_from_nth W32.zero).                             (* compare word by word *)
          - by rewrite size_cat !size_to_list /#.
          - move=> j.
            rewrite size_to_list => hj.                             (* word j *)
            rewrite /to_list nth_mkseq 1:/# /= Array_spx_len.initiE 1:/# /= nth_cat size_mkseq.
            case: (j < spx_len1) => hjl.

            (* a message digit: aux[j] *)
            - rewrite ifF 1:/# ifT 1:/# nth_mkseq 1:/# /=.
              by rewrite hla /#.

            (* a checksum digit: r[j - len_1] *)
            - rewrite ifT 1:/# ifF 1:/# nth_mkseq 1:/#.
              by done.
qed.

(* (SHA2-192/256) Completeness: __chain_lengths always terminates, with the
   result of the specification (total correctness: wots_digits_terminates and
   wots_digits_correct together). *)
lemma wots_digits_complete (_msg : bytes) :
  phoare [ M.__chain_lengths :
       to_list msg = _msg
    ==>
       map W32.to_uint (to_list res) = wots_digits R.p _msg ] = 1%r.
proof.
  by conseq wots_digits_terminates (wots_digits_correct _msg).
qed.

end EncodingSha2lT.
