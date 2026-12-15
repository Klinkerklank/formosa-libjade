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
require import FIPS205_External.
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
   2^(h - h/d) resp. 2^(h/d).

   formosa-xmss: Correctness_Bytes.bytes_to_ull_correct (bytes_to_ull ~ the
   big-endian value of the index bytes). *)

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

(* (SHAKE) Correctness: if __indices_to_regs terminates, its result is the
   one of the specification (partial correctness). *)
lemma split_digest_correct (_dg : bytes) :
  hoare [ M.__indices_to_regs :
       to_list tmp_idx_tree = slice _dg (md_bytes R.p) (md_bytes R.p + tree_bytes R.p)
    /\ to_list tmp_idx_leaf = slice _dg (md_bytes R.p + tree_bytes R.p)
                                 (md_bytes R.p + tree_bytes R.p + leaf_bytes R.p)
    ==>
       tree_of res.`1 = (split_digest R.p _dg).`2
    /\ to_uint res.`2 = (split_digest R.p _dg).`3 ].
proof. admit. qed.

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
   tree. The procedure returns 0.

   formosa-xmss: KeyGenProof.xmss_kg_correct (key generation of single-tree
   XMSS: the root through treehash). *)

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
   one of the specification (partial correctness). *)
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
   The procedure returns 0 and leaves memory unchanged.

   formosa-xmss: SignProof.sign_correct (XMSS signing with the message in
   memory). *)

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

(* (SHAKE) Correctness: if slh_sign_internal_ terminates, its result is the
   one of the specification (partial correctness). *)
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
   exactly when it is, and leaves memory unchanged.

   formosa-xmss: VerifyProof.verify_correctness (XMSS verification, message
   in memory). *)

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

(* (SHAKE) Correctness: if slh_verify_internal_ terminates, its result is the
   one of the specification (partial correctness). *)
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
   of the specification (partial correctness). *)
lemma slh_keygen_correct (_sk_seed _sk_prf _pk_seed : bytes) :
  hoare [ M.__slh_dsa_keygen :
       to_list randomness = _sk_seed ++ _sk_prf ++ _pk_seed
    /\ size _sk_seed = R.p.`n
    /\ size _sk_prf = R.p.`n
    /\ size _pk_seed = R.p.`n
    ==>
       (to_list res.`2, to_list res.`1) = slh_keygen R.p _sk_seed _sk_prf _pk_seed ].
proof. admit. qed.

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
   of the specification (partial correctness). *)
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
proof. admit. qed.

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
   of the specification (partial correctness). *)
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
proof. admit. qed.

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
   2^(h - h/d) resp. 2^(h/d).

   formosa-xmss: Correctness_Bytes.bytes_to_ull_correct (bytes_to_ull ~ the
   big-endian value of the index bytes). *)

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
   one of the specification (partial correctness). *)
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
   tree. The procedure returns 0.

   formosa-xmss: KeyGenProof.xmss_kg_correct (key generation of single-tree
   XMSS: the root through treehash). *)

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
   the one of the specification (partial correctness). *)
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
   The procedure returns 0 and leaves memory unchanged.

   formosa-xmss: SignProof.sign_correct (XMSS signing with the message in
   memory). *)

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
   the one of the specification (partial correctness). *)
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
   exactly when it is, and leaves memory unchanged.

   formosa-xmss: VerifyProof.verify_correctness (XMSS verification, message
   in memory). *)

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
   the one of the specification (partial correctness). *)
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
   2^(h - h/d) resp. 2^(h/d).

   formosa-xmss: Correctness_Bytes.bytes_to_ull_correct (bytes_to_ull ~ the
   big-endian value of the index bytes). *)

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
   the one of the specification (partial correctness). *)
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
   tree. The procedure returns 0.

   formosa-xmss: KeyGenProof.xmss_kg_correct (key generation of single-tree
   XMSS: the root through treehash). *)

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
   is the one of the specification (partial correctness). *)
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
   The procedure returns 0 and leaves memory unchanged.

   formosa-xmss: SignProof.sign_correct (XMSS signing with the message in
   memory). *)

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
   is the one of the specification (partial correctness). *)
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
   exactly when it is, and leaves memory unchanged.

   formosa-xmss: VerifyProof.verify_correctness (XMSS verification, message
   in memory). *)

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
   is the one of the specification (partial correctness). *)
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
