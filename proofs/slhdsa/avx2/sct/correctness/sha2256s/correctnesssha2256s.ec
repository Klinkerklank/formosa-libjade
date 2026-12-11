(* The functional correctness of SLH-DSA-SHA2-256s: the internal key
   generation, signing and verification of the implementation (the model
   Slhdsasha2256s.M of src/slhdsa/avx2/sct/sha2256s) always terminate with
   the results of FIPS 205 at the parameter set slh_dsa_sha2_256s. *)

require import AllCore List IntDiv.
from Jasmin require import JModel_x86.
require import Slhdsasha2256s.
require import Array1 Array7 Array22 Array32 Array39 Array47 Array54 Array64
 Array67 Array68 Array86 Array96 Array128 Array132 Array160 Array256 Array288
 Array704 Array726 Array768 Array2144 Array2166 Array2176 Array2304 Array2400
 Array10560 Array16352 Array17152 Array19200 Array29792 Array1048544 WArray32
 WArray54 WArray86 WArray128 WArray160 WArray256 WArray288 WArray726 WArray768
 WArray2144 WArray2166 WArray2176 WArray2304 WArray2400 WArray10560
 WArray16352 WArray17152.
require import Bytes FIPS205_Params FIPS205_Internal SlhdsaRepr.
require Instancessha2256s.

(* Key generation (FIPS 205 Algorithm 18): from the seeds SK.seed, SK.prf
   and PK.seed in keyrnd, slh_keygen_internal_ always terminates and returns
   the specification's (SK, PK), with 0. *)
lemma slh_keygen_internal_complete (_sk_seed _sk_prf _pk_seed : bytes) :
  phoare [ M.slh_keygen_internal_ :
       to_list keyrnd = _sk_seed ++ _sk_prf ++ _pk_seed
    /\ size _sk_seed = slh_dsa_sha2_256s.`n
    /\ size _sk_prf = slh_dsa_sha2_256s.`n
    /\ size _pk_seed = slh_dsa_sha2_256s.`n
    ==>
       (to_list res.`1, to_list res.`2) = slh_keygen_internal slh_dsa_sha2_256s _sk_seed _sk_prf _pk_seed
    /\ res.`3 = W64.zero ] = 1%r.
proof.
  by exact (Instancessha2256s.Internal_sha2256s.slh_keygen_internal_complete _sk_seed _sk_prf _pk_seed).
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
    /\ to_list res.`1 = slh_sign_internal slh_dsa_sha2_256s _msg _sk (Some _addrnd)
    /\ res.`2 = W64.zero ] = 1%r.
proof.
  by exact (Instancessha2256s.Internal_sha2256s.slh_sign_internal_complete _mem _msg _sk _addrnd).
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
    /\ (res = W64.zero) = slh_verify_internal slh_dsa_sha2_256s _msg _sig _pk ] = 1%r.
proof.
  by exact (Instancessha2256s.Internal_sha2256s.slh_verify_internal_complete _mem _msg _sig _pk).
qed.
