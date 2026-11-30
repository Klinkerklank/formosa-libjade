(*
 * The Keccak procedures of the generic SHAKE model are those of the FIPS 202
 * development (proofs/fips202): equivalent by sim, so its specifications hold.
 *
 * author: Dennis op 't Roodt 2026-11-30 (d.n.e.o.t.roodt@tue.nl)
 *)

require import AllCore List IntDiv.
from Jasmin require import JModel_x86.
require import Array7 Array25 Array32 WArray32.
from JazzEC require import Keccak1600_Jazz.
from CryptoSpecs require import FIPS202_SHA3_Spec Keccak1600_Spec.
from Keccak require import Keccak1600_ref Keccakf1600 Keccak1600_avx2 Keccak1600_fixedsizes_avx2.
from Keccak require import Keccak1600_avx2x4 Keccakf1600_avx2x4.
require import FIPS205_Params.
require SlhdsaShakeT.

abstract theory KeccakShakeT.

clone import SlhdsaShakeT.SlhdsaShakeT as R.

(* ------------------------------------------------------------------ *)
(* The fixed-size Keccak theories, at the sizes of the model           *)

(* n bytes fit the 64-bit lengths of the Keccak procedures. *)
lemma spx_n_u64 : spx_n < W64.modulus.
proof.
rewrite /spx_n.                       (* n is a field of p *)
case: p_family => [|[|[|[|[|]]]]] ->. (* one goal per parameter set *)
- by rewrite /slh_dsa_shake_128s.     (* SHAKE-128S: 16 < 2^64 *)
- by rewrite /slh_dsa_shake_128f.     (* SHAKE-128F *)
- by rewrite /slh_dsa_shake_192s.     (* SHAKE-192S *)
- by rewrite /slh_dsa_shake_192f.     (* SHAKE-192F *)
- by rewrite /slh_dsa_shake_256s.     (* SHAKE-256S *)
- by rewrite /slh_dsa_shake_256f.     (* SHAKE-256F *)
qed.

(* len * n bytes (the WOTS+ chain values) fit the 64-bit lengths of the
   Keccak procedures. *)
lemma wots_sig_u64 : wots_sig < W64.modulus.
proof.
rewrite /wots_sig.                          (* unfold wots_sig to its definition *)
rewrite /spx_len.                           (* unfold spx_len to its definition *)
rewrite /spx_len1.                          (* unfold spx_len1 to its definition *)
rewrite /spx_n.                             (* unfold spx_n to a field of p *)
case: p_family => [|[|[|[|[|]]]]] ->.       (* one goal per parameter set *)
- by rewrite /slh_dsa_shake_128s /=; smt(). (* SHAKE-128S *)
- by rewrite /slh_dsa_shake_128f /=; smt(). (* SHAKE-128F *)
- by rewrite /slh_dsa_shake_192s /=; smt(). (* SHAKE-192S *)
- by rewrite /slh_dsa_shake_192f /=; smt(). (* SHAKE-192F *)
- by rewrite /slh_dsa_shake_256s /=; smt(). (* SHAKE-256S *)
- by rewrite /slh_dsa_shake_256f /=; smt(). (* SHAKE-256F *)
qed.

(* k * n bytes (the FORS roots) fit the 64-bit lengths of the Keccak
   procedures. *)
lemma fors_roots_u64 : fors_roots < W64.modulus.
proof.
rewrite /fors_roots.                        (* unfold fors_roots to its definition *)
rewrite /spx_k.                             (* unfold spx_k to a field of p *)
rewrite /spx_n.                             (* unfold spx_n to a field of p *)
case: p_family => [|[|[|[|[|]]]]] ->.       (* one goal per parameter set *)
- by rewrite /slh_dsa_shake_128s /=; smt(). (* SHAKE-128S *)
- by rewrite /slh_dsa_shake_128f /=; smt(). (* SHAKE-128F *)
- by rewrite /slh_dsa_shake_192s /=; smt(). (* SHAKE-192S *)
- by rewrite /slh_dsa_shake_192f /=; smt(). (* SHAKE-192F *)
- by rewrite /slh_dsa_shake_256s /=; smt(). (* SHAKE-256S *)
- by rewrite /slh_dsa_shake_256f /=; smt(). (* SHAKE-256F *)
qed.

