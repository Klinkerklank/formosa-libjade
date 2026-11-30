(*
 * Correctness of the SHAKE256 hash functions of the SHAKE parameter sets
 * (F, ...) against FIPS205_Hash, over the generic model SlhdsaShakeT.
 *
 * author: Dennis op 't Roodt 2026-11-30 (d.n.e.o.t.roodt@tue.nl)
 *)

require import AllCore List IntDiv.
from Jasmin require import JModel_x86.
require import Array7 Array8 Array32 WArray32.
from CryptoSpecs require import FIPS202_SHA3_Spec Keccak1600_Spec.
from Keccak require import Keccak1600_avx2.
require import Bytes FIPS202_Bytes FIPS205_Params FIPS205_Address FIPS205_Hash.
require import AdrsBytes.
require SlhdsaShakeT AdrsShakeT KeccakShakeT.

abstract theory HashShakeT.

clone import SlhdsaShakeT.SlhdsaShakeT as R.
clone import AdrsShakeT.AdrsShakeT as AS with theory R <- R.
clone import KeccakShakeT.KeccakShakeT as KS with theory R <- R.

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
have hn := spx_n_bounds.                                                                                  (* n is 16, 24 or 32 *)
split.                                                                                                    (* the ADRS absorb continues at offset n ... *)
+ split => //.                                                                                            (* ... and from the state st1 *)
  by rewrite Array_spx_n.size_to_list; smt(modz_small).                                                   (* n mod 136 = n *)
move=> hpre2 [st2 a2] /= [h2 ha2].                                                                        (* after ADRS: state st2 *)
split.                                                                                                    (* the M1 absorb continues at offset n + 32 ... *)
+ split => //.                                                                                            (* ... and from the state st2 *)
  by rewrite size_cat Array_spx_n.size_to_list Array32.size_to_list; smt(modz_small).                     (* (n + 32) mod 136 = n + 32 *)
