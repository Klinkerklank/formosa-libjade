(* InternalT.ec: the functional correctness of the internal SLH-DSA
   functions (FIPS 205 Algorithms 18 to 20).

   The context and message are read from memory; ctx_msg is the message
   M' = toByte(0, 1) || toByte(|ctx|, 1) || ctx || M of Algorithms 22 and
   24 (FIPS205_External.pure_message).

   Every specification function f gets three lemmas about the Jasmin
   procedure that implements it:
     f_terminates : the procedure is lossless (it always terminates);
     f_correct    : a hoare judgment: if it terminates, the result is f's;
     f_complete   : a phoare judgment = 1: it terminates with f's result.
   f_complete follows from the other two (conseq f_terminates f_correct).

   The specification is FIPS 205 as FIPS205_Internal.ec.
   The implementation is src/slhdsa/avx2/sct/common/spx/spx_{shake,sha2}.jinc.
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
require import FIPS205_External FIPS205_Encoding_Props FIPS205_Address_Props.
require import SlhdsaRepr SlhdsaSupport.
require BaseShakeT BaseSha2sT BaseSha2lT AdrsT MiscT HashT XmssT ForsT HtT.

(* The external functions (Algorithms 21 to 25) are not in the model: the
   extraction stops at the internal entry points, as for ML-DSA, because the
   exported functions only add the misspeculation-flag initialisation, the
   context length check (|ctx| <= 255) and, for keygen and randomized
   signing, the randomness from the system. The internal procedures already
   take ctx and M: slh_sign_internal_correct is Algorithm 22 (slh_sign) for
   the given addrnd, and slh_verify_internal_correct is Algorithm 24
   (slh_verify), both on pure_message ctx M (ctx_msg). HashSLH-DSA
   (Algorithms 23 and 25) is not implemented. *)

(* ==================================================================== *)
(* Internal, for the SHAKE parameter sets (SLH-DSA-SHAKE-128s/f, -192s/f,
   -256s/f). *)
abstract theory InternalShakeT.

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

(* The procedures of the layers below, in this same model M. *)
clone AdrsT.AdrsShakeT as Adrs with theory B <- B. (* ADRS procedures *)
clone MiscT.MiscShakeT as Misc with theory B <- B. (* Miscellaneous procedures *)
clone HashT.HashShakeT as Hash with theory B <- B. (* tweakable hash procedures *)
clone XmssT.XmssShakeT as Xmss with theory B <- B. (* XMSS procedures *)
clone ForsT.ForsShakeT as Fors with theory B <- B. (* FORS procedures *)
clone HtT.HtShakeT     as Ht   with theory B <- B. (* HT procedures *)
(* ------------------------------------------------------------------ *)
(* Algorithms 19 and 20: the tree and leaf indices of Algorithms 19 and 20
   (lines 7 to 10 resp. 10 to 13): toInt of their digest bytes, reduced mod
   2^(h - h/d) resp. 2^(h/d). *)

(* (SHAKE) Termination: __indices_to_regs always terminates. *)
lemma split_digest_terminates : islossless M.__indices_to_regs.
proof.
  proc. (* replace M.__indices_to_regs by its body *)
  wp.

  while (true) (idx_leaf_len - i). (* loop over the idx_leaf bytes *)

  (* while: code in the idx_leaf loop *)
  - auto. move=> &hr [_ <-]. exact lt_incr. (* the variant idx_leaf_len - i shrinks *)

  (* while: code before the idx_leaf loop *)
  - auto.

    while (true) (idx_tree_len - i). (* loop over the idx_tree bytes *)

    (* while: code in the idx_tree loop *)
    - auto. move=> &hr [_ <-] /=. exact lt_incr. (* the variant idx_tree_len - i shrinks *)

    (* while: code before the idx_tree loop *)
    - auto. move=> _ _ i0. split=> [|_ i1].
      - exact lt_stop. (* the idx_tree loop stops once its variant is <= 0 *)
      - exact lt_stop. (* the idx_leaf loop stops once its variant is <= 0 *)
qed.

(* The digest fields of the specification have the byte counts of the code
   and fit in the digest, h / d is h' (h = d h'), and the tree index has
   between 33 and 64 bits. *)