(* the fixed-size absorb and squeeze for n-byte buffers *)
clone KeccakArrayAvx2 as Avx2_N
  with op _ASIZE <- spx_n, theory A <- Array_spx_n, theory WA <- WArray_spx_n
  proof _ASIZE_ge0 by exact ge0_spx_n
  proof _ASIZE_u64 by exact spx_n_u64.

(* the fixed-size absorb for the 32-byte address *)
clone KeccakArrayAvx2 as Avx2_32
  with op _ASIZE <- 32, theory A <- Array32, theory WA <- WArray32
  proof _ASIZE_ge0 by done
  proof _ASIZE_u64 by done.

(* the fixed-size absorb for the len * n bytes of the WOTS+ chain values *)
clone KeccakArrayAvx2 as Avx2_LENN
  with op _ASIZE <- wots_sig, theory A <- Array_wots_sig, theory WA <- WArray_wots_sig
  proof _ASIZE_ge0 by exact ge0_wots_sig
  proof _ASIZE_u64 by exact wots_sig_u64.

(* the fixed-size absorb for the k * n bytes of the FORS roots *)
clone KeccakArrayAvx2 as Avx2_KN
  with op _ASIZE <- fors_roots, theory A <- Array_fors_roots, theory WA <- WArray_fors_roots
  proof _ASIZE_ge0 by exact ge0_fors_roots
  proof _ASIZE_u64 by exact fors_roots_u64.

(* ------------------------------------------------------------------ *)
(* The procedures of the model are those of the FIPS 202 development  *)

equiv state_init_fips202 :
  M.__state_init ~ Keccak1600_Jazz.M.__state_init : ={arg} ==> ={res}
by sim.

equiv keccakf1600_fips202 :
  M._keccakf1600 ~ Keccak1600_Jazz.M._keccakf1600 : ={arg} ==> ={res}
by sim.

equiv state_init_avx2_fips202 :
  M.__state_init_avx2 ~ Keccak1600_Jazz.M.__state_init_avx2 : ={arg} ==> ={res}
by sim.

equiv a_N_absorb_avx2_fips202 :
  M.a_N____absorb_avx2 ~ Avx2_N.MM.__absorb_avx2 : ={arg} ==> ={res}
by sim.

equiv a_32_absorb_avx2_fips202 :
  M.a_32____absorb_avx2 ~ Avx2_32.MM.__absorb_avx2 : ={arg} ==> ={res}
by sim.

equiv a_N_squeeze_avx2_fips202 :
  M.a_N____squeeze_avx2 ~ Avx2_N.MM.__squeeze_avx2 : ={arg} ==> ={res}
by sim.

equiv a_LENN_absorb_avx2_fips202 :
  M.a_LENN____absorb_avx2 ~ Avx2_LENN.MM.__absorb_avx2 : ={arg} ==> ={res}
by sim.

equiv a_KN_absorb_avx2_fips202 :
  M.a_KN____absorb_avx2 ~ Avx2_KN.MM.__absorb_avx2 : ={arg} ==> ={res}
by sim.

equiv keccakf1600_avx2x4_fips202 :
  M._keccakf1600_avx2x4 ~ Keccak1600_Jazz.M._keccakf1600_avx2x4 : ={arg} ==> ={res}
by sim.

(* ------------------------------------------------------------------ *)
(* The specifications of FIPS 202, for the procedures of the model    *)

(* The transfers below all follow one pattern: `conseq E H`, with E the
   equivalence above and H the lemma of the FIPS 202 development, leaves
   two goals: the arguments of our call satisfy H's precondition (take the
   same arguments), and equal results carry H's postcondition over. *)