move=> hpre3 [st3 a3] /= h3.                                                                              (* after M1: the finished state st3 *)
rewrite /absorb_spec_avx2 in h3.                                                                          (* st3 is the absorbed sponge state, in AVX2 layout *)
split.                                                                                                    (* the squeeze expects a well-formed AVX2 state: *)
+ by rewrite h3 stavx2INV_from_st25.                                                                      (* the layout of a sponge state is *)
move=> hinv [st4 out4] /= [hst4 ->].                                                                      (* the squeezed output *)
rewrite h3 stavx2_from_st25K.                                                                             (* back to the sponge state: ABSORB1600 of the input *)
rewrite shake_squeeze.                                                                                    (* squeezing it gives SHAKE256 of the input *)
rewrite Array_spx_n.of_listK.                                                                             (* the output array holds those bytes ... *)
+ by rewrite size_SHAKE256 /#.                                                                            (* ... as there are n of them *)
rewrite hadrsb.                                                                                           (* the ADRS bytes are adrs_bytes _a *)
rewrite /F p_shake /=.                                                                                    (* the spec's F, in its SHAKE case *)
rewrite -/spx_n.                                                                                          (* p.`n is n *)
by rewrite shake256E.                                                                                     (* FIPS205's shake256 is FIPS 202's SHAKE256 *)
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
have hn := spx_n_bounds.                                                                                     (* n is 16, 24 or 32 *)
split.                                                                                                       (* the ADRS absorb continues at offset n ... *)
+ split => //.                                                                                               (* ... and from the state st1 *)
  by rewrite Array_spx_n.size_to_list; smt(modz_small).                                                      (* n mod 136 = n *)
move=> hpre2 [st2 a2] /= [h2 ha2].                                                                           (* after ADRS: state st2 *)
split.                                                                                                       (* the SK.seed absorb continues at offset n + 32 ... *)
+ split => //.                                                                                               (* ... and from the state st2 *)
  by rewrite size_cat Array_spx_n.size_to_list Array32.size_to_list; smt(modz_small).                        (* (n + 32) mod 136 = n + 32 *)
move=> hpre3 [st3 a3] /= h3.                                                                                 (* after SK.seed: the finished state st3 *)
rewrite /absorb_spec_avx2 in h3.                                                                             (* st3 is the absorbed sponge state, in AVX2 layout *)
split.                                                                                                       (* the squeeze expects a well-formed AVX2 state: *)
+ by rewrite h3 stavx2INV_from_st25.                                                                         (* the layout of a sponge state is *)
move=> hinv [st4 out4] /= [hst4 ->].                                                                         (* the squeezed output *)
rewrite h3 stavx2_from_st25K.                                                                                (* back to the sponge state: ABSORB1600 of the input *)
rewrite shake_squeeze.                                                                                       (* squeezing it gives SHAKE256 of the input *)
rewrite Array_spx_n.of_listK.                                                                                (* the output array holds those bytes ... *)
+ by rewrite size_SHAKE256 /#.                                                                               (* ... as there are n of them *)
rewrite hadrsb.                                                                                              (* the ADRS bytes are adrs_bytes _a *)
rewrite /PRF p_shake /=.                                                                                     (* the spec's PRF, in its SHAKE case *)
rewrite -/spx_n.                                                                                             (* p.`n is n *)
by rewrite shake256E.                                                                                        (* FIPS205's shake256 is FIPS 202's SHAKE256 *)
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
have hn := spx_n_bounds.                                                                                                             (* n is 16, 24 or 32 *)
split.                                                                                                                               (* the ADRS absorb continues at offset n ... *)
+ split => //.                                                                                                                       (* ... and from the state st1 *)
  by rewrite Array_spx_n.size_to_list; smt(modz_small).                                                                              (* n mod 136 = n *)
move=> hpre2 [st2 a2] /= [h2 ha2].                                                                                                   (* after ADRS: state st2 *)
split.                                                                                                                               (* the in1 absorb continues at offset n + 32 ... *)
+ split => //.                                                                                                                       (* ... and from the state st2 *)
  by rewrite size_cat Array_spx_n.size_to_list Array32.size_to_list; smt(modz_small).                                                (* (n + 32) mod 136 = n + 32 *)
move=> hpre3 [st3 a3] /= [h3 ha3].                                                                                                   (* after in1: state st3 *)
split.                                                                                                                               (* the in2 absorb continues at offset 2n + 32 ... *)
+ split => //.                                                                                                                       (* ... and from the state st3 *)
  by rewrite !size_cat !Array_spx_n.size_to_list Array32.size_to_list; smt(modz_small).                                              (* (2n + 32) mod 136 = 2n + 32 *)
move=> hpre4 [st4 a4] /= h4.                                                                                                         (* after in2: the finished state st4 *)
rewrite /absorb_spec_avx2 in h4.                                                                                                     (* st4 is the absorbed sponge state, in AVX2 layout *)
split.                                                                                                                               (* the squeeze expects a well-formed AVX2 state: *)
+ by rewrite h4 stavx2INV_from_st25.                                                                                                 (* the layout of a sponge state is *)
move=> hinv [st5 out5] /= [hst5 ->].                                                                                                 (* the squeezed output *)
rewrite h4 stavx2_from_st25K.                                                                                                        (* back to the sponge state: ABSORB1600 of the input *)
rewrite shake_squeeze.                                                                                                               (* squeezing it gives SHAKE256 of the input *)
rewrite Array_spx_n.of_listK.                                                                                                        (* the output array holds those bytes ... *)
+ by rewrite size_SHAKE256 /#.                                                                                                       (* ... as there are n of them *)
rewrite hadrsb.                                                                                                                      (* the ADRS bytes are adrs_bytes _a *)
rewrite /H p_shake /=.                                                                                                               (* the spec's H, in its SHAKE case *)
rewrite -/spx_n.                                                                                                                     (* p.`n is n *)
rewrite shake256E.                                                                                                                   (* FIPS205's shake256 is FIPS 202's SHAKE256 *)
by rewrite !catA.                                                                                                                    (* the same bytes, grouped the same way *)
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
have hn := spx_n_bounds.                                                                                        (* n is 16, 24 or 32 *)
split.                                                                                                          (* the ADRS absorb continues at offset n ... *)
+ split => //.                                                                                                  (* ... and from the state st1 *)
  by rewrite Array_spx_n.size_to_list; smt(modz_small).                                                         (* n mod 136 = n *)
move=> hpre2 [st2 a2] /= [h2 ha2].                                                                              (* after ADRS: state st2 *)
split.                                                                                                          (* the chain values' absorb continues at offset n + 32 ... *)
+ split => //.                                                                                                  (* ... and from the state st2 *)
  by rewrite size_cat Array_spx_n.size_to_list Array32.size_to_list; smt(modz_small).                           (* (n + 32) mod 136 = n + 32 *)
move=> hpre3 [st3 a3] /= h3.                                                                                    (* after the chain values: the finished state st3 *)
rewrite /absorb_spec_avx2 in h3.                                                                                (* st3 is the absorbed sponge state, in AVX2 layout *)
split.                                                                                                          (* the squeeze expects a well-formed AVX2 state: *)
+ by rewrite h3 stavx2INV_from_st25.                                                                            (* the layout of a sponge state is *)
move=> hinv [st4 out4] /= [hst4 ->].                                                                            (* the squeezed output *)
rewrite h3 stavx2_from_st25K.                                                                                   (* back to the sponge state: ABSORB1600 of the input *)
rewrite shake_squeeze.                                                                                          (* squeezing it gives SHAKE256 of the input *)
rewrite Array_spx_n.of_listK.                                                                                   (* the output array holds those bytes ... *)
+ by rewrite size_SHAKE256 /#.                                                                                  (* ... as there are n of them *)
rewrite hadrsb.                                                                                                 (* the ADRS bytes are adrs_bytes _a *)
rewrite /T_l p_shake /=.                                                                                        (* the spec's T_l, in its SHAKE case *)
rewrite -/spx_n.                                                                                                (* p.`n is n *)
by rewrite shake256E.                                                                                           (* FIPS205's shake256 is FIPS 202's SHAKE256 *)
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
have hn := spx_n_bounds.                                                                                     (* n is 16, 24 or 32 *)
split.                                                                                                       (* the ADRS absorb continues at offset n ... *)
+ split => //.                                                                                               (* ... and from the state st1 *)
  by rewrite Array_spx_n.size_to_list; smt(modz_small).                                                      (* n mod 136 = n *)
move=> hpre2 [st2 a2] /= [h2 ha2].                                                                           (* after ADRS: state st2 *)
split.                                                                                                       (* the roots' absorb continues at offset n + 32 ... *)
+ split => //.                                                                                               (* ... and from the state st2 *)
  by rewrite size_cat Array_spx_n.size_to_list Array32.size_to_list; smt(modz_small).                        (* (n + 32) mod 136 = n + 32 *)
move=> hpre3 [st3 a3] /= h3.                                                                                 (* after the roots: the finished state st3 *)
rewrite /absorb_spec_avx2 in h3.                                                                             (* st3 is the absorbed sponge state, in AVX2 layout *)
split.                                                                                                       (* the squeeze expects a well-formed AVX2 state: *)
+ by rewrite h3 stavx2INV_from_st25.                                                                         (* the layout of a sponge state is *)
move=> hinv [st4 out4] /= [hst4 ->].                                                                         (* the squeezed output *)
rewrite h3 stavx2_from_st25K.                                                                                (* back to the sponge state: ABSORB1600 of the input *)
rewrite shake_squeeze.                                                                                       (* squeezing it gives SHAKE256 of the input *)
rewrite Array_spx_n.of_listK.                                                                                (* the output array holds those bytes ... *)
+ by rewrite size_SHAKE256 /#.                                                                               (* ... as there are n of them *)
rewrite hadrsb.                                                                                              (* the ADRS bytes are adrs_bytes _a *)
rewrite /T_l p_shake /=.                                                                                     (* the spec's T_l, in its SHAKE case *)
rewrite -/spx_n.                                                                                             (* p.`n is n *)
by rewrite shake256E.                                                                                        (* FIPS205's shake256 is FIPS 202's SHAKE256 *)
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

end HashShakeT.
