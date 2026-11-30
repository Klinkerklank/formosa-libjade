(*
 * Correctness of the SHAKE256 hash functions of the SHAKE parameter sets
 * (F, ...) against FIPS205_Hash, over the generic model SlhdsaShakeT.
 *
 * author: Dennis op 't Roodt 2026-11-30 (d.n.e.o.t.roodt@tue.nl)
 *)

require import AllCore List IntDiv.
from Jasmin require import JModel_x86.
require import Array7 Array8 Array12 Array25 Array32 WArray32 WArray48 WArray200 WArray800.
from CryptoSpecs require import FIPS202_SHA3_Spec Keccak1600_Spec.
from Keccak require import Keccak1600_ref Keccak1600_avx2.
require import Keccak1600_statebytes.
from Keccak require import Keccak1600_avx2x4.
require import JWordList.
require import Bytes FIPS202_Bytes FIPS205_Params FIPS205_Address FIPS205_Hash FIPS205_External.
require import AdrsBytes ThashX4Words SlhdsaShakeConstants.
require import Validate_Framing.
require SlhdsaShakeT AdrsShakeT KeccakShakeT.

abstract theory HashShakeT.

clone import SlhdsaShakeT.SlhdsaShakeT as R.
clone import AdrsShakeT.AdrsShakeT as AS with theory R <- R.
clone import KeccakShakeT.KeccakShakeT as KS with theory R <- R.

import Array_spx_n WArray_spx_n.

(* ------------------------------------------------------------------ *)
(* Facts about the parameter set                                      *)

(* Every parameter set of the family uses SHAKE (the first case of the
   hash functions of FIPS205_Hash). *)
lemma p_shake : p.`family = SHAKE.
proof.
case: p_family => [|[|[|[|[|]]]]] ->. (* one goal per parameter set *)
- by rewrite /slh_dsa_shake_128s.     (* SHAKE-128S *)
- by rewrite /slh_dsa_shake_128f.     (* SHAKE-128F *)
- by rewrite /slh_dsa_shake_192s.     (* SHAKE-192S *)
- by rewrite /slh_dsa_shake_192f.     (* SHAKE-192F *)
- by rewrite /slh_dsa_shake_256s.     (* SHAKE-256S *)
- by rewrite /slh_dsa_shake_256f.     (* SHAKE-256F *)
qed.

(* n is 16, 24 or 32 bytes. *)
lemma spx_n_bounds : 16 <= spx_n <= 32.
proof.
rewrite /spx_n.                       (* n is a field of p *)
case: p_family => [|[|[|[|[|]]]]] ->. (* one goal per parameter set *)
- by rewrite /slh_dsa_shake_128s.     (* SHAKE-128S *)
- by rewrite /slh_dsa_shake_128f.     (* SHAKE-128F *)
- by rewrite /slh_dsa_shake_192s.     (* SHAKE-192S *)
- by rewrite /slh_dsa_shake_192f.     (* SHAKE-192F *)
- by rewrite /slh_dsa_shake_256s.     (* SHAKE-256S *)
- by rewrite /slh_dsa_shake_256f.     (* SHAKE-256F *)
qed.

(* SHAKE256(M, 8n) of FIPS 202 is what a squeeze of n bytes returns from a
   state that has absorbed M with the SHAKE padding at rate 136. *)
lemma shake_squeeze (m : W8.t list) :
  SQUEEZE1600 136 spx_n (ABSORB1600 (W8.of_int 31) 136 m) = SHAKE256 m spx_n.
proof.
by rewrite /SHAKE256 /KECCAK1600 /c512_r8 /SHAKE_DS_BYTE. (* unfold SHAKE256 to the sponge *)
qed.

(* ------------------------------------------------------------------ *)
(* The steps every hash function shares                               *)

(* After PK.seed (n bytes), the next absorb continues at offset n. *)
lemma offset_pk (pk : W8.t Array_spx_n.t) :
  spx_n = size (Array_spx_n.to_list pk) %% 136.
proof.
have hn := spx_n_bounds.          (* n is 16, 24 or 32 *)
rewrite Array_spx_n.size_to_list. (* PK.seed has n bytes *)
smt(modz_small).                  (* n mod 136 = n *)
qed.

(* After PK.seed and ADRS (n + 32 bytes), the next absorb continues at
   offset n + 32. *)
lemma offset_pk_adrs (pk : W8.t Array_spx_n.t) (ab : W8.t Array32.t) :
  spx_n + 32 = size (Array_spx_n.to_list pk ++ Array32.to_list ab) %% 136.
proof.
have hn := spx_n_bounds.                                        (* n is 16, 24 or 32 *)
rewrite size_cat Array_spx_n.size_to_list Array32.size_to_list. (* n + 32 bytes so far *)
smt(modz_small).                                                (* (n + 32) mod 136 = n + 32 *)
qed.

(* After PK.seed, ADRS and one more n-byte input (2n + 32 bytes), the next
   absorb continues at offset 2n + 32. *)
lemma offset_pk_adrs_n (pk m : W8.t Array_spx_n.t) (ab : W8.t Array32.t) :
  2 * spx_n + 32
  = size (Array_spx_n.to_list pk ++ Array32.to_list ab ++ Array_spx_n.to_list m) %% 136.
proof.
have hn := spx_n_bounds.                                          (* n is 16, 24 or 32 *)
rewrite !size_cat !Array_spx_n.size_to_list Array32.size_to_list. (* 2n + 32 bytes so far *)
smt(modz_small).                                                  (* (2n + 32) mod 136 = 2n + 32 *)
qed.

(* A state that has absorbed x with the SHAKE padding is a well-formed AVX2
   state, as the squeeze requires. *)
lemma absorbed_inv (x : W8.t list) (st : W256.t Array7.t) :
  absorb_spec_avx2 136 31 x st => stavx2INV st.
proof.
rewrite /absorb_spec_avx2. (* st is the absorbed sponge state, in AVX2 layout *)
move=> ->.                 (* replace st by it *)
exact stavx2INV_from_st25. (* the layout of a sponge state is well formed *)
qed.

(* Squeezing n bytes out of a state that has absorbed x with the SHAKE
   padding gives SHAKE256(x, 8n) of FIPS 202. *)
lemma absorbed_squeeze (x : W8.t list) (st : W256.t Array7.t) :
  absorb_spec_avx2 136 31 x st =>
  Array_spx_n.to_list (Array_spx_n.of_list W8.zero (SQUEEZE1600 136 spx_n (stavx2_to_st25 st)))
  = SHAKE256 x spx_n.
proof.
rewrite /absorb_spec_avx2.     (* st is the absorbed sponge state, in AVX2 layout *)
move=> ->.                     (* replace st by it *)
rewrite stavx2_from_st25K.     (* back to the sponge state: ABSORB1600 of x *)
rewrite shake_squeeze.         (* squeezing it gives SHAKE256 of x *)
rewrite Array_spx_n.of_listK.  (* the output array holds those bytes ... *)
+ have hn := spx_n_bounds.     (* ... as there are n of them *)
  by rewrite size_SHAKE256 /#. (* SHAKE256 output has the requested length *)
by trivial.                    (* the bytes read back *)
qed.

(* F of FIPS 205, for the SHAKE sets, is SHAKE256 of FIPS 202. *)
lemma F_shake (pk a m1 : W8.t list) : F p pk a m1 = SHAKE256 (pk ++ a ++ m1) spx_n.
proof.
rewrite /F p_shake /=. (* the SHAKE case of F *)
rewrite -/spx_n.       (* p.`n is n *)
by rewrite shake256E.  (* FIPS205's shake256 is FIPS 202's SHAKE256 *)
qed.

(* PRF of FIPS 205, for the SHAKE sets, is SHAKE256 of FIPS 202. *)
lemma PRF_shake (pk sk a : W8.t list) : PRF p pk sk a = SHAKE256 (pk ++ a ++ sk) spx_n.
proof.
rewrite /PRF p_shake /=. (* the SHAKE case of PRF *)
rewrite -/spx_n.         (* p.`n is n *)
by rewrite shake256E.    (* FIPS205's shake256 is FIPS 202's SHAKE256 *)
qed.

(* H of FIPS 205, for the SHAKE sets, is SHAKE256 of FIPS 202. *)
lemma H_shake (pk a m2 : W8.t list) : H p pk a m2 = SHAKE256 (pk ++ a ++ m2) spx_n.
proof.
rewrite /H p_shake /=. (* the SHAKE case of H *)
rewrite -/spx_n.       (* p.`n is n *)
by rewrite shake256E.  (* FIPS205's shake256 is FIPS 202's SHAKE256 *)
qed.