(* Here we prove that __state_init always terminates. *)
lemma __state_init_ll : islossless M.__state_init.
proof.
conseq state_init_fips202 state_init_ll. (* termination of the FIPS 202 procedure *)
- by move=> &1 _; exists arg{1}.         (* call it with the same arguments *)
by trivial.                              (* nothing to carry over *)
qed.

(* Here we prove that if __state_init terminates, its output is correct:
   a SHAKE256 state (rate 136) that has absorbed nothing yet. *)
lemma __state_init_correct :
  hoare [M.__state_init : true ==> pabsorb_spec_ref 136 [] res].
proof.
conseq state_init_fips202 (state_init_h 136). (* the FIPS 202 specification at rate 136 *)
- by move=> &1 _; exists arg{1}.              (* same arguments; 0 < 136 <= 200 *)
by move=> &1 &2 ->.                           (* equal results *)
qed.

(* Here we prove the overall statement: __state_init terminates and its
   output is correct w.r.t. the specification. *)
lemma __state_init_ph :
  phoare [M.__state_init : true ==> pabsorb_spec_ref 136 [] res] = 1%r.
proof.
by conseq __state_init_ll __state_init_correct. (* combine termination and correctness *)
qed.

(* Here we prove that _keccakf1600 always terminates. *)
lemma _keccakf1600_ll : islossless M._keccakf1600.
proof.
conseq keccakf1600_fips202 keccakf1600_ll. (* termination of the FIPS 202 procedure *)
- by move=> &1 _; exists arg{1}.           (* call it with the same arguments *)
by trivial.                                (* nothing to carry over *)
qed.

(* Here we prove that if _keccakf1600 terminates, its output is correct:
   the Keccak-f[1600] permutation of FIPS 202 applied to the state. *)
lemma _keccakf1600_correct (_a : W64.t Array25.t) :
  hoare [M._keccakf1600 : a = _a ==> res = keccak_f1600_op _a].
proof.
conseq keccakf1600_fips202 (keccakf1600_h _a). (* the FIPS 202 specification *)
- by move=> &1 h; exists arg{1}.               (* same arguments: same precondition *)
by move=> &1 &2 ->.                            (* equal results *)
qed.

(* Here we prove the overall statement: _keccakf1600 terminates and its
   output is correct w.r.t. the specification. *)
lemma _keccakf1600_ph (_a : W64.t Array25.t) :
  phoare [M._keccakf1600 : a = _a ==> res = keccak_f1600_op _a] = 1%r.
proof.
by conseq _keccakf1600_ll (_keccakf1600_correct _a). (* combine termination and correctness *)
qed.

(* Here we prove that _keccakf1600_avx2x4 always terminates. *)
lemma _keccakf1600_avx2x4_ll : islossless M._keccakf1600_avx2x4.
proof.
conseq keccakf1600_avx2x4_fips202 keccakf1600_avx2x4_ll. (* termination of the FIPS 202 procedure *)
- by move=> &1 _; exists arg{1}.                         (* call it with the same arguments *)
by trivial.                                              (* nothing to carry over *)
qed.

(* Here we prove that if _keccakf1600_avx2x4 terminates, its output is
   correct: the four-way state with Keccak-f[1600] of FIPS 202 applied to
   each of its four lanes. *)
lemma _keccakf1600_avx2x4_correct (_a : W256.t Array25.t) :
  hoare [M._keccakf1600_avx2x4 : a = _a ==> res = st4x_map keccak_f1600_op _a].
proof.
conseq keccakf1600_avx2x4_fips202 (keccakf1600_avx2x4_h _a). (* the FIPS 202 specification *)
- by move=> &1 h; exists arg{1}.                             (* same arguments: same precondition *)
by move=> &1 &2 ->.                                          (* equal results *)
qed.

(* Here we prove the overall statement: _keccakf1600_avx2x4 terminates and
   its output is correct w.r.t. the specification. *)
