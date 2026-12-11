(* The functional correctness of SLH-DSA-SHA2-192s: the internal key
   generation, signing and verification of the implementation (the model
   Slhdsasha2192s.M of src/slhdsa/avx2/sct/sha2192s) always terminate with
   the results of FIPS 205 at the parameter set slh_dsa_sha2_192s. *)

require import AllCore List IntDiv.
from Jasmin require import JModel_x86.
require import Slhdsasha2192s.
require import Array2 Array7 Array17 Array24 Array30 Array39 Array46 Array48
 Array51 Array52 Array70 Array72 Array96 Array116 Array152 Array192 Array240
 Array408 Array430 Array480 Array1224 Array1246 Array1248 Array1344 Array1440
 Array6120 Array9792 Array10080 Array16224 Array24552 Array786408 WArray24
 WArray46 WArray70 WArray96 WArray152 WArray192 WArray240 WArray430 WArray480
 WArray1224 WArray1246 WArray1248 WArray1344 WArray1440 WArray6120 WArray9792
 WArray24552.
require import Bytes FIPS205_Params FIPS205_Internal SlhdsaRepr.
require Instancessha2192s.

(* Key generation (FIPS 205 Algorithm 18): from the seeds SK.seed, SK.prf
   and PK.seed in keyrnd, slh_keygen_internal_ always terminates and returns
   the specification's (SK, PK), with 0. *)
lemma slh_keygen_internal_complete (_sk_seed _sk_prf _pk_seed : bytes) :
  phoare [ M.slh_keygen_internal_ :
       to_list keyrnd = _sk_seed ++ _sk_prf ++ _pk_seed
    /\ size _sk_seed = slh_dsa_sha2_192s.`n
    /\ size _sk_prf = slh_dsa_sha2_192s.`n
    /\ size _pk_seed = slh_dsa_sha2_192s.`n
    ==>
       (to_list res.`1, to_list res.`2) = slh_keygen_internal slh_dsa_sha2_192s _sk_seed _sk_prf _pk_seed
    /\ res.`3 = W64.zero ] = 1%r.
proof.
  by exact (Instancessha2192s.Internal_sha2192s.slh_keygen_internal_complete _sk_seed _sk_prf _pk_seed).
qed.

(* Signing (FIPS 205 Algorithm 19; Algorithm 22 for the given addrnd):
   slh_sign_internal_ always terminates and returns the specification's
   signature of M' = toByte(0, 1) || toByte(|ctx|, 1) || ctx || M, with 0,
   leaving memory unchanged. *)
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
    /\ to_list res.`1 = slh_sign_internal slh_dsa_sha2_192s _msg _sk (Some _addrnd)
    /\ res.`2 = W64.zero ] = 1%r.
proof.
  by exact (Instancessha2192s.Internal_sha2192s.slh_sign_internal_complete _mem _msg _sk _addrnd).
qed.

(* Verification (FIPS 205 Algorithm 20; Algorithm 24): slh_verify_internal_
   always terminates, leaves memory unchanged, and returns 0 exactly when
   the specification accepts the signature of M'. *)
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
    /\ (res = W64.zero) = slh_verify_internal slh_dsa_sha2_192s _msg _sig _pk ] = 1%r.
proof.
  by exact (Instancessha2192s.Internal_sha2192s.slh_verify_internal_complete _mem _msg _sig _pk).
qed.