(* T_l of FIPS 205, for the SHAKE sets, is SHAKE256 of FIPS 202. *)
lemma T_l_shake (pk a ml : W8.t list) : T_l p pk a ml = SHAKE256 (pk ++ a ++ ml) spx_n.
proof.
rewrite /T_l p_shake /=. (* the SHAKE case of T_l *)
rewrite -/spx_n.         (* p.`n is n *)
by rewrite shake256E.    (* FIPS205's shake256 is FIPS 202's SHAKE256 *)
qed.

(* ------------------------------------------------------------------ *)
(* F(PK.seed, ADRS, M1) = SHAKE256(PK.seed || ADRS || M1, 8n)          *)

(* Here we prove that f always terminates. *)
lemma f_ll : islossless M.f.
proof.
proc.                        (* replace the procedure by its body *)
call a_N____squeeze_avx2_ll. (* the squeeze terminates *)
call a_N____absorb_avx2_ll.  (* absorbing M1 terminates *)
call a_32____absorb_avx2_ll. (* absorbing ADRS terminates *)
call __adrs_to_bytes_ll.     (* writing ADRS as bytes terminates *)
call a_N____absorb_avx2_ll.  (* absorbing PK.seed terminates *)
call __state_init_avx2_ll.   (* the state initialisation terminates *)
auto.                        (* the remaining assignments terminate *)
qed.

(* Here we prove that if f terminates, its output is correct: F of
   FIPS 205 on PK.seed, the bytes of ADRS and M1 (f works in place: M1 is
   the input value of out). *)
lemma f_correct (_m1 _pk : W8.t Array_spx_n.t) (_a : W32.t Array8.t) :
  hoare [M.f :
           out = _m1 /\ pkseed = _pk /\ adrs = _a
           ==>
           Array_spx_n.to_list res
           = F p (Array_spx_n.to_list _pk) (adrs_bytes _a) (Array_spx_n.to_list _m1)].
proof.
proc.                                                                                                     (* replace the procedure by its body *)
ecall (a_N____squeeze_avx2_correct out st 136).                                                           (* the squeeze returns SQUEEZE1600 of the state *)
ecall (a_N____absorb_avx2_correct (Array_spx_n.to_list pkseed ++ Array32.to_list adrs_bytes) out 31 136). (* absorbing M1 with padding 0x1F finishes the absorption *)
ecall (a_32____absorb_avx2_correct (Array_spx_n.to_list pkseed) adrs_bytes 0 136).                        (* absorbing ADRS appends its 32 bytes *)
ecall (__adrs_to_bytes_correct adrs).                                                                     (* adrs_bytes holds the bytes of ADRS *)
ecall (a_N____absorb_avx2_correct [] pkseed 0 136).                                                       (* absorbing PK.seed appends its n bytes *)
ecall (__state_init_avx2_correct).                                                                        (* the state starts empty *)
auto.                                                                                                     (* only logic is left: chain the specifications *)
move=> &hr [-> [-> ->]] st0 hst0.                                                                         (* the inputs, and the empty state st0 *)
split => // hst0'.                                                                                        (* st0 is the empty state the first absorb expects *)
move=> [st1 a1] /= [h1 ha1] adrsb hadrsb.                                                                 (* after PK.seed: state st1; the ADRS bytes adrsb *)
split; first by split => //; exact offset_pk.                                                             (* the ADRS absorb continues at offset n, from st1 *)
move=> hpre2 [st2 a2] /= [h2 ha2].                                                                        (* after ADRS: state st2 *)
split; first by split => //; exact offset_pk_adrs.                                                        (* the M1 absorb continues at offset n + 32, from st2 *)
move=> hpre3 [st3 a3] /= hfin.                                                                            (* after M1: the finished state *)
split; first exact (absorbed_inv _ _ hfin).                                                               (* the squeeze gets a well-formed state *)
move=> hinv [stf outf] /= [hstf ->].                                                                      (* the squeezed output *)
rewrite (absorbed_squeeze _ _ hfin).                                                                      (* it is SHAKE256 of everything absorbed *)
rewrite hadrsb.                                                                                           (* the ADRS bytes are adrs_bytes _a *)
by rewrite F_shake.                                                                                       (* which is the spec's F *)
qed.

(* Here we prove the overall statement: f terminates and its output is
   correct w.r.t. the specification. *)
lemma f_ph (_m1 _pk : W8.t Array_spx_n.t) (_a : W32.t Array8.t) :
  phoare [M.f :
           out = _m1 /\ pkseed = _pk /\ adrs = _a
           ==>
           Array_spx_n.to_list res
           = F p (Array_spx_n.to_list _pk) (adrs_bytes _a) (Array_spx_n.to_list _m1)] = 1%r.
proof.
by conseq f_ll (f_correct _m1 _pk _a). (* combine termination and correctness *)
qed.

(* Here we prove that __F always terminates. *)
lemma __F_ll : islossless M.__F.
proof.
proc.      (* replace the procedure by its body *)
wp.        (* step back over the copy after the call *)
call f_ll. (* f terminates *)
auto.      (* the copies before the call terminate *)
qed.

(* Here we prove that if __F terminates, its output is correct: F of
   FIPS 205, as for f, which it calls. *)
lemma __F_correct (_m1 _pk : W8.t Array_spx_n.t) (_a : W32.t Array8.t) :
  hoare [M.__F :
           out = _m1 /\ pkseed = _pk /\ adrs = _a
           ==>
           Array_spx_n.to_list res
           = F p (Array_spx_n.to_list _pk) (adrs_bytes _a) (Array_spx_n.to_list _m1)].
proof.
proc.                              (* replace the procedure by its body *)
wp.                                (* step back over the copy after the call *)
ecall (f_correct out pkseed adrs). (* f computes F *)
auto.                              (* the copies keep the arguments *)
qed.

(* Here we prove the overall statement: __F terminates and its output is
   correct w.r.t. the specification. *)
lemma __F_ph (_m1 _pk : W8.t Array_spx_n.t) (_a : W32.t Array8.t) :
  phoare [M.__F :
           out = _m1 /\ pkseed = _pk /\ adrs = _a
           ==>
           Array_spx_n.to_list res
           = F p (Array_spx_n.to_list _pk) (adrs_bytes _a) (Array_spx_n.to_list _m1)] = 1%r.
proof.
by conseq __F_ll (__F_correct _m1 _pk _a). (* combine termination and correctness *)
qed.

(* ------------------------------------------------------------------ *)
(* PRF(PK.seed, SK.seed, ADRS) = SHAKE256(PK.seed || ADRS || SK.seed, 8n) *)

(* Here we prove that pRF always terminates. *)
lemma pRF_ll : islossless M.pRF.
proof.
proc.                        (* replace the procedure by its body *)
call a_N____squeeze_avx2_ll. (* the squeeze terminates *)
call a_N____absorb_avx2_ll.  (* absorbing SK.seed terminates *)
call a_32____absorb_avx2_ll. (* absorbing ADRS terminates *)
call __adrs_to_bytes_ll.     (* writing ADRS as bytes terminates *)
call a_N____absorb_avx2_ll.  (* absorbing PK.seed terminates *)
call __state_init_avx2_ll.   (* the state initialisation terminates *)
auto.                        (* the remaining assignments terminate *)
qed.

(* Here we prove that if pRF terminates, its output is correct: PRF of
   FIPS 205 on PK.seed, SK.seed and the bytes of ADRS. *)
lemma pRF_correct (_pk _sk : W8.t Array_spx_n.t) (_a : W32.t Array8.t) :
  hoare [M.pRF :
           pkseed = _pk /\ skseed = _sk /\ adrs = _a
           ==>
           Array_spx_n.to_list res
           = PRF p (Array_spx_n.to_list _pk) (Array_spx_n.to_list _sk) (adrs_bytes _a)].
proof.
proc.                                                                                                        (* replace the procedure by its body *)
ecall (a_N____squeeze_avx2_correct out st 136).                                                              (* the squeeze returns SQUEEZE1600 of the state *)
ecall (a_N____absorb_avx2_correct (Array_spx_n.to_list pkseed ++ Array32.to_list adrs_bytes) skseed 31 136). (* absorbing SK.seed with padding 0x1F finishes the absorption *)
ecall (a_32____absorb_avx2_correct (Array_spx_n.to_list pkseed) adrs_bytes 0 136).                           (* absorbing ADRS appends its 32 bytes *)
ecall (__adrs_to_bytes_correct adrs).                                                                        (* adrs_bytes holds the bytes of ADRS *)
ecall (a_N____absorb_avx2_correct [] pkseed 0 136).                                                          (* absorbing PK.seed appends its n bytes *)
ecall (__state_init_avx2_correct).                                                                           (* the state starts empty *)
auto.                                                                                                        (* only logic is left: chain the specifications *)
move=> &hr [-> [-> ->]] st0 hst0.                                                                            (* the inputs, and the empty state st0 *)
split => // hst0'.                                                                                           (* st0 is the empty state the first absorb expects *)
move=> [st1 a1] /= [h1 ha1] adrsb hadrsb.                                                                    (* after PK.seed: state st1; the ADRS bytes adrsb *)
split; first by split => //; exact offset_pk.                                                                (* the ADRS absorb continues at offset n, from st1 *)
move=> hpre2 [st2 a2] /= [h2 ha2].                                                                           (* after ADRS: state st2 *)
split; first by split => //; exact offset_pk_adrs.                                                           (* the SK.seed absorb continues at offset n + 32, from st2 *)
move=> hpre3 [st3 a3] /= hfin.                                                                               (* after SK.seed: the finished state *)
split; first exact (absorbed_inv _ _ hfin).                                                                  (* the squeeze gets a well-formed state *)
move=> hinv [stf outf] /= [hstf ->].                                                                         (* the squeezed output *)
rewrite (absorbed_squeeze _ _ hfin).                                                                         (* it is SHAKE256 of everything absorbed *)
rewrite hadrsb.                                                                                              (* the ADRS bytes are adrs_bytes _a *)
by rewrite PRF_shake.                                                                                        (* which is the spec's PRF *)
qed.

(* Here we prove the overall statement: pRF terminates and its output is
   correct w.r.t. the specification. *)
lemma pRF_ph (_pk _sk : W8.t Array_spx_n.t) (_a : W32.t Array8.t) :
  phoare [M.pRF :
           pkseed = _pk /\ skseed = _sk /\ adrs = _a
           ==>
           Array_spx_n.to_list res
           = PRF p (Array_spx_n.to_list _pk) (Array_spx_n.to_list _sk) (adrs_bytes _a)] = 1%r.
proof.
by conseq pRF_ll (pRF_correct _pk _sk _a). (* combine termination and correctness *)
qed.

(* Here we prove that __PRF always terminates. *)
lemma __PRF_ll : islossless M.__PRF.
proof.
proc.        (* replace the procedure by its body *)
wp.          (* step back over the copy after the call *)
call pRF_ll. (* pRF terminates *)
auto.        (* the copies before the call terminate *)
qed.

(* Here we prove that if __PRF terminates, its output is correct: PRF of
   FIPS 205, as for pRF, which it calls. *)
lemma __PRF_correct (_pk _sk : W8.t Array_spx_n.t) (_a : W32.t Array8.t) :
  hoare [M.__PRF :
           pkseed = _pk /\ skseed = _sk /\ adrs = _a
           ==>
           Array_spx_n.to_list res
           = PRF p (Array_spx_n.to_list _pk) (Array_spx_n.to_list _sk) (adrs_bytes _a)].
proof.
proc.                                   (* replace the procedure by its body *)
wp.                                     (* step back over the copy after the call *)
ecall (pRF_correct pkseed skseed adrs). (* pRF computes PRF *)
auto.                                   (* the copies keep the arguments *)
qed.

(* Here we prove the overall statement: __PRF terminates and its output is
   correct w.r.t. the specification. *)
lemma __PRF_ph (_pk _sk : W8.t Array_spx_n.t) (_a : W32.t Array8.t) :
  phoare [M.__PRF :
           pkseed = _pk /\ skseed = _sk /\ adrs = _a
           ==>
           Array_spx_n.to_list res
           = PRF p (Array_spx_n.to_list _pk) (Array_spx_n.to_list _sk) (adrs_bytes _a)] = 1%r.
proof.
by conseq __PRF_ll (__PRF_correct _pk _sk _a). (* combine termination and correctness *)
qed.

(* ------------------------------------------------------------------ *)
(* H(PK.seed, ADRS, M2) = SHAKE256(PK.seed || ADRS || M2, 8n)          *)

(* Here we prove that h always terminates. *)
lemma h_ll : islossless M.h.
proof.
proc.                        (* replace the procedure by its body *)
call a_N____squeeze_avx2_ll. (* the squeeze terminates *)
call a_N____absorb_avx2_ll.  (* absorbing the second half of M2 terminates *)
call a_N____absorb_avx2_ll.  (* absorbing the first half of M2 terminates *)
call a_32____absorb_avx2_ll. (* absorbing ADRS terminates *)
call __adrs_to_bytes_ll.     (* writing ADRS as bytes terminates *)
call a_N____absorb_avx2_ll.  (* absorbing PK.seed terminates *)
call __state_init_avx2_ll.   (* the state initialisation terminates *)
auto.                        (* the remaining assignments terminate *)
qed.

(* Here we prove that if h terminates, its output is correct: H of
   FIPS 205 on PK.seed, the bytes of ADRS and M2, given as its two n-byte
   halves in1 and in2. *)
lemma h_correct (_pk _m2a _m2b : W8.t Array_spx_n.t) (_a : W32.t Array8.t) :
  hoare [M.h :
           pkseed = _pk /\ adrs = _a /\ in1 = _m2a /\ in2 = _m2b
           ==>
           Array_spx_n.to_list res
           = H p (Array_spx_n.to_list _pk) (adrs_bytes _a)
                 (Array_spx_n.to_list _m2a ++ Array_spx_n.to_list _m2b)].
proof.
proc.                                                                                                                                (* replace the procedure by its body *)
ecall (a_N____squeeze_avx2_correct out st 136).                                                                                      (* the squeeze returns SQUEEZE1600 of the state *)
ecall (a_N____absorb_avx2_correct (Array_spx_n.to_list pkseed ++ Array32.to_list adrs_bytes ++ Array_spx_n.to_list in1) in2 31 136). (* absorbing in2 with padding 0x1F finishes the absorption *)
ecall (a_N____absorb_avx2_correct (Array_spx_n.to_list pkseed ++ Array32.to_list adrs_bytes) in1 0 136).                             (* absorbing in1 appends its n bytes *)
ecall (a_32____absorb_avx2_correct (Array_spx_n.to_list pkseed) adrs_bytes 0 136).                                                   (* absorbing ADRS appends its 32 bytes *)
ecall (__adrs_to_bytes_correct adrs).                                                                                                (* adrs_bytes holds the bytes of ADRS *)
ecall (a_N____absorb_avx2_correct [] pkseed 0 136).                                                                                  (* absorbing PK.seed appends its n bytes *)
ecall (__state_init_avx2_correct).                                                                                                   (* the state starts empty *)
auto.                                                                                                                                (* only logic is left: chain the specifications *)
move=> &hr [-> [-> [-> ->]]] st0 hst0.                                                                                               (* the inputs, and the empty state st0 *)
split => // hst0'.                                                                                                                   (* st0 is the empty state the first absorb expects *)
move=> [st1 a1] /= [h1 ha1] adrsb hadrsb.                                                                                            (* after PK.seed: state st1; the ADRS bytes adrsb *)
split; first by split => //; exact offset_pk.                                                                                        (* the ADRS absorb continues at offset n, from st1 *)
move=> hpre2 [st2 a2] /= [h2 ha2].                                                                                                   (* after ADRS: state st2 *)
split; first by split => //; exact offset_pk_adrs.                                                                                   (* the in1 absorb continues at offset n + 32, from st2 *)
move=> hpre3 [st3 a3] /= [h3 ha3].                                                                                                   (* after in1: state st3 *)
split; first by split => //; exact offset_pk_adrs_n.                                                                                 (* the in2 absorb continues at offset 2n + 32, from st3 *)
move=> hpre4 [st4 a4] /= hfin.                                                                                                       (* after in2: the finished state *)
split; first exact (absorbed_inv _ _ hfin).                                                                                          (* the squeeze gets a well-formed state *)
move=> hinv [stf outf] /= [hstf ->].                                                                                                 (* the squeezed output *)
rewrite (absorbed_squeeze _ _ hfin).                                                                                                 (* it is SHAKE256 of everything absorbed *)
rewrite hadrsb.                                                                                                                      (* the ADRS bytes are adrs_bytes _a *)
by rewrite H_shake !catA.                                                                                                            (* which is the spec's H, grouped the same way *)
qed.

(* Here we prove the overall statement: h terminates and its output is
   correct w.r.t. the specification. *)
lemma h_ph (_pk _m2a _m2b : W8.t Array_spx_n.t) (_a : W32.t Array8.t) :
  phoare [M.h :
           pkseed = _pk /\ adrs = _a /\ in1 = _m2a /\ in2 = _m2b
           ==>
           Array_spx_n.to_list res
           = H p (Array_spx_n.to_list _pk) (adrs_bytes _a)
                 (Array_spx_n.to_list _m2a ++ Array_spx_n.to_list _m2b)] = 1%r.
proof.
by conseq h_ll (h_correct _pk _m2a _m2b _a). (* combine termination and correctness *)
qed.

(* Here we prove that __H always terminates. *)
lemma __H_ll : islossless M.__H.
proof.
proc.      (* replace the procedure by its body *)
wp.        (* step back over the copy after the call *)
call h_ll. (* h terminates *)
auto.      (* the copies before the call terminate *)
qed.

(* Here we prove that if __H terminates, its output is correct: H of
   FIPS 205, as for h, which it calls. *)
lemma __H_correct (_pk _m2a _m2b : W8.t Array_spx_n.t) (_a : W32.t Array8.t) :
  hoare [M.__H :
           pkseed = _pk /\ adrs = _a /\ in1 = _m2a /\ in2 = _m2b
           ==>
           Array_spx_n.to_list res
           = H p (Array_spx_n.to_list _pk) (adrs_bytes _a)
                 (Array_spx_n.to_list _m2a ++ Array_spx_n.to_list _m2b)].
proof.
proc.                                  (* replace the procedure by its body *)
wp.                                    (* step back over the copy after the call *)
ecall (h_correct pkseed in1 in2 adrs). (* h computes H *)
auto.                                  (* the copies keep the arguments *)
qed.

(* Here we prove the overall statement: __H terminates and its output is
   correct w.r.t. the specification. *)
lemma __H_ph (_pk _m2a _m2b : W8.t Array_spx_n.t) (_a : W32.t Array8.t) :
  phoare [M.__H :
           pkseed = _pk /\ adrs = _a /\ in1 = _m2a /\ in2 = _m2b
           ==>
           Array_spx_n.to_list res
           = H p (Array_spx_n.to_list _pk) (adrs_bytes _a)
                 (Array_spx_n.to_list _m2a ++ Array_spx_n.to_list _m2b)] = 1%r.
proof.
by conseq __H_ll (__H_correct _pk _m2a _m2b _a). (* combine termination and correctness *)
qed.

(* ------------------------------------------------------------------ *)
(* T_len(PK.seed, ADRS, M_len) = SHAKE256(PK.seed || ADRS || M_len, 8n) *)

(* Here we prove that t_len always terminates. *)
lemma t_len_ll : islossless M.t_len.
proof.
proc.                          (* replace the procedure by its body *)
call a_N____squeeze_avx2_ll.   (* the squeeze terminates *)
call a_LENN____absorb_avx2_ll. (* absorbing the chain values terminates *)
call a_32____absorb_avx2_ll.   (* absorbing ADRS terminates *)
call __adrs_to_bytes_ll.       (* writing ADRS as bytes terminates *)
call a_N____absorb_avx2_ll.    (* absorbing PK.seed terminates *)
call __state_init_avx2_ll.     (* the state initialisation terminates *)
auto.                          (* the remaining assignments terminate *)
qed.

(* Here we prove that if t_len terminates, its output is correct: T_l of
   FIPS 205 (l = len) on PK.seed, the bytes of ADRS and the len * n bytes
   of the WOTS+ chain values. *)
lemma t_len_correct (_pk : W8.t Array_spx_n.t) (_ml : W8.t Array_wots_sig.t) (_a : W32.t Array8.t) :
  hoare [M.t_len :
           pkseed = _pk /\ adrs = _a /\ chains = _ml
           ==>
           Array_spx_n.to_list res
           = T_l p (Array_spx_n.to_list _pk) (adrs_bytes _a) (Array_wots_sig.to_list _ml)].
proof.
proc.                                                                                                           (* replace the procedure by its body *)
ecall (a_N____squeeze_avx2_correct out st 136).                                                                 (* the squeeze returns SQUEEZE1600 of the state *)
ecall (a_LENN____absorb_avx2_correct (Array_spx_n.to_list pkseed ++ Array32.to_list adrs_bytes) chains 31 136). (* absorbing the chain values with padding 0x1F finishes the absorption *)
ecall (a_32____absorb_avx2_correct (Array_spx_n.to_list pkseed) adrs_bytes 0 136).                              (* absorbing ADRS appends its 32 bytes *)
ecall (__adrs_to_bytes_correct adrs).                                                                           (* adrs_bytes holds the bytes of ADRS *)
ecall (a_N____absorb_avx2_correct [] pkseed 0 136).                                                             (* absorbing PK.seed appends its n bytes *)
ecall (__state_init_avx2_correct).                                                                              (* the state starts empty *)
auto.                                                                                                           (* only logic is left: chain the specifications *)
move=> &hr [-> [-> ->]] st0 hst0.                                                                               (* the inputs, and the empty state st0 *)
split => // hst0'.                                                                                              (* st0 is the empty state the first absorb expects *)
move=> [st1 a1] /= [h1 ha1] adrsb hadrsb.                                                                       (* after PK.seed: state st1; the ADRS bytes adrsb *)
split; first by split => //; exact offset_pk.                                                                   (* the ADRS absorb continues at offset n, from st1 *)
move=> hpre2 [st2 a2] /= [h2 ha2].                                                                              (* after ADRS: state st2 *)
split; first by split => //; exact offset_pk_adrs.                                                              (* the chain values absorb continues at offset n + 32, from st2 *)
move=> hpre3 [st3 a3] /= hfin.                                                                                  (* after chain values: the finished state *)
split; first exact (absorbed_inv _ _ hfin).                                                                     (* the squeeze gets a well-formed state *)
move=> hinv [stf outf] /= [hstf ->].                                                                            (* the squeezed output *)
rewrite (absorbed_squeeze _ _ hfin).                                                                            (* it is SHAKE256 of everything absorbed *)
rewrite hadrsb.                                                                                                 (* the ADRS bytes are adrs_bytes _a *)
by rewrite T_l_shake.                                                                                           (* which is the spec's T *)
qed.

(* Here we prove the overall statement: t_len terminates and its output
   is correct w.r.t. the specification. *)
lemma t_len_ph (_pk : W8.t Array_spx_n.t) (_ml : W8.t Array_wots_sig.t) (_a : W32.t Array8.t) :
  phoare [M.t_len :
           pkseed = _pk /\ adrs = _a /\ chains = _ml
           ==>
           Array_spx_n.to_list res
           = T_l p (Array_spx_n.to_list _pk) (adrs_bytes _a) (Array_wots_sig.to_list _ml)] = 1%r.
proof.
by conseq t_len_ll (t_len_correct _pk _ml _a). (* combine termination and correctness *)
qed.

(* Here we prove that __T_len always terminates. *)
lemma __T_len_ll : islossless M.__T_len.
proof.
proc.          (* replace the procedure by its body *)
wp.            (* step back over the copy after the call *)
call t_len_ll. (* t_len terminates *)
auto.          (* the copies before the call terminate *)
qed.

(* Here we prove that if __T_len terminates, its output is correct: T_l of
   FIPS 205, as for t_len, which it calls. *)
lemma __T_len_correct (_pk : W8.t Array_spx_n.t) (_ml : W8.t Array_wots_sig.t) (_a : W32.t Array8.t) :
  hoare [M.__T_len :
           pkseed = _pk /\ adrs = _a /\ chains = _ml
           ==>
           Array_spx_n.to_list res
           = T_l p (Array_spx_n.to_list _pk) (adrs_bytes _a) (Array_wots_sig.to_list _ml)].
proof.
proc.                                     (* replace the procedure by its body *)
wp.                                       (* step back over the copy after the call *)
ecall (t_len_correct pkseed chains adrs). (* t_len computes T_l *)
auto.                                     (* the copies keep the arguments *)
qed.

(* Here we prove the overall statement: __T_len terminates and its output
   is correct w.r.t. the specification. *)
lemma __T_len_ph (_pk : W8.t Array_spx_n.t) (_ml : W8.t Array_wots_sig.t) (_a : W32.t Array8.t) :
  phoare [M.__T_len :
           pkseed = _pk /\ adrs = _a /\ chains = _ml
           ==>
           Array_spx_n.to_list res
           = T_l p (Array_spx_n.to_list _pk) (adrs_bytes _a) (Array_wots_sig.to_list _ml)] = 1%r.
proof.
by conseq __T_len_ll (__T_len_correct _pk _ml _a). (* combine termination and correctness *)
qed.

(* ------------------------------------------------------------------ *)
(* T_k(PK.seed, ADRS, M_k) = SHAKE256(PK.seed || ADRS || M_k, 8n)     *)

(* Here we prove that t_k always terminates. *)
lemma t_k_ll : islossless M.t_k.
proof.
proc.                        (* replace the procedure by its body *)
call a_N____squeeze_avx2_ll. (* the squeeze terminates *)
call a_KN____absorb_avx2_ll. (* absorbing the FORS roots terminates *)
call a_32____absorb_avx2_ll. (* absorbing ADRS terminates *)
call __adrs_to_bytes_ll.     (* writing ADRS as bytes terminates *)
call a_N____absorb_avx2_ll.  (* absorbing PK.seed terminates *)
call __state_init_avx2_ll.   (* the state initialisation terminates *)
auto.                        (* the remaining assignments terminate *)
qed.

(* Here we prove that if t_k terminates, its output is correct: T_l of
   FIPS 205 (l = k) on PK.seed, the bytes of ADRS and the k * n bytes of
   the FORS roots. *)
lemma t_k_correct (_pk : W8.t Array_spx_n.t) (_ml : W8.t Array_fors_roots.t) (_a : W32.t Array8.t) :
  hoare [M.t_k :
           pkseed = _pk /\ adrs = _a /\ roots = _ml
           ==>
           Array_spx_n.to_list res
           = T_l p (Array_spx_n.to_list _pk) (adrs_bytes _a) (Array_fors_roots.to_list _ml)].
proof.
proc.                                                                                                        (* replace the procedure by its body *)
ecall (a_N____squeeze_avx2_correct out st 136).                                                              (* the squeeze returns SQUEEZE1600 of the state *)
ecall (a_KN____absorb_avx2_correct (Array_spx_n.to_list pkseed ++ Array32.to_list adrs_bytes) roots 31 136). (* absorbing the roots with padding 0x1F finishes the absorption *)
ecall (a_32____absorb_avx2_correct (Array_spx_n.to_list pkseed) adrs_bytes 0 136).                           (* absorbing ADRS appends its 32 bytes *)
ecall (__adrs_to_bytes_correct adrs).                                                                        (* adrs_bytes holds the bytes of ADRS *)
ecall (a_N____absorb_avx2_correct [] pkseed 0 136).                                                          (* absorbing PK.seed appends its n bytes *)
ecall (__state_init_avx2_correct).                                                                           (* the state starts empty *)
auto.                                                                                                        (* only logic is left: chain the specifications *)
move=> &hr [-> [-> ->]] st0 hst0.                                                                            (* the inputs, and the empty state st0 *)
split => // hst0'.                                                                                           (* st0 is the empty state the first absorb expects *)
move=> [st1 a1] /= [h1 ha1] adrsb hadrsb.                                                                    (* after PK.seed: state st1; the ADRS bytes adrsb *)
split; first by split => //; exact offset_pk.                                                                (* the ADRS absorb continues at offset n, from st1 *)
move=> hpre2 [st2 a2] /= [h2 ha2].                                                                           (* after ADRS: state st2 *)
split; first by split => //; exact offset_pk_adrs.                                                           (* the roots absorb continues at offset n + 32, from st2 *)
move=> hpre3 [st3 a3] /= hfin.                                                                               (* after roots: the finished state *)
split; first exact (absorbed_inv _ _ hfin).                                                                  (* the squeeze gets a well-formed state *)
move=> hinv [stf outf] /= [hstf ->].                                                                         (* the squeezed output *)
rewrite (absorbed_squeeze _ _ hfin).                                                                         (* it is SHAKE256 of everything absorbed *)
rewrite hadrsb.                                                                                              (* the ADRS bytes are adrs_bytes _a *)
by rewrite T_l_shake.                                                                                        (* which is the spec's T *)
qed.

(* Here we prove the overall statement: t_k terminates and its output
   is correct w.r.t. the specification. *)
lemma t_k_ph (_pk : W8.t Array_spx_n.t) (_ml : W8.t Array_fors_roots.t) (_a : W32.t Array8.t) :
  phoare [M.t_k :
           pkseed = _pk /\ adrs = _a /\ roots = _ml
           ==>
           Array_spx_n.to_list res
           = T_l p (Array_spx_n.to_list _pk) (adrs_bytes _a) (Array_fors_roots.to_list _ml)] = 1%r.
proof.
by conseq t_k_ll (t_k_correct _pk _ml _a). (* combine termination and correctness *)
qed.

(* Here we prove that __T_k always terminates. *)
lemma __T_k_ll : islossless M.__T_k.
proof.
proc.        (* replace the procedure by its body *)
wp.          (* step back over the copy after the call *)
call t_k_ll. (* t_k terminates *)
auto.        (* the copies before the call terminate *)
qed.

(* Here we prove that if __T_k terminates, its output is correct: T_l of
   FIPS 205, as for t_k, which it calls. *)
lemma __T_k_correct (_pk : W8.t Array_spx_n.t) (_ml : W8.t Array_fors_roots.t) (_a : W32.t Array8.t) :
  hoare [M.__T_k :
           pkseed = _pk /\ adrs = _a /\ roots = _ml
           ==>
           Array_spx_n.to_list res
           = T_l p (Array_spx_n.to_list _pk) (adrs_bytes _a) (Array_fors_roots.to_list _ml)].
proof.
proc.                                  (* replace the procedure by its body *)
wp.                                    (* step back over the copy after the call *)
ecall (t_k_correct pkseed roots adrs). (* t_k computes T_l *)
auto.                                  (* the copies keep the arguments *)
qed.

(* Here we prove the overall statement: __T_k terminates and its output
   is correct w.r.t. the specification. *)
lemma __T_k_ph (_pk : W8.t Array_spx_n.t) (_ml : W8.t Array_fors_roots.t) (_a : W32.t Array8.t) :
  phoare [M.__T_k :
           pkseed = _pk /\ adrs = _a /\ roots = _ml
           ==>
           Array_spx_n.to_list res
           = T_l p (Array_spx_n.to_list _pk) (adrs_bytes _a) (Array_fors_roots.to_list _ml)] = 1%r.
proof.
by conseq __T_k_ll (__T_k_correct _pk _ml _a). (* combine termination and correctness *)
qed.

(* n is one of 16, 24 and 32: the three code paths of h_msg. *)
lemma spx_n_cases : spx_n = 16 \/ spx_n = 24 \/ spx_n = 32.
proof.
rewrite /spx_n.                       (* n is a field of p *)
case: p_family => [|[|[|[|[|]]]]] ->. (* one goal per parameter set *)
- by rewrite /slh_dsa_shake_128s.     (* SHAKE-128S *)
- by rewrite /slh_dsa_shake_128f.     (* SHAKE-128F *)
- by rewrite /slh_dsa_shake_192s.     (* SHAKE-192S *)
- by rewrite /slh_dsa_shake_192f.     (* SHAKE-192F *)
- by rewrite /slh_dsa_shake_256s.     (* SHAKE-256S *)
- by rewrite /slh_dsa_shake_256f.     (* SHAKE-256F *)
qed.

(* The bytes h_msg writes into the empty state before the context: R,
   PK.seed, PK.root, and 0 || |ctx| (the first two bytes of M'). *)
op hmsg_prefix (r pk root : W8.t Array_spx_n.t) (cl : W64.t) : W8.t list =
  Array_spx_n.to_list r ++ Array_spx_n.to_list pk ++ Array_spx_n.to_list root
  ++ [W8.zero; truncateu8 cl].

(* A state that has absorbed nothing is the zero state. *)
lemma pabsorb_nil_st0 (st : W64.t Array25.t) :
  pabsorb_spec_ref 136 [] st => st = st0.
proof.
rewrite /pabsorb_spec_ref.                        (* the absorbed blocks and the remaining bytes of [] *)
move=> [_ ->].                                    (* replace st by them *)
rewrite chunk0 //=.                               (* [] has no full blocks *)
rewrite /stateabsorb_iblocks /= /chunkremains /=. (* nothing is absorbed, nothing remains *)
by rewrite addstate_st0 bytes2state0.             (* the zero state plus nothing is the zero state *)
qed.

(* stwordsK of the FIPS 202 development, in the eta-expanded form in which
   the model reads a state back as bytes. *)
lemma stwordsK' (x : WArray200.t) : WArray200.init64 (fun i => (stwords x).[i]) = x.
proof.
exact (stwordsK x). (* the same statement, up to eta *)
qed.

(* Byte k of the zero state, read as bytes, is zero. *)
lemma st0_bytes (k : int) : 0 <= k < 200 => (stbytes st0).[k] = W8.zero.
proof.
move=> hk.                                      (* a byte position of the state *)
rewrite /WArray200.init64 WArray200.initiE //=. (* the byte as a byte of word k / 8 *)
rewrite /st0 Array25.initiE 1:/# /=.            (* every word of st0 is zero *)
by rewrite W8u8.get_zero.                       (* and every byte of the zero word is zero *)
qed.

(* Byte i of the list of an n-byte array is byte i of the array. *)
lemma nth_to_list_n (a : W8.t Array_spx_n.t) (i : int) :
  0 <= i < spx_n => nth W8.zero (Array_spx_n.to_list a) i = a.[i].
proof.
move=> hi.                                (* a position in the array *)
rewrite (nth_change_dfl witness).         (* the default element does not matter ... *)
+ by rewrite Array_spx_n.size_to_list /#. (* ... inside the list *)
exact Array_spx_n.get_to_list.            (* nth of to_list is the array read *)
qed.

(* Byte i of the prefix: R, PK.seed and PK.root at offsets 0, n and 2n,
   then 0 and the context length. *)
lemma nth_hmsg_prefix (r pk root : W8.t Array_spx_n.t) (cl : W64.t) (i : int) :
  0 <= i =>
  nth W8.zero (hmsg_prefix r pk root cl) i
  = if i < spx_n then r.[i]
    else if i < 2 * spx_n then pk.[i - spx_n]
    else if i < 3 * spx_n then root.[i - 2 * spx_n]
    else if i = 3 * spx_n then W8.zero
    else if i = 3 * spx_n + 1 then truncateu8 cl
    else W8.zero.
proof.
move=> hi.                                   (* a position in the prefix *)
have hn := ge0_spx_n.                        (* n is nonnegative *)
rewrite /hmsg_prefix -!catA.                 (* R ++ (PK.seed ++ (PK.root ++ the two bytes)) *)
rewrite nth_cat Array_spx_n.size_to_list /=. (* in R, or after it? *)
case: (i < spx_n) => h1.                     (* in R, or after it? *)
- by rewrite nth_to_list_n /#.               (* in R *)
rewrite nth_cat Array_spx_n.size_to_list /=. (* in PK.seed, or after it? *)
case: (i - spx_n < spx_n) => h2.             (* in PK.seed, or after it? *)
- by rewrite nth_to_list_n /#.               (* in PK.seed *)
rewrite nth_cat Array_spx_n.size_to_list /=. (* in PK.root, or after it? *)
case: (i - spx_n - spx_n < spx_n) => h3.     (* in PK.root, or after it? *)
- by rewrite nth_to_list_n /#.               (* in PK.root *)
case: (i = 3 * spx_n) => h4.                 (* the byte 0? *)
- by rewrite h4 /= /#.                       (* the byte 0 *)
case: (i = 3 * spx_n + 1) => h5.             (* the context length? *)
- by rewrite h5 /= /#.                       (* the context length *)
smt().                                       (* past the end: zero on both sides *)
qed.

(* The zero state is the state whose bytes are the empty list, padded with
   zeros. *)
lemma st0_of_list_nil : st0 = stwords (WArray200.of_list []).
proof.
apply stbytes_inj.                 (* compare the two states as bytes *)
rewrite stwordsK.                  (* the right side as bytes is the padded empty list *)
apply WArray200.tP => k hk.        (* byte by byte: byte k *)
rewrite WArray200.get_of_list //=. (* byte k of the padded empty list is zero *)
by rewrite st0_bytes.              (* and so is byte k of the zero state *)
qed.

(* Writing byte m of a list P after its first m bytes (padded with zeros)
   gives its first m + 1 bytes: one step of a byte-copy loop. *)
lemma of_list_take_step (P : W8.t list) (m : int) :
  0 <= m < 200 => m < size P =>
  (WArray200.of_list (take m P)).[m <- nth W8.zero P m] = WArray200.of_list (take (m + 1) P).
proof.
move=> hm hP.                      (* a position inside the state and inside P *)
apply WArray200.tP => k hk.        (* byte by byte: byte k *)
rewrite WArray200.get_setE //.     (* byte k after the write *)
rewrite !WArray200.get_of_list //. (* byte k of the two padded lists *)
case: (k = m) => [-> | hne].       (* the byte just written, or another *)
- by rewrite /= nth_take /#.       (* byte m of the longer prefix is byte m of P *)
case: (k < m) => hlt.              (* another byte: an earlier one ... *)
- smt(nth_take).                   (* ... is byte k of P in both prefixes *)
smt(nth_default size_take).        (* a later one is zero in both *)
qed.

(* Byte j of a 128-bit read at the start of a 16-byte array is byte j of
   the array. *)
lemma get128_bytes (a : W8.t Array_spx_n.t) (j : int) :
  spx_n = 16 => 0 <= j < 16 =>
  WArray_spx_n.get128 (WArray_spx_n.init8 (Array_spx_n."_.[_]" a)) 0 \bits8 j = a.[j].
proof.
move=> h16 hj.                                           (* a 16-byte array and a byte position in it *)
rewrite WArray_spx_n.get128E.                            (* the read is the 16 bytes from position 0 *)
rewrite W16u8.pack16bE //.                               (* take byte j of them *)
rewrite W16u8.Pack.initiE //=.                           (* byte j of the byte view *)
by rewrite /WArray_spx_n.init8 WArray_spx_n.initiE 1:/#. (* which is a.[j] *)
qed.

(* The prefix has 3n + 2 bytes. *)
lemma size_hmsg_prefix (r pk root : W8.t Array_spx_n.t) (cl : W64.t) :
  size (hmsg_prefix r pk root cl)
  = 3 * spx_n + 2.
proof.
rewrite /hmsg_prefix !size_cat !Array_spx_n.size_to_list /=. (* three times n, plus two *)
smt(ge0_spx_n).                                              (* max 0 n = n *)
qed.

(* The n = 16 code path: three 128-bit writes and two byte writes into the
   zero state give the prefix, as bytes. *)
lemma prefix16 (r pk root : W8.t Array_spx_n.t) (cl : W64.t) :
  spx_n = 16 =>
  ((WArray200.set128_direct
     (WArray200.set128_direct
       (WArray200.set128_direct (WArray200.init64 (fun i => st0.[i])) 0
          (WArray_spx_n.get128 (WArray_spx_n.init8 (fun i => r.[i])) 0))
       16 (WArray_spx_n.get128 (WArray_spx_n.init8 (fun i => pk.[i])) 0))
     32 (WArray_spx_n.get128 (WArray_spx_n.init8 (fun i => root.[i])) 0)).[48 <- W8.zero]).[49 <- truncateu8 cl]
  = WArray200.of_list (hmsg_prefix r pk root cl).
proof.
move=> h16.                                       (* the n = 16 code path *)
apply WArray200.tP => i hi.                       (* compare the arrays byte by byte: byte i *)
rewrite WArray200.get_of_list //.                 (* the right side: byte i of the prefix ... *)
rewrite nth_hmsg_prefix 1:/#.                     (* ... by where i falls in it *)
rewrite !WArray200.get_setE //.                   (* the left side: the two byte writes, as ifs *)
rewrite !WArray200.set128E !WArray200.initiE //=. (* the 128-bit writes, byte by byte *)
rewrite WArray200.initiE 1:/# /=.                 (* the innermost write *)
rewrite h16 /=.                                   (* n = 16: the offsets are numbers *)
smt(get128_bytes st0_bytes WArray200.initiE).     (* each written byte is the array byte; the others are zero *)
qed.
(* Byte j of a 256-bit read at the start of a 32-byte array is byte j of
   the array. *)
lemma get256_bytes (a : W8.t Array_spx_n.t) (j : int) :
  spx_n = 32 => 0 <= j < 32 =>
  WArray_spx_n.get256 (WArray_spx_n.init8 (Array_spx_n."_.[_]" a)) 0 \bits8 j = a.[j].
proof.
move=> h32 hj.                                           (* a 32-byte array and a byte position in it *)
rewrite WArray_spx_n.get256E.                            (* the read is the 32 bytes from position 0 *)
rewrite W32u8.pack32bE //.                               (* take byte j of them *)
rewrite W32u8.Pack.initiE //=.                           (* byte j of the byte view *)
by rewrite /WArray_spx_n.init8 WArray_spx_n.initiE 1:/#. (* which is a.[j] *)
qed.

(* The n = 32 code path: three 256-bit writes and two byte writes into the
   zero state give the prefix, as bytes. *)
lemma prefix32 (r pk root : W8.t Array_spx_n.t) (cl : W64.t) :
  spx_n = 32 =>
  ((WArray200.set256_direct
     (WArray200.set256_direct
       (WArray200.set256_direct (WArray200.init64 (fun i => st0.[i])) 0
          (WArray_spx_n.get256 (WArray_spx_n.init8 (fun i => r.[i])) 0))
       32 (WArray_spx_n.get256 (WArray_spx_n.init8 (fun i => pk.[i])) 0))
     64 (WArray_spx_n.get256 (WArray_spx_n.init8 (fun i => root.[i])) 0)).[96 <- W8.zero]).[97 <- truncateu8 cl]
  = WArray200.of_list (hmsg_prefix r pk root cl).
proof.
move=> h32.                                       (* the n = 32 code path *)
apply WArray200.tP => i hi.                       (* compare the arrays byte by byte: byte i *)
rewrite WArray200.get_of_list //.                 (* the right side: byte i of the prefix ... *)
rewrite nth_hmsg_prefix 1:/#.                     (* ... by where i falls in it *)
rewrite !WArray200.get_setE //.                   (* the left side: the two byte writes, as ifs *)
rewrite !WArray200.set256E !WArray200.initiE //=. (* the 256-bit writes, byte by byte *)
rewrite WArray200.initiE 1:/# /=.                 (* the innermost write *)
rewrite h32 /=.                                   (* n = 32: the offsets are numbers *)
smt(get256_bytes st0_bytes WArray200.initiE).     (* each written byte is the array byte; the others are zero *)
qed.

(* ------------------------------------------------------------------ *)
(* Lazy absorption: the absorb loops of h_msg                          *)

(* The state has absorbed the bytes X at rate 136, lazily: the last o
   bytes of X (0 < o <= 136) are xored into the state but not yet
   permuted, even when they fill the block; the bytes before them are
   whole blocks, absorbed and permuted. *)
op lazy_absorbed (X : W8.t list) (o : int) (st : W64.t Array25.t) : bool =
  0 < o <= 136 /\ o <= size X /\ 136 %| (size X - o)
  /\ st = addstate (stateabsorb_iblocks (BitEncoding.BitChunking.chunk 136 (take (size X - o) X)) st0)
                   (bytes2state (drop (size X - o) X)).

(* A state holding at most one block of bytes P, padded with zeros, has
   absorbed them lazily. *)
lemma lazy_init (P : W8.t list) :
  0 < size P <= 136 => lazy_absorbed P (size P) (stwords (WArray200.of_list P)).
proof.
move=> hP.                                                                     (* P is at most one block *)
rewrite /lazy_absorbed /=.                                                     (* what lazy absorption of P with o = |P| means *)
split; first smt().                                                            (* 0 <= offset + 1 <= length *)
split; first exact dvdz0.                                                      (* no whole block before the last |P| bytes *)
rewrite take0 BitEncoding.BitChunking.chunk_nil /stateabsorb_iblocks /= drop0. (* nothing absorbed and permuted; the remaining bytes are P *)
rewrite bytes2stbytesP.                                                        (* the state, padded P, is bytes2state P *)
by rewrite addstate_st0.                                                       (* the zero state plus P is P *)
qed.

(* Absorbing one more byte b when the block is not full: xor it in at
   offset o. *)
lemma lazy_xor (X : W8.t list) (o : int) (st : W64.t Array25.t) (b : W8.t) :
  lazy_absorbed X o st => o < 136 =>
  lazy_absorbed (rcons X b) (o + 1) (addstate st (bytes2state (u8zeros o ++ [b]))).
proof.
move=> [ho [hs [hd hst]]] hlt.                                                (* the lazy absorption of X, and a block that is not full *)
have e : size (rcons X b) - (o + 1) = size X - o by rewrite size_rcons; ring. (* the permuted part stays the same *)
rewrite /lazy_absorbed e.                                                     (* what lazy absorption of X ++ [b] means *)
split; first smt().                                                           (* 0 <= offset + 1 <= length *)
split; first by rewrite size_rcons /#.                                        (* o + 1 <= |X| + 1 *)
split; first exact hd.                                                        (* still whole blocks before the last bytes *)
have hlt2 : size X - o < size X by smt().                                     (* the permuted part is shorter than X *)
rewrite -cats1 take_cat drop_cat hlt2 /=.                                     (* the permuted part of X ++ [b] is X's; b joins the last bytes *)
rewrite hst (bytes2state_cat (drop (size X - o) X) [b]) size_drop 1:/#.       (* absorbing the last bytes, then b *)
have -> : max 0 (size X - (size X - o)) = o by smt().                         (* o last bytes before b *)
by rewrite addstateA.                                                         (* xoring in two steps is xoring once *)
qed.

(* Absorbing one more byte b when the block is full: permute it first,
   then xor b in at offset 0. *)
lemma lazy_permute_xor (X : W8.t list) (st : W64.t Array25.t) (b : W8.t) :
  lazy_absorbed X 136 st =>
  lazy_absorbed (rcons X b) 1 (addstate (keccak_f1600_op st) (bytes2state (u8zeros 0 ++ [b]))).
proof.
move=> [ho [hs [hd hst]]].                                                             (* the lazy absorption of X, with a full block *)
have e : size (rcons X b) - 1 = size X by rewrite size_rcons; ring.                    (* now all of X is permuted *)
rewrite /lazy_absorbed e.                                                              (* what lazy absorption of X ++ [b] means *)
split; first done.                                                                     (* 0 < 1 <= 136 *)
split; first by rewrite size_rcons; smt(size_ge0).                                     (* 1 <= |X| + 1 *)
split.                                                                                 (* entry, then exit *)
+ have -> : size X = (size X - 136) + 136 by ring.                                     (* X is the earlier blocks and one more ... *)
  by apply dvdzD => //; apply dvdzz.                                                   (* ... so whole blocks *)
rewrite -cats1 take_cat drop_cat /= nseq0 /= cats0.                                    (* the permuted part of X ++ [b] is X; the last byte is b *)
congr.                                                                                 (* the same byte b on both sides; compare the permuted states *)
have hX : X = take (size X - 136) X ++ drop (size X - 136) X by rewrite cat_take_drop. (* X is its earlier blocks and the full block *)
rewrite {1}hX BitEncoding.BitChunking.chunk_cat.                                       (* the blocks of X: the earlier ones, then the full one *)
+ by rewrite size_take 1:/#; smt().                                                    (* the earlier part is whole blocks *)
rewrite (chunk_size 136 (drop (size X - 136) X)) //.                                   (* the full block is one block *)
+ by rewrite size_drop /#.                                                             (* of 136 bytes *)
by rewrite cats1 stateabsorb_iblocks_rcons hst /stateabsorb.                           (* absorbing it and permuting is the permutation of st *)
qed.

(* The code's xor of one byte b into the state at offset o (on its byte
   view) is the absorption of b at offset o. *)
lemma xor_byte (st : W64.t Array25.t) (o : int) (b : W8.t) :
  0 <= o < 200 =>
  stwords (WArray200.set8 (WArray200.init64 (fun i => st.[i])) o
             (WArray200.get8 (WArray200.init64 (fun i => st.[i])) o `^` b))
  = addstate st (bytes2state (u8zeros o ++ [b])).
proof.
move=> ho.                                                     (* an offset inside the state *)
rewrite -addstate_atE 1:/#.                                    (* absorbing at offset o is xoring the bytes there *)
rewrite /addstate_at.                                          (* as a fill of the byte view *)
apply stbytes_inj.                                             (* compare the two states as bytes ... *)
rewrite !stwordsK.                                             (* ... which are the two byte arrays *)
apply WArray200.tP => i hi.                                    (* byte by byte: byte i *)
rewrite /WArray200.set8 /WArray200.get8 WArray200.get_setE //. (* the code: byte o changed *)
rewrite WArray200.filliE //=.                                  (* the spec: the bytes o .. o of the list xored in *)
smt().                                                         (* the same byte *)
qed.

(* Reading k + 1 bytes from memory is reading k bytes, then byte k. *)
lemma memread_rcons (m : global_mem_t) (a k : int) :
  0 <= k => memread m a (k + 1) = rcons (memread m a k) m.[a + k].
proof.
move=> hk.                  (* a nonnegative length *)
by rewrite /memread mkseqS. (* one more element of the sequence *)
qed.


(* ------------------------------------------------------------------ *)
(* Padding and squeeze: the end of h_msg                              *)

(* m is at most one block of SHAKE256 output: 30 to 49 bytes. *)
lemma spx_m_bounds : 0 < spx_m <= 136.
proof.
rewrite /spx_m.                       (* m is a field of p *)
case: p_family => [|[|[|[|[|]]]]] ->. (* one goal per parameter set *)
- by rewrite /slh_dsa_shake_128s.     (* SHAKE-128S *)
- by rewrite /slh_dsa_shake_128f.     (* SHAKE-128F *)
- by rewrite /slh_dsa_shake_192s.     (* SHAKE-192S *)
- by rewrite /slh_dsa_shake_192f.     (* SHAKE-192F *)
- by rewrite /slh_dsa_shake_256s.     (* SHAKE-256S *)
- by rewrite /slh_dsa_shake_256f.     (* SHAKE-256F *)
qed.

(* SHAKE256(M, 8m) of FIPS 202 is what a squeeze of m bytes returns from a
   state that has absorbed M with the SHAKE padding at rate 136. *)
lemma shake_squeeze_m (x : W8.t list) :
  SQUEEZE1600 136 spx_m (ABSORB1600 (W8.of_int 31) 136 x) = SHAKE256 x spx_m.
proof.
by rewrite /SHAKE256 /KECCAK1600 /c512_r8 /SHAKE_DS_BYTE. (* unfold SHAKE256 to the sponge *)
qed.

(* Here we prove that __shake256_consider_permute always terminates. *)
lemma __shake256_consider_permute_ll : islossless M.__shake256_consider_permute.
proof.
proc.                   (* the body *)
if.                     (* a full block or not *)
+ wp.                   (* the offset reset *)
  call _keccakf1600_ll. (* the permutation terminates *)
  by auto.              (* nothing else to run *)
by auto.                (* nothing to run *)
qed.

(* Here we prove that if __shake256_consider_permute terminates, its output
   is correct: a full block (offset 136) is permuted and the offset reset
   to 0; otherwise state and offset are unchanged. *)
lemma __shake256_consider_permute_correct (_st : W64.t Array25.t) (_o : W64.t) :
  hoare [M.__shake256_consider_permute :
           state = _st /\ offset = _o
           ==>
           res = if 136 <= W64.to_uint _o then (keccak_f1600_op _st, W64.of_int 0) else (_st, _o)].
proof.
proc.                                     (* the body *)
if.                                       (* a full block or not *)
+ wp.                                     (* the offset reset *)
  ecall (_keccakf1600_correct state).     (* the permutation of the state *)
  auto => &hr [[-> ->] hc] st' ->.        (* the inputs, the full block, the permuted state *)
  by move: hc; rewrite W64.uleE /= => ->. (* 136 <= offset: the first case *)
auto => &hr [[-> ->] hc].                 (* the inputs, a block that is not full *)
by move: hc; rewrite W64.uleE /= => ->.   (* offset < 136: the second case *)
qed.

(* Here we prove the overall statement: __shake256_consider_permute
   terminates and its output is correct w.r.t. the specification. *)
lemma __shake256_consider_permute_ph (_st : W64.t Array25.t) (_o : W64.t) :
  phoare [M.__shake256_consider_permute :
           state = _st /\ offset = _o
           ==>
           res = if 136 <= W64.to_uint _o then (keccak_f1600_op _st, W64.of_int 0) else (_st, _o)] = 1%r.
proof.
by conseq __shake256_consider_permute_ll (__shake256_consider_permute_correct _st _o). (* combine termination and correctness *)
qed.

(* The state has absorbed the bytes X at rate 136, eagerly: the last o
   bytes of X (0 <= o < 136) are xored into the state; the bytes before
   them are whole blocks, absorbed and permuted. This is lazy absorption
   with every full block permuted. *)
op eager_absorbed (X : W8.t list) (o : int) (st : W64.t Array25.t) : bool =
  0 <= o < 136 /\ o <= size X /\ 136 %| (size X - o)
  /\ st = addstate (stateabsorb_iblocks (BitEncoding.BitChunking.chunk 136 (take (size X - o) X)) st0)
                   (bytes2state (drop (size X - o) X)).

(* A lazily absorbed block that is not full is eagerly absorbed. *)
lemma lazy_eager (X : W8.t list) (o : int) (st : W64.t Array25.t) :
  lazy_absorbed X o st => o < 136 => eager_absorbed X o st.
proof.
move=> [ho [hs [hd hst]]] hlt. (* the lazy absorption of X, and a block that is not full *)
split; first smt().            (* 0 <= o < 136 *)
split; first exact hs.         (* o <= |X| *)
split; first exact hd.         (* whole blocks before the last o bytes *)
exact hst.                     (* the same state *)
qed.

(* Permuting a lazily absorbed full block absorbs it: an eager absorption
   with nothing after the last block. *)
lemma lazy_eager_full (X : W8.t list) (st : W64.t Array25.t) :
  lazy_absorbed X 136 st => eager_absorbed X 0 (keccak_f1600_op st).
proof.
move=> [ho [hs [hd hst]]].                                                             (* the lazy absorption of X, with a full block *)
split; first done.                                                                     (* 0 <= 0 < 136 *)
split; first smt(size_ge0).                                                            (* 0 <= |X| *)
split.                                                                                 (* entry, then exit *)
+ have -> : size X - 0 = (size X - 136) + 136 by ring.                                 (* X is the earlier blocks and one more ... *)
  by apply dvdzD => //; apply dvdzz.                                                   (* ... so whole blocks *)
rewrite /= take_size drop_size bytes2state0.                                           (* all of X is permuted; nothing remains *)
rewrite addstateC addstate_st0.                                                        (* the state plus nothing is the state *)
have hX : X = take (size X - 136) X ++ drop (size X - 136) X by rewrite cat_take_drop. (* X is its earlier blocks and the full block *)
rewrite {1}hX BitEncoding.BitChunking.chunk_cat.                                       (* the blocks of X: the earlier ones, then the full one *)
+ by rewrite size_take 1:/#; smt().                                                    (* the earlier part is whole blocks *)
rewrite (chunk_size 136 (drop (size X - 136) X)) //.                                   (* the full block is one block *)
+ by rewrite size_drop /#.                                                             (* of 136 bytes *)
by rewrite cats1 stateabsorb_iblocks_rcons hst /stateabsorb.                           (* absorbing it and permuting is the permutation of st *)
qed.

(* The SHAKE padding of an eagerly absorbed X: xoring the trail byte t in
   at offset o, and then the rate bit, is the FIPS 202 absorption of X
   with trail t. *)
lemma eager_pad (X : W8.t list) (o : int) (st : W64.t Array25.t) (t : W8.t) :
  eager_absorbed X o st =>
  addratebit 136 (addstate st (bytes2state (u8zeros o ++ [t]))) = ABSORB1600 t 136 X.
proof.
move=> [ho [hs [hd hst]]].                                                     (* the eager absorption of X *)
have [q hq] : exists q, size X - o = q * 136.                                  (* the whole blocks are q blocks *)
+ by exists ((size X - o) %/ 136); rewrite divzK.                              (* q = (|X| - o) / 136 *)
have hk : size X %/ 136 * 136 = size X - o.                                    (* so the whole blocks of X are its first |X| - o bytes *)
+ have -> : size X = q * 136 + o by smt().                                     (* |X| = 136 q + o *)
  rewrite divzMDl // divz_small 1:/#.                                          (* (136 q + o) / 136 = q, as o < 136 *)
  by ring.                                                                     (* q * 136 = 136 q + o - o *)
rewrite /ABSORB1600 /stateabsorb_last /stateabsorb /chunkremains.              (* the FIPS 202 absorption, unfolded *)
rewrite (chunk_take_eq 136 X) // hk.                                           (* its blocks and its remaining bytes, split at |X| - o *)
rewrite hst -cats1 (bytes2state_cat (drop (size X - o) X) [t]) size_drop 1:/#. (* the remaining bytes, then t *)
have -> : max 0 (size X - (size X - o)) = o by smt().                          (* o remaining bytes before t *)
by rewrite addstateA.                                                          (* xoring in two steps is xoring once *)
qed.

(* The code's xor of 0x80 into byte 135 of the state (on its byte view)
   is the rate bit of FIPS 202. *)
lemma xor_ratebit (st : W64.t Array25.t) :
  stwords (WArray200.set8 (WArray200.init64 (fun i => st.[i])) (136 - 1)
             (WArray200.get8 (WArray200.init64 (fun i => st.[i])) (136 - 1) `^` W8.of_int 128))
  = addratebit 136 st.
proof.
by rewrite /addratebit /addratebit8 /WArray200.set8 /WArray200.get8. (* the same byte update, up to eta *)
qed.

(* The bytes h_msg absorbs: the prefix, the context and the message. *)
op hmsg_bytes (mem : global_mem_t) (r pk root : W8.t Array_spx_n.t) (cp cl mp ml : W64.t) : W8.t list =
  (hmsg_prefix r pk root cl ++ memread mem (W64.to_uint cp) (W64.to_uint cl))
  ++ memread mem (W64.to_uint mp) (W64.to_uint ml).

(* H_msg of FIPS 205 on M' of Algorithm 22 is SHAKE256 of the bytes h_msg
   absorbs, for a context of at most 255 bytes. *)
lemma hmsg_bytes_spec (mem : global_mem_t) (r pk root : W8.t Array_spx_n.t) (cp cl mp ml : W64.t) :
  W64.to_uint cl <= 255 =>
  H_msg p (Array_spx_n.to_list r) (Array_spx_n.to_list pk) (Array_spx_n.to_list root)
    (pure_message (memread mem (W64.to_uint cp) (W64.to_uint cl)) (memread mem (W64.to_uint mp) (W64.to_uint ml)))
  = SHAKE256 (hmsg_bytes mem r pk root cp cl mp ml) spx_m.
proof.
move=> hcl.                                                                (* a context of at most 255 bytes *)
rewrite /H_msg p_shake /=.                                                 (* the SHAKE case of H_msg *)
rewrite -/spx_m shake256E.                                                 (* FIPS205's shake256 is FIPS 202's SHAKE256 *)
rewrite /hmsg_bytes /hmsg_prefix /pure_message.                            (* both inputs as concatenations *)
rewrite !toByte1 /memread size_mkseq.                                      (* toByte(x, 1) is the byte x; |ctx| is ctx_len *)
have -> : max 0 (W64.to_uint cl) = W64.to_uint cl by smt(W64.to_uint_cmp). (* a length is nonnegative *)
by rewrite -!catA.                                                         (* the same bytes, in the same order *)
qed.
(* ------------------------------------------------------------------ *)
(* H_msg(R, PK.seed, PK.root, M') = SHAKE256(R || PK.seed || PK.root || M', 8m) *)

(* h_msg builds the message M' of pure SLH-DSA itself (Algorithm 22:
   M' = toByte(0, 1) || toByte(|ctx|, 1) || ctx || M), reading ctx and M
   from memory, and absorbs everything byte by byte into the 25-word
   SHAKE256 state. The proof follows the code in five sub-steps:
     1. this statement;
     2. the prefix: R, PK.seed, PK.root and 0 || |ctx| written into the
        state (three code paths, for n = 16, 24 and 32);
     3. the absorb loops over ctx and M;
     4. the padding, the last permutation and the m output bytes;
     5. the connection to H_msg of the specification. *)
(* The m-byte output of h_msg is an Array_spx_m: read it with .[_]. *)
import Array_spx_m.

(* Here we prove that if h_msg terminates, its output is correct: H_msg of
   FIPS 205 on R, PK.seed, PK.root and M' of Algorithm 22, with the context
   and the message read from memory, which h_msg leaves unchanged. *)
lemma h_msg_correct (_mem : global_mem_t) (_r _pk _root : W8.t Array_spx_n.t)
                    (_cp _cl _mp _ml : W64.t) :
  hoare [M.h_msg :
           Glob.mem = _mem /\ r = _r /\ pkseed = _pk /\ pkroot = _root
           /\ ctx_ptr = _cp /\ ctx_len = _cl /\ msg_ptr = _mp /\ msg_len = _ml
           /\ W64.to_uint _cl <= 255
           /\ W64.to_uint _cp + W64.to_uint _cl < W64.modulus
           /\ W64.to_uint _mp + W64.to_uint _ml < W64.modulus
           ==>
           Glob.mem = _mem
           /\ Array_spx_m.to_list res
              = H_msg p (Array_spx_n.to_list _r) (Array_spx_n.to_list _pk) (Array_spx_n.to_list _root)
                  (pure_message (memread _mem (W64.to_uint _cp) (W64.to_uint _cl))
                                (memread _mem (W64.to_uint _mp) (W64.to_uint _ml)))].
proof.
proc.                                                                                                                                                                                                                        (* replace the procedure by its body *)
seq 3 : (#pre                                                                                                                                                                                                                (* after the prefix: the state holds its bytes, padded with zeros *)
         /\ state = stwords (WArray200.of_list (hmsg_prefix r pkseed pkroot ctx_len))                                                                                                                                        (* (R, PK.seed, PK.root, 0, |ctx|) ... *)
         /\ state_offset = W64.of_int (3 * spx_n + 2)).                                                                                                                                                                      (* ... and the next byte goes to offset 3n + 2 *)
+ seq 2 : (#pre /\ state = st0).                                                                                                                                                                                             (* after the initialisation: the zero state *)
  + ecall (__state_init_correct).                                                                                                                                                                                            (* the initialised state has absorbed nothing *)
    auto => &hr hpre st hst.                                                                                                                                                                                                 (* the returned state st *)
    by split => //; apply pabsorb_nil_st0.                                                                                                                                                                                   (* which is the zero state *)
  if.                                                                                                                                                                                                                        (* the code path for this n, or the next test *)
  + auto => &hr [[hpre hst] h16].                                                                                                                                                                                            (* n = 16: three 128-bit and two byte writes *)
    split; first exact hpre.                                                                                                                                                                                                 (* the precondition is unchanged *)
    split; last by rewrite h16.                                                                                                                                                                                              (* state_offset = 50 = 3 * 16 + 2 *)
    rewrite !stwordsK' hst.                                                                                                                                                                                                  (* read the writes back as bytes, from the zero state *)
    by rewrite (prefix16 r{hr} pkseed{hr} pkroot{hr} ctx_len{hr} h16).                                                                                                                                                       (* they give the prefix (prefix16) *)
  if.                                                                                                                                                                                                                        (* the code path for this n, or the next test *)
  + seq 2 : (#[/1:11]pre /\ spx_n = 24 /\ state = stwords (WArray200.of_list (take 24 (hmsg_prefix r pkseed pkroot ctx_len)))).                                                                                              (* n = 24: after the R loop, bytes 0 .. 23 of the prefix *)
    + while (#[/1:11]pre /\ spx_n = 24 /\ 0 <= i <= 24 /\ state = stwords (WArray200.of_list (take i (hmsg_prefix r pkseed pkroot ctx_len)))).                                                                               (* invariant: the first bytes of the prefix, up to the loop's offset + i *)
      + auto => &hr [[hp [h24 [hi hst]]] hc].                                                                                                                                                                                (* one loop iteration, from the invariant and i < 24 *)
        rewrite hst stwordsK' /=.                                                                                                                                                                                            (* the write, on the bytes of the state *)
        split; first exact hp.                                                                                                                                                                                               (* the precondition is unchanged *)
        split; first exact h24.                                                                                                                                                                                              (* n is still 24 *)
        split; first smt().                                                                                                                                                                                                  (* 0 <= i + 1 <= 24 *)
        rewrite /WArray200.set8 /=.                                                                                                                                                                                          (* a byte write *)
        rewrite -(nth_to_list_n r{hr} i{hr}) 1:/#.                                                                                                                                                                           (* the copied byte, as a list element *)
        have -> : nth W8.zero (Array_spx_n.to_list r{hr}) i{hr}
                  = nth W8.zero (hmsg_prefix r{hr} pkseed{hr} pkroot{hr} ctx_len{hr}) i{hr}.                                                                                                                                 (* is the prefix byte at its offset: *)
        + by rewrite nth_hmsg_prefix 1:/# nth_to_list_n /#.                                                                                                                                                                  (* the copied byte is the prefix byte at that offset *)
        by rewrite of_list_take_step 1:/# 1:size_hmsg_prefix /#.                                                                                                                                                             (* one more prefix byte written *)
      auto => &hr [[[hp hst] h16] h24].                                                                                                                                                                                      (* the loop entry and exit *)
      split.                                                                                                                                                                                                                 (* the invariant on entry, then the loop exit *)
      + rewrite hst take0.                                                                                                                                                                                                   (* on entry: no byte copied, the zero state *)
        split; first exact hp.                                                                                                                                                                                               (* the precondition is unchanged *)
        split; first exact h24.                                                                                                                                                                                              (* n is still 24 *)
        split; first done.                                                                                                                                                                                                   (* 0 <= 0 <= 24 *)
        exact st0_of_list_nil.                                                                                                                                                                                               (* the zero state is the empty prefix, padded *)
      move=> i0 st0' hc [hp' [h24' [hi ->]]].                                                                                                                                                                                (* on exit: i0 >= 24 and the invariant *)
      have -> : i0 = 24 by smt().                                                                                                                                                                                            (* so i0 = 24 *)
      by split.                                                                                                                                                                                                              (* which is the next invariant *)
    seq 2 : (#[/1:11]pre /\ spx_n = 24 /\ state = stwords (WArray200.of_list (take 48 (hmsg_prefix r pkseed pkroot ctx_len)))).                                                                                              (* after the PK.seed loop, bytes 0 .. 47 *)
    + while (#[/1:11]pre /\ spx_n = 24 /\ 0 <= i <= 24 /\ state = stwords (WArray200.of_list (take (24 + i) (hmsg_prefix r pkseed pkroot ctx_len)))).                                                                        (* invariant: the first bytes of the prefix, up to the loop's offset + i *)
      + auto => &hr [[hp [h24 [hi hst]]] hc].                                                                                                                                                                                (* one loop iteration, from the invariant and i < 24 *)
        rewrite hst stwordsK' /=.                                                                                                                                                                                            (* the write, on the bytes of the state *)
        split; first exact hp.                                                                                                                                                                                               (* the precondition is unchanged *)
        split; first exact h24.                                                                                                                                                                                              (* n is still 24 *)
        split; first smt().                                                                                                                                                                                                  (* 0 <= i + 1 <= 24 *)
        rewrite /WArray200.set8 /=.                                                                                                                                                                                          (* a byte write *)
        rewrite -(nth_to_list_n pkseed{hr} i{hr}) 1:/#.                                                                                                                                                                      (* the copied byte, as a list element *)
        have -> : nth W8.zero (Array_spx_n.to_list pkseed{hr}) i{hr}
                  = nth W8.zero (hmsg_prefix r{hr} pkseed{hr} pkroot{hr} ctx_len{hr}) (i{hr} + 24).                                                                                                                          (* is the prefix byte at its offset: *)
        + by rewrite nth_hmsg_prefix 1:/# nth_to_list_n /#.                                                                                                                                                                  (* the copied byte is the prefix byte at that offset *)
        have -> : 24 + (i{hr} + 1) = (i{hr} + 24) + 1 by ring.                                                                                                                                                               (* the offset arithmetic *)
        have -> : 24 + i{hr} = i{hr} + 24 by ring.                                                                                                                                                                           (* the offset arithmetic *)
        by rewrite of_list_take_step 1:/# 1:size_hmsg_prefix /#.                                                                                                                                                             (* one more prefix byte written *)
      auto => &hr [hp [h24 hst]].                                                                                                                                                                                            (* the loop entry and exit *)
      split.                                                                                                                                                                                                                 (* the invariant on entry, then the loop exit *)
      + by rewrite hst /=.                                                                                                                                                                                                   (* on entry: the bytes so far *)
      move=> i0 st0' hc [hp' [h24' [hi ->]]].                                                                                                                                                                                (* on exit: i0 >= 24 and the invariant *)
      have -> : i0 = 24 by smt().                                                                                                                                                                                            (* so i0 = 24 *)
      by split.                                                                                                                                                                                                              (* which is the next invariant *)
    seq 2 : (#[/1:11]pre /\ spx_n = 24 /\ state = stwords (WArray200.of_list (take 72 (hmsg_prefix r pkseed pkroot ctx_len)))).                                                                                              (* after the PK.root loop, bytes 0 .. 71 *)
    + while (#[/1:11]pre /\ spx_n = 24 /\ 0 <= i <= 24 /\ state = stwords (WArray200.of_list (take (48 + i) (hmsg_prefix r pkseed pkroot ctx_len)))).                                                                        (* invariant: the first bytes of the prefix, up to the loop's offset + i *)
      + auto => &hr [[hp [h24 [hi hst]]] hc].                                                                                                                                                                                (* one loop iteration, from the invariant and i < 24 *)
        rewrite hst stwordsK' /=.                                                                                                                                                                                            (* the write, on the bytes of the state *)
        split; first exact hp.                                                                                                                                                                                               (* the precondition is unchanged *)
        split; first exact h24.                                                                                                                                                                                              (* n is still 24 *)
        split; first smt().                                                                                                                                                                                                  (* 0 <= i + 1 <= 24 *)
        rewrite /WArray200.set8 /=.                                                                                                                                                                                          (* a byte write *)
        rewrite -(nth_to_list_n pkroot{hr} i{hr}) 1:/#.                                                                                                                                                                      (* the copied byte, as a list element *)
        have -> : nth W8.zero (Array_spx_n.to_list pkroot{hr}) i{hr}
                  = nth W8.zero (hmsg_prefix r{hr} pkseed{hr} pkroot{hr} ctx_len{hr}) (i{hr} + 48).                                                                                                                          (* is the prefix byte at its offset: *)
        + by rewrite nth_hmsg_prefix 1:/# nth_to_list_n /#.                                                                                                                                                                  (* the copied byte is the prefix byte at that offset *)
        have -> : 48 + (i{hr} + 1) = (i{hr} + 48) + 1 by ring.                                                                                                                                                               (* the offset arithmetic *)
        have -> : 48 + i{hr} = i{hr} + 48 by ring.                                                                                                                                                                           (* the offset arithmetic *)
        by rewrite of_list_take_step 1:/# 1:size_hmsg_prefix /#.                                                                                                                                                             (* one more prefix byte written *)
      auto => &hr [hp [h24 hst]].                                                                                                                                                                                            (* the loop entry and exit *)
      split.                                                                                                                                                                                                                 (* the invariant on entry, then the loop exit *)
      + by rewrite hst /=.                                                                                                                                                                                                   (* on entry: the bytes so far *)
      move=> i0 st0' hc [hp' [h24' [hi ->]]].                                                                                                                                                                                (* on exit: i0 >= 24 and the invariant *)
      have -> : i0 = 24 by smt().                                                                                                                                                                                            (* so i0 = 24 *)
      by split.                                                                                                                                                                                                              (* which is the next invariant *)
    auto => &hr [hp [h24 hst]].                                                                                                                                                                                              (* the two byte writes after the loops *)
    rewrite hst !stwordsK' /=.                                                                                                                                                                                               (* on the bytes of the state *)
    split; first exact hp.                                                                                                                                                                                                   (* the precondition is unchanged *)
    split; last by rewrite h24.                                                                                                                                                                                              (* state_offset = 74 = 3 * 24 + 2 *)
    rewrite /WArray200.set8 /=.                                                                                                                                                                                              (* a byte write *)
    have h72 : W8.zero = nth W8.zero (hmsg_prefix r{hr} pkseed{hr} pkroot{hr} ctx_len{hr}) 72.                                                                                                                               (* byte 72 of the prefix is 0 *)
    + by rewrite nth_hmsg_prefix // h24.                                                                                                                                                                                     (* by its definition *)
    have h73 : truncateu8 ctx_len{hr} = nth W8.zero (hmsg_prefix r{hr} pkseed{hr} pkroot{hr} ctx_len{hr}) 73.                                                                                                                (* byte 73 is the context length *)
    + by rewrite nth_hmsg_prefix // h24.                                                                                                                                                                                     (* by its definition *)
    rewrite h72 of_list_take_step 1:/# 1:size_hmsg_prefix 1:/#.                                                                                                                                                              (* write byte 72 *)
    rewrite h73 of_list_take_step 1:/# 1:size_hmsg_prefix 1:/#.                                                                                                                                                              (* write byte 73 *)
    by rewrite take_oversize 1:size_hmsg_prefix 1:/#.                                                                                                                                                                        (* that is the whole 74-byte prefix *)
  if.                                                                                                                                                                                                                        (* the code path for this n, or the next test *)
  + auto => &hr [[[[hpre hst] h16] h24] h32].                                                                                                                                                                                (* n = 32: three 256-bit and two byte writes *)
    split; first exact hpre.                                                                                                                                                                                                 (* the precondition is unchanged *)
    split; last by rewrite h32.                                                                                                                                                                                              (* state_offset = 98 = 3 * 32 + 2 *)
    rewrite !stwordsK' hst.                                                                                                                                                                                                  (* read the writes back as bytes, from the zero state *)
    by rewrite (prefix32 r{hr} pkseed{hr} pkroot{hr} ctx_len{hr} h32).                                                                                                                                                       (* they give the prefix (prefix32) *)
  auto => &hr [[[[hpre hst] h16] h24] h32].                                                                                                                                                                                  (* no other n: the remaining case *)
  smt(spx_n_cases).                                                                                                                                                                                                          (* is impossible *)
seq 3 : (#[/1:11]pre /\ lazy_absorbed (hmsg_prefix r pkseed pkroot ctx_len ++ memread Glob.mem (to_uint ctx_ptr) (to_uint ctx_len)) (to_uint state_offset) state).                                                           (* after the context loop: prefix and context absorbed *)
+ while (#[/1:11]pre /\ 0 <= to_uint ctx_offset <= to_uint ctx_len
         /\ lazy_absorbed (hmsg_prefix r pkseed pkroot ctx_len ++ memread Glob.mem (to_uint ctx_ptr) (to_uint ctx_offset)) (to_uint state_offset) state).                                                                    (* invariant: the bytes read so far are lazily absorbed *)
  + wp.                                                                                                                                                                                                                      (* yes: *)
    if.                                                                                                                                                                                                                      (* was the block full? *)
    + wp.                                                                                                                                                                                                                    (* yes: *)
      ecall (_keccakf1600_correct state).                                                                                                                                                                                    (* the permutation of the state *)
      auto => &hr [[[hp [hoff hlz]] hc] hle] st' ->.                                                                                                                                                                         (* the invariant, the loop test, the full block, the permuted state *)
      move: hc hle; rewrite W64.ultE W64.uleE /= => hc hle.                                                                                                                                                                  (* the tests as integer comparisons *)
      have hso : to_uint state_offset{hr} = 136 by smt().                                                                                                                                                                    (* the block is exactly full *)
      have hoff1 : to_uint (ctx_offset{hr} + W64.one) = to_uint ctx_offset{hr} + 1.                                                                                                                                          (* the offset grows by one ... *)
      + by rewrite W64.to_uintD_small /=; smt(W64.to_uint_cmp).                                                                                                                                                              (* no overflow *)
      have hadr : to_uint (ctx_ptr{hr} + ctx_offset{hr}) = to_uint ctx_ptr{hr} + to_uint ctx_offset{hr}.                                                                                                                     (* the address of the byte read ... *)
      + by rewrite W64.to_uintD_small; smt(W64.to_uint_cmp).                                                                                                                                                                 (* no overflow (precondition) *)
      split; first exact hp.                                                                                                                                                                                                 (* the precondition is unchanged *)
      split; first smt().                                                                                                                                                                                                    (* 0 <= offset + 1 <= length *)
      rewrite hoff1 memread_rcons 1:/# -rcons_cat.                                                                                                                                                                           (* one more byte read: the absorbed bytes grow by it *)
      rewrite xor_byte 1:// /=.                                                                                                                                                                                              (* the byte xored in at offset 0 *)
      rewrite /loadW8 hadr.                                                                                                                                                                                                  (* the byte read is memory at pointer + offset *)
      by apply lazy_permute_xor; rewrite -hso.                                                                                                                                                                               (* permute, then absorb it *)
    auto => &hr [[[hp [hoff hlz]] hc] hle].                                                                                                                                                                                  (* no: the invariant, the loop test, a block that is not full *)
    move: hc hle; rewrite W64.ultE W64.uleE /= => hc hle.                                                                                                                                                                    (* the tests as integer comparisons *)
    have hlt : to_uint state_offset{hr} < 136 by smt().                                                                                                                                                                      (* room in the block *)
    have hoff1 : to_uint (ctx_offset{hr} + W64.one) = to_uint ctx_offset{hr} + 1.                                                                                                                                            (* the offset grows by one ... *)
    + by rewrite W64.to_uintD_small /=; smt(W64.to_uint_cmp).                                                                                                                                                                (* no overflow *)
    have hso1 : to_uint (state_offset{hr} + W64.one) = to_uint state_offset{hr} + 1.                                                                                                                                         (* the state offset grows by one ... *)
    + by rewrite W64.to_uintD_small /=; smt(W64.to_uint_cmp).                                                                                                                                                                (* no overflow *)
    have hadr : to_uint (ctx_ptr{hr} + ctx_offset{hr}) = to_uint ctx_ptr{hr} + to_uint ctx_offset{hr}.                                                                                                                       (* the address of the byte read ... *)
    + by rewrite W64.to_uintD_small; smt(W64.to_uint_cmp).                                                                                                                                                                   (* no overflow (precondition) *)
    split; first exact hp.                                                                                                                                                                                                   (* the precondition is unchanged *)
    split; first smt().                                                                                                                                                                                                      (* 0 <= offset + 1 <= length *)
    rewrite hoff1 hso1 memread_rcons 1:/# -rcons_cat.                                                                                                                                                                        (* one more byte read and absorbed *)
    rewrite xor_byte 1:/#.                                                                                                                                                                                                   (* the byte xored in at the offset *)
    rewrite /loadW8 hadr.                                                                                                                                                                                                    (* the byte read is memory at pointer + offset *)
    by apply lazy_xor.                                                                                                                                                                                                       (* absorb it *)
  auto => &hr [hp [hst hso]].                                                                                                                                                                                                (* entering the context loop: after the prefix *)
  have hn := spx_n_bounds.                                                                                                                                                                                                   (* n is 16, 24 or 32 *)
  split.                                                                                                                                                                                                                     (* entry, then exit *)
  + split; first exact hp.                                                                                                                                                                                                   (* the precondition holds *)
    have h0 : to_uint W64.zero = 0 by rewrite W64.to_uint0.                                                                                                                                                                  (* offset 0 *)
    split; first smt(W64.to_uint_cmp).                                                                                                                                                                                       (* 0 <= 0 <= length *)
    rewrite h0 /= /memread /= cats0.                                                                                                                                                                                         (* nothing read yet *)
    rewrite hso W64.of_uintK modz_small; first smt().                                                                                                                                                                        (* the offset is 3n + 2 *)
    rewrite hst -(size_hmsg_prefix r{hr} pkseed{hr} pkroot{hr} ctx_len{hr}).                                                                                                                                                 (* the state is the prefix, |prefix| = 3n + 2 *)
    by apply lazy_init; rewrite size_hmsg_prefix /#.                                                                                                                                                                         (* a lazy absorption of the prefix *)
  move=> off' st' so' hc [hp' [hoff' hlz']].                                                                                                                                                                                 (* on exit: the loop test fails, the invariant holds *)
  move: hc; rewrite W64.ultE => hc.                                                                                                                                                                                          (* as integers *)
  have e : to_uint off' = to_uint ctx_len{hr} by smt().                                                                                                                                                                      (* so the whole context is read *)
  split; first exact hp'.                                                                                                                                                                                                    (* the precondition holds *)
  by rewrite -e.                                                                                                                                                                                                             (* and the state has absorbed it *)
seq 3 : (#[/1:11]pre /\ lazy_absorbed ((hmsg_prefix r pkseed pkroot ctx_len ++ memread Glob.mem (to_uint ctx_ptr) (to_uint ctx_len)) ++ memread Glob.mem (to_uint msg_ptr) (to_uint msg_len)) (to_uint state_offset) state). (* after the message loop: prefix, context and message absorbed *)
+ while (#[/1:11]pre /\ 0 <= to_uint msg_offset <= to_uint msg_len
         /\ lazy_absorbed ((hmsg_prefix r pkseed pkroot ctx_len ++ memread Glob.mem (to_uint ctx_ptr) (to_uint ctx_len)) ++ memread Glob.mem (to_uint msg_ptr) (to_uint msg_offset)) (to_uint state_offset) state).          (* invariant: the bytes read so far are lazily absorbed *)
  + wp.                                                                                                                                                                                                                      (* yes: *)
    if.                                                                                                                                                                                                                      (* was the block full? *)
    + wp.                                                                                                                                                                                                                    (* yes: *)
      ecall (_keccakf1600_correct state).                                                                                                                                                                                    (* the permutation of the state *)
      auto => &hr [[[hp [hoff hlz]] hc] hle] st' ->.                                                                                                                                                                         (* the invariant, the loop test, the full block, the permuted state *)
      move: hc hle; rewrite W64.ultE W64.uleE /= => hc hle.                                                                                                                                                                  (* the tests as integer comparisons *)
      have hso : to_uint state_offset{hr} = 136 by smt().                                                                                                                                                                    (* the block is exactly full *)
      have hoff1 : to_uint (msg_offset{hr} + W64.one) = to_uint msg_offset{hr} + 1.                                                                                                                                          (* the offset grows by one ... *)
      + by rewrite W64.to_uintD_small /=; smt(W64.to_uint_cmp).                                                                                                                                                              (* no overflow *)
      have hadr : to_uint (msg_ptr{hr} + msg_offset{hr}) = to_uint msg_ptr{hr} + to_uint msg_offset{hr}.                                                                                                                     (* the address of the byte read ... *)
      + by rewrite W64.to_uintD_small; smt(W64.to_uint_cmp).                                                                                                                                                                 (* no overflow (precondition) *)
      split; first exact hp.                                                                                                                                                                                                 (* the precondition is unchanged *)
      split; first smt().                                                                                                                                                                                                    (* 0 <= offset + 1 <= length *)
      rewrite hoff1 memread_rcons 1:/# -rcons_cat.                                                                                                                                                                           (* one more byte read: the absorbed bytes grow by it *)
      rewrite xor_byte 1:// /=.                                                                                                                                                                                              (* the byte xored in at offset 0 *)
      rewrite /loadW8 hadr.                                                                                                                                                                                                  (* the byte read is memory at pointer + offset *)
      by apply lazy_permute_xor; rewrite -hso.                                                                                                                                                                               (* permute, then absorb it *)
    auto => &hr [[[hp [hoff hlz]] hc] hle].                                                                                                                                                                                  (* no: the invariant, the loop test, a block that is not full *)
    move: hc hle; rewrite W64.ultE W64.uleE /= => hc hle.                                                                                                                                                                    (* the tests as integer comparisons *)
    have hlt : to_uint state_offset{hr} < 136 by smt().                                                                                                                                                                      (* room in the block *)
    have hoff1 : to_uint (msg_offset{hr} + W64.one) = to_uint msg_offset{hr} + 1.                                                                                                                                            (* the offset grows by one ... *)
    + by rewrite W64.to_uintD_small /=; smt(W64.to_uint_cmp).                                                                                                                                                                (* no overflow *)
    have hso1 : to_uint (state_offset{hr} + W64.one) = to_uint state_offset{hr} + 1.                                                                                                                                         (* the state offset grows by one ... *)
    + by rewrite W64.to_uintD_small /=; smt(W64.to_uint_cmp).                                                                                                                                                                (* no overflow *)
    have hadr : to_uint (msg_ptr{hr} + msg_offset{hr}) = to_uint msg_ptr{hr} + to_uint msg_offset{hr}.                                                                                                                       (* the address of the byte read ... *)
    + by rewrite W64.to_uintD_small; smt(W64.to_uint_cmp).                                                                                                                                                                   (* no overflow (precondition) *)
    split; first exact hp.                                                                                                                                                                                                   (* the precondition is unchanged *)
    split; first smt().                                                                                                                                                                                                      (* 0 <= offset + 1 <= length *)
    rewrite hoff1 hso1 memread_rcons 1:/# -rcons_cat.                                                                                                                                                                        (* one more byte read and absorbed *)
    rewrite xor_byte 1:/#.                                                                                                                                                                                                   (* the byte xored in at the offset *)
    rewrite /loadW8 hadr.                                                                                                                                                                                                    (* the byte read is memory at pointer + offset *)
    by apply lazy_xor.                                                                                                                                                                                                       (* absorb it *)
  auto => &hr [hp hlz].                                                                                                                                                                                                      (* entering the message loop: after the context *)
  split.                                                                                                                                                                                                                     (* entry, then exit *)
  + split; first exact hp.                                                                                                                                                                                                   (* the precondition holds *)
    have h0 : to_uint W64.zero = 0 by rewrite W64.to_uint0.                                                                                                                                                                  (* offset 0 *)
    split; first smt(W64.to_uint_cmp).                                                                                                                                                                                       (* 0 <= 0 <= length *)
    by rewrite h0 /= /memread /= cats0.                                                                                                                                                                                      (* nothing of the message read yet *)
  move=> off' st' so' hc [hp' [hoff' hlz']].                                                                                                                                                                                 (* on exit: the loop test fails, the invariant holds *)
  move: hc; rewrite W64.ultE => hc.                                                                                                                                                                                          (* as integers *)
  have e : to_uint off' = to_uint msg_len{hr} by smt().                                                                                                                                                                      (* so the whole message is read *)
  split; first exact hp'.                                                                                                                                                                                                    (* the precondition holds *)
  by rewrite -e.                                                                                                                                                                                                             (* and the state has absorbed it *)
seq 1 : (#[/1:11]pre /\ eager_absorbed (hmsg_bytes Glob.mem r pkseed pkroot ctx_ptr ctx_len msg_ptr msg_len) (to_uint state_offset) state).                                                                                  (* sub-step 4: the first consider_permute leaves an eager absorption *)
+ ecall (__shake256_consider_permute_correct state state_offset).                                                                                                                                                            (* permute if the block is full *)
  auto => &hr [hp hlz] rs ->.                                                                                                                                                                                                (* the absorbed bytes, the result of the call *)
  split; first exact hp.                                                                                                                                                                                                     (* the precondition is unchanged *)
  have [[_ ho] _] := hlz.                                                                                                                                                                                                    (* the offset is at most 136 *)
  rewrite /hmsg_bytes.                                                                                                                                                                                                       (* the absorbed bytes, unfolded *)
  case: (136 <= to_uint state_offset{hr}) => hc /=.                                                                                                                                                                          (* a full block or not *)
  + have hso : to_uint state_offset{hr} = 136 by smt().                                                                                                                                                                      (* a full block: offset 136 *)
    move: hlz; rewrite hso => hlz.                                                                                                                                                                                           (* the lazy absorption with a full block *)
    exact (lazy_eager_full _ _ hlz).                                                                                                                                                                                         (* permuting the full block absorbs it *)
  apply lazy_eager; first exact hlz.                                                                                                                                                                                         (* a block that is not full ... *)
  smt().                                                                                                                                                                                                                     (* ... offset < 136 *)
seq 1 : (#[/1:11]pre /\ to_uint state_offset < 136
         /\ addratebit 136 state = ABSORB1600 (W8.of_int 31) 136 (hmsg_bytes Glob.mem r pkseed pkroot ctx_ptr ctx_len msg_ptr msg_len)).                                                                                     (* xoring in 0x1F: the SHAKE padding, but for the rate bit *)
+ auto => &hr [hp hea].                                                                                                                                                                                                      (* the eager absorption *)
  have [ho _] := hea.                                                                                                                                                                                                        (* the offset is below 136 *)
  split; first exact hp.                                                                                                                                                                                                     (* the precondition is unchanged *)
  split; first smt().                                                                                                                                                                                                        (* the offset is unchanged *)
  rewrite xor_byte 1:/#.                                                                                                                                                                                                     (* the code's xor is absorbing 0x1F at the offset *)
  exact (eager_pad _ _ _ _ hea).                                                                                                                                                                                             (* with the rate bit, the FIPS 202 absorption *)
seq 1 : (#[/1:11]pre /\ addratebit 136 state = ABSORB1600 (W8.of_int 31) 136 (hmsg_bytes Glob.mem r pkseed pkroot ctx_ptr ctx_len msg_ptr msg_len)).                                                                         (* the second consider_permute does nothing *)
+ ecall (__shake256_consider_permute_correct state state_offset).                                                                                                                                                            (* permute if the block is full *)
  auto => &hr [hp [ho ha]] rs ->.                                                                                                                                                                                            (* the padded state, the result of the call *)
  have hc : !(136 <= to_uint state_offset{hr}) by smt().                                                                                                                                                                     (* the block is not full ... *)
  rewrite hc /=.                                                                                                                                                                                                             (* ... so the state is unchanged *)
  by split.                                                                                                                                                                                                                  (* the precondition and the padded state *)
seq 1 : (#[/1:11]pre /\ state = ABSORB1600 (W8.of_int 31) 136 (hmsg_bytes Glob.mem r pkseed pkroot ctx_ptr ctx_len msg_ptr msg_len)).                                                                                        (* xoring in 0x80 at byte 135: the rate bit *)
+ wp.                                                                                                                                                                                                                        (* the xor of 0x80 *)
  skip => &hr [hp ha].                                                                                                                                                                                                       (* the state, but for the rate bit *)
  split; first exact hp.                                                                                                                                                                                                     (* the precondition is unchanged *)
  by rewrite xor_ratebit.                                                                                                                                                                                                    (* the code's xor is the rate bit *)
seq 1 : (#[/1:11]pre /\ state = keccak_f1600_op (ABSORB1600 (W8.of_int 31) 136 (hmsg_bytes Glob.mem r pkseed pkroot ctx_ptr ctx_len msg_ptr msg_len))).                                                                      (* the last permutation *)
+ ecall (_keccakf1600_correct state).                                                                                                                                                                                        (* the permutation of the state *)
  skip => &hr [hp ha] st' ->.                                                                                                                                                                                                (* the absorbed state, its permutation *)
  split; first exact hp.                                                                                                                                                                                                     (* the precondition is unchanged *)
  by rewrite ha.                                                                                                                                                                                                             (* the permutation of the FIPS 202 absorption *)
while (#[/1:11]pre /\ state = keccak_f1600_op (ABSORB1600 (W8.of_int 31) 136 (hmsg_bytes Glob.mem r pkseed pkroot ctx_ptr ctx_len msg_ptr msg_len)) /\ 0 <= i <= spx_m
       /\ forall j, 0 <= j < i => out.[j] = nth W8.zero (SQUEEZE1600 136 spx_m (ABSORB1600 (W8.of_int 31) 136 (hmsg_bytes Glob.mem r pkseed pkroot ctx_ptr ctx_len msg_ptr msg_len))) j).                                    (* the output loop: the first i bytes of the squeeze *)
+ auto => &hr [[hp [hst [hi hout]]] hc].                                                                                                                                                                                     (* one more output byte *)
  have hm := spx_m_bounds.                                                                                                                                                                                                   (* m <= 136: one block *)
  split; first exact hp.                                                                                                                                                                                                     (* the precondition is unchanged *)
  split; first exact hst.                                                                                                                                                                                                    (* the state is unchanged *)
  split; first smt().                                                                                                                                                                                                        (* 0 <= i + 1 <= m *)
  move=> j hj.                                                                                                                                                                                                               (* byte j of the output *)
  rewrite Array_spx_m.get_setE 1:/#.                                                                                                                                                                                         (* byte i was just written *)
  case: (j = i{hr}) => [->|hne].                                                                                                                                                                                             (* the new byte or an earlier one *)
  + rewrite nth_SQUEEZE1600 1:/# 1:/#.                                                                                                                                                                                       (* byte i of the squeeze is byte i of the permuted state *)
    rewrite divz_small 1:/# modz_small 1:/# /=.                                                                                                                                                                              (* inside the first block *)
    rewrite /st_i iter1 -hst.                                                                                                                                                                                                (* that is the state after one permutation *)
    by rewrite /WArray200.get8.                                                                                                                                                                                              (* the code reads that byte *)
  by apply hout; smt().                                                                                                                                                                                                      (* an earlier byte is unchanged *)
auto => &hr [hp hst].                                                                                                                                                                                                        (* before the output loop *)
have hm := spx_m_bounds.                                                                                                                                                                                                     (* m <= 136: one block *)
split.                                                                                                                                                                                                                       (* entry, then exit *)
+ split; first exact hp.                                                                                                                                                                                                     (* the precondition holds *)
  split; first exact hst.                                                                                                                                                                                                    (* the permuted state *)
  split; first smt().                                                                                                                                                                                                        (* 0 <= 0 <= m *)
  smt().                                                                                                                                                                                                                     (* no bytes written yet *)
move=> i0 out0 hc [hp' [hst' [hi hout]]].                                                                                                                                                                                    (* after the output loop *)
move: hp' => [hmem [hr_ [hpk [hroot [hcp [hcl [hmp [hml [hcl255 _]]]]]]]]].                                                                                                                                                  (* the unchanged inputs *)
move: hout; rewrite hmem hr_ hpk hroot hcp hcl hmp hml => hout.                                                                                                                                                              (* the squeeze of the inputs *)
split; first done.                                                                                                                                                                                                           (* memory is unchanged *)
rewrite (hmsg_bytes_spec _mem _r _pk _root _cp _cl _mp _ml hcl255).                                                                                                                                                          (* sub-step 5: H_msg is SHAKE256 of the absorbed bytes ... *)
rewrite -shake_squeeze_m.                                                                                                                                                                                                    (* ... which is the squeeze of their absorption *)
apply (eq_from_nth W8.zero).                                                                                                                                                                                                 (* compare the bytes ... *)
+ by rewrite Array_spx_m.size_to_list size_SQUEEZE1600 // /#.                                                                                                                                                                (* ... both m of them ... *)
move=> j; rewrite Array_spx_m.size_to_list => hj.                                                                                                                                                                            (* ... one by one: byte j *)
rewrite -hout 1:/#.                                                                                                                                                                                                          (* the loop wrote byte j of the squeeze *)
rewrite (nth_change_dfl witness); first by rewrite Array_spx_m.size_to_list /#.                                                                                                                                              (* the default element does not matter *)
exact Array_spx_m.get_to_list.                                                                                                                                                                                               (* nth of to_list is the array read *)
qed.

(* One more step of a loop whose 64-bit counter a is below b brings a
   closer to b: the loop variant b - a decreases. *)
lemma ult_variant (a b : W64.t) :
  a \ult b => W64.to_uint b - W64.to_uint (a + W64.of_int 1) < W64.to_uint b - W64.to_uint a.
proof.
rewrite W64.ultE => h.                (* a < b as integers *)
have /= hb := W64.to_uint_cmp b.      (* b is below 2^64 *)
rewrite W64.to_uintD_small /=; smt(). (* a + 1 does not wrap around, as a < b *)
qed.

(* Here we prove that h_msg always terminates. *)
lemma h_msg_ll : islossless M.h_msg.
proof.
proc.                                                          (* replace the procedure by its body *)
seq 2 : true => //.                                            (* the state initialisation ... *)
+ call __state_init_ll.                                        (* ... calls __state_init, which terminates *)
  by auto.                                                     (* the rest is an assignment *)
seq 1 : true => //.                                            (* the prefix: three code paths *)
+ if.                                                          (* n = 16 *)
  + by auto.                                                   (* straight-line code *)
  if.                                                          (* n = 24 *)
  + wp.                                                        (* the last two bytes and the offset *)
    while (true) (24 - i).                                     (* PK.root: i counts up to 24 *)
    + move=> z.                                                (* the variant before the step *)
      by auto; smt().                                          (* one more byte, closer to 24 *)
    wp.                                                        (* i <- 0 *)
    while (true) (24 - i).                                     (* PK.seed: i counts up to 24 *)
    + move=> z.                                                (* the variant before the step *)
      by auto; smt().                                          (* one more byte, closer to 24 *)
    wp.                                                        (* i <- 0 *)
    while (true) (24 - i).                                     (* R: i counts up to 24 *)
    + move=> z.                                                (* the variant before the step *)
      by auto; smt().                                          (* one more byte, closer to 24 *)
    by auto; smt().                                            (* the loops stop at i = 24 *)
  if.                                                          (* n = 32 *)
  + by auto.                                                   (* straight-line code *)
  by auto.                                                     (* no other n: nothing to run *)
seq 3 : true => //.                                            (* the context loop *)
+ while (true) (W64.to_uint ctx_len - W64.to_uint ctx_offset). (* ctx_offset counts up to ctx_len *)
  + move=> z.                                                  (* the variant before the step *)
    wp.                                                        (* the xor of the byte and the offsets *)
    if.                                                        (* a full block or not *)
    + wp.                                                      (* the offset reset *)
      call _keccakf1600_ll.                                    (* the permutation terminates *)
      by auto; smt(ult_variant).                               (* one more byte, closer to ctx_len *)
    by auto; smt(ult_variant).                                 (* one more byte, closer to ctx_len *)
  by auto; smt(W64.ultE).                                      (* the loop stops at ctx_offset = ctx_len *)
seq 3 : true => //.                                            (* the message loop *)
+ while (true) (W64.to_uint msg_len - W64.to_uint msg_offset). (* msg_offset counts up to msg_len *)
  + move=> z.                                                  (* the variant before the step *)
    wp.                                                        (* the xor of the byte and the offsets *)
    if.                                                        (* a full block or not *)
    + wp.                                                      (* the offset reset *)
      call _keccakf1600_ll.                                    (* the permutation terminates *)
      by auto; smt(ult_variant).                               (* one more byte, closer to msg_len *)
    by auto; smt(ult_variant).                                 (* one more byte, closer to msg_len *)
  by auto; smt(W64.ultE).                                      (* the loop stops at msg_offset = msg_len *)
while (true) (spx_m - i).                                      (* the output loop: i counts up to m *)
+ move=> z.                                                    (* the variant before the step *)
  by auto; smt().                                              (* one more byte, closer to m *)
wp.                                                            (* i <- 0 *)
call _keccakf1600_ll.                                          (* the last permutation terminates *)
wp.                                                            (* the xor of 0x80 *)
call __shake256_consider_permute_ll.                           (* the second consider_permute terminates *)
wp.                                                            (* the xor of 0x1F *)
call __shake256_consider_permute_ll.                           (* the first consider_permute terminates *)
by auto; smt().                                                (* the output loop stops at i = m *)
qed.

(* Here we prove the overall statement: h_msg terminates and its output is
   correct w.r.t. the specification. *)
lemma h_msg_ph (_mem : global_mem_t) (_r _pk _root : W8.t Array_spx_n.t)
               (_cp _cl _mp _ml : W64.t) :
  phoare [M.h_msg :
           Glob.mem = _mem /\ r = _r /\ pkseed = _pk /\ pkroot = _root
           /\ ctx_ptr = _cp /\ ctx_len = _cl /\ msg_ptr = _mp /\ msg_len = _ml
           /\ W64.to_uint _cl <= 255
           /\ W64.to_uint _cp + W64.to_uint _cl < W64.modulus
           /\ W64.to_uint _mp + W64.to_uint _ml < W64.modulus
           ==>
           Glob.mem = _mem
           /\ Array_spx_m.to_list res
              = H_msg p (Array_spx_n.to_list _r) (Array_spx_n.to_list _pk) (Array_spx_n.to_list _root)
                  (pure_message (memread _mem (W64.to_uint _cp) (W64.to_uint _cl))
                                (memread _mem (W64.to_uint _mp) (W64.to_uint _ml)))] = 1%r.
proof.
by conseq h_msg_ll (h_msg_correct _mem _r _pk _root _cp _cl _mp _ml). (* combine termination and correctness *)
qed.

(* Here we prove that __H_msg always terminates. *)
lemma __H_msg_ll : islossless M.__H_msg.
proof.
proc.          (* replace the procedure by its body *)
wp.            (* step back over the copy after the call *)
call h_msg_ll. (* h_msg terminates *)
auto.          (* the copies before the call terminate *)
qed.

(* Here we prove that if __H_msg terminates, its output is correct: H_msg
   of FIPS 205, as for h_msg, which it calls. *)
lemma __H_msg_correct (_mem : global_mem_t) (_r _pk _root : W8.t Array_spx_n.t)
                      (_cp _cl _mp _ml : W64.t) :
  hoare [M.__H_msg :
           Glob.mem = _mem /\ r = _r /\ pkseed = _pk /\ pkroot = _root
           /\ ctx_ptr = _cp /\ ctx_len = _cl /\ msg_ptr = _mp /\ msg_len = _ml
           /\ W64.to_uint _cl <= 255
           /\ W64.to_uint _cp + W64.to_uint _cl < W64.modulus
           /\ W64.to_uint _mp + W64.to_uint _ml < W64.modulus
           ==>
           Glob.mem = _mem
           /\ Array_spx_m.to_list res
              = H_msg p (Array_spx_n.to_list _r) (Array_spx_n.to_list _pk) (Array_spx_n.to_list _root)
                  (pure_message (memread _mem (W64.to_uint _cp) (W64.to_uint _cl))
                                (memread _mem (W64.to_uint _mp) (W64.to_uint _ml)))].
proof.
proc.                                                                           (* replace the procedure by its body *)
wp.                                                                             (* step back over the copy after the call *)
ecall (h_msg_correct Glob.mem r pkseed pkroot ctx_ptr ctx_len msg_ptr msg_len). (* h_msg computes H_msg *)
auto.                                                                           (* the copies keep the arguments *)
qed.

(* Here we prove the overall statement: __H_msg terminates and its output
   is correct w.r.t. the specification. *)
lemma __H_msg_ph (_mem : global_mem_t) (_r _pk _root : W8.t Array_spx_n.t)
                 (_cp _cl _mp _ml : W64.t) :
  phoare [M.__H_msg :
           Glob.mem = _mem /\ r = _r /\ pkseed = _pk /\ pkroot = _root
           /\ ctx_ptr = _cp /\ ctx_len = _cl /\ msg_ptr = _mp /\ msg_len = _ml
           /\ W64.to_uint _cl <= 255
           /\ W64.to_uint _cp + W64.to_uint _cl < W64.modulus
           /\ W64.to_uint _mp + W64.to_uint _ml < W64.modulus
           ==>
           Glob.mem = _mem
           /\ Array_spx_m.to_list res
              = H_msg p (Array_spx_n.to_list _r) (Array_spx_n.to_list _pk) (Array_spx_n.to_list _root)
                  (pure_message (memread _mem (W64.to_uint _cp) (W64.to_uint _cl))
                                (memread _mem (W64.to_uint _mp) (W64.to_uint _ml)))] = 1%r.
proof.
by conseq __H_msg_ll (__H_msg_correct _mem _r _pk _root _cp _cl _mp _ml). (* combine termination and correctness *)
qed.

(* ------------------------------------------------------------------ *)
(* PRF_msg(SK.prf, opt_rand, M') = SHAKE256(SK.prf || opt_rand || M', 8n) *)

(* pRF_msg works like h_msg: it builds M' of pure SLH-DSA (Algorithm 22)
   itself, reading ctx and M from memory, and absorbs everything byte by
   byte; only the prefix (SK.prf and opt_rand) and the output (n bytes)
   differ. *)

(* The bytes pRF_msg writes into the empty state before the context:
   SK.prf, opt_rand, and 0 || |ctx| (the first two bytes of M'). *)
op prfmsg_prefix (sk opt : W8.t Array_spx_n.t) (cl : W64.t) : W8.t list =
  Array_spx_n.to_list sk ++ Array_spx_n.to_list opt ++ [W8.zero; truncateu8 cl].

(* Byte i of the prefix: SK.prf and opt_rand at offsets 0 and n, then 0
   and the context length. *)
lemma nth_prfmsg_prefix (sk opt : W8.t Array_spx_n.t) (cl : W64.t) (i : int) :
  0 <= i =>
  nth W8.zero (prfmsg_prefix sk opt cl) i
  = if i < spx_n then sk.[i]
    else if i < 2 * spx_n then opt.[i - spx_n]
    else if i = 2 * spx_n then W8.zero
    else if i = 2 * spx_n + 1 then truncateu8 cl
    else W8.zero.
proof.
move=> hi.                                   (* a position in the prefix *)
have hn := ge0_spx_n.                        (* n is nonnegative *)
rewrite /prfmsg_prefix -!catA.               (* SK.prf ++ (opt_rand ++ the two bytes) *)
rewrite nth_cat Array_spx_n.size_to_list /=. (* in SK.prf, or after it? *)
case: (i < spx_n) => h1.                     (* in SK.prf, or after it? *)
- by rewrite nth_to_list_n /#.               (* in SK.prf *)
rewrite nth_cat Array_spx_n.size_to_list /=. (* in opt_rand, or after it? *)
case: (i - spx_n < spx_n) => h2.             (* in opt_rand, or after it? *)
- by rewrite nth_to_list_n /#.               (* in opt_rand *)
case: (i = 2 * spx_n) => h3.                 (* the byte 0? *)
- by rewrite h3 /= /#.                       (* the byte 0 *)
case: (i = 2 * spx_n + 1) => h4.             (* the context length? *)
- by rewrite h4 /= /#.                       (* the context length *)
smt().                                       (* past the end: zero on both sides *)
qed.

(* The prefix has 2n + 2 bytes. *)
lemma size_prfmsg_prefix (sk opt : W8.t Array_spx_n.t) (cl : W64.t) :
  size (prfmsg_prefix sk opt cl) = 2 * spx_n + 2.
proof.
rewrite /prfmsg_prefix !size_cat !Array_spx_n.size_to_list /=. (* two times n, plus two *)
smt(ge0_spx_n).                                                (* max 0 n = n *)
qed.

(* The n = 16 code path: two 128-bit writes and two byte writes into the
   zero state give the prefix, as bytes. *)
lemma prfmsg_prefix16 (sk opt : W8.t Array_spx_n.t) (cl : W64.t) :
  spx_n = 16 =>
  ((WArray200.set128_direct
     (WArray200.set128_direct (WArray200.init64 (fun i => st0.[i])) 0
        (WArray_spx_n.get128 (WArray_spx_n.init8 (fun i => sk.[i])) 0))
     16 (WArray_spx_n.get128 (WArray_spx_n.init8 (fun i => opt.[i])) 0)).[32 <- W8.zero]).[33 <- truncateu8 cl]
  = WArray200.of_list (prfmsg_prefix sk opt cl).
proof.
move=> h16.                                       (* the n = 16 code path *)
apply WArray200.tP => i hi.                       (* compare the arrays byte by byte: byte i *)
rewrite WArray200.get_of_list //.                 (* the right side: byte i of the prefix ... *)
rewrite nth_prfmsg_prefix 1:/#.                   (* ... by where i falls in it *)
rewrite !WArray200.get_setE //.                   (* the left side: the two byte writes, as ifs *)
rewrite !WArray200.set128E !WArray200.initiE //=. (* the 128-bit writes, byte by byte *)
rewrite WArray200.initiE 1:/# /=.                 (* the innermost write *)
rewrite h16 /=.                                   (* n = 16: the offsets are numbers *)
smt(get128_bytes st0_bytes WArray200.initiE).     (* each written byte is the array byte; the others are zero *)
qed.

(* The n = 32 code path: two 256-bit writes and two byte writes into the
   zero state give the prefix, as bytes. *)
lemma prfmsg_prefix32 (sk opt : W8.t Array_spx_n.t) (cl : W64.t) :
  spx_n = 32 =>
  ((WArray200.set256_direct
     (WArray200.set256_direct (WArray200.init64 (fun i => st0.[i])) 0
        (WArray_spx_n.get256 (WArray_spx_n.init8 (fun i => sk.[i])) 0))
     32 (WArray_spx_n.get256 (WArray_spx_n.init8 (fun i => opt.[i])) 0)).[64 <- W8.zero]).[65 <- truncateu8 cl]
  = WArray200.of_list (prfmsg_prefix sk opt cl).
proof.
move=> h32.                                       (* the n = 32 code path *)
apply WArray200.tP => i hi.                       (* compare the arrays byte by byte: byte i *)
rewrite WArray200.get_of_list //.                 (* the right side: byte i of the prefix ... *)
rewrite nth_prfmsg_prefix 1:/#.                   (* ... by where i falls in it *)
rewrite !WArray200.get_setE //.                   (* the left side: the two byte writes, as ifs *)
rewrite !WArray200.set256E !WArray200.initiE //=. (* the 256-bit writes, byte by byte *)
rewrite WArray200.initiE 1:/# /=.                 (* the innermost write *)
rewrite h32 /=.                                   (* n = 32: the offsets are numbers *)
smt(get256_bytes st0_bytes WArray200.initiE).     (* each written byte is the array byte; the others are zero *)
qed.

(* The bytes pRF_msg absorbs: the prefix, the context and the message. *)
op prfmsg_bytes (mem : global_mem_t) (sk opt : W8.t Array_spx_n.t) (cp cl mp ml : W64.t) : W8.t list =
  (prfmsg_prefix sk opt cl ++ memread mem (W64.to_uint cp) (W64.to_uint cl))
  ++ memread mem (W64.to_uint mp) (W64.to_uint ml).

(* PRF_msg of FIPS 205 on M' of Algorithm 22 is SHAKE256 of the bytes
   pRF_msg absorbs, for a context of at most 255 bytes. *)
lemma prfmsg_bytes_spec (mem : global_mem_t) (sk opt : W8.t Array_spx_n.t) (cp cl mp ml : W64.t) :
  W64.to_uint cl <= 255 =>
  PRF_msg p (Array_spx_n.to_list sk) (Array_spx_n.to_list opt)
    (pure_message (memread mem (W64.to_uint cp) (W64.to_uint cl)) (memread mem (W64.to_uint mp) (W64.to_uint ml)))
  = SHAKE256 (prfmsg_bytes mem sk opt cp cl mp ml) spx_n.
proof.
move=> hcl.                                                                (* a context of at most 255 bytes *)
rewrite /PRF_msg p_shake /=.                                               (* the SHAKE case of PRF_msg *)
rewrite -/spx_n shake256E.                                                 (* FIPS205's shake256 is FIPS 202's SHAKE256 *)
rewrite /prfmsg_bytes /prfmsg_prefix /pure_message.                        (* both inputs as concatenations *)
rewrite !toByte1 /memread size_mkseq.                                      (* toByte(x, 1) is the byte x; |ctx| is ctx_len *)
have -> : max 0 (W64.to_uint cl) = W64.to_uint cl by smt(W64.to_uint_cmp). (* a length is nonnegative *)
by rewrite -!catA.                                                         (* the same bytes, in the same order *)
qed.

(* Byte j of a squeeze of at most one block is byte j of the permuted
   state, as the code reads it. *)
lemma squeeze_byte (A : W64.t Array25.t) (len j : int) :
  len <= 136 => 0 <= j < len =>
  nth W8.zero (SQUEEZE1600 136 len A) j
  = WArray200.get8 (WArray200.init64 (fun i => (keccak_f1600_op A).[i])) j.
proof.
move=> hl hj.                               (* one block, and a byte position in it *)
rewrite nth_SQUEEZE1600 1:/# 1:/#.          (* byte j of the squeeze is byte j of a permuted state *)
rewrite divz_small 1:/# modz_small 1:/# /=. (* inside the first block *)
by rewrite /st_i iter1 /WArray200.get8.     (* the state after one permutation *)
qed.

(* The n = 16 output path: a 128-bit read of the state written into out
   copies its first 16 bytes. *)
lemma out16 (o : W8.t Array_spx_n.t) (st : W64.t Array25.t) (j : int) :
  spx_n = 16 => 0 <= j < 16 =>
  (Array_spx_n.init (WArray_spx_n.get8 (WArray_spx_n.set128_direct (WArray_spx_n.init8 (fun i => o.[i])) 0
     (WArray200.get128_direct (WArray200.init64 (fun i => st.[i])) 0)))).[j]
  = WArray200.get8 (WArray200.init64 (fun i => st.[i])) j.
proof.
move=> h16 hj.                                    (* a 16-byte output and a byte position in it *)
rewrite Array_spx_n.initiE 1:/# /=.               (* byte j of out *)
rewrite WArray_spx_n.get8_set128_directE // 1:/#. (* inside the 128-bit write? *)
rewrite ifT 1:/# /=.                              (* yes: byte j of the written word *)
rewrite WArray200.get128E W16u8.pack16bE 1:/#.    (* the word is 16 bytes of the state ... *)
by rewrite W16u8.Pack.initiE 1:/#.                (* ... and byte j of it is byte j of the state *)
qed.

(* The n = 32 output path: a 256-bit read of the state written into out
   copies its first 32 bytes. *)
lemma out32 (o : W8.t Array_spx_n.t) (st : W64.t Array25.t) (j : int) :
  spx_n = 32 => 0 <= j < 32 =>
  (Array_spx_n.init (WArray_spx_n.get8 (WArray_spx_n.set256_direct (WArray_spx_n.init8 (fun i => o.[i])) 0
     (WArray200.get256_direct (WArray200.init64 (fun i => st.[i])) 0)))).[j]
  = WArray200.get8 (WArray200.init64 (fun i => st.[i])) j.
proof.
move=> h32 hj.                                    (* a 32-byte output and a byte position in it *)
rewrite Array_spx_n.initiE 1:/# /=.               (* byte j of out *)
rewrite WArray_spx_n.get8_set256_directE // 1:/#. (* inside the 256-bit write? *)
rewrite ifT 1:/# /=.                              (* yes: byte j of the written word *)
rewrite WArray200.get256E W32u8.pack32bE 1:/#.    (* the word is 32 bytes of the state ... *)
by rewrite W32u8.Pack.initiE 1:/#.                (* ... and byte j of it is byte j of the state *)
qed.

(* Here we prove that if pRF_msg terminates, its output is correct:
   PRF_msg of FIPS 205 on SK.prf, opt_rand and M' of Algorithm 22, with
   the context and the message read from memory, which pRF_msg leaves
   unchanged. *)
lemma pRF_msg_correct (_mem : global_mem_t) (_sk _opt : W8.t Array_spx_n.t)
                      (_cp _cl _mp _ml : W64.t) :
  hoare [M.pRF_msg :
           Glob.mem = _mem /\ skprf = _sk /\ optrand = _opt
           /\ ctx_ptr = _cp /\ ctx_len = _cl /\ msg_ptr = _mp /\ msg_len = _ml
           /\ W64.to_uint _cl <= 255
           /\ W64.to_uint _cp + W64.to_uint _cl < W64.modulus
           /\ W64.to_uint _mp + W64.to_uint _ml < W64.modulus
           ==>
           Glob.mem = _mem
           /\ Array_spx_n.to_list res
              = PRF_msg p (Array_spx_n.to_list _sk) (Array_spx_n.to_list _opt)
                  (pure_message (memread _mem (W64.to_uint _cp) (W64.to_uint _cl))
                                (memread _mem (W64.to_uint _mp) (W64.to_uint _ml)))].
proof.
proc.                                                                                                                                                                                                                        (* replace the procedure by its body *)
seq 3 : (#pre                                                                                                                                                                                                                (* after the prefix: the state holds its bytes, padded with zeros *)
         /\ state = stwords (WArray200.of_list (prfmsg_prefix skprf optrand ctx_len))                                                                                                                                        (* (SK.prf, opt_rand, 0, |ctx|) ... *)
         /\ state_offset = W64.of_int (2 * spx_n + 2)).                                                                                                                                                                      (* ... and the next byte goes to offset 3n + 2 *)
+ seq 2 : (#pre /\ state = st0).                                                                                                                                                                                             (* after the initialisation: the zero state *)
  + ecall (__state_init_correct).                                                                                                                                                                                            (* the initialised state has absorbed nothing *)
    auto => &hr hpre st hst.                                                                                                                                                                                                 (* the returned state st *)
    by split => //; apply pabsorb_nil_st0.                                                                                                                                                                                   (* which is the zero state *)
  if.                                                                                                                                                                                                                        (* the code path for this n, or the next test *)
  + auto => &hr [[hpre hst] h16].                                                                                                                                                                                            (* n = 16: two 128-bit and two byte writes *)
    split; first exact hpre.                                                                                                                                                                                                 (* the precondition is unchanged *)
    split; last by rewrite h16.                                                                                                                                                                                              (* state_offset = 34 = 2 * 16 + 2 *)
    rewrite !stwordsK' hst.                                                                                                                                                                                                  (* read the writes back as bytes, from the zero state *)
    by rewrite (prfmsg_prefix16 skprf{hr} optrand{hr} ctx_len{hr} h16).                                                                                                                                                      (* they give the prefix (prfmsg_prefix16) *)
  if.                                                                                                                                                                                                                        (* the code path for this n, or the next test *)
  + seq 2 : (#[/1:10]pre /\ spx_n = 24 /\ state = stwords (WArray200.of_list (take 24 (prfmsg_prefix skprf optrand ctx_len)))).                                                                                              (* n = 24: after the SK.prf loop, bytes 0 .. 23 of the prefix *)
    + while (#[/1:10]pre /\ spx_n = 24 /\ 0 <= i <= 24 /\ state = stwords (WArray200.of_list (take i (prfmsg_prefix skprf optrand ctx_len)))).                                                                               (* invariant: the first bytes of the prefix, up to the loop's offset + i *)
      + auto => &hr [[hp [h24 [hi hst]]] hc].                                                                                                                                                                                (* one loop iteration, from the invariant and i < 24 *)
        rewrite hst stwordsK' /=.                                                                                                                                                                                            (* the write, on the bytes of the state *)
        split; first exact hp.                                                                                                                                                                                               (* the precondition is unchanged *)
        split; first exact h24.                                                                                                                                                                                              (* n is still 24 *)
        split; first smt().                                                                                                                                                                                                  (* 0 <= i + 1 <= 24 *)
        rewrite /WArray200.set8 /=.                                                                                                                                                                                          (* a byte write *)
        rewrite -(nth_to_list_n skprf{hr} i{hr}) 1:/#.                                                                                                                                                                       (* the copied byte, as a list element *)
        have -> : nth W8.zero (Array_spx_n.to_list skprf{hr}) i{hr}
                  = nth W8.zero (prfmsg_prefix skprf{hr} optrand{hr} ctx_len{hr}) i{hr}.                                                                                                                                     (* is the prefix byte at its offset: *)
        + by rewrite nth_prfmsg_prefix 1:/# nth_to_list_n /#.                                                                                                                                                                (* the copied byte is the prefix byte at that offset *)
        by rewrite of_list_take_step 1:/# 1:size_prfmsg_prefix /#.                                                                                                                                                           (* one more prefix byte written *)
      auto => &hr [[[hp hst] h16] h24].                                                                                                                                                                                      (* the loop entry and exit *)
      split.                                                                                                                                                                                                                 (* the invariant on entry, then the loop exit *)
      + rewrite hst take0.                                                                                                                                                                                                   (* on entry: no byte copied, the zero state *)
        split; first exact hp.                                                                                                                                                                                               (* the precondition is unchanged *)
        split; first exact h24.                                                                                                                                                                                              (* n is still 24 *)
        split; first done.                                                                                                                                                                                                   (* 0 <= 0 <= 24 *)
        exact st0_of_list_nil.                                                                                                                                                                                               (* the zero state is the empty prefix, padded *)
      move=> i0 st0' hc [hp' [h24' [hi ->]]].                                                                                                                                                                                (* on exit: i0 >= 24 and the invariant *)
      have -> : i0 = 24 by smt().                                                                                                                                                                                            (* so i0 = 24 *)
      by split.                                                                                                                                                                                                              (* which is the next invariant *)
    seq 2 : (#[/1:10]pre /\ spx_n = 24 /\ state = stwords (WArray200.of_list (take 48 (prfmsg_prefix skprf optrand ctx_len)))).                                                                                              (* after the opt_rand loop, bytes 0 .. 47 *)
    + while (#[/1:10]pre /\ spx_n = 24 /\ 0 <= i <= 24 /\ state = stwords (WArray200.of_list (take (24 + i) (prfmsg_prefix skprf optrand ctx_len)))).                                                                        (* invariant: the first bytes of the prefix, up to the loop's offset + i *)
      + auto => &hr [[hp [h24 [hi hst]]] hc].                                                                                                                                                                                (* one loop iteration, from the invariant and i < 24 *)
        rewrite hst stwordsK' /=.                                                                                                                                                                                            (* the write, on the bytes of the state *)
        split; first exact hp.                                                                                                                                                                                               (* the precondition is unchanged *)
        split; first exact h24.                                                                                                                                                                                              (* n is still 24 *)
        split; first smt().                                                                                                                                                                                                  (* 0 <= i + 1 <= 24 *)
        rewrite /WArray200.set8 /=.                                                                                                                                                                                          (* a byte write *)
        rewrite -(nth_to_list_n optrand{hr} i{hr}) 1:/#.                                                                                                                                                                     (* the copied byte, as a list element *)
        have -> : nth W8.zero (Array_spx_n.to_list optrand{hr}) i{hr}
                  = nth W8.zero (prfmsg_prefix skprf{hr} optrand{hr} ctx_len{hr}) (i{hr} + 24).                                                                                                                              (* is the prefix byte at its offset: *)
        + by rewrite nth_prfmsg_prefix 1:/# nth_to_list_n /#.                                                                                                                                                                (* the copied byte is the prefix byte at that offset *)
        have -> : 24 + (i{hr} + 1) = (i{hr} + 24) + 1 by ring.                                                                                                                                                               (* the offset arithmetic *)
        have -> : 24 + i{hr} = i{hr} + 24 by ring.                                                                                                                                                                           (* the offset arithmetic *)
        by rewrite of_list_take_step 1:/# 1:size_prfmsg_prefix /#.                                                                                                                                                           (* one more prefix byte written *)
      auto => &hr [hp [h24 hst]].                                                                                                                                                                                            (* the loop entry and exit *)
      split.                                                                                                                                                                                                                 (* the invariant on entry, then the loop exit *)
      + by rewrite hst /=.                                                                                                                                                                                                   (* on entry: the bytes so far *)
      move=> i0 st0' hc [hp' [h24' [hi ->]]].                                                                                                                                                                                (* on exit: i0 >= 24 and the invariant *)
      have -> : i0 = 24 by smt().                                                                                                                                                                                            (* so i0 = 24 *)
      by split.                                                                                                                                                                                                              (* which is the next invariant *)
    auto => &hr [hp [h24 hst]].                                                                                                                                                                                              (* the two byte writes after the loops *)
    rewrite hst !stwordsK' /=.                                                                                                                                                                                               (* on the bytes of the state *)
    split; first exact hp.                                                                                                                                                                                                   (* the precondition is unchanged *)
    split; last by rewrite h24.                                                                                                                                                                                              (* state_offset = 50 = 2 * 24 + 2 *)
    rewrite /WArray200.set8 /=.                                                                                                                                                                                              (* a byte write *)
    have h48 : W8.zero = nth W8.zero (prfmsg_prefix skprf{hr} optrand{hr} ctx_len{hr}) 48.                                                                                                                                   (* byte 48 of the prefix is 0 *)
    + by rewrite nth_prfmsg_prefix // h24.                                                                                                                                                                                   (* by its definition *)
    have h49 : truncateu8 ctx_len{hr} = nth W8.zero (prfmsg_prefix skprf{hr} optrand{hr} ctx_len{hr}) 49.                                                                                                                    (* byte 49 is the context length *)
    + by rewrite nth_prfmsg_prefix // h24.                                                                                                                                                                                   (* by its definition *)
    rewrite h48 of_list_take_step 1:/# 1:size_prfmsg_prefix 1:/#.                                                                                                                                                            (* write byte 48 *)
    rewrite h49 of_list_take_step 1:/# 1:size_prfmsg_prefix 1:/#.                                                                                                                                                            (* write byte 49 *)
    by rewrite take_oversize 1:size_prfmsg_prefix 1:/#.                                                                                                                                                                      (* that is the whole 50-byte prefix *)
  if.                                                                                                                                                                                                                        (* the code path for this n, or the next test *)
  + auto => &hr [[[[hpre hst] h16] h24] h32].                                                                                                                                                                                (* n = 32: two 256-bit and two byte writes *)
    split; first exact hpre.                                                                                                                                                                                                 (* the precondition is unchanged *)
    split; last by rewrite h32.                                                                                                                                                                                              (* state_offset = 66 = 2 * 32 + 2 *)
    rewrite !stwordsK' hst.                                                                                                                                                                                                  (* read the writes back as bytes, from the zero state *)
    by rewrite (prfmsg_prefix32 skprf{hr} optrand{hr} ctx_len{hr} h32).                                                                                                                                                      (* they give the prefix (prfmsg_prefix32) *)
  auto => &hr [[[[hpre hst] h16] h24] h32].                                                                                                                                                                                  (* no other n: the remaining case *)
  smt(spx_n_cases).                                                                                                                                                                                                          (* is impossible *)
seq 3 : (#[/1:10]pre /\ lazy_absorbed (prfmsg_prefix skprf optrand ctx_len ++ memread Glob.mem (to_uint ctx_ptr) (to_uint ctx_len)) (to_uint state_offset) state).                                                           (* after the context loop: prefix and context absorbed *)
+ while (#[/1:10]pre /\ 0 <= to_uint ctx_offset <= to_uint ctx_len
         /\ lazy_absorbed (prfmsg_prefix skprf optrand ctx_len ++ memread Glob.mem (to_uint ctx_ptr) (to_uint ctx_offset)) (to_uint state_offset) state).                                                                    (* invariant: the bytes read so far are lazily absorbed *)
  + wp.                                                                                                                                                                                                                      (* yes: *)
    if.                                                                                                                                                                                                                      (* was the block full? *)
    + wp.                                                                                                                                                                                                                    (* yes: *)
      ecall (_keccakf1600_correct state).                                                                                                                                                                                    (* the permutation of the state *)
      auto => &hr [[[hp [hoff hlz]] hc] hle] st' ->.                                                                                                                                                                         (* the invariant, the loop test, the full block, the permuted state *)
      move: hc hle; rewrite W64.ultE W64.uleE /= => hc hle.                                                                                                                                                                  (* the tests as integer comparisons *)
      have hso : to_uint state_offset{hr} = 136 by smt().                                                                                                                                                                    (* the block is exactly full *)
      have hoff1 : to_uint (ctx_offset{hr} + W64.one) = to_uint ctx_offset{hr} + 1.                                                                                                                                          (* the offset grows by one ... *)
      + by rewrite W64.to_uintD_small /=; smt(W64.to_uint_cmp).                                                                                                                                                              (* no overflow *)
      have hadr : to_uint (ctx_ptr{hr} + ctx_offset{hr}) = to_uint ctx_ptr{hr} + to_uint ctx_offset{hr}.                                                                                                                     (* the address of the byte read ... *)
      + by rewrite W64.to_uintD_small; smt(W64.to_uint_cmp).                                                                                                                                                                 (* no overflow (precondition) *)
      split; first exact hp.                                                                                                                                                                                                 (* the precondition is unchanged *)
      split; first smt().                                                                                                                                                                                                    (* 0 <= offset + 1 <= length *)
      rewrite hoff1 memread_rcons 1:/# -rcons_cat.                                                                                                                                                                           (* one more byte read: the absorbed bytes grow by it *)
      rewrite xor_byte 1:// /=.                                                                                                                                                                                              (* the byte xored in at offset 0 *)
      rewrite /loadW8 hadr.                                                                                                                                                                                                  (* the byte read is memory at pointer + offset *)
      by apply lazy_permute_xor; rewrite -hso.                                                                                                                                                                               (* permute, then absorb it *)
    auto => &hr [[[hp [hoff hlz]] hc] hle].                                                                                                                                                                                  (* no: the invariant, the loop test, a block that is not full *)
    move: hc hle; rewrite W64.ultE W64.uleE /= => hc hle.                                                                                                                                                                    (* the tests as integer comparisons *)
    have hlt : to_uint state_offset{hr} < 136 by smt().                                                                                                                                                                      (* room in the block *)
    have hoff1 : to_uint (ctx_offset{hr} + W64.one) = to_uint ctx_offset{hr} + 1.                                                                                                                                            (* the offset grows by one ... *)
    + by rewrite W64.to_uintD_small /=; smt(W64.to_uint_cmp).                                                                                                                                                                (* no overflow *)
    have hso1 : to_uint (state_offset{hr} + W64.one) = to_uint state_offset{hr} + 1.                                                                                                                                         (* the state offset grows by one ... *)
    + by rewrite W64.to_uintD_small /=; smt(W64.to_uint_cmp).                                                                                                                                                                (* no overflow *)
    have hadr : to_uint (ctx_ptr{hr} + ctx_offset{hr}) = to_uint ctx_ptr{hr} + to_uint ctx_offset{hr}.                                                                                                                       (* the address of the byte read ... *)
    + by rewrite W64.to_uintD_small; smt(W64.to_uint_cmp).                                                                                                                                                                   (* no overflow (precondition) *)
    split; first exact hp.                                                                                                                                                                                                   (* the precondition is unchanged *)
    split; first smt().                                                                                                                                                                                                      (* 0 <= offset + 1 <= length *)
    rewrite hoff1 hso1 memread_rcons 1:/# -rcons_cat.                                                                                                                                                                        (* one more byte read and absorbed *)
    rewrite xor_byte 1:/#.                                                                                                                                                                                                   (* the byte xored in at the offset *)
    rewrite /loadW8 hadr.                                                                                                                                                                                                    (* the byte read is memory at pointer + offset *)
    by apply lazy_xor.                                                                                                                                                                                                       (* absorb it *)
  auto => &hr [hp [hst hso]].                                                                                                                                                                                                (* entering the context loop: after the prefix *)
  have hn := spx_n_bounds.                                                                                                                                                                                                   (* n is 16, 24 or 32 *)
  split.                                                                                                                                                                                                                     (* entry, then exit *)
  + split; first exact hp.                                                                                                                                                                                                   (* the precondition holds *)
    have h0 : to_uint W64.zero = 0 by rewrite W64.to_uint0.                                                                                                                                                                  (* offset 0 *)
    split; first smt(W64.to_uint_cmp).                                                                                                                                                                                       (* 0 <= 0 <= length *)
    rewrite h0 /= /memread /= cats0.                                                                                                                                                                                         (* nothing read yet *)
    rewrite hso W64.of_uintK modz_small; first smt().                                                                                                                                                                        (* the offset is 3n + 2 *)
    rewrite hst -(size_prfmsg_prefix skprf{hr} optrand{hr} ctx_len{hr}).                                                                                                                                                     (* the state is the prefix, |prefix| = 3n + 2 *)
    by apply lazy_init; rewrite size_prfmsg_prefix /#.                                                                                                                                                                       (* a lazy absorption of the prefix *)
  move=> off' st' so' hc [hp' [hoff' hlz']].                                                                                                                                                                                 (* on exit: the loop test fails, the invariant holds *)
  move: hc; rewrite W64.ultE => hc.                                                                                                                                                                                          (* as integers *)
  have e : to_uint off' = to_uint ctx_len{hr} by smt().                                                                                                                                                                      (* so the whole context is read *)
  split; first exact hp'.                                                                                                                                                                                                    (* the precondition holds *)
  by rewrite -e.                                                                                                                                                                                                             (* and the state has absorbed it *)
seq 3 : (#[/1:10]pre /\ lazy_absorbed ((prfmsg_prefix skprf optrand ctx_len ++ memread Glob.mem (to_uint ctx_ptr) (to_uint ctx_len)) ++ memread Glob.mem (to_uint msg_ptr) (to_uint msg_len)) (to_uint state_offset) state). (* after the message loop: prefix, context and message absorbed *)
+ while (#[/1:10]pre /\ 0 <= to_uint msg_offset <= to_uint msg_len
         /\ lazy_absorbed ((prfmsg_prefix skprf optrand ctx_len ++ memread Glob.mem (to_uint ctx_ptr) (to_uint ctx_len)) ++ memread Glob.mem (to_uint msg_ptr) (to_uint msg_offset)) (to_uint state_offset) state).          (* invariant: the bytes read so far are lazily absorbed *)
  + wp.                                                                                                                                                                                                                      (* yes: *)
    if.                                                                                                                                                                                                                      (* was the block full? *)
    + wp.                                                                                                                                                                                                                    (* yes: *)
      ecall (_keccakf1600_correct state).                                                                                                                                                                                    (* the permutation of the state *)
      auto => &hr [[[hp [hoff hlz]] hc] hle] st' ->.                                                                                                                                                                         (* the invariant, the loop test, the full block, the permuted state *)
      move: hc hle; rewrite W64.ultE W64.uleE /= => hc hle.                                                                                                                                                                  (* the tests as integer comparisons *)
      have hso : to_uint state_offset{hr} = 136 by smt().                                                                                                                                                                    (* the block is exactly full *)
      have hoff1 : to_uint (msg_offset{hr} + W64.one) = to_uint msg_offset{hr} + 1.                                                                                                                                          (* the offset grows by one ... *)
      + by rewrite W64.to_uintD_small /=; smt(W64.to_uint_cmp).                                                                                                                                                              (* no overflow *)
      have hadr : to_uint (msg_ptr{hr} + msg_offset{hr}) = to_uint msg_ptr{hr} + to_uint msg_offset{hr}.                                                                                                                     (* the address of the byte read ... *)
      + by rewrite W64.to_uintD_small; smt(W64.to_uint_cmp).                                                                                                                                                                 (* no overflow (precondition) *)
      split; first exact hp.                                                                                                                                                                                                 (* the precondition is unchanged *)
      split; first smt().                                                                                                                                                                                                    (* 0 <= offset + 1 <= length *)
      rewrite hoff1 memread_rcons 1:/# -rcons_cat.                                                                                                                                                                           (* one more byte read: the absorbed bytes grow by it *)
      rewrite xor_byte 1:// /=.                                                                                                                                                                                              (* the byte xored in at offset 0 *)
      rewrite /loadW8 hadr.                                                                                                                                                                                                  (* the byte read is memory at pointer + offset *)
      by apply lazy_permute_xor; rewrite -hso.                                                                                                                                                                               (* permute, then absorb it *)
    auto => &hr [[[hp [hoff hlz]] hc] hle].                                                                                                                                                                                  (* no: the invariant, the loop test, a block that is not full *)
    move: hc hle; rewrite W64.ultE W64.uleE /= => hc hle.                                                                                                                                                                    (* the tests as integer comparisons *)
    have hlt : to_uint state_offset{hr} < 136 by smt().                                                                                                                                                                      (* room in the block *)
    have hoff1 : to_uint (msg_offset{hr} + W64.one) = to_uint msg_offset{hr} + 1.                                                                                                                                            (* the offset grows by one ... *)
    + by rewrite W64.to_uintD_small /=; smt(W64.to_uint_cmp).                                                                                                                                                                (* no overflow *)
    have hso1 : to_uint (state_offset{hr} + W64.one) = to_uint state_offset{hr} + 1.                                                                                                                                         (* the state offset grows by one ... *)
    + by rewrite W64.to_uintD_small /=; smt(W64.to_uint_cmp).                                                                                                                                                                (* no overflow *)
    have hadr : to_uint (msg_ptr{hr} + msg_offset{hr}) = to_uint msg_ptr{hr} + to_uint msg_offset{hr}.                                                                                                                       (* the address of the byte read ... *)
    + by rewrite W64.to_uintD_small; smt(W64.to_uint_cmp).                                                                                                                                                                   (* no overflow (precondition) *)
    split; first exact hp.                                                                                                                                                                                                   (* the precondition is unchanged *)
    split; first smt().                                                                                                                                                                                                      (* 0 <= offset + 1 <= length *)
    rewrite hoff1 hso1 memread_rcons 1:/# -rcons_cat.                                                                                                                                                                        (* one more byte read and absorbed *)
    rewrite xor_byte 1:/#.                                                                                                                                                                                                   (* the byte xored in at the offset *)
    rewrite /loadW8 hadr.                                                                                                                                                                                                    (* the byte read is memory at pointer + offset *)
    by apply lazy_xor.                                                                                                                                                                                                       (* absorb it *)
  auto => &hr [hp hlz].                                                                                                                                                                                                      (* entering the message loop: after the context *)
  split.                                                                                                                                                                                                                     (* entry, then exit *)
  + split; first exact hp.                                                                                                                                                                                                   (* the precondition holds *)
    have h0 : to_uint W64.zero = 0 by rewrite W64.to_uint0.                                                                                                                                                                  (* offset 0 *)
    split; first smt(W64.to_uint_cmp).                                                                                                                                                                                       (* 0 <= 0 <= length *)
    by rewrite h0 /= /memread /= cats0.                                                                                                                                                                                      (* nothing of the message read yet *)
  move=> off' st' so' hc [hp' [hoff' hlz']].                                                                                                                                                                                 (* on exit: the loop test fails, the invariant holds *)
  move: hc; rewrite W64.ultE => hc.                                                                                                                                                                                          (* as integers *)
  have e : to_uint off' = to_uint msg_len{hr} by smt().                                                                                                                                                                      (* so the whole message is read *)
  split; first exact hp'.                                                                                                                                                                                                    (* the precondition holds *)
  by rewrite -e.                                                                                                                                                                                                             (* and the state has absorbed it *)
seq 1 : (#[/1:10]pre /\ eager_absorbed (prfmsg_bytes Glob.mem skprf optrand ctx_ptr ctx_len msg_ptr msg_len) (to_uint state_offset) state).                                                                                  (* sub-step 4: the first consider_permute leaves an eager absorption *)
+ ecall (__shake256_consider_permute_correct state state_offset).                                                                                                                                                            (* permute if the block is full *)
  auto => &hr [hp hlz] rs ->.                                                                                                                                                                                                (* the absorbed bytes, the result of the call *)
  split; first exact hp.                                                                                                                                                                                                     (* the precondition is unchanged *)
  have [[_ ho] _] := hlz.                                                                                                                                                                                                    (* the offset is at most 136 *)
  rewrite /prfmsg_bytes.                                                                                                                                                                                                     (* the absorbed bytes, unfolded *)
  case: (136 <= to_uint state_offset{hr}) => hc /=.                                                                                                                                                                          (* a full block or not *)
  + have hso : to_uint state_offset{hr} = 136 by smt().                                                                                                                                                                      (* a full block: offset 136 *)
    move: hlz; rewrite hso => hlz.                                                                                                                                                                                           (* the lazy absorption with a full block *)
    exact (lazy_eager_full _ _ hlz).                                                                                                                                                                                         (* permuting the full block absorbs it *)
  apply lazy_eager; first exact hlz.                                                                                                                                                                                         (* a block that is not full ... *)
  smt().                                                                                                                                                                                                                     (* ... offset < 136 *)
seq 1 : (#[/1:10]pre /\ to_uint state_offset < 136
         /\ addratebit 136 state = ABSORB1600 (W8.of_int 31) 136 (prfmsg_bytes Glob.mem skprf optrand ctx_ptr ctx_len msg_ptr msg_len)).                                                                                     (* xoring in 0x1F: the SHAKE padding, but for the rate bit *)
+ auto => &hr [hp hea].                                                                                                                                                                                                      (* the eager absorption *)
  have [ho _] := hea.                                                                                                                                                                                                        (* the offset is below 136 *)
  split; first exact hp.                                                                                                                                                                                                     (* the precondition is unchanged *)
  split; first smt().                                                                                                                                                                                                        (* the offset is unchanged *)
  rewrite xor_byte 1:/#.                                                                                                                                                                                                     (* the code's xor is absorbing 0x1F at the offset *)
  exact (eager_pad _ _ _ _ hea).                                                                                                                                                                                             (* with the rate bit, the FIPS 202 absorption *)
seq 1 : (#[/1:10]pre /\ addratebit 136 state = ABSORB1600 (W8.of_int 31) 136 (prfmsg_bytes Glob.mem skprf optrand ctx_ptr ctx_len msg_ptr msg_len)).                                                                         (* the second consider_permute does nothing *)
+ ecall (__shake256_consider_permute_correct state state_offset).                                                                                                                                                            (* permute if the block is full *)
  auto => &hr [hp [ho ha]] rs ->.                                                                                                                                                                                            (* the padded state, the result of the call *)
  have hc : !(136 <= to_uint state_offset{hr}) by smt().                                                                                                                                                                     (* the block is not full ... *)
  rewrite hc /=.                                                                                                                                                                                                             (* ... so the state is unchanged *)
  by split.                                                                                                                                                                                                                  (* the precondition and the padded state *)
seq 1 : (#[/1:10]pre /\ state = ABSORB1600 (W8.of_int 31) 136 (prfmsg_bytes Glob.mem skprf optrand ctx_ptr ctx_len msg_ptr msg_len)).                                                                                        (* xoring in 0x80 at byte 135: the rate bit *)
+ wp.                                                                                                                                                                                                                        (* the xor of 0x80 *)
  skip => &hr [hp ha].                                                                                                                                                                                                       (* the state, but for the rate bit *)
  split; first exact hp.                                                                                                                                                                                                     (* the precondition is unchanged *)
  by rewrite xor_ratebit.                                                                                                                                                                                                    (* the code's xor is the rate bit *)
seq 1 : (#[/1:10]pre /\ state = keccak_f1600_op (ABSORB1600 (W8.of_int 31) 136 (prfmsg_bytes Glob.mem skprf optrand ctx_ptr ctx_len msg_ptr msg_len))).                                                                      (* the last permutation *)
+ ecall (_keccakf1600_correct state).                                                                                                                                                                                        (* the permutation of the state *)
  skip => &hr [hp ha] st' ->.                                                                                                                                                                                                (* the absorbed state, its permutation *)
  split; first exact hp.                                                                                                                                                                                                     (* the precondition is unchanged *)
  by rewrite ha.                                                                                                                                                                                                             (* the permutation of the FIPS 202 absorption *)
seq 1 : (#[/1:10]pre /\ forall j, 0 <= j < spx_n => out.[j] = nth W8.zero (SQUEEZE1600 136 spx_n (ABSORB1600 (W8.of_int 31) 136 (prfmsg_bytes Glob.mem skprf optrand ctx_ptr ctx_len msg_ptr msg_len))) j).                  (* the output: the first n bytes of the squeeze *)
+ have hn := spx_n_bounds.                                                                                                                                                                                                   (* n <= 32: one block *)
  if.                                                                                                                                                                                                                        (* the code path for this n, or the next test *)
  + auto => &hr [[hp hst] h16].                                                                                                                                                                                              (* n = 16: one 128-bit read and write *)
    split; first exact hp.                                                                                                                                                                                                   (* the precondition is unchanged *)
    move=> j hj.                                                                                                                                                                                                             (* byte j of the output *)
    rewrite squeeze_byte 1:/# 1:/# -hst.                                                                                                                                                                                     (* byte j of the squeeze is byte j of the state *)
    by apply out16; smt().                                                                                                                                                                                                   (* which the code copies, as j < 16 *)
  if.                                                                                                                                                                                                                        (* the code path for this n, or the next test *)
  + while (#[/1:10]pre /\ spx_n = 24 /\ state = keccak_f1600_op (ABSORB1600 (W8.of_int 31) 136 (prfmsg_bytes Glob.mem skprf optrand ctx_ptr ctx_len msg_ptr msg_len)) /\ 0 <= i <= 24
           /\ forall j, 0 <= j < i => out.[j] = nth W8.zero (SQUEEZE1600 136 spx_n (ABSORB1600 (W8.of_int 31) 136 (prfmsg_bytes Glob.mem skprf optrand ctx_ptr ctx_len msg_ptr msg_len))) j).                                (* n = 24: the output loop writes the first i bytes *)
    + auto => &hr [[hp [h24 [hst [hi hout]]]] hc].                                                                                                                                                                           (* one more output byte *)
      split; first exact hp.                                                                                                                                                                                                 (* the precondition is unchanged *)
      split; first exact h24.                                                                                                                                                                                                (* n is still 24 *)
      split; first exact hst.                                                                                                                                                                                                (* the state is unchanged *)
      split; first smt().                                                                                                                                                                                                    (* 0 <= i + 1 <= 24 *)
      move=> j hj.                                                                                                                                                                                                           (* byte j of the output *)
      rewrite Array_spx_n.get_setE 1:/#.                                                                                                                                                                                     (* byte i was just written *)
      case: (j = i{hr}) => [->|hne].                                                                                                                                                                                         (* the new byte or an earlier one *)
      + by rewrite squeeze_byte 1:/# 1:/# -hst.                                                                                                                                                                              (* byte i of the squeeze is the byte the code reads *)
      by apply hout; smt().                                                                                                                                                                                                  (* an earlier byte is unchanged *)
    auto => &hr [[[hp hst] h16] h24].                                                                                                                                                                                        (* before the output loop *)
    split.                                                                                                                                                                                                                   (* entry, then exit *)
    + split; first exact hp.                                                                                                                                                                                                 (* the precondition holds *)
      split; first exact h24.                                                                                                                                                                                                (* n = 24 *)
      split; first exact hst.                                                                                                                                                                                                (* the permuted state *)
      split; first done.                                                                                                                                                                                                     (* 0 <= 0 <= 24 *)
      smt().                                                                                                                                                                                                                 (* no bytes written yet *)
    move=> i0 out0 hc [hp' [h24' [hst' [hi hout]]]].                                                                                                                                                                         (* after the output loop *)
    split; first exact hp'.                                                                                                                                                                                                  (* the precondition holds *)
    move=> j hj.                                                                                                                                                                                                             (* byte j of the output *)
    by apply hout; smt().                                                                                                                                                                                                    (* the loop wrote all 24 bytes *)
  if.                                                                                                                                                                                                                        (* the code path for this n, or the next test *)
  + auto => &hr [[[[hp hst] h16] h24] h32].                                                                                                                                                                                  (* n = 32: one 256-bit read and write *)
    split; first exact hp.                                                                                                                                                                                                   (* the precondition is unchanged *)
    move=> j hj.                                                                                                                                                                                                             (* byte j of the output *)
    rewrite squeeze_byte 1:/# 1:/# -hst.                                                                                                                                                                                     (* byte j of the squeeze is byte j of the state *)
    by apply out32; smt().                                                                                                                                                                                                   (* which the code copies, as j < 32 *)
  auto => &hr [[[[hp hst] h16] h24] h32].                                                                                                                                                                                    (* no other n: the remaining case *)
  smt(spx_n_cases).                                                                                                                                                                                                          (* is impossible *)
skip => &hr [hp hout].                                                                                                                                                                                                       (* the end of pRF_msg *)
have hn := spx_n_bounds.                                                                                                                                                                                                     (* n <= 32: one block *)
move: hp => [hmem [hsk [hopt [hcp [hcl [hmp [hml [hcl255 _]]]]]]]].                                                                                                                                                          (* the unchanged inputs *)
move: hout; rewrite hmem hsk hopt hcp hcl hmp hml => hout.                                                                                                                                                                   (* the squeeze of the inputs *)
split; first done.                                                                                                                                                                                                           (* memory is unchanged *)
rewrite (prfmsg_bytes_spec _mem _sk _opt _cp _cl _mp _ml hcl255).                                                                                                                                                            (* sub-step 5: PRF_msg is SHAKE256 of the absorbed bytes ... *)
rewrite -shake_squeeze.                                                                                                                                                                                                      (* ... which is the squeeze of their absorption *)
apply (eq_from_nth W8.zero).                                                                                                                                                                                                 (* compare the bytes ... *)
+ by rewrite Array_spx_n.size_to_list size_SQUEEZE1600 // /#.                                                                                                                                                                (* ... both n of them ... *)
move=> j; rewrite Array_spx_n.size_to_list => hj.                                                                                                                                                                            (* ... one by one: byte j *)
rewrite -hout 1:/#.                                                                                                                                                                                                          (* the code wrote byte j of the squeeze *)
by rewrite nth_to_list_n /#.                                                                                                                                                                                                 (* nth of to_list is the array read *)
qed.

(* Here we prove that pRF_msg always terminates. *)
lemma pRF_msg_ll : islossless M.pRF_msg.
proof.
proc.                                                          (* replace the procedure by its body *)
seq 2 : true => //.                                            (* the state initialisation ... *)
+ call __state_init_ll.                                        (* ... calls __state_init, which terminates *)
  by auto.                                                     (* the rest is an assignment *)
seq 1 : true => //.                                            (* the prefix: three code paths *)
+ if.                                                          (* n = 16 *)
  + by auto.                                                   (* straight-line code *)
  if.                                                          (* n = 24 *)
  + wp.                                                        (* the last two bytes and the offset *)
    while (true) (24 - i).                                     (* opt_rand: i counts up to 24 *)
    + move=> z.                                                (* the variant before the step *)
      by auto; smt().                                          (* one more byte, closer to 24 *)
    wp.                                                        (* i <- 0 *)
    while (true) (24 - i).                                     (* SK.prf: i counts up to 24 *)
    + move=> z.                                                (* the variant before the step *)
      by auto; smt().                                          (* one more byte, closer to 24 *)
    by auto; smt().                                            (* the loops stop at i = 24 *)
  if.                                                          (* n = 32 *)
  + by auto.                                                   (* straight-line code *)
  by auto.                                                     (* no other n: nothing to run *)
seq 3 : true => //.                                            (* the context loop *)
+ while (true) (W64.to_uint ctx_len - W64.to_uint ctx_offset). (* ctx_offset counts up to ctx_len *)
  + move=> z.                                                  (* the variant before the step *)
    wp.                                                        (* the xor of the byte and the offsets *)
    if.                                                        (* a full block or not *)
    + wp.                                                      (* the offset reset *)
      call _keccakf1600_ll.                                    (* the permutation terminates *)
      by auto; smt(ult_variant).                               (* one more byte, closer to ctx_len *)
    by auto; smt(ult_variant).                                 (* one more byte, closer to ctx_len *)
  by auto; smt(W64.ultE).                                      (* the loop stops at ctx_offset = ctx_len *)
seq 3 : true => //.                                            (* the message loop *)
+ while (true) (W64.to_uint msg_len - W64.to_uint msg_offset). (* msg_offset counts up to msg_len *)
  + move=> z.                                                  (* the variant before the step *)
    wp.                                                        (* the xor of the byte and the offsets *)
    if.                                                        (* a full block or not *)
    + wp.                                                      (* the offset reset *)
      call _keccakf1600_ll.                                    (* the permutation terminates *)
      by auto; smt(ult_variant).                               (* one more byte, closer to msg_len *)
    by auto; smt(ult_variant).                                 (* one more byte, closer to msg_len *)
  by auto; smt(W64.ultE).                                      (* the loop stops at msg_offset = msg_len *)
seq 5 : true => //.                                            (* the padding and the last permutation *)
+ call _keccakf1600_ll.                                        (* the last permutation terminates *)
  wp.                                                          (* the xor of 0x80 *)
  call __shake256_consider_permute_ll.                         (* the second consider_permute terminates *)
  wp.                                                          (* the xor of 0x1F *)
  call __shake256_consider_permute_ll.                         (* the first consider_permute terminates *)
  by auto.                                                     (* nothing else to run *)
if.                                                            (* the output: n = 16 *)
+ by auto.                                                     (* straight-line code *)
if.                                                            (* n = 24 *)
+ while (true) (24 - i).                                       (* the output loop: i counts up to 24 *)
  + move=> z.                                                  (* the variant before the step *)
    by auto; smt().                                            (* one more byte, closer to 24 *)
  by auto; smt().                                              (* the loop stops at i = 24 *)
if.                                                            (* n = 32 *)
+ by auto.                                                     (* straight-line code *)
by auto.                                                       (* no other n: nothing to run *)
qed.

(* Here we prove the overall statement: pRF_msg terminates and its output
   is correct w.r.t. the specification. *)
lemma pRF_msg_ph (_mem : global_mem_t) (_sk _opt : W8.t Array_spx_n.t)
                (_cp _cl _mp _ml : W64.t) :
  phoare [M.pRF_msg :
           Glob.mem = _mem /\ skprf = _sk /\ optrand = _opt
           /\ ctx_ptr = _cp /\ ctx_len = _cl /\ msg_ptr = _mp /\ msg_len = _ml
           /\ W64.to_uint _cl <= 255
           /\ W64.to_uint _cp + W64.to_uint _cl < W64.modulus
           /\ W64.to_uint _mp + W64.to_uint _ml < W64.modulus
           ==>
           Glob.mem = _mem
           /\ Array_spx_n.to_list res
              = PRF_msg p (Array_spx_n.to_list _sk) (Array_spx_n.to_list _opt)
                  (pure_message (memread _mem (W64.to_uint _cp) (W64.to_uint _cl))
                                (memread _mem (W64.to_uint _mp) (W64.to_uint _ml)))] = 1%r.
proof.
by conseq pRF_msg_ll (pRF_msg_correct _mem _sk _opt _cp _cl _mp _ml). (* combine termination and correctness *)
qed.

(* Here we prove that __PRF_msg always terminates. *)
lemma __PRF_msg_ll : islossless M.__PRF_msg.
proof.
proc.            (* replace the procedure by its body *)
wp.              (* step back over the copy after the call *)
call pRF_msg_ll. (* pRF_msg terminates *)
auto.            (* the copies before the call terminate *)
qed.

(* Here we prove that if __PRF_msg terminates, its output is correct:
   PRF_msg of FIPS 205, as for pRF_msg, which it calls. *)
lemma __PRF_msg_correct (_mem : global_mem_t) (_sk _opt : W8.t Array_spx_n.t)
                (_cp _cl _mp _ml : W64.t) :
  hoare [M.__PRF_msg :
           Glob.mem = _mem /\ skprf = _sk /\ optrand = _opt
           /\ ctx_ptr = _cp /\ ctx_len = _cl /\ msg_ptr = _mp /\ msg_len = _ml
           /\ W64.to_uint _cl <= 255
           /\ W64.to_uint _cp + W64.to_uint _cl < W64.modulus
           /\ W64.to_uint _mp + W64.to_uint _ml < W64.modulus
           ==>
           Glob.mem = _mem
           /\ Array_spx_n.to_list res
              = PRF_msg p (Array_spx_n.to_list _sk) (Array_spx_n.to_list _opt)
                  (pure_message (memread _mem (W64.to_uint _cp) (W64.to_uint _cl))
                                (memread _mem (W64.to_uint _mp) (W64.to_uint _ml)))].
proof.
proc.                                                                           (* replace the procedure by its body *)
wp.                                                                             (* step back over the copy after the call *)
ecall (pRF_msg_correct Glob.mem skprf optrand ctx_ptr ctx_len msg_ptr msg_len). (* pRF_msg computes PRF_msg *)
auto.                                                                           (* the copies keep the arguments *)
qed.

(* Here we prove the overall statement: __PRF_msg terminates and its
   output is correct w.r.t. the specification. *)
lemma __PRF_msg_ph (_mem : global_mem_t) (_sk _opt : W8.t Array_spx_n.t)
                (_cp _cl _mp _ml : W64.t) :
  phoare [M.__PRF_msg :
           Glob.mem = _mem /\ skprf = _sk /\ optrand = _opt
           /\ ctx_ptr = _cp /\ ctx_len = _cl /\ msg_ptr = _mp /\ msg_len = _ml
           /\ W64.to_uint _cl <= 255
           /\ W64.to_uint _cp + W64.to_uint _cl < W64.modulus
           /\ W64.to_uint _mp + W64.to_uint _ml < W64.modulus
           ==>
           Glob.mem = _mem
           /\ Array_spx_n.to_list res
              = PRF_msg p (Array_spx_n.to_list _sk) (Array_spx_n.to_list _opt)
                  (pure_message (memread _mem (W64.to_uint _cp) (W64.to_uint _cl))
                                (memread _mem (W64.to_uint _mp) (W64.to_uint _ml)))] = 1%r.
proof.
by conseq __PRF_msg_ll (__PRF_msg_correct _mem _sk _opt _cp _cl _mp _ml). (* combine termination and correctness *)
qed.

(* ------------------------------------------------------------------ *)
(* Four tweakable hashes at once: thash_x4                            *)

(* thash_x4 computes out_l = SHAKE256(PK.seed || ADRS_l || M_l, 8n) for
   the four lanes l = 0..3 on the four-way Keccak state, in which word k
   of lane l is the 64-bit part l of the 256-bit word k. Each input fits
   one block, so the code builds the padded block directly, permutes once
   and copies the first n bytes of every lane. There are three variants:
   M of n bytes (thash_x4_n), with per-lane key pair addresses
   (thash_x4_n_kp), and M of 2n bytes (thash_x4_2n). *)

(* An input shorter than 135 bytes is absorbed in one block: the SHAKE
   padding (0x1F after it, the rate bit at byte 135) on the zero state,
   with no permutation yet. *)
lemma absorb_one_block (L : W8.t list) :
  size L < 135 =>
  ABSORB1600 (W8.of_int 31) 136 L = addratebit 136 (bytes2state (rcons L (W8.of_int 31))).
proof.
move=> hL.                                                         (* one block *)
have hs := size_ge0 L.                                             (* a length is nonnegative *)
rewrite /ABSORB1600 /stateabsorb_last /stateabsorb.                (* the FIPS 202 absorption, unfolded *)
rewrite (chunkremains_small 136 L) 1:/#.                           (* all of L remains for the last block *)
rewrite (chunk_take_eq 136 L) // divz_small 1:/# /= take0.         (* and no whole block comes before it *)
rewrite BitEncoding.BitChunking.chunk_nil /stateabsorb_iblocks /=. (* nothing absorbed and permuted: the zero state *)
by rewrite addstate_st0.                                           (* the zero state plus the padded block is the block *)
qed.

(* Byte i of the padded one-block input X: X itself, the 0x1F right after
   it, the rate bit 0x80 at byte 135, zeros elsewhere. *)
op blockbyte (X : W8.t list) (i : int) : W8.t =
  if i < size X then nth W8.zero X i
  else if i = size X then W8.of_int 31
  else if i = 135 then W8.of_int 128
  else W8.zero.

(* Byte b of word k of the absorbed one-block state is byte 8k + b of the
   padded block. *)
lemma block_byte (X : W8.t list) (k b : int) :
  size X < 135 => 0 <= k < 25 => 0 <= b < 8 =>
  (ABSORB1600 (W8.of_int 31) 136 X).[k] \bits8 b = blockbyte X (8 * k + b).
proof.
move=> hX hk hb.                                               (* one block, a word and a byte in it *)
rewrite absorb_one_block // /addratebit /addratebit8.          (* the padded block with the rate bit *)
rewrite Array25.initiE //=.                                    (* word k of the state, as bytes ... *)
rewrite WArray200.get64E W8u8.pack8bE // W8u8.Pack.initiE //=. (* ... byte b of it is byte 8k + b *)
rewrite -bytes2stbytesP stwordsK.                              (* the bytes of the block *)
rewrite WArray200.get_setE 1:/#.                               (* the rate bit at byte 135, or not *)
rewrite !WArray200.get_of_list 1,2:/#.                         (* bytes of the list X ++ [0x1F] *)
rewrite !nth_rcons /blockbyte.                                 (* X, then 0x1F, then zeros *)
case: (8 * k + b = 135) => h.                                  (* byte 135? *)
+ smt(W8.xor0w).                                               (* zero xor 0x80 *)
smt().                                                         (* any other byte: the same *)
qed.

(* The four n-byte messages are an Array_sk_bytes: read it with .[_]. *)
import Array_sk_bytes.

(* M_l, the message of lane l: n bytes of the input from offset l n. *)
op x4_in (inp : W8.t Array_sk_bytes.t) (l : int) : W8.t list =
  mkseq (fun i => inp.[l * spx_n + i]) spx_n.

(* The input lane l hashes: PK.seed || ADRS_l || M_l. *)
op x4_input (pk : W8.t Array_spx_n.t) (a w67 : W32.t Array8.t) (inp : W8.t Array_sk_bytes.t) (l : int) : W8.t list =
  Array_spx_n.to_list pk ++ adrs_bytes (adrs_lane a w67 l) ++ x4_in inp l.

(* The input of a lane has 2n + 32 bytes. *)
lemma size_x4_input (pk : W8.t Array_spx_n.t) (a w67 : W32.t Array8.t) (inp : W8.t Array_sk_bytes.t) (l : int) :
  size (x4_input pk a w67 inp l) = 2 * spx_n + 32.
proof.
rewrite /x4_input /x4_in !size_cat Array_spx_n.size_to_list size_adrs_bytes size_mkseq. (* n, 32 and n bytes *)
smt(ge0_spx_n).                                                                         (* max 0 n = n *)
qed.

(* Byte i of the padded block of lane l: PK.seed, ADRS_l, M_l, then the
   padding. *)
lemma blockbyte_x4 (pk : W8.t Array_spx_n.t) (a w67 : W32.t Array8.t) (inp : W8.t Array_sk_bytes.t) (l i : int) :
  0 <= i =>
  blockbyte (x4_input pk a w67 inp l) i
  = if i < spx_n then pk.[i]
    else if i < spx_n + 32 then nth W8.zero (adrs_bytes (adrs_lane a w67 l)) (i - spx_n)
    else if i < 2 * spx_n + 32 then inp.[l * spx_n + (i - spx_n - 32)]
    else if i = 2 * spx_n + 32 then W8.of_int 31
    else if i = 135 then W8.of_int 128
    else W8.zero.
proof.
move=> hi.                                                   (* a byte position *)
have hn := spx_n_bounds.                                     (* n is 16, 24 or 32 *)
rewrite /blockbyte size_x4_input /x4_input -!catA.           (* PK.seed ++ (ADRS_l ++ M_l), then the padding *)
case: (i < 2 * spx_n + 32) => h3.                            (* in the input, or in the padding? *)
- rewrite !nth_cat Array_spx_n.size_to_list size_adrs_bytes. (* in PK.seed, ADRS_l or M_l? *)
  have -> : max 0 spx_n = spx_n by smt().                    (* PK.seed has n bytes *)
  case: (i < spx_n) => h1.                                   (* in PK.seed, or after it? *)
  + by rewrite nth_to_list_n /#.                             (* in PK.seed *)
  case: (i - spx_n < 32) => h2.                              (* in ADRS_l, or after it? *)
  + smt().                                                   (* in ADRS_l *)
  rewrite /x4_in nth_mkseq 1:/# /=.                          (* in M_l *)
  smt().                                                     (* the same byte of the input *)
smt().                                                       (* in the padding: the same on both sides *)
qed.

(* The block lane l absorbs, before the permutation: PK.seed || ADRS_l ||
   M_l with the SHAKE padding. *)
op x4_block (pk : W8.t Array_spx_n.t) (a w67 : W32.t Array8.t) (inp : W8.t Array_sk_bytes.t) (l : int) : W64.t Array25.t =
  ABSORB1600 (W8.of_int 31) 136 (x4_input pk a w67 inp l).

(* n is a multiple of 8: the state words of PK.seed and M_l are whole. *)
lemma spx_n_div8 : spx_n %/ 8 * 8 = spx_n.
proof.
by case: spx_n_cases => [->|[->|->]]. (* 16, 24 and 32 *)
qed.

(* Byte b of word k of the block of lane l is byte 8k + b of its padded
   input. *)
lemma x4_block_byte (pk : W8.t Array_spx_n.t) (a w67 : W32.t Array8.t) (inp : W8.t Array_sk_bytes.t) (l k b : int) :
  0 <= k < 25 => 0 <= b < 8 =>
  (x4_block pk a w67 inp l).[k] \bits8 b = blockbyte (x4_input pk a w67 inp l) (8 * k + b).
proof.
move=> hk hb.                    (* a word and a byte in it *)
rewrite /x4_block block_byte //. (* one block *)
rewrite size_x4_input.           (* of 2n + 32 bytes ... *)
smt(spx_n_bounds).               (* ... which is below 135 *)
qed.

(* Lane l of the PK.seed word k (k < n/8): broadcast, it is word k of the
   block. *)
lemma x4_word_pk (pk : W8.t Array_spx_n.t) (a w67 : W32.t Array8.t) (inp : W8.t Array_sk_bytes.t) (k l : int) :
  0 <= k < spx_n %/ 8 => 0 <= l < 4 =>
  VPBROADCAST_4u64 (get64_direct (WArray_spx_n.init8 (fun i => pk.[i])) (8 * k)) \bits64 l
  = (x4_block pk a w67 inp l).[k].
proof.
move=> hk hl.                                                     (* a word of PK.seed and a lane *)
have hn := spx_n_bounds.                                          (* n is 16, 24 or 32 *)
have h8 := spx_n_div8.                                            (* n is a multiple of 8 *)
rewrite VPBROADCAST_4u64_bits64 //.                               (* every lane holds the word *)
apply W8u8.wordP => b hb.                                         (* compare byte by byte: byte b *)
rewrite x4_block_byte 1:/# // blockbyte_x4 1:/#.                  (* byte 8k + b of the block ... *)
rewrite ifT 1:/#.                                                 (* ... is in PK.seed *)
rewrite WArray_spx_n.get64E W8u8.pack8bE // W8u8.Pack.initiE //=. (* byte 8k + b of the read ... *)
by rewrite /WArray_spx_n.init8 WArray_spx_n.initiE 1:/#.          (* ... is byte 8k + b of PK.seed *)
qed.

(* The shared ADRS word j (j < 3, ADRS words 2j, 2j + 1), byte swapped:
   it is word n/8 + j of the block of every lane. *)
lemma x4_word_adrs (pk : W8.t Array_spx_n.t) (a w67 : W32.t Array8.t) (inp : W8.t Array_sk_bytes.t) (j l : int) :
  0 <= j < 3 => 0 <= l < 4 =>
  VPSHUFB_256 (get256_direct (WArray32.init32 (fun i => a.[i])) 0) thash_x4_n__THASH_X4_BSWAP32 \bits64 j
  = (x4_block pk a w67 inp l).[spx_n %/ 8 + j].
proof.
move=> hj hl.                                    (* a shared ADRS word and a lane *)
have hn := spx_n_bounds.                         (* n is 16, 24 or 32 *)
have h8 := spx_n_div8.                           (* n is a multiple of 8 *)
apply W8u8.wordP => b hb.                        (* compare byte by byte: byte b *)
rewrite (adrs_shared_byte a w67 j l b) //.       (* byte 8j + b of ADRS_l *)
rewrite x4_block_byte 1:/# // blockbyte_x4 1:/#. (* byte n + 8j + b of the block ... *)
rewrite ifF 1:/# ifT 1:/#.                       (* ... is in ADRS_l *)
congr.                                           (* at the same position *)
smt().                                           (* n + 8j + b - n = 8j + b *)
qed.

(* The per-lane ADRS word (ADRS words 6 and 7 of each lane, from w67),
   byte swapped: lane l of it is word n/8 + 3 of the block of lane l. *)
lemma x4_word_w67 (pk : W8.t Array_spx_n.t) (a w67 : W32.t Array8.t) (inp : W8.t Array_sk_bytes.t) (l : int) :
  0 <= l < 4 =>
  VPSHUFB_256 (get256_direct (WArray32.init32 (fun i => w67.[i])) 0) thash_x4_n__THASH_X4_BSWAP32 \bits64 l
  = (x4_block pk a w67 inp l).[spx_n %/ 8 + 3].
proof.
move=> hl.                                       (* a lane *)
have hn := spx_n_bounds.                         (* n is 16, 24 or 32 *)
have h8 := spx_n_div8.                           (* n is a multiple of 8 *)
apply W8u8.wordP => b hb.                        (* compare byte by byte: byte b *)
rewrite (adrs_lane_byte a w67 l b) //.           (* byte 24 + b of ADRS_l *)
rewrite x4_block_byte 1:/# // blockbyte_x4 1:/#. (* byte n + 24 + b of the block ... *)
rewrite ifF 1:/# ifT 1:/#.                       (* ... is in ADRS_l *)
congr.                                           (* at the same position *)
smt().                                           (* n + 24 + b - n = 24 + b *)
qed.

(* Word k of M_l (k < n/8), read from the input at l n + 8k: it is word
   n/8 + 4 + k of the block of lane l. *)
lemma x4_word_in (pk : W8.t Array_spx_n.t) (a w67 : W32.t Array8.t) (inp : W8.t Array_sk_bytes.t) (k l : int) :
  0 <= k < spx_n %/ 8 => 0 <= l < 4 =>
  WArray_sk_bytes.get64_direct (WArray_sk_bytes.init8 (fun i => inp.[i])) (l * spx_n + 8 * k)
  = (x4_block pk a w67 inp l).[spx_n %/ 8 + 4 + k].
proof.
move=> hk hl.                                                        (* a word of M_l and a lane *)
have hn := spx_n_bounds.                                             (* n is 16, 24 or 32 *)
have h8 := spx_n_div8.                                               (* n is a multiple of 8 *)
apply W8u8.wordP => b hb.                                            (* compare byte by byte: byte b *)
rewrite x4_block_byte 1:/# // blockbyte_x4 1:/#.                     (* byte n + 32 + 8k + b of the block ... *)
rewrite ifF 1:/# ifF 1:/# ifT 1:/#.                                  (* ... is in M_l *)
rewrite WArray_sk_bytes.get64E W8u8.pack8bE // W8u8.Pack.initiE //=. (* byte b of the read ... *)
rewrite /WArray_sk_bytes.init8 WArray_sk_bytes.initiE 1:/# /=.       (* ... is an input byte *)
congr.                                                               (* at the same position *)
smt().                                                               (* l n + 8k + b *)
qed.

(* The padding word (2n + 32)/8 of every lane is 0x1F. *)
lemma x4_word_pad (pk : W8.t Array_spx_n.t) (a w67 : W32.t Array8.t) (inp : W8.t Array_sk_bytes.t) (l : int) :
  (x4_block pk a w67 inp l).[(spx_n + 32 + spx_n) %/ 8] = W64.of_int 31.
proof.
have hn := spx_n_bounds.                                                      (* n is 16, 24 or 32 *)
have hp : (spx_n + 32 + spx_n) %/ 8 * 8 = 2 * spx_n + 32 by smt(spx_n_cases). (* the input ends at a word boundary *)
apply W8u8.wordP => b hb.                                                     (* compare byte by byte: byte b *)
rewrite x4_block_byte 1:/# // blockbyte_x4 1:/#.                              (* byte 2n + 32 + b of the block *)
rewrite w64_1F_byte //.                                                       (* 0x1F, then zeros *)
case: (b = 0) => hb0.                                                         (* the first byte? *)
+ smt().                                                                      (* byte 0: the 0x1F right after the input *)
smt().                                                                        (* then zeros *)
qed.

(* Word 16 of every lane holds the rate bit: 0x80 in its last byte. *)
lemma x4_word_rate (pk : W8.t Array_spx_n.t) (a w67 : W32.t Array8.t) (inp : W8.t Array_sk_bytes.t) (l : int) :
  (x4_block pk a w67 inp l).[16] = W64.of_int 9223372036854775808.
proof.
have hn := spx_n_bounds.                    (* n is 16, 24 or 32 *)
apply W8u8.wordP => b hb.                   (* compare byte by byte: byte b *)
rewrite x4_block_byte // blockbyte_x4 1:/#. (* byte 128 + b of the block *)
rewrite w64_80_byte //.                     (* zeros, then 0x80 *)
case: (b = 7) => hb7.                       (* the last byte? *)
+ by rewrite hb7 /= !ifF /#.                (* byte 135: the rate bit *)
by rewrite !ifF /#.                         (* zeros *)
qed.

(* The other words, after the padding word and apart from word 16, are
   zero. *)
lemma x4_word_zero (pk : W8.t Array_spx_n.t) (a w67 : W32.t Array8.t) (inp : W8.t Array_sk_bytes.t) (k l : int) :
  (spx_n + 32 + spx_n) %/ 8 < k < 25 => k <> 16 =>
  (x4_block pk a w67 inp l).[k] = W64.zero.
proof.
move=> hk h16.                                                                (* a word after the padding word, not word 16 *)
have hn := spx_n_bounds.                                                      (* n is 16, 24 or 32 *)
have hp : (spx_n + 32 + spx_n) %/ 8 * 8 = 2 * spx_n + 32 by smt(spx_n_cases). (* the input ends at a word boundary *)
apply W8u8.wordP => b hb.                                                     (* compare byte by byte: byte b *)
rewrite x4_block_byte 1:/# // blockbyte_x4 1:/#.                              (* byte 8k + b of the block *)
rewrite w64_0_byte //.                                                        (* zeros *)
by rewrite !ifF /#.                                                           (* past the input and the 0x1F, not byte 135 *)
qed.

(* Here we prove that thash_x4_n____thash_x4 (M of n bytes) always terminates. *)
lemma thash_x4_n____thash_x4_ll : islossless M.thash_x4_n____thash_x4.
proof.
proc.                        (* replace the procedure by its body *)
while (true) (4 - l).        (* the output: l counts up to 4 lanes *)
+ move=> z.                  (* the variant before the step *)
  wp.                        (* the lane counter *)
  while (true) (inc - k).    (* the n/8 words of lane l *)
  + move=> z'.               (* the variant before the step *)
    by auto; smt().          (* one more word, closer to n/8 *)
  by auto; smt().            (* the inner loop stops; one more lane *)
wp.                          (* l <- 0 *)
call _keccakf1600_avx2x4_ll. (* the four-way permutation terminates *)
while (true) (25 - k).       (* zeros in the rest of the state: k counts up to 25 *)
+ move=> z.                  (* the variant before the step *)
  by auto; smt().            (* one more word, closer to 25 *)
wp.                          (* the padding *)
while (true) (inc - k).      (* M: k counts up to its number of words *)
+ move=> z.                  (* the variant before the step *)
  by auto; smt().            (* one more word *)
wp.                          (* ADRS *)
while (true) (inc - k).      (* PK.seed: k counts up to n/8 *)
+ move=> z.                  (* the variant before the step *)
  by auto; smt().            (* one more word, closer to n/8 *)
by auto; smt().              (* every loop stops *)
qed.

(* The four-way state holds the blocks of the four lanes in its words
   0 .. K-1: lane l of word k is word k of the block of lane l. *)
op x4_built (st : W256.t Array25.t) (pk : W8.t Array_spx_n.t) (a w67 : W32.t Array8.t)
            (inp : W8.t Array_sk_bytes.t) (K : int) : bool =
  forall k, 0 <= k < K => forall l, 0 <= l < 4 => st.[k] \bits64 l = (x4_block pk a w67 inp l).[k].

(* A 64-bit store into out at byte offset o0, read back as bytes: bytes
   o0 .. o0 + 7 are the word, little-endian; the others are unchanged. *)
lemma out_store (o : W8.t Array_sk_bytes.t) (o0 : int) (t : W64.t) (j : int) :
  0 <= o0 => o0 + 8 <= 4 * spx_n => 0 <= j < 4 * spx_n =>
  (Array_sk_bytes.init (WArray_sk_bytes.get8 (WArray_sk_bytes.set64_direct (WArray_sk_bytes.init8 (fun i => o.[i])) o0 t))).[j]
  = if o0 <= j < o0 + 8 then t \bits8 (j - o0) else o.[j].
proof.
move=> ho hs hj.                                                                     (* a store inside out, a byte of out *)
have hsz : sk_bytes = 4 * spx_n by rewrite /sk_bytes.                                (* out has 4n bytes *)
rewrite Array_sk_bytes.initiE 1:/# /=.                                               (* byte j of the result *)
rewrite WArray_sk_bytes.get8_set64_directE //.                                       (* inside the stored word, or not *)
case: (o0 <= j < o0 + 8) => // _.                                                    (* outside: *)
by rewrite /WArray_sk_bytes.get8 /WArray_sk_bytes.init8 WArray_sk_bytes.initiE 1:/#. (* the old byte *)
qed.

(* The code reads 64-bit word 4k + l of the four-way state: that is lane l
   of word k. *)
lemma x4_read_lane (st : W256.t Array25.t) (k l : int) :
  0 <= k < 25 => 0 <= l < 4 =>
  get64_direct (WArray800.init256 (fun i => st.[i])) (8 * (4 * k + l)) = st.[k] \bits64 l.
proof.
move=> hk hl.                                (* a word and a lane *)
rewrite (get64_init256 st (4 * k + l)) 1:/#. (* word (4k + l) / 4, lane (4k + l) mod 4 ... *)
by congr; [congr | ]; smt().                 (* ... is word k, lane l *)
qed.

(* Byte i of a squeeze of n bytes (one block) is byte i mod 8 of word i / 8
   of the permuted state. *)
lemma squeeze_byte_n (A : W64.t Array25.t) (i : int) :
  0 <= i < spx_n =>
  nth W8.zero (SQUEEZE1600 136 spx_n A) i = (keccak_f1600_op A).[i %/ 8] \bits8 (i %% 8).
proof.
move=> hi.                                                          (* a byte of the output *)
have hn := spx_n_bounds.                                            (* n <= 32: one block *)
rewrite (squeeze_byte A spx_n i) 1,2:/#.                            (* byte i of the permuted state *)
by rewrite /WArray200.get8 /WArray200.init64 WArray200.initiE 1:/#. (* as byte i mod 8 of word i / 8 *)
qed.

(* Here we prove that if thash_x4_n____thash_x4 terminates, its output is
   correct: lane l of out is F of FIPS 205 on PK.seed, ADRS_l and M_l. *)
lemma thash_x4_n____thash_x4_correct (_in : W8.t Array_sk_bytes.t) (_pk : W8.t Array_spx_n.t) (_a _w : W32.t Array8.t) :
  hoare [M.thash_x4_n____thash_x4 :
           in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ w67 = _w
           ==>
           forall l, 0 <= l < 4 =>
             mkseq (fun i => res.[l * spx_n + i]) spx_n
             = F p (Array_spx_n.to_list _pk) (adrs_bytes (adrs_lane _a _w l)) (x4_in _in l)].
proof.
proc.                                                                                                                                                                                                                                                                                                                                       (* replace the procedure by its body *)
have hn := spx_n_bounds.                                                                                                                                                                                                                                                                                                                    (* n is 16, 24 or 32 *)
have h8 := spx_n_div8.                                                                                                                                                                                                                                                                                                                      (* n is a multiple of 8 *)
seq 4 : (#pre /\ x4_built st pkseed adrs w67 in_0 (spx_n %/ 8)).                                                                                                                                                                                                                                                                            (* after the PK.seed loop: words 0 .. n/8 - 1 built *)
+ while (#pre /\ inc = spx_n %/ 8 /\ 0 <= k <= inc /\ x4_built st pkseed adrs w67 in_0 k).                                                                                                                                                                                                                                                  (* invariant: words 0 .. k - 1 built *)
  + auto => &hr [[hp [hinc [hk hb]]] hc].                                                                                                                                                                                                                                                                                                   (* one more word *)
    split; first exact hp.                                                                                                                                                                                                                                                                                                                  (* the precondition is unchanged *)
    split; first exact hinc.                                                                                                                                                                                                                                                                                                                (* inc is unchanged *)
    split; first smt().                                                                                                                                                                                                                                                                                                                     (* k + 1 <= 25 *)
    move=> k' hk' l hl.                                                                                                                                                                                                                                                                                                                     (* word k', lane l *)
    rewrite Array25.get_setE 1:/#.                                                                                                                                                                                                                                                                                                          (* word k was just written *)
    case: (k' = k{hr}) => [->|hne] /=.                                                                                                                                                                                                                                                                                                      (* the new word or an earlier one *)
    + by apply (x4_word_pk pkseed{hr} adrs{hr} w67{hr} in_0{hr} k{hr} l) => /#.                                                                                                                                                                                                                                                             (* the broadcast PK.seed word *)
    by apply hb => /#.                                                                                                                                                                                                                                                                                                                      (* ... is unchanged *)
  auto => &hr hp.                                                                                                                                                                                                                                                                                                                           (* the loop entry and exit *)
  split; first smt().                                                                                                                                                                                                                                                                                                                       (* on entry: no word built yet *)
  move=> k0 st0 hc [hp' [hinc [hk hb]]].                                                                                                                                                                                                                                                                                                    (* on exit: the invariant, k0 >= n/8 *)
  have e : k0 = spx_n %/ 8 by smt().                                                                                                                                                                                                                                                                                                        (* so k0 = n/8 *)
  by rewrite -e.                                                                                                                                                                                                                                                                                                                            (* words 0 .. n/8 - 1 built *)
seq 12 : ((in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ w67 = _w) /\ x4_built st pkseed adrs w67 in_0 (spx_n %/ 8 + 4)).                                                                                                                                                                                                                      (* after ADRS: words n/8 .. n/8 + 3 built too *)
+ rcondf 8; first by auto.                                                                                                                                                                                                                                                                                                                  (* KP = 0: no per-lane key pair address *)
  auto => &hr [hp hb].                                                                                                                                                                                                                                                                                                                      (* the loop entry and exit *)
  have e4 : 2 ^ 2 = 4 by rewrite expr2.                                                                                                                                                                                                                                                                                                     (* the VPERMQ immediates ... *)
  rewrite e4 /=.                                                                                                                                                                                                                                                                                                                            (* ... are 0, 85 and 170 *)
  split; first exact hp.                                                                                                                                                                                                                                                                                                                    (* the precondition is unchanged *)
  move=> k' hk' l hl.                                                                                                                                                                                                                                                                                                                       (* word k', lane l *)
  rewrite !Array25.get_setE 1..4:/#.                                                                                                                                                                                                                                                                                                        (* the four words just written *)
  case: (k' = spx_n %/ 8 + 3) => h3 /=.                                                                                                                                                                                                                                                                                                     (* ADRS words 6 and 7 of each lane? *)
  + rewrite h3.                                                                                                                                                                                                                                                                                                                             (* word n/8 + 3 *)
    exact (x4_word_w67 pkseed{hr} adrs{hr} w67{hr} in_0{hr} l hl).                                                                                                                                                                                                                                                                          (* is lane l's pair from w67 *)
  case: (k' = spx_n %/ 8 + 2) => h2 /=.                                                                                                                                                                                                                                                                                                     (* ADRS words 4 and 5? *)
  + rewrite h2 vpermq2_lane //.                                                                                                                                                                                                                                                                                                             (* broadcast shared word 2 *)
    by rewrite (x4_word_adrs pkseed{hr} adrs{hr} w67{hr} in_0{hr} 2 l).                                                                                                                                                                                                                                                                     (* is block word n/8 + 2 *)
  case: (k' = spx_n %/ 8 + 1) => h1 /=.                                                                                                                                                                                                                                                                                                     (* ADRS words 2 and 3? *)
  + rewrite h1 vpermq1_lane //.                                                                                                                                                                                                                                                                                                             (* broadcast shared word 1 *)
    by rewrite (x4_word_adrs pkseed{hr} adrs{hr} w67{hr} in_0{hr} 1 l).                                                                                                                                                                                                                                                                     (* is block word n/8 + 1 *)
  case: (k' = spx_n %/ 8) => h0 /=.                                                                                                                                                                                                                                                                                                         (* ADRS words 0 and 1? *)
  + rewrite h0 vpermq0_lane //.                                                                                                                                                                                                                                                                                                             (* broadcast shared word 0 *)
    by rewrite -(x4_word_adrs pkseed{hr} adrs{hr} w67{hr} in_0{hr} 0 l).                                                                                                                                                                                                                                                                    (* is block word n/8 *)
  by apply hb => /#.                                                                                                                                                                                                                                                                                                                        (* an earlier word is unchanged *)
seq 3 : ((in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ w67 = _w) /\ x4_built st pkseed adrs w67 in_0 (spx_n %/ 8 + 4 + spx_n %/ 8)).                                                                                                                                                                                                          (* after the M loop: words up to 2n/8 + 3 built *)
+ while ((in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ w67 = _w) /\ inc = spx_n %/ 8 /\ 0 <= k <= inc /\ x4_built st pkseed adrs w67 in_0 (spx_n %/ 8 + 4 + k)).
  + auto => &hr [[hp [hinc [hk hb]]] hc].                                                                                                                                                                                                                                                                                                   (* one more word *)
    split; first exact hp.                                                                                                                                                                                                                                                                                                                  (* the precondition is unchanged *)
    split; first exact hinc.                                                                                                                                                                                                                                                                                                                (* inc is unchanged *)
    split; first smt().                                                                                                                                                                                                                                                                                                                     (* k + 1 <= 25 *)
    move=> k' hk' l hl.                                                                                                                                                                                                                                                                                                                     (* word k', lane l *)
    rewrite Array25.get_setE 1:/#.                                                                                                                                                                                                                                                                                                          (* word k was just written *)
    case: (k' = spx_n %/ 8 + 4 + k{hr}) => hk3 /=.                                                                                                                                                                                                                                                                                          (* the new word or an earlier one *)
    + rewrite hk3 transpose_lane //.                                                                                                                                                                                                                                                                                                        (* lane l of the transpose is input word t_l *)
      have : l = 0 \/ l = 1 \/ l = 2 \/ l = 3 by smt().                                                                                                                                                                                                                                                                                     (* one of the four lanes *)
      case=> [->|[->|[->|->]]] /=.                                                                                                                                                                                                                                                                                                          (* one goal per lane *)
      + by rewrite -(x4_word_in pkseed{hr} adrs{hr} w67{hr} in_0{hr} k{hr} 0) 1:/#.                                                                                                                                                                                                                                                         (* lane 0: M_0 word k *)
      + by rewrite -(x4_word_in pkseed{hr} adrs{hr} w67{hr} in_0{hr} k{hr} 1) 1:/#.                                                                                                                                                                                                                                                         (* lane 1: M_1 word k *)
      + by rewrite -(x4_word_in pkseed{hr} adrs{hr} w67{hr} in_0{hr} k{hr} 2) 1:/#.                                                                                                                                                                                                                                                         (* lane 2: M_2 word k *)
      by rewrite -(x4_word_in pkseed{hr} adrs{hr} w67{hr} in_0{hr} k{hr} 3) 1:/#.                                                                                                                                                                                                                                                           (* lane 3: M_3 word k *)
    by apply hb => /#.                                                                                                                                                                                                                                                                                                                      (* ... is unchanged *)
  auto => &hr [hp hb].                                                                                                                                                                                                                                                                                                                      (* the loop entry and exit *)
  split; first smt().                                                                                                                                                                                                                                                                                                                       (* on entry: no word built yet *)
  move=> k0 st0 hc [hp' [hinc [hk hb']]].                                                                                                                                                                                                                                                                                                   (* on exit: the invariant, k0 >= n/8 *)
  have e : k0 = spx_n %/ 8 by smt().                                                                                                                                                                                                                                                                                                        (* so k0 = n/8 *)
  split; first exact hp'.                                                                                                                                                                                                                                                                                                                   (* the precondition holds *)
  by move: hb'; rewrite e.                                                                                                                                                                                                                                                                                                                  (* words 0 .. 2n/8 + 3 built *)
seq 4 : ((in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ w67 = _w) /\ x4_built st pkseed adrs w67 in_0 25).                                                                                                                                                                                                                                     (* after the padding and the zero fill: all 25 words built *)
+ rcondf 1; first by auto => &hr _; smt(spx_n_cases).                                                                                                                                                                                                                                                                                       (* the 0x1F is never in word 16: the separate rate-bit word *)
  while ((in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ w67 = _w) /\ v = W256.zero /\ (spx_n + 32 + spx_n) %/ 8 + 1 <= k <= 25
         /\ forall k', 0 <= k' < 25 => (k' < k \/ k' = 16) => forall l, 0 <= l < 4 => st.[k'] \bits64 l = (x4_block pkseed adrs w67 in_0 l).[k']).
  + auto => &hr [[hp [hv [hk hb]]] hc].                                                                                                                                                                                                                                                                                                     (* one more word *)
    case: (k{hr} = 16) => h16.                                                                                                                                                                                                                                                                                                              (* word 16 is skipped *)
    + rewrite ifF 1:/#.                                                                                                                                                                                                                                                                                                                     (* word 16: nothing written *)
      split; first exact hp.                                                                                                                                                                                                                                                                                                                (* the precondition is unchanged *)
      split; first exact hv.                                                                                                                                                                                                                                                                                                                (* v is still zero *)
      split; first smt().                                                                                                                                                                                                                                                                                                                   (* k + 1 <= 25 *)
      move=> k' hk' hor l hl.                                                                                                                                                                                                                                                                                                               (* word k', lane l *)
      by apply hb => /#.                                                                                                                                                                                                                                                                                                                    (* word 16 was built before the loop *)
    rewrite ifT 1:/#.                                                                                                                                                                                                                                                                                                                       (* another word: zero written *)
    split; first exact hp.                                                                                                                                                                                                                                                                                                                  (* the precondition is unchanged *)
    split; first exact hv.                                                                                                                                                                                                                                                                                                                  (* v is still zero *)
    split; first smt().                                                                                                                                                                                                                                                                                                                     (* k + 1 <= 25 *)
    move=> k' hk' hor l hl.                                                                                                                                                                                                                                                                                                                 (* word k', lane l *)
    rewrite Array25.get_setE 1:/#.                                                                                                                                                                                                                                                                                                          (* word k was just written *)
    case: (k' = k{hr}) => hkk /=.                                                                                                                                                                                                                                                                                                           (* the new word or an earlier one *)
    + rewrite hv zero_lane // hkk.                                                                                                                                                                                                                                                                                                          (* zero in every lane ... *)
      by rewrite (x4_word_zero pkseed{hr} adrs{hr} w67{hr} in_0{hr} k{hr} l) 1:/#.                                                                                                                                                                                                                                                          (* ... as the block word *)
    by apply hb => /#.                                                                                                                                                                                                                                                                                                                      (* ... is unchanged *)
  auto => &hr [hp hb].                                                                                                                                                                                                                                                                                                                      (* the loop entry and exit *)
  have hs : (spx_n + 32 + spx_n) %/ 8 = spx_n %/ 8 + 4 + spx_n %/ 8 by smt(spx_n_cases).                                                                                                                                                                                                                                                    (* the padding word follows M *)
  split.                                                                                                                                                                                                                                                                                                                                    (* entry, then exit *)
  + split; first exact hp.                                                                                                                                                                                                                                                                                                                  (* the precondition holds *)
    split; first done.                                                                                                                                                                                                                                                                                                                      (* v is zero *)
    split; first smt().                                                                                                                                                                                                                                                                                                                     (* k + 1 <= 25 *)
    move=> k' hk' hor l hl.                                                                                                                                                                                                                                                                                                                 (* word k', lane l *)
    rewrite !Array25.get_setE 1,2:/#.                                                                                                                                                                                                                                                                                                       (* the 0x1F and rate-bit words just written *)
    case: (k' = 16) => h16 /=.                                                                                                                                                                                                                                                                                                              (* word 16? *)
    + by rewrite h16 pad80_lane // x4_word_rate.                                                                                                                                                                                                                                                                                            (* the rate bit 0x80 *)
    case: (k' = (spx_n + 32 + spx_n) %/ 8) => hp1 /=.                                                                                                                                                                                                                                                                                       (* the padding word? *)
    + by rewrite ifF 1:/# hp1 pad1F_lane // x4_word_pad.                                                                                                                                                                                                                                                                                    (* the 0x1F *)
    rewrite ifF 1:/#.                                                                                                                                                                                                                                                                                                                       (* an earlier word ... *)
    by apply hb => /#.                                                                                                                                                                                                                                                                                                                      (* ... is unchanged *)
  move=> k0 st0 hc [hp' [hv [hk hb']]].                                                                                                                                                                                                                                                                                                     (* on exit: k0 >= 25 *)
  split; first exact hp'.                                                                                                                                                                                                                                                                                                                   (* the precondition holds *)
  move=> k' hk' l hl.                                                                                                                                                                                                                                                                                                                       (* word k', lane l *)
  by apply hb' => /#.                                                                                                                                                                                                                                                                                                                       (* all 25 words built *)
seq 1 : ((in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ w67 = _w) /\ (forall l, 0 <= l < 4 => st4x_get st l = keccak_f1600_op (x4_block pkseed adrs w67 in_0 l))).                                                                                                                                                                             (* the four-way permutation: Keccak-f on every lane *)
+ ecall (_keccakf1600_avx2x4_correct st).                                                                                                                                                                                                                                                                                                   (* the permutation of every lane *)
  skip => &hr [hp hb] st' ->.                                                                                                                                                                                                                                                                                                               (* the built state, its permutation *)
  split; first exact hp.                                                                                                                                                                                                                                                                                                                    (* the precondition is unchanged *)
  move=> l hl.                                                                                                                                                                                                                                                                                                                              (* lane l *)
  rewrite st4x_get_map //.                                                                                                                                                                                                                                                                                                                  (* lane l of the result is Keccak-f of lane l ... *)
  congr.                                                                                                                                                                                                                                                                                                                                    (* ... of the built state, which is ... *)
  apply Array25.ext_eq => k hk.                                                                                                                                                                                                                                                                                                             (* word by word: word k *)
  rewrite st4x_getiE //.                                                                                                                                                                                                                                                                                                                    (* lane l of word k *)
  exact (hb k hk l hl).                                                                                                                                                                                                                                                                                                                     (* ... the block of lane l *)
while ((in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ w67 = _w) /\ (forall l, 0 <= l < 4 => st4x_get st l = keccak_f1600_op (x4_block pkseed adrs w67 in_0 l)) /\ 0 <= l <= 4 /\ (forall l', 0 <= l' < l => forall i, 0 <= i < spx_n => out.[l' * spx_n + i] = (st.[i %/ 8] \bits64 l') \bits8 (i %% 8))).                                     (* the output: lanes 0 .. l - 1 copied *)
+ wp.                                                                                                                                                                                                                                                                                                                                       (* inc and k *)
  while ((in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ w67 = _w) /\ (forall l, 0 <= l < 4 => st4x_get st l = keccak_f1600_op (x4_block pkseed adrs w67 in_0 l)) /\ 0 <= l < 4 /\ inc = spx_n %/ 8 /\ 0 <= k <= inc /\ (forall l', 0 <= l' < l => forall i, 0 <= i < spx_n => out.[l' * spx_n + i] = (st.[i %/ 8] \bits64 l') \bits8 (i %% 8))
         /\ forall i, 0 <= i < 8 * k => out.[l * spx_n + i] = (st.[i %/ 8] \bits64 l) \bits8 (i %% 8)).                                                                                                                                                                                                                                     (* lane l: words 0 .. k - 1 copied *)
  + auto => &hr [[hp [hP [hl [hinc [hk [hprev hcur]]]]]] hc].                                                                                                                                                                                                                                                                               (* one more word *)
    rewrite (x4_read_lane st{hr} k{hr} l{hr}) 1,2:/#.                                                                                                                                                                                                                                                                                       (* the read: lane l of word k *)
    split; first exact hp.                                                                                                                                                                                                                                                                                                                  (* the precondition is unchanged *)
    split; first exact hP.                                                                                                                                                                                                                                                                                                                  (* the permuted state is unchanged *)
    split; first exact hl.                                                                                                                                                                                                                                                                                                                  (* l is unchanged *)
    split; first exact hinc.                                                                                                                                                                                                                                                                                                                (* inc is unchanged *)
    split; first smt().                                                                                                                                                                                                                                                                                                                     (* 0 <= k + 1 <= inc *)
    split.                                                                                                                                                                                                                                                                                                                                  (* the earlier lanes, then lane l *)
    + move=> l' hl' i hi.                                                                                                                                                                                                                                                                                                                   (* byte i of an earlier lane l' *)
      rewrite out_store 1..3:/#.                                                                                                                                                                                                                                                                                                            (* the store is in lane l ... *)
      rewrite ifF 1:/#.                                                                                                                                                                                                                                                                                                                     (* ... not in lane l' *)
      exact (hprev l' hl' i hi).                                                                                                                                                                                                                                                                                                            (* unchanged *)
    move=> i hi.                                                                                                                                                                                                                                                                                                                            (* byte i of lane l *)
    rewrite out_store 1..3:/#.                                                                                                                                                                                                                                                                                                              (* the store at bytes 8k .. 8k + 7 of lane l *)
    case: (i < 8 * k{hr}) => hik.                                                                                                                                                                                                                                                                                                           (* an earlier byte? *)
    + rewrite ifF 1:/#.                                                                                                                                                                                                                                                                                                                     (* not stored to now ... *)
      by apply hcur => /#.                                                                                                                                                                                                                                                                                                                  (* ... and unchanged *)
    rewrite ifT 1:/#.                                                                                                                                                                                                                                                                                                                       (* a stored byte *)
    have e1 : i %/ 8 = k{hr} by smt().                                                                                                                                                                                                                                                                                                      (* of word k ... *)
    have e2 : l{hr} * spx_n + i - (l{hr} * spx_n + 8 * k{hr}) = i %% 8 by smt().                                                                                                                                                                                                                                                            (* ... byte i mod 8 *)
    by rewrite e1 e2.                                                                                                                                                                                                                                                                                                                       (* the same byte *)
  auto => &hr [[hp [hP [hl hprev]]] hc].                                                                                                                                                                                                                                                                                                    (* lane l: entry and exit of the inner loop *)
  split.                                                                                                                                                                                                                                                                                                                                    (* entry, then exit *)
  + do! (split; first smt()).                                                                                                                                                                                                                                                                                                               (* the invariant on entry *)
    smt().                                                                                                                                                                                                                                                                                                                                  (* no byte of lane l copied yet *)
  move=> k0 out0 hc' [hp' [hP' [hl' [hinc [hk [hprev' hcur]]]]]].                                                                                                                                                                                                                                                                           (* on exit: k0 = n/8 *)
  split; first exact hp'.                                                                                                                                                                                                                                                                                                                   (* the precondition holds *)
  split; first exact hP'.                                                                                                                                                                                                                                                                                                                   (* the permuted state is unchanged *)
  split; first smt().                                                                                                                                                                                                                                                                                                                       (* 0 <= l + 1 <= 4 *)
  move=> l' hl'' i hi.                                                                                                                                                                                                                                                                                                                      (* byte i of lane l' <= l *)
  case: (l' = l{hr}) => [->|hne].                                                                                                                                                                                                                                                                                                           (* lane l, or an earlier one *)
  + by apply hcur; smt().                                                                                                                                                                                                                                                                                                                   (* lane l: all n bytes copied *)
  by apply hprev'; smt().                                                                                                                                                                                                                                                                                                                   (* an earlier lane: unchanged *)
auto => &hr [hp hP].                                                                                                                                                                                                                                                                                                                        (* the output loops: entry and exit *)
split; first smt().                                                                                                                                                                                                                                                                                                                         (* on entry: no lane copied yet *)
move=> l0 out0 hc [hp' [hP' [hl hall]]].                                                                                                                                                                                                                                                                                                    (* on exit: all four lanes copied *)
move=> l hl'.                                                                                                                                                                                                                                                                                                                               (* lane l *)
case: hp' => hin [hpk [ha hw]].                                                                                                                                                                                                                                                                                                             (* the unchanged inputs *)
rewrite -hin -hpk -ha -hw.                                                                                                                                                                                                                                                                                                                  (* in terms of the procedure's variables *)
rewrite F_shake -shake_squeeze.                                                                                                                                                                                                                                                                                                             (* F is the squeeze of the absorbed block of lane l *)
apply (eq_from_nth W8.zero).                                                                                                                                                                                                                                                                                                                (* compare the bytes ... *)
+ by rewrite size_mkseq size_SQUEEZE1600 //; smt().                                                                                                                                                                                                                                                                                         (* ... both n of them ... *)
move=> i; rewrite size_mkseq => hi.                                                                                                                                                                                                                                                                                                         (* ... one by one: byte i *)
rewrite nth_mkseq 1:/# /=.                                                                                                                                                                                                                                                                                                                  (* byte l n + i of out *)
rewrite squeeze_byte_n 1:/#.                                                                                                                                                                                                                                                                                                                (* byte i of the squeeze: byte i mod 8 of word i / 8 *)
rewrite (hall l _ i _) 1,2:/#.                                                                                                                                                                                                                                                                                                              (* the loops copied lane l of the permuted state *)
rewrite -(hP' l hl').                                                                                                                                                                                                                                                                                                                       (* which is Keccak-f of the block of lane l *)
by rewrite st4x_getiE 1,2:/#.                                                                                                                                                                                                                                                                                                               (* lane l of word i / 8 *)
qed.

(* Here we prove the overall statement: thash_x4_n____thash_x4 terminates
   and its output is correct w.r.t. the specification. *)
lemma thash_x4_n____thash_x4_ph (_in : W8.t Array_sk_bytes.t) (_pk : W8.t Array_spx_n.t) (_a _w : W32.t Array8.t) :
  phoare [M.thash_x4_n____thash_x4 :
           in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ w67 = _w
           ==>
           forall l, 0 <= l < 4 =>
             mkseq (fun i => res.[l * spx_n + i]) spx_n
             = F p (Array_spx_n.to_list _pk) (adrs_bytes (adrs_lane _a _w l)) (x4_in _in l)] = 1%r.
proof.
by conseq thash_x4_n____thash_x4_ll (thash_x4_n____thash_x4_correct _in _pk _a _w). (* combine termination and correctness *)
qed.

(* Here we prove that thash_x4_n__thash_x4 always terminates. *)
lemma thash_x4_n__thash_x4_ll : islossless M.thash_x4_n__thash_x4.
proof.
proc.                              (* replace the procedure by its body *)
by call thash_x4_n____thash_x4_ll. (* it calls thash_x4_n____thash_x4, which terminates *)
qed.

(* Here we prove that if thash_x4_n__thash_x4 terminates, its output is
   correct: F of FIPS 205 in every lane, as for thash_x4_n____thash_x4,
   which it calls. *)
lemma thash_x4_n__thash_x4_correct (_in : W8.t Array_sk_bytes.t) (_pk : W8.t Array_spx_n.t) (_a _w : W32.t Array8.t) :
  hoare [M.thash_x4_n__thash_x4 :
           in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ w67 = _w
           ==>
           forall l, 0 <= l < 4 =>
             mkseq (fun i => res.[l * spx_n + i]) spx_n
             = F p (Array_spx_n.to_list _pk) (adrs_bytes (adrs_lane _a _w l)) (x4_in _in l)].
proof.
proc.                                                        (* replace the procedure by its body *)
ecall (thash_x4_n____thash_x4_correct in_0 pkseed adrs w67). (* the call computes F in every lane *)
by auto.                                                     (* the arguments are the inputs *)
qed.

(* Here we prove the overall statement: thash_x4_n__thash_x4 terminates
   and its output is correct w.r.t. the specification. *)
lemma thash_x4_n__thash_x4_ph (_in : W8.t Array_sk_bytes.t) (_pk : W8.t Array_spx_n.t) (_a _w : W32.t Array8.t) :
  phoare [M.thash_x4_n__thash_x4 :
           in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ w67 = _w
           ==>
           forall l, 0 <= l < 4 =>
             mkseq (fun i => res.[l * spx_n + i]) spx_n
             = F p (Array_spx_n.to_list _pk) (adrs_bytes (adrs_lane _a _w l)) (x4_in _in l)] = 1%r.
proof.
by conseq thash_x4_n__thash_x4_ll (thash_x4_n__thash_x4_correct _in _pk _a _w). (* combine termination and correctness *)
qed.

(* Here we prove that thash_x4_n_kp____thash_x4 (M of n bytes, per-lane key pair addresses) always terminates. *)
lemma thash_x4_n_kp____thash_x4_ll : islossless M.thash_x4_n_kp____thash_x4.
proof.
proc.                        (* replace the procedure by its body *)
while (true) (4 - l).        (* the output: l counts up to 4 lanes *)
+ move=> z.                  (* the variant before the step *)
  wp.                        (* the lane counter *)
  while (true) (inc - k).    (* the n/8 words of lane l *)
  + move=> z'.               (* the variant before the step *)
    by auto; smt().          (* one more word, closer to n/8 *)
  by auto; smt().            (* the inner loop stops; one more lane *)
wp.                          (* l <- 0 *)
call _keccakf1600_avx2x4_ll. (* the four-way permutation terminates *)
while (true) (25 - k).       (* zeros in the rest of the state: k counts up to 25 *)
+ move=> z.                  (* the variant before the step *)
  by auto; smt().            (* one more word, closer to 25 *)
wp.                          (* the padding *)
while (true) (inc - k).      (* M: k counts up to its number of words *)
+ move=> z.                  (* the variant before the step *)
  by auto; smt().            (* one more word *)
wp.                          (* ADRS *)
while (true) (inc - k).      (* PK.seed: k counts up to n/8 *)
+ move=> z.                  (* the variant before the step *)
  by auto; smt().            (* one more word, closer to n/8 *)
by auto; smt().              (* every loop stops *)
qed.

(* Here we prove that thash_x4_n_kp__thash_x4 always terminates. *)
lemma thash_x4_n_kp__thash_x4_ll : islossless M.thash_x4_n_kp__thash_x4.
proof.
proc.                                 (* replace the procedure by its body *)
by call thash_x4_n_kp____thash_x4_ll. (* it calls thash_x4_n_kp____thash_x4, which terminates *)
qed.

(* Here we prove that thash_x4_2n____thash_x4 (M of 2n bytes) always terminates. *)
lemma thash_x4_2n____thash_x4_ll : islossless M.thash_x4_2n____thash_x4.
proof.
proc.                        (* replace the procedure by its body *)
while (true) (4 - l).        (* the output: l counts up to 4 lanes *)
+ move=> z.                  (* the variant before the step *)
  wp.                        (* the lane counter *)
  while (true) (inc - k).    (* the n/8 words of lane l *)
  + move=> z'.               (* the variant before the step *)
    by auto; smt().          (* one more word, closer to n/8 *)
  by auto; smt().            (* the inner loop stops; one more lane *)
wp.                          (* l <- 0 *)
call _keccakf1600_avx2x4_ll. (* the four-way permutation terminates *)
while (true) (25 - k).       (* zeros in the rest of the state: k counts up to 25 *)
+ move=> z.                  (* the variant before the step *)
  by auto; smt().            (* one more word, closer to 25 *)
wp.                          (* the padding *)
while (true) (inc - k).      (* M: k counts up to its number of words *)
+ move=> z.                  (* the variant before the step *)
  by auto; smt().            (* one more word *)
wp.                          (* ADRS *)
while (true) (inc - k).      (* PK.seed: k counts up to n/8 *)
+ move=> z.                  (* the variant before the step *)
  by auto; smt().            (* one more word, closer to n/8 *)
by auto; smt().              (* every loop stops *)
qed.

(* Here we prove that thash_x4_2n__thash_x4 always terminates. *)
lemma thash_x4_2n__thash_x4_ll : islossless M.thash_x4_2n__thash_x4.
proof.
proc.                               (* replace the procedure by its body *)
by call thash_x4_2n____thash_x4_ll. (* it calls thash_x4_2n____thash_x4, which terminates *)
qed.

(* Here we prove that thash_x4_n__thash_x4_io always terminates. *)
lemma thash_x4_n__thash_x4_io_ll : islossless M.thash_x4_n__thash_x4_io.
proof.
proc.                           (* replace the procedure by its body *)
wp.                             (* the copy of the result back into io *)
call thash_x4_n____thash_x4_ll. (* thash_x4_n____thash_x4 terminates *)
by auto.                        (* the argument copy terminates *)
qed.

(* Here we prove that if thash_x4_n__thash_x4_io terminates, its output is
   correct: F of FIPS 205 in every lane, on the four messages io held
   before, which it overwrites. *)
lemma thash_x4_n__thash_x4_io_correct (_in : W8.t Array_sk_bytes.t) (_pk : W8.t Array_spx_n.t) (_a _w : W32.t Array8.t) :
  hoare [M.thash_x4_n__thash_x4_io :
           io = _in /\ pkseed = _pk /\ adrs = _a /\ w67 = _w
           ==>
           forall l, 0 <= l < 4 =>
             mkseq (fun i => res.[l * spx_n + i]) spx_n
             = F p (Array_spx_n.to_list _pk) (adrs_bytes (adrs_lane _a _w l)) (x4_in _in l)].
proof.
proc.                                                      (* replace the procedure by its body *)
wp.                                                        (* the copy of the result back into io *)
ecall (thash_x4_n____thash_x4_correct io pkseed adrs w67). (* the call computes F in every lane *)
auto => &hr [-> [-> [-> ->]]] r hr l hl.                   (* its result, lane l *)
rewrite -(hr l hl).                                        (* the lane of the result *)
apply eq_in_mkseq => i hi /=.                              (* byte by byte: byte i *)
rewrite Array_sk_bytes.initiE /=; first smt().             (* a byte of the copy ... *)
rewrite ifT //; smt().                                     (* ... is the result's byte *)
qed.

(* Here we prove the overall statement: thash_x4_n__thash_x4_io terminates
   and its output is correct w.r.t. the specification. *)
lemma thash_x4_n__thash_x4_io_ph (_in : W8.t Array_sk_bytes.t) (_pk : W8.t Array_spx_n.t) (_a _w : W32.t Array8.t) :
  phoare [M.thash_x4_n__thash_x4_io :
           io = _in /\ pkseed = _pk /\ adrs = _a /\ w67 = _w
           ==>
           forall l, 0 <= l < 4 =>
             mkseq (fun i => res.[l * spx_n + i]) spx_n
             = F p (Array_spx_n.to_list _pk) (adrs_bytes (adrs_lane _a _w l)) (x4_in _in l)] = 1%r.
proof.
by conseq thash_x4_n__thash_x4_io_ll (thash_x4_n__thash_x4_io_correct _in _pk _a _w). (* combine termination and correctness *)
qed.


(* ------------------------------------------------------------------ *)
(* thash_x4_2n: four H at once (M of 2n bytes)                        *)

(* The 2n-byte messages of the four lanes are an Array_lanes2_bytes:
   read it with .[_]. *)
import Array_lanes2_bytes.

(* M_l, the message of lane l (thash_x4_2n): 2n bytes of the input from
   offset 2 l n. *)
op x4_in2 (inp : W8.t Array_lanes2_bytes.t) (l : int) : W8.t list =
  mkseq (fun i => inp.[l * (2 * spx_n) + i]) (2 * spx_n).

(* The input lane l hashes: PK.seed || ADRS_l || M_l. *)
op x4_input2 (pk : W8.t Array_spx_n.t) (a w67 : W32.t Array8.t) (inp : W8.t Array_lanes2_bytes.t) (l : int) : W8.t list =
  Array_spx_n.to_list pk ++ adrs_bytes (adrs_lane a w67 l) ++ x4_in2 inp l.

(* The input of a lane has 3n + 32 bytes. *)
lemma size_x4_input2 (pk : W8.t Array_spx_n.t) (a w67 : W32.t Array8.t) (inp : W8.t Array_lanes2_bytes.t) (l : int) :
  size (x4_input2 pk a w67 inp l) = 3 * spx_n + 32.
proof.
rewrite /x4_input2 /x4_in2 !size_cat Array_spx_n.size_to_list size_adrs_bytes size_mkseq. (* n, 32 and 2n bytes *)
smt(ge0_spx_n).                                                                           (* max 0 n = n *)
qed.

(* Byte i of the padded block of lane l: PK.seed, ADRS_l, M_l, then the
   padding. *)
lemma blockbyte_x4_2 (pk : W8.t Array_spx_n.t) (a w67 : W32.t Array8.t) (inp : W8.t Array_lanes2_bytes.t) (l i : int) :
  0 <= i =>
  blockbyte (x4_input2 pk a w67 inp l) i
  = if i < spx_n then pk.[i]
    else if i < spx_n + 32 then nth W8.zero (adrs_bytes (adrs_lane a w67 l)) (i - spx_n)
    else if i < 3 * spx_n + 32 then inp.[l * (2 * spx_n) + (i - spx_n - 32)]
    else if i = 3 * spx_n + 32 then W8.of_int 31
    else if i = 135 then W8.of_int 128
    else W8.zero.
proof.
move=> hi.                                                   (* a byte position *)
have hn := spx_n_bounds.                                     (* n is 16, 24 or 32 *)
rewrite /blockbyte size_x4_input2 /x4_input2 -!catA.         (* PK.seed ++ (ADRS_l ++ M_l), then the padding *)
case: (i < 3 * spx_n + 32) => h3.                            (* in the input, or in the padding? *)
- rewrite !nth_cat Array_spx_n.size_to_list size_adrs_bytes. (* in PK.seed, ADRS_l or M_l? *)
  have -> : max 0 spx_n = spx_n by smt().                    (* PK.seed has n bytes *)
  case: (i < spx_n) => h1.                                   (* in PK.seed, or after it? *)
  + by rewrite nth_to_list_n /#.                             (* in PK.seed *)
  case: (i - spx_n < 32) => h2.                              (* in ADRS_l, or after it? *)
  + smt().                                                   (* in ADRS_l *)
  rewrite /x4_in2 nth_mkseq 1:/# /=.                         (* in M_l *)
  smt().                                                     (* the same byte of the input *)
smt().                                                       (* in the padding: the same on both sides *)
qed.

(* The block lane l absorbs, before the permutation: PK.seed || ADRS_l ||
   M_l with the SHAKE padding. *)
op x4_block2 (pk : W8.t Array_spx_n.t) (a w67 : W32.t Array8.t) (inp : W8.t Array_lanes2_bytes.t) (l : int) : W64.t Array25.t =
  ABSORB1600 (W8.of_int 31) 136 (x4_input2 pk a w67 inp l).

(* Byte b of word k of the block of lane l is byte 8k + b of its padded
   input. *)
lemma x4_block2_byte (pk : W8.t Array_spx_n.t) (a w67 : W32.t Array8.t) (inp : W8.t Array_lanes2_bytes.t) (l k b : int) :
  0 <= k < 25 => 0 <= b < 8 =>
  (x4_block2 pk a w67 inp l).[k] \bits8 b = blockbyte (x4_input2 pk a w67 inp l) (8 * k + b).
proof.
move=> hk hb.                     (* a word and a byte in it *)
rewrite /x4_block2 block_byte //. (* one block *)
rewrite size_x4_input2.           (* of 2n + 32 bytes ... *)
smt(spx_n_bounds).                (* ... which is below 135 *)
qed.

(* Lane l of the PK.seed word k (k < n/8): broadcast, it is word k of the
   block. *)
lemma x4_word2_pk (pk : W8.t Array_spx_n.t) (a w67 : W32.t Array8.t) (inp : W8.t Array_lanes2_bytes.t) (k l : int) :
  0 <= k < spx_n %/ 8 => 0 <= l < 4 =>
  VPBROADCAST_4u64 (get64_direct (WArray_spx_n.init8 (fun i => pk.[i])) (8 * k)) \bits64 l
  = (x4_block2 pk a w67 inp l).[k].
proof.
move=> hk hl.                                                     (* a word of PK.seed and a lane *)
have hn := spx_n_bounds.                                          (* n is 16, 24 or 32 *)
have h8 := spx_n_div8.                                            (* n is a multiple of 8 *)
rewrite VPBROADCAST_4u64_bits64 //.                               (* every lane holds the word *)
apply W8u8.wordP => b hb.                                         (* compare byte by byte: byte b *)
rewrite x4_block2_byte 1:/# // blockbyte_x4_2 1:/#.               (* byte 8k + b of the block ... *)
rewrite ifT 1:/#.                                                 (* ... is in PK.seed *)
rewrite WArray_spx_n.get64E W8u8.pack8bE // W8u8.Pack.initiE //=. (* byte 8k + b of the read ... *)
by rewrite /WArray_spx_n.init8 WArray_spx_n.initiE 1:/#.          (* ... is byte 8k + b of PK.seed *)
qed.

(* The shared ADRS word j (j < 3, ADRS words 2j, 2j + 1), byte swapped:
   it is word n/8 + j of the block of every lane. *)
lemma x4_word2_adrs (pk : W8.t Array_spx_n.t) (a w67 : W32.t Array8.t) (inp : W8.t Array_lanes2_bytes.t) (j l : int) :
  0 <= j < 3 => 0 <= l < 4 =>
  VPSHUFB_256 (get256_direct (WArray32.init32 (fun i => a.[i])) 0) thash_x4_n__THASH_X4_BSWAP32 \bits64 j
  = (x4_block2 pk a w67 inp l).[spx_n %/ 8 + j].
proof.
move=> hj hl.                                       (* a shared ADRS word and a lane *)
have hn := spx_n_bounds.                            (* n is 16, 24 or 32 *)
have h8 := spx_n_div8.                              (* n is a multiple of 8 *)
apply W8u8.wordP => b hb.                           (* compare byte by byte: byte b *)
rewrite (adrs_shared_byte a w67 j l b) //.          (* byte 8j + b of ADRS_l *)
rewrite x4_block2_byte 1:/# // blockbyte_x4_2 1:/#. (* byte n + 8j + b of the block ... *)
rewrite ifF 1:/# ifT 1:/#.                          (* ... is in ADRS_l *)
congr.                                              (* at the same position *)
smt().                                              (* n + 8j + b - n = 8j + b *)
qed.

(* The per-lane ADRS word (ADRS words 6 and 7 of each lane, from w67),
   byte swapped: lane l of it is word n/8 + 3 of the block of lane l. *)
lemma x4_word2_w67 (pk : W8.t Array_spx_n.t) (a w67 : W32.t Array8.t) (inp : W8.t Array_lanes2_bytes.t) (l : int) :
  0 <= l < 4 =>
  VPSHUFB_256 (get256_direct (WArray32.init32 (fun i => w67.[i])) 0) thash_x4_n__THASH_X4_BSWAP32 \bits64 l
  = (x4_block2 pk a w67 inp l).[spx_n %/ 8 + 3].
proof.
move=> hl.                                          (* a lane *)
have hn := spx_n_bounds.                            (* n is 16, 24 or 32 *)
have h8 := spx_n_div8.                              (* n is a multiple of 8 *)
apply W8u8.wordP => b hb.                           (* compare byte by byte: byte b *)
rewrite (adrs_lane_byte a w67 l b) //.              (* byte 24 + b of ADRS_l *)
rewrite x4_block2_byte 1:/# // blockbyte_x4_2 1:/#. (* byte n + 24 + b of the block ... *)
rewrite ifF 1:/# ifT 1:/#.                          (* ... is in ADRS_l *)
congr.                                              (* at the same position *)
smt().                                              (* n + 24 + b - n = 24 + b *)
qed.

(* Word k of M_l (k < 2n/8), read from the input at 2 l n + 8k: it is
   word n/8 + 4 + k of the block of lane l. *)
lemma x4_word2_in (pk : W8.t Array_spx_n.t) (a w67 : W32.t Array8.t) (inp : W8.t Array_lanes2_bytes.t) (k l : int) :
  0 <= k < (2 * spx_n) %/ 8 => 0 <= l < 4 =>
  WArray_lanes2_bytes.get64_direct (WArray_lanes2_bytes.init8 (fun i => inp.[i])) (l * (2 * spx_n) + 8 * k)
  = (x4_block2 pk a w67 inp l).[spx_n %/ 8 + 4 + k].
proof.
move=> hk hl.                                                            (* a word of M_l and a lane *)
have hn := spx_n_bounds.                                                 (* n is 16, 24 or 32 *)
have h8 := spx_n_div8.                                                   (* n is a multiple of 8 *)
apply W8u8.wordP => b hb.                                                (* compare byte by byte: byte b *)
rewrite x4_block2_byte 1:/# // blockbyte_x4_2 1:/#.                      (* byte n + 32 + 8k + b of the block ... *)
rewrite ifF 1:/# ifF 1:/# ifT 1:/#.                                      (* ... is in M_l *)
rewrite WArray_lanes2_bytes.get64E W8u8.pack8bE // W8u8.Pack.initiE //=. (* byte b of the read ... *)
rewrite /WArray_lanes2_bytes.init8 WArray_lanes2_bytes.initiE 1:/# /=.   (* ... is an input byte *)
congr.                                                                   (* at the same position *)
smt().                                                                   (* 2 l n + 8k + b *)
qed.

(* The padding word (3n + 32)/8 of every lane is 0x1F, when the input
   ends before byte 128 (n < 32). *)
lemma x4_word2_pad (pk : W8.t Array_spx_n.t) (a w67 : W32.t Array8.t) (inp : W8.t Array_lanes2_bytes.t) (l : int) :
  spx_n <> 32 =>
  (x4_block2 pk a w67 inp l).[(spx_n + 32 + 2 * spx_n) %/ 8] = W64.of_int 31.
proof.
move=> h32.                                                                       (* n is 16 or 24 *)
have hn := spx_n_bounds.                                                          (* n is 16, 24 or 32 *)
have hp : (spx_n + 32 + 2 * spx_n) %/ 8 * 8 = 3 * spx_n + 32 by smt(spx_n_cases). (* the input ends at a word boundary *)
apply W8u8.wordP => b hb.                                                         (* compare byte by byte: byte b *)
rewrite x4_block2_byte 1:/# // blockbyte_x4_2 1:/#.                               (* byte 3n + 32 + b of the block *)
rewrite w64_1F_byte //.                                                           (* 0x1F, then zeros *)
case: (b = 0) => hb0.                                                             (* the first byte? *)
+ smt().                                                                          (* byte 0: the 0x1F right after the input *)
smt(spx_n_cases).                                                                 (* then zeros: byte 135 is in word 16, not here *)
qed.

(* When the input ends at byte 128 (n = 32), word 16 of every lane holds
   both the 0x1F and the rate bit 0x80. *)
lemma x4_word2_pad9F (pk : W8.t Array_spx_n.t) (a w67 : W32.t Array8.t) (inp : W8.t Array_lanes2_bytes.t) (l : int) :
  spx_n = 32 =>
  (x4_block2 pk a w67 inp l).[(spx_n + 32 + 2 * spx_n) %/ 8] = W64.of_int 9223372036854775839.
proof.
move=> h32.                                         (* n = 32 *)
apply W8u8.wordP => b hb.                           (* compare byte by byte: byte b *)
rewrite x4_block2_byte 1:/# // blockbyte_x4_2 1:/#. (* byte 128 + b of the block *)
rewrite w64_9F_byte //.                             (* 0x1F, zeros, 0x80 *)
smt().                                              (* 0x1F at byte 128, 0x80 at byte 135, zeros between *)
qed.

(* Word 16 of every lane holds the rate bit when the input ends before
   byte 128 (n < 32): 0x80 in its last byte. *)
lemma x4_word2_rate (pk : W8.t Array_spx_n.t) (a w67 : W32.t Array8.t) (inp : W8.t Array_lanes2_bytes.t) (l : int) :
  spx_n <> 32 =>
  (x4_block2 pk a w67 inp l).[16] = W64.of_int 9223372036854775808.
proof.
move=> h32.                                    (* n is 16 or 24 *)
have hn := spx_n_bounds.                       (* n is 16, 24 or 32 *)
apply W8u8.wordP => b hb.                      (* compare byte by byte: byte b *)
rewrite x4_block2_byte // blockbyte_x4_2 1:/#. (* byte 128 + b of the block *)
rewrite w64_80_byte //.                        (* zeros, then 0x80 *)
smt(spx_n_cases).                              (* past the input and the 0x1F; 0x80 at byte 135 *)
qed.

(* The other words, after the padding word and apart from word 16, are
   zero. *)
lemma x4_word2_zero (pk : W8.t Array_spx_n.t) (a w67 : W32.t Array8.t) (inp : W8.t Array_lanes2_bytes.t) (k l : int) :
  (spx_n + 32 + 2 * spx_n) %/ 8 < k < 25 => k <> 16 =>
  (x4_block2 pk a w67 inp l).[k] = W64.zero.
proof.
move=> hk h16.                                                                    (* a word after the padding word, not word 16 *)
have hn := spx_n_bounds.                                                          (* n is 16, 24 or 32 *)
have hp : (spx_n + 32 + 2 * spx_n) %/ 8 * 8 = 3 * spx_n + 32 by smt(spx_n_cases). (* the input ends at a word boundary *)
apply W8u8.wordP => b hb.                                                         (* compare byte by byte: byte b *)
rewrite x4_block2_byte 1:/# // blockbyte_x4_2 1:/#.                               (* byte 8k + b of the block *)
rewrite w64_0_byte //.                                                            (* zeros *)
by rewrite !ifF /#.                                                               (* past the input and the 0x1F, not byte 135 *)
qed.

(* The four-way state holds the blocks of the four lanes in its words
   0 .. K-1: lane l of word k is word k of the block of lane l. *)
op x4_built2 (st : W256.t Array25.t) (pk : W8.t Array_spx_n.t) (a w67 : W32.t Array8.t)
            (inp : W8.t Array_lanes2_bytes.t) (K : int) : bool =
  forall k, 0 <= k < K => forall l, 0 <= l < 4 => st.[k] \bits64 l = (x4_block2 pk a w67 inp l).[k].

(* Here we prove that if thash_x4_2n____thash_x4 terminates, its output is
   correct: lane l of out is H of FIPS 205 on PK.seed, ADRS_l and M_l. *)
lemma thash_x4_2n____thash_x4_correct (_in : W8.t Array_lanes2_bytes.t) (_pk : W8.t Array_spx_n.t) (_a _w : W32.t Array8.t) :
  hoare [M.thash_x4_2n____thash_x4 :
           in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ w67 = _w
           ==>
           forall l, 0 <= l < 4 =>
             mkseq (fun i => res.[l * spx_n + i]) spx_n
             = H p (Array_spx_n.to_list _pk) (adrs_bytes (adrs_lane _a _w l)) (x4_in2 _in l)].
proof.
proc.                                                                                                                                                                                                                                                                                                                                        (* replace the procedure by its body *)
have hn := spx_n_bounds.                                                                                                                                                                                                                                                                                                                     (* n is 16, 24 or 32 *)
have h8 := spx_n_div8.                                                                                                                                                                                                                                                                                                                       (* n is a multiple of 8 *)
seq 4 : (#pre /\ x4_built2 st pkseed adrs w67 in_0 (spx_n %/ 8)).                                                                                                                                                                                                                                                                            (* after the PK.seed loop: words 0 .. n/8 - 1 built *)
+ while (#pre /\ inc = spx_n %/ 8 /\ 0 <= k <= inc /\ x4_built2 st pkseed adrs w67 in_0 k).                                                                                                                                                                                                                                                  (* invariant: words 0 .. k - 1 built *)
  + auto => &hr [[hp [hinc [hk hb]]] hc].                                                                                                                                                                                                                                                                                                    (* one more word *)
    split; first exact hp.                                                                                                                                                                                                                                                                                                                   (* the precondition is unchanged *)
    split; first exact hinc.                                                                                                                                                                                                                                                                                                                 (* inc is unchanged *)
    split; first smt().                                                                                                                                                                                                                                                                                                                      (* k + 1 <= 25 *)
    move=> k' hk' l hl.                                                                                                                                                                                                                                                                                                                      (* word k', lane l *)
    rewrite Array25.get_setE 1:/#.                                                                                                                                                                                                                                                                                                           (* word k was just written *)
    case: (k' = k{hr}) => [->|hne] /=.                                                                                                                                                                                                                                                                                                       (* the new word or an earlier one *)
    + by apply (x4_word2_pk pkseed{hr} adrs{hr} w67{hr} in_0{hr} k{hr} l) => /#.                                                                                                                                                                                                                                                             (* the broadcast PK.seed word *)
    by apply hb => /#.                                                                                                                                                                                                                                                                                                                       (* ... is unchanged *)
  auto => &hr hp.                                                                                                                                                                                                                                                                                                                            (* the loop entry and exit *)
  split; first smt().                                                                                                                                                                                                                                                                                                                        (* on entry: no word built yet *)
  move=> k0 st0 hc [hp' [hinc [hk hb]]].                                                                                                                                                                                                                                                                                                     (* on exit: the invariant, k0 >= n/8 *)
  have e : k0 = spx_n %/ 8 by smt().                                                                                                                                                                                                                                                                                                         (* so k0 = n/8 *)
  by rewrite -e.                                                                                                                                                                                                                                                                                                                             (* words 0 .. n/8 - 1 built *)
seq 12 : ((in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ w67 = _w) /\ x4_built2 st pkseed adrs w67 in_0 (spx_n %/ 8 + 4)).                                                                                                                                                                                                                      (* after ADRS: words n/8 .. n/8 + 3 built too *)
+ rcondf 8; first by auto.                                                                                                                                                                                                                                                                                                                   (* KP = 0: no per-lane key pair address *)
  auto => &hr [hp hb].                                                                                                                                                                                                                                                                                                                       (* the loop entry and exit *)
  have e4 : 2 ^ 2 = 4 by rewrite expr2.                                                                                                                                                                                                                                                                                                      (* the VPERMQ immediates ... *)
  rewrite e4 /=.                                                                                                                                                                                                                                                                                                                             (* ... are 0, 85 and 170 *)
  split; first exact hp.                                                                                                                                                                                                                                                                                                                     (* the precondition is unchanged *)
  move=> k' hk' l hl.                                                                                                                                                                                                                                                                                                                        (* word k', lane l *)
  rewrite !Array25.get_setE 1..4:/#.                                                                                                                                                                                                                                                                                                         (* the four words just written *)
  case: (k' = spx_n %/ 8 + 3) => h3 /=.                                                                                                                                                                                                                                                                                                      (* ADRS words 6 and 7 of each lane? *)
  + rewrite h3.                                                                                                                                                                                                                                                                                                                              (* word n/8 + 3 *)
    exact (x4_word2_w67 pkseed{hr} adrs{hr} w67{hr} in_0{hr} l hl).                                                                                                                                                                                                                                                                          (* is lane l's pair from w67 *)
  case: (k' = spx_n %/ 8 + 2) => h2 /=.                                                                                                                                                                                                                                                                                                      (* ADRS words 4 and 5? *)
  + rewrite h2 vpermq2_lane //.                                                                                                                                                                                                                                                                                                              (* broadcast shared word 2 *)
    by rewrite (x4_word2_adrs pkseed{hr} adrs{hr} w67{hr} in_0{hr} 2 l).                                                                                                                                                                                                                                                                     (* is block word n/8 + 2 *)
  case: (k' = spx_n %/ 8 + 1) => h1 /=.                                                                                                                                                                                                                                                                                                      (* ADRS words 2 and 3? *)
  + rewrite h1 vpermq1_lane //.                                                                                                                                                                                                                                                                                                              (* broadcast shared word 1 *)
    by rewrite (x4_word2_adrs pkseed{hr} adrs{hr} w67{hr} in_0{hr} 1 l).                                                                                                                                                                                                                                                                     (* is block word n/8 + 1 *)
  case: (k' = spx_n %/ 8) => h0 /=.                                                                                                                                                                                                                                                                                                          (* ADRS words 0 and 1? *)
  + rewrite h0 vpermq0_lane //.                                                                                                                                                                                                                                                                                                              (* broadcast shared word 0 *)
    by rewrite -(x4_word2_adrs pkseed{hr} adrs{hr} w67{hr} in_0{hr} 0 l).                                                                                                                                                                                                                                                                    (* is block word n/8 *)
  by apply hb => /#.                                                                                                                                                                                                                                                                                                                         (* an earlier word is unchanged *)
seq 3 : ((in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ w67 = _w) /\ x4_built2 st pkseed adrs w67 in_0 (spx_n %/ 8 + 4 + (2 * spx_n) %/ 8)).                                                                                                                                                                                                    (* after the M loop: words up to 3n/8 + 3 built *)
+ while ((in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ w67 = _w) /\ inc = (2 * spx_n) %/ 8 /\ 0 <= k <= inc /\ x4_built2 st pkseed adrs w67 in_0 (spx_n %/ 8 + 4 + k)).
  + auto => &hr [[hp [hinc [hk hb]]] hc].                                                                                                                                                                                                                                                                                                    (* one more word *)
    split; first exact hp.                                                                                                                                                                                                                                                                                                                   (* the precondition is unchanged *)
    split; first exact hinc.                                                                                                                                                                                                                                                                                                                 (* inc is unchanged *)
    split; first smt().                                                                                                                                                                                                                                                                                                                      (* k + 1 <= 25 *)
    move=> k' hk' l hl.                                                                                                                                                                                                                                                                                                                      (* word k', lane l *)
    rewrite Array25.get_setE 1:/#.                                                                                                                                                                                                                                                                                                           (* word k was just written *)
    case: (k' = spx_n %/ 8 + 4 + k{hr}) => hk3 /=.                                                                                                                                                                                                                                                                                           (* the new word or an earlier one *)
    + rewrite hk3 transpose_lane //.                                                                                                                                                                                                                                                                                                         (* lane l of the transpose is input word t_l *)
      have : l = 0 \/ l = 1 \/ l = 2 \/ l = 3 by smt().                                                                                                                                                                                                                                                                                      (* one of the four lanes *)
      case=> [->|[->|[->|->]]] /=.                                                                                                                                                                                                                                                                                                           (* one goal per lane *)
      + by rewrite -(x4_word2_in pkseed{hr} adrs{hr} w67{hr} in_0{hr} k{hr} 0) 1:/#.                                                                                                                                                                                                                                                         (* lane 0: M_0 word k *)
      + by rewrite -(x4_word2_in pkseed{hr} adrs{hr} w67{hr} in_0{hr} k{hr} 1) 1:/#.                                                                                                                                                                                                                                                         (* lane 1: M_1 word k *)
      + by rewrite -(x4_word2_in pkseed{hr} adrs{hr} w67{hr} in_0{hr} k{hr} 2) 1:/#.                                                                                                                                                                                                                                                         (* lane 2: M_2 word k *)
      by rewrite -(x4_word2_in pkseed{hr} adrs{hr} w67{hr} in_0{hr} k{hr} 3) 1:/#.                                                                                                                                                                                                                                                           (* lane 3: M_3 word k *)
    by apply hb => /#.                                                                                                                                                                                                                                                                                                                       (* ... is unchanged *)
  auto => &hr [hp hb].                                                                                                                                                                                                                                                                                                                       (* the loop entry and exit *)
  split; first smt().                                                                                                                                                                                                                                                                                                                        (* on entry: no word built yet *)
  move=> k0 st0 hc [hp' [hinc [hk hb']]].                                                                                                                                                                                                                                                                                                    (* on exit: the invariant, k0 >= 2n/8 *)
  have e : k0 = (2 * spx_n) %/ 8 by smt().                                                                                                                                                                                                                                                                                                   (* so k0 = n/8 *)
  split; first exact hp'.                                                                                                                                                                                                                                                                                                                    (* the precondition holds *)
  by move: hb'; rewrite e.                                                                                                                                                                                                                                                                                                                   (* words 0 .. 3n/8 + 3 built *)
seq 4 : ((in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ w67 = _w) /\ x4_built2 st pkseed adrs w67 in_0 25).                                                                                                                                                                                                                                     (* after the padding and the zero fill: all 25 words built *)
+ have hs : (spx_n + 32 + 2 * spx_n) %/ 8 = spx_n %/ 8 + 4 + (2 * spx_n) %/ 8 by smt(spx_n_cases).                                                                                                                                                                                                                                           (* the padding word follows M *)
  seq 1 : ((in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ w67 = _w) /\ forall k', 0 <= k' < 25 => (k' < (spx_n + 32 + 2 * spx_n) %/ 8 + 1 \/ k' = 16) => forall l, 0 <= l < 4 => st.[k'] \bits64 l = (x4_block2 pkseed adrs w67 in_0 l).[k']).                                                                                                  (* after the padding: the words up to the padding word, and word 16 *)
  + if.                                                                                                                                                                                                                                                                                                                                      (* the input ends at byte 128 (n = 32), or before *)
    + auto => &hr [[hp hb] hc].                                                                                                                                                                                                                                                                                                              (* n = 32: one word 0x9F *)
      have h32 : spx_n = 32 by smt(spx_n_cases).                                                                                                                                                                                                                                                                                             (* the input ends at byte 128 *)
      split; first exact hp.                                                                                                                                                                                                                                                                                                                 (* the precondition is unchanged *)
      move=> k' hk' hor l hl.                                                                                                                                                                                                                                                                                                                (* word k', lane l *)
      rewrite Array25.get_setE 1:/#.                                                                                                                                                                                                                                                                                                         (* the padding word just written *)
      case: (k' = (spx_n + 32 + 2 * spx_n) %/ 8) => hp1 /=.                                                                                                                                                                                                                                                                                  (* the padding word? *)
      + by rewrite hp1 pad9F_lane // x4_word2_pad9F.                                                                                                                                                                                                                                                                                         (* 0x1F and 0x80 in word 16 *)
      by apply hb => /#.                                                                                                                                                                                                                                                                                                                     (* an earlier word: unchanged *)
    auto => &hr [[hp hb] hc].                                                                                                                                                                                                                                                                                                                (* n < 32: 0x1F and 0x80 in two words *)
    split; first exact hp.                                                                                                                                                                                                                                                                                                                   (* the precondition is unchanged *)
    move=> k' hk' hor l hl.                                                                                                                                                                                                                                                                                                                  (* word k', lane l *)
    rewrite !Array25.get_setE 1,2:/#.                                                                                                                                                                                                                                                                                                        (* the 0x1F and rate-bit words just written *)
    case: (k' = 16) => h16 /=.                                                                                                                                                                                                                                                                                                               (* word 16? *)
    + by rewrite h16 pad80_lane // x4_word2_rate /#.                                                                                                                                                                                                                                                                                         (* the rate bit 0x80 *)
    case: (k' = (spx_n + 32 + 2 * spx_n) %/ 8) => hp1 /=.                                                                                                                                                                                                                                                                                    (* the padding word? *)
    + by rewrite ifF 1:/# hp1 pad1F_lane // x4_word2_pad /#.                                                                                                                                                                                                                                                                                 (* the 0x1F *)
    rewrite ifF 1:/#.                                                                                                                                                                                                                                                                                                                        (* an earlier word ... *)
    by apply hb => /#.                                                                                                                                                                                                                                                                                                                       (* ... is unchanged *)
  while ((in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ w67 = _w) /\ v = W256.zero /\ (spx_n + 32 + 2 * spx_n) %/ 8 + 1 <= k <= 25
         /\ forall k', 0 <= k' < 25 => (k' < k \/ k' = 16) => forall l, 0 <= l < 4 => st.[k'] \bits64 l = (x4_block2 pkseed adrs w67 in_0 l).[k']).                                                                                                                                                                                          (* the zero fill: words up to k - 1, and word 16 *)
  + auto => &hr [[hp [hv [hk hb]]] hc].                                                                                                                                                                                                                                                                                                      (* one more word *)
    case: (k{hr} = 16) => h16.                                                                                                                                                                                                                                                                                                               (* word 16 is skipped *)
    + rewrite ifF 1:/#.                                                                                                                                                                                                                                                                                                                      (* word 16: nothing written *)
      split; first exact hp.                                                                                                                                                                                                                                                                                                                 (* the precondition is unchanged *)
      split; first exact hv.                                                                                                                                                                                                                                                                                                                 (* v is still zero *)
      split; first smt().                                                                                                                                                                                                                                                                                                                    (* k + 1 <= 25 *)
      move=> k' hk' hor l hl.                                                                                                                                                                                                                                                                                                                (* word k', lane l *)
      by apply hb => /#.                                                                                                                                                                                                                                                                                                                     (* word 16 was built before the loop *)
    rewrite ifT 1:/#.                                                                                                                                                                                                                                                                                                                        (* another word: zero written *)
    split; first exact hp.                                                                                                                                                                                                                                                                                                                   (* the precondition is unchanged *)
    split; first exact hv.                                                                                                                                                                                                                                                                                                                   (* v is still zero *)
    split; first smt().                                                                                                                                                                                                                                                                                                                      (* k + 1 <= 25 *)
    move=> k' hk' hor l hl.                                                                                                                                                                                                                                                                                                                  (* word k', lane l *)
    rewrite Array25.get_setE 1:/#.                                                                                                                                                                                                                                                                                                           (* word k was just written *)
    case: (k' = k{hr}) => hkk /=.                                                                                                                                                                                                                                                                                                            (* the new word or an earlier one *)
    + rewrite hv zero_lane // hkk.                                                                                                                                                                                                                                                                                                           (* zero in every lane ... *)
      by rewrite (x4_word2_zero pkseed{hr} adrs{hr} w67{hr} in_0{hr} k{hr} l) 1:/#.                                                                                                                                                                                                                                                          (* ... as the block word *)
    by apply hb => /#.                                                                                                                                                                                                                                                                                                                       (* ... is unchanged *)
  auto => &hr [hp hb].                                                                                                                                                                                                                                                                                                                       (* the loop entry and exit *)
  split.                                                                                                                                                                                                                                                                                                                                     (* entry, then exit *)
  + split; first exact hp.                                                                                                                                                                                                                                                                                                                   (* the precondition holds *)
    split; first done.                                                                                                                                                                                                                                                                                                                       (* v is zero *)
    split; first smt().                                                                                                                                                                                                                                                                                                                      (* k <= 25 *)
    exact hb.                                                                                                                                                                                                                                                                                                                                (* the padding words are built *)
  move=> k0 st0 hc [hp' [hv [hk hb']]].                                                                                                                                                                                                                                                                                                      (* on exit: k0 >= 25 *)
  split; first exact hp'.                                                                                                                                                                                                                                                                                                                    (* the precondition holds *)
  move=> k' hk' l hl.                                                                                                                                                                                                                                                                                                                        (* word k', lane l *)
  by apply hb' => /#.                                                                                                                                                                                                                                                                                                                        (* all 25 words built *)
seq 1 : ((in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ w67 = _w) /\ (forall l, 0 <= l < 4 => st4x_get st l = keccak_f1600_op (x4_block2 pkseed adrs w67 in_0 l))).                                                                                                                                                                             (* the four-way permutation: Keccak-f on every lane *)
+ ecall (_keccakf1600_avx2x4_correct st).                                                                                                                                                                                                                                                                                                    (* the permutation of every lane *)
  skip => &hr [hp hb] st' ->.                                                                                                                                                                                                                                                                                                                (* the built state, its permutation *)
  split; first exact hp.                                                                                                                                                                                                                                                                                                                     (* the precondition is unchanged *)
  move=> l hl.                                                                                                                                                                                                                                                                                                                               (* lane l *)
  rewrite st4x_get_map //.                                                                                                                                                                                                                                                                                                                   (* lane l of the result is Keccak-f of lane l ... *)
  congr.                                                                                                                                                                                                                                                                                                                                     (* ... of the built state, which is ... *)
  apply Array25.ext_eq => k hk.                                                                                                                                                                                                                                                                                                              (* word by word: word k *)
  rewrite st4x_getiE //.                                                                                                                                                                                                                                                                                                                     (* lane l of word k *)
  exact (hb k hk l hl).                                                                                                                                                                                                                                                                                                                      (* ... the block of lane l *)
while ((in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ w67 = _w) /\ (forall l, 0 <= l < 4 => st4x_get st l = keccak_f1600_op (x4_block2 pkseed adrs w67 in_0 l)) /\ 0 <= l <= 4 /\ (forall l', 0 <= l' < l => forall i, 0 <= i < spx_n => out.[l' * spx_n + i] = (st.[i %/ 8] \bits64 l') \bits8 (i %% 8))).                                     (* the output: lanes 0 .. l - 1 copied *)
+ wp.                                                                                                                                                                                                                                                                                                                                        (* inc and k *)
  while ((in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ w67 = _w) /\ (forall l, 0 <= l < 4 => st4x_get st l = keccak_f1600_op (x4_block2 pkseed adrs w67 in_0 l)) /\ 0 <= l < 4 /\ inc = spx_n %/ 8 /\ 0 <= k <= inc /\ (forall l', 0 <= l' < l => forall i, 0 <= i < spx_n => out.[l' * spx_n + i] = (st.[i %/ 8] \bits64 l') \bits8 (i %% 8))
         /\ forall i, 0 <= i < 8 * k => out.[l * spx_n + i] = (st.[i %/ 8] \bits64 l) \bits8 (i %% 8)).                                                                                                                                                                                                                                      (* lane l: words 0 .. k - 1 copied *)
  + auto => &hr [[hp [hP [hl [hinc [hk [hprev hcur]]]]]] hc].                                                                                                                                                                                                                                                                                (* one more word *)
    rewrite (x4_read_lane st{hr} k{hr} l{hr}) 1,2:/#.                                                                                                                                                                                                                                                                                        (* the read: lane l of word k *)
    split; first exact hp.                                                                                                                                                                                                                                                                                                                   (* the precondition is unchanged *)
    split; first exact hP.                                                                                                                                                                                                                                                                                                                   (* the permuted state is unchanged *)
    split; first exact hl.                                                                                                                                                                                                                                                                                                                   (* l is unchanged *)
    split; first exact hinc.                                                                                                                                                                                                                                                                                                                 (* inc is unchanged *)
    split; first smt().                                                                                                                                                                                                                                                                                                                      (* 0 <= k + 1 <= inc *)
    split.                                                                                                                                                                                                                                                                                                                                   (* the earlier lanes, then lane l *)
    + move=> l' hl' i hi.                                                                                                                                                                                                                                                                                                                    (* byte i of an earlier lane l' *)
      rewrite out_store 1..3:/#.                                                                                                                                                                                                                                                                                                             (* the store is in lane l ... *)
      rewrite ifF 1:/#.                                                                                                                                                                                                                                                                                                                      (* ... not in lane l' *)
      exact (hprev l' hl' i hi).                                                                                                                                                                                                                                                                                                             (* unchanged *)
    move=> i hi.                                                                                                                                                                                                                                                                                                                             (* byte i of lane l *)
    rewrite out_store 1..3:/#.                                                                                                                                                                                                                                                                                                               (* the store at bytes 8k .. 8k + 7 of lane l *)
    case: (i < 8 * k{hr}) => hik.                                                                                                                                                                                                                                                                                                            (* an earlier byte? *)
    + rewrite ifF 1:/#.                                                                                                                                                                                                                                                                                                                      (* not stored to now ... *)
      by apply hcur => /#.                                                                                                                                                                                                                                                                                                                   (* ... and unchanged *)
    rewrite ifT 1:/#.                                                                                                                                                                                                                                                                                                                        (* a stored byte *)
    have e1 : i %/ 8 = k{hr} by smt().                                                                                                                                                                                                                                                                                                       (* of word k ... *)
    have e2 : l{hr} * spx_n + i - (l{hr} * spx_n + 8 * k{hr}) = i %% 8 by smt().                                                                                                                                                                                                                                                             (* ... byte i mod 8 *)
    by rewrite e1 e2.                                                                                                                                                                                                                                                                                                                        (* the same byte *)
  auto => &hr [[hp [hP [hl hprev]]] hc].                                                                                                                                                                                                                                                                                                     (* lane l: entry and exit of the inner loop *)
  split.                                                                                                                                                                                                                                                                                                                                     (* entry, then exit *)
  + do! (split; first smt()).                                                                                                                                                                                                                                                                                                                (* the invariant on entry *)
    smt().                                                                                                                                                                                                                                                                                                                                   (* no byte of lane l copied yet *)
  move=> k0 out0 hc' [hp' [hP' [hl' [hinc [hk [hprev' hcur]]]]]].                                                                                                                                                                                                                                                                            (* on exit: k0 = n/8 *)
  split; first exact hp'.                                                                                                                                                                                                                                                                                                                    (* the precondition holds *)
  split; first exact hP'.                                                                                                                                                                                                                                                                                                                    (* the permuted state is unchanged *)
  split; first smt().                                                                                                                                                                                                                                                                                                                        (* 0 <= l + 1 <= 4 *)
  move=> l' hl'' i hi.                                                                                                                                                                                                                                                                                                                       (* byte i of lane l' <= l *)
  case: (l' = l{hr}) => [->|hne].                                                                                                                                                                                                                                                                                                            (* lane l, or an earlier one *)
  + by apply hcur; smt().                                                                                                                                                                                                                                                                                                                    (* lane l: all n bytes copied *)
  by apply hprev'; smt().                                                                                                                                                                                                                                                                                                                    (* an earlier lane: unchanged *)
auto => &hr [hp hP].                                                                                                                                                                                                                                                                                                                         (* the output loops: entry and exit *)
split; first smt().                                                                                                                                                                                                                                                                                                                          (* on entry: no lane copied yet *)
move=> l0 out0 hc [hp' [hP' [hl hall]]].                                                                                                                                                                                                                                                                                                     (* on exit: all four lanes copied *)
move=> l hl'.                                                                                                                                                                                                                                                                                                                                (* lane l *)
case: hp' => hin [hpk [ha hw]].                                                                                                                                                                                                                                                                                                              (* the unchanged inputs *)
rewrite -hin -hpk -ha -hw.                                                                                                                                                                                                                                                                                                                   (* in terms of the procedure's variables *)
rewrite H_shake -shake_squeeze.                                                                                                                                                                                                                                                                                                              (* H is the squeeze of the absorbed block of lane l *)
apply (eq_from_nth W8.zero).                                                                                                                                                                                                                                                                                                                 (* compare the bytes ... *)
+ by rewrite size_mkseq size_SQUEEZE1600 //; smt().                                                                                                                                                                                                                                                                                          (* ... both n of them ... *)
move=> i; rewrite size_mkseq => hi.                                                                                                                                                                                                                                                                                                          (* ... one by one: byte i *)
rewrite nth_mkseq 1:/# /=.                                                                                                                                                                                                                                                                                                                   (* byte l n + i of out *)
rewrite squeeze_byte_n 1:/#.                                                                                                                                                                                                                                                                                                                 (* byte i of the squeeze: byte i mod 8 of word i / 8 *)
rewrite (hall l _ i _) 1,2:/#.                                                                                                                                                                                                                                                                                                               (* the loops copied lane l of the permuted state *)
rewrite -(hP' l hl').                                                                                                                                                                                                                                                                                                                        (* which is Keccak-f of the block of lane l *)
by rewrite st4x_getiE 1,2:/#.                                                                                                                                                                                                                                                                                                                (* lane l of word i / 8 *)
qed.

(* Here we prove the overall statement: thash_x4_2n____thash_x4 terminates
   and its output is correct w.r.t. the specification. *)
lemma thash_x4_2n____thash_x4_ph (_in : W8.t Array_lanes2_bytes.t) (_pk : W8.t Array_spx_n.t) (_a _w : W32.t Array8.t) :
  phoare [M.thash_x4_2n____thash_x4 :
           in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ w67 = _w
           ==>
           forall l, 0 <= l < 4 =>
             mkseq (fun i => res.[l * spx_n + i]) spx_n
             = H p (Array_spx_n.to_list _pk) (adrs_bytes (adrs_lane _a _w l)) (x4_in2 _in l)] = 1%r.
proof.
by conseq thash_x4_2n____thash_x4_ll (thash_x4_2n____thash_x4_correct _in _pk _a _w). (* combine termination and correctness *)
qed.

(* Here we prove that if thash_x4_2n__thash_x4 terminates, its output is
   correct: H of FIPS 205 in every lane, as for thash_x4_2n____thash_x4,
   which it calls. *)
lemma thash_x4_2n__thash_x4_correct (_in : W8.t Array_lanes2_bytes.t) (_pk : W8.t Array_spx_n.t) (_a _w : W32.t Array8.t) :
  hoare [M.thash_x4_2n__thash_x4 :
           in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ w67 = _w
           ==>
           forall l, 0 <= l < 4 =>
             mkseq (fun i => res.[l * spx_n + i]) spx_n
             = H p (Array_spx_n.to_list _pk) (adrs_bytes (adrs_lane _a _w l)) (x4_in2 _in l)].
proof.
proc.                                                         (* replace the procedure by its body *)
ecall (thash_x4_2n____thash_x4_correct in_0 pkseed adrs w67). (* the call computes H in every lane *)
by auto.                                                      (* the arguments are the inputs *)
qed.

(* Here we prove the overall statement: thash_x4_2n__thash_x4 terminates
   and its output is correct w.r.t. the specification. *)
lemma thash_x4_2n__thash_x4_ph (_in : W8.t Array_lanes2_bytes.t) (_pk : W8.t Array_spx_n.t) (_a _w : W32.t Array8.t) :
  phoare [M.thash_x4_2n__thash_x4 :
           in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ w67 = _w
           ==>
           forall l, 0 <= l < 4 =>
             mkseq (fun i => res.[l * spx_n + i]) spx_n
             = H p (Array_spx_n.to_list _pk) (adrs_bytes (adrs_lane _a _w l)) (x4_in2 _in l)] = 1%r.
proof.
by conseq thash_x4_2n__thash_x4_ll (thash_x4_2n__thash_x4_correct _in _pk _a _w). (* combine termination and correctness *)
qed.

(* ------------------------------------------------------------------ *)
(* thash_x4_n_kp: four F at once, with per-lane key pair addresses     *)

(* The input lane l hashes with per-lane key pair addresses (KP = 1):
   PK.seed || ADRS_l || M_l. *)
op x4_input_kp (pk : W8.t Array_spx_n.t) (a : W32.t Array8.t) (w67 : W32.t Array12.t) (inp : W8.t Array_sk_bytes.t) (l : int) : W8.t list =
  Array_spx_n.to_list pk ++ adrs_bytes (adrs_lane_kp a w67 l) ++ x4_in inp l.

(* The input of a lane has 2n + 32 bytes. *)
lemma size_x4_input_kp (pk : W8.t Array_spx_n.t) (a : W32.t Array8.t) (w67 : W32.t Array12.t) (inp : W8.t Array_sk_bytes.t) (l : int) :
  size (x4_input_kp pk a w67 inp l) = 2 * spx_n + 32.
proof.
rewrite /x4_input_kp /x4_in !size_cat Array_spx_n.size_to_list size_adrs_bytes size_mkseq. (* n, 32 and n bytes *)
smt(ge0_spx_n).                                                                            (* max 0 n = n *)
qed.

(* Byte i of the padded block of lane l: PK.seed, ADRS_l, M_l, then the
   padding. *)
lemma blockbyte_x4_kp (pk : W8.t Array_spx_n.t) (a : W32.t Array8.t) (w67 : W32.t Array12.t) (inp : W8.t Array_sk_bytes.t) (l i : int) :
  0 <= i =>
  blockbyte (x4_input_kp pk a w67 inp l) i
  = if i < spx_n then pk.[i]
    else if i < spx_n + 32 then nth W8.zero (adrs_bytes (adrs_lane_kp a w67 l)) (i - spx_n)
    else if i < 2 * spx_n + 32 then inp.[l * spx_n + (i - spx_n - 32)]
    else if i = 2 * spx_n + 32 then W8.of_int 31
    else if i = 135 then W8.of_int 128
    else W8.zero.
proof.
move=> hi.                                                   (* a byte position *)
have hn := spx_n_bounds.                                     (* n is 16, 24 or 32 *)
rewrite /blockbyte size_x4_input_kp /x4_input_kp -!catA.     (* PK.seed ++ (ADRS_l ++ M_l), then the padding *)
case: (i < 2 * spx_n + 32) => h3.                            (* in the input, or in the padding? *)
- rewrite !nth_cat Array_spx_n.size_to_list size_adrs_bytes. (* in PK.seed, ADRS_l or M_l? *)
  have -> : max 0 spx_n = spx_n by smt().                    (* PK.seed has n bytes *)
  case: (i < spx_n) => h1.                                   (* in PK.seed, or after it? *)
  + by rewrite nth_to_list_n /#.                             (* in PK.seed *)
  case: (i - spx_n < 32) => h2.                              (* in ADRS_l, or after it? *)
  + smt().                                                   (* in ADRS_l *)
  rewrite /x4_in nth_mkseq 1:/# /=.                          (* in M_l *)
  smt().                                                     (* the same byte of the input *)
smt().                                                       (* in the padding: the same on both sides *)
qed.

(* The block lane l absorbs, before the permutation: PK.seed || ADRS_l ||
   M_l with the SHAKE padding. *)
op x4_block_kp (pk : W8.t Array_spx_n.t) (a : W32.t Array8.t) (w67 : W32.t Array12.t) (inp : W8.t Array_sk_bytes.t) (l : int) : W64.t Array25.t =
  ABSORB1600 (W8.of_int 31) 136 (x4_input_kp pk a w67 inp l).

(* Byte b of word k of the block of lane l is byte 8k + b of its padded
   input. *)
lemma x4_block_kp_byte (pk : W8.t Array_spx_n.t) (a : W32.t Array8.t) (w67 : W32.t Array12.t) (inp : W8.t Array_sk_bytes.t) (l k b : int) :
  0 <= k < 25 => 0 <= b < 8 =>
  (x4_block_kp pk a w67 inp l).[k] \bits8 b = blockbyte (x4_input_kp pk a w67 inp l) (8 * k + b).
proof.
move=> hk hb.                       (* a word and a byte in it *)
rewrite /x4_block_kp block_byte //. (* one block *)
rewrite size_x4_input_kp.           (* of 2n + 32 bytes ... *)
smt(spx_n_bounds).                  (* ... which is below 135 *)
qed.

(* Lane l of the PK.seed word k (k < n/8): broadcast, it is word k of the
   block. *)
lemma x4_wordkp_pk (pk : W8.t Array_spx_n.t) (a : W32.t Array8.t) (w67 : W32.t Array12.t) (inp : W8.t Array_sk_bytes.t) (k l : int) :
  0 <= k < spx_n %/ 8 => 0 <= l < 4 =>
  VPBROADCAST_4u64 (get64_direct (WArray_spx_n.init8 (fun i => pk.[i])) (8 * k)) \bits64 l
  = (x4_block_kp pk a w67 inp l).[k].
proof.
move=> hk hl.                                                     (* a word of PK.seed and a lane *)
have hn := spx_n_bounds.                                          (* n is 16, 24 or 32 *)
have h8 := spx_n_div8.                                            (* n is a multiple of 8 *)
rewrite VPBROADCAST_4u64_bits64 //.                               (* every lane holds the word *)
apply W8u8.wordP => b hb.                                         (* compare byte by byte: byte b *)
rewrite x4_block_kp_byte 1:/# // blockbyte_x4_kp 1:/#.            (* byte 8k + b of the block ... *)
rewrite ifT 1:/#.                                                 (* ... is in PK.seed *)
rewrite WArray_spx_n.get64E W8u8.pack8bE // W8u8.Pack.initiE //=. (* byte 8k + b of the read ... *)
by rewrite /WArray_spx_n.init8 WArray_spx_n.initiE 1:/#.          (* ... is byte 8k + b of PK.seed *)
qed.

(* The shared ADRS word j (j < 2, ADRS words 2j, 2j + 1), byte swapped:
   it is word n/8 + j of the block of every lane. *)
lemma x4_wordkp_adrs (pk : W8.t Array_spx_n.t) (a : W32.t Array8.t) (w67 : W32.t Array12.t) (inp : W8.t Array_sk_bytes.t) (j l : int) :
  0 <= j < 2 => 0 <= l < 4 =>
  VPSHUFB_256 (get256_direct (WArray32.init32 (fun i => a.[i])) 0) thash_x4_n__THASH_X4_BSWAP32 \bits64 j
  = (x4_block_kp pk a w67 inp l).[spx_n %/ 8 + j].
proof.
move=> hj hl.                                          (* a shared ADRS word and a lane *)
have hn := spx_n_bounds.                               (* n is 16, 24 or 32 *)
have h8 := spx_n_div8.                                 (* n is a multiple of 8 *)
apply W8u8.wordP => b hb.                              (* compare byte by byte: byte b *)
rewrite (adrs_shared_byte_kp a w67 j l b) //.          (* byte 8j + b of ADRS_l *)
rewrite x4_block_kp_byte 1:/# // blockbyte_x4_kp 1:/#. (* byte n + 8j + b of the block ... *)
rewrite ifF 1:/# ifT 1:/#.                             (* ... is in ADRS_l *)
congr.                                                 (* at the same position *)
smt().                                                 (* n + 8j + b - n = 8j + b *)
qed.

(* The blended ADRS word (KP = 1): ADRS word 4, shared, and the lane's key
   pair address as word 5. Lane l of it is word n/8 + 2 of the block of
   lane l. *)
lemma x4_wordkp_blend (pk : W8.t Array_spx_n.t) (a : W32.t Array8.t) (w67 : W32.t Array12.t) (inp : W8.t Array_sk_bytes.t) (l : int) :
  0 <= l < 4 =>
  VPBLEND_8u32
    (VPERMQ (VPSHUFB_256 (get256_direct (WArray32.init32 (fun k => a.[k])) 0) thash_x4_n__THASH_X4_BSWAP32) (W8.of_int 170))
    (VPSHUFB_256 (VPBROADCAST_2u128 (get128_direct (WArray48.init32 (fun k => w67.[k])) 32)) thash_x4_n__THASH_X4_KP)
    (W8.of_int 170) \bits64 l
  = (x4_block_kp pk a w67 inp l).[spx_n %/ 8 + 2].
proof.
move=> hl.                                             (* a lane *)
have hn := spx_n_bounds.                               (* n is 16, 24 or 32 *)
have h8 := spx_n_div8.                                 (* n is a multiple of 8 *)
apply W8u8.wordP => b hb.                              (* compare byte by byte: byte b *)
rewrite (adrs_kp_byte a w67 l b) //.                   (* byte 16 + b of ADRS_l *)
rewrite x4_block_kp_byte 1:/# // blockbyte_x4_kp 1:/#. (* byte n + 16 + b of the block ... *)
rewrite ifF 1:/# ifT 1:/#.                             (* ... is in ADRS_l *)
congr.                                                 (* at the same position *)
smt().                                                 (* n + 16 + b - n = 16 + b *)
qed.

(* The per-lane ADRS word (ADRS words 6 and 7 of each lane, from w67),
   byte swapped: lane l of it is word n/8 + 3 of the block of lane l. *)
lemma x4_wordkp_w67 (pk : W8.t Array_spx_n.t) (a : W32.t Array8.t) (w67 : W32.t Array12.t) (inp : W8.t Array_sk_bytes.t) (l : int) :
  0 <= l < 4 =>
  VPSHUFB_256 (get256_direct (WArray48.init32 (fun i => w67.[i])) 0) thash_x4_n__THASH_X4_BSWAP32 \bits64 l
  = (x4_block_kp pk a w67 inp l).[spx_n %/ 8 + 3].
proof.
move=> hl.                                             (* a lane *)
have hn := spx_n_bounds.                               (* n is 16, 24 or 32 *)
have h8 := spx_n_div8.                                 (* n is a multiple of 8 *)
apply W8u8.wordP => b hb.                              (* compare byte by byte: byte b *)
rewrite (adrs_lane_byte_kp a w67 l b) //.              (* byte 24 + b of ADRS_l *)
rewrite x4_block_kp_byte 1:/# // blockbyte_x4_kp 1:/#. (* byte n + 24 + b of the block ... *)
rewrite ifF 1:/# ifT 1:/#.                             (* ... is in ADRS_l *)
congr.                                                 (* at the same position *)
smt().                                                 (* n + 24 + b - n = 24 + b *)
qed.

(* Word k of M_l (k < n/8), read from the input at l n + 8k: it is word
   n/8 + 4 + k of the block of lane l. *)
lemma x4_wordkp_in (pk : W8.t Array_spx_n.t) (a : W32.t Array8.t) (w67 : W32.t Array12.t) (inp : W8.t Array_sk_bytes.t) (k l : int) :
  0 <= k < spx_n %/ 8 => 0 <= l < 4 =>
  WArray_sk_bytes.get64_direct (WArray_sk_bytes.init8 (fun i => inp.[i])) (l * spx_n + 8 * k)
  = (x4_block_kp pk a w67 inp l).[spx_n %/ 8 + 4 + k].
proof.
move=> hk hl.                                                        (* a word of M_l and a lane *)
have hn := spx_n_bounds.                                             (* n is 16, 24 or 32 *)
have h8 := spx_n_div8.                                               (* n is a multiple of 8 *)
apply W8u8.wordP => b hb.                                            (* compare byte by byte: byte b *)
rewrite x4_block_kp_byte 1:/# // blockbyte_x4_kp 1:/#.               (* byte n + 32 + 8k + b of the block ... *)
rewrite ifF 1:/# ifF 1:/# ifT 1:/#.                                  (* ... is in M_l *)
rewrite WArray_sk_bytes.get64E W8u8.pack8bE // W8u8.Pack.initiE //=. (* byte b of the read ... *)
rewrite /WArray_sk_bytes.init8 WArray_sk_bytes.initiE 1:/# /=.       (* ... is an input byte *)
congr.                                                               (* at the same position *)
smt().                                                               (* l n + 8k + b *)
qed.

(* The padding word (2n + 32)/8 of every lane is 0x1F. *)
lemma x4_wordkp_pad (pk : W8.t Array_spx_n.t) (a : W32.t Array8.t) (w67 : W32.t Array12.t) (inp : W8.t Array_sk_bytes.t) (l : int) :
  (x4_block_kp pk a w67 inp l).[(spx_n + 32 + spx_n) %/ 8] = W64.of_int 31.
proof.
have hn := spx_n_bounds.                                                      (* n is 16, 24 or 32 *)
have hp : (spx_n + 32 + spx_n) %/ 8 * 8 = 2 * spx_n + 32 by smt(spx_n_cases). (* the input ends at a word boundary *)
apply W8u8.wordP => b hb.                                                     (* compare byte by byte: byte b *)
rewrite x4_block_kp_byte 1:/# // blockbyte_x4_kp 1:/#.                        (* byte 2n + 32 + b of the block *)
rewrite w64_1F_byte //.                                                       (* 0x1F, then zeros *)
case: (b = 0) => hb0.                                                         (* the first byte? *)
+ smt().                                                                      (* byte 0: the 0x1F right after the input *)
smt().                                                                        (* then zeros *)
qed.

(* Word 16 of every lane holds the rate bit: 0x80 in its last byte. *)
lemma x4_wordkp_rate (pk : W8.t Array_spx_n.t) (a : W32.t Array8.t) (w67 : W32.t Array12.t) (inp : W8.t Array_sk_bytes.t) (l : int) :
  (x4_block_kp pk a w67 inp l).[16] = W64.of_int 9223372036854775808.
proof.
have hn := spx_n_bounds.                          (* n is 16, 24 or 32 *)
apply W8u8.wordP => b hb.                         (* compare byte by byte: byte b *)
rewrite x4_block_kp_byte // blockbyte_x4_kp 1:/#. (* byte 128 + b of the block *)
rewrite w64_80_byte //.                           (* zeros, then 0x80 *)
case: (b = 7) => hb7.                             (* the last byte? *)
+ by rewrite hb7 /= !ifF /#.                      (* byte 135: the rate bit *)
by rewrite !ifF /#.                               (* zeros *)
qed.

(* The other words, after the padding word and apart from word 16, are
   zero. *)
lemma x4_wordkp_zero (pk : W8.t Array_spx_n.t) (a : W32.t Array8.t) (w67 : W32.t Array12.t) (inp : W8.t Array_sk_bytes.t) (k l : int) :
  (spx_n + 32 + spx_n) %/ 8 < k < 25 => k <> 16 =>
  (x4_block_kp pk a w67 inp l).[k] = W64.zero.
proof.
move=> hk h16.                                                                (* a word after the padding word, not word 16 *)
have hn := spx_n_bounds.                                                      (* n is 16, 24 or 32 *)
have hp : (spx_n + 32 + spx_n) %/ 8 * 8 = 2 * spx_n + 32 by smt(spx_n_cases). (* the input ends at a word boundary *)
apply W8u8.wordP => b hb.                                                     (* compare byte by byte: byte b *)
rewrite x4_block_kp_byte 1:/# // blockbyte_x4_kp 1:/#.                        (* byte 8k + b of the block *)
rewrite w64_0_byte //.                                                        (* zeros *)
by rewrite !ifF /#.                                                           (* past the input and the 0x1F, not byte 135 *)
qed.

(* The four-way state holds the blocks of the four lanes in its words
   0 .. K-1: lane l of word k is word k of the block of lane l. *)
op x4_built_kp (st : W256.t Array25.t) (pk : W8.t Array_spx_n.t) (a : W32.t Array8.t) (w67 : W32.t Array12.t)
            (inp : W8.t Array_sk_bytes.t) (K : int) : bool =
  forall k, 0 <= k < K => forall l, 0 <= l < 4 => st.[k] \bits64 l = (x4_block_kp pk a w67 inp l).[k].

(* Here we prove that if thash_x4_n_kp____thash_x4 terminates, its output is
   correct: lane l of out is F of FIPS 205 on PK.seed, ADRS_l and M_l. *)
lemma thash_x4_n_kp____thash_x4_correct (_in : W8.t Array_sk_bytes.t) (_pk : W8.t Array_spx_n.t) (_a : W32.t Array8.t) (_w : W32.t Array12.t) :
  hoare [M.thash_x4_n_kp____thash_x4 :
           in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ w67 = _w
           ==>
           forall l, 0 <= l < 4 =>
             mkseq (fun i => res.[l * spx_n + i]) spx_n
             = F p (Array_spx_n.to_list _pk) (adrs_bytes (adrs_lane_kp _a _w l)) (x4_in _in l)].
proof.
proc.                                                                                                                                                                                                                                                                                                                                          (* replace the procedure by its body *)
have hn := spx_n_bounds.                                                                                                                                                                                                                                                                                                                       (* n is 16, 24 or 32 *)
have h8 := spx_n_div8.                                                                                                                                                                                                                                                                                                                         (* n is a multiple of 8 *)
seq 4 : (#pre /\ x4_built_kp st pkseed adrs w67 in_0 (spx_n %/ 8)).                                                                                                                                                                                                                                                                            (* after the PK.seed loop: words 0 .. n/8 - 1 built *)
+ while (#pre /\ inc = spx_n %/ 8 /\ 0 <= k <= inc /\ x4_built_kp st pkseed adrs w67 in_0 k).                                                                                                                                                                                                                                                  (* invariant: words 0 .. k - 1 built *)
  + auto => &hr [[hp [hinc [hk hb]]] hc].                                                                                                                                                                                                                                                                                                      (* one more word *)
    split; first exact hp.                                                                                                                                                                                                                                                                                                                     (* the precondition is unchanged *)
    split; first exact hinc.                                                                                                                                                                                                                                                                                                                   (* inc is unchanged *)
    split; first smt().                                                                                                                                                                                                                                                                                                                        (* k + 1 <= 25 *)
    move=> k' hk' l hl.                                                                                                                                                                                                                                                                                                                        (* word k', lane l *)
    rewrite Array25.get_setE 1:/#.                                                                                                                                                                                                                                                                                                             (* word k was just written *)
    case: (k' = k{hr}) => [->|hne] /=.                                                                                                                                                                                                                                                                                                         (* the new word or an earlier one *)
    + by apply (x4_wordkp_pk pkseed{hr} adrs{hr} w67{hr} in_0{hr} k{hr} l) => /#.                                                                                                                                                                                                                                                              (* the broadcast PK.seed word *)
    by apply hb => /#.                                                                                                                                                                                                                                                                                                                         (* ... is unchanged *)
  auto => &hr hp.                                                                                                                                                                                                                                                                                                                              (* the loop entry and exit *)
  split; first smt().                                                                                                                                                                                                                                                                                                                          (* on entry: no word built yet *)
  move=> k0 st0 hc [hp' [hinc [hk hb]]].                                                                                                                                                                                                                                                                                                       (* on exit: the invariant, k0 >= n/8 *)
  have e : k0 = spx_n %/ 8 by smt().                                                                                                                                                                                                                                                                                                           (* so k0 = n/8 *)
  by rewrite -e.                                                                                                                                                                                                                                                                                                                               (* words 0 .. n/8 - 1 built *)
seq 12 : ((in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ w67 = _w) /\ x4_built_kp st pkseed adrs w67 in_0 (spx_n %/ 8 + 4)).                                                                                                                                                                                                                      (* after ADRS: words n/8 .. n/8 + 3 built too *)
+ rcondt 8; first by auto.                                                                                                                                                                                                                                                                                                                     (* KP = 1: the per-lane key pair addresses *)
  auto => &hr [hp hb].                                                                                                                                                                                                                                                                                                                         (* the loop entry and exit *)
  have e4 : 2 ^ 2 = 4 by rewrite expr2.                                                                                                                                                                                                                                                                                                        (* the VPERMQ immediates ... *)
  rewrite e4 /=.                                                                                                                                                                                                                                                                                                                               (* ... are 0, 85 and 170 *)
  split; first exact hp.                                                                                                                                                                                                                                                                                                                       (* the precondition is unchanged *)
  move=> k' hk' l hl.                                                                                                                                                                                                                                                                                                                          (* word k', lane l *)
  rewrite !Array25.get_setE 1..4:/#.                                                                                                                                                                                                                                                                                                           (* the four words just written *)
  case: (k' = spx_n %/ 8 + 3) => h3 /=.                                                                                                                                                                                                                                                                                                        (* ADRS words 6 and 7 of each lane? *)
  + rewrite h3.                                                                                                                                                                                                                                                                                                                                (* word n/8 + 3 *)
    exact (x4_wordkp_w67 pkseed{hr} adrs{hr} w67{hr} in_0{hr} l hl).                                                                                                                                                                                                                                                                           (* is lane l's pair from w67 *)
  case: (k' = spx_n %/ 8 + 2) => h2 /=.                                                                                                                                                                                                                                                                                                        (* ADRS word 4 and the key pair address? *)
  + rewrite h2.                                                                                                                                                                                                                                                                                                                                (* word n/8 + 2 *)
    exact (x4_wordkp_blend pkseed{hr} adrs{hr} w67{hr} in_0{hr} l hl).                                                                                                                                                                                                                                                                         (* the blend of ADRS word 4 and the key pair address *)
  case: (k' = spx_n %/ 8 + 1) => h1 /=.                                                                                                                                                                                                                                                                                                        (* ADRS words 2 and 3? *)
  + rewrite h1 vpermq1_lane //.                                                                                                                                                                                                                                                                                                                (* broadcast shared word 1 *)
    by rewrite (x4_wordkp_adrs pkseed{hr} adrs{hr} w67{hr} in_0{hr} 1 l).                                                                                                                                                                                                                                                                      (* is block word n/8 + 1 *)
  case: (k' = spx_n %/ 8) => h0 /=.                                                                                                                                                                                                                                                                                                            (* ADRS words 0 and 1? *)
  + rewrite h0 vpermq0_lane //.                                                                                                                                                                                                                                                                                                                (* broadcast shared word 0 *)
    by rewrite -(x4_wordkp_adrs pkseed{hr} adrs{hr} w67{hr} in_0{hr} 0 l).                                                                                                                                                                                                                                                                     (* is block word n/8 *)
  by apply hb => /#.                                                                                                                                                                                                                                                                                                                           (* an earlier word is unchanged *)
seq 3 : ((in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ w67 = _w) /\ x4_built_kp st pkseed adrs w67 in_0 (spx_n %/ 8 + 4 + spx_n %/ 8)).                                                                                                                                                                                                          (* after the M loop: words up to 2n/8 + 3 built *)
+ while ((in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ w67 = _w) /\ inc = spx_n %/ 8 /\ 0 <= k <= inc /\ x4_built_kp st pkseed adrs w67 in_0 (spx_n %/ 8 + 4 + k)).
  + auto => &hr [[hp [hinc [hk hb]]] hc].                                                                                                                                                                                                                                                                                                      (* one more word *)
    split; first exact hp.                                                                                                                                                                                                                                                                                                                     (* the precondition is unchanged *)
    split; first exact hinc.                                                                                                                                                                                                                                                                                                                   (* inc is unchanged *)
    split; first smt().                                                                                                                                                                                                                                                                                                                        (* k + 1 <= 25 *)
    move=> k' hk' l hl.                                                                                                                                                                                                                                                                                                                        (* word k', lane l *)
    rewrite Array25.get_setE 1:/#.                                                                                                                                                                                                                                                                                                             (* word k was just written *)
    case: (k' = spx_n %/ 8 + 4 + k{hr}) => hk3 /=.                                                                                                                                                                                                                                                                                             (* the new word or an earlier one *)
    + rewrite hk3 transpose_lane //.                                                                                                                                                                                                                                                                                                           (* lane l of the transpose is input word t_l *)
      have : l = 0 \/ l = 1 \/ l = 2 \/ l = 3 by smt().                                                                                                                                                                                                                                                                                        (* one of the four lanes *)
      case=> [->|[->|[->|->]]] /=.                                                                                                                                                                                                                                                                                                             (* one goal per lane *)
      + by rewrite -(x4_wordkp_in pkseed{hr} adrs{hr} w67{hr} in_0{hr} k{hr} 0) 1:/#.                                                                                                                                                                                                                                                          (* lane 0: M_0 word k *)
      + by rewrite -(x4_wordkp_in pkseed{hr} adrs{hr} w67{hr} in_0{hr} k{hr} 1) 1:/#.                                                                                                                                                                                                                                                          (* lane 1: M_1 word k *)
      + by rewrite -(x4_wordkp_in pkseed{hr} adrs{hr} w67{hr} in_0{hr} k{hr} 2) 1:/#.                                                                                                                                                                                                                                                          (* lane 2: M_2 word k *)
      by rewrite -(x4_wordkp_in pkseed{hr} adrs{hr} w67{hr} in_0{hr} k{hr} 3) 1:/#.                                                                                                                                                                                                                                                            (* lane 3: M_3 word k *)
    by apply hb => /#.                                                                                                                                                                                                                                                                                                                         (* ... is unchanged *)
  auto => &hr [hp hb].                                                                                                                                                                                                                                                                                                                         (* the loop entry and exit *)
  split; first smt().                                                                                                                                                                                                                                                                                                                          (* on entry: no word built yet *)
  move=> k0 st0 hc [hp' [hinc [hk hb']]].                                                                                                                                                                                                                                                                                                      (* on exit: the invariant, k0 >= n/8 *)
  have e : k0 = spx_n %/ 8 by smt().                                                                                                                                                                                                                                                                                                           (* so k0 = n/8 *)
  split; first exact hp'.                                                                                                                                                                                                                                                                                                                      (* the precondition holds *)
  by move: hb'; rewrite e.                                                                                                                                                                                                                                                                                                                     (* words 0 .. 2n/8 + 3 built *)
seq 4 : ((in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ w67 = _w) /\ x4_built_kp st pkseed adrs w67 in_0 25).                                                                                                                                                                                                                                     (* after the padding and the zero fill: all 25 words built *)
+ rcondf 1; first by auto => &hr _; smt(spx_n_cases).                                                                                                                                                                                                                                                                                          (* the 0x1F is never in word 16: the separate rate-bit word *)
  while ((in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ w67 = _w) /\ v = W256.zero /\ (spx_n + 32 + spx_n) %/ 8 + 1 <= k <= 25
         /\ forall k', 0 <= k' < 25 => (k' < k \/ k' = 16) => forall l, 0 <= l < 4 => st.[k'] \bits64 l = (x4_block_kp pkseed adrs w67 in_0 l).[k']).
  + auto => &hr [[hp [hv [hk hb]]] hc].                                                                                                                                                                                                                                                                                                        (* one more word *)
    case: (k{hr} = 16) => h16.                                                                                                                                                                                                                                                                                                                 (* word 16 is skipped *)
    + rewrite ifF 1:/#.                                                                                                                                                                                                                                                                                                                        (* word 16: nothing written *)
      split; first exact hp.                                                                                                                                                                                                                                                                                                                   (* the precondition is unchanged *)
      split; first exact hv.                                                                                                                                                                                                                                                                                                                   (* v is still zero *)
      split; first smt().                                                                                                                                                                                                                                                                                                                      (* k + 1 <= 25 *)
      move=> k' hk' hor l hl.                                                                                                                                                                                                                                                                                                                  (* word k', lane l *)
      by apply hb => /#.                                                                                                                                                                                                                                                                                                                       (* word 16 was built before the loop *)
    rewrite ifT 1:/#.                                                                                                                                                                                                                                                                                                                          (* another word: zero written *)
    split; first exact hp.                                                                                                                                                                                                                                                                                                                     (* the precondition is unchanged *)
    split; first exact hv.                                                                                                                                                                                                                                                                                                                     (* v is still zero *)
    split; first smt().                                                                                                                                                                                                                                                                                                                        (* k + 1 <= 25 *)
    move=> k' hk' hor l hl.                                                                                                                                                                                                                                                                                                                    (* word k', lane l *)
    rewrite Array25.get_setE 1:/#.                                                                                                                                                                                                                                                                                                             (* word k was just written *)
    case: (k' = k{hr}) => hkk /=.                                                                                                                                                                                                                                                                                                              (* the new word or an earlier one *)
    + rewrite hv zero_lane // hkk.                                                                                                                                                                                                                                                                                                             (* zero in every lane ... *)
      by rewrite (x4_wordkp_zero pkseed{hr} adrs{hr} w67{hr} in_0{hr} k{hr} l) 1:/#.                                                                                                                                                                                                                                                           (* ... as the block word *)
    by apply hb => /#.                                                                                                                                                                                                                                                                                                                         (* ... is unchanged *)
  auto => &hr [hp hb].                                                                                                                                                                                                                                                                                                                         (* the loop entry and exit *)
  have hs : (spx_n + 32 + spx_n) %/ 8 = spx_n %/ 8 + 4 + spx_n %/ 8 by smt(spx_n_cases).                                                                                                                                                                                                                                                       (* the padding word follows M *)
  split.                                                                                                                                                                                                                                                                                                                                       (* entry, then exit *)
  + split; first exact hp.                                                                                                                                                                                                                                                                                                                     (* the precondition holds *)
    split; first done.                                                                                                                                                                                                                                                                                                                         (* v is zero *)
    split; first smt().                                                                                                                                                                                                                                                                                                                        (* k + 1 <= 25 *)
    move=> k' hk' hor l hl.                                                                                                                                                                                                                                                                                                                    (* word k', lane l *)
    rewrite !Array25.get_setE 1,2:/#.                                                                                                                                                                                                                                                                                                          (* the 0x1F and rate-bit words just written *)
    case: (k' = 16) => h16 /=.                                                                                                                                                                                                                                                                                                                 (* word 16? *)
    + by rewrite h16 pad80_lane // x4_wordkp_rate.                                                                                                                                                                                                                                                                                             (* the rate bit 0x80 *)
    case: (k' = (spx_n + 32 + spx_n) %/ 8) => hp1 /=.                                                                                                                                                                                                                                                                                          (* the padding word? *)
    + by rewrite ifF 1:/# hp1 pad1F_lane // x4_wordkp_pad.                                                                                                                                                                                                                                                                                     (* the 0x1F *)
    rewrite ifF 1:/#.                                                                                                                                                                                                                                                                                                                          (* an earlier word ... *)
    by apply hb => /#.                                                                                                                                                                                                                                                                                                                         (* ... is unchanged *)
  move=> k0 st0 hc [hp' [hv [hk hb']]].                                                                                                                                                                                                                                                                                                        (* on exit: k0 >= 25 *)
  split; first exact hp'.                                                                                                                                                                                                                                                                                                                      (* the precondition holds *)
  move=> k' hk' l hl.                                                                                                                                                                                                                                                                                                                          (* word k', lane l *)
  by apply hb' => /#.                                                                                                                                                                                                                                                                                                                          (* all 25 words built *)
seq 1 : ((in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ w67 = _w) /\ (forall l, 0 <= l < 4 => st4x_get st l = keccak_f1600_op (x4_block_kp pkseed adrs w67 in_0 l))).                                                                                                                                                                             (* the four-way permutation: Keccak-f on every lane *)
+ ecall (_keccakf1600_avx2x4_correct st).                                                                                                                                                                                                                                                                                                      (* the permutation of every lane *)
  skip => &hr [hp hb] st' ->.                                                                                                                                                                                                                                                                                                                  (* the built state, its permutation *)
  split; first exact hp.                                                                                                                                                                                                                                                                                                                       (* the precondition is unchanged *)
  move=> l hl.                                                                                                                                                                                                                                                                                                                                 (* lane l *)
  rewrite st4x_get_map //.                                                                                                                                                                                                                                                                                                                     (* lane l of the result is Keccak-f of lane l ... *)
  congr.                                                                                                                                                                                                                                                                                                                                       (* ... of the built state, which is ... *)
  apply Array25.ext_eq => k hk.                                                                                                                                                                                                                                                                                                                (* word by word: word k *)
  rewrite st4x_getiE //.                                                                                                                                                                                                                                                                                                                       (* lane l of word k *)
  exact (hb k hk l hl).                                                                                                                                                                                                                                                                                                                        (* ... the block of lane l *)
while ((in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ w67 = _w) /\ (forall l, 0 <= l < 4 => st4x_get st l = keccak_f1600_op (x4_block_kp pkseed adrs w67 in_0 l)) /\ 0 <= l <= 4 /\ (forall l', 0 <= l' < l => forall i, 0 <= i < spx_n => out.[l' * spx_n + i] = (st.[i %/ 8] \bits64 l') \bits8 (i %% 8))).                                     (* the output: lanes 0 .. l - 1 copied *)
+ wp.                                                                                                                                                                                                                                                                                                                                          (* inc and k *)
  while ((in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ w67 = _w) /\ (forall l, 0 <= l < 4 => st4x_get st l = keccak_f1600_op (x4_block_kp pkseed adrs w67 in_0 l)) /\ 0 <= l < 4 /\ inc = spx_n %/ 8 /\ 0 <= k <= inc /\ (forall l', 0 <= l' < l => forall i, 0 <= i < spx_n => out.[l' * spx_n + i] = (st.[i %/ 8] \bits64 l') \bits8 (i %% 8))
         /\ forall i, 0 <= i < 8 * k => out.[l * spx_n + i] = (st.[i %/ 8] \bits64 l) \bits8 (i %% 8)).                                                                                                                                                                                                                                        (* lane l: words 0 .. k - 1 copied *)
  + auto => &hr [[hp [hP [hl [hinc [hk [hprev hcur]]]]]] hc].                                                                                                                                                                                                                                                                                  (* one more word *)
    rewrite (x4_read_lane st{hr} k{hr} l{hr}) 1,2:/#.                                                                                                                                                                                                                                                                                          (* the read: lane l of word k *)
    split; first exact hp.                                                                                                                                                                                                                                                                                                                     (* the precondition is unchanged *)
    split; first exact hP.                                                                                                                                                                                                                                                                                                                     (* the permuted state is unchanged *)
    split; first exact hl.                                                                                                                                                                                                                                                                                                                     (* l is unchanged *)
    split; first exact hinc.                                                                                                                                                                                                                                                                                                                   (* inc is unchanged *)
    split; first smt().                                                                                                                                                                                                                                                                                                                        (* 0 <= k + 1 <= inc *)
    split.                                                                                                                                                                                                                                                                                                                                     (* the earlier lanes, then lane l *)
    + move=> l' hl' i hi.                                                                                                                                                                                                                                                                                                                      (* byte i of an earlier lane l' *)
      rewrite out_store 1..3:/#.                                                                                                                                                                                                                                                                                                               (* the store is in lane l ... *)
      rewrite ifF 1:/#.                                                                                                                                                                                                                                                                                                                        (* ... not in lane l' *)
      exact (hprev l' hl' i hi).                                                                                                                                                                                                                                                                                                               (* unchanged *)
    move=> i hi.                                                                                                                                                                                                                                                                                                                               (* byte i of lane l *)
    rewrite out_store 1..3:/#.                                                                                                                                                                                                                                                                                                                 (* the store at bytes 8k .. 8k + 7 of lane l *)
    case: (i < 8 * k{hr}) => hik.                                                                                                                                                                                                                                                                                                              (* an earlier byte? *)
    + rewrite ifF 1:/#.                                                                                                                                                                                                                                                                                                                        (* not stored to now ... *)
      by apply hcur => /#.                                                                                                                                                                                                                                                                                                                     (* ... and unchanged *)
    rewrite ifT 1:/#.                                                                                                                                                                                                                                                                                                                          (* a stored byte *)
    have e1 : i %/ 8 = k{hr} by smt().                                                                                                                                                                                                                                                                                                         (* of word k ... *)
    have e2 : l{hr} * spx_n + i - (l{hr} * spx_n + 8 * k{hr}) = i %% 8 by smt().                                                                                                                                                                                                                                                               (* ... byte i mod 8 *)
    by rewrite e1 e2.                                                                                                                                                                                                                                                                                                                          (* the same byte *)
  auto => &hr [[hp [hP [hl hprev]]] hc].                                                                                                                                                                                                                                                                                                       (* lane l: entry and exit of the inner loop *)
  split.                                                                                                                                                                                                                                                                                                                                       (* entry, then exit *)
  + do! (split; first smt()).                                                                                                                                                                                                                                                                                                                  (* the invariant on entry *)
    smt().                                                                                                                                                                                                                                                                                                                                     (* no byte of lane l copied yet *)
  move=> k0 out0 hc' [hp' [hP' [hl' [hinc [hk [hprev' hcur]]]]]].                                                                                                                                                                                                                                                                              (* on exit: k0 = n/8 *)
  split; first exact hp'.                                                                                                                                                                                                                                                                                                                      (* the precondition holds *)
  split; first exact hP'.                                                                                                                                                                                                                                                                                                                      (* the permuted state is unchanged *)
  split; first smt().                                                                                                                                                                                                                                                                                                                          (* 0 <= l + 1 <= 4 *)
  move=> l' hl'' i hi.                                                                                                                                                                                                                                                                                                                         (* byte i of lane l' <= l *)
  case: (l' = l{hr}) => [->|hne].                                                                                                                                                                                                                                                                                                              (* lane l, or an earlier one *)
  + by apply hcur; smt().                                                                                                                                                                                                                                                                                                                      (* lane l: all n bytes copied *)
  by apply hprev'; smt().                                                                                                                                                                                                                                                                                                                      (* an earlier lane: unchanged *)
auto => &hr [hp hP].                                                                                                                                                                                                                                                                                                                           (* the output loops: entry and exit *)
split; first smt().                                                                                                                                                                                                                                                                                                                            (* on entry: no lane copied yet *)
move=> l0 out0 hc [hp' [hP' [hl hall]]].                                                                                                                                                                                                                                                                                                       (* on exit: all four lanes copied *)
move=> l hl'.                                                                                                                                                                                                                                                                                                                                  (* lane l *)
case: hp' => hin [hpk [ha hw]].                                                                                                                                                                                                                                                                                                                (* the unchanged inputs *)
rewrite -hin -hpk -ha -hw.                                                                                                                                                                                                                                                                                                                     (* in terms of the procedure's variables *)
rewrite F_shake -shake_squeeze.                                                                                                                                                                                                                                                                                                                (* F is the squeeze of the absorbed block of lane l *)
apply (eq_from_nth W8.zero).                                                                                                                                                                                                                                                                                                                   (* compare the bytes ... *)
+ by rewrite size_mkseq size_SQUEEZE1600 //; smt().                                                                                                                                                                                                                                                                                            (* ... both n of them ... *)
move=> i; rewrite size_mkseq => hi.                                                                                                                                                                                                                                                                                                            (* ... one by one: byte i *)
rewrite nth_mkseq 1:/# /=.                                                                                                                                                                                                                                                                                                                     (* byte l n + i of out *)
rewrite squeeze_byte_n 1:/#.                                                                                                                                                                                                                                                                                                                   (* byte i of the squeeze: byte i mod 8 of word i / 8 *)
rewrite (hall l _ i _) 1,2:/#.                                                                                                                                                                                                                                                                                                                 (* the loops copied lane l of the permuted state *)
rewrite -(hP' l hl').                                                                                                                                                                                                                                                                                                                          (* which is Keccak-f of the block of lane l *)
by rewrite st4x_getiE 1,2:/#.                                                                                                                                                                                                                                                                                                                  (* lane l of word i / 8 *)
qed.

(* Here we prove the overall statement: thash_x4_n_kp____thash_x4 terminates
   and its output is correct w.r.t. the specification. *)
lemma thash_x4_n_kp____thash_x4_ph (_in : W8.t Array_sk_bytes.t) (_pk : W8.t Array_spx_n.t) (_a : W32.t Array8.t) (_w : W32.t Array12.t) :
  phoare [M.thash_x4_n_kp____thash_x4 :
           in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ w67 = _w
           ==>
           forall l, 0 <= l < 4 =>
             mkseq (fun i => res.[l * spx_n + i]) spx_n
             = F p (Array_spx_n.to_list _pk) (adrs_bytes (adrs_lane_kp _a _w l)) (x4_in _in l)] = 1%r.
proof.
by conseq thash_x4_n_kp____thash_x4_ll (thash_x4_n_kp____thash_x4_correct _in _pk _a _w). (* combine termination and correctness *)
qed.

(* Here we prove that if thash_x4_n_kp__thash_x4 terminates, its output is
   correct: F of FIPS 205 in every lane, as for thash_x4_n_kp____thash_x4,
   which it calls. *)
lemma thash_x4_n_kp__thash_x4_correct (_in : W8.t Array_sk_bytes.t) (_pk : W8.t Array_spx_n.t) (_a : W32.t Array8.t) (_w : W32.t Array12.t) :
  hoare [M.thash_x4_n_kp__thash_x4 :
           in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ w67 = _w
           ==>
           forall l, 0 <= l < 4 =>
             mkseq (fun i => res.[l * spx_n + i]) spx_n
             = F p (Array_spx_n.to_list _pk) (adrs_bytes (adrs_lane_kp _a _w l)) (x4_in _in l)].
proof.
proc.                                                           (* replace the procedure by its body *)
ecall (thash_x4_n_kp____thash_x4_correct in_0 pkseed adrs w67). (* the call computes F in every lane *)
by auto.                                                        (* the arguments are the inputs *)
qed.

(* Here we prove the overall statement: thash_x4_n_kp__thash_x4 terminates
   and its output is correct w.r.t. the specification. *)
lemma thash_x4_n_kp__thash_x4_ph (_in : W8.t Array_sk_bytes.t) (_pk : W8.t Array_spx_n.t) (_a : W32.t Array8.t) (_w : W32.t Array12.t) :
  phoare [M.thash_x4_n_kp__thash_x4 :
           in_0 = _in /\ pkseed = _pk /\ adrs = _a /\ w67 = _w
           ==>
           forall l, 0 <= l < 4 =>
             mkseq (fun i => res.[l * spx_n + i]) spx_n
             = F p (Array_spx_n.to_list _pk) (adrs_bytes (adrs_lane_kp _a _w l)) (x4_in _in l)] = 1%r.
proof.
by conseq thash_x4_n_kp__thash_x4_ll (thash_x4_n_kp__thash_x4_correct _in _pk _a _w). (* combine termination and correctness *)
qed.


(* ------------------------------------------------------------------ *)
(* t_len_x4: four T_len at once                                       *)

(* t_len_x4 computes out_l = SHAKE256(PK.seed || ADRS_l || M_l, 8n) for
   the four lanes, where ADRS_l is ADRS with word 5 replaced by the lane's
   key pair address kp[l], and M_l is the lane's len n-byte WOTS+ public
   key. The input spans several blocks: the first is built directly in the
   four-way state, the middle ones are xored in, each followed by a
   permutation, and the last one is xored in with the SHAKE padding. *)

(* A 32-bit write at 32-bit position q of the four-way state (as bytes):
   it writes half q mod 2 of word q / 8 of lane (q / 2) mod 4. Byte b of
   word i of lane k is the written byte there, and unchanged elsewhere. *)
lemma st4x_set32_byte (st : W256.t Array25.t) (q : int) (v : W32.t) (k i b : int) :
  0 <= q < 200 => 0 <= k < 4 => 0 <= i < 25 => 0 <= b < 8 =>
  (st4x_get (Array25.init (WArray800.get256 (WArray800.set32_direct (WArray800.init256 (fun j => st.[j])) (4 * q) v))) k).[i] \bits8 b
  = if (q %/ 2) %% 4 = k /\ i = q %/ 8 /\ 4 * (q %% 2) <= b < 4 * (q %% 2) + 4
    then v \bits8 (b - 4 * (q %% 2))
    else (st4x_get st k).[i] \bits8 b.
proof.
move=> hq hk hi hb.                                                      (* a write, a lane, a word and a byte *)
rewrite !st4x_getiE //.                                                  (* lane k of word i, before and after *)
rewrite Array25.initiE //= !W256_bits64_bits8 //.                        (* byte 8k + b of 256-bit word i ... *)
rewrite WArray800.get256E W32u8.pack32bE 1:/# W32u8.Pack.initiE 1:/# /=. (* ... is byte 32 i + 8k + b of the state *)
rewrite WArray800.set32E WArray800.initiE 1:/# /=.                       (* inside the written 32 bits, or not *)
case: (4 * q <= 32 * i + (8 * k + b) < 4 * q + 4) => h.                  (* the written bytes? *)
+ rewrite ifT 1:/#.                                                      (* yes: byte b - 4 (q mod 2) of v *)
  by congr; smt().                                                       (* at the same position *)
rewrite ifF 1:/#.                                                        (* no: the old byte ... *)
rewrite WArray800.initiE 1:/# /=.                                        (* ... of the old state *)
by congr; smt().                                                         (* byte 8k + b of word i *)
qed.

(* Here we prove that t_len_x4 always terminates. *)
lemma t_len_x4_ll : islossless M.t_len_x4.
proof.
proc.                                                                                                      (* replace the procedure by its body *)
while (true) (4 - l).                                                                                      (* the output: l counts up to 4 lanes *)
+ move=> z.                                                                                                (* the variant before the step *)
  wp.                                                                                                      (* the lane counter *)
  while (true) (inc - k).                                                                                  (* the n/8 words of lane l *)
  + move=> z'.                                                                                             (* the variant before the step *)
    by auto; smt().                                                                                        (* one more word *)
  by auto; smt().                                                                                          (* the inner loop stops; one more lane *)
wp.                                                                                                        (* l <- 0 *)
call _keccakf1600_avx2x4_ll.                                                                               (* the last permutation terminates *)
while (true) (4 - l).                                                                                      (* the padding: l counts up to 4 lanes *)
+ move=> z.                                                                                                (* the variant before the step *)
  by auto; smt().                                                                                          (* one more lane *)
wp.                                                                                                        (* l <- 0 and c *)
while (true) (inc - k).                                                                                    (* the last, partial block: k counts its words *)
+ move=> z.                                                                                                (* the variant before the step *)
  wp.                                                                                                      (* the word counter *)
  while (true) (4 - l).                                                                                    (* the four lanes of word k *)
  + move=> z'.                                                                                             (* the variant before the step *)
    by auto; smt().                                                                                        (* one more lane *)
  by auto; smt().                                                                                          (* one more word *)
wp.                                                                                                        (* inc and k *)
while (true) (W64.to_uint (W64.of_int ((spx_len * spx_n - (136 - spx_n - 32)) %/ 136)) - W64.to_uint blk). (* the middle blocks: blk counts up to their number *)
+ move=> z.                                                                                                (* the variant before the step *)
  wp.                                                                                                      (* the offset and the block counter *)
  call _keccakf1600_avx2x4_ll.                                                                             (* the permutation terminates *)
  while (true) (inc - k).                                                                                  (* the 17 words of the block *)
  + move=> z'.                                                                                             (* the variant before the step *)
    wp.                                                                                                    (* the word counter *)
    while (true) (4 - l).                                                                                  (* the four lanes of word k *)
    + move=> z''.                                                                                          (* the variant before the step *)
      by auto; smt().                                                                                      (* one more lane *)
    by auto; smt().                                                                                        (* one more word *)
  by auto; smt(ult_variant).                                                                               (* one more block *)
wp.                                                                                                        (* off and blk *)
call _keccakf1600_avx2x4_ll.                                                                               (* the first permutation terminates *)
while (true) (inc - k).                                                                                    (* the message bytes of the first block *)
+ move=> z.                                                                                                (* the variant before the step *)
  wp.                                                                                                      (* the word counter *)
  while (true) (4 - l).                                                                                    (* the four lanes of word k *)
  + move=> z'.                                                                                             (* the variant before the step *)
    by auto; smt().                                                                                        (* one more lane *)
  by auto; smt().                                                                                          (* one more word *)
wp.                                                                                                        (* inc and k *)
while (true) (4 - l).                                                                                      (* the key pair addresses: one per lane *)
+ move=> z.                                                                                                (* the variant before the step *)
  by auto; smt().                                                                                          (* one more lane *)
wp.                                                                                                        (* l <- 0 *)
while (true) (4 - k).                                                                                      (* ADRS: four 64-bit words *)
+ move=> z.                                                                                                (* the variant before the step *)
  wp.                                                                                                      (* the word counter *)
  while (true) (4 - l).                                                                                    (* the four lanes of word k *)
  + move=> z'.                                                                                             (* the variant before the step *)
    by auto; smt().                                                                                        (* one more lane *)
  by auto; smt().                                                                                          (* one more word *)
wp.                                                                                                        (* k <- 0 *)
while (true) (inc - k).                                                                                    (* PK.seed: n/8 words *)
+ move=> z.                                                                                                (* the variant before the step *)
  wp.                                                                                                      (* the word counter *)
  while (true) (4 - l).                                                                                    (* the four lanes of word k *)
  + move=> z'.                                                                                             (* the variant before the step *)
    by auto; smt().                                                                                        (* one more lane *)
  by auto; smt().                                                                                          (* one more word *)
wp.                                                                                                        (* inc and k *)
while (true) (25 - k).                                                                                     (* the zero state: 25 words *)
+ move=> z.                                                                                                (* the variant before the step *)
  by auto; smt().                                                                                          (* one more word *)
by auto; smt(W64.ultE).                                                                                    (* every loop stops *)
qed.
end HashShakeT.