lemma _keccakf1600_avx2x4_ph (_a : W256.t Array25.t) :
  phoare [M._keccakf1600_avx2x4 : a = _a ==> res = st4x_map keccak_f1600_op _a] = 1%r.
proof.
by conseq _keccakf1600_avx2x4_ll (_keccakf1600_avx2x4_correct _a). (* combine termination and correctness *)
qed.

(* Here we prove that __state_init_avx2 always terminates. *)
lemma __state_init_avx2_ll : islossless M.__state_init_avx2.
proof.
conseq state_init_avx2_fips202 state_init_avx2_ll. (* termination of the FIPS 202 procedure *)
- by move=> &1 _; exists arg{1}.                   (* call it with the same arguments *)
by trivial.                                        (* nothing to carry over *)
qed.

(* Here we prove that if __state_init_avx2 terminates, its output is
   correct: a SHAKE256 state (rate 136) that has absorbed nothing yet. *)
lemma __state_init_avx2_correct :
  hoare [M.__state_init_avx2 : true ==> pabsorb_spec_avx2 136 [] res].
proof.
conseq state_init_avx2_fips202 (state_init_avx2_h 136). (* the FIPS 202 specification at rate 136 *)
- by move=> &1 _; exists arg{1}.                        (* same arguments; 0 < 136 <= 200 *)
by move=> &1 &2 ->.                                     (* equal results *)
qed.

(* Here we prove the overall statement: __state_init_avx2 terminates and
   its output is correct w.r.t. the specification. *)
lemma __state_init_avx2_ph :
  phoare [M.__state_init_avx2 : true ==> pabsorb_spec_avx2 136 [] res] = 1%r.
proof.
by conseq __state_init_avx2_ll __state_init_avx2_correct. (* combine termination and correctness *)
qed.

(* Here we prove that a_N____absorb_avx2 always terminates. *)
lemma a_N____absorb_avx2_ll : islossless M.a_N____absorb_avx2.
proof.
conseq a_N_absorb_avx2_fips202 Avx2_N.absorb_avx2_ll. (* termination of the FIPS 202 procedure *)
- by move=> &1 _; exists arg{1}.                      (* call it with the same arguments *)
by trivial.                                           (* nothing to carry over *)
qed.

(* Here we prove that if a_N____absorb_avx2 terminates, its output is
   correct: the state has absorbed the n bytes of buf after _l, and is
   finished (padded with _tb) if _tb is not 0. *)
lemma a_N____absorb_avx2_correct (_l : W8.t list) (_buf : W8.t Array_spx_n.t) (_tb _r8 : int) :
  hoare [M.a_N____absorb_avx2 :
           aT = size _l %% _r8 /\ buf = _buf /\ _RATE8 = _r8 /\ _TRAILB = _tb
           /\ pabsorb_spec_avx2 _r8 _l st /\ 0 <= _tb < 256
           ==>
           if _tb <> 0
           then absorb_spec_avx2 _r8 _tb (_l ++ Array_spx_n.to_list _buf) res.`1
           else pabsorb_spec_avx2 _r8 (_l ++ Array_spx_n.to_list _buf) res.`1
                /\ res.`2 = (size _l + spx_n) %% _r8].
proof.
conseq a_N_absorb_avx2_fips202 (Avx2_N.absorb_avx2_h _l _buf _tb _r8). (* the FIPS 202 specification *)
- by move=> &1 h; exists arg{1}.                                       (* same arguments: same precondition *)
by move=> &1 &2 ->.                                                    (* equal results *)
qed.

(* Here we prove the overall statement: a_N____absorb_avx2 terminates and
   its output is correct w.r.t. the specification. *)
lemma a_N____absorb_avx2_ph (_l : W8.t list) (_buf : W8.t Array_spx_n.t) (_tb _r8 : int) :
  phoare [M.a_N____absorb_avx2 :
           aT = size _l %% _r8 /\ buf = _buf /\ _RATE8 = _r8 /\ _TRAILB = _tb
           /\ pabsorb_spec_avx2 _r8 _l st /\ 0 <= _tb < 256
           ==>
           if _tb <> 0
           then absorb_spec_avx2 _r8 _tb (_l ++ Array_spx_n.to_list _buf) res.`1
           else pabsorb_spec_avx2 _r8 (_l ++ Array_spx_n.to_list _buf) res.`1
                /\ res.`2 = (size _l + spx_n) %% _r8] = 1%r.
