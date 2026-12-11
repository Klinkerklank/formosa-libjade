(* The functional correctness of SLH-DSA-SHA2-128f: the internal key
   generation, signing and verification of the implementation (the model
   Slhdsasha2128f.M of src/slhdsa/avx2/sct/sha2128f) always terminate with
   the results of FIPS 205 at the parameter set slh_dsa_sha2_128f. *)

require import AllCore List IntDiv.
from Jasmin require import JModel_x86.
require import Slhdsasha2128f.
require import Array1 Array2 Array3 Array4 Array8 Array16 Array22 Array25
 Array32 Array33 Array34 Array35 Array36 Array38 Array48 Array54 Array64
 Array68 Array80 Array96 Array128 Array176 Array240 Array256 Array528 Array550
 Array560 Array576 Array582 Array608 Array640 Array2032 Array3696 Array4480
 Array13376 Array17088 WArray1 WArray2 WArray8 WArray12 WArray16 WArray22
 WArray25 WArray32 WArray34 WArray38 WArray48 WArray54 WArray64 WArray68
 WArray80 WArray96 WArray128 WArray132 WArray140 WArray144 WArray176 WArray240
 WArray256 WArray512 WArray528 WArray550 WArray560 WArray576 WArray582
 WArray608 WArray640 WArray2032 WArray2048 WArray3696 WArray4480 WArray13376
 WArray17088.
require import Bytes FIPS205_Params FIPS205_Internal SlhdsaRepr.
require Instancessha2128f.

(* Key generation (FIPS 205 Algorithm 18): from the seeds SK.seed, SK.prf
   and PK.seed in keyrnd, slh_keygen_internal_ always terminates and returns
   the specification's (SK, PK), with 0. *)
lemma slh_keygen_internal_complete (_sk_seed _sk_prf _pk_seed : bytes) :
  phoare [ M.slh_keygen_internal_ :
       to_list keyrnd = _sk_seed ++ _sk_prf ++ _pk_seed
    /\ size _sk_seed = slh_dsa_sha2_128f.`n
    /\ size _sk_prf = slh_dsa_sha2_128f.`n
    /\ size _pk_seed = slh_dsa_sha2_128f.`n
    ==>
       (to_list res.`1, to_list res.`2) = slh_keygen_internal slh_dsa_sha2_128f _sk_seed _sk_prf _pk_seed
    /\ res.`3 = W64.zero ] = 1%r.
proof.
  by exact (Instancessha2128f.Internal_sha2128f.slh_keygen_internal_complete _sk_seed _sk_prf _pk_seed).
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
    /\ to_list res.`1 = slh_sign_internal slh_dsa_sha2_128f _msg _sk (Some _addrnd)
    /\ res.`2 = W64.zero ] = 1%r.
proof.
  by exact (Instancessha2128f.Internal_sha2128f.slh_sign_internal_complete _mem _msg _sk _addrnd).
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
    /\ (res = W64.zero) = slh_verify_internal slh_dsa_sha2_128f _msg _sig _pk ] = 1%r.
proof.
  by exact (Instancessha2128f.Internal_sha2128f.slh_verify_internal_complete _mem _msg _sig _pk).
qed.
