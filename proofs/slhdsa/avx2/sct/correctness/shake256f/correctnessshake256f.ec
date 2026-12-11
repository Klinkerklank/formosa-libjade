(* The functional correctness of SLH-DSA-SHAKE-256f: the internal key generation,
   signing and verification of the implementation (the model Slhdsashake256f.M
   of src/slhdsa/avx2/sct/shake256f), and the external ones that the exported functions
   call, always terminate with the results of FIPS 205 at the parameter set
   slh_dsa_shake_256f. *)

require import AllCore List IntDiv.
from Jasmin require import JModel_x86.
require import Slhdsashake256f.
require import Array1 Array2 Array8 Array32 Array35 Array40 Array49 Array64
 Array67 Array68 Array96 Array128 Array256 Array992 Array1120 Array1152
 Array2144 Array2176 Array2272 Array8576 Array11200 Array32736 Array38624
 Array49856 WArray32 WArray128 WArray256 WArray1120 WArray1152 WArray2144
 WArray2176 WArray8576 WArray11200.
require import JWordList Bytes FIPS205_Params FIPS205_Internal FIPS205_External SlhdsaRepr.
require Instancesshake256f.

(* Key generation (FIPS 205 Algorithm 18): from the seeds SK.seed, SK.prf
   and PK.seed in keyrnd, slh_keygen_internal_ always terminates and returns
   the specification's (SK, PK), with 0. *)
lemma slh_keygen_internal_complete (_sk_seed _sk_prf _pk_seed : bytes) :
  phoare [ M.slh_keygen_internal_ :
       to_list keyrnd = _sk_seed ++ _sk_prf ++ _pk_seed
    /\ size _sk_seed = slh_dsa_shake_256f.`n
    /\ size _sk_prf = slh_dsa_shake_256f.`n
    /\ size _pk_seed = slh_dsa_shake_256f.`n
    ==>
       (to_list res.`1, to_list res.`2) = slh_keygen_internal slh_dsa_shake_256f _sk_seed _sk_prf _pk_seed
    /\ res.`3 = W64.zero ] = 1%r.
proof.
  by exact (Instancesshake256f.Internal_shake256f.slh_keygen_internal_complete _sk_seed _sk_prf _pk_seed).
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
    /\ to_list res.`1 = slh_sign_internal slh_dsa_shake_256f _msg _sk (Some _addrnd)
    /\ res.`2 = W64.zero ] = 1%r.
proof.
  by exact (Instancesshake256f.Internal_shake256f.slh_sign_internal_complete _mem _msg _sk _addrnd).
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
    /\ (res = W64.zero) = slh_verify_internal slh_dsa_shake_256f _msg _sig _pk ] = 1%r.
proof.
  by exact (Instancesshake256f.Internal_shake256f.slh_verify_internal_complete _mem _msg _sig _pk).
qed.

(* ------------------------------------------------------------------ *)
(* The external functions (FIPS 205 section 10). The exported
   slh_dsa_shake256f_{keygen,sign,verify} are each a single call to
   __slh_dsa_keygen, __slh_dsa_sign or __slh_dsa_verify, which add the
   misspeculation-flag initialisation and, for sign and verify, read the
   context from context[0..1] and reject one of more than 255 bytes. *)

(* Key generation (FIPS 205 Algorithm 21): from SK.seed, SK.prf and PK.seed
   in randomness, __slh_dsa_keygen always terminates with the
   specification's PK and SK. *)
lemma slh_keygen_complete (_sk_seed _sk_prf _pk_seed : bytes) :
  phoare [ M.__slh_dsa_keygen :
       to_list randomness = _sk_seed ++ _sk_prf ++ _pk_seed
    /\ size _sk_seed = slh_dsa_shake_256f.`n
    /\ size _sk_prf = slh_dsa_shake_256f.`n
    /\ size _pk_seed = slh_dsa_shake_256f.`n
    ==>
       (to_list res.`2, to_list res.`1) = slh_keygen slh_dsa_shake_256f _sk_seed _sk_prf _pk_seed ] = 1%r.
proof.
  by exact (Instancesshake256f.Internal_shake256f.slh_keygen_complete _sk_seed _sk_prf _pk_seed).
qed.

(* Signing (FIPS 205 Algorithm 22, with the given addrnd): __slh_dsa_sign
   always terminates, leaving memory unchanged, with 0 and the
   specification's signature of M under ctx, or with a nonzero result
   where the specification gives none (|ctx| > 255). *)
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
       = slh_sign slh_dsa_shake_256f _msg _ctx _sk (Some _addrnd) ] = 1%r.
proof.
  by exact (Instancesshake256f.Internal_shake256f.slh_sign_complete _mem _msg _ctx _sk _addrnd).
qed.

(* Verification (FIPS 205 Algorithm 24): __slh_dsa_verify always
   terminates, leaves memory unchanged, and returns 0 exactly when the
   specification accepts SIG on M under ctx. *)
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
    /\ (res = W64.zero) = slh_verify slh_dsa_shake_256f _msg _sig _ctx _pk ] = 1%r.
proof.
  by exact (Instancesshake256f.Internal_shake256f.slh_verify_complete _mem _msg _ctx _sig _pk).
qed.