proof.
by conseq a_N____absorb_avx2_ll (a_N____absorb_avx2_correct _l _buf _tb _r8). (* combine termination and correctness *)
qed.

(* Here we prove that a_32____absorb_avx2 always terminates. *)
lemma a_32____absorb_avx2_ll : islossless M.a_32____absorb_avx2.
proof.
conseq a_32_absorb_avx2_fips202 Avx2_32.absorb_avx2_ll. (* termination of the FIPS 202 procedure *)
- by move=> &1 _; exists arg{1}.                        (* call it with the same arguments *)
by trivial.                                             (* nothing to carry over *)
qed.

(* Here we prove that if a_32____absorb_avx2 terminates, its output is
   correct: the state has absorbed the 32 bytes of buf after _l, and is
   finished (padded with _tb) if _tb is not 0. *)
lemma a_32____absorb_avx2_correct (_l : W8.t list) (_buf : W8.t Array32.t) (_tb _r8 : int) :
  hoare [M.a_32____absorb_avx2 :
           aT = size _l %% _r8 /\ buf = _buf /\ _RATE8 = _r8 /\ _TRAILB = _tb
           /\ pabsorb_spec_avx2 _r8 _l st /\ 0 <= _tb < 256
           ==>
           if _tb <> 0
           then absorb_spec_avx2 _r8 _tb (_l ++ Array32.to_list _buf) res.`1
           else pabsorb_spec_avx2 _r8 (_l ++ Array32.to_list _buf) res.`1
                /\ res.`2 = (size _l + 32) %% _r8].
proof.
conseq a_32_absorb_avx2_fips202 (Avx2_32.absorb_avx2_h _l _buf _tb _r8). (* the FIPS 202 specification *)
- by move=> &1 h; exists arg{1}.                                         (* same arguments: same precondition *)
by move=> &1 &2 ->.                                                      (* equal results *)
qed.

(* Here we prove the overall statement: a_32____absorb_avx2 terminates and
   its output is correct w.r.t. the specification. *)
lemma a_32____absorb_avx2_ph (_l : W8.t list) (_buf : W8.t Array32.t) (_tb _r8 : int) :
  phoare [M.a_32____absorb_avx2 :
           aT = size _l %% _r8 /\ buf = _buf /\ _RATE8 = _r8 /\ _TRAILB = _tb
           /\ pabsorb_spec_avx2 _r8 _l st /\ 0 <= _tb < 256
           ==>
           if _tb <> 0
           then absorb_spec_avx2 _r8 _tb (_l ++ Array32.to_list _buf) res.`1
           else pabsorb_spec_avx2 _r8 (_l ++ Array32.to_list _buf) res.`1
                /\ res.`2 = (size _l + 32) %% _r8] = 1%r.
proof.
by conseq a_32____absorb_avx2_ll (a_32____absorb_avx2_correct _l _buf _tb _r8). (* combine termination and correctness *)
qed.

(* Here we prove that a_LENN____absorb_avx2 always terminates. *)
lemma a_LENN____absorb_avx2_ll : islossless M.a_LENN____absorb_avx2.
proof.
conseq a_LENN_absorb_avx2_fips202 Avx2_LENN.absorb_avx2_ll. (* termination of the FIPS 202 procedure *)
- by move=> &1 _; exists arg{1}.                            (* call it with the same arguments *)
by trivial.                                                 (* nothing to carry over *)
qed.

