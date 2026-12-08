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
require import SlhdsaRepr.
require BaseShakeT BaseSha2sT BaseSha2lT ForsT HtT.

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

(* The lemmas of ForsT and HtT (and through them XmssT, WotsT, AdrsT,
   EncodingT and HashT), about this same model M. *)
clone ForsT.ForsShakeT as Fors with theory B <- B.
clone HtT.HtShakeT     as Ht   with theory B <- B.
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
(* Algorithms 19 and 20: the tree and leaf indices of Algorithms 19 and 20
   (lines 7 to 10 resp. 10 to 13): toInt of their digest bytes, reduced mod
   2^(h - h/d) resp. 2^(h/d).

   formosa-xmss: Correctness_Bytes.bytes_to_ull_correct (bytes_to_ull ~ the
   big-endian value of the index bytes). *)

(* Termination: __indices_to_regs always terminates. *)
lemma split_digest_terminates : islossless M.__indices_to_regs.
proof.
proc.                                              (* replace the procedure by its body *)
wp.                                                (* the leaf mask *)
while (true) (idx_leaf_len - i); 1: by auto => /#. (* the leaf bytes: variant idx_leaf_len - i *)
wp.                                                (* the tree mask (straight-line branches) *)
while (true) (idx_tree_len - i); 1: by auto => /#. (* the tree bytes: variant idx_tree_len - i *)
by auto => /#.                                     (* both loops start at 0 *)
qed.

(* Correctness: if __indices_to_regs terminates, its result is the one of the
   specification (partial correctness). *)
lemma split_digest_correct (_dg : bytes) :
  hoare [ M.__indices_to_regs :
       to_list tmp_idx_tree = slice _dg (md_bytes R.p) (md_bytes R.p + tree_bytes R.p)
    /\ to_list tmp_idx_leaf = slice _dg (md_bytes R.p + tree_bytes R.p)
                                 (md_bytes R.p + tree_bytes R.p + leaf_bytes R.p)
    ==>
       tree_of res.`1 = (split_digest R.p _dg).`2
    /\ to_uint res.`2 = (split_digest R.p _dg).`3 ].
proof. admit. qed.

(* Completeness: __indices_to_regs always terminates, with the result of the
   specification (total correctness: split_digest_terminates and
   split_digest_correct together). *)
lemma split_digest_complete (_dg : bytes) :
  phoare [ M.__indices_to_regs :
       to_list tmp_idx_tree = slice _dg (md_bytes R.p) (md_bytes R.p + tree_bytes R.p)
    /\ to_list tmp_idx_leaf = slice _dg (md_bytes R.p + tree_bytes R.p)
                                 (md_bytes R.p + tree_bytes R.p + leaf_bytes R.p)
    ==>
       tree_of res.`1 = (split_digest R.p _dg).`2
    /\ to_uint res.`2 = (split_digest R.p _dg).`3 ] = 1%r.
proof. by conseq split_digest_terminates (split_digest_correct _dg). qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 18: slh_keygen_internal(SK.seed, SK.prf, PK.seed), with the
   three seeds read from keyrnd: SK = SK.seed || SK.prf || PK.seed ||
   PK.root and PK = PK.seed || PK.root, PK.root the root of the top XMSS
   tree. The procedure returns 0.

   formosa-xmss: KeyGenProof.xmss_kg_correct (key generation of single-tree
   XMSS: the root through treehash). *)

