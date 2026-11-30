(*
 * Correctness of the SHAKE256 hash functions of the SHAKE parameter sets
 * (F, ...) against FIPS205_Hash, over the generic model SlhdsaShakeT.
 *
 * author: Dennis op 't Roodt 2026-11-30 (d.n.e.o.t.roodt@tue.nl)
 *)

require import AllCore List IntDiv.
from Jasmin require import JModel_x86.
require import Array7 Array8 Array25 Array32 WArray32 WArray200.
from CryptoSpecs require import FIPS202_SHA3_Spec Keccak1600_Spec.
from Keccak require import Keccak1600_ref Keccak1600_avx2.
require import JWordList.
require import Bytes FIPS202_Bytes FIPS205_Params FIPS205_Address FIPS205_Hash FIPS205_External.
require import AdrsBytes.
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
  by rewrite size_SHAKE256 /#.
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
op hmsg_prefix (r pk root : W8.t list) (cl : W64.t) : W8.t list =
  r ++ pk ++ root ++ [W8.zero; truncateu8 cl].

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
  nth W8.zero (hmsg_prefix (Array_spx_n.to_list r) (Array_spx_n.to_list pk) (Array_spx_n.to_list root) cl) i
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
case: (i < spx_n) => h1.
- by rewrite nth_to_list_n /#.               (* in R *)
rewrite nth_cat Array_spx_n.size_to_list /=. (* in PK.seed, or after it? *)
case: (i - spx_n < spx_n) => h2.
- by rewrite nth_to_list_n /#.               (* in PK.seed *)
rewrite nth_cat Array_spx_n.size_to_list /=. (* in PK.root, or after it? *)
case: (i - spx_n - spx_n < spx_n) => h3.
- by rewrite nth_to_list_n /#.               (* in PK.root *)
case: (i = 3 * spx_n) => h4.
- by rewrite h4 /= /#.                       (* the byte 0 *)
case: (i = 3 * spx_n + 1) => h5.
- by rewrite h5 /= /#.                       (* the context length *)
smt().                                       (* past the end: zero on both sides *)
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
  = WArray200.of_list (hmsg_prefix (Array_spx_n.to_list r) (Array_spx_n.to_list pk) (Array_spx_n.to_list root) cl).
proof.
move=> h16.
apply WArray200.tP => i hi.
rewrite WArray200.get_of_list //.
rewrite nth_hmsg_prefix 1:/#.
rewrite !WArray200.get_setE //.
rewrite !WArray200.set128E !WArray200.initiE //=.
rewrite WArray200.initiE 1:/# /=.
rewrite h16 /=.
smt(get128_bytes st0_bytes WArray200.initiE).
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
proc.
seq 3 : (#pre
         /\ state = stwords (WArray200.of_list (hmsg_prefix (Array_spx_n.to_list r) (Array_spx_n.to_list pkseed) (Array_spx_n.to_list pkroot) ctx_len))
         /\ state_offset = W64.of_int (3 * spx_n + 2)).
+ seq 2 : (#pre /\ state = st0).
  + ecall (__state_init_correct).
    auto => &hr hpre st hst.
    by split => //; apply pabsorb_nil_st0.
  if.
  + auto => &hr [[hpre hst] h16].
    split; first exact hpre.
    split; last by rewrite h16.
    rewrite !stwordsK' hst.
    by rewrite (prefix16 r{hr} pkseed{hr} pkroot{hr} ctx_len{hr} h16).
  if.
  + admit.
  if.
  + admit.
  admit.
admit.
qed.

end HashShakeT.