(* Here we prove that if a_LENN____absorb_avx2 terminates, its output is
   correct: the state has absorbed the len * n bytes of buf after _l, and
   is finished (padded with _tb) if _tb is not 0. *)
lemma a_LENN____absorb_avx2_correct (_l : W8.t list) (_buf : W8.t Array_wots_sig.t) (_tb _r8 : int) :
  hoare [M.a_LENN____absorb_avx2 :
           aT = size _l %% _r8 /\ buf = _buf /\ _RATE8 = _r8 /\ _TRAILB = _tb
           /\ pabsorb_spec_avx2 _r8 _l st /\ 0 <= _tb < 256
           ==>
           if _tb <> 0
           then absorb_spec_avx2 _r8 _tb (_l ++ Array_wots_sig.to_list _buf) res.`1
           else pabsorb_spec_avx2 _r8 (_l ++ Array_wots_sig.to_list _buf) res.`1
                /\ res.`2 = (size _l + wots_sig) %% _r8].
proof.
conseq a_LENN_absorb_avx2_fips202 (Avx2_LENN.absorb_avx2_h _l _buf _tb _r8). (* the FIPS 202 specification *)
- by move=> &1 h; exists arg{1}.                                             (* same arguments: same precondition *)
by move=> &1 &2 ->.                                                          (* equal results *)
qed.

(* Here we prove the overall statement: a_LENN____absorb_avx2 terminates
   and its output is correct w.r.t. the specification. *)
lemma a_LENN____absorb_avx2_ph (_l : W8.t list) (_buf : W8.t Array_wots_sig.t) (_tb _r8 : int) :
  phoare [M.a_LENN____absorb_avx2 :
           aT = size _l %% _r8 /\ buf = _buf /\ _RATE8 = _r8 /\ _TRAILB = _tb
           /\ pabsorb_spec_avx2 _r8 _l st /\ 0 <= _tb < 256
           ==>
           if _tb <> 0
           then absorb_spec_avx2 _r8 _tb (_l ++ Array_wots_sig.to_list _buf) res.`1
           else pabsorb_spec_avx2 _r8 (_l ++ Array_wots_sig.to_list _buf) res.`1
                /\ res.`2 = (size _l + wots_sig) %% _r8] = 1%r.
proof.
by conseq a_LENN____absorb_avx2_ll (a_LENN____absorb_avx2_correct _l _buf _tb _r8). (* combine termination and correctness *)
qed.

(* Here we prove that a_KN____absorb_avx2 always terminates. *)
lemma a_KN____absorb_avx2_ll : islossless M.a_KN____absorb_avx2.
proof.
conseq a_KN_absorb_avx2_fips202 Avx2_KN.absorb_avx2_ll. (* termination of the FIPS 202 procedure *)
- by move=> &1 _; exists arg{1}.                        (* call it with the same arguments *)
by trivial.                                             (* nothing to carry over *)
qed.

(* Here we prove that if a_KN____absorb_avx2 terminates, its output is
   correct: the state has absorbed the k * n bytes of buf after _l, and
   is finished (padded with _tb) if _tb is not 0. *)