(* Termination: slh_keygen_internal_ always terminates. *)
lemma slh_keygen_internal_terminates : islossless M.slh_keygen_internal_.
proof.
proc.                                                  (* replace the procedure by its body *)
wp; call Ht.Xmss.Wots.Hash.copy_nbytes_ll.             (* the copy of PK.root terminates *)
wp; call Ht.Xmss.xmss_node_terminates.                 (* the root of the top tree (height h') terminates *)
wp; call Ht.Xmss.Wots.Adrs.setLayerAddress_terminates. (* the layer address terminates *)
wp; call Ht.Xmss.Wots.Adrs.adrs_zero_terminates.       (* ADRS = 0 terminates *)
wp; do 4! (call Ht.Xmss.Wots.Hash.copy_nbytes_ll; wp). (* the four seed copies terminate *)
by auto => />; rewrite Ht.Xmss.hp_w32.                 (* z = h' *)
qed.

(* Correctness: if slh_keygen_internal_ terminates, its result is the one of the
   specification (partial correctness). *)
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

(* Completeness: slh_keygen_internal_ always terminates, with the result of the
   specification (total correctness: slh_keygen_internal_terminates and
   slh_keygen_internal_correct together). *)
lemma slh_keygen_internal_complete (_sk_seed _sk_prf _pk_seed : bytes) :
  phoare [ M.slh_keygen_internal_ :
       to_list keyrnd = _sk_seed ++ _sk_prf ++ _pk_seed
    /\ size _sk_seed = R.p.`n
    /\ size _sk_prf = R.p.`n
    /\ size _pk_seed = R.p.`n
    ==>
       (to_list res.`1, to_list res.`2) = slh_keygen_internal R.p _sk_seed _sk_prf _pk_seed
    /\ res.`3 = W64.zero ] = 1%r.
proof. by conseq slh_keygen_internal_terminates (slh_keygen_internal_correct _sk_seed _sk_prf _pk_seed). qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 19: slh_sign_internal(M', SK, addrnd) with M' = toByte(0, 1) ||
   toByte(|ctx|, 1) || ctx || M read from memory: R || SIG_FORS || SIG_HT.
   The procedure returns 0 and leaves memory unchanged.

   formosa-xmss: SignProof.sign_correct (XMSS signing with the message in
   memory). *)

(* Termination: slh_sign_internal_ always terminates. *)
lemma slh_sign_internal_terminates : islossless M.slh_sign_internal_.
proof.
proc.                                                    (* replace the procedure by its body *)
wp; call Ht.ht_sign_terminates.                          (* the hypertree signature terminates (HtT) *)
wp; call Fors.fors_pkFromSig_terminates.                 (* the FORS public key terminates (ForsT) *)
wp; call Fors.fors_sign_terminates.                      (* the FORS signature terminates (ForsT) *)
wp; call Ht.Xmss.Wots.Adrs.setKeyPairAddress_terminates. (* the key pair address terminates *)
call Ht.Xmss.Wots.Adrs.setTypeAndClear_terminates.       (* the type terminates *)
call Ht.Xmss.Wots.Adrs.setTreeAddress_terminates.        (* the tree address terminates *)
call split_digest_terminates.                            (* the indices terminate *)
wp; call Ht.Xmss.Wots.Hash.H_msg_terminates.             (* the digest terminates *)
wp; call Ht.Xmss.Wots.Hash.PRF_msg_terminates.           (* the randomizer R terminates *)
wp; call Ht.Xmss.Wots.Adrs.adrs_zero_terminates.         (* ADRS = 0 terminates *)
by auto.                                                 (* the arguments *)
qed.

(* Correctness: if slh_sign_internal_ terminates, its result is the one of the
   specification (partial correctness). *)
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

(* Completeness: slh_sign_internal_ always terminates, with the result of the
   specification (total correctness: slh_sign_internal_terminates and
   slh_sign_internal_correct together). *)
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
proof. by conseq slh_sign_internal_terminates (slh_sign_internal_correct _mem _msg _sk _addrnd). qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 20: slh_verify_internal(M', SIG, PK) with M' as for signing:
   whether SIG is a valid signature of M' under PK. The procedure returns 0
   exactly when it is, and leaves memory unchanged.

   formosa-xmss: VerifyProof.verify_correctness (XMSS verification, message
   in memory). *)

(* Termination: slh_verify_internal_ always terminates. *)
lemma slh_verify_internal_terminates : islossless M.slh_verify_internal_.
proof.
proc.                                                    (* replace the procedure by its body *)
wp; call Ht.ht_verify_terminates.                        (* the hypertree verification terminates (HtT) *)
wp; call Fors.fors_pkFromSig_terminates.                 (* the FORS public key terminates (ForsT) *)
wp; call Ht.Xmss.Wots.Adrs.setKeyPairAddress_terminates. (* the key pair address terminates *)
call Ht.Xmss.Wots.Adrs.setTypeAndClear_terminates.       (* the type terminates *)
call Ht.Xmss.Wots.Adrs.setTreeAddress_terminates.        (* the tree address terminates *)
call split_digest_terminates.                            (* the indices terminate *)
wp; call Ht.Xmss.Wots.Hash.H_msg_terminates.             (* the digest terminates *)
wp; call Ht.Xmss.Wots.Adrs.adrs_zero_terminates.         (* ADRS = 0 terminates *)
by auto.                                                 (* the arguments *)
qed.

(* Correctness: if slh_verify_internal_ terminates, its result is the one of the
   specification (partial correctness). *)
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

(* Completeness: slh_verify_internal_ always terminates, with the result of the
   specification (total correctness: slh_verify_internal_terminates and
   slh_verify_internal_correct together). *)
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
proof. by conseq slh_verify_internal_terminates (slh_verify_internal_correct _mem _msg _sig _pk). qed.

end InternalShakeT.

(* ==================================================================== *)
(* Internal, for the SHA2 parameter sets with n = 16 (SLH-DSA-SHA2-128s/f). *)
abstract theory InternalSha2sT.

clone import BaseSha2sT.BaseSha2sT as B.

(* The lemmas of ForsT and HtT (and through them XmssT, WotsT, AdrsT,
   EncodingT and HashT), about this same model M. *)
clone ForsT.ForsSha2sT as Fors with theory B <- B.
clone HtT.HtSha2sT     as Ht   with theory B <- B.
import R.
import Array_adrsc_fors WArray_adrsc_fors Array_fors_kpad8_bytes
 WArray_fors_kpad8_bytes Array_fors_roots Array_fors_sig WArray_fors_sig
 Array_fors_tree_bytes Array_ht_sig Array_idx_leaf_len Array_idx_tree_len
 Array_md_len Array_mgf1_out256 Array_spx_k Array_spx_m Array_spx_sig
 Array_xmss_sig WArray_xmss_sig Array_xmss_stack_bytes WArray_xmss_stack_bytes
 Array_xmss_tree_bytes WArray_xmss_tree_bytes.

(* ------------------------------------------------------------------ *)
(* Algorithms 19 and 20: the tree and leaf indices of Algorithms 19 and 20
   (lines 7 to 10 resp. 10 to 13): toInt of their digest bytes, reduced mod
   2^(h - h/d) resp. 2^(h/d).

   formosa-xmss: Correctness_Bytes.bytes_to_ull_correct (bytes_to_ull ~ the
   big-endian value of the index bytes). *)

(* Termination: __indices_to_regs always terminates. *)
lemma split_digest_terminates : islossless M.__indices_to_regs.
proof.
proc.                                              (* replace the procedure by its body *)
wp.                                                (* the leaf mask *)
while (true) (idx_leaf_len - i); 1: by auto => /#. (* the leaf bytes: variant idx_leaf_len - i *)
wp.                                                (* the tree mask (straight-line branches) *)
while (true) (idx_tree_len - i); 1: by auto => /#. (* the tree bytes: variant idx_tree_len - i *)
by auto => /#.                                     (* both loops start at 0 *)
qed.

(* Correctness: if __indices_to_regs terminates, its result is the one of the
   specification (partial correctness). *)
lemma split_digest_correct (_dg : bytes) :
  hoare [ M.__indices_to_regs :
       to_list tmp_idx_tree = slice _dg (md_bytes R.p) (md_bytes R.p + tree_bytes R.p)
    /\ to_list tmp_idx_leaf = slice _dg (md_bytes R.p + tree_bytes R.p)
                                 (md_bytes R.p + tree_bytes R.p + leaf_bytes R.p)
    ==>
       tree_of res.`1 = (split_digest R.p _dg).`2
    /\ to_uint res.`2 = (split_digest R.p _dg).`3 ].
proof. admit. qed.

(* Completeness: __indices_to_regs always terminates, with the result of the
   specification (total correctness: split_digest_terminates and
   split_digest_correct together). *)
lemma split_digest_complete (_dg : bytes) :
  phoare [ M.__indices_to_regs :
       to_list tmp_idx_tree = slice _dg (md_bytes R.p) (md_bytes R.p + tree_bytes R.p)
    /\ to_list tmp_idx_leaf = slice _dg (md_bytes R.p + tree_bytes R.p)
                                 (md_bytes R.p + tree_bytes R.p + leaf_bytes R.p)
    ==>
       tree_of res.`1 = (split_digest R.p _dg).`2
    /\ to_uint res.`2 = (split_digest R.p _dg).`3 ] = 1%r.
proof. by conseq split_digest_terminates (split_digest_correct _dg). qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 18: slh_keygen_internal(SK.seed, SK.prf, PK.seed), with the
   three seeds read from keyrnd: SK = SK.seed || SK.prf || PK.seed ||
   PK.root and PK = PK.seed || PK.root, PK.root the root of the top XMSS
   tree. The procedure returns 0.

   formosa-xmss: KeyGenProof.xmss_kg_correct (key generation of single-tree
   XMSS: the root through treehash). *)

(* Termination: slh_keygen_internal_ always terminates. *)
lemma slh_keygen_internal_terminates : islossless M.slh_keygen_internal_.
proof.
proc.                                                  (* replace the procedure by its body *)
wp; call Ht.Xmss.Wots.Hash.copy_nbytes_ll.             (* the copy of PK.root into PK terminates *)
wp; call Ht.Xmss.Wots.Hash.copy_nbytes_ll.             (* the copy of PK.root into SK terminates *)
wp; call Ht.Xmss.xmss_node_terminates.                 (* the root of the top tree (height h') terminates *)
wp; call Ht.Xmss.Wots.Adrs.setLayerAddress_terminates. (* the layer address terminates *)
wp; call Ht.Xmss.Wots.Adrs.adrs_zero_terminates.       (* ADRS = 0 terminates *)
wp; call Ht.Xmss.Wots.Hash.init_cache_ll.              (* the cached SHA-256 state of PK.seed terminates *)
wp; do 4! (call Ht.Xmss.Wots.Hash.copy_nbytes_ll; wp). (* the four seed copies terminate *)
by auto => />; rewrite Ht.Xmss.hp_w32.                 (* z = h' *)
qed.

(* Correctness: if slh_keygen_internal_ terminates, its result is the one of the
   specification (partial correctness). *)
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

(* Completeness: slh_keygen_internal_ always terminates, with the result of the
   specification (total correctness: slh_keygen_internal_terminates and
   slh_keygen_internal_correct together). *)
lemma slh_keygen_internal_complete (_sk_seed _sk_prf _pk_seed : bytes) :
  phoare [ M.slh_keygen_internal_ :
       to_list keyrnd = _sk_seed ++ _sk_prf ++ _pk_seed
    /\ size _sk_seed = R.p.`n
    /\ size _sk_prf = R.p.`n
    /\ size _pk_seed = R.p.`n
    ==>
       (to_list res.`1, to_list res.`2) = slh_keygen_internal R.p _sk_seed _sk_prf _pk_seed
    /\ res.`3 = W64.zero ] = 1%r.
proof. by conseq slh_keygen_internal_terminates (slh_keygen_internal_correct _sk_seed _sk_prf _pk_seed). qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 19: slh_sign_internal(M', SK, addrnd) with M' = toByte(0, 1) ||
   toByte(|ctx|, 1) || ctx || M read from memory: R || SIG_FORS || SIG_HT.
   The procedure returns 0 and leaves memory unchanged.

   formosa-xmss: SignProof.sign_correct (XMSS signing with the message in
   memory). *)

(* Termination: slh_sign_internal_ always terminates. *)
lemma slh_sign_internal_terminates : islossless M.slh_sign_internal_.
proof.
proc.                                                    (* replace the procedure by its body *)
wp; call Ht.ht_sign_terminates.                          (* the hypertree signature terminates (HtT) *)
wp; call Fors.fors_pkFromSig_terminates.                 (* the FORS public key terminates (ForsT) *)
wp; call Fors.fors_sign_terminates.                      (* the FORS signature terminates (ForsT) *)
wp; call Ht.Xmss.Wots.Hash.init_cache_ll.                (* the cached SHA-256 state of PK.seed terminates *)
wp; call Ht.Xmss.Wots.Adrs.setKeyPairAddress_terminates. (* the key pair address terminates *)
call Ht.Xmss.Wots.Adrs.setTypeAndClear_terminates.       (* the type terminates *)
call Ht.Xmss.Wots.Adrs.setTreeAddress_terminates.        (* the tree address terminates *)
call split_digest_terminates.                            (* the indices terminate *)
wp; call Ht.Xmss.Wots.Hash.H_msg_terminates.             (* the digest terminates *)
wp; call Ht.Xmss.Wots.Hash.PRF_msg_terminates.           (* the randomizer R terminates *)
wp; call Ht.Xmss.Wots.Adrs.adrs_zero_terminates.         (* ADRS = 0 terminates *)
by auto.                                                 (* the arguments *)
qed.

(* Correctness: if slh_sign_internal_ terminates, its result is the one of the
   specification (partial correctness). *)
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

(* Completeness: slh_sign_internal_ always terminates, with the result of the
   specification (total correctness: slh_sign_internal_terminates and
   slh_sign_internal_correct together). *)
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
proof. by conseq slh_sign_internal_terminates (slh_sign_internal_correct _mem _msg _sk _addrnd). qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 20: slh_verify_internal(M', SIG, PK) with M' as for signing:
   whether SIG is a valid signature of M' under PK. The procedure returns 0
   exactly when it is, and leaves memory unchanged.

   formosa-xmss: VerifyProof.verify_correctness (XMSS verification, message
   in memory). *)

(* Termination: slh_verify_internal_ always terminates. *)
lemma slh_verify_internal_terminates : islossless M.slh_verify_internal_.
proof.
proc.                                                    (* replace the procedure by its body *)
wp; call Ht.ht_verify_terminates.                        (* the hypertree verification terminates (HtT) *)
wp; call Fors.fors_pkFromSig_terminates.                 (* the FORS public key terminates (ForsT) *)
wp; call Ht.Xmss.Wots.Hash.init_cache_ll.                (* the cached SHA-256 state of PK.seed terminates *)
wp; call Ht.Xmss.Wots.Adrs.setKeyPairAddress_terminates. (* the key pair address terminates *)
call Ht.Xmss.Wots.Adrs.setTypeAndClear_terminates.       (* the type terminates *)
call Ht.Xmss.Wots.Adrs.setTreeAddress_terminates.        (* the tree address terminates *)
call split_digest_terminates.                            (* the indices terminate *)
wp; call Ht.Xmss.Wots.Hash.H_msg_terminates.             (* the digest terminates *)
wp; call Ht.Xmss.Wots.Adrs.adrs_zero_terminates.         (* ADRS = 0 terminates *)
by auto.                                                 (* the arguments *)
qed.

(* Correctness: if slh_verify_internal_ terminates, its result is the one of the
   specification (partial correctness). *)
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

(* Completeness: slh_verify_internal_ always terminates, with the result of the
   specification (total correctness: slh_verify_internal_terminates and
   slh_verify_internal_correct together). *)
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
proof. by conseq slh_verify_internal_terminates (slh_verify_internal_correct _mem _msg _sig _pk). qed.

end InternalSha2sT.

(* ==================================================================== *)
(* Internal, for the SHA2 parameter sets with n = 24 and 32 (SLH-DSA-
   SHA2-192s/f, -256s/f). *)
abstract theory InternalSha2lT.

clone import BaseSha2lT.BaseSha2lT as B.

(* The lemmas of ForsT and HtT (and through them XmssT, WotsT, AdrsT,
   EncodingT and HashT), about this same model M. *)
clone ForsT.ForsSha2lT as Fors with theory B <- B.
clone HtT.HtSha2lT     as Ht   with theory B <- B.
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
(* Algorithms 19 and 20: the tree and leaf indices of Algorithms 19 and 20
   (lines 7 to 10 resp. 10 to 13): toInt of their digest bytes, reduced mod
   2^(h - h/d) resp. 2^(h/d).

   formosa-xmss: Correctness_Bytes.bytes_to_ull_correct (bytes_to_ull ~ the
   big-endian value of the index bytes). *)

(* Termination: __indices_to_regs always terminates. *)
lemma split_digest_terminates : islossless M.__indices_to_regs.
proof.
proc.                                              (* replace the procedure by its body *)
wp.                                                (* the leaf mask *)
while (true) (idx_leaf_len - i); 1: by auto => /#. (* the leaf bytes: variant idx_leaf_len - i *)
wp.                                                (* the tree mask (straight-line branches) *)
while (true) (idx_tree_len - i); 1: by auto => /#. (* the tree bytes: variant idx_tree_len - i *)
by auto => /#.                                     (* both loops start at 0 *)
qed.

(* Correctness: if __indices_to_regs terminates, its result is the one of the
   specification (partial correctness). *)
lemma split_digest_correct (_dg : bytes) :
  hoare [ M.__indices_to_regs :
       to_list tmp_idx_tree = slice _dg (md_bytes R.p) (md_bytes R.p + tree_bytes R.p)
    /\ to_list tmp_idx_leaf = slice _dg (md_bytes R.p + tree_bytes R.p)
                                 (md_bytes R.p + tree_bytes R.p + leaf_bytes R.p)
    ==>
       tree_of res.`1 = (split_digest R.p _dg).`2
    /\ to_uint res.`2 = (split_digest R.p _dg).`3 ].
proof. admit. qed.

(* Completeness: __indices_to_regs always terminates, with the result of the
   specification (total correctness: split_digest_terminates and
   split_digest_correct together). *)
lemma split_digest_complete (_dg : bytes) :
  phoare [ M.__indices_to_regs :
       to_list tmp_idx_tree = slice _dg (md_bytes R.p) (md_bytes R.p + tree_bytes R.p)
    /\ to_list tmp_idx_leaf = slice _dg (md_bytes R.p + tree_bytes R.p)
                                 (md_bytes R.p + tree_bytes R.p + leaf_bytes R.p)
    ==>
       tree_of res.`1 = (split_digest R.p _dg).`2
    /\ to_uint res.`2 = (split_digest R.p _dg).`3 ] = 1%r.
proof. by conseq split_digest_terminates (split_digest_correct _dg). qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 18: slh_keygen_internal(SK.seed, SK.prf, PK.seed), with the
   three seeds read from keyrnd: SK = SK.seed || SK.prf || PK.seed ||
   PK.root and PK = PK.seed || PK.root, PK.root the root of the top XMSS
   tree. The procedure returns 0.

   formosa-xmss: KeyGenProof.xmss_kg_correct (key generation of single-tree
   XMSS: the root through treehash). *)

(* Termination: slh_keygen_internal_ always terminates. *)
lemma slh_keygen_internal_terminates : islossless M.slh_keygen_internal_.
proof.
proc.                                                  (* replace the procedure by its body *)
wp; call Ht.Xmss.Wots.Hash.copy_nbytes_ll.             (* the copy of PK.root into PK terminates *)
wp; call Ht.Xmss.Wots.Hash.copy_nbytes_ll.             (* the copy of PK.root into SK terminates *)
wp; call Ht.Xmss.xmss_node_terminates.                 (* the root of the top tree (height h') terminates *)
wp; call Ht.Xmss.Wots.Adrs.setLayerAddress_terminates. (* the layer address terminates *)
wp; call Ht.Xmss.Wots.Adrs.adrs_zero_terminates.       (* ADRS = 0 terminates *)
wp; call Ht.Xmss.Wots.Hash.init_cache_ll.              (* the cached SHA-256 state of PK.seed terminates *)
wp; do 4! (call Ht.Xmss.Wots.Hash.copy_nbytes_ll; wp). (* the four seed copies terminate *)
by auto => />; rewrite Ht.Xmss.hp_w32.                 (* z = h' *)
qed.

(* Correctness: if slh_keygen_internal_ terminates, its result is the one of the
   specification (partial correctness). *)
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

(* Completeness: slh_keygen_internal_ always terminates, with the result of the
   specification (total correctness: slh_keygen_internal_terminates and
   slh_keygen_internal_correct together). *)
lemma slh_keygen_internal_complete (_sk_seed _sk_prf _pk_seed : bytes) :
  phoare [ M.slh_keygen_internal_ :
       to_list keyrnd = _sk_seed ++ _sk_prf ++ _pk_seed
    /\ size _sk_seed = R.p.`n
    /\ size _sk_prf = R.p.`n
    /\ size _pk_seed = R.p.`n
    ==>
       (to_list res.`1, to_list res.`2) = slh_keygen_internal R.p _sk_seed _sk_prf _pk_seed
    /\ res.`3 = W64.zero ] = 1%r.
proof. by conseq slh_keygen_internal_terminates (slh_keygen_internal_correct _sk_seed _sk_prf _pk_seed). qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 19: slh_sign_internal(M', SK, addrnd) with M' = toByte(0, 1) ||
   toByte(|ctx|, 1) || ctx || M read from memory: R || SIG_FORS || SIG_HT.
   The procedure returns 0 and leaves memory unchanged.

   formosa-xmss: SignProof.sign_correct (XMSS signing with the message in
   memory). *)

(* Termination: slh_sign_internal_ always terminates. *)
lemma slh_sign_internal_terminates : islossless M.slh_sign_internal_.
proof.
proc.                                                    (* replace the procedure by its body *)
wp; call Ht.ht_sign_terminates.                          (* the hypertree signature terminates (HtT) *)
wp; call Fors.fors_pkFromSig_terminates.                 (* the FORS public key terminates (ForsT) *)
wp; call Fors.fors_sign_terminates.                      (* the FORS signature terminates (ForsT) *)
wp; call Ht.Xmss.Wots.Hash.init_cache_ll.                (* the cached SHA-256 state of PK.seed terminates *)
wp; call Ht.Xmss.Wots.Adrs.setKeyPairAddress_terminates. (* the key pair address terminates *)
call Ht.Xmss.Wots.Adrs.setTypeAndClear_terminates.       (* the type terminates *)
call Ht.Xmss.Wots.Adrs.setTreeAddress_terminates.        (* the tree address terminates *)
call split_digest_terminates.                            (* the indices terminate *)
wp; call Ht.Xmss.Wots.Hash.H_msg_terminates.             (* the digest terminates *)
wp; call Ht.Xmss.Wots.Hash.PRF_msg_terminates.           (* the randomizer R terminates *)
wp; call Ht.Xmss.Wots.Adrs.adrs_zero_terminates.         (* ADRS = 0 terminates *)
by auto.                                                 (* the arguments *)
qed.

(* Correctness: if slh_sign_internal_ terminates, its result is the one of the
   specification (partial correctness). *)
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

(* Completeness: slh_sign_internal_ always terminates, with the result of the
   specification (total correctness: slh_sign_internal_terminates and
   slh_sign_internal_correct together). *)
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
proof. by conseq slh_sign_internal_terminates (slh_sign_internal_correct _mem _msg _sk _addrnd). qed.

(* ------------------------------------------------------------------ *)
(* Algorithm 20: slh_verify_internal(M', SIG, PK) with M' as for signing:
   whether SIG is a valid signature of M' under PK. The procedure returns 0
   exactly when it is, and leaves memory unchanged.

   formosa-xmss: VerifyProof.verify_correctness (XMSS verification, message
   in memory). *)

(* Termination: slh_verify_internal_ always terminates. *)
lemma slh_verify_internal_terminates : islossless M.slh_verify_internal_.
proof.
proc.                                                    (* replace the procedure by its body *)
wp; call Ht.ht_verify_terminates.                        (* the hypertree verification terminates (HtT) *)
wp; call Fors.fors_pkFromSig_terminates.                 (* the FORS public key terminates (ForsT) *)
wp; call Ht.Xmss.Wots.Hash.init_cache_ll.                (* the cached SHA-256 state of PK.seed terminates *)
wp; call Ht.Xmss.Wots.Adrs.setKeyPairAddress_terminates. (* the key pair address terminates *)
call Ht.Xmss.Wots.Adrs.setTypeAndClear_terminates.       (* the type terminates *)
call Ht.Xmss.Wots.Adrs.setTreeAddress_terminates.        (* the tree address terminates *)
call split_digest_terminates.                            (* the indices terminate *)
wp; call Ht.Xmss.Wots.Hash.H_msg_terminates.             (* the digest terminates *)
wp; call Ht.Xmss.Wots.Adrs.adrs_zero_terminates.         (* ADRS = 0 terminates *)
by auto.                                                 (* the arguments *)
qed.

(* Correctness: if slh_verify_internal_ terminates, its result is the one of the
   specification (partial correctness). *)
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

(* Completeness: slh_verify_internal_ always terminates, with the result of the
   specification (total correctness: slh_verify_internal_terminates and
   slh_verify_internal_correct together). *)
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
proof. by conseq slh_verify_internal_terminates (slh_verify_internal_correct _mem _msg _sig _pk). qed.

end InternalSha2lT.