lemma digest_params :
     md_bytes R.p = md_len /\ tree_bytes R.p = idx_tree_len /\ leaf_bytes R.p = idx_leaf_len
  /\ R.p.`h %/ R.p.`d = spx_hp /\ 32 < spx_h - spx_hp <= 64 /\ idx_tree_len <= 8 /\ idx_leaf_len <= 2
  /\ md_len + idx_tree_len + idx_leaf_len <= spx_m /\ R.p.`h = R.p.`d * R.p.`hp.
proof.
  rewrite /md_bytes /tree_bytes /leaf_bytes /cdiv /md_len /idx_tree_len /idx_leaf_len /spx_m /spx_h /spx_hp /spx_k /spx_a. (* unfold the counts and the roles *)
  case: p_family => [|[|[|[|[|]]]]] ->. (* one goal per parameter set *)
  - by rewrite /slh_dsa_shake_128s.     (* shake128s: compute *)
  - by rewrite /slh_dsa_shake_128f.     (* shake128f: compute *)
  - by rewrite /slh_dsa_shake_192s.     (* shake192s: compute *)
  - by rewrite /slh_dsa_shake_192f.     (* shake192f: compute *)
  - by rewrite /slh_dsa_shake_256s.     (* shake256s: compute *)
  - by rewrite /slh_dsa_shake_256f.     (* shake256f: compute *)
qed.

(* The next word's top byte shifted into the low end of a word. *)
lemma shl8_or (x y : W32.t) :
  to_uint ((x `<<` W8.of_int 8) `|` (y `>>` W8.of_int 24)) = to_uint x %% 2 ^ 24 * 2 ^ 8 + to_uint y %/ 2 ^ 24.
proof.
  have /= := HtT.shr_or y x 24 _. (* shr_or with the operands swapped *)
  - done.
  rewrite W32.orwC => ->.
  by ring.
qed.

(* One step of the tree index loop: the three words, as one number below
   2^56, move up 8 bits and take the byte b at the bottom. *)
lemma tree_step (w0 w1 w2 : W32.t) (b : W8.t) :
  to_uint w0 * 2 ^ 64 + to_uint w1 * 2 ^ 32 + to_uint w2 < 2 ^ 56 =>
     to_uint ((w0 `<<` W8.of_int 8) `|` (w1 `>>` W8.of_int 24)) * 2 ^ 64
   + to_uint ((w1 `<<` W8.of_int 8) `|` (w2 `>>` W8.of_int 24)) * 2 ^ 32
   + to_uint ((w2 `<<` W8.of_int 8) `|` zeroextu32 b)
  = 256 * (to_uint w0 * 2 ^ 64 + to_uint w1 * 2 ^ 32 + to_uint w2) + to_uint b.
proof.
  move=> hX.                                      (* the three words below 2^56 *)
  rewrite !shl8_or EncodingProps.to_uint_acc8 /=. (* the three new words *)
  have [h00 h01] := W32.to_uint_cmp w0.           (* word 0 is 32 bits *)
  have [h10 h11] := W32.to_uint_cmp w1.           (* word 1 is 32 bits *)
  have [h20 h21] := W32.to_uint_cmp w2.           (* word 2 is 32 bits *)
  have [hb0 hb1] := W8.to_uint_cmp b.             (* b is 8 bits *)
  have hX' : to_uint w0 * 18446744073709551616 + to_uint w1 * 4294967296 + to_uint w2 < 72057594037927936. (* the bound as numbers *)
  - move: hX.
    by rewrite /ptr_modulus /=.
  have hw0 : to_uint w0 = 0.                      (* so word 0 is 0 ... *)
  - by smt().
  have hw1 : to_uint w1 < 16777216.               (* ... and word 1 has 24 bits *)
  - by smt().
  rewrite hw0 /= (divz_small (to_uint w1)) 1:/# (modz_small (to_uint w1)) 1:/# /=. (* word 0 and the top of word 1 vanish *)
  have e2 : to_uint w2 = to_uint w2 %/ 16777216 * 16777216 + to_uint w2 %% 16777216. (* word 2 split at bit 24 *)
  - by smt(divz_eq).
  have -> : (to_uint w2 * 256 + to_uint b) %% 4294967296 = to_uint w2 %% 16777216 * 256 + to_uint b. (* the new word 2 ... *)
  - have -> : to_uint w2 * 256 + to_uint b = to_uint w2 %/ 16777216 * 4294967296 + (to_uint w2 %% 16777216 * 256 + to_uint b). (* ... is its low 24 bits and b *)
    - rewrite {1}e2.
      by ring.
    have hb : to_uint b < 256.                    (* b is below 256 *)
    - by move: hb1 => /=.
    rewrite modzMDl modz_small => /#.             (* no carry out *)
  smt().                                          (* the rest is arithmetic *)
qed.

(* (SHAKE) Correctness: if __indices_to_regs terminates, its result is the
   one of the specification (partial correctness).

   Implementation: M.__indices_to_regs (Jasmin).
   Specification:  split_digest (FIPS205_Internal). *)
lemma split_digest_correct (_dg : bytes) :
  hoare [ M.__indices_to_regs :
       to_list tmp_idx_tree = slice _dg (md_bytes R.p) (md_bytes R.p + tree_bytes R.p)
    /\ to_list tmp_idx_leaf = slice _dg (md_bytes R.p + tree_bytes R.p)
                                 (md_bytes R.p + tree_bytes R.p + leaf_bytes R.p)
    ==>
       tree_of res.`1 = (split_digest R.p _dg).`2
    /\ to_uint res.`2 = (split_digest R.p _dg).`3 ].
proof.
  have [hmd [htb [hlb [hhd [hk [htl hll]]]]]] := digest_params.   (* the digest fields and the parameters *)
  proc.                                                           (* replace the procedure by its body *)
  seq 6 : (to_list tmp_idx_tree = slice _dg (md_bytes p) (md_bytes p + tree_bytes p)
      /\ to_list tmp_idx_leaf = slice _dg (md_bytes p + tree_bytes p) (md_bytes p + tree_bytes p + leaf_bytes p)
      /\ tree_of idx_tree = be_int (to_list tmp_idx_tree)
      /\ be_int (to_list tmp_idx_tree) < 2 ^ (8 * idx_tree_len)). (* the tree bytes as one number *)
  - while (0 <= i <= idx_tree_len
      /\ to_list tmp_idx_tree = slice _dg (md_bytes p) (md_bytes p + tree_bytes p)
      /\ to_list tmp_idx_leaf = slice _dg (md_bytes p + tree_bytes p) (md_bytes p + tree_bytes p + leaf_bytes p)
      /\ tree_of idx_tree = be_int (take i (to_list tmp_idx_tree))
      /\ be_int (take i (to_list tmp_idx_tree)) < 2 ^ (8 * i)).   (* the first i tree bytes as one number *)

    (* while: code in the byte loop *)
    - auto => &hr [#] hi0 _ htr hlf ht hb hi /=.                       (* one byte *)
      have hs : size (to_list tmp_idx_tree{hr}) = idx_tree_len.        (* the tree bytes *)
      - by rewrite Array_idx_tree_len.size_to_list.
      rewrite be_int_take_succ 1:/#.                                   (* one more byte of the value *)
      have -> : nth W8.zero (to_list tmp_idx_tree{hr}) i{hr} = tmp_idx_tree{hr}.[i{hr}]. (* byte i of the list *)
      - rewrite /to_list nth_mkseq // => /#.
      rewrite HtT.tree_ofE !Array3.get_setE //= tree_step.             (* the new words: tree_step *)
      - rewrite -HtT.tree_ofE ht.                                      (* the value is below 2^(8i) ... *)
        apply (StdOrder.IntOrder.ltr_le_trans (2 ^ (8 * i{hr}))) => //.
        by apply StdOrder.IntOrder.ler_weexpn2l => /#.                 (* the old value is below 2^56 *)
      - rewrite -HtT.tree_ofE ht /=.                                   (* the old value *)
        split.                                                         (* the unchanged invariant parts *)
        - by smt().
        - split.
          - by done.
          - split.
            - by done.
            - have [_ hb8] := W8.to_uint_cmp tmp_idx_tree{hr}.[i{hr}]. (* the byte is below 256 *)
              have -> : 8 * (i{hr} + 1) = 8 * i{hr} + 8.               (* 8 more bits *)
              - by ring.
              rewrite exprD_nneg 1,2:/# /=.                            (* 2^(8i + 8) *)
              move: hb8 => /= hb8.                                     (* as a number *)
              smt().                                                   (* the new bound *)

    (* while: code before the byte loop *)
    - auto => &hr [htr hlf] /=.                                          (* the loop entry *)
      split.                                                             (* zero words, no bytes *)
      - rewrite HtT.tree_ofE !Array3.get_setE //= take0 /be_int /=.
        by done.
      - move=> i0 t0 hi [#] hi0 hi1 _ _ ht hb.                           (* the loop exit *)
        have hs : size (to_list tmp_idx_tree{hr}) = idx_tree_len.        (* the tree bytes *)
        - by rewrite Array_idx_tree_len.size_to_list.
        have hie : i0 = idx_tree_len.                                    (* all bytes read *)
        - by smt().
        move: ht hb.                                                     (* the whole list *)
        by rewrite hie -hs take_size hs.
  - rcondf 1.                                                            (* h - h' is above 32 *)
    - by auto => /#.
    - rcondt 1.                                                          (* and at most 64 *)
      - by auto => /#.
      - seq 2 : (to_list tmp_idx_tree = slice _dg (md_bytes p) (md_bytes p + tree_bytes p)
            /\ to_list tmp_idx_leaf = slice _dg (md_bytes p + tree_bytes p) (md_bytes p + tree_bytes p + leaf_bytes p)
            /\ tree_of idx_tree = be_int (to_list tmp_idx_tree) %% 2 ^ (spx_h - spx_hp)). (* the tree index, masked *)
        - auto => &hr [#] htr hlf ht hb /=.                              (* the masking *)
          split.                                                         (* the byte lists are unchanged *)
          - done.
          - split.
            - done.
            - rewrite -ht !HtT.tree_ofE !Array3.get_setE //=.            (* the masked words *)
              rewrite /(`<<`) ifT 1:/# /= W32.to_uint_and_mod 1:/#.      (* the mask: 2^(h - h' - 32) - 1 *)
              have [h00 h01] := W32.to_uint_cmp idx_tree{hr}.[0].        (* word 0 is 32 bits *)
              have [h10 h11] := W32.to_uint_cmp idx_tree{hr}.[1].        (* word 1 is 32 bits *)
              have [h20 h21] := W32.to_uint_cmp idx_tree{hr}.[2].        (* word 2 is 32 bits *)
              have h64 : 2 ^ (8 * idx_tree_len) <= 18446744073709551616. (* 8 bytes are at most 64 bits *)
              - rewrite (_ : 18446744073709551616 = 2 ^ 64) 1:// StdOrder.IntOrder.ler_weexpn2l.
                - by done.
                - by smt(ge0_idx_tree_len).
              move: hb.                                                  (* the value below 2^64 *)
              rewrite -ht HtT.tree_ofE /= => hb.
              have -> : to_uint idx_tree{hr}.[0] = 0.                    (* so word 0 is 0 *)
              - move: h01 => /= /#.
              have -> : 2 ^ (spx_h - spx_hp) = 4294967296 * 2 ^ (spx_h - spx_hp - 32). (* 2^(h - h') = 2^32 2^(h - h' - 32) *)
              - rewrite (_ : 4294967296 = 2 ^ 32) 1:// -exprD_nneg 1,2:/#.
                congr.
                by ring.
              rewrite modz_mul_split //.                                 (* split the modulus *)
              - by apply StdOrder.IntOrder.expr_gt0.
              - move: h11 h21 => /= h11 h21.                             (* the word bounds as numbers *)
                rewrite divzMDl // (divz_small (to_uint idx_tree{hr}.[2])) 1:/# modzMDl. (* the high part is word 1 *)
                rewrite (modz_small (to_uint idx_tree{hr}.[2])) 1:/# /=. (* the low part is word 2 *)
                by ring.
        - wp.                                                            (* the first i leaf bytes as one number *)

          while (0 <= i <= idx_leaf_len /\ to_list tmp_idx_tree = slice _dg (md_bytes p) (md_bytes p + tree_bytes p) /\ to_list tmp_idx_leaf = slice _dg (md_bytes p + tree_bytes p) (md_bytes p + tree_bytes p + leaf_bytes p) /\ tree_of idx_tree = be_int (to_list tmp_idx_tree) %% 2 ^ (spx_h - spx_hp) /\ to_uint idx_leaf = be_int (take i (to_list tmp_idx_leaf)) /\ be_int (take i (to_list tmp_idx_leaf)) < 2 ^ (8 * i)). (* the first i leaf bytes as one number *)

          (* while: code in the byte loop *)
          - auto => &hr [#] hi0 _ htr hlf ht hl hb hi /=.               (* one byte *)
            have hs : size (to_list tmp_idx_leaf{hr}) = idx_leaf_len.   (* the leaf bytes *)
            - by rewrite Array_idx_leaf_len.size_to_list.
            rewrite EncodingProps.to_uint_acc8 be_int_take_succ 1:/#.   (* the new word, one more byte *)
            have -> : nth W8.zero (to_list tmp_idx_leaf{hr}) i{hr} = tmp_idx_leaf{hr}.[i{hr}]. (* byte i of the list *)
            - rewrite /to_list nth_mkseq // => /#.
            have [_ hb8] := W8.to_uint_cmp tmp_idx_leaf{hr}.[i{hr}].    (* the byte is below 256 *)
            move: hb8 => /= hb8.                                        (* as a number *)
            have hb16 : 2 ^ (8 * i{hr}) <= 256.                         (* at most one byte so far *)
            - rewrite (_ : 256 = 2 ^ 8) 1:// StdOrder.IntOrder.ler_weexpn2l => /#.
            have -> : 8 * (i{hr} + 1) = 8 * i{hr} + 8.                  (* 8 more bits *)
            - by ring.
            rewrite (Ring.IntID.exprD_nneg 2 (8 * i{hr}) 8) 1,2:/# /= hl. (* 2^(8i + 8) *)
            have h0 := be_int_ge0 (take i{hr} (to_list tmp_idx_leaf{hr})). (* the value is >= 0 *)
            split.                                                      (* the unchanged invariant parts *)
            - by smt().
            - split.
              - by done.
              - split.
                - by done.
                - split.
                  - by done.
                  - split.                                              (* the new bound *)
                    - have hT0 : 0 <= to_uint tmp_idx_leaf{hr}.[i{hr}]. (* the byte is >= 0 *)
                      - by smt(W8.to_uint_cmp).
                      rewrite (modz_small (be_int (take i{hr} (to_list tmp_idx_leaf{hr})) * 256 + to_uint tmp_idx_leaf{hr}.[i{hr}])). (* no wrap ... *)
                      - apply bound_abs.                                (* ... below 2^32 *)
                        split.
                        - by smt().
                        - move=> _.                                     (* below 2^16 *)
                          apply (StdOrder.IntOrder.ltr_le_trans 65536).
                          - smt().                                      (* two bytes at most *)
                          - done.
                      - by ring.
                    - by smt().

          (* while: code before the byte loop *)
          - auto => &hr [#] htr hlf ht /=.                               (* the loop entry and exit *)
            split.                                                       (* zero, no bytes *)
            - rewrite take0 /be_int /=.
              by done.
            - move=> i0 l0 hi [#] hi0 hi1 _ _ _ hl hb.                   (* the loop exit *)
              have hst : size (to_list tmp_idx_tree{hr}) = idx_tree_len. (* the tree bytes *)
              - by rewrite Array_idx_tree_len.size_to_list.
              have hsl : size (to_list tmp_idx_leaf{hr}) = idx_leaf_len. (* the leaf bytes *)
              - by rewrite Array_idx_leaf_len.size_to_list.
              have hie : i0 = idx_leaf_len.                              (* all bytes read *)
              - by smt().
              rewrite /split_digest /= -htr -hlf hhd.                    (* the specification's fields *)
              rewrite htb hlb !toInt_be_int 1,2:/# -{1}hst take_size -hsl take_size. (* toInt is be_int of the whole list *)
              split.                                                     (* the tree index *)
              - by rewrite ht /spx_h.
              - have hh0 := ge0_spx_hp.                                  (* h' >= 0 *)
                rewrite /(`<<`) ifT 1:/# /= W32.to_uint_and_mod 1:/#.    (* the mask: 2^h' - 1 *)
                by rewrite hl hie -hsl take_size.                        (* the leaf index *)
qed.

(* (SHAKE) Completeness: __indices_to_regs always terminates, with the result
   of the specification (total correctness: split_digest_terminates and
   split_digest_correct together). *)
lemma split_digest_complete (_dg : bytes) :
  phoare [ M.__indices_to_regs :
       to_list tmp_idx_tree = slice _dg (md_bytes R.p) (md_bytes R.p + tree_bytes R.p)
    /\ to_list tmp_idx_leaf = slice _dg (md_bytes R.p + tree_bytes R.p)
                                 (md_bytes R.p + tree_bytes R.p + leaf_bytes R.p)
    ==>
       tree_of res.`1 = (split_digest R.p _dg).`2
    /\ to_uint res.`2 = (split_digest R.p _dg).`3 ] = 1%r.
proof.
  by conseq split_digest_terminates (split_digest_correct _dg).
qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 18: slh_keygen_internal(SK.seed, SK.prf, PK.seed), with the
   three seeds read from keyrnd: SK = SK.seed || SK.prf || PK.seed ||
   PK.root and PK = PK.seed || PK.root, PK.root the root of the top XMSS
   tree. The procedure returns 0. *)

(* (SHAKE) Termination: slh_keygen_internal_ always terminates. *)
lemma slh_keygen_internal_terminates : islossless M.slh_keygen_internal_.
proof.
  proc.                                                 (* replace M.slh_keygen_internal_ by its body *)
  wp. call Misc.copy_nbytes_terminates.                 (* Misc: copy_nbytes always terminates *)
  wp. call Xmss.xmss_node_terminates.                   (* XMSS: xmss_node always terminates *)
  wp. call Adrs.adrs_set_layer_addr_terminates.         (* ADRS: adrs_set_layer_addr always terminates *)
  wp. call Adrs.adrs_init_terminates.                   (* ADRS: adrs_init always terminates *)
  wp. call Misc.copy_nbytes_terminates.                 (* Misc: copy_nbytes always terminates *)
  wp. call Misc.copy_nbytes_terminates.                 (* Misc: copy_nbytes always terminates *)
  wp. call Misc.copy_nbytes_terminates.                 (* Misc: copy_nbytes always terminates *)
  wp. call Misc.copy_nbytes_terminates.                 (* Misc: copy_nbytes always terminates *)
  wp. skip. move=> &hr _ r0 r1 r2 /=.                   (* xmss_node's precondition for the top node: z = h' *)
  rewrite W32.of_uintK. exact (le_modz _ _ ge0_spx_hp). (* h' mod 2^32 <= h', as h' >= 0 *)
qed.

(* (SHAKE) Correctness: if slh_keygen_internal_ terminates, its result is the
   one of the specification (partial correctness).

   Implementation: M.slh_keygen_internal_ (Jasmin).
   Specification:  slh_keygen_internal (FIPS205_Internal). *)
lemma slh_keygen_internal_correct (_sk_seed _sk_prf _pk_seed : bytes) :
  hoare [ M.slh_keygen_internal_ :
       to_list keyrnd = _sk_seed ++ _sk_prf ++ _pk_seed
    /\ size _sk_seed = R.p.`n
    /\ size _sk_prf = R.p.`n
    /\ size _pk_seed = R.p.`n
    ==>
       (to_list res.`1, to_list res.`2) = slh_keygen_internal R.p _sk_seed _sk_prf _pk_seed
    /\ res.`3 = W64.zero ].
proof.
  proc.                                                                  (* replace the procedure by its body *)
  have hn := Hash.spx_n_bounds.                                          (* 16 <= n <= 32 *)
  seq 12 : (to_list keyrnd = _sk_seed ++ _sk_prf ++ _pk_seed
      /\ size _sk_seed = spx_n /\ size _sk_prf = spx_n /\ size _pk_seed = spx_n
      /\ (forall j, 0 <= j < 3 * spx_n => sk.[j] = nth W8.zero (_sk_seed ++ _sk_prf ++ _pk_seed) j)
      /\ (forall j, 0 <= j < spx_n => pk.[j] = nth W8.zero _pk_seed j)). (* the four copies: SK.seed, SK.prf, PK.seed into SK, PK.seed into PK *)
  - wp.                                                                  (* PK.seed into PK *)
    ecall (Xmss.Wots.copy_nbytes_eq (Array_spx_n.init (fun i_0 => keyrnd.[2 * spx_n + i_0]))).
    wp.                                                                  (* PK.seed into SK *)
    ecall (Xmss.Wots.copy_nbytes_eq (Array_spx_n.init (fun i_0 => keyrnd.[2 * spx_n + i_0]))).
    wp.                                                                  (* SK.prf into SK *)
    ecall (Xmss.Wots.copy_nbytes_eq (Array_spx_n.init (fun i_0 => keyrnd.[1 * spx_n + i_0]))).
    wp.                                                                  (* SK.seed into SK *)
    ecall (Xmss.Wots.copy_nbytes_eq (Array_spx_n.init (fun i_0 => keyrnd.[0 * spx_n + i_0]))).
    auto => &hr [#] hk hs1 hs2 hs3 /=.                                   (* the copies return their source *)
    have hkb : forall j, 0 <= j < 3 * spx_n => keyrnd{hr}.[j] = nth W8.zero (_sk_seed ++ _sk_prf ++ _pk_seed) j. (* the bytes of keyrnd *)
    - move=> j hj.                                                       (* by its list *)
      rewrite -hk /to_list nth_mkseq // => /#.
    move=> r -> r0 -> r1 -> r2 ->.                                       (* the four copies *)
    rewrite /spx_n hs1 hs2 hs3 /=.                                       (* n is p.n *)
    split.                                                               (* keyrnd is unchanged *)
    - done.
    - have hn' : 16 <= p.`n <= 32.                                       (* the bounds on p.n *)
      - move: hn.
        by rewrite /spx_n.
      split.                                                             (* SK, then PK *)
      - move=> j hj.                                                     (* byte j of SK *)
        rewrite Array_sk_bytes.initiE 1:/sk_bytes 1:/spx_n 1:/# /=.
        case: (2 * p.`n <= j < 2 * p.`n + p.`n) => h2.                   (* PK.seed or below *)
        - rewrite Array_spx_n.initiE 1:/spx_n 1:/# /= hkb /spx_n 1:/#.   (* PK.seed *)
          congr.
          by ring.
        - rewrite Array_sk_bytes.initiE 1:/sk_bytes 1:/spx_n 1:/# /=.    (* below PK.seed *)
          case: (p.`n <= j < p.`n + p.`n) => h1.                         (* SK.prf or SK.seed *)
          - rewrite Array_spx_n.initiE 1:/spx_n 1:/# /= hkb /spx_n 1:/#. (* SK.prf *)
            congr.
            by ring.
          - rewrite Array_sk_bytes.initiE 1:/sk_bytes 1:/spx_n 1:/# /= ifT 1:/#. (* SK.seed *)
            by rewrite Array_spx_n.initiE 1:/spx_n 1:/# /= hkb /spx_n 1:/#. (* from keyrnd *)
      - move=> j hj.                                                     (* byte j of PK *)
        rewrite Array_spx_len1.initiE 1:/spx_len1 1:/spx_n 1:/# /= ifT 1:/#.
        rewrite Array_spx_n.initiE 1:/spx_n 1:/# /= hkb /spx_n 1:/#.     (* from keyrnd *)
        rewrite nth_cat size_cat hs1 hs2 ifF 1:/#.                       (* the PK.seed part *)
        congr.
        by ring.
  - seq 2 : (#pre /\ to_list skseed = _sk_seed /\ to_list pkseed = _pk_seed). (* the two seeds *)
    - auto => &hr [#] hk hs1 hs2 hs3 hsk hpk /=.                         (* read from SK *)
      split.                                                             (* the rest is unchanged *)
      - done.
      - split.                                                           (* the two seeds, bytewise *)
        - apply (eq_from_nth W8.zero).                                   (* SK.seed *)
          - by rewrite Array_spx_n.size_to_list hs1.                     (* n bytes *)
          - rewrite Array_spx_n.size_to_list => j hj.                    (* byte j *)
            rewrite /to_list nth_mkseq //= Array_spx_n.initiE //= hsk 1:/#. (* bytes 0 .. n of SK *)
            by rewrite -catA nth_cat hs1 ifT 1:/#.                       (* are SK.seed *)
        - apply (eq_from_nth W8.zero).                                   (* PK.seed *)
          - by rewrite Array_spx_n.size_to_list hs3.                     (* n bytes *)
          - rewrite Array_spx_n.size_to_list => j hj.                    (* byte j *)
            rewrite /to_list nth_mkseq //= Array_spx_n.initiE //= hsk 1:/#. (* bytes 2n .. 3n of SK *)
            rewrite nth_cat size_cat hs1 hs2 ifF 1:/#.                   (* are PK.seed *)
            congr.
            by ring.
    - wp.                                                                (* PK.root into PK *)
      ecall (Xmss.Wots.copy_nbytes_eq (Array_spx_n.init (fun i_0 => pkroot.[0 + i_0]))).
      wp.                                                                (* PK.root: the root of the top tree *)
      ecall (Xmss.xmss_node_correct _sk_seed _pk_seed 0 spx_hp (adrs_of adrs)).
      wp.                                                                (* layer d - 1 *)
      ecall (Adrs.adrs_set_layer_addr_correct (adrs_of adrs) (spx_d - 1)).
      wp.                                                                (* ADRS = 0 *)
      ecall (Adrs.adrs_init_correct).
      auto => &hr [#] hk hs1 hs2 hs3 hsk hpk hss hps /=.                 (* the state after the copies *)
      have hd := Ht.spx_d_bounds.                                        (* 7 <= d <= 22 *)
      have hH := Xmss.spx_hp_bounds.                                     (* 3 <= h' <= 9 *)
      move=> a0 ha0.                                                     (* ADRS = 0 *)
      split.                                                             (* d - 1 as a word *)
      - rewrite W32.of_uintK modz_small // => /#.
      - move=> a1 ha1 hA.                                                (* layer d - 1 *)
        split.                                                           (* the xmss_node arguments *)
        - rewrite hss hps Xmss.hp_w32 /spx_hp /= => /#.
        - move=> _ [rt a2] /= hrt rr ->.                                 (* the root *)
          have hroot : to_list rt = xmss_node p _sk_seed 0 p.`hp _pk_seed (setLayerAddress (toByte 0 32) (p.`d - 1)). (* is PK.root of the specification *)
          - by rewrite hrt hA ha0.
          rewrite /slh_keygen_internal /= -hroot.                        (* line 4 *)
          have hsr : size (to_list rt) = spx_n.                          (* PK.root has n bytes *)
          - by rewrite Array_spx_n.size_to_list.
          have nsn : forall (t : W8.t Array_spx_n.t) k, 0 <= k < spx_n => nth W8.zero (to_list t) k = t.[k]. (* bytes of PK.root *)
          - move=> t k hk0.
            rewrite /Array_spx_n.to_list nth_mkseq // => /#.
          split.                                                         (* SK, then PK *)
          - apply (eq_from_nth W8.zero).                                 (* SK bytewise *)
            - rewrite Array_sk_bytes.size_to_list !size_cat hs1 hs2 hs3 hsr /sk_bytes => /#. (* 4n bytes *)
            - rewrite Array_sk_bytes.size_to_list => j hj.               (* byte j *)
              have hj' : 0 <= j < 4 * spx_n.                             (* below 4n *)
              - move: hj.
                rewrite /sk_bytes => /#.
              have nsk : forall (t : W8.t Array_sk_bytes.t) k, 0 <= k < 4 * spx_n => nth W8.zero (to_list t) k = t.[k]. (* bytes of SK *)
              - move=> t k hk0.
                rewrite /Array_sk_bytes.to_list nth_mkseq // => /#.
              rewrite nth_cat !size_cat hs1 hs2 hs3 nsk 1:/# Array_sk_bytes.initiE 1:/sk_bytes 1:/# /=. (* the three seeds, then PK.root *)
              case: (3 * spx_n <= j < 3 * spx_n + spx_n) => hj3.         (* PK.root or a seed *)
              - rewrite ifF 1:/# nsn 1:/#.                               (* PK.root *)
                congr.
                by ring.
              - by rewrite ifT 1:/# hsk 1:/#.                            (* a seed *)
          - have hl1 : spx_len1 = 2 * spx_n.                             (* PK has 2n bytes *)
            - rewrite /spx_len1 => /#.
            have nl1 : forall (t : W8.t Array_spx_len1.t) k, 0 <= k < 2 * spx_n => nth W8.zero (to_list t) k = t.[k]. (* bytes of PK *)
            - move=> t k hk0.
              rewrite /Array_spx_len1.to_list nth_mkseq // => /#.
            apply (eq_from_nth W8.zero).                                 (* PK bytewise *)
            - rewrite Array_spx_len1.size_to_list size_cat hs3 hsr hl1 => /#. (* 2n bytes *)
            - rewrite Array_spx_len1.size_to_list hl1 => j hj.           (* byte j *)
              rewrite nl1 1:/# Array_spx_len1.initiE 1:/# /= nth_cat hs3. (* PK.seed, then PK.root *)
              case: (spx_n <= j < spx_n + spx_n) => hj1.                 (* PK.root or PK.seed *)
              - by rewrite ifF 1:/# Array_spx_n.initiE 1:/# /= nsn 1:/#. (* PK.root *)
              - by rewrite ifT 1:/# hpk 1:/#.                            (* PK.seed *)
qed.

(* (SHAKE) Completeness: slh_keygen_internal_ always terminates, with the
   result of the specification (total correctness:
   slh_keygen_internal_terminates and slh_keygen_internal_correct together). *)
lemma slh_keygen_internal_complete (_sk_seed _sk_prf _pk_seed : bytes) :
  phoare [ M.slh_keygen_internal_ :
       to_list keyrnd = _sk_seed ++ _sk_prf ++ _pk_seed
    /\ size _sk_seed = R.p.`n
    /\ size _sk_prf = R.p.`n
    /\ size _pk_seed = R.p.`n
    ==>
       (to_list res.`1, to_list res.`2) = slh_keygen_internal R.p _sk_seed _sk_prf _pk_seed
    /\ res.`3 = W64.zero ] = 1%r.
proof.
  by conseq slh_keygen_internal_terminates (slh_keygen_internal_correct _sk_seed _sk_prf _pk_seed).
qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 19: slh_sign_internal(M', SK, addrnd) with M' = toByte(0, 1) ||
   toByte(|ctx|, 1) || ctx || M read from memory: R || SIG_FORS || SIG_HT.
   The procedure returns 0 and leaves memory unchanged. *)

(* (SHAKE) Termination: slh_sign_internal_ always terminates. *)
lemma slh_sign_internal_terminates : islossless M.slh_sign_internal_.
proof.
  proc. wp.                                     (* replace M.slh_sign_internal_ by its body *)
  call Ht.ht_sign_terminates. wp.               (* HT: ht_sign always terminates *)
  call Fors.fors_pkFromSig_terminates. wp.      (* FORS: fors_pkfromsig always terminates *)
  call Fors.fors_sign_terminates. wp.           (* FORS: fors_sign always terminates *)
  call Adrs.adrs_set_key_pair_addr_terminates.  (* ADRS: adrs_set_key_pair_addr always terminates *)
  call Adrs.adrs_set_type_and_clear_terminates. (* ADRS: adrs_set_type_and_clear always terminates *)
  call Adrs.adrs_set_tree_addr_terminates.      (* ADRS: adrs_set_tree_addr always terminates *)
  call split_digest_terminates. wp.             (* SLH-DSA: indices_to_regs always terminates *)
  call Hash.H_msg_terminates. wp.               (* Hash: H_msg always terminates *)
  call Hash.PRF_msg_terminates. wp.             (* Hash: PRF_msg always terminates *)
  call Adrs.adrs_init_terminates. wp.           (* ADRS: adrs_init always terminates *)
  by skip.                                      (* nothing remains *)
qed.

(* The k-th n-byte part of SK (SK.seed, SK.prf, PK.seed, PK.root). *)
lemma sk_part (t : W8.t Array_sk_bytes.t) (k : int) : 0 <= k < 4 =>
  to_list (Array_spx_n.init (fun i => t.[k * spx_n + i])) = slice (to_list t) (k * spx_n) ((k + 1) * spx_n).
proof.
  move=> hk.                                        (* one of the four parts *)
  have hn := Hash.spx_n_bounds.
  apply (eq_from_nth W8.zero).                      (* bytewise *)
  - rewrite Array_spx_n.size_to_list /slice size_take 1:/# size_drop 1:/# Array_sk_bytes.size_to_list /sk_bytes => /#. (* n bytes *)
  - rewrite Array_spx_n.size_to_list => j hj.       (* byte j *)
    rewrite /slice nth_take 1,2:/# nth_drop 1,2:/#. (* is byte k n + j of SK *)
    by rewrite /Array_spx_n.to_list /Array_sk_bytes.to_list !nth_mkseq 1,2:/# /= Array_spx_n.initiE 1:/# /=. (* in both *)
qed.

(* The signature written in three parts: R, SIG_FORS, SIG_HT. *)
lemma sig_cat (s : W8.t Array_spx_sig.t) (r : W8.t Array_spx_n.t) (f : W8.t Array_fors_sig.t) (h : W8.t Array_ht_sig.t) :
  to_list (Array_spx_sig.init (fun i => if spx_n + fors_sig <= i < spx_n + fors_sig + ht_sig then h.[i - (spx_n + fors_sig)]
     else (Array_spx_sig.init (fun i => if spx_n <= i < spx_n + fors_sig then f.[i - spx_n]
     else (Array_spx_sig.init (fun i => if 0 <= i < 0 + spx_n then r.[i - 0] else s.[i])).[i])).[i]))
  = to_list r ++ to_list f ++ to_list h.
proof.
  have hn := Hash.spx_n_bounds.                                        (* 16 <= n <= 32 *)
  have hf : 0 < fors_sig.                                              (* SIG_FORS is not empty *)
  - rewrite /fors_sig.
    by smt(Fors.spx_k_bounds Fors.spx_a_bounds).
  have hh : 0 < ht_sig.                                                (* SIG_HT is not empty *)
  - rewrite /ht_sig /xmss_sig.
    by smt(Ht.spx_d_bounds Xmss.spx_hp_bounds).
  have hs : spx_sig = spx_n + fors_sig + ht_sig.                       (* the three parts fill the signature *)
  - by rewrite /spx_sig.
  apply (eq_from_nth W8.zero).                                         (* bytewise *)
  - rewrite Array_spx_sig.size_to_list !size_cat Array_spx_n.size_to_list Array_fors_sig.size_to_list Array_ht_sig.size_to_list => /#. (* the sizes *)
  - rewrite Array_spx_sig.size_to_list => j hj.                        (* byte j *)
    rewrite /Array_spx_sig.to_list nth_mkseq 1:/# /= Array_spx_sig.initiE 1:/# /=. (* of the last write *)
    rewrite nth_cat !size_cat Array_spx_n.size_to_list Array_fors_sig.size_to_list. (* SIG_HT or before *)
    case: (spx_n + fors_sig <= j < spx_n + fors_sig + ht_sig) => h2.   (* in SIG_HT or not *)
    - rewrite ifF 1:/# /Array_ht_sig.to_list nth_mkseq 1:/# => /#.     (* SIG_HT *)
    - rewrite Array_spx_sig.initiE 1:/# /=.                            (* the second write *)
      rewrite (ifT (j < spx_n + fors_sig)) 1:/# nth_cat Array_spx_n.size_to_list. (* SIG_FORS or R *)
      case: (spx_n <= j < spx_n + fors_sig) => h1.                     (* in SIG_FORS or not *)
      - rewrite ifF 1:/# /Array_fors_sig.to_list nth_mkseq 1:/# => /#. (* SIG_FORS *)
      - rewrite Array_spx_sig.initiE 1:/# /= ifT 1:/# ifT 1:/# /Array_spx_n.to_list nth_mkseq 1:/# => /#. (* R *)
qed.

(* md, the tree index bytes and the leaf index bytes are slices of the digest. *)
lemma dg_parts (d : W8.t Array_spx_m.t) :
     to_list (Array_md_len.init (fun i => d.[0 + i])) = slice (to_list d) 0 md_len
  /\ to_list (Array_idx_tree_len.init (fun i => d.[md_len + i])) = slice (to_list d) md_len (md_len + idx_tree_len)
  /\ to_list (Array_idx_leaf_len.init (fun i => d.[md_len + idx_tree_len + i])) = slice (to_list d) (md_len + idx_tree_len) (md_len + idx_tree_len + idx_leaf_len).
proof.
  have [hmd [htb [hlb [hhd [hk [htl hll]]]]]] := digest_params. (* the field sizes *)
  have h0 : 0 < md_len /\ 0 < idx_tree_len /\ 0 < idx_leaf_len. (* and are not empty *)
  - move: hmd htb hlb.
    rewrite /md_bytes /tree_bytes /leaf_bytes /cdiv.
    by smt(Fors.spx_k_bounds Fors.spx_a_bounds Xmss.spx_hp_bounds).
  have hm : size (to_list d) = spx_m.                           (* m bytes *)
  - rewrite Array_spx_m.size_to_list => /#.
  have nd : forall k, 0 <= k < spx_m => nth W8.zero (to_list d) k = d.[k]. (* bytes of the digest *)
  - move=> k hk0.
    by rewrite /Array_spx_m.to_list nth_mkseq.
  split.                                                        (* md *)
  - apply (eq_from_nth W8.zero).                                (* md: the sizes *)
    - rewrite Array_md_len.size_to_list /slice size_take 1:/# size_drop 1:/# hm => /#.
    - rewrite Array_md_len.size_to_list => j hj.                (* byte j *)
      by rewrite /slice nth_take 1,2:/# nth_drop 1,2:/# nd 1:/# /Array_md_len.to_list nth_mkseq 1:/# /= Array_md_len.initiE 1:/#. (* byte j of the digest *)
  - split.                                                      (* the tree and the leaf index *)
    - apply (eq_from_nth W8.zero).                              (* the tree index bytes: the sizes *)
      - rewrite Array_idx_tree_len.size_to_list /slice size_take 1:/# size_drop 1:/# hm => /#.
      - rewrite Array_idx_tree_len.size_to_list => j hj.        (* byte j *)
        by rewrite /slice nth_take 1,2:/# nth_drop 1,2:/# nd 1:/# /Array_idx_tree_len.to_list nth_mkseq 1:/# /= Array_idx_tree_len.initiE 1:/#. (* byte md_len + j of the digest *)
    - apply (eq_from_nth W8.zero).                              (* the leaf index bytes: the sizes *)
      - rewrite Array_idx_leaf_len.size_to_list /slice size_take 1:/# size_drop 1:/# hm => /#.
      - rewrite Array_idx_leaf_len.size_to_list => j hj.        (* byte j *)
        by rewrite /slice nth_take 1,2:/# nth_drop 1,2:/# nd 1:/# /Array_idx_leaf_len.to_list nth_mkseq 1:/# /= Array_idx_leaf_len.initiE 1:/#. (* byte md_len + idx_tree_len + j of the digest *)
qed.

(* The indices are below 2^(h - h') and 2^h'. *)
lemma split_bounds (dg : bytes) :
     0 <= (split_digest p dg).`2 < 2 ^ (p.`h - p.`hp)
  /\ 0 <= (split_digest p dg).`3 < 2 ^ p.`hp.
proof.
  have [_ [_ [_ [hhd _]]]] := digest_params.         (* h / d = h' *)
  rewrite /split_digest /= hhd /spx_hp.              (* two residues *)
  smt(modz_ge0 ltz_pmod StdOrder.IntOrder.expr_gt0). (* of positive moduli *)
qed.

(* (SHAKE) Correctness: if slh_sign_internal_ terminates, its result is the
   one of the specification (partial correctness).

   Implementation: M.slh_sign_internal_ (Jasmin).
   Specification:  slh_sign_internal (FIPS205_Internal). *)
lemma slh_sign_internal_correct (_mem : global_mem_t) (_msg _sk _addrnd : bytes) :
  hoare [ M.slh_sign_internal_ :
       Glob.mem = _mem
    /\ to_list sk = _sk
    /\ to_list addrnd = _addrnd
    /\ ctx_msg _mem ctx_ptr ctx_len msg_ptr msg_len = _msg
    /\ to_uint ctx_len <= 255
    /\ to_uint ctx_ptr + to_uint ctx_len < W64.modulus
    /\ to_uint msg_ptr + to_uint msg_len < W64.modulus
    ==>
       Glob.mem = _mem
    /\ to_list res.`1 = slh_sign_internal R.p _msg _sk (Some _addrnd)
    /\ res.`2 = W64.zero ].
proof.
  proc.                                                                (* replace the procedure by its body *)
  exists* sig_slh.                                                     (* the initial signature buffer *)
  elim* => s0.
  seq 18 : (#pre /\ adrs_of adrs = toByte 0 32 /\ to_list r = PRF_msg p (sk_prf_of p _sk) _addrnd _msg). (* ADRS = 0, then R (lines 1-3) *)
  - ecall (Hash.PRF_msg_correct (sk_prf_of p _sk) _addrnd _msg).       (* R = PRF_msg *)
    wp.                                                                (* ADRS = 0 *)
    ecall (Adrs.adrs_init_correct).
    auto => &hr [#] hs0 hg hsk ha hc1 hc2 hc3 hc4 /= a -> /=.          (* the arguments *)
    by rewrite (sk_part _ 1) // -hsk /sk_prf_of /spx_n /= hg /= hs0 hc1 hc2 hc3 hc4 ha. (* SK.prf is part 1 of SK *)
  - seq 6 : (Glob.mem = _mem /\ to_list sk = _sk /\ adrs_of adrs = toByte 0 32
        /\ sig_slh = Array_spx_sig.init (fun i => if 0 <= i < 0 + spx_n then r.[i - 0] else s0.[i])
        /\ to_list r = PRF_msg p (sk_prf_of p _sk) _addrnd _msg
        /\ to_list pkseed = pk_seed_of p _sk
        /\ to_list digest = H_msg p (to_list r) (pk_seed_of p _sk) (pk_root_of p _sk) _msg). (* R into SIG, then the digest (lines 4-5) *)
    - ecall (Hash.H_msg_correct (to_list r) (pk_seed_of p _sk) (pk_root_of p _sk) _msg). (* digest = H_msg *)
      auto => &hr [#] hs0 hg hsk ha hc1 hc2 hc3 hc4 had hr /=.         (* the arguments *)
      rewrite (sk_part _ 2) // (sk_part _ 3) // -hsk /pk_seed_of /pk_root_of /spx_n /=. (* PK.seed and PK.root are parts 2 and 3 of SK *)
      rewrite hg /= hc1 hc2 hc3 hc4 /= => d ->.                        (* the rest is unchanged *)
      by rewrite hsk had hr hs0.
    - seq 5 : (#pre /\ to_list md = (split_digest p (to_list digest)).`1
          /\ tree_of idx_tree = (split_digest p (to_list digest)).`2
          /\ to_uint idx_leaf = (split_digest p (to_list digest)).`3). (* md and the indices (lines 6-10) *)
      - ecall (split_digest_correct (to_list digest)).                 (* the indices (split_digest_correct) *)
        auto => &hr [#] hg hsk ha hs hr hps hd /=.                     (* the arguments *)
        have [hmd [htb [hlb _]]] := digest_params.                     (* the field sizes *)
        have [h1 [h2 h3]] := dg_parts digest{hr}.                      (* the fields are slices *)
        rewrite h2 h3 hmd htb hlb /=.                                  (* of the index bytes *)
        move=> [it il] /= [-> ->] /=.                                  (* the indices *)
        move: h1 => /= ->.                                             (* md *)
        split.                                                         (* the rest is unchanged *)
        - done.
        - by rewrite /split_digest /= hmd.                             (* md is the first field *)
      - wp.                                                            (* SIG_HT (line 17) *)
        ecall (Ht.ht_sign_correct (to_list pk_fors) (to_list skseed) (to_list pkseed) (tree_of idx_tree) (to_uint idx_leaf)).
        wp.                                                            (* PK_FORS (line 16) *)
        ecall (Fors.fors_pkFromSig_correct (to_list sig_fors) (to_list md) (to_list pkseed) (adrs_of adrs)).
        wp.                                                            (* SIG_FORS (line 14) *)
        ecall (Fors.fors_sign_correct (to_list md) (to_list skseed) (to_list pkseed) (adrs_of adrs)).
        wp.                                                            (* the key pair address (line 13) *)
        ecall (Adrs.adrs_set_key_pair_addr_correct (adrs_of adrs) (to_uint idx_leaf)).
        ecall (Adrs.adrs_set_type_and_clear_correct (adrs_of adrs) 3). (* FORS_TREE (line 12) *)
        ecall (Adrs.adrs_set_tree_addr_correct (adrs_of adrs) (tree_of idx_tree)). (* the tree address (line 11) *)
        auto => &hr [#] hg hsk ha hs hr hps hd hmd hit hil /=.         (* the state after the indices *)
        move=> a1 ha1 a2 ha2 a3 ha3 [sf a4] /= [hsf htop] [pf a5] /= hpf. (* the ADRS, SIG_FORS and PK_FORS *)
        have [hb1 hb2] := split_bounds (to_list digest{hr}).           (* the indices are in range *)
        split.                                                         (* for ht_sign *)
        - by rewrite hit hil.
        - move=> _ sh hht.                                             (* SIG_HT *)
          split.                                                       (* memory is unchanged *)
          - done.
          - have hss : to_list (Array_spx_n.init ("_.[_]" sk{hr})) = sk_seed_of p _sk. (* SK.seed ... *)
            - have /= -> := sk_part sk{hr} 0 _.                        (* ... is part 0 of SK *)
              - done.                                                  (* part 0 of 4 *)
              by rewrite -hsk /sk_seed_of /spx_n.
            have hpf' : to_list pf = fors_pkFromSig p (to_list sf) (to_list md{hr}) (to_list pkseed{hr}) (adrs_of a3). (* PK_FORS with the ADRS of SIG_FORS *)
            - rewrite hpf (Fors.fors_pkFromSig_top24 _ _ _ (adrs_of a4) (adrs_of a3)) ?AdrsProps.size_adrs_of //. (* __fors_sign keeps its first 24 bytes *)
              rewrite Array_md_len.size_to_list => //.                 (* md has md_len bytes *)
            rewrite hs sig_cat hht hpf' hsf hss hps hmd hit hil ha3 ha2 ha1 ha hr. (* SIG = R ++ SIG_FORS ++ SIG_HT *)
            rewrite /slh_sign_internal /=.                             (* the spec *)
            rewrite hit hil hd hr /FORS_TREE.                          (* the same digest and indices *)
            by case: (split_digest _ _).                               (* the same fields *)
qed.

(* (SHAKE) Completeness: slh_sign_internal_ always terminates, with the
   result of the specification (total correctness:
   slh_sign_internal_terminates and slh_sign_internal_correct together). *)
lemma slh_sign_internal_complete (_mem : global_mem_t) (_msg _sk _addrnd : bytes) :
  phoare [ M.slh_sign_internal_ :
       Glob.mem = _mem
    /\ to_list sk = _sk
    /\ to_list addrnd = _addrnd
    /\ ctx_msg _mem ctx_ptr ctx_len msg_ptr msg_len = _msg
    /\ to_uint ctx_len <= 255
    /\ to_uint ctx_ptr + to_uint ctx_len < W64.modulus
    /\ to_uint msg_ptr + to_uint msg_len < W64.modulus
    ==>
       Glob.mem = _mem
    /\ to_list res.`1 = slh_sign_internal R.p _msg _sk (Some _addrnd)
    /\ res.`2 = W64.zero ] = 1%r.
proof.
  by conseq slh_sign_internal_terminates (slh_sign_internal_correct _mem _msg _sk _addrnd).
qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 20: slh_verify_internal(M', SIG, PK) with M' as for signing:
   whether SIG is a valid signature of M' under PK. The procedure returns 0
   exactly when it is, and leaves memory unchanged. *)

(* (SHAKE) Termination: slh_verify_internal_ always terminates. *)
lemma slh_verify_internal_terminates : islossless M.slh_verify_internal_.
proof.
  proc.                                         (* replace M.slh_verify_internal_ by its body *)
  call Ht.ht_verify_terminates. wp.             (* HT: ht_verify always terminates *)
  call Fors.fors_pkFromSig_terminates. wp.      (* FORS: fors_pkfromsig always terminates *)
  call Adrs.adrs_set_key_pair_addr_terminates.  (* ADRS: adrs_set_key_pair_addr always terminates *)
  call Adrs.adrs_set_type_and_clear_terminates. (* ADRS: adrs_set_type_and_clear always terminates *)
  call Adrs.adrs_set_tree_addr_terminates.      (* ADRS: adrs_set_tree_addr always terminates *)
  call split_digest_terminates. wp.             (* SLH-DSA: indices_to_regs always terminates *)
  call Hash.H_msg_terminates. wp.               (* Hash: H_msg always terminates *)
  call Adrs.adrs_init_terminates. wp.           (* ADRS: adrs_init always terminates *)
  by skip.                                      (* nothing remains *)
qed.

(* The signature length: R, SIG_FORS and SIG_HT fill it. *)
lemma sig_len : spx_sig = sig_length p /\ (1 + p.`k * (1 + p.`a)) * p.`n = spx_n + fors_sig.
proof.
  have hl := Xmss.Wots.p_len.    (* len *)
  have hh : p.`h = p.`d * p.`hp. (* h = d h' *)
  - have := digest_params => //.
  rewrite /spx_sig /fors_sig /ht_sig /xmss_sig /wots_sig /sig_length -hl /spx_n /spx_k /spx_a /spx_d /spx_hp hh. (* unfold the sizes *)
  split.                         (* the same products *)
  - by ring.                     (* the signature length *)
  - by ring.                     (* R and SIG_FORS *)
qed.

(* PK.seed and PK.root are the two halves of PK. *)
lemma pk_parts (t : W8.t Array_spx_len1.t) :
     to_list (Array_spx_n.init (fun i => t.[0 * spx_n + i])) = slice (to_list t) 0 spx_n
  /\ to_list (Array_spx_n.init (fun i => t.[1 * spx_n + i])) = slice (to_list t) spx_n (2 * spx_n).
proof.
  have hn := Hash.spx_n_bounds.                 (* 16 <= n <= 32 *)
  have hl1 : spx_len1 = 2 * spx_n.              (* PK has 2n bytes *)
  - rewrite /spx_len1 => /#.
  have nt : forall k, 0 <= k < 2 * spx_n => nth W8.zero (to_list t) k = t.[k]. (* bytes of PK *)
  - move=> k hk.
    rewrite /Array_spx_len1.to_list nth_mkseq /#.
  have hs : size (to_list t) = 2 * spx_n.       (* 2n of them *)
  - rewrite Array_spx_len1.size_to_list //.
  split.                                        (* PK.seed, then PK.root *)
  - apply (eq_from_nth W8.zero).                (* PK.seed: the sizes *)
    - rewrite Array_spx_n.size_to_list /slice size_take 1:/# size_drop 1:/# hs => /#.
    - rewrite Array_spx_n.size_to_list => j hj. (* byte j *)
      by rewrite /slice nth_take 1,2:/# nth_drop 1,2:/# nt 1:/# /Array_spx_n.to_list nth_mkseq 1:/# /= Array_spx_n.initiE 1:/#. (* byte j of PK *)
  - apply (eq_from_nth W8.zero).                (* PK.root: the sizes *)
    - rewrite Array_spx_n.size_to_list /slice size_take 1:/# size_drop 1:/# hs => /#.
    - rewrite Array_spx_n.size_to_list => j hj. (* byte j *)
      by rewrite /slice nth_take 1,2:/# nth_drop 1,2:/# nt 1:/# /Array_spx_n.to_list nth_mkseq 1:/# /= Array_spx_n.initiE 1:/#. (* byte n + j of PK *)
qed.

(* R, SIG_FORS and SIG_HT are slices of the signature. *)
lemma sig_parts (s : W8.t Array_spx_sig.t) :
     to_list (Array_spx_n.init (fun i => s.[0 + i])) = slice (to_list s) 0 spx_n
  /\ to_list (Array_fors_sig.init (fun i => s.[spx_n + i])) = slice (to_list s) spx_n (spx_n + fors_sig)
  /\ to_list (Array_ht_sig.init (fun i => s.[spx_n + fors_sig + i])) = slice (to_list s) (spx_n + fors_sig) spx_sig.
proof.
  have hn := Hash.spx_n_bounds.                      (* 16 <= n <= 32 *)
  have hf : 0 < fors_sig.                            (* SIG_FORS is not empty *)
  - rewrite /fors_sig.
    by smt(Fors.spx_k_bounds Fors.spx_a_bounds).
  have hh : 0 < ht_sig.                              (* SIG_HT is not empty *)
  - rewrite /ht_sig /xmss_sig.
    by smt(Ht.spx_d_bounds Xmss.spx_hp_bounds).
  have hss : spx_sig = spx_n + fors_sig + ht_sig.    (* the three parts fill the signature *)
  - by rewrite /spx_sig.
  have nt : forall k, 0 <= k < spx_sig => nth W8.zero (to_list s) k = s.[k]. (* bytes of the signature *)
  - move=> k hk.
    rewrite /Array_spx_sig.to_list nth_mkseq //.
  have hs : size (to_list s) = spx_sig.              (* the size *)
  - rewrite Array_spx_sig.size_to_list //.
  split.                                             (* R *)
  - apply (eq_from_nth W8.zero).                     (* R: the sizes *)
    - rewrite Array_spx_n.size_to_list /slice size_take 1:/# size_drop 1:/# hs => /#.
    - rewrite Array_spx_n.size_to_list => j hj.      (* byte j *)
      by rewrite /slice nth_take 1,2:/# nth_drop 1,2:/# nt 1:/# /Array_spx_n.to_list nth_mkseq 1:/# /= Array_spx_n.initiE 1:/#. (* byte j of the signature *)
  - split.                                           (* SIG_FORS and SIG_HT *)
    - apply (eq_from_nth W8.zero).                   (* SIG_FORS: the sizes *)
      - rewrite Array_fors_sig.size_to_list /slice size_take 1:/# size_drop 1:/# hs => /#.
      - rewrite Array_fors_sig.size_to_list => j hj. (* byte j *)
        by rewrite /slice nth_take 1,2:/# nth_drop 1,2:/# nt 1:/# /Array_fors_sig.to_list nth_mkseq 1:/# /= Array_fors_sig.initiE 1:/#. (* byte n + j of the signature *)
    - apply (eq_from_nth W8.zero).                   (* SIG_HT: the sizes *)
      - rewrite Array_ht_sig.size_to_list /slice size_take 1:/# size_drop 1:/# hs => /#.
      - rewrite Array_ht_sig.size_to_list => j hj.   (* byte j *)
        by rewrite /slice nth_take 1,2:/# nth_drop 1,2:/# nt 1:/# /Array_ht_sig.to_list nth_mkseq 1:/# /= Array_ht_sig.initiE 1:/#. (* byte n + fors_sig + j of the signature *)
qed.

(* (SHAKE) Correctness: if slh_verify_internal_ terminates, its result is the
   one of the specification (partial correctness).

   Implementation: M.slh_verify_internal_ (Jasmin).
   Specification:  slh_verify_internal (FIPS205_Internal). *)
lemma slh_verify_internal_correct (_mem : global_mem_t) (_msg _sig _pk : bytes) :
  hoare [ M.slh_verify_internal_ :
       Glob.mem = _mem
    /\ to_list sig_slh = _sig
    /\ to_list pk = _pk
    /\ ctx_msg _mem ctx_ptr ctx_len msg_ptr msg_len = _msg
    /\ to_uint ctx_len <= 255
    /\ to_uint ctx_ptr + to_uint ctx_len < W64.modulus
    /\ to_uint msg_ptr + to_uint msg_len < W64.modulus
    ==>
       Glob.mem = _mem
    /\ (res = W64.zero) = slh_verify_internal R.p _msg _sig _pk ].
proof.
  proc.                                                              (* replace the procedure by its body *)
  seq 16 : (Glob.mem = _mem /\ to_list sig_slh = _sig /\ to_list pk = _pk /\ adrs_of adrs = toByte 0 32
      /\ to_list pkseed = slice _pk 0 spx_n /\ to_list pkroot = slice _pk spx_n (2 * spx_n)
      /\ to_list digest = H_msg p (slice _sig 0 spx_n) (slice _pk 0 spx_n) (slice _pk spx_n (2 * spx_n)) _msg). (* ADRS = 0, PK, R and the digest (lines 4-8) *)
  - ecall (Hash.H_msg_correct (slice _sig 0 spx_n) (slice _pk 0 spx_n) (slice _pk spx_n (2 * spx_n)) _msg). (* digest = H_msg *)
    wp.                                                              (* ADRS = 0 *)
    ecall (Adrs.adrs_init_correct).
    auto => &hr [#] hg hs hp hc1 hc2 hc3 hc4 /= a -> /=.             (* the arguments *)
    have [hp0 hp1] := pk_parts pk{hr}.                               (* PK.seed and PK.root *)
    have [hr0 _] := sig_parts sig_slh{hr}.                           (* R *)
    move: hp0 hp1 hr0 => /= -> -> ->.                                (* are slices *)
    by rewrite hs hp hg /= hc1 hc2 hc3 hc4.                          (* of SIG and PK *)
  - seq 5 : (#pre /\ to_list md = (split_digest p (to_list digest)).`1
        /\ tree_of idx_tree = (split_digest p (to_list digest)).`2
        /\ to_uint idx_leaf = (split_digest p (to_list digest)).`3). (* md and the indices (lines 9-13) *)
    - ecall (split_digest_correct (to_list digest)).                 (* the indices (split_digest_correct) *)
      auto => &hr [#] hg hs hp ha hps hpr hd /=.                     (* the arguments *)
      have [hmd [htb [hlb _]]] := digest_params.                     (* the field sizes *)
      have [h1 [h2 h3]] := dg_parts digest{hr}.                      (* the fields are slices *)
      rewrite h2 h3 hmd htb hlb /=.                                  (* of the index bytes *)
      move=> [it il] /= [-> ->] /=.                                  (* the indices *)
      move: h1 => /= ->.                                             (* md *)
      split.                                                         (* the rest is unchanged *)
      - done.
      - by rewrite /split_digest /= hmd.                             (* md is the first field *)
    - ecall (Ht.ht_verify_correct (to_list pk_fors) (slice _sig (spx_n + fors_sig) spx_sig) (to_list pkseed) (tree_of idx_tree) (to_uint idx_leaf) (to_list pkroot)). (* the hypertree check (line 18) *)
      wp.                                                            (* PK_FORS (line 17) *)
      ecall (Fors.fors_pkFromSig_correct (to_list sig_fors) (to_list md) (to_list pkseed) (adrs_of adrs)).
      wp.                                                            (* the key pair address (line 16) *)
      ecall (Adrs.adrs_set_key_pair_addr_correct (adrs_of adrs) (to_uint idx_leaf)).
      ecall (Adrs.adrs_set_type_and_clear_correct (adrs_of adrs) 3). (* FORS_TREE (line 15) *)
      ecall (Adrs.adrs_set_tree_addr_correct (adrs_of adrs) (tree_of idx_tree)). (* the tree address (line 14) *)
      auto => &hr [#] hg hs hp ha hps hpr hd hmd hit hil /=.         (* the state after the indices *)
      move=> a1 ha1 a2 ha2 a3 ha3 [pf a4] /= hpf.                    (* the ADRS and PK_FORS *)
      have [hb1 hb2] := split_bounds (to_list digest{hr}).           (* the indices are in range *)
      have [_ [hsf hsh]] := sig_parts sig_slh{hr}.                   (* SIG_FORS and SIG_HT are slices *)
      split.                                                         (* the ht_verify arguments *)
      - by rewrite hsh hs hit hil.
      - move=> _ rv hht.                                             (* its result *)
        split.                                                       (* memory is unchanged *)
        - done.
        - have [hsl hfl] := sig_len.                                 (* the signature length *)
          have hsz : size _sig = sig_length p.                       (* SIG has the right length (lines 1-3) *)
          - rewrite -hs Array_spx_sig.size_to_list -hsl => //.
          rewrite hht /slh_verify_internal hsz /= hpf hsf hs hps hpr hmd ha3 ha2 ha1 ha hit hil hd -hsl. (* the spec *)
          rewrite hfl /spx_n /FORS_TREE.                             (* the same slices *)
          by case: (split_digest _ _).                               (* the same fields *)
qed.

(* (SHAKE) Completeness: slh_verify_internal_ always terminates, with the
   result of the specification (total correctness:
   slh_verify_internal_terminates and slh_verify_internal_correct together). *)
lemma slh_verify_internal_complete (_mem : global_mem_t) (_msg _sig _pk : bytes) :
  phoare [ M.slh_verify_internal_ :
       Glob.mem = _mem
    /\ to_list sig_slh = _sig
    /\ to_list pk = _pk
    /\ ctx_msg _mem ctx_ptr ctx_len msg_ptr msg_len = _msg
    /\ to_uint ctx_len <= 255
    /\ to_uint ctx_ptr + to_uint ctx_len < W64.modulus
    /\ to_uint msg_ptr + to_uint msg_len < W64.modulus
    ==>
       Glob.mem = _mem
    /\ (res = W64.zero) = slh_verify_internal R.p _msg _sig _pk ] = 1%r.
proof.
  by conseq slh_verify_internal_terminates (slh_verify_internal_correct _mem _msg _sig _pk).
qed.

(* ==================================================================== *)
(* The external functions (FIPS 205 section 10): __slh_dsa_keygen,
   __slh_dsa_sign and __slh_dsa_verify of src/slhdsa/avx2/sct/common/
   slhdsa.jinc. Each exported slh_dsa_<set>_{keygen,sign,verify} is a single
   call to one of them. They initialise the misspeculation flag (no effect
   on the results), read the context pointer and length from context[0..1],
   and, for sign and verify, reject a context longer than 255 bytes
   (Algorithms 22 and 24, lines 1-3) before calling the internal functions. *)

import JWordList. (* memread: the context and the message in memory *)

(* ------------------------------------------------------------------ *)
(* Algorithm 21: slh_keygen, from the three n-byte seeds of lines 1 to 3. *)

(* (SHAKE) Termination: __slh_dsa_keygen always terminates. *)
lemma slh_keygen_terminates : islossless M.__slh_dsa_keygen.
proof.
  proc.                                (* replace M.__slh_dsa_keygen by its body *)
  inline M.__slh_keygen_internal. wp.  (* replace M.__slh_keygen_internal with M.slh_keygen_internal *)
  call slh_keygen_internal_terminates. (* SLH-DSA: slh_keygen_internal always terminates *)
  by wp.                               (* only simple assignments remain *)
qed.

(* (SHAKE) Correctness: if __slh_dsa_keygen terminates, it returns (PK, SK)
   of the specification (partial correctness).

   Implementation: M.__slh_dsa_keygen (Jasmin).
   Specification:  slh_keygen (FIPS205_External). *)
lemma slh_keygen_correct (_sk_seed _sk_prf _pk_seed : bytes) :
  hoare [ M.__slh_dsa_keygen :
       to_list randomness = _sk_seed ++ _sk_prf ++ _pk_seed
    /\ size _sk_seed = R.p.`n
    /\ size _sk_prf = R.p.`n
    /\ size _pk_seed = R.p.`n
    ==>
       (to_list res.`2, to_list res.`1) = slh_keygen R.p _sk_seed _sk_prf _pk_seed ].
proof.
  proc.                                              (* the wrapper and the internal call *)
  inline M.__slh_keygen_internal.
  wp.                                                (* SK and PK (slh_keygen_internal_correct) *)
  ecall (slh_keygen_internal_correct _sk_seed _sk_prf _pk_seed).
  rewrite /slh_keygen.                               (* the spec: slh_keygen_internal, swapped *)
  by auto => &hr [#] _ _ _ _ [sk pk r] /= [<- _] /=. (* returned as (PK, SK) *)
qed.

(* (SHAKE) Completeness: __slh_dsa_keygen always terminates, with (PK, SK) of
   the specification (total correctness: slh_keygen_terminates and
   slh_keygen_correct together). *)
lemma slh_keygen_complete (_sk_seed _sk_prf _pk_seed : bytes) :
  phoare [ M.__slh_dsa_keygen :
       to_list randomness = _sk_seed ++ _sk_prf ++ _pk_seed
    /\ size _sk_seed = R.p.`n
    /\ size _sk_prf = R.p.`n
    /\ size _pk_seed = R.p.`n
    ==>
       (to_list res.`2, to_list res.`1) = slh_keygen R.p _sk_seed _sk_prf _pk_seed ] = 1%r.
proof.
  by conseq slh_keygen_terminates (slh_keygen_correct _sk_seed _sk_prf _pk_seed).
qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 22: slh_sign(M, ctx, SK), with addrnd as opt_rand. The result
   is 0 with the signature, or nonzero (-1) where the specification
   returns no signature (a context of more than 255 bytes). *)

(* (SHAKE) Termination: __slh_dsa_sign always terminates. *)
lemma slh_sign_terminates : islossless M.__slh_dsa_sign.
proof.
  proc.                         (* replace M.__slh_dsa_sign by its body *)
  inline M.__slh_sign_internal. (* replace M.__slh_sign_internal with M.slh_sign_internal *)
  seq 6 : true => //.           (* split off the context length check *)

  (* code before the branch *)
  - by wp.

  (* code of the branch *)
  - if. (* check whether the context length is valid *)

    (* if: the context length is valid *)
    - wp. call slh_sign_internal_terminates. (* SLH-DSA: slh_sign_internal always terminates *)
      by wp.                                 (* only simple assignments remain *)

    (* if: the context length is invalid *)
    - by wp. (* only simple assignments remain *)
qed.

(* (SHAKE) Correctness: if __slh_dsa_sign terminates, its result is the one
   of the specification (partial correctness).

   Implementation: M.__slh_dsa_sign (Jasmin).
   Specification:  slh_sign (FIPS205_External). *)
lemma slh_sign_correct (_mem : global_mem_t) (_msg _ctx _sk _addrnd : bytes) :
  hoare [ M.__slh_dsa_sign :
       Glob.mem = _mem
    /\ to_list signing_key = _sk
    /\ to_list randomness = _addrnd
    /\ memread _mem (to_uint context.[0]) (to_uint context.[1]) = _ctx
    /\ memread _mem message_pointer message_size = _msg
    /\ to_uint context.[0] + to_uint context.[1] < W64.modulus
    /\ 0 <= message_pointer /\ 0 <= message_size
    /\ message_pointer + message_size < W64.modulus
    ==>
       Glob.mem = _mem
    /\ (if res.`2 = W64.zero then Some (to_list res.`1) else None)
       = slh_sign R.p _msg _ctx _sk (Some _addrnd) ].
proof.
  proc. (* the wrapper and the internal call *)
  inline M.__slh_sign_internal.
  sp.   (* the context length check *)

  if. (* the context length check *)

  (* if: ctx_len <= 255 *)
  - wp.                                                    (* at most 255 bytes: slh_sign_internal_correct *)
    ecall (slh_sign_internal_correct _mem (pure_message _ctx _msg) _sk _addrnd).
    auto => &hr [#] hg hsk ha hc hm hc0 hp0 hs0 hps hcl hml hcb hmp hms hmb hle /=. (* the pointers and lengths *)
    have hl : to_uint ctx_len{hr} <= 255.                  (* the check *)
    - move: hle.
      by rewrite W64.uleE.
    have hmp' : to_uint msg_ptr{hr} = message_pointer{hr}. (* the message pointer as a word *)
    - rewrite hc W64.of_uintK modz_small /#.
    have hms' : to_uint msg_len{hr} = message_size{hr}.    (* the message length as a word *)
    - rewrite hm W64.of_uintK modz_small /#.
    have hsz : size _ctx = to_uint ctx_len{hr}.            (* |ctx| *)
    - rewrite -hcl ha size_memread //.
      by smt(W64.to_uint_cmp).
    split.                                                 (* the internal precondition, then its result *)
    - split.                                               (* memory, SK and addrnd *)
      - done.
      - split.
        - done.
        - split.
          - done.
          - split.                                         (* M' = pure_message ctx M (Algorithm 22 line 8) *)
            - by rewrite /ctx_msg hmp' hms' hsk ha hcl hml.
            - rewrite hmp' hms' hsk => /#.                 (* the bounds *)
    - move=> _ [sg r] /= [_ [hsg ->]] /=.                  (* the signature, and 0 *)
      by rewrite hp0 /slh_sign hsz ifF 1:/# hsg.           (* Some SIG *)

  (* if: 255 < ctx_len *)
  - auto => &hr [#] _ _ ha _ _ _ hg _ _ hcl _ _ _ _ _ hle /=. (* more than 255 bytes: -1 *)
    have hsz : size _ctx = to_uint context{hr}.[1].           (* |ctx| *)
    - rewrite -hcl size_memread //.
      by smt(W64.to_uint_cmp).
    have hl : 255 < to_uint context{hr}.[1].                  (* is more than 255 *)
    - move: hle.
      rewrite W64.uleE ha /#.
    split.                                                    (* memory is unchanged *)
    - done.
    - rewrite /slh_sign hsz hl /= ifF //.                     (* the spec gives None (lines 1-3) *)
      apply/negP => /(congr1 W64.to_uint).                    (* and -1 is not 0 *)
      by rewrite W64.of_uintK.
qed.

(* (SHAKE) Completeness: __slh_dsa_sign always terminates, with the result of
   the specification (total correctness: slh_sign_terminates and
   slh_sign_correct together). *)
lemma slh_sign_complete (_mem : global_mem_t) (_msg _ctx _sk _addrnd : bytes) :
  phoare [ M.__slh_dsa_sign :
       Glob.mem = _mem
    /\ to_list signing_key = _sk
    /\ to_list randomness = _addrnd
    /\ memread _mem (to_uint context.[0]) (to_uint context.[1]) = _ctx
    /\ memread _mem message_pointer message_size = _msg
    /\ to_uint context.[0] + to_uint context.[1] < W64.modulus
    /\ 0 <= message_pointer /\ 0 <= message_size
    /\ message_pointer + message_size < W64.modulus
    ==>
       Glob.mem = _mem
    /\ (if res.`2 = W64.zero then Some (to_list res.`1) else None)
       = slh_sign R.p _msg _ctx _sk (Some _addrnd) ] = 1%r.
proof.
  by conseq slh_sign_terminates (slh_sign_correct _mem _msg _ctx _sk _addrnd).
qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 24: slh_verify(M, SIG, ctx, PK). The result is 0 exactly when
   the specification accepts. *)

(* (SHAKE) Termination: __slh_dsa_verify always terminates. *)
lemma slh_verify_terminates : islossless M.__slh_dsa_verify.
proof.
  proc.               (* replace M.__slh_dsa_verify by its body *)
  seq 6 : true => //. (* split off the context length check *)

  (* code before the branch *)
  - by wp.

  (* code of the branch *)
  - if. (* check whether the context length is valid *)

    (* if: the context length is valid *)
    - inline M.__slh_verify_internal. wp.  (* replace M.__slh_verify_internal with M.slh_verify_internal *)
      call slh_verify_internal_terminates. (* SLH-DSA: slh_verify_internal always terminates *)
      by wp.                               (* only simple assignments remain *)

    (* if: the context length is invalid *)
    - by wp. (* only simple assignments remain *)
qed.

(* (SHAKE) Correctness: if __slh_dsa_verify terminates, its result is the one
   of the specification (partial correctness).

   Implementation: M.__slh_dsa_verify (Jasmin).
   Specification:  slh_verify (FIPS205_External). *)
lemma slh_verify_correct (_mem : global_mem_t) (_msg _ctx _sig _pk : bytes) :
  hoare [ M.__slh_dsa_verify :
       Glob.mem = _mem
    /\ to_list signature = _sig
    /\ to_list verification_key = _pk
    /\ memread _mem (to_uint context.[0]) (to_uint context.[1]) = _ctx
    /\ memread _mem message_pointer message_size = _msg
    /\ to_uint context.[0] + to_uint context.[1] < W64.modulus
    /\ 0 <= message_pointer /\ 0 <= message_size
    /\ message_pointer + message_size < W64.modulus
    ==>
       Glob.mem = _mem
    /\ (res = W64.zero) = slh_verify R.p _msg _sig _ctx _pk ].
proof.
  proc. (* the wrapper and the internal call *)
  inline M.__slh_verify_internal.
  sp.   (* the context length check *)

  if. (* the context length check *)

  (* if: ctx_len <= 255 *)
  - wp.                                                    (* at most 255 bytes: slh_verify_internal_correct *)
    ecall (slh_verify_internal_correct _mem (pure_message _ctx _msg) _sig _pk).
    auto => &hr [#] _ hsk ha hc hm _ hp0 hs0 hps hcl hml hcb hmp hms hmb hle /=. (* the pointers and lengths *)
    have hl : to_uint ctx_len{hr} <= 255.                  (* the check *)
    - move: hle.
      by rewrite W64.uleE.
    have hmp' : to_uint msg_ptr{hr} = message_pointer{hr}. (* the message pointer as a word *)
    - rewrite hc W64.of_uintK modz_small /#.
    have hms' : to_uint msg_len{hr} = message_size{hr}.    (* the message length as a word *)
    - rewrite hm W64.of_uintK modz_small /#.
    have hsz : size _ctx = to_uint ctx_len{hr}.            (* |ctx| *)
    - rewrite -hcl ha size_memread //.
      by smt(W64.to_uint_cmp).
    split.                                                 (* the internal precondition, then its result *)
    - split.                                               (* memory, SIG and PK *)
      - done.
      - split.
        - done.
        - split.
          - done.
          - split.                                         (* M' = pure_message ctx M (Algorithm 24 line 4) *)
            - by rewrite /ctx_msg hmp' hms' hsk ha hcl hml.
            - rewrite hmp' hms' hsk => /#.                 (* the bounds *)
    - move=> _ r /= [_ ->].                                (* the internal result *)
      by rewrite hp0 /slh_verify hsz ifF 1:/#.             (* is the spec's *)

  (* if: 255 < ctx_len *)
  - auto => &hr [#] _ _ ha _ _ _ hg _ _ hcl _ _ _ _ _ hle /=. (* more than 255 bytes: -1 *)
    have hsz : size _ctx = to_uint context{hr}.[1].           (* |ctx| *)
    - rewrite -hcl size_memread //.
      by smt(W64.to_uint_cmp).
    have hl : 255 < to_uint context{hr}.[1].                  (* is more than 255 *)
    - move: hle.
      rewrite W64.uleE ha /#.
    split.                                                    (* memory is unchanged *)
    - done.
    - rewrite /slh_verify hsz hl /= neqF.                     (* the spec rejects (lines 1-3) *)
      apply/negP => /(congr1 W64.to_uint).                    (* and -1 is not 0 *)
      by rewrite W64.of_uintK.
qed.

(* (SHAKE) Completeness: __slh_dsa_verify always terminates, with the result
   of the specification (total correctness: slh_verify_terminates and
   slh_verify_correct together). *)
lemma slh_verify_complete (_mem : global_mem_t) (_msg _ctx _sig _pk : bytes) :
  phoare [ M.__slh_dsa_verify :
       Glob.mem = _mem
    /\ to_list signature = _sig
    /\ to_list verification_key = _pk
    /\ memread _mem (to_uint context.[0]) (to_uint context.[1]) = _ctx
    /\ memread _mem message_pointer message_size = _msg
    /\ to_uint context.[0] + to_uint context.[1] < W64.modulus
    /\ 0 <= message_pointer /\ 0 <= message_size
    /\ message_pointer + message_size < W64.modulus
    ==>
       Glob.mem = _mem
    /\ (res = W64.zero) = slh_verify R.p _msg _sig _ctx _pk ] = 1%r.
proof.
  by conseq slh_verify_terminates (slh_verify_correct _mem _msg _ctx _sig _pk).
qed.

end InternalShakeT.

(* ==================================================================== *)
(* Internal, for the SHA2 parameter sets with n = 16 (SLH-DSA-SHA2-128s/f). *)
abstract theory InternalSha2sT.

clone import BaseSha2sT.BaseSha2sT as B.
import R.
import Array_adrsc_fors WArray_adrsc_fors Array_fors_kpad8_bytes
 WArray_fors_kpad8_bytes Array_fors_roots Array_fors_sig WArray_fors_sig
 Array_fors_tree_bytes Array_ht_sig Array_idx_leaf_len Array_idx_tree_len
 Array_md_len Array_mgf1_out256 Array_spx_k Array_spx_m Array_spx_sig
 Array_xmss_sig WArray_xmss_sig Array_xmss_stack_bytes WArray_xmss_stack_bytes
 Array_xmss_tree_bytes WArray_xmss_tree_bytes.

(* The procedures of the layers below, in this same model M. *)
clone AdrsT.AdrsSha2sT as Adrs with theory B <- B.
clone MiscT.MiscSha2sT as Misc with theory B <- B.
clone HashT.HashSha2sT as Hash with theory B <- B.
clone XmssT.XmssSha2sT as Xmss with theory B <- B.
clone ForsT.ForsSha2sT as Fors with theory B <- B.
clone HtT.HtSha2sT   as Ht   with theory B <- B.
(* ------------------------------------------------------------------ *)
(* Algorithms 19 and 20: the tree and leaf indices of Algorithms 19 and 20
   (lines 7 to 10 resp. 10 to 13): toInt of their digest bytes, reduced mod
   2^(h - h/d) resp. 2^(h/d). *)

(* (SHA2-128) Termination: __indices_to_regs always terminates. *)
lemma split_digest_terminates : islossless M.__indices_to_regs.
proof.
  proc. (* replace M.__indices_to_regs by its body *)
  wp.

  while (true) (idx_leaf_len - i). (* loop over the idx_leaf bytes *)

  (* while: code in the idx_leaf loop *)
  - auto. move=> &hr [_ <-]. exact lt_incr. (* the variant idx_leaf_len - i shrinks *)

  (* while: code before the idx_leaf loop *)
  - auto.

    while (true) (idx_tree_len - i). (* loop over the idx_tree bytes *)

    (* while: code in the idx_tree loop *)
    - auto. move=> &hr [_ <-] /=. exact lt_incr. (* the variant idx_tree_len - i shrinks *)

    (* while: code before the idx_tree loop *)
    - auto. move=> _ _ i0. split=> [|_ i1].
      - exact lt_stop. (* the idx_tree loop stops once its variant is <= 0 *)
      - exact lt_stop. (* the idx_leaf loop stops once its variant is <= 0 *)
qed.

(* (SHA2-128) Correctness: if __indices_to_regs terminates, its result is the
   one of the specification (partial correctness).

   Implementation: M.__indices_to_regs (Jasmin).
   Specification:  split_digest (FIPS205_Internal). *)
lemma split_digest_correct (_dg : bytes) :
  hoare [ M.__indices_to_regs :
       to_list tmp_idx_tree = slice _dg (md_bytes R.p) (md_bytes R.p + tree_bytes R.p)
    /\ to_list tmp_idx_leaf = slice _dg (md_bytes R.p + tree_bytes R.p)
                                 (md_bytes R.p + tree_bytes R.p + leaf_bytes R.p)
    ==>
       tree_of res.`1 = (split_digest R.p _dg).`2
    /\ to_uint res.`2 = (split_digest R.p _dg).`3 ].
proof. admit. qed.

(* (SHA2-128) Completeness: __indices_to_regs always terminates, with the
   result of the specification (total correctness: split_digest_terminates
   and split_digest_correct together). *)
lemma split_digest_complete (_dg : bytes) :
  phoare [ M.__indices_to_regs :
       to_list tmp_idx_tree = slice _dg (md_bytes R.p) (md_bytes R.p + tree_bytes R.p)
    /\ to_list tmp_idx_leaf = slice _dg (md_bytes R.p + tree_bytes R.p)
                                 (md_bytes R.p + tree_bytes R.p + leaf_bytes R.p)
    ==>
       tree_of res.`1 = (split_digest R.p _dg).`2
    /\ to_uint res.`2 = (split_digest R.p _dg).`3 ] = 1%r.
proof.
  by conseq split_digest_terminates (split_digest_correct _dg).
qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 18: slh_keygen_internal(SK.seed, SK.prf, PK.seed), with the
   three seeds read from keyrnd: SK = SK.seed || SK.prf || PK.seed ||
   PK.root and PK = PK.seed || PK.root, PK.root the root of the top XMSS
   tree. The procedure returns 0. *)

(* (SHA2-128) Termination: slh_keygen_internal_ always terminates. *)
lemma slh_keygen_internal_terminates : islossless M.slh_keygen_internal_.
proof.
  proc.                                                 (* replace M.slh_keygen_internal_ by its body *)
  wp. call Misc.copy_nbytes_terminates.                 (* Misc: copy_nbytes always terminates *)
  wp. call Misc.copy_nbytes_terminates.                 (* Misc: copy_nbytes always terminates *)
  wp. call Xmss.xmss_node_terminates.                   (* XMSS: xmss_node always terminates *)
  wp. call Adrs.adrs_set_layer_addr_terminates.         (* ADRS: adrs_set_layer_addr always terminates *)
  wp. call Adrs.adrs_init_terminates.                   (* ADRS: adrs_init always terminates *)
  wp. call Hash.init_cache_terminates.                  (* Hash: init_cache always terminates *)
  wp. call Misc.copy_nbytes_terminates.                 (* Misc: copy_nbytes always terminates *)
  wp. call Misc.copy_nbytes_terminates.                 (* Misc: copy_nbytes always terminates *)
  wp. call Misc.copy_nbytes_terminates.                 (* Misc: copy_nbytes always terminates *)
  wp. call Misc.copy_nbytes_terminates.                 (* Misc: copy_nbytes always terminates *)
  wp. skip. move=> &hr _ r0 r1 r2 r3 /=.                (* xmss_node's precondition for the top node: z = h' *)
  rewrite W32.of_uintK. exact (le_modz _ _ ge0_spx_hp). (* h' mod 2^32 <= h', as h' >= 0 *)
qed.

(* (SHA2-128) Correctness: if slh_keygen_internal_ terminates, its result is
   the one of the specification (partial correctness).

   Implementation: M.slh_keygen_internal_ (Jasmin).
   Specification:  slh_keygen_internal (FIPS205_Internal). *)
lemma slh_keygen_internal_correct (_sk_seed _sk_prf _pk_seed : bytes) :
  hoare [ M.slh_keygen_internal_ :
       to_list keyrnd = _sk_seed ++ _sk_prf ++ _pk_seed
    /\ size _sk_seed = R.p.`n
    /\ size _sk_prf = R.p.`n
    /\ size _pk_seed = R.p.`n
    ==>
       (to_list res.`1, to_list res.`2) = slh_keygen_internal R.p _sk_seed _sk_prf _pk_seed
    /\ res.`3 = W64.zero ].
proof. admit. qed.

(* (SHA2-128) Completeness: slh_keygen_internal_ always terminates, with the
   result of the specification (total correctness:
   slh_keygen_internal_terminates and slh_keygen_internal_correct together). *)
lemma slh_keygen_internal_complete (_sk_seed _sk_prf _pk_seed : bytes) :
  phoare [ M.slh_keygen_internal_ :
       to_list keyrnd = _sk_seed ++ _sk_prf ++ _pk_seed
    /\ size _sk_seed = R.p.`n
    /\ size _sk_prf = R.p.`n
    /\ size _pk_seed = R.p.`n
    ==>
       (to_list res.`1, to_list res.`2) = slh_keygen_internal R.p _sk_seed _sk_prf _pk_seed
    /\ res.`3 = W64.zero ] = 1%r.
proof.
  by conseq slh_keygen_internal_terminates (slh_keygen_internal_correct _sk_seed _sk_prf _pk_seed).
qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 19: slh_sign_internal(M', SK, addrnd) with M' = toByte(0, 1) ||
   toByte(|ctx|, 1) || ctx || M read from memory: R || SIG_FORS || SIG_HT.
   The procedure returns 0 and leaves memory unchanged. *)

(* (SHA2-128) Termination: slh_sign_internal_ always terminates. *)
lemma slh_sign_internal_terminates : islossless M.slh_sign_internal_.
proof.
  proc. wp.                                     (* replace M.slh_sign_internal_ by its body *)
  call Ht.ht_sign_terminates. wp.               (* HT: ht_sign always terminates *)
  call Fors.fors_pkFromSig_terminates. wp.      (* FORS: fors_pkfromsig always terminates *)
  call Fors.fors_sign_terminates. wp.           (* FORS: fors_sign always terminates *)
  call Hash.init_cache_terminates. wp.          (* Hash: init_cache always terminates *)
  call Adrs.adrs_set_key_pair_addr_terminates.  (* ADRS: adrs_set_key_pair_addr always terminates *)
  call Adrs.adrs_set_type_and_clear_terminates. (* ADRS: adrs_set_type_and_clear always terminates *)
  call Adrs.adrs_set_tree_addr_terminates.      (* ADRS: adrs_set_tree_addr always terminates *)
  call split_digest_terminates. wp.             (* SLH-DSA: indices_to_regs always terminates *)
  call Hash.H_msg_terminates. wp.               (* Hash: H_msg always terminates *)
  call Hash.PRF_msg_terminates. wp.             (* Hash: PRF_msg always terminates *)
  call Adrs.adrs_init_terminates. wp.           (* ADRS: adrs_init always terminates *)
  by skip.                                      (* nothing remains *)
qed.

(* (SHA2-128) Correctness: if slh_sign_internal_ terminates, its result is
   the one of the specification (partial correctness).

   Implementation: M.slh_sign_internal_ (Jasmin).
   Specification:  slh_sign_internal (FIPS205_Internal). *)
lemma slh_sign_internal_correct (_mem : global_mem_t) (_msg _sk _addrnd : bytes) :
  hoare [ M.slh_sign_internal_ :
       Glob.mem = _mem
    /\ to_list sk = _sk
    /\ to_list addrnd = _addrnd
    /\ ctx_msg _mem ctx_ptr ctx_len msg_ptr msg_len = _msg
    /\ to_uint ctx_len <= 255
    /\ to_uint ctx_ptr + to_uint ctx_len < W64.modulus
    /\ to_uint msg_ptr + to_uint msg_len < W64.modulus
    ==>
       Glob.mem = _mem
    /\ to_list res.`1 = slh_sign_internal R.p _msg _sk (Some _addrnd)
    /\ res.`2 = W64.zero ].
proof. admit. qed.

(* (SHA2-128) Completeness: slh_sign_internal_ always terminates, with the
   result of the specification (total correctness:
   slh_sign_internal_terminates and slh_sign_internal_correct together). *)
lemma slh_sign_internal_complete (_mem : global_mem_t) (_msg _sk _addrnd : bytes) :
  phoare [ M.slh_sign_internal_ :
       Glob.mem = _mem
    /\ to_list sk = _sk
    /\ to_list addrnd = _addrnd
    /\ ctx_msg _mem ctx_ptr ctx_len msg_ptr msg_len = _msg
    /\ to_uint ctx_len <= 255
    /\ to_uint ctx_ptr + to_uint ctx_len < W64.modulus
    /\ to_uint msg_ptr + to_uint msg_len < W64.modulus
    ==>
       Glob.mem = _mem
    /\ to_list res.`1 = slh_sign_internal R.p _msg _sk (Some _addrnd)
    /\ res.`2 = W64.zero ] = 1%r.
proof.
  by conseq slh_sign_internal_terminates (slh_sign_internal_correct _mem _msg _sk _addrnd).
qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 20: slh_verify_internal(M', SIG, PK) with M' as for signing:
   whether SIG is a valid signature of M' under PK. The procedure returns 0
   exactly when it is, and leaves memory unchanged. *)

(* (SHA2-128) Termination: slh_verify_internal_ always terminates. *)
lemma slh_verify_internal_terminates : islossless M.slh_verify_internal_.
proof.
  proc.                                         (* replace M.slh_verify_internal_ by its body *)
  call Ht.ht_verify_terminates. wp.             (* HT: ht_verify always terminates *)
  call Fors.fors_pkFromSig_terminates. wp.      (* FORS: fors_pkfromsig always terminates *)
  call Hash.init_cache_terminates. wp.          (* Hash: init_cache always terminates *)
  call Adrs.adrs_set_key_pair_addr_terminates.  (* ADRS: adrs_set_key_pair_addr always terminates *)
  call Adrs.adrs_set_type_and_clear_terminates. (* ADRS: adrs_set_type_and_clear always terminates *)
  call Adrs.adrs_set_tree_addr_terminates.      (* ADRS: adrs_set_tree_addr always terminates *)
  call split_digest_terminates. wp.             (* SLH-DSA: indices_to_regs always terminates *)
  call Hash.H_msg_terminates. wp.               (* Hash: H_msg always terminates *)
  call Adrs.adrs_init_terminates. wp.           (* ADRS: adrs_init always terminates *)
  by skip.                                      (* nothing remains *)
qed.

(* (SHA2-128) Correctness: if slh_verify_internal_ terminates, its result is
   the one of the specification (partial correctness).

   Implementation: M.slh_verify_internal_ (Jasmin).
   Specification:  slh_verify_internal (FIPS205_Internal). *)
lemma slh_verify_internal_correct (_mem : global_mem_t) (_msg _sig _pk : bytes) :
  hoare [ M.slh_verify_internal_ :
       Glob.mem = _mem
    /\ to_list sig_slh = _sig
    /\ to_list pk = _pk
    /\ ctx_msg _mem ctx_ptr ctx_len msg_ptr msg_len = _msg
    /\ to_uint ctx_len <= 255
    /\ to_uint ctx_ptr + to_uint ctx_len < W64.modulus
    /\ to_uint msg_ptr + to_uint msg_len < W64.modulus
    ==>
       Glob.mem = _mem
    /\ (res = W64.zero) = slh_verify_internal R.p _msg _sig _pk ].
proof. admit. qed.

(* (SHA2-128) Completeness: slh_verify_internal_ always terminates, with the
   result of the specification (total correctness:
   slh_verify_internal_terminates and slh_verify_internal_correct together). *)
lemma slh_verify_internal_complete (_mem : global_mem_t) (_msg _sig _pk : bytes) :
  phoare [ M.slh_verify_internal_ :
       Glob.mem = _mem
    /\ to_list sig_slh = _sig
    /\ to_list pk = _pk
    /\ ctx_msg _mem ctx_ptr ctx_len msg_ptr msg_len = _msg
    /\ to_uint ctx_len <= 255
    /\ to_uint ctx_ptr + to_uint ctx_len < W64.modulus
    /\ to_uint msg_ptr + to_uint msg_len < W64.modulus
    ==>
       Glob.mem = _mem
    /\ (res = W64.zero) = slh_verify_internal R.p _msg _sig _pk ] = 1%r.
proof.
  by conseq slh_verify_internal_terminates (slh_verify_internal_correct _mem _msg _sig _pk).
qed.

end InternalSha2sT.

(* ==================================================================== *)
(* Internal, for the SHA2 parameter sets with n = 24 and 32 (SLH-DSA-
   SHA2-192s/f, -256s/f). *)
abstract theory InternalSha2lT.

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

(* The procedures of the layers below, in this same model M. *)
clone AdrsT.AdrsSha2lT as Adrs with theory B <- B.
clone MiscT.MiscSha2lT as Misc with theory B <- B.
clone HashT.HashSha2lT as Hash with theory B <- B.
clone XmssT.XmssSha2lT as Xmss with theory B <- B.
clone ForsT.ForsSha2lT as Fors with theory B <- B.
clone HtT.HtSha2lT   as Ht   with theory B <- B.
(* ------------------------------------------------------------------ *)
(* Algorithms 19 and 20: the tree and leaf indices of Algorithms 19 and 20
   (lines 7 to 10 resp. 10 to 13): toInt of their digest bytes, reduced mod
   2^(h - h/d) resp. 2^(h/d). *)

(* (SHA2-192/256) Termination: __indices_to_regs always terminates. *)
lemma split_digest_terminates : islossless M.__indices_to_regs.
proof.
  proc. (* replace M.__indices_to_regs by its body *)
  wp.

  while (true) (idx_leaf_len - i). (* loop over the idx_leaf bytes *)

  (* while: code in the idx_leaf loop *)
  - auto. move=> &hr [_ <-]. exact lt_incr. (* the variant idx_leaf_len - i shrinks *)

  (* while: code before the idx_leaf loop *)
  - auto.

    while (true) (idx_tree_len - i). (* loop over the idx_tree bytes *)

    (* while: code in the idx_tree loop *)
    - auto. move=> &hr [_ <-] /=. exact lt_incr. (* the variant idx_tree_len - i shrinks *)

    (* while: code before the idx_tree loop *)
    - auto. move=> _ _ i0. split=> [|_ i1].
      - exact lt_stop. (* the idx_tree loop stops once its variant is <= 0 *)
      - exact lt_stop. (* the idx_leaf loop stops once its variant is <= 0 *)
qed.

(* (SHA2-192/256) Correctness: if __indices_to_regs terminates, its result is
   the one of the specification (partial correctness).

   Implementation: M.__indices_to_regs (Jasmin).
   Specification:  split_digest (FIPS205_Internal). *)
lemma split_digest_correct (_dg : bytes) :
  hoare [ M.__indices_to_regs :
       to_list tmp_idx_tree = slice _dg (md_bytes R.p) (md_bytes R.p + tree_bytes R.p)
    /\ to_list tmp_idx_leaf = slice _dg (md_bytes R.p + tree_bytes R.p)
                                 (md_bytes R.p + tree_bytes R.p + leaf_bytes R.p)
    ==>
       tree_of res.`1 = (split_digest R.p _dg).`2
    /\ to_uint res.`2 = (split_digest R.p _dg).`3 ].
proof. admit. qed.

(* (SHA2-192/256) Completeness: __indices_to_regs always terminates, with the
   result of the specification (total correctness: split_digest_terminates
   and split_digest_correct together). *)
lemma split_digest_complete (_dg : bytes) :
  phoare [ M.__indices_to_regs :
       to_list tmp_idx_tree = slice _dg (md_bytes R.p) (md_bytes R.p + tree_bytes R.p)
    /\ to_list tmp_idx_leaf = slice _dg (md_bytes R.p + tree_bytes R.p)
                                 (md_bytes R.p + tree_bytes R.p + leaf_bytes R.p)
    ==>
       tree_of res.`1 = (split_digest R.p _dg).`2
    /\ to_uint res.`2 = (split_digest R.p _dg).`3 ] = 1%r.
proof.
  by conseq split_digest_terminates (split_digest_correct _dg).
qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 18: slh_keygen_internal(SK.seed, SK.prf, PK.seed), with the
   three seeds read from keyrnd: SK = SK.seed || SK.prf || PK.seed ||
   PK.root and PK = PK.seed || PK.root, PK.root the root of the top XMSS
   tree. The procedure returns 0. *)

(* (SHA2-192/256) Termination: slh_keygen_internal_ always terminates. *)
lemma slh_keygen_internal_terminates : islossless M.slh_keygen_internal_.
proof.
  proc.                                                 (* replace M.slh_keygen_internal_ by its body *)
  wp. call Misc.copy_nbytes_terminates.                 (* Misc: copy_nbytes always terminates *)
  wp. call Misc.copy_nbytes_terminates.                 (* Misc: copy_nbytes always terminates *)
  wp. call Xmss.xmss_node_terminates.                   (* XMSS: xmss_node always terminates *)
  wp. call Adrs.adrs_set_layer_addr_terminates.         (* ADRS: adrs_set_layer_addr always terminates *)
  wp. call Adrs.adrs_init_terminates.                   (* ADRS: adrs_init always terminates *)
  wp. call Hash.init_cache_terminates.                  (* Hash: init_cache always terminates *)
  wp. call Misc.copy_nbytes_terminates.                 (* Misc: copy_nbytes always terminates *)
  wp. call Misc.copy_nbytes_terminates.                 (* Misc: copy_nbytes always terminates *)
  wp. call Misc.copy_nbytes_terminates.                 (* Misc: copy_nbytes always terminates *)
  wp. call Misc.copy_nbytes_terminates.                 (* Misc: copy_nbytes always terminates *)
  wp. skip. move=> &hr _ r0 r1 r2 r3 /=.                (* xmss_node's precondition for the top node: z = h' *)
  rewrite W32.of_uintK. exact (le_modz _ _ ge0_spx_hp). (* h' mod 2^32 <= h', as h' >= 0 *)
qed.

(* (SHA2-192/256) Correctness: if slh_keygen_internal_ terminates, its result
   is the one of the specification (partial correctness).

   Implementation: M.slh_keygen_internal_ (Jasmin).
   Specification:  slh_keygen_internal (FIPS205_Internal). *)
lemma slh_keygen_internal_correct (_sk_seed _sk_prf _pk_seed : bytes) :
  hoare [ M.slh_keygen_internal_ :
       to_list keyrnd = _sk_seed ++ _sk_prf ++ _pk_seed
    /\ size _sk_seed = R.p.`n
    /\ size _sk_prf = R.p.`n
    /\ size _pk_seed = R.p.`n
    ==>
       (to_list res.`1, to_list res.`2) = slh_keygen_internal R.p _sk_seed _sk_prf _pk_seed
    /\ res.`3 = W64.zero ].
proof. admit. qed.

(* (SHA2-192/256) Completeness: slh_keygen_internal_ always terminates, with
   the result of the specification (total correctness:
   slh_keygen_internal_terminates and slh_keygen_internal_correct together). *)
lemma slh_keygen_internal_complete (_sk_seed _sk_prf _pk_seed : bytes) :
  phoare [ M.slh_keygen_internal_ :
       to_list keyrnd = _sk_seed ++ _sk_prf ++ _pk_seed
    /\ size _sk_seed = R.p.`n
    /\ size _sk_prf = R.p.`n
    /\ size _pk_seed = R.p.`n
    ==>
       (to_list res.`1, to_list res.`2) = slh_keygen_internal R.p _sk_seed _sk_prf _pk_seed
    /\ res.`3 = W64.zero ] = 1%r.
proof.
  by conseq slh_keygen_internal_terminates (slh_keygen_internal_correct _sk_seed _sk_prf _pk_seed).
qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 19: slh_sign_internal(M', SK, addrnd) with M' = toByte(0, 1) ||
   toByte(|ctx|, 1) || ctx || M read from memory: R || SIG_FORS || SIG_HT.
   The procedure returns 0 and leaves memory unchanged. *)

(* (SHA2-192/256) Termination: slh_sign_internal_ always terminates. *)
lemma slh_sign_internal_terminates : islossless M.slh_sign_internal_.
proof.
  proc. wp.                                     (* replace M.slh_sign_internal_ by its body *)
  call Ht.ht_sign_terminates. wp.               (* HT: ht_sign always terminates *)
  call Fors.fors_pkFromSig_terminates. wp.      (* FORS: fors_pkfromsig always terminates *)
  call Fors.fors_sign_terminates. wp.           (* FORS: fors_sign always terminates *)
  call Hash.init_cache_terminates. wp.          (* Hash: init_cache always terminates *)
  call Adrs.adrs_set_key_pair_addr_terminates.  (* ADRS: adrs_set_key_pair_addr always terminates *)
  call Adrs.adrs_set_type_and_clear_terminates. (* ADRS: adrs_set_type_and_clear always terminates *)
  call Adrs.adrs_set_tree_addr_terminates.      (* ADRS: adrs_set_tree_addr always terminates *)
  call split_digest_terminates. wp.             (* SLH-DSA: indices_to_regs always terminates *)
  call Hash.H_msg_terminates. wp.               (* Hash: H_msg always terminates *)
  call Hash.PRF_msg_terminates. wp.             (* Hash: PRF_msg always terminates *)
  call Adrs.adrs_init_terminates. wp.           (* ADRS: adrs_init always terminates *)
  by skip.                                      (* nothing remains *)
qed.

(* (SHA2-192/256) Correctness: if slh_sign_internal_ terminates, its result
   is the one of the specification (partial correctness).

   Implementation: M.slh_sign_internal_ (Jasmin).
   Specification:  slh_sign_internal (FIPS205_Internal). *)
lemma slh_sign_internal_correct (_mem : global_mem_t) (_msg _sk _addrnd : bytes) :
  hoare [ M.slh_sign_internal_ :
       Glob.mem = _mem
    /\ to_list sk = _sk
    /\ to_list addrnd = _addrnd
    /\ ctx_msg _mem ctx_ptr ctx_len msg_ptr msg_len = _msg
    /\ to_uint ctx_len <= 255
    /\ to_uint ctx_ptr + to_uint ctx_len < W64.modulus
    /\ to_uint msg_ptr + to_uint msg_len < W64.modulus
    ==>
       Glob.mem = _mem
    /\ to_list res.`1 = slh_sign_internal R.p _msg _sk (Some _addrnd)
    /\ res.`2 = W64.zero ].
proof. admit. qed.

(* (SHA2-192/256) Completeness: slh_sign_internal_ always terminates, with
   the result of the specification (total correctness:
   slh_sign_internal_terminates and slh_sign_internal_correct together). *)
lemma slh_sign_internal_complete (_mem : global_mem_t) (_msg _sk _addrnd : bytes) :
  phoare [ M.slh_sign_internal_ :
       Glob.mem = _mem
    /\ to_list sk = _sk
    /\ to_list addrnd = _addrnd
    /\ ctx_msg _mem ctx_ptr ctx_len msg_ptr msg_len = _msg
    /\ to_uint ctx_len <= 255
    /\ to_uint ctx_ptr + to_uint ctx_len < W64.modulus
    /\ to_uint msg_ptr + to_uint msg_len < W64.modulus
    ==>
       Glob.mem = _mem
    /\ to_list res.`1 = slh_sign_internal R.p _msg _sk (Some _addrnd)
    /\ res.`2 = W64.zero ] = 1%r.
proof.
  by conseq slh_sign_internal_terminates (slh_sign_internal_correct _mem _msg _sk _addrnd).
qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 20: slh_verify_internal(M', SIG, PK) with M' as for signing:
   whether SIG is a valid signature of M' under PK. The procedure returns 0
   exactly when it is, and leaves memory unchanged. *)

(* (SHA2-192/256) Termination: slh_verify_internal_ always terminates. *)
lemma slh_verify_internal_terminates : islossless M.slh_verify_internal_.
proof.
  proc.                                         (* replace M.slh_verify_internal_ by its body *)
  call Ht.ht_verify_terminates. wp.             (* HT: ht_verify always terminates *)
  call Fors.fors_pkFromSig_terminates. wp.      (* FORS: fors_pkfromsig always terminates *)
  call Hash.init_cache_terminates. wp.          (* Hash: init_cache always terminates *)
  call Adrs.adrs_set_key_pair_addr_terminates.  (* ADRS: adrs_set_key_pair_addr always terminates *)
  call Adrs.adrs_set_type_and_clear_terminates. (* ADRS: adrs_set_type_and_clear always terminates *)
  call Adrs.adrs_set_tree_addr_terminates.      (* ADRS: adrs_set_tree_addr always terminates *)
  call split_digest_terminates. wp.             (* SLH-DSA: indices_to_regs always terminates *)
  call Hash.H_msg_terminates. wp.               (* Hash: H_msg always terminates *)
  call Adrs.adrs_init_terminates. wp.           (* ADRS: adrs_init always terminates *)
  by skip.                                      (* nothing remains *)
qed.

(* (SHA2-192/256) Correctness: if slh_verify_internal_ terminates, its result
   is the one of the specification (partial correctness).

   Implementation: M.slh_verify_internal_ (Jasmin).
   Specification:  slh_verify_internal (FIPS205_Internal). *)
lemma slh_verify_internal_correct (_mem : global_mem_t) (_msg _sig _pk : bytes) :
  hoare [ M.slh_verify_internal_ :
       Glob.mem = _mem
    /\ to_list sig_slh = _sig
    /\ to_list pk = _pk
    /\ ctx_msg _mem ctx_ptr ctx_len msg_ptr msg_len = _msg
    /\ to_uint ctx_len <= 255
    /\ to_uint ctx_ptr + to_uint ctx_len < W64.modulus
    /\ to_uint msg_ptr + to_uint msg_len < W64.modulus
    ==>
       Glob.mem = _mem
    /\ (res = W64.zero) = slh_verify_internal R.p _msg _sig _pk ].
proof. admit. qed.

(* (SHA2-192/256) Completeness: slh_verify_internal_ always terminates, with
   the result of the specification (total correctness:
   slh_verify_internal_terminates and slh_verify_internal_correct together). *)
lemma slh_verify_internal_complete (_mem : global_mem_t) (_msg _sig _pk : bytes) :
  phoare [ M.slh_verify_internal_ :
       Glob.mem = _mem
    /\ to_list sig_slh = _sig
    /\ to_list pk = _pk
    /\ ctx_msg _mem ctx_ptr ctx_len msg_ptr msg_len = _msg
    /\ to_uint ctx_len <= 255
    /\ to_uint ctx_ptr + to_uint ctx_len < W64.modulus
    /\ to_uint msg_ptr + to_uint msg_len < W64.modulus
    ==>
       Glob.mem = _mem
    /\ (res = W64.zero) = slh_verify_internal R.p _msg _sig _pk ] = 1%r.
proof.
  by conseq slh_verify_internal_terminates (slh_verify_internal_correct _mem _msg _sig _pk).
qed.

end InternalSha2lT.