lemma a_KN____absorb_avx2_correct (_l : W8.t list) (_buf : W8.t Array_fors_roots.t) (_tb _r8 : int) :
  hoare [M.a_KN____absorb_avx2 :
           aT = size _l %% _r8 /\ buf = _buf /\ _RATE8 = _r8 /\ _TRAILB = _tb
           /\ pabsorb_spec_avx2 _r8 _l st /\ 0 <= _tb < 256
           ==>
           if _tb <> 0
           then absorb_spec_avx2 _r8 _tb (_l ++ Array_fors_roots.to_list _buf) res.`1
           else pabsorb_spec_avx2 _r8 (_l ++ Array_fors_roots.to_list _buf) res.`1
                /\ res.`2 = (size _l + fors_roots) %% _r8].
proof.
conseq a_KN_absorb_avx2_fips202 (Avx2_KN.absorb_avx2_h _l _buf _tb _r8). (* the FIPS 202 specification *)
- by move=> &1 h; exists arg{1}.                                         (* same arguments: same precondition *)
by move=> &1 &2 ->.                                                      (* equal results *)
qed.

(* Here we prove the overall statement: a_KN____absorb_avx2 terminates
   and its output is correct w.r.t. the specification. *)
lemma a_KN____absorb_avx2_ph (_l : W8.t list) (_buf : W8.t Array_fors_roots.t) (_tb _r8 : int) :
  phoare [M.a_KN____absorb_avx2 :
           aT = size _l %% _r8 /\ buf = _buf /\ _RATE8 = _r8 /\ _TRAILB = _tb
           /\ pabsorb_spec_avx2 _r8 _l st /\ 0 <= _tb < 256
           ==>
           if _tb <> 0
           then absorb_spec_avx2 _r8 _tb (_l ++ Array_fors_roots.to_list _buf) res.`1
           else pabsorb_spec_avx2 _r8 (_l ++ Array_fors_roots.to_list _buf) res.`1
                /\ res.`2 = (size _l + fors_roots) %% _r8] = 1%r.
proof.
by conseq a_KN____absorb_avx2_ll (a_KN____absorb_avx2_correct _l _buf _tb _r8). (* combine termination and correctness *)
qed.

(* Here we prove that a_N____squeeze_avx2 always terminates. *)
lemma a_N____squeeze_avx2_ll : islossless M.a_N____squeeze_avx2.
proof.
conseq a_N_squeeze_avx2_fips202 Avx2_N.squeeze_avx2_ll. (* termination of the FIPS 202 procedure *)
- by move=> &1 _; exists arg{1}.                        (* call it with the same arguments *)
by trivial.                                             (* nothing to carry over *)
qed.

(* Here we prove that if a_N____squeeze_avx2 terminates, its output is
   correct: the first n bytes the sponge squeezes out of the state. *)
lemma a_N____squeeze_avx2_correct (_buf : W8.t Array_spx_n.t) (_st : W256.t Array7.t) (_r8 : int) :
  hoare [M.a_N____squeeze_avx2 :
           buf = _buf /\ st = _st /\ _RATE8 = _r8 /\ 0 < _r8 <= 200 /\ stavx2INV _st
           ==>
           res.`1 = stavx2_from_st25 (st_i (stavx2_to_st25 _st) ((spx_n - 1) %/ _r8 + 1))
           /\ res.`2 = Array_spx_n.of_list W8.zero (SQUEEZE1600 _r8 spx_n (stavx2_to_st25 _st))].
proof.
conseq a_N_squeeze_avx2_fips202 (Avx2_N.squeeze_avx2_h _buf _st _r8). (* the FIPS 202 specification *)
- by move=> &1 h; exists arg{1}.                                      (* same arguments: same precondition *)
by move=> &1 &2 ->.                                                   (* equal results *)
qed.

(* Here we prove the overall statement: a_N____squeeze_avx2 terminates and
   its output is correct w.r.t. the specification. *)
lemma a_N____squeeze_avx2_ph (_buf : W8.t Array_spx_n.t) (_st : W256.t Array7.t) (_r8 : int) :
  phoare [M.a_N____squeeze_avx2 :
           buf = _buf /\ st = _st /\ _RATE8 = _r8 /\ 0 < _r8 <= 200 /\ stavx2INV _st
           ==>
           res.`1 = stavx2_from_st25 (st_i (stavx2_to_st25 _st) ((spx_n - 1) %/ _r8 + 1))
           /\ res.`2 = Array_spx_n.of_list W8.zero (SQUEEZE1600 _r8 spx_n (stavx2_to_st25 _st))] = 1%r.
proof.
by conseq a_N____squeeze_avx2_ll (a_N____squeeze_avx2_correct _buf _st _r8). (* combine termination and correctness *)
qed.

end KeccakShakeT.
