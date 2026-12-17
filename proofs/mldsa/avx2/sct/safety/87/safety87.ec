(* Safety of the ML-DSA-87 AVX2 implementation: every procedure of the
   safety model meets its contract (`<f>_spec`), i.e. the trace of the
   safety checks of a run from initialised inputs is valid and the outputs
   are initialised.

   The products by the challenge depend on its values: the positions of its
   tau non-zero coefficients index the doubled polynomials, and their writes
   need exactly tau of them. The contracts cannot state these facts, so the
   lemmas of polynomial____challenge_positions, of the two sparse products
   and of their four callers are their contracts with a precondition added
   (cnz, pos_ok); __sign_internal establishes it from the count of non-zero
   coefficients of the sampled challenge (sample____challenge_cnz).

   The Keccak procedures called by ML-DSA are those of the fips202
   implementation: each one meets its contract by the safety proof of that
   implementation, transferred by an equivalence (sim) between the two
   models; the wrappers are proved from them. KECCAK_PERMUTATION selects the
   reference permutation, so the AVX2 branch of the wrappers is not compiled
   and is discarded (__KECCAK_F_permutation).

   Most scripts are generated: after unrolling the constant-bound loops and
   discharging the callees by their lemmas, the initialisation witnesses are
   closed terms and the goals reduce by the hints of ByteArrayInit; the
   few loops with symbolic bounds or data-dependent conditions keep an
   invariant and hand-written word arithmetic. *)
require import AllCore IntDiv CoreMap List Distr.
from Jasmin require import JModel_x86 Jcheck JSafety.
from JazzEC require import Jmldsa87_safety.
require import ByteArrayInit.
require import JWordExtra JModelExtra ChallengeSafety.

from JazzEC require import BArray2 BArray8 BArray16 BArray32 BArray40 BArray64 BArray66 BArray83
  BArray96 BArray128 BArray136 BArray160 BArray168 BArray192 BArray200 BArray224 BArray256
  BArray272 BArray320 BArray416 BArray512 BArray640 BArray672 BArray680 BArray768
  BArray800 BArray848 BArray1024 BArray2048 BArray2560 BArray2592 BArray3328 BArray4480
  BArray4627 BArray4896 BArray7168 BArray8192 BArray57344.
from JazzEC require import SBArray128_32 SBArray128_64 SBArray224_200 SBArray272_136 SBArray672_96
  SBArray680_136 SBArray680_640 SBArray768_96 SBArray848_168 SBArray1024_128
  SBArray2560_320 SBArray2592_32 SBArray2592_2560 SBArray3328_416 SBArray4480_640
  SBArray4627_64 SBArray4627_83 SBArray4627_4480 SBArray4896_32 SBArray4896_64
  SBArray4896_672 SBArray4896_768 SBArray4896_3328 SBArray7168_1024 SBArray8192_1024
  SBArray57344_1024 SBArray57344_7168.
from JazzEC require import BArray244 BArray16384 SBArray16384_2048.
clone ByteArrayInit as BI244 with theory A <- BArray244.
clone ByteArrayInit as BI16384 with theory A <- BArray16384.
clone SubByteArrayInit as SBI16384_2048 with theory SB <- SBArray16384_2048.
clone ByteArrayInit as BI2 with theory A <- BArray2.
clone ByteArrayInit as BI8 with theory A <- BArray8.
clone ByteArrayInit as BI16 with theory A <- BArray16.
clone ByteArrayInit as BI32 with theory A <- BArray32.
clone ByteArrayInit as BI40 with theory A <- BArray40.
clone ByteArrayInit as BI64 with theory A <- BArray64.
clone ByteArrayInit as BI66 with theory A <- BArray66.
clone ByteArrayInit as BI83 with theory A <- BArray83.
clone ByteArrayInit as BI96 with theory A <- BArray96.
clone ByteArrayInit as BI128 with theory A <- BArray128.
clone ByteArrayInit as BI136 with theory A <- BArray136.
clone ByteArrayInit as BI160 with theory A <- BArray160.
clone ByteArrayInit as BI168 with theory A <- BArray168.
clone ByteArrayInit as BI192 with theory A <- BArray192.
clone ByteArrayInit as BI200 with theory A <- BArray200.
clone ByteArrayInit as BI224 with theory A <- BArray224.
clone ByteArrayInit as BI256 with theory A <- BArray256.
clone ByteArrayInit as BI272 with theory A <- BArray272.
clone ByteArrayInit as BI320 with theory A <- BArray320.
clone ByteArrayInit as BI416 with theory A <- BArray416.
clone ByteArrayInit as BI512 with theory A <- BArray512.
clone ByteArrayInit as BI640 with theory A <- BArray640.
clone ByteArrayInit as BI672 with theory A <- BArray672.
clone ByteArrayInit as BI680 with theory A <- BArray680.
clone ByteArrayInit as BI768 with theory A <- BArray768.
clone ByteArrayInit as BI800 with theory A <- BArray800.
clone ByteArrayInit as BI848 with theory A <- BArray848.
clone ByteArrayInit as BI1024 with theory A <- BArray1024.
clone ByteArrayInit as BI2048 with theory A <- BArray2048.
clone ByteArrayInit as BI2560 with theory A <- BArray2560.
clone ByteArrayInit as BI2592 with theory A <- BArray2592.
clone ByteArrayInit as BI3328 with theory A <- BArray3328.
clone ByteArrayInit as BI4480 with theory A <- BArray4480.
clone ByteArrayInit as BI4627 with theory A <- BArray4627.
clone ByteArrayInit as BI4896 with theory A <- BArray4896.
clone ByteArrayInit as BI7168 with theory A <- BArray7168.
clone ByteArrayInit as BI8192 with theory A <- BArray8192.
clone ByteArrayInit as BI57344 with theory A <- BArray57344.
clone SubByteArrayInit as SBI128_32 with theory SB <- SBArray128_32.
clone SubByteArrayInit as SBI128_64 with theory SB <- SBArray128_64.
clone SubByteArrayInit as SBI224_200 with theory SB <- SBArray224_200.
clone SubByteArrayInit as SBI272_136 with theory SB <- SBArray272_136.
clone SubByteArrayInit as SBI672_96 with theory SB <- SBArray672_96.
clone SubByteArrayInit as SBI680_136 with theory SB <- SBArray680_136.
clone SubByteArrayInit as SBI680_640 with theory SB <- SBArray680_640.
clone SubByteArrayInit as SBI768_96 with theory SB <- SBArray768_96.
clone SubByteArrayInit as SBI848_168 with theory SB <- SBArray848_168.
clone SubByteArrayInit as SBI1024_128 with theory SB <- SBArray1024_128.
clone SubByteArrayInit as SBI2560_320 with theory SB <- SBArray2560_320.
clone SubByteArrayInit as SBI2592_32 with theory SB <- SBArray2592_32.
clone SubByteArrayInit as SBI2592_2560 with theory SB <- SBArray2592_2560.
clone SubByteArrayInit as SBI3328_416 with theory SB <- SBArray3328_416.
clone SubByteArrayInit as SBI4480_640 with theory SB <- SBArray4480_640.
clone SubByteArrayInit as SBI4627_64 with theory SB <- SBArray4627_64.
clone SubByteArrayInit as SBI4627_83 with theory SB <- SBArray4627_83.
clone SubByteArrayInit as SBI4627_4480 with theory SB <- SBArray4627_4480.
clone SubByteArrayInit as SBI4896_32 with theory SB <- SBArray4896_32.
clone SubByteArrayInit as SBI4896_64 with theory SB <- SBArray4896_64.
clone SubByteArrayInit as SBI4896_672 with theory SB <- SBArray4896_672.
clone SubByteArrayInit as SBI4896_768 with theory SB <- SBArray4896_768.
clone SubByteArrayInit as SBI4896_3328 with theory SB <- SBArray4896_3328.
clone SubByteArrayInit as SBI7168_1024 with theory SB <- SBArray7168_1024.
clone SubByteArrayInit as SBI8192_1024 with theory SB <- SBArray8192_1024.
clone SubByteArrayInit as SBI57344_1024 with theory SB <- SBArray57344_1024.
clone SubByteArrayInit as SBI57344_7168 with theory SB <- SBArray57344_7168.

(* ---- the Keccak procedures, from the safety proofs of fips202 ---- *)
from JazzEC require Keccak1600_Jazz_safety.
require Keccak1600_common_safety Keccakf1600_safety Keccak1600_safety
  Keccak1600_avx2_safety Keccakf1600x4_safety Keccak1600x4_safety.
from JazzEC require import BArray2 BArray32 BArray64 BArray66 BArray128 BArray136 BArray168
  BArray1024 BArray2592.
clone Keccak1600_safety.KeccakArrayRefSafety as KR64
  with op _ASIZE <- 64, theory A <- BArray64 proof _ASIZE_ge0 by done, _ASIZE_u64 by done.
clone Keccak1600_safety.KeccakArrayRefSafety as KR1024
  with op _ASIZE <- 1024, theory A <- BArray1024 proof _ASIZE_ge0 by done, _ASIZE_u64 by done.
clone Keccak1600_safety.KeccakArrayRefSafety as KR66
  with op _ASIZE <- 66, theory A <- BArray66 proof _ASIZE_ge0 by done, _ASIZE_u64 by done.
clone Keccak1600_safety.KeccakUpdstateRefSafety as KU64
  with op _ASIZE <- 64, theory A <- BArray64 proof _ASIZE_ge0 by done, _ASIZE_u64 by done.
clone Keccak1600_safety.KeccakArrayRefSafety as KR32
  with op _ASIZE <- 32, theory A <- BArray32 proof _ASIZE_ge0 by done, _ASIZE_u64 by done.
clone Keccak1600_safety.KeccakArrayRefSafety as KR2
  with op _ASIZE <- 2, theory A <- BArray2 proof _ASIZE_ge0 by done, _ASIZE_u64 by done.
clone Keccak1600_safety.KeccakArrayRefSafety as KR128
  with op _ASIZE <- 128, theory A <- BArray128 proof _ASIZE_ge0 by done, _ASIZE_u64 by done.
clone Keccak1600_safety.KeccakArrayRefSafety as KR2592
  with op _ASIZE <- 2592, theory A <- BArray2592 proof _ASIZE_ge0 by done, _ASIZE_u64 by done.
clone Keccak1600x4_safety.KeccakArrayAvx2x4Safety as KX432
  with op _ASIZE <- 32, theory A <- BArray32 proof _ASIZE_ge0 by done, _ASIZE_u64 by done.
clone Keccak1600x4_safety.KeccakArrayAvx2x4Safety as KX42
  with op _ASIZE <- 2, theory A <- BArray2 proof _ASIZE_ge0 by done, _ASIZE_u64 by done.
clone Keccak1600x4_safety.KeccakArrayAvx2x4Safety as KX4168
  with op _ASIZE <- 168, theory A <- BArray168 proof _ASIZE_ge0 by done, _ASIZE_u64 by done.
clone Keccak1600x4_safety.KeccakArrayAvx2x4Safety as KX464
  with op _ASIZE <- 64, theory A <- BArray64 proof _ASIZE_ge0 by done, _ASIZE_u64 by done.
clone Keccak1600_safety.KeccakArrayRefSafety as KR136
  with op _ASIZE <- 136, theory A <- BArray136 proof _ASIZE_ge0 by done, _ASIZE_u64 by done.
clone Keccak1600x4_safety.KeccakArrayAvx2x4Safety as KX4136
  with op _ASIZE <- 136, theory A <- BArray136 proof _ASIZE_ge0 by done, _ASIZE_u64 by done.

lemma __KECCAK_F_proof _pERMUTATION :
  __KECCAK_F_spec _pERMUTATION.
proof.
have h := Keccak1600_common_safety.__KECCAK_F_proof _pERMUTATION.
have e : equiv [Jmldsa87_safety.M.__KECCAK_F ~ Keccak1600_Jazz_safety.M.__KECCAK_F :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /__KECCAK_F_spec; rewrite /Keccak1600_Jazz_safety.__KECCAK_F_spec in h.
by conseq e h => /> /#.
qed.

lemma __state_init_proof _st _b_st :
  __state_init_spec _st _b_st.
proof.
have h := Keccak1600_safety.__state_init_proof _st _b_st.
have e : equiv [Jmldsa87_safety.M.__state_init ~ Keccak1600_Jazz_safety.M.__state_init :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /__state_init_spec; rewrite /Keccak1600_Jazz_safety.__state_init_spec in h.
by conseq e h => /> /#.
qed.

lemma a64____absorb_proof _st _b_st _aT _buf _b_buf __TRAILB __RATE8 :
  a64____absorb_spec _st _b_st _aT _buf _b_buf __TRAILB __RATE8.
proof.
have h := KR64.__absorb_proof _st _b_st _aT _buf _b_buf __TRAILB __RATE8.
have e : equiv [Jmldsa87_safety.M.a64____absorb ~ KR64.MM.__absorb :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /a64____absorb_spec; rewrite /KR64.__absorb_spec in h.
by conseq e h => /> /#.
qed.

lemma a_ENCODED_COMMITMENT____absorb_proof _st _b_st _aT _buf _b_buf __TRAILB __RATE8 :
  a_ENCODED_COMMITMENT____absorb_spec _st _b_st _aT _buf _b_buf __TRAILB __RATE8.
proof.
have h := KR1024.__absorb_proof _st _b_st _aT _buf _b_buf __TRAILB __RATE8.
have e : equiv [Jmldsa87_safety.M.a_ENCODED_COMMITMENT____absorb ~ KR1024.MM.__absorb :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /a_ENCODED_COMMITMENT____absorb_spec; rewrite /KR1024.__absorb_spec in h.
by conseq e h => /> /#.
qed.

lemma a_COMMITMENT_HASH____squeeze_proof _st _b_st _buf _b_buf __RATE8 :
  a_COMMITMENT_HASH____squeeze_spec _st _b_st _buf _b_buf __RATE8.
proof.
have h := KR64.__squeeze_proof _st _b_st _buf _b_buf __RATE8.
have e : equiv [Jmldsa87_safety.M.a_COMMITMENT_HASH____squeeze ~ KR64.MM.__squeeze :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /a_COMMITMENT_HASH____squeeze_spec; rewrite /KR64.__squeeze_spec in h.
by conseq e h => /> /#.
qed.

lemma a66____absorb_proof _st _b_st _aT _buf _b_buf __TRAILB __RATE8 :
  a66____absorb_spec _st _b_st _aT _buf _b_buf __TRAILB __RATE8.
proof.
have h := KR66.__absorb_proof _st _b_st _aT _buf _b_buf __TRAILB __RATE8.
have e : equiv [Jmldsa87_safety.M.a66____absorb ~ KR66.MM.__absorb :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /a66____absorb_spec; rewrite /KR66.__absorb_spec in h.
by conseq e h => /> /#.
qed.

lemma _absorb_m_state_proof _st _b_st _r8 _at _buf _len :
  _absorb_m_state_spec _st _b_st _r8 _at _buf _len.
proof.
have h := Keccak1600_safety._absorb_m_state_proof _st _b_st _r8 _at _buf _len.
have e : equiv [Jmldsa87_safety.M._absorb_m_state ~ Keccak1600_Jazz_safety.M._absorb_m_state :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /_absorb_m_state_spec; rewrite /Keccak1600_Jazz_safety._absorb_m_state_spec in h.
by conseq e h => /> /#.
qed.

lemma _finish_state_proof _st _b_st _r8 _at _trailb :
  _finish_state_spec _st _b_st _r8 _at _trailb.
proof.
have h := Keccak1600_safety._finish_state_proof _st _b_st _r8 _at _trailb.
have e : equiv [Jmldsa87_safety.M._finish_state ~ Keccak1600_Jazz_safety.M._finish_state :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /_finish_state_spec; rewrite /Keccak1600_Jazz_safety._finish_state_spec in h.
by conseq e h => /> /#.
qed.

lemma a64___squeeze_state_proof _st _b_st _r8 _at _buf _b_buf _len :
  a64___squeeze_state_spec _st _b_st _r8 _at _buf _b_buf _len.
proof.
have h := KU64._squeeze_state_proof _st _b_st _r8 _at _buf _b_buf _len.
have e : equiv [Jmldsa87_safety.M.a64___squeeze_state ~ KU64.MM._squeeze_state :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /a64___squeeze_state_spec; rewrite /KU64._squeeze_state_spec in h.
by conseq e h => /> /#.
qed.

lemma a32____absorb_proof _st _b_st _aT _buf _b_buf __TRAILB __RATE8 :
  a32____absorb_spec _st _b_st _aT _buf _b_buf __TRAILB __RATE8.
proof.
have h := KR32.__absorb_proof _st _b_st _aT _buf _b_buf __TRAILB __RATE8.
have e : equiv [Jmldsa87_safety.M.a32____absorb ~ KR32.MM.__absorb :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /a32____absorb_spec; rewrite /KR32.__absorb_spec in h.
by conseq e h => /> /#.
qed.

lemma a2____absorb_proof _st _b_st _aT _buf _b_buf __TRAILB __RATE8 :
  a2____absorb_spec _st _b_st _aT _buf _b_buf __TRAILB __RATE8.
proof.
have h := KR2.__absorb_proof _st _b_st _aT _buf _b_buf __TRAILB __RATE8.
have e : equiv [Jmldsa87_safety.M.a2____absorb ~ KR2.MM.__absorb :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /a2____absorb_spec; rewrite /KR2.__absorb_spec in h.
by conseq e h => /> /#.
qed.

lemma a128____squeeze_proof _st _b_st _buf _b_buf __RATE8 :
  a128____squeeze_spec _st _b_st _buf _b_buf __RATE8.
proof.
have h := KR128.__squeeze_proof _st _b_st _buf _b_buf __RATE8.
have e : equiv [Jmldsa87_safety.M.a128____squeeze ~ KR128.MM.__squeeze :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /a128____squeeze_spec; rewrite /KR128.__squeeze_spec in h.
by conseq e h => /> /#.
qed.

lemma a128____absorb_proof _st _b_st _aT _buf _b_buf __TRAILB __RATE8 :
  a128____absorb_spec _st _b_st _aT _buf _b_buf __TRAILB __RATE8.
proof.
have h := KR128.__absorb_proof _st _b_st _aT _buf _b_buf __TRAILB __RATE8.
have e : equiv [Jmldsa87_safety.M.a128____absorb ~ KR128.MM.__absorb :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /a128____absorb_spec; rewrite /KR128.__absorb_spec in h.
by conseq e h => /> /#.
qed.

lemma a64____squeeze_proof _st _b_st _buf _b_buf __RATE8 :
  a64____squeeze_spec _st _b_st _buf _b_buf __RATE8.
proof.
have h := KR64.__squeeze_proof _st _b_st _buf _b_buf __RATE8.
have e : equiv [Jmldsa87_safety.M.a64____squeeze ~ KR64.MM.__squeeze :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /a64____squeeze_spec; rewrite /KR64.__squeeze_spec in h.
by conseq e h => /> /#.
qed.

lemma a_VERIFICATION_KEY____absorb_proof _st _b_st _aT _buf _b_buf __TRAILB __RATE8 :
  a_VERIFICATION_KEY____absorb_spec _st _b_st _aT _buf _b_buf __TRAILB __RATE8.
proof.
have h := KR2592.__absorb_proof _st _b_st _aT _buf _b_buf __TRAILB __RATE8.
have e : equiv [Jmldsa87_safety.M.a_VERIFICATION_KEY____absorb ~ KR2592.MM.__absorb :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /a_VERIFICATION_KEY____absorb_spec; rewrite /KR2592.__absorb_spec in h.
by conseq e h => /> /#.
qed.

lemma __state_init_avx2x4_proof _st _b_st :
  __state_init_avx2x4_spec _st _b_st.
proof.
have h := Keccakf1600x4_safety.__state_init_avx2x4_proof _st _b_st.
have e : equiv [Jmldsa87_safety.M.__state_init_avx2x4
  ~ Keccak1600_Jazz_safety.M.__state_init_avx2x4 :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /__state_init_avx2x4_spec; rewrite /Keccak1600_Jazz_safety.__state_init_avx2x4_spec in h.
by conseq e h => /> /#.
qed.

lemma a32____absorb_bcast_avx2x4_proof _st _b_st _aT _buf _b_buf __TRAILB __RATE8 :
  a32____absorb_bcast_avx2x4_spec _st _b_st _aT _buf _b_buf __TRAILB __RATE8.
proof.
have h := KX432.__absorb_bcast_avx2x4_proof _st _b_st _aT _buf _b_buf __TRAILB __RATE8.
have e : equiv [Jmldsa87_safety.M.a32____absorb_bcast_avx2x4 ~ KX432.MM.__absorb_bcast_avx2x4 :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /a32____absorb_bcast_avx2x4_spec; rewrite /KX432.__absorb_bcast_avx2x4_spec in h.
by conseq e h => /> /#.
qed.

lemma a2____absorb_avx2x4_proof _st _b_st _aT _buf0 _b_buf0 _buf1 _b_buf1 _buf2 _b_buf2 _buf3
    _b_buf3 __TRAILB __RATE8 :
  a2____absorb_avx2x4_spec _st _b_st _aT _buf0 _b_buf0 _buf1 _b_buf1 _buf2 _b_buf2 _buf3 _b_buf3
    __TRAILB __RATE8.
proof.
have h := KX42.__absorb_avx2x4_proof _st _b_st _aT _buf0 _b_buf0 _buf1 _b_buf1 _buf2 _b_buf2 _buf3
  _b_buf3 __TRAILB __RATE8.
have e : equiv [Jmldsa87_safety.M.a2____absorb_avx2x4 ~ KX42.MM.__absorb_avx2x4 :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /a2____absorb_avx2x4_spec; rewrite /KX42.__absorb_avx2x4_spec in h.
by conseq e h => /> /#.
qed.

lemma _keccakf1600_avx2x4_proof _a _b_a :
  _keccakf1600_avx2x4_spec _a _b_a.
proof.
have h := Keccakf1600x4_safety._keccakf1600_avx2x4_proof _a _b_a.
have e : equiv [Jmldsa87_safety.M._keccakf1600_avx2x4
  ~ Keccak1600_Jazz_safety.M._keccakf1600_avx2x4 :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /_keccakf1600_avx2x4_spec; rewrite /Keccak1600_Jazz_safety._keccakf1600_avx2x4_spec in h.
by conseq e h => /> /#.
qed.

lemma a168____dumpstate_avx2x4_proof _buf0 _b_buf0 _buf1 _b_buf1 _buf2 _b_buf2 _buf3 _b_buf3 _offset
    __LEN _st _b_st :
  a168____dumpstate_avx2x4_spec _buf0 _b_buf0 _buf1 _b_buf1 _buf2 _b_buf2 _buf3 _b_buf3 _offset
    __LEN _st _b_st.
proof.
have h := KX4168.__dumpstate_avx2x4_proof _buf0 _b_buf0 _buf1 _b_buf1 _buf2 _b_buf2 _buf3 _b_buf3
  _offset __LEN _st _b_st.
have e : equiv [Jmldsa87_safety.M.a168____dumpstate_avx2x4 ~ KX4168.MM.__dumpstate_avx2x4 :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /a168____dumpstate_avx2x4_spec; rewrite /KX4168.__dumpstate_avx2x4_spec in h.
by conseq e h => /> /#.
qed.

lemma a64____absorb_bcast_avx2x4_proof _st _b_st _aT _buf _b_buf __TRAILB __RATE8 :
  a64____absorb_bcast_avx2x4_spec _st _b_st _aT _buf _b_buf __TRAILB __RATE8.
proof.
have h := KX464.__absorb_bcast_avx2x4_proof _st _b_st _aT _buf _b_buf __TRAILB __RATE8.
have e : equiv [Jmldsa87_safety.M.a64____absorb_bcast_avx2x4 ~ KX464.MM.__absorb_bcast_avx2x4 :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /a64____absorb_bcast_avx2x4_spec; rewrite /KX464.__absorb_bcast_avx2x4_spec in h.
by conseq e h => /> /#.
qed.

lemma a_COMMITMENT_HASH____absorb_proof _st _b_st _aT _buf _b_buf __TRAILB __RATE8 :
  a_COMMITMENT_HASH____absorb_spec _st _b_st _aT _buf _b_buf __TRAILB __RATE8.
proof.
have h := KR64.__absorb_proof _st _b_st _aT _buf _b_buf __TRAILB __RATE8.
have e : equiv [Jmldsa87_safety.M.a_COMMITMENT_HASH____absorb ~ KR64.MM.__absorb :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /a_COMMITMENT_HASH____absorb_spec; rewrite /KR64.__absorb_spec in h.
by conseq e h => /> /#.
qed.

lemma _keccakf1600_proof _a _b_a :
  _keccakf1600_spec _a _b_a.
proof.
have h := Keccakf1600_safety._keccakf1600_proof _a _b_a.
have e : equiv [Jmldsa87_safety.M._keccakf1600 ~ Keccak1600_Jazz_safety.M._keccakf1600 :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /_keccakf1600_spec; rewrite /Keccak1600_Jazz_safety._keccakf1600_spec in h.
by conseq e h => /> /#.
qed.

lemma a136____dumpstate_proof _buf _b_buf _offset __LEN _st _b_st :
  a136____dumpstate_spec _buf _b_buf _offset __LEN _st _b_st.
proof.
have h := KR136.__dumpstate_proof _buf _b_buf _offset __LEN _st _b_st.
have e : equiv [Jmldsa87_safety.M.a136____dumpstate ~ KR136.MM.__dumpstate :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /a136____dumpstate_spec; rewrite /KR136.__dumpstate_spec in h.
by conseq e h => /> /#.
qed.

lemma a136____dumpstate_avx2x4_proof _buf0 _b_buf0 _buf1 _b_buf1 _buf2 _b_buf2 _buf3 _b_buf3 _offset
    __LEN _st _b_st :
  a136____dumpstate_avx2x4_spec _buf0 _b_buf0 _buf1 _b_buf1 _buf2 _b_buf2 _buf3 _b_buf3 _offset
    __LEN _st _b_st.
proof.
have h := KX4136.__dumpstate_avx2x4_proof _buf0 _b_buf0 _buf1 _b_buf1 _buf2 _b_buf2 _buf3 _b_buf3
  _offset __LEN _st _b_st.
have e : equiv [Jmldsa87_safety.M.a136____dumpstate_avx2x4 ~ KX4136.MM.__dumpstate_avx2x4 :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /a136____dumpstate_avx2x4_spec; rewrite /KX4136.__dumpstate_avx2x4_spec in h.
by conseq e h => /> /#.
qed.

(* the permutation selected by KECCAK_PERMUTATION (514): the reference one *)
lemma __KECCAK_F_permutation :
  hoare [Jmldsa87_safety.M.__KECCAK_F : pERMUTATION = 514 ==> res.`1 = 2 /\ valid res.`2].
proof.
proc; auto => />.
by rewrite (W256.to_uint_and_mod 8 (W256.of_int 514)) // W256.of_uintK.
qed.

lemma __derive_commitment_hash_proof _commitment_hash _b_commitment_hash _message_representative
    _b_message_representative _encoded_commitment _b_encoded_commitment :
  __derive_commitment_hash_spec _commitment_hash _b_commitment_hash _message_representative
    _b_message_representative _encoded_commitment _b_encoded_commitment.
proof.
hint +safety.
rewrite /__derive_commitment_hash_spec; proc.
(* the AVX2 branch is not compiled: KECCAK_PERMUTATION selects the reference one *)
rcondf ^if; 1: by wp; call __KECCAK_F_permutation; wp; skip => /> /#.
auto; ecall (a_COMMITMENT_HASH____squeeze_proof param_28 (BArray200.init_arr (W8.of_int 255))
                param_27 b_param_0 param_26).
auto; ecall (a_ENCODED_COMMITMENT____absorb_proof param_25 (BArray200.init_arr (W8.of_int 255))
                param_24 param_23 (BArray1024.init_arr (W8.of_int 255)) param_22 param_21).
auto; ecall (a64____absorb_proof param_20 (BArray200.init_arr (W8.of_int 255)) param_19 param_18
                (BArray64.init_arr (W8.of_int 255)) param_17 param_16).
auto; ecall (__state_init_proof param_15 b_param_1).
auto; ecall (__KECCAK_F_proof param).
by auto => /> /#.
qed.

lemma __derive_message_representative_proof _message_representative _b_message_representative
    _verification_key_hash _b_verification_key_hash _context_pointer _context_size _message_pointer
    _message_size :
  __derive_message_representative_spec _message_representative _b_message_representative
    _verification_key_hash _b_verification_key_hash _context_pointer _context_size _message_pointer
    _message_size.
proof.
hint +safety.
rewrite /__derive_message_representative_spec; proc.
auto; ecall (a64___squeeze_state_proof param_23 (BArray200.init_arr (W8.of_int 255)) param_22
                param_21 param_20 b_param param_19).
auto; ecall (_finish_state_proof param_18 (BArray200.init_arr (W8.of_int 255)) param_17 param_16
                param_15).
auto; ecall (_absorb_m_state_proof param_14 (BArray200.init_arr (W8.of_int 255)) param_13 param_12
                param_11 param_10).
auto; ecall (_absorb_m_state_proof param_9 (BArray200.init_arr (W8.of_int 255)) param_8 param_7
                param_6 param_5).
auto; ecall (a66____absorb_proof param_4 (BArray200.init_arr (W8.of_int 255)) param_3 param_2
                b_param_0 param_1 param_0).
auto; ecall (__state_init_proof param b_param_1).
by auto => /> /#.
qed.

lemma _shake256_A128__A32_A2_proof _out _b_out _seed _b_seed _extra _b_extra :
  _shake256_A128__A32_A2_spec _out _b_out _seed _b_seed _extra _b_extra.
proof.
hint +safety.
rewrite /_shake256_A128__A32_A2_spec; proc.
(* the AVX2 branch is not compiled: KECCAK_PERMUTATION selects the reference one *)
rcondf ^if; 1: by wp; call __KECCAK_F_permutation; wp; skip => /> /#.
auto; ecall (a128____squeeze_proof param_28 (BArray200.init_arr (W8.of_int 255)) param_27
                b_param_0 param_26).
auto; ecall (a2____absorb_proof param_25 (BArray200.init_arr (W8.of_int 255)) param_24 param_23
                (BArray2.init_arr (W8.of_int 255)) param_22 param_21).
auto; ecall (a32____absorb_proof param_20 (BArray200.init_arr (W8.of_int 255)) param_19 param_18
                (BArray32.init_arr (W8.of_int 255)) param_17 param_16).
auto; ecall (__state_init_proof param_15 b_param_1).
auto; ecall (__KECCAK_F_proof param).
by auto => /> /#.
qed.

lemma _shake256_A64__A128_proof _out _b_out _in _b_in :
  _shake256_A64__A128_spec _out _b_out _in _b_in.
proof.
hint +safety.
rewrite /_shake256_A64__A128_spec; proc.
(* the AVX2 branch is not compiled: KECCAK_PERMUTATION selects the reference one *)
rcondf ^if; 1: by wp; call __KECCAK_F_permutation; wp; skip => /> /#.
auto; ecall (a64____squeeze_proof param_18 (BArray200.init_arr (W8.of_int 255)) param_17 b_param_0
                param_16).
auto; ecall (a128____absorb_proof param_15 (BArray200.init_arr (W8.of_int 255)) param_14 param_13
                (BArray128.init_arr (W8.of_int 255)) param_12 param_11).
auto; ecall (__state_init_proof param_10 b_param_1).
auto; ecall (__KECCAK_F_proof param).
by auto => /> /#.
qed.

lemma hash_verification_key_proof _verification_key_hash _b_verification_key_hash _verification_key
    _b_verification_key :
  hash_verification_key_spec _verification_key_hash _b_verification_key_hash _verification_key
    _b_verification_key.
proof.
hint +safety.
rewrite /hash_verification_key_spec; proc.
(* the AVX2 branch is not compiled: KECCAK_PERMUTATION selects the reference one *)
rcondf ^if; 1: by wp; call __KECCAK_F_permutation; wp; skip => /> /#.
auto; ecall (a64____squeeze_proof param_18 (BArray200.init_arr (W8.of_int 255)) param_17 b_param_0
                param_16).
auto; ecall (a_VERIFICATION_KEY____absorb_proof param_15 (BArray200.init_arr (W8.of_int 255))
                param_14 param_13 (BArray2592.init_arr (W8.of_int 255)) param_12 param_11).
auto; ecall (__state_init_proof param_10 b_param_1).
auto; ecall (__KECCAK_F_proof param).
by auto => /> /#.
qed.

lemma shake128_absorb_34_4x_proof _state _b_state _rho _b_rho _domain_separators
    _b_domain_separators :
  shake128_absorb_34_4x_spec _state _b_state _rho _b_rho _domain_separators _b_domain_separators.
proof.
hint +safety.
rewrite /shake128_absorb_34_4x_spec; proc.
auto; ecall (a2____absorb_avx2x4_proof param_12 (BArray800.init_arr (W8.of_int 255)) param_11
                param_10 b_param_2 param_9 b_param_1 param_8 b_param_0 param_7 b_param param_6
                param_5).
auto; ecall (a32____absorb_bcast_avx2x4_proof param_4 (BArray800.init_arr (W8.of_int 255)) param_3
                param_2 (BArray32.init_arr (W8.of_int 255)) param_1 param_0).
auto; ecall (__state_init_avx2x4_proof param b_param_3).
by auto => /> /#.
qed.

lemma shake128_squeezeblock4x_proof _state _b_state _h0 _b_h0 _h1 _b_h1 _h2 _b_h2 _h3 _b_h3 :
  shake128_squeezeblock4x_spec _state _b_state _h0 _b_h0 _h1 _b_h1 _h2 _b_h2 _h3 _b_h3.
proof.
hint +safety.
rewrite /shake128_squeezeblock4x_spec; proc.
auto; ecall (a168____dumpstate_avx2x4_proof param_6 b_param_2 param_5 b_param_1 param_4 b_param_0
                param_3 b_param param_2 param_1 param_0 (BArray800.init_arr (W8.of_int 255))).
auto; ecall (_keccakf1600_avx2x4_proof param (BArray800.init_arr (W8.of_int 255))).
by auto => /> /#.
qed.

lemma shake256_absorb_66_4x_proof _state _b_state _rho_prime _b_rho_prime _starting_domain_separator
    :
  shake256_absorb_66_4x_spec _state _b_state _rho_prime _b_rho_prime _starting_domain_separator.
proof.
hint +safety.
rewrite /shake256_absorb_66_4x_spec; proc.
auto; ecall (a2____absorb_avx2x4_proof param_12 (BArray800.init_arr (W8.of_int 255)) param_11
                param_10 b_param_2 param_9 b_param_1 param_8 b_param_0 param_7 b_param param_6
                param_5).
auto; ecall (a64____absorb_bcast_avx2x4_proof param_4 (BArray800.init_arr (W8.of_int 255)) param_3
                param_2 (BArray64.init_arr (W8.of_int 255)) param_1 param_0).
auto; ecall (__state_init_avx2x4_proof param b_param_3).
by auto => /> /#.
qed.

lemma shake256_absorb_commitment_hash_proof _st _b_st _commitment_hash _b_commitment_hash :
  shake256_absorb_commitment_hash_spec _st _b_st _commitment_hash _b_commitment_hash.
proof.
hint +safety.
rewrite /shake256_absorb_commitment_hash_spec; proc.
(* the AVX2 branch is not compiled: KECCAK_PERMUTATION selects the reference one *)
rcondf ^if; 1: by wp; call __KECCAK_F_permutation; wp; skip => /> /#.
auto; ecall (a_COMMITMENT_HASH____absorb_proof param_12 (BArray200.init_arr (W8.of_int 255))
                param_11 param_10 (BArray64.init_arr (W8.of_int 255)) param_9 param_8).
auto; ecall (__state_init_proof param_7 b_param_0).
auto; ecall (__KECCAK_F_proof param).
by auto => /> /#.
qed.

lemma shake256_squeezeblock_proof _st _b_st _block _b_block :
  shake256_squeezeblock_spec _st _b_st _block _b_block.
proof.
hint +safety.
rewrite /shake256_squeezeblock_spec; proc.
(* the AVX2 branch is not compiled: KECCAK_PERMUTATION selects the reference one *)
rcondf ^if; 1: by wp; call __KECCAK_F_permutation; wp; skip => /> /#.
auto; ecall (a136____dumpstate_proof param_12 b_param_3 param_11 param_10 param_9 b_param_2).
auto; ecall (_keccakf1600_proof param_8 b_param_4).
auto; ecall (__KECCAK_F_proof param).
by auto => /> /#.
qed.

lemma shake256_squeezeblock4x_proof _state _b_state _h0 _b_h0 _h1 _b_h1 _h2 _b_h2 _h3 _b_h3 :
  shake256_squeezeblock4x_spec _state _b_state _h0 _b_h0 _h1 _b_h1 _h2 _b_h2 _h3 _b_h3.
proof.
hint +safety.
rewrite /shake256_squeezeblock4x_spec; proc.
auto; ecall (a136____dumpstate_avx2x4_proof param_6 b_param_2 param_5 b_param_1 param_4 b_param_0
                param_3 b_param param_2 param_1 param_0 (BArray800.init_arr (W8.of_int 255))).
auto; ecall (_keccakf1600_avx2x4_proof param (BArray800.init_arr (W8.of_int 255))).
by auto => /> /#.
qed.

lemma error_polynomial__encode_eta2_proof _encoded _b_encoded _polynomial _b_polynomial :
      (error_polynomial__encode_eta2_spec _encoded _b_encoded _polynomial
      _b_polynomial).
proof.
hint +safety.
rewrite /error_polynomial__encode_eta2_spec; proc.
conseq (_ :
     b_polynomial = BArray1024.init_arr (W8.of_int 255)
  ==> BArray96.is_init b_encoded 0 96
   /\ valid trace_error_polynomial__encode_eta2).
+ by move=> &hr />; rewrite -!(BI1024.is_init_full _ 1024) //.
do 2! (unroll for ^while).
by auto => /> *.
qed.

lemma error_polynomial__decode_eta2_proof _polynomial _b_polynomial _encoded _b_encoded :
      (error_polynomial__decode_eta2_spec _polynomial _b_polynomial _encoded
      _b_encoded).
proof.
hint +safety.
rewrite /error_polynomial__decode_eta2_spec; proc.
conseq (_ :
     b_encoded = BArray96.init_arr (W8.of_int 255)
  ==> BArray1024.is_init b_polynomial 0 (4 * 256)
   /\ valid trace_error_polynomial__decode_eta2).
+ by move=> &hr />; rewrite -!(BI96.is_init_full _ 96) //.
unroll for ^while.
by auto => /> *.
qed.

lemma error_polynomial__encode_proof _encoded _b_encoded _polynomial _b_polynomial :
      (error_polynomial__encode_spec _encoded _b_encoded _polynomial
      _b_polynomial).
proof.
hint +safety.
rewrite /error_polynomial__encode_spec; proc.
conseq (_ :
     b_polynomial = BArray1024.init_arr (W8.of_int 255)
  ==> BArray96.is_init b_encoded 0 96
   /\ valid trace_error_polynomial__encode).
+ by move=> &hr />; rewrite -!(BI1024.is_init_full _ 1024) //.
auto; ecall (error_polynomial__encode_eta2_proof param_0 b_param param ((BArray1024.init_arr (W8.of_int 255)))).
by auto => /> *.
qed.

lemma error_polynomial__decode_proof _decoded _b_decoded _encoded _b_encoded :
      (error_polynomial__decode_spec _decoded _b_decoded _encoded _b_encoded).
proof.
hint +safety.
rewrite /error_polynomial__decode_spec; proc.
conseq (_ :
     b_encoded = BArray96.init_arr (W8.of_int 255)
  ==> BArray1024.is_init b_decoded 0 (4 * 256)
   /\ valid trace_error_polynomial__decode).
+ by move=> &hr />; rewrite -!(BI96.is_init_full _ 96) //.
auto; ecall (error_polynomial__decode_eta2_proof param_0 b_param param ((BArray96.init_arr (W8.of_int 255)))).
by auto => /> *.
qed.

lemma gamma1__coefficients_to_bytestream_bits20_proof _gamma1 _coefficients :
      (gamma1__coefficients_to_bytestream_bits20_spec _gamma1 _coefficients).
proof.
hint +safety.
rewrite /gamma1__coefficients_to_bytestream_bits20_spec; proc.
conseq (_ : _ ==> valid trace_gamma1__coefficients_to_bytestream_bits20).
by auto => /> *.
qed.

lemma gamma1____encode_polynomial_bits20_proof _output _b_output _polynomial _b_polynomial :
      (gamma1____encode_polynomial_bits20_spec _output _b_output _polynomial
      _b_polynomial).
proof.
hint +safety.
rewrite /gamma1____encode_polynomial_bits20_spec; proc.
conseq (_ :
     b_polynomial = BArray1024.init_arr (W8.of_int 255)
  ==> BArray640.is_init b_output 0 ((20 * 256) %/ 8)
   /\ valid trace_gamma1____encode_polynomial_bits20).
+ by move=> &hr />; rewrite -!(BI1024.is_init_full _ 1024) //.
do 2! (unroll for ^while).
cfold* ^output_offset<-.
auto; ecall (gamma1__coefficients_to_bytestream_bits20_proof param_2 param_1).
auto; ecall (gamma1__coefficients_to_bytestream_bits20_proof param_0 param).
auto; ecall (gamma1__coefficients_to_bytestream_bits20_proof param_0 param).
auto; ecall (gamma1__coefficients_to_bytestream_bits20_proof param_0 param).
auto; ecall (gamma1__coefficients_to_bytestream_bits20_proof param_0 param).
auto; ecall (gamma1__coefficients_to_bytestream_bits20_proof param_0 param).
auto; ecall (gamma1__coefficients_to_bytestream_bits20_proof param_0 param).
auto; ecall (gamma1__coefficients_to_bytestream_bits20_proof param_0 param).
auto; ecall (gamma1__coefficients_to_bytestream_bits20_proof param_0 param).
auto; ecall (gamma1__coefficients_to_bytestream_bits20_proof param_0 param).
auto; ecall (gamma1__coefficients_to_bytestream_bits20_proof param_0 param).
auto; ecall (gamma1__coefficients_to_bytestream_bits20_proof param_0 param).
auto; ecall (gamma1__coefficients_to_bytestream_bits20_proof param_0 param).
auto; ecall (gamma1__coefficients_to_bytestream_bits20_proof param_0 param).
auto; ecall (gamma1__coefficients_to_bytestream_bits20_proof param_0 param).
auto; ecall (gamma1__coefficients_to_bytestream_bits20_proof param_0 param).
auto; ecall (gamma1__coefficients_to_bytestream_bits20_proof param_0 param).
auto; ecall (gamma1__coefficients_to_bytestream_bits20_proof param_0 param).
auto; ecall (gamma1__coefficients_to_bytestream_bits20_proof param_0 param).
auto; ecall (gamma1__coefficients_to_bytestream_bits20_proof param_0 param).
auto; ecall (gamma1__coefficients_to_bytestream_bits20_proof param_0 param).
auto; ecall (gamma1__coefficients_to_bytestream_bits20_proof param_0 param).
auto; ecall (gamma1__coefficients_to_bytestream_bits20_proof param_0 param).
auto; ecall (gamma1__coefficients_to_bytestream_bits20_proof param_0 param).
auto; ecall (gamma1__coefficients_to_bytestream_bits20_proof param_0 param).
auto; ecall (gamma1__coefficients_to_bytestream_bits20_proof param_0 param).
auto; ecall (gamma1__coefficients_to_bytestream_bits20_proof param_0 param).
auto; ecall (gamma1__coefficients_to_bytestream_bits20_proof param_0 param).
auto; ecall (gamma1__coefficients_to_bytestream_bits20_proof param_0 param).
auto; ecall (gamma1__coefficients_to_bytestream_bits20_proof param_0 param).
auto; ecall (gamma1__coefficients_to_bytestream_bits20_proof param_0 param).
auto; ecall (gamma1__coefficients_to_bytestream_bits20_proof param_0 param).
by auto => /> *.
qed.

lemma gamma1____decode_to_polynomial_bits20_proof _polynomial _b_polynomial _bytes _b_bytes :
      (gamma1____decode_to_polynomial_bits20_spec _polynomial _b_polynomial
      _bytes _b_bytes).
proof.
hint +safety.
rewrite /gamma1____decode_to_polynomial_bits20_spec; proc.
conseq (_ :
     b_bytes = BArray640.init_arr (W8.of_int 255)
  ==> BArray1024.is_init b_polynomial 0 (4 * 256)
   /\ valid trace_gamma1____decode_to_polynomial_bits20).
+ by move=> &hr />; rewrite -!(BI640.is_init_full _ 640) //.
unroll for ^while.
cfold* ^input_offset<-.
by auto => /> *.
qed.

lemma gamma1____encode_polynomial_proof _output _b_output _polynomial _b_polynomial :
      (gamma1____encode_polynomial_spec _output _b_output _polynomial
      _b_polynomial).
proof.
hint +safety.
rewrite /gamma1____encode_polynomial_spec; proc.
conseq (_ :
     b_polynomial = BArray1024.init_arr (W8.of_int 255)
  ==> BArray640.is_init b_output 0 ((20 * 256) %/ 8)
   /\ valid trace_gamma1____encode_polynomial).
+ by move=> &hr />; rewrite -!(BI1024.is_init_full _ 1024) //.
auto; ecall (gamma1____encode_polynomial_bits20_proof param_0 b_param param ((BArray1024.init_arr (W8.of_int 255)))).
by auto => /> *.
qed.

lemma gamma1____decode_to_polynomial_proof _polynomial _b_polynomial _bytes _b_bytes :
      (gamma1____decode_to_polynomial_spec _polynomial _b_polynomial 
      _bytes _b_bytes).
proof.
hint +safety.
rewrite /gamma1____decode_to_polynomial_spec; proc.
conseq (_ :
     b_bytes = BArray640.init_arr (W8.of_int 255)
  ==> BArray1024.is_init b_polynomial 0 (4 * 256)
   /\ valid trace_gamma1____decode_to_polynomial).
+ by move=> &hr />; rewrite -!(BI640.is_init_full _ 640) //.
auto; ecall (gamma1____decode_to_polynomial_bits20_proof param_0 b_param param ((BArray640.init_arr (W8.of_int 255)))).
by auto => /> *.
qed.

lemma gamma1____encode_proof _encoded _b_encoded _decoded _b_decoded :
      (gamma1____encode_spec _encoded _b_encoded _decoded _b_decoded).
proof.
hint +safety.
rewrite /gamma1____encode_spec; proc.
conseq (_ :
     b_decoded = BArray7168.init_arr (W8.of_int 255)
  ==> BArray4480.is_init b_encoded 0 (7 * ((20 * 256) %/ 8))
   /\ valid trace_gamma1____encode).
+ by move=> &hr />; rewrite -!(BI7168.is_init_full _ 7168) //.
unroll for ^while.
auto; ecall (gamma1____encode_polynomial_proof param_0 b_param_0 param b_param).
auto; ecall (gamma1____encode_polynomial_proof param_0 b_param_0 param b_param).
auto; ecall (gamma1____encode_polynomial_proof param_0 b_param_0 param b_param).
auto; ecall (gamma1____encode_polynomial_proof param_0 b_param_0 param b_param).
auto; ecall (gamma1____encode_polynomial_proof param_0 b_param_0 param b_param).
auto; ecall (gamma1____encode_polynomial_proof param_0 b_param_0 param b_param).
auto; ecall (gamma1____encode_polynomial_proof param_0 b_param_0 param b_param).
by auto => /> *.
qed.

lemma gamma1____decode_proof _decoded _b_decoded _encoded _b_encoded :
      (gamma1____decode_spec _decoded _b_decoded _encoded _b_encoded).
proof.
hint +safety.
rewrite /gamma1____decode_spec; proc.
conseq (_ :
     b_encoded = BArray4480.init_arr (W8.of_int 255)
  ==> BArray7168.is_init b_decoded 0 (4 * (7 * 256))
   /\ valid trace_gamma1____decode).
+ by move=> &hr />; rewrite -!(BI4480.is_init_full _ 4480) //.
unroll for ^while.
auto; ecall (gamma1____decode_to_polynomial_proof param_0 b_param_0 param b_param).
auto; ecall (gamma1____decode_to_polynomial_proof param_0 b_param_0 param b_param).
auto; ecall (gamma1____decode_to_polynomial_proof param_0 b_param_0 param b_param).
auto; ecall (gamma1____decode_to_polynomial_proof param_0 b_param_0 param b_param).
auto; ecall (gamma1____decode_to_polynomial_proof param_0 b_param_0 param b_param).
auto; ecall (gamma1____decode_to_polynomial_proof param_0 b_param_0 param b_param).
auto; ecall (gamma1____decode_to_polynomial_proof param_0 b_param_0 param b_param).
by auto => /> *.
qed.

lemma polynomial__decompose_gamma2_32_proof _lows _b_lows _highs _b_highs _polynomial _b_polynomial :
      (polynomial__decompose_gamma2_32_spec _lows _b_lows _highs _b_highs
      _polynomial _b_polynomial).
proof.
hint +safety.
rewrite /polynomial__decompose_gamma2_32_spec; proc.
conseq (_ :
     b_polynomial = BArray1024.init_arr (W8.of_int 255)
  ==> BArray1024.is_init b_lows 0 (4 * 256)
   /\ BArray1024.is_init b_highs 0 (4 * 256)
   /\ valid trace_polynomial__decompose_gamma2_32).
+ by move=> &hr />; rewrite -!(BI1024.is_init_full _ 1024) //.
+ by move=> />.
unroll for ^while.
by auto => /> *.
qed.

lemma polynomial__use_hints_gamma2_32_proof _commitment _b_commitment _hint_polynomial _b_hint_polynomial :
      (polynomial__use_hints_gamma2_32_spec _commitment _b_commitment
      _hint_polynomial _b_hint_polynomial).
proof.
hint +safety.
rewrite /polynomial__use_hints_gamma2_32_spec; proc.
conseq (_ :
     b_hint_polynomial = BArray1024.init_arr (W8.of_int 255)
  /\ b_commitment = BArray1024.init_arr (W8.of_int 255)
  ==> BArray1024.is_init b_commitment 0 1024
   /\ valid trace_polynomial__use_hints_gamma2_32).
+ by move=> &hr />; rewrite -!(BI1024.is_init_full _ 1024) //.
unroll for ^while.
auto; ecall (polynomial__decompose_gamma2_32_proof param_1 b_param_0 param_0 b_param param ((BArray1024.init_arr (W8.of_int 255)))).
by auto => /> *.
qed.

lemma polynomial__decompose_proof _lows _b_lows _highs _b_highs _polynomial _b_polynomial :
      (polynomial__decompose_spec _lows _b_lows _highs _b_highs _polynomial
      _b_polynomial).
proof.
hint +safety.
rewrite /polynomial__decompose_spec; proc.
conseq (_ :
     b_polynomial = BArray1024.init_arr (W8.of_int 255)
  ==> BArray1024.is_init b_lows 0 (4 * 256)
   /\ BArray1024.is_init b_highs 0 (4 * 256)
   /\ valid trace_polynomial__decompose).
+ by move=> &hr />; rewrite -!(BI1024.is_init_full _ 1024) //.
+ by move=> />.
auto; ecall (polynomial__decompose_gamma2_32_proof param_1 b_param_0 param_0 b_param param ((BArray1024.init_arr (W8.of_int 255)))).
by auto => /> *.
qed.

lemma polynomial__use_hints_proof _commitment _b_commitment _hint_polynomial _b_hint_polynomial :
      (polynomial__use_hints_spec _commitment _b_commitment _hint_polynomial
      _b_hint_polynomial).
proof.
hint +safety.
rewrite /polynomial__use_hints_spec; proc.
conseq (_ :
     b_hint_polynomial = BArray1024.init_arr (W8.of_int 255)
  /\ b_commitment = BArray1024.init_arr (W8.of_int 255)
  ==> BArray1024.is_init b_commitment 0 1024
   /\ valid trace_polynomial__use_hints).
+ by move=> &hr />; rewrite -!(BI1024.is_init_full _ 1024) //.
auto; ecall (polynomial__use_hints_gamma2_32_proof param_0 ((BArray1024.init_arr (W8.of_int 255))) param ((BArray1024.init_arr (W8.of_int 255)))).
by auto => /> *.
qed.

lemma polynomial____make_hint_proof _hints _b_hints _low_coefficients _b_low_coefficients
    _high_coefficients _b_high_coefficients :
  polynomial____make_hint_spec _hints _b_hints _low_coefficients _b_low_coefficients
    _high_coefficients _b_high_coefficients.
proof.
hint +safety.
rewrite /polynomial____make_hint_spec; proc.
conseq (_ :
     b_low_coefficients = BArray1024.init_arr (W8.of_int 255)
  /\ b_high_coefficients = BArray1024.init_arr (W8.of_int 255)
  ==> 0 <= weight
   /\ weight <= 18446744073709551615
   /\ 0 <= 256
   /\ 256 <= 18446744073709551615
   /\ BArray1024.is_init b_hints 0 (4 * 256)
   /\ weight <= 256
   /\ valid trace_polynomial____make_hint).
+ by move=> &hr />; rewrite -!(BI1024.is_init_full _ 1024) //.
+ by move=> />.
(* the hint weight grows by at most one per coefficient: eight per block *)
while (b_low_coefficients = BArray1024.init_arr (W8.of_int 255)
    /\ b_high_coefficients = BArray1024.init_arr (W8.of_int 255)
    /\ 0 <= offset <= 1024 /\ offset %% 32 = 0 /\ 0 <= weight /\ 4 * weight <= offset
    /\ BArray1024.is_init b_hints 0 offset /\ valid trace_polynomial____make_hint).
+ auto => /> &hr h0 h1024 hmod hw0 hw hinit hvalid hlt.
  rewrite BI1024.is_init_set256d_in 1,2:/# /= hinit //=.
  have h32 : offset{hr} + 32 <= 1024 by smt().
  have hm : (offset{hr} + 32) %% 32 = 0 by smt().
  smt(to_uint_hint_count8).
auto => /> b_hints0 offset0 tr w0 hge h0 h1024 hmod hw0 hw hinit hvalid.
have := hinit; have -> : offset0 = 1024 by smt().
by move=> -> /=; smt().
qed.

lemma polynomial____power2round_proof _highbits _b_highbits _lowbits _b_lowbits _polynomial _b_polynomial :
      (polynomial____power2round_spec _highbits _b_highbits _lowbits
      _b_lowbits _polynomial _b_polynomial).
proof.
hint +safety.
rewrite /polynomial____power2round_spec; proc.
conseq (_ :
     b_polynomial = BArray1024.init_arr (W8.of_int 255)
  ==> BArray1024.is_init b_highbits 0 (4 * 256)
   /\ BArray1024.is_init b_lowbits 0 (4 * 256)
   /\ valid trace_polynomial____power2round).
+ by move=> &hr />; rewrite -!(BI1024.is_init_full _ 1024) //.
+ by move=> />.
unroll for ^while.
by auto => /> *.
qed.

lemma montgomery_multiply_and_reduce_proof _lhs _rhs :
      (montgomery_multiply_and_reduce_spec _lhs _rhs).
proof.
hint +safety.
rewrite /montgomery_multiply_and_reduce_spec; proc.
conseq (_ : _ ==> valid trace_montgomery_multiply_and_reduce).
by auto => /> *.
qed.

lemma polynomial__pointwise_montgomery_multiply_and_reduce_proof _product _b_product _lhs _b_lhs
    _rhs _b_rhs :
  polynomial__pointwise_montgomery_multiply_and_reduce_spec _product _b_product _lhs _b_lhs
    _rhs _b_rhs.
proof.
hint +safety.
rewrite /polynomial__pointwise_montgomery_multiply_and_reduce_spec; proc.
conseq (_ :
     b_lhs = BArray1024.init_arr (W8.of_int 255)
  /\ b_rhs = BArray1024.init_arr (W8.of_int 255)
  ==> BArray1024.is_init b_product 0 (4 * 256)
   /\ valid trace_polynomial__pointwise_montgomery_multiply_and_reduce).
+ by move=> &hr />; rewrite -!(BI1024.is_init_full _ 1024) //.
(* two blocks of eight coefficients per iteration *)
while (b_lhs = BArray1024.init_arr (W8.of_int 255) /\ b_rhs = BArray1024.init_arr (W8.of_int 255)
    /\ 0 <= offset <= 1024 /\ offset %% 64 = 0 /\ BArray1024.is_init b_product 0 offset
    /\ valid trace_polynomial__pointwise_montgomery_multiply_and_reduce).
+ auto; ecall (montgomery_multiply_and_reduce_proof param_2 param_1).
  auto; ecall (montgomery_multiply_and_reduce_proof param_0 param).
  auto => /> &hr h0 h1024 hmod hinit hvalid hlt r0 hv0 r1 hv1.
  rewrite BI1024.is_init_set256d_in 1,2:/# /= BI1024.is_init_set256d_in 1,2:/# /= hinit /=.
  smt().
auto => /> b_product0 offset0 tr hge h0 h1024 hmod hinit hvalid.
by have := hinit; have -> : offset0 = 1024 by smt().
qed.

lemma polynomial__conditionally_add_modulus_proof _polynomial _b_polynomial :
      (polynomial__conditionally_add_modulus_spec _polynomial _b_polynomial).
proof.
hint +safety.
rewrite /polynomial__conditionally_add_modulus_spec; proc.
conseq (_ :
     b_polynomial = BArray1024.init_arr (W8.of_int 255)
  ==> BArray1024.is_init b_polynomial 0 1024
   /\ valid trace_polynomial__conditionally_add_modulus).
+ by move=> &hr />; rewrite -!(BI1024.is_init_full _ 1024) //.
unroll for ^while.
by auto => /> *.
qed.

lemma montgomery_multiply_by_zeta_lanes_proof _lhs _zetas _zetas_high _zetas_qinv _zetas_qinv_high :
      (montgomery_multiply_by_zeta_lanes_spec _lhs _zetas _zetas_high _zetas_qinv _zetas_qinv_high).
proof.
hint +safety.
rewrite /montgomery_multiply_by_zeta_lanes_spec; proc.
conseq (_ : _ ==> valid trace_montgomery_multiply_by_zeta_lanes).
by auto => /> *.
qed.

lemma montgomery_multiply_by_zeta_proof _lhs _zetas _zetas_qinv :
      (montgomery_multiply_by_zeta_spec _lhs _zetas _zetas_qinv).
proof.
hint +safety.
rewrite /montgomery_multiply_by_zeta_spec; proc.
conseq (_ : _ ==> valid trace_montgomery_multiply_by_zeta).
auto; ecall (montgomery_multiply_by_zeta_lanes_proof param_3 param_2 param_1 param_0 param).
by auto => /> *.
qed.

lemma polynomial____ct_butterfly_proof _a _b _zetas _zetas_qinv :
      (polynomial____ct_butterfly_spec _a _b _zetas _zetas_qinv).
proof.
hint +safety.
rewrite /polynomial____ct_butterfly_spec; proc.
conseq (_ : _ ==> valid trace_polynomial____ct_butterfly).
auto; ecall (montgomery_multiply_by_zeta_proof param_1 param_0 param).
by auto => /> *.
qed.

lemma polynomial____ct_butterfly_8_proof _lhs _rhs _zetas _zetas_qinv :
      (polynomial____ct_butterfly_8_spec _lhs _rhs _zetas _zetas_qinv).
proof.
hint +safety.
rewrite /polynomial____ct_butterfly_8_spec; proc.
conseq (_ : _ ==> valid trace_polynomial____ct_butterfly_8).
auto; ecall (montgomery_multiply_by_zeta_proof param_1 param_0 param).
by auto => /> *.
qed.

lemma polynomial____ct_butterfly_4_lanes_proof _lhs _rhs _zetas _zetas_high _zetas_qinv
    _zetas_qinv_high :
  polynomial____ct_butterfly_4_lanes_spec _lhs _rhs _zetas _zetas_high _zetas_qinv _zetas_qinv_high.
proof.
hint +safety.
rewrite /polynomial____ct_butterfly_4_lanes_spec; proc.
conseq (_ : _ ==> valid trace_polynomial____ct_butterfly_4_lanes).
auto; ecall (montgomery_multiply_by_zeta_lanes_proof param_3 param_2 param_1 param_0 param).
by auto => /> *.
qed.

lemma polynomial____ct_butterfly_4_proof _lhs _rhs _zetas _zetas_qinv :
      (polynomial____ct_butterfly_4_spec _lhs _rhs _zetas _zetas_qinv).
proof.
hint +safety.
rewrite /polynomial____ct_butterfly_4_spec; proc.
conseq (_ : _ ==> valid trace_polynomial____ct_butterfly_4).
auto; ecall (polynomial____ct_butterfly_4_lanes_proof param_4 param_3 param_2 param_1 param_0
  param).
by auto => /> *.
qed.

lemma polynomial____ct_butterfly_2_proof _lhs _rhs _zetas _zetas_qinv :
      (polynomial____ct_butterfly_2_spec _lhs _rhs _zetas _zetas_qinv).
proof.
hint +safety.
rewrite /polynomial____ct_butterfly_2_spec; proc.
conseq (_ : _ ==> valid trace_polynomial____ct_butterfly_2).
auto; ecall (polynomial____ct_butterfly_4_lanes_proof param_4 param_3 param_2 param_1 param_0
  param).
by auto => /> *.
qed.

lemma polynomial____ntt_layers_7_6_5_proof _polynomial _b_polynomial _j :
      (polynomial____ntt_layers_7_6_5_spec _polynomial _b_polynomial _j).
proof.
hint +safety.
rewrite /polynomial____ntt_layers_7_6_5_spec; proc.
conseq (_ :
     0 <= j
  /\ j <= 3
  /\ b_polynomial = BArray1024.init_arr (W8.of_int 255)
  ==> BArray1024.is_init b_polynomial 0 (4 * 256)
   /\ valid trace_polynomial____ntt_layers_7_6_5).
+ by move=> &hr />; rewrite -!(BI1024.is_init_full _ 1024) //.
auto; ecall (polynomial____ct_butterfly_proof param_46 param_45 param_44 param_43).
auto; ecall (polynomial____ct_butterfly_proof param_42 param_41 param_40 param_39).
auto; ecall (polynomial____ct_butterfly_proof param_38 param_37 param_36 param_35).
auto; ecall (polynomial____ct_butterfly_proof param_34 param_33 param_32 param_31).
auto; ecall (polynomial____ct_butterfly_proof param_30 param_29 param_28 param_27).
auto; ecall (polynomial____ct_butterfly_proof param_26 param_25 param_24 param_23).
auto; ecall (polynomial____ct_butterfly_proof param_22 param_21 param_20 param_19).
auto; ecall (polynomial____ct_butterfly_proof param_18 param_17 param_16 param_15).
auto; ecall (polynomial____ct_butterfly_proof param_14 param_13 param_12 param_11).
auto; ecall (polynomial____ct_butterfly_proof param_10 param_9 param_8 param_7).
auto; ecall (polynomial____ct_butterfly_proof param_6 param_5 param_4 param_3).
auto; ecall (polynomial____ct_butterfly_proof param_2 param_1 param_0 param).
case (j = 0); first by auto => /> *.
case (j = 1); first by auto => /> *.
case (j = 2); first by auto => /> *.
conseq (_ : j = 3 /\ b_polynomial = BArray1024.init_arr (W8.of_int 255) ==> _).
+ by move=> &hr /#.
by auto => /> *.
qed.

lemma polynomial____ntt_layers_4_to_0_proof _polynomial _b_polynomial _g :
      (polynomial____ntt_layers_4_to_0_spec _polynomial _b_polynomial _g).
proof.
hint +safety.
rewrite /polynomial____ntt_layers_4_to_0_spec; proc.
conseq (_ :
     0 <= g
  /\ g <= 3
  /\ b_polynomial = BArray1024.init_arr (W8.of_int 255)
  ==> BArray1024.is_init b_polynomial 0 (4 * 256)
   /\ valid trace_polynomial____ntt_layers_4_to_0).
+ by move=> &hr />; rewrite -!(BI1024.is_init_full _ 1024) //.
auto; ecall (polynomial____ct_butterfly_2_proof param_78 param_77 param_76 param_75).
auto; ecall (polynomial____ct_butterfly_2_proof param_74 param_73 param_72 param_71).
auto; ecall (polynomial____ct_butterfly_2_proof param_70 param_69 param_68 param_67).
auto; ecall (polynomial____ct_butterfly_2_proof param_66 param_65 param_64 param_63).
auto; ecall (polynomial____ct_butterfly_4_proof param_62 param_61 param_60 param_59).
auto; ecall (polynomial____ct_butterfly_4_proof param_58 param_57 param_56 param_55).
auto; ecall (polynomial____ct_butterfly_4_proof param_54 param_53 param_52 param_51).
auto; ecall (polynomial____ct_butterfly_4_proof param_50 param_49 param_48 param_47).
auto; ecall (polynomial____ct_butterfly_8_proof param_46 param_45 param_44 param_43).
auto; ecall (polynomial____ct_butterfly_8_proof param_42 param_41 param_40 param_39).
auto; ecall (polynomial____ct_butterfly_8_proof param_38 param_37 param_36 param_35).
auto; ecall (polynomial____ct_butterfly_8_proof param_34 param_33 param_32 param_31).
auto; ecall (polynomial____ct_butterfly_proof param_30 param_29 param_28 param_27).
auto; ecall (polynomial____ct_butterfly_proof param_26 param_25 param_24 param_23).
auto; ecall (polynomial____ct_butterfly_proof param_22 param_21 param_20 param_19).
auto; ecall (polynomial____ct_butterfly_proof param_18 param_17 param_16 param_15).
auto; ecall (polynomial____ct_butterfly_proof param_14 param_13 param_12 param_11).
auto; ecall (polynomial____ct_butterfly_proof param_10 param_9 param_8 param_7).
auto; ecall (polynomial____ct_butterfly_proof param_6 param_5 param_4 param_3).
auto; ecall (polynomial____ct_butterfly_proof param_2 param_1 param_0 param).
case (g = 0); first by auto => /> *.
case (g = 1); first by auto => /> *.
case (g = 2); first by auto => /> *.
conseq (_ : g = 3 /\ b_polynomial = BArray1024.init_arr (W8.of_int 255) ==> _).
+ by move=> &hr /#.
by auto => /> *.
qed.

lemma polynomial__ntt_proof _polynomial _b_polynomial :
      (polynomial__ntt_spec _polynomial _b_polynomial).
proof.
hint +safety.
rewrite /polynomial__ntt_spec; proc.
conseq (_ :
     b_polynomial = BArray1024.init_arr (W8.of_int 255)
  ==> BArray1024.is_init b_polynomial 0 1024
   /\ valid trace_polynomial__ntt).
+ by move=> &hr />; rewrite -!(BI1024.is_init_full _ 1024) //.
do 2! (unroll for ^while).
auto; ecall (polynomial____ntt_layers_4_to_0_proof param_2 ((BArray1024.init_arr (W8.of_int 255))) param_1).
auto; ecall (polynomial____ntt_layers_4_to_0_proof param_2 ((BArray1024.init_arr (W8.of_int 255))) param_1).
auto; ecall (polynomial____ntt_layers_4_to_0_proof param_2 ((BArray1024.init_arr (W8.of_int 255))) param_1).
auto; ecall (polynomial____ntt_layers_4_to_0_proof param_2 ((BArray1024.init_arr (W8.of_int 255))) param_1).
auto; ecall (polynomial____ntt_layers_7_6_5_proof param_0 ((BArray1024.init_arr (W8.of_int 255))) param).
auto; ecall (polynomial____ntt_layers_7_6_5_proof param_0 ((BArray1024.init_arr (W8.of_int 255))) param).
auto; ecall (polynomial____ntt_layers_7_6_5_proof param_0 ((BArray1024.init_arr (W8.of_int 255))) param).
auto; ecall (polynomial____ntt_layers_7_6_5_proof param_0 ((BArray1024.init_arr (W8.of_int 255))) param).
by auto => /> *.
qed.

lemma polynomial____gs_butterfly_proof _a _b _zetas _zetas_qinv :
      (polynomial____gs_butterfly_spec _a _b _zetas _zetas_qinv).
proof.
hint +safety.
rewrite /polynomial____gs_butterfly_spec; proc.
conseq (_ : _ ==> valid trace_polynomial____gs_butterfly).
auto; ecall (montgomery_multiply_by_zeta_proof param_1 param_0 param).
by auto => /> *.
qed.

lemma polynomial____gs_butterfly_4_lanes_proof _lhs _rhs _zetas _zetas_high _zetas_qinv
    _zetas_qinv_high :
  polynomial____gs_butterfly_4_lanes_spec _lhs _rhs _zetas _zetas_high _zetas_qinv _zetas_qinv_high.
proof.
hint +safety.
rewrite /polynomial____gs_butterfly_4_lanes_spec; proc.
conseq (_ : _ ==> valid trace_polynomial____gs_butterfly_4_lanes).
auto; ecall (montgomery_multiply_by_zeta_lanes_proof param_3 param_2 param_1 param_0 param).
by auto => /> *.
qed.

lemma polynomial____gs_butterfly_4_proof _lhs _rhs _zetas _zetas_qinv :
      (polynomial____gs_butterfly_4_spec _lhs _rhs _zetas _zetas_qinv).
proof.
hint +safety.
rewrite /polynomial____gs_butterfly_4_spec; proc.
conseq (_ : _ ==> valid trace_polynomial____gs_butterfly_4).
auto; ecall (polynomial____gs_butterfly_4_lanes_proof param_4 param_3 param_2 param_1 param_0
  param).
by auto => /> *.
qed.

lemma polynomial____gs_butterfly_2_proof _lhs _rhs _zetas _zetas_qinv :
      (polynomial____gs_butterfly_2_spec _lhs _rhs _zetas _zetas_qinv).
proof.
hint +safety.
rewrite /polynomial____gs_butterfly_2_spec; proc.
conseq (_ : _ ==> valid trace_polynomial____gs_butterfly_2).
auto; ecall (polynomial____gs_butterfly_4_lanes_proof param_4 param_3 param_2 param_1 param_0
  param).
by auto => /> *.
qed.

lemma polynomial____gs_butterfly_8_proof _lhs _rhs _zetas _zetas_qinv :
      (polynomial____gs_butterfly_8_spec _lhs _rhs _zetas _zetas_qinv).
proof.
hint +safety.
rewrite /polynomial____gs_butterfly_8_spec; proc.
conseq (_ : _ ==> valid trace_polynomial____gs_butterfly_8).
auto; ecall (montgomery_multiply_by_zeta_proof param_1 param_0 param).
by auto => /> *.
qed.

lemma polynomial____gs_butterfly_scaled_proof _a _b _zetas_f _zetas_f_qinv _f _f_qinv :
      (polynomial____gs_butterfly_scaled_spec _a _b _zetas_f _zetas_f_qinv _f _f_qinv).
proof.
hint +safety.
rewrite /polynomial____gs_butterfly_scaled_spec; proc.
conseq (_ : _ ==> valid trace_polynomial____gs_butterfly_scaled).
auto; ecall (montgomery_multiply_by_zeta_proof param_4 param_3 param_2).
auto; ecall (montgomery_multiply_by_zeta_proof param_1 param_0 param).
by auto => /> *.
qed.

lemma polynomial____invert_ntt_layers_0_to_4_proof _polynomial _b_polynomial _g :
      (polynomial____invert_ntt_layers_0_to_4_spec _polynomial _b_polynomial _g).
proof.
hint +safety.
rewrite /polynomial____invert_ntt_layers_0_to_4_spec; proc.
conseq (_ :
     0 <= g
  /\ g <= 3
  /\ b_polynomial = BArray1024.init_arr (W8.of_int 255)
  ==> BArray1024.is_init b_polynomial 0 (4 * 256)
   /\ valid trace_polynomial____invert_ntt_layers_0_to_4).
+ by move=> &hr />; rewrite -!(BI1024.is_init_full _ 1024) //.
auto; ecall (polynomial____gs_butterfly_proof param_78 param_77 param_76 param_75).
auto; ecall (polynomial____gs_butterfly_proof param_74 param_73 param_72 param_71).
auto; ecall (polynomial____gs_butterfly_proof param_70 param_69 param_68 param_67).
auto; ecall (polynomial____gs_butterfly_proof param_66 param_65 param_64 param_63).
auto; ecall (polynomial____gs_butterfly_proof param_62 param_61 param_60 param_59).
auto; ecall (polynomial____gs_butterfly_proof param_58 param_57 param_56 param_55).
auto; ecall (polynomial____gs_butterfly_proof param_54 param_53 param_52 param_51).
auto; ecall (polynomial____gs_butterfly_proof param_50 param_49 param_48 param_47).
auto; ecall (polynomial____gs_butterfly_8_proof param_46 param_45 param_44 param_43).
auto; ecall (polynomial____gs_butterfly_8_proof param_42 param_41 param_40 param_39).
auto; ecall (polynomial____gs_butterfly_8_proof param_38 param_37 param_36 param_35).
auto; ecall (polynomial____gs_butterfly_8_proof param_34 param_33 param_32 param_31).
auto; ecall (polynomial____gs_butterfly_4_proof param_30 param_29 param_28 param_27).
auto; ecall (polynomial____gs_butterfly_4_proof param_26 param_25 param_24 param_23).
auto; ecall (polynomial____gs_butterfly_4_proof param_22 param_21 param_20 param_19).
auto; ecall (polynomial____gs_butterfly_4_proof param_18 param_17 param_16 param_15).
auto; ecall (polynomial____gs_butterfly_2_proof param_14 param_13 param_12 param_11).
auto; ecall (polynomial____gs_butterfly_2_proof param_10 param_9 param_8 param_7).
auto; ecall (polynomial____gs_butterfly_2_proof param_6 param_5 param_4 param_3).
auto; ecall (polynomial____gs_butterfly_2_proof param_2 param_1 param_0 param).
case (g = 0); first by auto => /> *.
case (g = 1); first by auto => /> *.
case (g = 2); first by auto => /> *.
conseq (_ : g = 3 /\ b_polynomial = BArray1024.init_arr (W8.of_int 255) ==> _).
+ by move=> &hr /#.
by auto => /> *.
qed.

lemma polynomial____invert_ntt_layers_5_6_7_proof _polynomial _b_polynomial _j :
      (polynomial____invert_ntt_layers_5_6_7_spec _polynomial _b_polynomial _j).
proof.
hint +safety.
rewrite /polynomial____invert_ntt_layers_5_6_7_spec; proc.
conseq (_ :
     0 <= j
  /\ j <= 3
  /\ b_polynomial = BArray1024.init_arr (W8.of_int 255)
  ==> BArray1024.is_init b_polynomial 0 (4 * 256)
   /\ valid trace_polynomial____invert_ntt_layers_5_6_7).
+ by move=> &hr />; rewrite -!(BI1024.is_init_full _ 1024) //.
auto; ecall (polynomial____gs_butterfly_scaled_proof param_54 param_53 param_52 param_51 param_50
  param_49).
auto; ecall (polynomial____gs_butterfly_scaled_proof param_48 param_47 param_46 param_45 param_44
  param_43).
auto; ecall (polynomial____gs_butterfly_scaled_proof param_42 param_41 param_40 param_39 param_38
  param_37).
auto; ecall (polynomial____gs_butterfly_scaled_proof param_36 param_35 param_34 param_33 param_32
  param_31).
auto; ecall (polynomial____gs_butterfly_proof param_30 param_29 param_28 param_27).
auto; ecall (polynomial____gs_butterfly_proof param_26 param_25 param_24 param_23).
auto; ecall (polynomial____gs_butterfly_proof param_22 param_21 param_20 param_19).
auto; ecall (polynomial____gs_butterfly_proof param_18 param_17 param_16 param_15).
auto; ecall (polynomial____gs_butterfly_proof param_14 param_13 param_12 param_11).
auto; ecall (polynomial____gs_butterfly_proof param_10 param_9 param_8 param_7).
auto; ecall (polynomial____gs_butterfly_proof param_6 param_5 param_4 param_3).
auto; ecall (polynomial____gs_butterfly_proof param_2 param_1 param_0 param).
case (j = 0); first by auto => /> *.
case (j = 1); first by auto => /> *.
case (j = 2); first by auto => /> *.
conseq (_ : j = 3 /\ b_polynomial = BArray1024.init_arr (W8.of_int 255) ==> _).
+ by move=> &hr /#.
by auto => /> *.
qed.

lemma polynomial__invert_ntt_montgomery_proof _polynomial _b_polynomial :
      (polynomial__invert_ntt_montgomery_spec _polynomial _b_polynomial).
proof.
hint +safety.
rewrite /polynomial__invert_ntt_montgomery_spec; proc.
conseq (_ :
     b_polynomial = BArray1024.init_arr (W8.of_int 255)
  ==> BArray1024.is_init b_polynomial 0 1024
   /\ valid trace_polynomial__invert_ntt_montgomery).
+ by move=> &hr />; rewrite -!(BI1024.is_init_full _ 1024) //.
do 2! (unroll for ^while).
auto; ecall (polynomial____invert_ntt_layers_5_6_7_proof param_2 ((BArray1024.init_arr (W8.of_int 255))) param_1).
auto; ecall (polynomial____invert_ntt_layers_5_6_7_proof param_2 ((BArray1024.init_arr (W8.of_int 255))) param_1).
auto; ecall (polynomial____invert_ntt_layers_5_6_7_proof param_2 ((BArray1024.init_arr (W8.of_int 255))) param_1).
auto; ecall (polynomial____invert_ntt_layers_5_6_7_proof param_2 ((BArray1024.init_arr (W8.of_int 255))) param_1).
auto; ecall (polynomial____invert_ntt_layers_0_to_4_proof param_0 ((BArray1024.init_arr (W8.of_int 255))) param).
auto; ecall (polynomial____invert_ntt_layers_0_to_4_proof param_0 ((BArray1024.init_arr (W8.of_int 255))) param).
auto; ecall (polynomial____invert_ntt_layers_0_to_4_proof param_0 ((BArray1024.init_arr (W8.of_int 255))) param).
auto; ecall (polynomial____invert_ntt_layers_0_to_4_proof param_0 ((BArray1024.init_arr (W8.of_int 255))) param).
by auto => /> *.
qed.

lemma __lane_signs_proof _lanes : __lane_signs_spec _lanes.
proof.
hint +safety.
rewrite /__lane_signs_spec; proc.
by auto => />; rewrite -/(lane_signs _) lane_signs_ule.
qed.

(* the mask itself, for the scans of the challenge positions *)
lemma __lane_signs_exact _lanes :
  hoare [M.__lane_signs : lanes = _lanes
    ==> res.`1 = zeroextu64 (MOVEMASK_8u32 _lanes) /\ res.`1 \ule W64.of_int 255
     /\ valid res.`2].
proof.
hint +safety.
proc; auto => />; rewrite -lane_signs_movemask /=.
by rewrite -/(lane_signs _) lane_signs_ule.
qed.

(* the PEXT mask of the matrix A sampler: bit 4k+3 for each of the 8 lanes *)
lemma lane_signs_bit (i : int) :
  (W64.of_int 2290649224).[i] = (0 <= i < 32 /\ i %% 4 = 3).
proof.
rewrite W64.of_intwE /int_bit; case: (0 <= i < 64) => hi /=; last by smt().
have : i \in iota_ 0 64 by rewrite mem_iota /#.
rewrite -iotaredE /=; do 63! (case=> [-> // |]).
by move=> ->.
qed.

(* so PEXT with it gives a byte *)
lemma pext_lane_signs_ule (x : W64.t) :
  PEXT_64 x (W64.of_int 2290649224) \ule W64.of_int 255.
proof.
have hf : filter (fun i => (W64.of_int 2290649224).[i]) (iota_ 0 64)
          = mkseq (fun k => 4 * k + 3) 8.
+ rewrite (eq_filter _ (fun i => 0 <= i < 32 /\ i %% 4 = 3)) => [i /=|].
  + by rewrite lane_signs_bit.
  by rewrite -iotaredE /mkseq -iotaredE.
pose w := PEXT_64 x (W64.of_int 2290649224).
rewrite (_ : w = lane_signs w) 2:lane_signs_ule //.
apply W64.wordP => b hb.
rewrite /lane_signs /w W64.andwE (_ : 255 = 2 ^ 8 - 1) // W64.of_int_powm1 // hb.
rewrite /PEXT_64 /= hf.
case: (b < 8) => //= hb8.
by rewrite W64.get_bits2w // nth_default // size_map size_mkseq /#.
qed.

lemma matrix_A____bytestream_to_potential_coefficients_proof _bytestream _byte_shuffle
    _coefficient_mask :
  matrix_A____bytestream_to_potential_coefficients_spec _bytestream _byte_shuffle
    _coefficient_mask.
proof.
hint +safety.
rewrite /matrix_A____bytestream_to_potential_coefficients_spec; proc.
conseq (_ : _ ==> valid trace_matrix_A____bytestream_to_potential_coefficients).
by auto => /> *.
qed.

lemma matrix_A__rejection_sample_multiple_blocks_proof _polynomial _b_polynomial _randombytes
    _b_randombytes :
  matrix_A__rejection_sample_multiple_blocks_spec _polynomial _b_polynomial _randombytes
    _b_randombytes.
proof.
hint +safety.
rewrite /matrix_A__rejection_sample_multiple_blocks_spec; proc.
conseq (_ :
     b_randombytes = BArray848.init_arr (W8.of_int 255)
  ==> BArray1024.is_init b_polynomial 0 (W64.to_uint ((W64.of_int 4) * filled))
   /\ filled \ule (W64.of_int 256)
   /\ valid trace_matrix_A__rejection_sample_multiple_blocks).
+ by move=> &hr />; rewrite -!(BI848.is_init_full _ 848) //.
+ by move=> />.
have h01 : W64.zero <> W64.one by rewrite W64.to_uint_eq.
(* second phase: one candidate coefficient per three bytes *)
while (b_randombytes = BArray848.init_arr (W8.of_int 255)
    /\ to_uint filled <= 256 /\ BArray1024.is_init b_polynomial 0 (4 * to_uint filled)
    /\ to_uint input_offset <= 840
    /\ condition_loop = (to_uint filled < 256 /\ to_uint input_offset < 838)
    /\ valid trace_matrix_A__rejection_sample_multiple_blocks).
+ auto => /> &hr hle hinit hio hvalid hlt hlt2.
  have hf0 := W64.to_uint_cmp filled{hr}; have hi0 := W64.to_uint_cmp input_offset{hr}.
  have hi1 : to_uint (input_offset{hr} + W64.one) = to_uint input_offset{hr} + 1.
  + by rewrite W64.to_uintD_small /= /#.
  have hi2 : to_uint (input_offset{hr} + W64.of_int 2) = to_uint input_offset{hr} + 2.
  + by rewrite W64.to_uintD_small W64.of_uintK /= /#.
  have hi3 : to_uint (input_offset{hr} + W64.of_int 3) = to_uint input_offset{hr} + 3.
  + by rewrite W64.to_uintD_small W64.of_uintK /= /#.
  have hf1 : to_uint (filled{hr} + W64.one) = to_uint filled{hr} + 1.
  + by rewrite W64.to_uintD_small /= /#.
  have hs : BArray1024.is_init
      (BArray1024.set32d b_polynomial{hr} (to_uint filled{hr} * 4) (W32.of_int 4294967295))
      0 (4 * (to_uint filled{hr} + 1)).
  + by rewrite BI1024.is_init_set32d_in 1,2:/# /=; smt(BI1024.is_init_le0).
  rewrite ?W64.uleE ?W64.ultE hi1 hi2 hi3 hf1 /=.
  smt().
(* first phase: eight candidates per 24 bytes, the good ones packed by a
   VPERMD and stored with one 32-byte write; 32 windows, so the polynomial
   never overflows *)
wp.
while (b_randombytes = BArray848.init_arr (W8.of_int 255)
    /\ to_uint bytes_filled <= 1024 /\ to_uint bytes_filled %% 4 = 0
    /\ BArray1024.is_init b_polynomial 0 (to_uint bytes_filled)
    /\ to_uint input_offset %% 24 = 0 /\ to_uint input_offset <= 768
    /\ 3 * to_uint bytes_filled <= 4 * to_uint input_offset
    /\ condition_loop = (to_uint input_offset < 768)
    /\ lane_signs = W64.of_int 2290649224
    /\ valid trace_matrix_A__rejection_sample_multiple_blocks).
+ auto; ecall (matrix_A____bytestream_to_potential_coefficients_proof param_1 param_0 param).
  auto => /> &hr hle hmod hinit himod hio h34 hvalid hlt r hv.
  rewrite /SLH64.protect_64.
  have := pext_lane_signs_ule (zeroextu64 (MOVEMASK_32u8 (VPCMPGT_8u32 modulus{hr} r.`1))).
  move: (PEXT_64 _ _) => g hg.
  have {hg} hg : to_uint g < 256 by move: hg; rewrite W64.uleE /#.
  have hg0 := W64.to_uint_cmp g.
  (* the byte mask of the comparison counts 4 per accepted candidate *)
  have [n [hn hp]] := to_uint_popcnt_movemask_cmp modulus{hr} r.`1.
  move: (POPCNT_64 _).`6 hp => p hp.
  have hb0 := W64.to_uint_cmp bytes_filled{hr}.
  have hi0 := W64.to_uint_cmp input_offset{hr}.
  have hio744 : to_uint input_offset{hr} <= 744 by smt().
  have hio3 : to_uint input_offset{hr} + 32 <= 848 by smt().
  have hbf : to_uint bytes_filled{hr} + 32 <= 1024 by smt().
  have hb : to_uint (bytes_filled{hr} + p) = to_uint bytes_filled{hr} + 4 * n.
  + by rewrite W64.to_uintD_small hp /#.
  have hin : to_uint (input_offset{hr} + W64.of_int 24) = to_uint input_offset{hr} + 24.
  + by rewrite W64.to_uintD_small W64.of_uintK /= /#.
  have hg8 : to_uint (W64.of_int 8 * g) = 8 * to_uint g.
  + by rewrite W64.to_uintM_small W64.of_uintK /= /#.
  (* the 32 bytes written, of which the first 4 * n hold coefficients *)
  have hA : BArray1024.is_init
      (BArray1024.set256d b_polynomial{hr} (to_uint bytes_filled{hr})
         (W256.of_int
            115792089237316195423570985008687907853269984665640564039457584007913129639935))
      0 (to_uint bytes_filled{hr} + 32).
  + by rewrite BI1024.is_init_set256d_in 1,2:/# /= hinit /=; smt(BI1024.is_init_le0).
  have hB : BArray1024.is_init
      (BArray1024.set256d b_polynomial{hr} (to_uint bytes_filled{hr})
         (W256.of_int
            115792089237316195423570985008687907853269984665640564039457584007913129639935))
      0 (to_uint bytes_filled{hr} + 4 * n).
  + by apply (BI1024.is_init_sub _ 0 (to_uint bytes_filled{hr} + 32)) => // /#.
  rewrite ?W64.uleE ?W64.ultE hb hin hg8 /=.
  smt().
(* between the phases: the count of coefficients is the count of bytes over
   four, and the second loop runs when the polynomial and the input allow *)
auto => />.
move=> b0 bf0 cl0 io0 tr0 hcl hle hmod hinit himod hio h34 hfalse hv.
rewrite !W64.ultE ?W64.uleE !W64.shr_div !W64.of_uintK W8.of_uintK /=.
have hbf : 4 * (to_uint bf0 %/ 4) = to_uint bf0 by smt().
rewrite hbf.
have hexit : forall (b1 : BArray1024.t) (f0 : W64.t), to_uint f0 <= 256 =>
    BArray1024.is_init b1 0 (4 * to_uint f0) =>
    BArray1024.is_init b1 0 (to_uint (W64.of_int 4 * f0)) /\ (f0 \ule W64.of_int 256).
+ by move=> b1 f0 hf hb; rewrite to_uint_mul4 1:/# W64.uleE /=.
smt().
qed.

lemma matrix_A__rejection_sample_one_block_proof _polynomial _b_polynomial _filled _block _b_block :
  matrix_A__rejection_sample_one_block_spec _polynomial _b_polynomial _filled _block _b_block.
proof.
hint +safety.
rewrite /matrix_A__rejection_sample_one_block_spec; proc.
conseq (_ :
     b_block = BArray168.init_arr (W8.of_int 255)
  /\ BArray1024.is_init b_polynomial 0 (4 * to_uint filled)
  /\ to_uint filled <= 256
  ==> BArray1024.is_init b_polynomial 0 (W64.to_uint ((W64.of_int 4) * filled))
   /\ filled \ule (W64.of_int 256)
   /\ valid trace_matrix_A__rejection_sample_one_block).
+ move=> &hr /> hb hinit hle.
  move: hle hinit; rewrite W64.uleE /= => hle; rewrite to_uint_mul4 1:/# => hinit.
  by rewrite -(BI168.is_init_full _ 168) // hb.
+ by move=> />.
(* coefficients are read three bytes at a time from the block and kept when
   below the modulus, until the polynomial is full or the block exhausted *)
while (b_block = BArray168.init_arr (W8.of_int 255)
    /\ to_uint filled <= 256 /\ BArray1024.is_init b_polynomial 0 (4 * to_uint filled)
    /\ to_uint block_offset %% 3 = 0 /\ to_uint block_offset <= 168
    /\ condition_loop = (to_uint filled < 256 /\ to_uint block_offset < 168)
    /\ valid trace_matrix_A__rejection_sample_one_block).
+ auto => /> &hr hle hinit hmod hbo hvalid hlt hlt2.
  have hf0 := W64.to_uint_cmp filled{hr}; have hb0 := W64.to_uint_cmp block_offset{hr}.
  have h1 : to_uint (block_offset{hr} + W64.of_int 1) = to_uint block_offset{hr} + 1.
  + by rewrite W64.to_uintD_small W64.of_uintK /= /#.
  have h2 : to_uint (block_offset{hr} + W64.of_int 1 + W64.of_int 1) = to_uint block_offset{hr} + 2.
  + by rewrite W64.to_uintD_small h1 W64.of_uintK /= /#.
  have h3 : to_uint (block_offset{hr} + W64.of_int 1 + W64.of_int 1 + W64.of_int 1)
            = to_uint block_offset{hr} + 3.
  + by rewrite W64.to_uintD_small h2 W64.of_uintK /= /#.
  have hf : to_uint (filled{hr} + W64.of_int 1) = to_uint filled{hr} + 1.
  + by rewrite W64.to_uintD_small W64.of_uintK /= /#.
  rewrite ?W64.uleE ?W64.ultE ?h1 ?h2 ?h3 ?hf /=.
  rewrite BI1024.is_init_set32d_in 1,2:/# /=.
  have h01 : W8.zero <> W8.one by rewrite W8.to_uint_eq.
  smt(BI1024.is_init_le0).
auto => /> &hr hle hinit.
have h01 : W8.zero <> W8.one by rewrite W8.to_uint_eq.
rewrite ?W64.uleE /= to_uint_mul4 1:/#.
by split => hc; (split; first smt()); move=> *; rewrite to_uint_mul4 1:/# W64.uleE /= /#.
qed.

lemma matrix_A____shake128_squeeze_multiple_blocks_4x_proof _state _b_state _b0 _b_b0 _b1 _b_b1 _b2 _b_b2 _b3 _b_b3 :
      (matrix_A____shake128_squeeze_multiple_blocks_4x_spec _state _b_state
      _b0 _b_b0 _b1 _b_b1 _b2 _b_b2 _b3 _b_b3).
proof.
hint +safety.
rewrite /matrix_A____shake128_squeeze_multiple_blocks_4x_spec; proc.
conseq (_ :
     b_state = BArray800.init_arr (W8.of_int 255)
  ==> BArray800.is_init b_state 0 (32 * 25)
   /\ BArray848.is_init b_b0 0 ((5 * 168) + 8)
   /\ BArray848.is_init b_b1 0 ((5 * 168) + 8)
   /\ BArray848.is_init b_b2 0 ((5 * 168) + 8)
   /\ BArray848.is_init b_b3 0 ((5 * 168) + 8)
   /\ valid trace_matrix_A____shake128_squeeze_multiple_blocks_4x).
+ by move=> &hr />; rewrite -!(BI800.is_init_full _ 800) //.
+ by move=> />.
unroll for ^while.
auto; ecall (shake128_squeezeblock4x_proof param_3 ((BArray800.init_arr (W8.of_int 255))) param_2 b_param_2 param_1 b_param_1 param_0 b_param_0 param b_param).
auto; ecall (shake128_squeezeblock4x_proof param_3 ((BArray800.init_arr (W8.of_int 255))) param_2 b_param_2 param_1 b_param_1 param_0 b_param_0 param b_param).
auto; ecall (shake128_squeezeblock4x_proof param_3 ((BArray800.init_arr (W8.of_int 255))) param_2 b_param_2 param_1 b_param_1 param_0 b_param_0 param b_param).
auto; ecall (shake128_squeezeblock4x_proof param_3 ((BArray800.init_arr (W8.of_int 255))) param_2 b_param_2 param_1 b_param_1 param_0 b_param_0 param b_param).
auto; ecall (shake128_squeezeblock4x_proof param_3 ((BArray800.init_arr (W8.of_int 255))) param_2 b_param_2 param_1 b_param_1 param_0 b_param_0 param b_param).
by auto => /> *.
qed.

lemma matrix_A____sample_4_polynomials_proof _rho _b_rho _domain_separators _b_domain_separators :
  matrix_A____sample_4_polynomials_spec _rho _b_rho _domain_separators _b_domain_separators.
proof.
hint +safety.
rewrite /matrix_A____sample_4_polynomials_spec; proc.
have h01 : W32.zero <> W32.one by rewrite W32.to_uint_eq.
(* a polynomial is complete once its count of coefficients reaches 256 *)
have hfull : forall (b : BArray1024.t) (f : W64.t),
    BArray1024.is_init b 0 (to_uint (W64.of_int 4 * f)) => f \ule W64.of_int 256 =>
    !(f \ult W64.of_int 256) => BArray1024.is_init b 0 1024.
+ move=> b f hb; rewrite W64.uleE W64.ultE /= => hle hlt.
  by move: hb; rewrite to_uint_mul4 1:/# => hb; smt().
(* the first five blocks of each buffer are squeezed at once *)
seq 159 : (b_buf0 = BArray848.init_arr (W8.of_int 255) /\ b_buf1 = BArray848.init_arr (W8.of_int 255)
    /\ b_buf2 = BArray848.init_arr (W8.of_int 255) /\ b_buf3 = BArray848.init_arr (W8.of_int 255)
    /\ valid trace_matrix_A____sample_4_polynomials).
+ conseq (_ : _ ==> BArray848.is_init b_buf0 0 848 /\ BArray848.is_init b_buf1 0 848
             /\ BArray848.is_init b_buf2 0 848 /\ BArray848.is_init b_buf3 0 848
             /\ valid trace_matrix_A____sample_4_polynomials).
  + by move=> /> *; rewrite -!(BI848.is_init_full _ 848) //.
  auto; ecall (matrix_A____shake128_squeeze_multiple_blocks_4x_proof param_6
                (BArray800.init_arr (W8.of_int 255)) param_5 b_param_18 param_4 b_param_17
                param_3 b_param_16 param_2 b_param_15).
  auto; ecall (shake128_absorb_34_4x_proof param_1 b_param_19 param_0
                (BArray32.init_arr (W8.of_int 255)) param (BArray8.init_arr (W8.of_int 255))).
  by auto => /> *; smt().
(* the loop squeezes one more block per polynomial and extends each one; it
   stops when the four are complete *)
while (b_buf0 = BArray848.init_arr (W8.of_int 255) /\ b_buf1 = BArray848.init_arr (W8.of_int 255)
    /\ b_buf2 = BArray848.init_arr (W8.of_int 255) /\ b_buf3 = BArray848.init_arr (W8.of_int 255)
    /\ BArray1024.is_init b_polynomial0 0 (to_uint (W64.of_int 4 * filled0))
    /\ filled0 \ule W64.of_int 256
    /\ BArray1024.is_init b_polynomial1 0 (to_uint (W64.of_int 4 * filled1))
    /\ filled1 \ule W64.of_int 256
    /\ BArray1024.is_init b_polynomial2 0 (to_uint (W64.of_int 4 * filled2))
    /\ filled2 \ule W64.of_int 256
    /\ BArray1024.is_init b_polynomial3 0 (to_uint (W64.of_int 4 * filled3))
    /\ filled3 \ule W64.of_int 256
    /\ (stop_sampling = W32.zero \/ stop_sampling = W32.one)
    /\ (stop_sampling = W32.one =>
          !(filled0 \ult W64.of_int 256) /\ !(filled1 \ult W64.of_int 256)
          /\ !(filled2 \ult W64.of_int 256) /\ !(filled3 \ult W64.of_int 256))
    /\ valid trace_matrix_A____sample_4_polynomials).
+ seq 31 : (b_buf0 = BArray848.init_arr (W8.of_int 255) /\ b_buf1 = BArray848.init_arr (W8.of_int 255)
      /\ b_buf2 = BArray848.init_arr (W8.of_int 255) /\ b_buf3 = BArray848.init_arr (W8.of_int 255)
      /\ BArray1024.is_init b_polynomial0 0 (to_uint (W64.of_int 4 * filled0))
      /\ filled0 \ule W64.of_int 256
      /\ BArray1024.is_init b_polynomial1 0 (to_uint (W64.of_int 4 * filled1))
      /\ filled1 \ule W64.of_int 256
      /\ BArray1024.is_init b_polynomial2 0 (to_uint (W64.of_int 4 * filled2))
      /\ filled2 \ule W64.of_int 256
      /\ BArray1024.is_init b_polynomial3 0 (to_uint (W64.of_int 4 * filled3))
      /\ filled3 \ule W64.of_int 256
      /\ valid trace_matrix_A____sample_4_polynomials).
  + auto; ecall (shake128_squeezeblock4x_proof param_19 (BArray800.init_arr (W8.of_int 255))
                   param_18 b_param_10 param_17 b_param_9 param_16 b_param_8 param_15 b_param_7).
    by auto => /> *; smt().
  seq 16 : (b_buf0 = BArray848.init_arr (W8.of_int 255) /\ b_buf1 = BArray848.init_arr (W8.of_int 255)
      /\ b_buf2 = BArray848.init_arr (W8.of_int 255) /\ b_buf3 = BArray848.init_arr (W8.of_int 255)
      /\ BArray1024.is_init b_polynomial0 0 (to_uint (W64.of_int 4 * filled0))
      /\ filled0 \ule W64.of_int 256
      /\ BArray1024.is_init b_polynomial1 0 (to_uint (W64.of_int 4 * filled1))
      /\ filled1 \ule W64.of_int 256
      /\ BArray1024.is_init b_polynomial2 0 (to_uint (W64.of_int 4 * filled2))
      /\ filled2 \ule W64.of_int 256
      /\ BArray1024.is_init b_polynomial3 0 (to_uint (W64.of_int 4 * filled3))
      /\ filled3 \ule W64.of_int 256
      /\ valid trace_matrix_A____sample_4_polynomials).
  + auto; ecall (matrix_A__rejection_sample_one_block_proof param_22 b_param_6 param_21 param_20 b_param_5).
    by auto => /> *; rewrite SBI848_168.get_sub_init_arr //=; smt().
  seq 16 : (b_buf0 = BArray848.init_arr (W8.of_int 255) /\ b_buf1 = BArray848.init_arr (W8.of_int 255)
      /\ b_buf2 = BArray848.init_arr (W8.of_int 255) /\ b_buf3 = BArray848.init_arr (W8.of_int 255)
      /\ BArray1024.is_init b_polynomial0 0 (to_uint (W64.of_int 4 * filled0))
      /\ filled0 \ule W64.of_int 256
      /\ BArray1024.is_init b_polynomial1 0 (to_uint (W64.of_int 4 * filled1))
      /\ filled1 \ule W64.of_int 256
      /\ BArray1024.is_init b_polynomial2 0 (to_uint (W64.of_int 4 * filled2))
      /\ filled2 \ule W64.of_int 256
      /\ BArray1024.is_init b_polynomial3 0 (to_uint (W64.of_int 4 * filled3))
      /\ filled3 \ule W64.of_int 256
      /\ valid trace_matrix_A____sample_4_polynomials).
  + auto; ecall (matrix_A__rejection_sample_one_block_proof param_25 b_param_4 param_24 param_23 b_param_3).
    by auto => /> *; rewrite SBI848_168.get_sub_init_arr //=; smt().
  seq 16 : (b_buf0 = BArray848.init_arr (W8.of_int 255) /\ b_buf1 = BArray848.init_arr (W8.of_int 255)
      /\ b_buf2 = BArray848.init_arr (W8.of_int 255) /\ b_buf3 = BArray848.init_arr (W8.of_int 255)
      /\ BArray1024.is_init b_polynomial0 0 (to_uint (W64.of_int 4 * filled0))
      /\ filled0 \ule W64.of_int 256
      /\ BArray1024.is_init b_polynomial1 0 (to_uint (W64.of_int 4 * filled1))
      /\ filled1 \ule W64.of_int 256
      /\ BArray1024.is_init b_polynomial2 0 (to_uint (W64.of_int 4 * filled2))
      /\ filled2 \ule W64.of_int 256
      /\ BArray1024.is_init b_polynomial3 0 (to_uint (W64.of_int 4 * filled3))
      /\ filled3 \ule W64.of_int 256
      /\ valid trace_matrix_A____sample_4_polynomials).
  + auto; ecall (matrix_A__rejection_sample_one_block_proof param_28 b_param_2 param_27 param_26 b_param_1).
    by auto => /> *; rewrite SBI848_168.get_sub_init_arr //=; smt().
  auto; ecall (matrix_A__rejection_sample_one_block_proof param_31 b_param_0 param_30 param_29 b_param).
  by auto => /> *; rewrite SBI848_168.get_sub_init_arr //=; smt().
(* the first blocks are consumed in full *)
auto; ecall (matrix_A__rejection_sample_multiple_blocks_proof param_14 b_param_11 param_13
               (BArray848.init_arr (W8.of_int 255))).
auto; ecall (matrix_A__rejection_sample_multiple_blocks_proof param_12 b_param_12 param_11
               (BArray848.init_arr (W8.of_int 255))).
auto; ecall (matrix_A__rejection_sample_multiple_blocks_proof param_10 b_param_13 param_9
               (BArray848.init_arr (W8.of_int 255))).
auto; ecall (matrix_A__rejection_sample_multiple_blocks_proof param_8 b_param_14 param_7
               (BArray848.init_arr (W8.of_int 255))).
by auto => /> *; smt().
qed.

lemma sample____challenge_proof _output_challenge _b_output_challenge _seed _b_seed :
  sample____challenge_spec _output_challenge _b_output_challenge _seed _b_seed.
proof.
hint +safety.
rewrite /sample____challenge_spec; proc.
have hz0 : to_uint W64.zero = 0 by done.
have h8 : to_uint (W64.of_int 8) = 8 by rewrite W64.of_uintK /=.
have h196 : to_uint (W64.of_int 196) = 196 by rewrite W64.of_uintK /=.
have h136 : to_uint (W64.of_int 136) = 136 by rewrite W64.of_uintK /=.
(* a coefficient write inside a fully initialised polynomial keeps it so *)
have hset : forall (b : BArray1024.t) (j : int), 0 <= j => j + 4 <= 1024 =>
    BArray1024.is_init b 0 1024 =>
    BArray1024.is_init (BArray1024.set32d b j (W32.of_int 4294967295)) 0 1024.
+ move=> b j hj0 hj1 hb; rewrite BI1024.is_init_set32d_in // /=.
  by split; apply (BI1024.is_init_sub _ 0 1024) => // /#.
(* the main loop swaps the coefficient at i with the one at a sampled
   position; the polynomial is fully initialised from the start *)
while (196 <= to_uint i /\ to_uint i <= 256 /\ condition_loop = (to_uint i < 256)
    /\ to_uint xof_offset <= 136
    /\ BArray1024.is_init b_output_challenge 0 1024 /\ valid trace_sample____challenge
      /\ BArray224.is_init b_state 0 200).
+ (* refill the block when exhausted *)
  seq 3 : (196 <= to_uint i /\ to_uint i < 256 /\ to_uint xof_offset < 136
      /\ BArray1024.is_init b_output_challenge 0 1024 /\ valid trace_sample____challenge
      /\ BArray224.is_init b_state 0 200).
  + seq 2 : (196 <= to_uint i /\ to_uint i < 256 /\ to_uint xof_offset <= 136
        /\ condition_refill = (W64.of_int 136 \ule xof_offset)
        /\ BArray1024.is_init b_output_challenge 0 1024 /\ valid trace_sample____challenge
      /\ BArray224.is_init b_state 0 200).
    + by auto => /> /#.
    if.
    + auto; ecall (shake256_squeezeblock_proof param_4 b_param
                     param_3 (BArray136.init_arr (W8.of_int 255))).
      by auto => /> *; smt().
    by auto => /> &hr hi1 hi2 hxo hinit hv; rewrite W64.uleE h136 /= => hlt /#.
  (* read one byte *)
  seq 5 : (196 <= to_uint i /\ to_uint i < 256 /\ to_uint xof_offset <= 136
      /\ to_uint sample_at < 256
      /\ BArray1024.is_init b_output_challenge 0 1024 /\ valid trace_sample____challenge
      /\ BArray224.is_init b_state 0 200).
  + auto => /> &hr hi1 hi2 hxo hinit hv.
    have hx1 : to_uint (xof_offset{hr} + W64.one) = to_uint xof_offset{hr} + 1.
    + by rewrite W64.to_uintD_small /= /#.
    rewrite /SLH64.protect_64 /zeroextu64 W64.of_uintK hx1 /=.
    have := W64.to_uint_cmp xof_offset{hr}.
    by have /= := W8.to_uint_cmp xof_block{hr}.[to_uint xof_offset{hr}]; smt().
  (* resample while the position exceeds i *)
  seq 1 : (196 <= to_uint i /\ to_uint i < 256 /\ to_uint xof_offset <= 136
      /\ to_uint sample_at < 256
      /\ BArray1024.is_init b_output_challenge 0 1024 /\ valid trace_sample____challenge
      /\ BArray224.is_init b_state 0 200).
  + while (196 <= to_uint i /\ to_uint i < 256 /\ to_uint xof_offset <= 136
        /\ to_uint sample_at < 256
        /\ BArray1024.is_init b_output_challenge 0 1024 /\ valid trace_sample____challenge
      /\ BArray224.is_init b_state 0 200).
    + seq 3 : (196 <= to_uint i /\ to_uint i < 256 /\ to_uint xof_offset < 136
          /\ BArray1024.is_init b_output_challenge 0 1024 /\ valid trace_sample____challenge
      /\ BArray224.is_init b_state 0 200).
      + seq 2 : (196 <= to_uint i /\ to_uint i < 256 /\ to_uint xof_offset <= 136
            /\ condition_refill = (W64.of_int 136 \ule xof_offset)
            /\ BArray1024.is_init b_output_challenge 0 1024 /\ valid trace_sample____challenge
      /\ BArray224.is_init b_state 0 200).
        + by auto => /> /#.
        if.
        + auto; ecall (shake256_squeezeblock_proof param_4 b_param
                         param_3 (BArray136.init_arr (W8.of_int 255))).
          by auto => /> *; smt().
        by auto => /> &hr hi1 hi2 hxo hinit hv; rewrite W64.uleE h136 /= => hlt /#.
      auto => /> &hr hi1 hi2 hxo hinit hv.
      have hx1 : to_uint (xof_offset{hr} + W64.one) = to_uint xof_offset{hr} + 1.
      + by rewrite W64.to_uintD_small /= /#.
      rewrite /SLH64.protect_64 /zeroextu64 W64.of_uintK hx1 /=.
      have := W64.to_uint_cmp xof_offset{hr}.
      by have /= := W8.to_uint_cmp xof_block{hr}.[to_uint xof_offset{hr}]; smt().
    by auto => /> /#.
  (* the swap *)
  auto => /> &hr hi1 hi2 hxo hsa hinit hv.
  have hsa0 := W64.to_uint_cmp sample_at{hr}.
  have hi : to_uint (i{hr} + W64.one) = to_uint i{hr} + 1 by rewrite W64.to_uintD_small /= /#.
  have hs1 : BArray1024.is_init
      (BArray1024.set32d b_output_challenge{hr} (to_uint i{hr} * 4) (W32.of_int 4294967295))
      0 1024.
  + by apply hset => // /#.
  have hs2 : BArray1024.is_init
      (BArray1024.set32d
         (BArray1024.set32d b_output_challenge{hr} (to_uint i{hr} * 4) (W32.of_int 4294967295))
         (to_uint sample_at{hr} * 4) (W32.of_int 4294967295))
      0 1024.
  + by apply hset => // /#.
  have hs3 : BArray1024.is_init b_output_challenge{hr} (to_uint sample_at{hr} * 4) 4.
  + by apply (BI1024.is_init_sub _ 0 1024) => // /#.
  rewrite W64.ultE hi /=.
  smt(W64.to_uint_cmp).
(* absorb the seed, squeeze the first block *)
auto; ecall (shake256_squeezeblock_proof param_2 b_param_1 param_1 b_param_0).
auto; ecall (shake256_absorb_commitment_hash_proof param_0 b_param_2 param
               (BArray64.init_arr (W8.of_int 255))).
(* the polynomial is zeroed 32 bytes at a time *)
wp.
while (to_uint i <= 1024 /\ to_uint i %% 32 = 0
    /\ BArray1024.is_init b_output_challenge 0 (to_uint i) /\ valid trace_sample____challenge).
+ auto => /> &hr hle hmod hinit hv hlt.
  move: hlt; rewrite W64.ultE /= => hlt.
  have hi0 := W64.to_uint_cmp i{hr}.
  have hi : to_uint (i{hr} + W64.of_int 32) = to_uint i{hr} + 32.
  + by rewrite W64.to_uintD_small W64.of_uintK /= /#.
  have hs : BArray1024.is_init
      (BArray1024.set256d b_output_challenge{hr} (to_uint i{hr})
         (W256.of_int 115792089237316195423570985008687907853269984665640564039457584007913129639935))
      0 (to_uint i{hr} + 32).
  + by rewrite BI1024.is_init_set256d_in 1,2:/# /=; smt(BI1024.is_init_le0).
  rewrite hi /=; smt(W64.to_uint_cmp).
(* at the exit of the zeroing loop the polynomial is complete *)
auto => /> hseed b0 i0 tr0 hge hle hmod hinit hv r0 _ _ r1 _ _ _.
by move: hge; rewrite W64.ultE /= => hge; smt().
qed.

(* the challenge has exactly tau non-zero coefficients: each step of the
   main loop sets one more coefficient, among those above i all zero *)
lemma sample____challenge_cnz : hoare [M.sample____challenge : true ==> cnz res.`1 = 60].
proof.
hint +safety.
proc.
while (196 <= to_uint i <= 256 /\ condition_loop = (to_uint i < 256)
    /\ (forall k, to_uint i <= k < 256 => BArray1024.get32 output_challenge k = W32.zero)
    /\ cnz output_challenge = to_uint i - 196
      /\ BArray224.is_init b_state 0 200).
+ (* refill and sample, until the position is at most i *)
  seq 8 : (196 <= to_uint i < 256
      /\ (forall k, to_uint i <= k < 256 => BArray1024.get32 output_challenge k = W32.zero)
      /\ cnz output_challenge = to_uint i - 196 /\ condition_resample = (i \ult sample_at)
      /\ BArray224.is_init b_state 0 200).
  + sp; wp; if.
    + wp; ecall (shake256_squeezeblock_proof param_4 b_param
                   param_3 (BArray136.init_arr (W8.of_int 255))).
      by auto => /> /#.
    by auto => /> /#.
  seq 1 : (196 <= to_uint i < 256
      /\ (forall k, to_uint i <= k < 256 => BArray1024.get32 output_challenge k = W32.zero)
      /\ cnz output_challenge = to_uint i - 196 /\ !(i \ult sample_at)
      /\ BArray224.is_init b_state 0 200).
  + while (196 <= to_uint i < 256
        /\ (forall k, to_uint i <= k < 256 => BArray1024.get32 output_challenge k = W32.zero)
        /\ cnz output_challenge = to_uint i - 196 /\ condition_resample = (i \ult sample_at)
      /\ BArray224.is_init b_state 0 200).
    + sp; wp; if.
      + wp; ecall (shake256_squeezeblock_proof param_4 b_param
                     param_3 (BArray136.init_arr (W8.of_int 255))).
        by auto => /> /#.
      by auto => /> /#.
    by auto => /> /#.
  (* the swap: c[i] <- c[s], c[s] <- +-1, with c[i] = 0 and s <= i *)
  auto => /> &hr hi0 hi1 hz hc; rewrite W64.ultE => /lezNgt hs _.
  have hs0 := W64.to_uint_cmp sample_at{hr}.
  have hi : to_uint (i{hr} + W64.one) = to_uint i{hr} + 1 by rewrite W64.to_uintD_small /= /#.
  pose c := BArray1024.get32 output_challenge{hr} (to_uint sample_at{hr}).
  pose c1 := BArray1024.set32 output_challenge{hr} (to_uint i{hr}) c.
  have hc1 : forall k, BArray1024.get32 c1 k
    = if to_uint i{hr} = k then c else BArray1024.get32 output_challenge{hr} k.
  + by move=> k; rewrite /c1 BArray1024.get_set32E 1,2:/#.
  rewrite W64.ultE hi /=.
  split; 1: smt().
  split => [k hk1 hk2 | ].
  + by rewrite BArray1024.get_set32E 1,2:/# ifF 1:/# hc1 ifF 1:/#; apply hz => /#.
  rewrite /cnz (size_ipos_upd (fun k => BArray1024.get32 c1 k <> W32.zero) _ 256
    (to_uint sample_at{hr})) 1:/#.
  + by move=> k hk /=; rewrite BArray1024.get_set32E 1,2:/# ifF 1:/#.
  rewrite (size_ipos_upd (fun k => BArray1024.get32 output_challenge{hr} k <> W32.zero) _ 256
    (to_uint i{hr})) 1:/#.
  + by move=> k hk /=; rewrite hc1 ifF 1:/#.
  rewrite /= BArray1024.get_set32E 1,2:/# /=.
  have hv := sign_nz (truncateu32 signs{hr}).
  rewrite (BArray1024.get_set32E c1 (to_uint sample_at{hr})) 1,2:/# /= hv /=.
  rewrite hz 1:/# /= hc1 (_ : (if to_uint i{hr} = to_uint sample_at{hr} then c
    else BArray1024.get32 output_challenge{hr} (to_uint sample_at{hr})) = c) 1:/#.
  by rewrite -/(cnz output_challenge{hr}) hc /b2i; ring.
(* absorb the seed, squeeze the first block *)
wp; ecall (shake256_squeezeblock_proof param_2 b_param_1 param_1 b_param_0).
wp; ecall (shake256_absorb_commitment_hash_proof param_0 b_param_2 param
             (BArray64.init_arr (W8.of_int 255))).
(* the polynomial is zeroed 32 bytes at a time *)
wp; while (to_uint i <= 1024 /\ to_uint i %% 32 = 0 /\ zeros_256 = W256.zero
    /\ forall b, 0 <= b < to_uint i => output_challenge.[b] = W8.zero).
+ auto => /> &hr hle hmod hz; rewrite W64.ultE /= => hlt.
  have hi : to_uint (i{hr} + W64.of_int 32) = to_uint i{hr} + 32.
  + by rewrite W64.to_uintD_small W64.of_uintK /= /#.
  rewrite hi; do 2! (split; 1: smt()).
  move=> b hb0 hb1; rewrite BArray1024.get8_set256dE.
  case: (to_uint i{hr} <= b < to_uint i{hr} + 32 /\ 0 <= b < 1024) => h.
  + by apply W8.wordP => x hx; rewrite W32u8.bits8iE // W256.zerowE W8.zerowE.
  by apply hz => /#.
auto => /> &hr; split => [/# | ii oc0]; rewrite W64.ultE /= => hge hle _ hz r0 _ _ r1 _ _ _.
have hz32 : forall k, 0 <= k < 256 => BArray1024.get32 oc0 k = W32.zero.
+ by move=> k hk; apply get32_zero => b hb; apply hz => /#.
split.
+ split => [k hk1 hk2 | ]; 1: by apply hz32 => /#.
  by rewrite /cnz (ipos_none _ 0 256) // ipos0.
by move=> bs c1 i1 oc1 _ hi1 hi2 hlt _ -> _; smt().
qed.

(* the entries of the positions written so far, [0, np) and [nm, tau):
   initialised, each a coefficient index *)
op slots (p b : BArray244.t) (np nm : int) =
  forall m, (0 <= m < np \/ nm <= m < 60) =>
    BArray244.is_init b (4 * m) 4 /\ to_uint (BArray244.get32 p m) < 256.

(* what the products need from the positions: tau coefficient indices, and
   at index tau the number of +1, at most tau *)
op pos_ok (p : BArray244.t) =
  (forall m, 0 <= m < 60 => to_uint (BArray244.get32 p m) <= 256)
  /\ to_uint (BArray244.get32 p 60) <= 60.

lemma slots_set (p b : BArray244.t) (np nm np' nm' n : int) (v : W32.t) :
  slots p b np nm => 0 <= n < 61 => to_uint v < 256 =>
  (forall m, (0 <= m < np' \/ nm' <= m < 60) => m = n \/ (0 <= m < np \/ nm <= m < 60)) =>
  slots (BArray244.set32 p n v) (BArray244.set32d b (4 * n) (W32.of_int 4294967295)) np' nm'.
proof.
move=> hs hn hv hcov m /hcov [-> | hm].
+ by rewrite BArray244.get_set32E 1,2:/# /= BI244.is_init_set32d_sub.
have [hi hp] := hs m hm.
rewrite BArray244.get_set32E 1,2:/#.
case: (n = m) => [-> /= | hnm /=]; 1: by rewrite BI244.is_init_set32d_sub.
by rewrite BI244.is_init_set32d_out 1:/# hi hp.
qed.

(* The scans of the challenge: with exactly tau non-zero coefficients, the
   +1 fill [0, n_plus) and the -1 fill [n_minus, tau) without meeting, and
   the two ranges cover [0, tau) at the end. The contract cannot state the
   count of non-zero coefficients: this lemma is the contract of the
   procedure. *)
lemma polynomial____challenge_positions_proof _challenge _b_challenge :
  hoare [M.polynomial____challenge_positions :
    challenge = _challenge /\ b_challenge = _b_challenge
    /\ BArray1024.is_init _b_challenge 0 1024 /\ cnz _challenge = 60
    ==> BArray244.is_init res.`2 0 244 /\ valid res.`3 /\ pos_ok res.`1].
proof.
hint +safety.
proc.
pose Pp := fun k => 0 < W32.to_sint (BArray1024.get32 _challenge k).
pose Pm := fun k => W32.to_sint (BArray1024.get32 _challenge k) < 0.
have hsum : cnz _challenge = size (ipos Pp 256) + size (ipos Pm 256) by exact: cnz_sign.
have hmono : forall (P : int -> bool) a, 0 <= a <= 256 => size (ipos P a) <= size (ipos P 256).
+ by move=> P a ha; apply size_ipos_mono.
seq 15 : (j = 256 /\ challenge = _challenge /\ cnz _challenge = 60
    /\ to_uint n_plus = size (ipos Pp 256) /\ n_minus = 60 - size (ipos Pm 256)
    /\ slots positions b_positions (to_uint n_plus) n_minus
    /\ valid trace_polynomial____challenge_positions).
+ wp; while (0 <= j <= 256 /\ j %% 8 = 0 /\ offset = 4 * j /\ condition_group = (offset < 1024)
      /\ challenge = _challenge /\ zeros = W256.zero /\ cnz _challenge = 60
      /\ to_uint n_plus = size (ipos Pp j) /\ n_minus = 60 - size (ipos Pm j)
      /\ slots positions b_positions (to_uint n_plus) n_minus
      /\ valid trace_polynomial____challenge_positions).
  + (* the scan of the -1 of a group of eight *)
    wp; while (0 <= j < 256 /\ j %% 8 = 0 /\ offset = 4 * j
        /\ challenge = _challenge /\ zeros = W256.zero /\ cnz _challenge = 60
        /\ to_uint n_plus = size (ipos Pp (j + 8))
        /\ condition_bit = (mask <> W64.zero)
        /\ (exists t, 0 <= t <= 8 /\ (forall b, mask.[b] = (t <= b < 8 /\ Pm (j + b)))
            /\ n_minus = 60 - size (ipos Pm (j + t)))
        /\ slots positions b_positions (to_uint n_plus) n_minus
        /\ valid trace_polynomial____challenge_positions).
    + auto => &hr [#] hj0 hj1 hj8 hoff -> -> hc hnp hcb [t [#] ht0 ht1 hb hnm] hsl hv hcbt /=.
      have hnz : mask{hr} <> W64.zero by rewrite -hcb.
      have /= [[hp1 hp8] [hb' e]] := scan_step Pm _ _ _ hj0 ht0 hnz hb.
      pose p := to_uint (TZCNT_64 mask{hr}).`6.
      have := hmono Pm (j{hr} + (p + 1)) _; 1: smt().
      have := size_ge0 (ipos Pp 256).
      have := size_ge0 (ipos Pm (j{hr} + t)).
      rewrite e size_rcons => hm0 hp0 hm1.
      have hval : to_uint (truncateu32 ((TZCNT_64 mask{hr}).`6 + W64.of_int j{hr})) = j{hr} + p.
      + rewrite W2u32.to_uint_truncateu32 W64.to_uintD_small -/p W64.of_uintK; 1: smt().
        by rewrite !modz_small; smt().
      do 5! (split; 1: smt()).
      split.
      + exists (p + 1); split; 1: smt().
        split; 1: exact hb'.
        by rewrite e size_rcons hnm; ring.
      split; 2: smt().
      rewrite (mulzC (n_minus{hr} - 1) 4).
      apply (slots_set _ _ (to_uint n_plus{hr}) n_minus{hr}) => //; 1,2: smt().
      by move=> m hm; smt().
    (* the mask of the -1, then the scan of the +1 *)
    wp; ecall (__lane_signs_exact param_0); wp.
    while (0 <= j < 256 /\ j %% 8 = 0 /\ offset = 4 * j
        /\ challenge = _challenge /\ zeros = W256.zero /\ cnz _challenge = 60
        /\ coefficients = BArray1024.get256d _challenge offset
        /\ n_minus = 60 - size (ipos Pm j)
        /\ condition_bit = (mask <> W64.zero)
        /\ (exists t, 0 <= t <= 8 /\ (forall b, mask.[b] = (t <= b < 8 /\ Pp (j + b)))
            /\ to_uint n_plus = size (ipos Pp (j + t)))
        /\ slots positions b_positions (to_uint n_plus) n_minus
        /\ valid trace_polynomial____challenge_positions).
    + auto => &hr [#] hj0 hj1 hj8 hoff -> -> hc hco hnm hcb [t [#] ht0 ht1 hb hnp] hsl hv hcbt /=.
      have hnz : mask{hr} <> W64.zero by rewrite -hcb.
      have /= [[hp1 hp8] [hb' e]] := scan_step Pp _ _ _ hj0 ht0 hnz hb.
      pose p := to_uint (TZCNT_64 mask{hr}).`6.
      have := hmono Pp (j{hr} + (p + 1)) _; 1: smt().
      have := size_ge0 (ipos Pm j{hr}).
      have := size_ge0 (ipos Pp (j{hr} + t)).
      have := hmono Pm j{hr} _; 1: smt().
      rewrite e size_rcons => hmj hp0 hm0 hp1'.
      have hval : to_uint (truncateu32 ((TZCNT_64 mask{hr}).`6 + W64.of_int j{hr})) = j{hr} + p.
      + rewrite W2u32.to_uint_truncateu32 W64.to_uintD_small -/p W64.of_uintK; 1: smt().
        by rewrite !modz_small; smt().
      have hnp1 : to_uint (n_plus{hr} + W64.one) = to_uint n_plus{hr} + 1.
      + by rewrite W64.to_uintD_small /= /#.
      do 6! (split; 1: smt()).
      split.
      + exists (p + 1); split; 1: smt().
        split; 1: exact hb'.
        by rewrite hnp1 e size_rcons hnp.
      split; 2: smt().
      rewrite hnp1 (mulzC (to_uint n_plus{hr}) 4).
      apply (slots_set _ _ (to_uint n_plus{hr}) n_minus{hr}) => //; 1,2: smt().
      by move=> m hm; smt().
    (* the masks of a group, and the ends of the scans *)
    wp; ecall (__lane_signs_exact param).
    auto => &hr [#] hj0 hj1 hj8 hoff hcgd -> -> hc hnp hnm hsl hv hcg.
    have hj : j{hr} < 256 by smt().
    have hcoef : forall b, 0 <= b < 8 =>
      BArray1024.get256d _challenge offset{hr} \bits32 b = BArray1024.get32 _challenge (j{hr} + b).
    + by move=> b hb; rewrite hoff get256d_bits32.
    have hmp : forall b, (zeroextu64 (MOVEMASK_8u32 (VPCMPGT_8u32
        (BArray1024.get256d _challenge offset{hr}) W256.zero))).[b]
          = (0 <= b < 8 /\ Pp (j{hr} + b)).
    + by move=> b; rewrite mask_pos; case: (0 <= b < 8) => // hb; rewrite hcoef.
    have hmn : forall b, (zeroextu64 (MOVEMASK_8u32 (VPCMPGT_8u32 W256.zero
        (BArray1024.get256d _challenge offset{hr})))).[b] = (0 <= b < 8 /\ Pm (j{hr} + b)).
    + by move=> b; rewrite mask_neg; case: (0 <= b < 8) => // hb; rewrite hcoef.
    move=> /= [r tr] /= [-> [hle hvr]]; rewrite /SLH64.protect_64 /=.
    split.
    + do 5! (split; 1: smt()).
      split; 1: by exists 0 => /=; split; [exact hmp | ].
      by do ! split => //; clear hle hmp hmn hcoef; smt().
    move=> bp0 cb0 mask0 np0 pos0 tr0 hcb0 [#] _ _ _ _ _ _ hcbe [t [#] ht0 ht1 hbt hnp0] hsl0 hv0.
    rewrite (_ : mask0 = W64.zero) 1:/# in hbt.
    have e1 := scan_end Pp _ _ hj0 _ hbt; 1: smt().
    move=> [r' tr'] /= [-> [hle' hvr']].
    split.
    + do 4! (split; 1: smt()).
      split; 1: by rewrite e1.
      split; 1: by exists 0 => /=; split; [exact hmn | ].
      by do ! split => //; clear hle hle' hmp hmn hcoef; smt().
    move=> bp1 cb1 mask2 nm0 pos1 tr1 hcb1 [#] _ _ _ _ _ hnp1 hcbe1
      [t' [#] ht0' ht1' hbt' hnm1] hsl1 hv1.
    rewrite (_ : mask2 = W64.zero) 1:/# in hbt'.
    have e2 := scan_end Pm _ _ hj0 _ hbt'; 1: smt().
    clear hle hle'.
    do 5! (split; 1: smt()).
    split; 1: by rewrite e2.
    by split => //; smt().
  auto => &hr [#] -> -> hb hc /=.
  rewrite !ipos0 /= hb hc /=.
  split; 1: by rewrite /slots => m /#.
  move=> bp0 cg0 j0 nm0 np0 off0 pos0 tr0 hcg [#] hj0 hj1 hj8 hoff hcgd hnp hnm hsl hv.
  have hj : j0 = 256 by smt().
  by rewrite -hj.
(* the two ranges meet: every entry below tau is written *)
auto => &hr [#] _ _ hc hnp hnm hsl hv /=.
have hnm' : n_minus{hr} = to_uint n_plus{hr} by smt().
have hnp60 : to_uint n_plus{hr} <= 60 by smt(size_ge0).
split.
+ rewrite /BArray244.is_init => i hi0 hi1.
  rewrite /BArray244.is_init_cell => _.
  have [hm _] := hsl (i %/ 4) _; 1: smt().
  by have := hm i _ _; 1,2: smt(); rewrite /BArray244.is_init_cell /#.
split => //; split => [m hm | ].
+ rewrite (BArray244.get_set32E positions{hr} 60 m) 1,2:/# ifF 1:/#.
  by have [_ hp] := hsl m _; smt().
rewrite (BArray244.get_set32E positions{hr} 60 60) 1,2:/# /=.
by rewrite W2u32.to_uint_truncateu32 modz_small; smt(W64.to_uint_cmp).
qed.

lemma polynomial____double_16_proof _doubled _b_doubled _polynomial _b_polynomial :
  polynomial____double_16_spec _doubled _b_doubled _polynomial _b_polynomial.
proof.
hint +safety.
rewrite /polynomial____double_16_spec; proc.
conseq (_ : b_polynomial = BArray1024.init_arr (W8.of_int 255)
  ==> BArray1024.is_init b_doubled 0 1024 /\ valid trace_polynomial____double_16).
+ by move=> &hr />; rewrite -(BI1024.is_init_full _ 1024).
unroll for ^while.
by auto => /> *.
qed.

lemma polynomial____double_32_proof _doubled _b_doubled _polynomial _b_polynomial :
  polynomial____double_32_spec _doubled _b_doubled _polynomial _b_polynomial.
proof.
hint +safety.
rewrite /polynomial____double_32_spec; proc.
conseq (_ : b_polynomial = BArray1024.init_arr (W8.of_int 255)
  ==> BArray2048.is_init b_doubled 0 2048 /\ valid trace_polynomial____double_32).
+ by move=> &hr />; rewrite -(BI1024.is_init_full _ 1024).
unroll for ^while.
by auto => /> *.
qed.

lemma shl1E (x : int) : x `<<` 1 = x * 2.
proof. by rewrite /JUtils.(`<<`). qed.

(* the reads of the rotations stay in the doubled polynomial when the
   positions are coefficient indices: the contract with pos_ok *)
lemma polynomial____sparse_multiply_16_proof _product _b_product _doubled _b_doubled
    _positions _b_positions :
  hoare [M.polynomial____sparse_multiply_16 :
    product = _product /\ b_product = _b_product /\ doubled = _doubled
    /\ b_doubled = _b_doubled /\ positions = _positions /\ b_positions = _b_positions
    /\ BArray1024.is_init _b_doubled 0 1024 /\ BArray244.is_init _b_positions 0 244
    /\ pos_ok _positions
    ==> BArray1024.is_init res.`2 0 1024 /\ valid res.`3].
proof.
hint +safety.
proc.
conseq (_ : b_doubled = BArray1024.init_arr (W8.of_int 255)
    /\ b_positions = BArray244.init_arr (W8.of_int 255) /\ pos_ok positions
  ==> BArray1024.is_init b_product 0 1024 /\ valid trace_polynomial____sparse_multiply_16).
+ by move=> &hr /> *; rewrite -(BI1024.is_init_full _ 1024) // -(BI244.is_init_full _ 244).
(* one chunk of 128 coefficients per iteration *)
while (0 <= chunk <= 2 /\ b_doubled = BArray1024.init_arr (W8.of_int 255)
    /\ b_positions = BArray244.init_arr (W8.of_int 255) /\ pos_ok positions
    /\ n_plus = zeroextu64 (BArray244.get32 positions 60)
    /\ BArray1024.is_init b_product 0 (512 * chunk)
    /\ valid trace_polynomial____sparse_multiply_16).
+ (* the stores of the chunk *)
  wp; while (0 <= chunk < 2 /\ 0 <= r <= 8
      /\ BArray256.is_init b_acc 0 256
      /\ BArray1024.is_init b_product 0 (512 * chunk + 64 * r)
      /\ valid trace_polynomial____sparse_multiply_16).
  + auto => /> &hr hc0 hc1 hr0 _ hacc hprod hv hr1.
    have hsub := BI256.is_init_sub b_acc{hr} 0 256.
    rewrite (BI1024.is_init_set256d_in _ (4 * (128 * chunk{hr} + 16 * r{hr} + 8))) 1,2:/#.
    rewrite (BI1024.is_init_set256d_in _ (4 * (128 * chunk{hr} + 16 * r{hr}))) 1,2:/#.
    have hle0 := BI1024.is_init_le0.
    have e : 4 * (128 * chunk{hr} + 16 * r{hr}) - 0 = 512 * chunk{hr} + 64 * r{hr} by ring.
    rewrite e hprod /= hle0 1:/# hle0 1:/# /=.
    smt().
  (* the subtracted rotations, positions [n_plus, tau) *)
  wp; while (0 <= chunk < 2 /\ 0 <= m <= 60 /\ condition = (m < 60)
      /\ b_doubled = BArray1024.init_arr (W8.of_int 255)
      /\ b_positions = BArray244.init_arr (W8.of_int 255) /\ pos_ok positions
      /\ n_plus = zeroextu64 (BArray244.get32 positions 60)
      /\ BArray256.is_init b_acc 0 256
      /\ BArray1024.is_init b_product 0 (512 * chunk)
      /\ valid trace_polynomial____sparse_multiply_16).
  + unroll for ^while.
    auto => /> &hr hc0 hc1 hm0 _ hpos hp60 hacc hprod hv hlt.
    rewrite /SLH64.protect_64 to_uint_zeroextu64 !shl1E.
    have hp := hpos m{hr} _; 1: smt().
    have hp0 := W32.to_uint_cmp (BArray244.get32 positions{hr} m{hr}).
    have hsub := BI256.is_init_sub b_acc{hr} 0 256.
    smt().
  (* the added rotations, positions [0, n_plus) *)
  wp; while (0 <= chunk < 2 /\ 0 <= m <= to_uint n_plus /\ condition = (m < to_uint n_plus)
      /\ b_doubled = BArray1024.init_arr (W8.of_int 255)
      /\ b_positions = BArray244.init_arr (W8.of_int 255) /\ pos_ok positions
      /\ n_plus = zeroextu64 (BArray244.get32 positions 60)
      /\ BArray256.is_init b_acc 0 256
      /\ BArray1024.is_init b_product 0 (512 * chunk)
      /\ valid trace_polynomial____sparse_multiply_16).
  + unroll for ^while.
    auto => /> &hr hc0 hc1 hm0 _ hpos hp60 hacc hprod hv hlt.
    rewrite /SLH64.protect_64 to_uint_zeroextu64 !shl1E.
    have hp := hpos m{hr} _; 1: smt(to_uint_zeroextu64).
    have hp0 := W32.to_uint_cmp (BArray244.get32 positions{hr} m{hr}).
    have hsub := BI256.is_init_sub b_acc{hr} 0 256.
    smt(to_uint_zeroextu64).
  (* the accumulators are zeroed *)
  unroll for 2.
  auto => /> &hr hc0 _ hpos hp60 hprod hv hc1.
  have hnp : to_uint (zeroextu64 (BArray244.get32 positions{hr} 60)) <= 60.
  + by rewrite to_uint_zeroextu64.
  split; 1: smt(W64.to_uint_cmp).
  move=> acc0 c0 m0 tr0 _ hm0 hm1 _ hacc0 hv0; split; 1: smt().
  move=> acc1 c1 m1 tr1 _ hm2 hm3 _ hacc1 hv1 p0 r0 hr0 hr1 hr2 hp0 hv2 _.
  split; 1: smt().
  by rewrite (_ : 512 * (chunk{hr} + 1) = 512 * chunk{hr} + 64 * r0) 1:/#.
auto => /> &hr hdb hpb b0 c0 tr0 hc0 hc1 hc2 _ hp0 _.
by rewrite (_ : 1024 = 512 * c0) 1:/#.
qed.

lemma shl2E (x : int) : x `<<` 2 = x * 4.
proof. by rewrite /JUtils.(`<<`). qed.

lemma polynomial____sparse_multiply_32_proof _product _b_product _doubled _b_doubled
    _positions _b_positions _ms :
  hoare [M.polynomial____sparse_multiply_32 :
    product = _product /\ b_product = _b_product /\ doubled = _doubled
    /\ b_doubled = _b_doubled /\ positions = _positions /\ b_positions = _b_positions
    /\ ms = _ms
    /\ BArray2048.is_init _b_doubled 0 2048 /\ BArray244.is_init _b_positions 0 244
    /\ pos_ok _positions
    ==> BArray1024.is_init res.`2 0 1024 /\ valid res.`4].
proof.
hint +safety.
proc.
conseq (_ : b_doubled = BArray2048.init_arr (W8.of_int 255)
    /\ b_positions = BArray244.init_arr (W8.of_int 255) /\ pos_ok positions
  ==> BArray1024.is_init b_product 0 1024 /\ valid trace_polynomial____sparse_multiply_32).
+ by move=> &hr /> *; rewrite -(BI2048.is_init_full _ 2048) // -(BI244.is_init_full _ 244).
(* one chunk of 64 coefficients per iteration *)
while (0 <= chunk <= 4 /\ b_doubled = BArray2048.init_arr (W8.of_int 255)
    /\ b_positions = BArray244.init_arr (W8.of_int 255) /\ pos_ok positions
    /\ to_uint n_plus = to_uint (BArray244.get32 positions 60)
    /\ BArray1024.is_init b_product 0 (256 * chunk)
    /\ valid trace_polynomial____sparse_multiply_32).
+ (* the stores of the chunk *)
  wp; while (0 <= chunk < 4 /\ 0 <= r <= 8
      /\ BArray256.is_init b_acc 0 256
      /\ BArray1024.is_init b_product 0 (256 * chunk + 32 * r)
      /\ valid trace_polynomial____sparse_multiply_32).
  + auto => /> &hr hc0 hc1 hr0 _ hacc hprod hv hr1.
    have hsub := BI256.is_init_sub b_acc{hr} 0 256.
    rewrite (BI1024.is_init_set256d_in _ (4 * (64 * chunk{hr} + 8 * r{hr}))) 1,2:/#.
    have e : 4 * (64 * chunk{hr} + 8 * r{hr}) - 0 = 256 * chunk{hr} + 32 * r{hr} by ring.
    rewrite e hprod /= BI1024.is_init_le0 1:/# /=.
    smt().
  (* the subtracted rotations, positions [n_plus, tau) *)
  wp; while (0 <= chunk < 4 /\ 0 <= m <= 60 /\ condition = (m < 60)
      /\ b_doubled = BArray2048.init_arr (W8.of_int 255)
      /\ b_positions = BArray244.init_arr (W8.of_int 255) /\ pos_ok positions
      /\ to_uint n_plus = to_uint (BArray244.get32 positions 60)
      /\ BArray256.is_init b_acc 0 256
      /\ BArray1024.is_init b_product 0 (256 * chunk)
      /\ valid trace_polynomial____sparse_multiply_32).
  + unroll for ^while.
    auto => /> &hr hc0 hc1 hm0 _ hpos hp60 hnp hacc hprod hv hlt.
    rewrite /SLH64.protect_64 to_uint_zeroextu64 !shl2E.
    have hp := hpos m{hr} _; 1: smt().
    have hp0 := W32.to_uint_cmp (BArray244.get32 positions{hr} m{hr}).
    have hsub := BI256.is_init_sub b_acc{hr} 0 256.
    smt().
  (* the added rotations, positions [0, n_plus) *)
  wp; while (0 <= chunk < 4 /\ 0 <= m <= to_uint n_plus /\ condition = (m < to_uint n_plus)
      /\ b_doubled = BArray2048.init_arr (W8.of_int 255)
      /\ b_positions = BArray244.init_arr (W8.of_int 255) /\ pos_ok positions
      /\ to_uint n_plus = to_uint (BArray244.get32 positions 60)
      /\ BArray256.is_init b_acc 0 256
      /\ BArray1024.is_init b_product 0 (256 * chunk)
      /\ valid trace_polynomial____sparse_multiply_32).
  + unroll for ^while.
    auto => /> &hr hc0 hc1 hm0 _ hpos hp60 hnp hacc hprod hv hlt.
    rewrite /SLH64.protect_64 to_uint_zeroextu64 !shl2E.
    have hp := hpos m{hr} _; 1: smt().
    have hp0 := W32.to_uint_cmp (BArray244.get32 positions{hr} m{hr}).
    have hsub := BI256.is_init_sub b_acc{hr} 0 256.
    smt().
  (* the accumulators are zeroed *)
  unroll for 2.
  auto => /> &hr hc0 _ hpos hp60 hnp hprod hv hc1.
  split; 1: smt(W64.to_uint_cmp).
  move=> acc0 c0 m0 tr0 _ hm0 hm1 _ hacc0 hv0; split; 1: smt().
  move=> acc1 c1 m1 tr1 _ hm2 hm3 _ hacc1 hv1 p0 r0 hr0 hr1 hr2 hp0 hv2 _.
  split; 1: smt().
  by rewrite (_ : 256 * (chunk{hr} + 1) = 256 * chunk{hr} + 32 * r0) 1:/#.
auto => /> &hr hdb hpb.
split; 1: by rewrite /SLH64.protect_64 to_uint_zeroextu64.
move=> b0 c0 tr0 hc0 hc1 hc2 _ hp0 _.
by rewrite (_ : 1024 = 256 * c0) 1:/#.
qed.

lemma shake256_squeeze_multiple_blocks_4x_proof _state _b_state _b0 _b_b0 _b1 _b_b1 _b2 _b_b2 _b3 _b_b3 :
      (shake256_squeeze_multiple_blocks_4x_spec _state _b_state _b0 _b_b0 
      _b1 _b_b1 _b2 _b_b2 _b3 _b_b3).
proof.
hint +safety.
rewrite /shake256_squeeze_multiple_blocks_4x_spec; proc.
conseq (_ :
     b_state = BArray800.init_arr (W8.of_int 255)
  ==> BArray800.is_init b_state 0 (32 * 25)
   /\ BArray680.is_init b_b0 0 ((((((20 * 256) %/ 8) + 136) - 1) %/ 136) * 136)
   /\ BArray680.is_init b_b1 0 ((((((20 * 256) %/ 8) + 136) - 1) %/ 136) * 136)
   /\ BArray680.is_init b_b2 0 ((((((20 * 256) %/ 8) + 136) - 1) %/ 136) * 136)
   /\ BArray680.is_init b_b3 0 ((((((20 * 256) %/ 8) + 136) - 1) %/ 136) * 136)
   /\ valid trace_shake256_squeeze_multiple_blocks_4x).
+ by move=> &hr />; rewrite -!(BI800.is_init_full _ 800) //.
+ by move=> />.
unroll for ^while.
auto; ecall (shake256_squeezeblock4x_proof param_3 ((BArray800.init_arr (W8.of_int 255))) param_2 b_param_2 param_1 b_param_1 param_0 b_param_0 param b_param).
auto; ecall (shake256_squeezeblock4x_proof param_3 ((BArray800.init_arr (W8.of_int 255))) param_2 b_param_2 param_1 b_param_1 param_0 b_param_0 param b_param).
auto; ecall (shake256_squeezeblock4x_proof param_3 ((BArray800.init_arr (W8.of_int 255))) param_2 b_param_2 param_1 b_param_1 param_0 b_param_0 param b_param).
auto; ecall (shake256_squeezeblock4x_proof param_3 ((BArray800.init_arr (W8.of_int 255))) param_2 b_param_2 param_1 b_param_1 param_0 b_param_0 param b_param).
auto; ecall (shake256_squeezeblock4x_proof param_3 ((BArray800.init_arr (W8.of_int 255))) param_2 b_param_2 param_1 b_param_1 param_0 b_param_0 param b_param).
by auto => /> *.
qed.

lemma __sample_mask_polynomial_4x_proof _rho_prime _b_rho_prime _starting_domain_separator :
      (__sample_mask_polynomial_4x_spec _rho_prime _b_rho_prime
      _starting_domain_separator).
proof.
hint +safety.
rewrite /__sample_mask_polynomial_4x_spec; proc.
conseq (_ :
     b_rho_prime = BArray64.init_arr (W8.of_int 255)
  ==> BArray1024.is_init b_mask3 0 1024
   /\ BArray1024.is_init b_mask2 0 1024
   /\ BArray1024.is_init b_mask1 0 1024
   /\ BArray1024.is_init b_mask0 0 1024
   /\ valid trace___sample_mask_polynomial_4x).
+ by move=> &hr />; rewrite -!(BI64.is_init_full _ 64) //.
+ by move=> />.
auto; ecall (gamma1____decode_to_polynomial_proof param_14 b_param_0 param_13 b_param).
auto; ecall (gamma1____decode_to_polynomial_proof param_12 b_param_2 param_11 b_param_1).
auto; ecall (gamma1____decode_to_polynomial_proof param_10 b_param_4 param_9 b_param_3).
auto; ecall (gamma1____decode_to_polynomial_proof param_8 b_param_6 param_7 b_param_5).
auto; ecall (shake256_squeeze_multiple_blocks_4x_proof param_6 ((BArray800.init_arr (W8.of_int 255))) param_5 b_param_10 param_4 b_param_9 param_3 b_param_8 param_2 b_param_7).
auto; ecall (shake256_absorb_66_4x_proof param_1 b_param_11 param_0 ((BArray64.init_arr (W8.of_int 255))) param).
by auto => /> *.
qed.

lemma polynomial__add_proof _sum_pointer _b_sum_pointer _lhs_pointer _b_lhs_pointer _rhs_pointer _b_rhs_pointer :
      (polynomial__add_spec _sum_pointer _b_sum_pointer _lhs_pointer
      _b_lhs_pointer _rhs_pointer _b_rhs_pointer).
proof.
hint +safety.
rewrite /polynomial__add_spec; proc.
conseq (_ :
     b_lhs_pointer = BArray1024.init_arr (W8.of_int 255)
  /\ b_rhs_pointer = BArray1024.init_arr (W8.of_int 255)
  ==> BArray1024.is_init b_sum_pointer 0 (4 * 256)
   /\ valid trace_polynomial__add).
+ by move=> &hr />; rewrite -!(BI1024.is_init_full _ 1024) //.
unroll for ^while.
by auto => /> *.
qed.

lemma polynomial__subtract_to_intt_range_proof _difference_pointer _b_difference_pointer _lhs_pointer _b_lhs_pointer _rhs_pointer _b_rhs_pointer :
      (polynomial__subtract_to_intt_range_spec _difference_pointer _b_difference_pointer
      _lhs_pointer _b_lhs_pointer _rhs_pointer _b_rhs_pointer).
proof.
hint +safety.
rewrite /polynomial__subtract_to_intt_range_spec; proc.
conseq (_ :
     b_lhs_pointer = BArray1024.init_arr (W8.of_int 255)
  /\ b_rhs_pointer = BArray1024.init_arr (W8.of_int 255)
  ==> BArray1024.is_init b_difference_pointer 0 (4 * 256)
   /\ valid trace_polynomial__subtract_to_intt_range).
+ by move=> &hr />; rewrite -!(BI1024.is_init_full _ 1024) //.
unroll for ^while.
by auto => /> *.
qed.

lemma polynomial____check_infinity_norm_proof _polynomial _b_polynomial _threshold :
      (polynomial____check_infinity_norm_spec _polynomial _b_polynomial
      _threshold).
proof.
hint +safety.
rewrite /polynomial____check_infinity_norm_spec; proc.
conseq (_ :
     b_polynomial = BArray1024.init_arr (W8.of_int 255)
  ==> valid trace_polynomial____check_infinity_norm).
+ by move=> &hr />; rewrite -!(BI1024.is_init_full _ 1024) //.
unroll for ^while.
by auto => /> *.
qed.

lemma polynomial____add_reduce32_check_infinity_norm_proof _sum_pointer _b_sum_pointer _lhs_pointer _b_lhs_pointer _rhs_pointer _b_rhs_pointer _threshold :
      (polynomial____add_reduce32_check_infinity_norm_spec _sum_pointer
      _b_sum_pointer _lhs_pointer _b_lhs_pointer _rhs_pointer _b_rhs_pointer
      _threshold).
proof.
hint +safety.
rewrite /polynomial____add_reduce32_check_infinity_norm_spec; proc.
conseq (_ :
     b_lhs_pointer = BArray1024.init_arr (W8.of_int 255)
  /\ b_rhs_pointer = BArray1024.init_arr (W8.of_int 255)
  ==> BArray1024.is_init b_sum_pointer 0 (4 * 256)
   /\ valid trace_polynomial____add_reduce32_check_infinity_norm).
+ by move=> &hr />; rewrite -!(BI1024.is_init_full _ 1024) //.
unroll for ^while.
by auto => /> *.
qed.

lemma polynomial____subtract_reduce32_check_infinity_norm_proof _difference_pointer _b_difference_pointer _lhs_pointer _b_lhs_pointer _rhs_pointer _b_rhs_pointer _threshold :
      (polynomial____subtract_reduce32_check_infinity_norm_spec
      _difference_pointer _b_difference_pointer _lhs_pointer _b_lhs_pointer
      _rhs_pointer _b_rhs_pointer _threshold).
proof.
hint +safety.
rewrite /polynomial____subtract_reduce32_check_infinity_norm_spec; proc.
conseq (_ :
     b_lhs_pointer = BArray1024.init_arr (W8.of_int 255)
  /\ b_rhs_pointer = BArray1024.init_arr (W8.of_int 255)
  ==> BArray1024.is_init b_difference_pointer 0 (4 * 256)
   /\ valid trace_polynomial____subtract_reduce32_check_infinity_norm).
+ by move=> &hr />; rewrite -!(BI1024.is_init_full _ 1024) //.
unroll for ^while.
by auto => /> *.
qed.

lemma polynomial____add_reduce32_check_infinity_norm_rhs_proof _sum_pointer _b_sum_pointer _lhs_pointer _b_lhs_pointer _rhs_pointer _b_rhs_pointer _threshold _bound :
      (polynomial____add_reduce32_check_infinity_norm_rhs_spec _sum_pointer
      _b_sum_pointer _lhs_pointer _b_lhs_pointer _rhs_pointer _b_rhs_pointer
      _threshold _bound).
proof.
hint +safety.
rewrite /polynomial____add_reduce32_check_infinity_norm_rhs_spec; proc.
conseq (_ :
     b_lhs_pointer = BArray1024.init_arr (W8.of_int 255)
  /\ b_rhs_pointer = BArray1024.init_arr (W8.of_int 255)
  ==> BArray1024.is_init b_sum_pointer 0 (4 * 256)
   /\ valid trace_polynomial____add_reduce32_check_infinity_norm_rhs).
+ by move=> &hr />; rewrite -!(BI1024.is_init_full _ 1024) //.
unroll for ^while.
case (threshold <= bound).
do 33! (rcondt ^if; first by auto).
by auto => /> *.
do 33! (rcondf ^if; first by auto).
by auto => /> *.
qed.

lemma polynomial____shift_coefficients_left_proof _polynomial _b_polynomial :
      (polynomial____shift_coefficients_left_spec _polynomial _b_polynomial).
proof.
hint +safety.
rewrite /polynomial____shift_coefficients_left_spec; proc.
conseq (_ :
     b_polynomial = BArray1024.init_arr (W8.of_int 255)
  ==> BArray1024.is_init b_polynomial 0 1024
   /\ valid trace_polynomial____shift_coefficients_left).
+ by move=> &hr />; rewrite -!(BI1024.is_init_full _ 1024) //.
unroll for ^while.
by auto => /> *.
qed.

lemma row_vector__ntt_proof _vector _b_vector :
      (row_vector__ntt_spec _vector _b_vector).
proof.
hint +safety.
rewrite /row_vector__ntt_spec; proc.
conseq (_ :
     b_vector = BArray7168.init_arr (W8.of_int 255)
  ==> BArray7168.is_init b_vector 0 7168
   /\ valid trace_row_vector__ntt).
+ by move=> &hr />; rewrite -!(BI7168.is_init_full _ 7168) //.
unroll for ^while.
auto; ecall (polynomial__ntt_proof param b_param).
auto; ecall (polynomial__ntt_proof param b_param).
auto; ecall (polynomial__ntt_proof param b_param).
auto; ecall (polynomial__ntt_proof param b_param).
auto; ecall (polynomial__ntt_proof param b_param).
auto; ecall (polynomial__ntt_proof param b_param).
auto; ecall (polynomial__ntt_proof param b_param).
by auto => /> *.
qed.

lemma row_vector____dot_product_proof _output _b_output _lhs _b_lhs _rhs _b_rhs :
      (row_vector____dot_product_spec _output _b_output _lhs _b_lhs _rhs
      _b_rhs).
proof.
hint +safety.
rewrite /row_vector____dot_product_spec; proc.
conseq (_ :
     b_lhs = BArray7168.init_arr (W8.of_int 255)
  /\ b_rhs = BArray7168.init_arr (W8.of_int 255)
  ==> BArray1024.is_init b_output 0 (4 * 256)
   /\ valid trace_row_vector____dot_product).
+ by move=> &hr />; rewrite -!(BI7168.is_init_full _ 7168) //.
do 33! (unroll for ^while).
do 224! ((rcondf ^if; first by auto) || (rcondt ^if; first by auto)).
by auto => /> *.
qed.

lemma row_vector____multiply_with_matrix_A_proof _matrix_A _b_matrix_A _vector _b_vector :
      (row_vector____multiply_with_matrix_A_spec _matrix_A _b_matrix_A
      _vector _b_vector).
proof.
hint +safety.
rewrite /row_vector____multiply_with_matrix_A_spec; proc.
conseq (_ :
     b_vector = BArray7168.init_arr (W8.of_int 255)
  /\ b_matrix_A = BArray57344.init_arr (W8.of_int 255)
  ==> BArray8192.is_init b_out 0 8192
   /\ valid trace_row_vector____multiply_with_matrix_A).
+ by move=> &hr />; rewrite -!(BI7168.is_init_full _ 7168) // -!(BI57344.is_init_full _ 57344) //.
unroll for ^while.
auto; ecall (row_vector____dot_product_proof param_1 b_param_0 param_0 b_param param ((BArray7168.init_arr (W8.of_int 255)))).
auto; ecall (row_vector____dot_product_proof param_1 b_param_0 param_0 b_param param ((BArray7168.init_arr (W8.of_int 255)))).
auto; ecall (row_vector____dot_product_proof param_1 b_param_0 param_0 b_param param ((BArray7168.init_arr (W8.of_int 255)))).
auto; ecall (row_vector____dot_product_proof param_1 b_param_0 param_0 b_param param ((BArray7168.init_arr (W8.of_int 255)))).
auto; ecall (row_vector____dot_product_proof param_1 b_param_0 param_0 b_param param ((BArray7168.init_arr (W8.of_int 255)))).
auto; ecall (row_vector____dot_product_proof param_1 b_param_0 param_0 b_param param ((BArray7168.init_arr (W8.of_int 255)))).
auto; ecall (row_vector____dot_product_proof param_1 b_param_0 param_0 b_param param ((BArray7168.init_arr (W8.of_int 255)))).
auto; ecall (row_vector____dot_product_proof param_1 b_param_0 param_0 b_param param ((BArray7168.init_arr (W8.of_int 255)))).
by auto => /> *.
qed.

lemma row_vector____check_infinity_norm_proof _vector _b_vector _threshold :
      (row_vector____check_infinity_norm_spec _vector _b_vector _threshold).
proof.
hint +safety.
rewrite /row_vector____check_infinity_norm_spec; proc.
conseq (_ :
     b_vector = BArray7168.init_arr (W8.of_int 255)
  ==> valid trace_row_vector____check_infinity_norm).
+ by move=> &hr />; rewrite -!(BI7168.is_init_full _ 7168) //.
unroll for ^while.
auto; ecall (polynomial____check_infinity_norm_proof param_0 b_param param).
auto; ecall (polynomial____check_infinity_norm_proof param_0 b_param param).
auto; ecall (polynomial____check_infinity_norm_proof param_0 b_param param).
auto; ecall (polynomial____check_infinity_norm_proof param_0 b_param param).
auto; ecall (polynomial____check_infinity_norm_proof param_0 b_param param).
auto; ecall (polynomial____check_infinity_norm_proof param_0 b_param param).
auto; ecall (polynomial____check_infinity_norm_proof param_0 b_param param).
by auto => /> *.
qed.

lemma column_vector__invert_ntt_montgomery_proof _vector _b_vector :
      (column_vector__invert_ntt_montgomery_spec _vector _b_vector).
proof.
hint +safety.
rewrite /column_vector__invert_ntt_montgomery_spec; proc.
conseq (_ :
     b_vector = BArray8192.init_arr (W8.of_int 255)
  ==> BArray8192.is_init b_vector 0 8192
   /\ valid trace_column_vector__invert_ntt_montgomery).
+ by move=> &hr />; rewrite -!(BI8192.is_init_full _ 8192) //.
unroll for ^while.
auto; ecall (polynomial__invert_ntt_montgomery_proof param b_param).
auto; ecall (polynomial__invert_ntt_montgomery_proof param b_param).
auto; ecall (polynomial__invert_ntt_montgomery_proof param b_param).
auto; ecall (polynomial__invert_ntt_montgomery_proof param b_param).
auto; ecall (polynomial__invert_ntt_montgomery_proof param b_param).
auto; ecall (polynomial__invert_ntt_montgomery_proof param b_param).
auto; ecall (polynomial__invert_ntt_montgomery_proof param b_param).
auto; ecall (polynomial__invert_ntt_montgomery_proof param b_param).
by auto => /> *.
qed.

lemma column_vector____power2round_proof _vector _b_vector :
      (column_vector____power2round_spec _vector _b_vector).
proof.
hint +safety.
rewrite /column_vector____power2round_spec; proc.
conseq (_ :
     b_vector = BArray8192.init_arr (W8.of_int 255)
  ==> BArray8192.is_init b_t0 0 8192
   /\ BArray8192.is_init b_t1 0 8192
   /\ valid trace_column_vector____power2round).
+ by move=> &hr />; rewrite -!(BI8192.is_init_full _ 8192) //.
+ by move=> />.
unroll for ^while.
auto; ecall (polynomial____power2round_proof param_1 b_param_1 param_0 b_param_0 param b_param).
auto; ecall (polynomial____power2round_proof param_1 b_param_1 param_0 b_param_0 param b_param).
auto; ecall (polynomial____power2round_proof param_1 b_param_1 param_0 b_param_0 param b_param).
auto; ecall (polynomial____power2round_proof param_1 b_param_1 param_0 b_param_0 param b_param).
auto; ecall (polynomial____power2round_proof param_1 b_param_1 param_0 b_param_0 param b_param).
auto; ecall (polynomial____power2round_proof param_1 b_param_1 param_0 b_param_0 param b_param).
auto; ecall (polynomial____power2round_proof param_1 b_param_1 param_0 b_param_0 param b_param).
auto; ecall (polynomial____power2round_proof param_1 b_param_1 param_0 b_param_0 param b_param).
by auto => /> *.
qed.

lemma column_vector____add_proof _lhs _b_lhs _rhs _b_rhs :
      (column_vector____add_spec _lhs _b_lhs _rhs _b_rhs).
proof.
hint +safety.
rewrite /column_vector____add_spec; proc.
conseq (_ :
     b_rhs = BArray8192.init_arr (W8.of_int 255)
  /\ b_lhs = BArray8192.init_arr (W8.of_int 255)
  ==> BArray8192.is_init b_sum 0 8192
   /\ valid trace_column_vector____add).
+ by move=> &hr />; rewrite -!(BI8192.is_init_full _ 8192) //.
unroll for ^while.
auto; ecall (polynomial__add_proof param_1 b_param_1 param_0 b_param_0 param b_param).
auto; ecall (polynomial__add_proof param_1 b_param_1 param_0 b_param_0 param b_param).
auto; ecall (polynomial__add_proof param_1 b_param_1 param_0 b_param_0 param b_param).
auto; ecall (polynomial__add_proof param_1 b_param_1 param_0 b_param_0 param b_param).
auto; ecall (polynomial__add_proof param_1 b_param_1 param_0 b_param_0 param b_param).
auto; ecall (polynomial__add_proof param_1 b_param_1 param_0 b_param_0 param b_param).
auto; ecall (polynomial__add_proof param_1 b_param_1 param_0 b_param_0 param b_param).
auto; ecall (polynomial__add_proof param_1 b_param_1 param_0 b_param_0 param b_param).
by auto => /> *.
qed.

lemma column_vector____conditionally_add_modulus_proof _vector _b_vector :
      (column_vector____conditionally_add_modulus_spec _vector _b_vector).
proof.
hint +safety.
rewrite /column_vector____conditionally_add_modulus_spec; proc.
conseq (_ :
     b_vector = BArray8192.init_arr (W8.of_int 255)
  ==> BArray8192.is_init b_vector 0 8192
   /\ valid trace_column_vector____conditionally_add_modulus).
+ by move=> &hr />; rewrite -!(BI8192.is_init_full _ 8192) //.
unroll for ^while.
auto; ecall (polynomial__conditionally_add_modulus_proof param b_param).
auto; ecall (polynomial__conditionally_add_modulus_proof param b_param).
auto; ecall (polynomial__conditionally_add_modulus_proof param b_param).
auto; ecall (polynomial__conditionally_add_modulus_proof param b_param).
auto; ecall (polynomial__conditionally_add_modulus_proof param b_param).
auto; ecall (polynomial__conditionally_add_modulus_proof param b_param).
auto; ecall (polynomial__conditionally_add_modulus_proof param b_param).
auto; ecall (polynomial__conditionally_add_modulus_proof param b_param).
by auto => /> *.
qed.

lemma column_vector____decompose_proof _vector _b_vector :
      (column_vector____decompose_spec _vector _b_vector).
proof.
hint +safety.
rewrite /column_vector____decompose_spec; proc.
conseq (_ :
     b_vector = BArray8192.init_arr (W8.of_int 255)
  ==> BArray8192.is_init b_high 0 8192
   /\ BArray8192.is_init b_low 0 8192
   /\ valid trace_column_vector____decompose).
+ by move=> &hr />; rewrite -!(BI8192.is_init_full _ 8192) //.
+ by move=> />.
unroll for ^while.
auto; ecall (polynomial__decompose_proof param_1 b_param_1 param_0 b_param_0 param b_param).
auto; ecall (polynomial__decompose_proof param_1 b_param_1 param_0 b_param_0 param b_param).
auto; ecall (polynomial__decompose_proof param_1 b_param_1 param_0 b_param_0 param b_param).
auto; ecall (polynomial__decompose_proof param_1 b_param_1 param_0 b_param_0 param b_param).
auto; ecall (polynomial__decompose_proof param_1 b_param_1 param_0 b_param_0 param b_param).
auto; ecall (polynomial__decompose_proof param_1 b_param_1 param_0 b_param_0 param b_param).
auto; ecall (polynomial__decompose_proof param_1 b_param_1 param_0 b_param_0 param b_param).
auto; ecall (polynomial__decompose_proof param_1 b_param_1 param_0 b_param_0 param b_param).
by auto => /> *.
qed.

lemma t0__coefficients_to_bytestream_proof _coefficients :
      (t0__coefficients_to_bytestream_spec _coefficients).
proof.
hint +safety.
rewrite /t0__coefficients_to_bytestream_spec; proc.
conseq (_ : _ ==> valid trace_t0__coefficients_to_bytestream).
by auto => /> *.
qed.

lemma t0__encode_polynomial_proof _t0_encoded _b_t0_encoded _t0 _b_t0 :
      (t0__encode_polynomial_spec _t0_encoded _b_t0_encoded _t0 _b_t0).
proof.
hint +safety.
rewrite /t0__encode_polynomial_spec; proc.
conseq (_ :
     b_t0 = BArray1024.init_arr (W8.of_int 255)
  ==> BArray416.is_init b_t0_encoded 0 ((13 * 256) %/ 8)
   /\ valid trace_t0__encode_polynomial).
+ by move=> &hr />; rewrite -!(BI1024.is_init_full _ 1024) //.
do 2! (unroll for ^while).
cfold* ^output_offset<-.
auto; ecall (t0__coefficients_to_bytestream_proof param_0).
auto; ecall (t0__coefficients_to_bytestream_proof param).
auto; ecall (t0__coefficients_to_bytestream_proof param).
auto; ecall (t0__coefficients_to_bytestream_proof param).
auto; ecall (t0__coefficients_to_bytestream_proof param).
auto; ecall (t0__coefficients_to_bytestream_proof param).
auto; ecall (t0__coefficients_to_bytestream_proof param).
auto; ecall (t0__coefficients_to_bytestream_proof param).
auto; ecall (t0__coefficients_to_bytestream_proof param).
auto; ecall (t0__coefficients_to_bytestream_proof param).
auto; ecall (t0__coefficients_to_bytestream_proof param).
auto; ecall (t0__coefficients_to_bytestream_proof param).
auto; ecall (t0__coefficients_to_bytestream_proof param).
auto; ecall (t0__coefficients_to_bytestream_proof param).
auto; ecall (t0__coefficients_to_bytestream_proof param).
auto; ecall (t0__coefficients_to_bytestream_proof param).
auto; ecall (t0__coefficients_to_bytestream_proof param).
auto; ecall (t0__coefficients_to_bytestream_proof param).
auto; ecall (t0__coefficients_to_bytestream_proof param).
auto; ecall (t0__coefficients_to_bytestream_proof param).
auto; ecall (t0__coefficients_to_bytestream_proof param).
auto; ecall (t0__coefficients_to_bytestream_proof param).
auto; ecall (t0__coefficients_to_bytestream_proof param).
auto; ecall (t0__coefficients_to_bytestream_proof param).
auto; ecall (t0__coefficients_to_bytestream_proof param).
auto; ecall (t0__coefficients_to_bytestream_proof param).
auto; ecall (t0__coefficients_to_bytestream_proof param).
auto; ecall (t0__coefficients_to_bytestream_proof param).
auto; ecall (t0__coefficients_to_bytestream_proof param).
auto; ecall (t0__coefficients_to_bytestream_proof param).
auto; ecall (t0__coefficients_to_bytestream_proof param).
auto; ecall (t0__coefficients_to_bytestream_proof param).
by auto => /> *.
qed.

lemma t0____encode_proof _encoded _b_encoded _t0 _b_t0 :
      (t0____encode_spec _encoded _b_encoded _t0 _b_t0).
proof.
hint +safety.
rewrite /t0____encode_spec; proc.
conseq (_ :
     b_t0 = BArray8192.init_arr (W8.of_int 255)
  ==> BArray3328.is_init b_encoded 0 (8 * ((13 * 256) %/ 8))
   /\ valid trace_t0____encode).
+ by move=> &hr />; rewrite -!(BI8192.is_init_full _ 8192) //.
unroll for ^while.
auto; ecall (t0__encode_polynomial_proof param_0 b_param_0 param b_param).
auto; ecall (t0__encode_polynomial_proof param_0 b_param_0 param b_param).
auto; ecall (t0__encode_polynomial_proof param_0 b_param_0 param b_param).
auto; ecall (t0__encode_polynomial_proof param_0 b_param_0 param b_param).
auto; ecall (t0__encode_polynomial_proof param_0 b_param_0 param b_param).
auto; ecall (t0__encode_polynomial_proof param_0 b_param_0 param b_param).
auto; ecall (t0__encode_polynomial_proof param_0 b_param_0 param b_param).
auto; ecall (t0__encode_polynomial_proof param_0 b_param_0 param b_param).
by auto => /> *.
qed.

lemma t0__bytestream_to_coefficients_proof _bytestream :
      (t0__bytestream_to_coefficients_spec _bytestream).
proof.
hint +safety.
rewrite /t0__bytestream_to_coefficients_spec; proc.
conseq (_ : _ ==> valid trace_t0__bytestream_to_coefficients).
by auto => /> *.
qed.

lemma t0____decode_polynomial_proof _t0 _b_t0 _t0_encoded _b_t0_encoded :
      (t0____decode_polynomial_spec _t0 _b_t0 _t0_encoded _b_t0_encoded).
proof.
hint +safety.
rewrite /t0____decode_polynomial_spec; proc.
conseq (_ :
     b_t0_encoded = BArray416.init_arr (W8.of_int 255)
  ==> BArray1024.is_init b_t0 0 (4 * 256)
   /\ valid trace_t0____decode_polynomial).
+ by move=> &hr />; rewrite -!(BI416.is_init_full _ 416) //.
unroll for ^while.
cfold* ^output_offset<-.
auto; ecall (t0__bytestream_to_coefficients_proof param_0).
auto; ecall (t0__bytestream_to_coefficients_proof param).
auto; ecall (t0__bytestream_to_coefficients_proof param).
auto; ecall (t0__bytestream_to_coefficients_proof param).
auto; ecall (t0__bytestream_to_coefficients_proof param).
auto; ecall (t0__bytestream_to_coefficients_proof param).
auto; ecall (t0__bytestream_to_coefficients_proof param).
auto; ecall (t0__bytestream_to_coefficients_proof param).
auto; ecall (t0__bytestream_to_coefficients_proof param).
auto; ecall (t0__bytestream_to_coefficients_proof param).
auto; ecall (t0__bytestream_to_coefficients_proof param).
auto; ecall (t0__bytestream_to_coefficients_proof param).
auto; ecall (t0__bytestream_to_coefficients_proof param).
auto; ecall (t0__bytestream_to_coefficients_proof param).
auto; ecall (t0__bytestream_to_coefficients_proof param).
auto; ecall (t0__bytestream_to_coefficients_proof param).
auto; ecall (t0__bytestream_to_coefficients_proof param).
auto; ecall (t0__bytestream_to_coefficients_proof param).
auto; ecall (t0__bytestream_to_coefficients_proof param).
auto; ecall (t0__bytestream_to_coefficients_proof param).
auto; ecall (t0__bytestream_to_coefficients_proof param).
auto; ecall (t0__bytestream_to_coefficients_proof param).
auto; ecall (t0__bytestream_to_coefficients_proof param).
auto; ecall (t0__bytestream_to_coefficients_proof param).
auto; ecall (t0__bytestream_to_coefficients_proof param).
auto; ecall (t0__bytestream_to_coefficients_proof param).
auto; ecall (t0__bytestream_to_coefficients_proof param).
auto; ecall (t0__bytestream_to_coefficients_proof param).
auto; ecall (t0__bytestream_to_coefficients_proof param).
auto; ecall (t0__bytestream_to_coefficients_proof param).
auto; ecall (t0__bytestream_to_coefficients_proof param).
auto; ecall (t0__bytestream_to_coefficients_proof param).
by auto => /> *.
qed.

lemma t0__decode_proof _t0 _b_t0 _encoded _b_encoded :
      (t0__decode_spec _t0 _b_t0 _encoded _b_encoded).
proof.
hint +safety.
rewrite /t0__decode_spec; proc.
conseq (_ :
     b_encoded = BArray3328.init_arr (W8.of_int 255)
  ==> BArray8192.is_init b_t0 0 (4 * (8 * 256))
   /\ valid trace_t0__decode).
+ by move=> &hr />; rewrite -!(BI3328.is_init_full _ 3328) //.
unroll for ^while.
auto; ecall (t0____decode_polynomial_proof param_0 b_param_0 param b_param).
auto; ecall (t0____decode_polynomial_proof param_0 b_param_0 param b_param).
auto; ecall (t0____decode_polynomial_proof param_0 b_param_0 param b_param).
auto; ecall (t0____decode_polynomial_proof param_0 b_param_0 param b_param).
auto; ecall (t0____decode_polynomial_proof param_0 b_param_0 param b_param).
auto; ecall (t0____decode_polynomial_proof param_0 b_param_0 param b_param).
auto; ecall (t0____decode_polynomial_proof param_0 b_param_0 param b_param).
auto; ecall (t0____decode_polynomial_proof param_0 b_param_0 param b_param).
by auto => /> *.
qed.

lemma t1__coefficients_to_bytestream_proof _coefficients :
      (t1__coefficients_to_bytestream_spec _coefficients).
proof.
hint +safety.
rewrite /t1__coefficients_to_bytestream_spec; proc.
conseq (_ : _ ==> valid trace_t1__coefficients_to_bytestream).
by auto => /> *.
qed.

lemma t1__encode_polynomial_proof _t1_encoded _b_t1_encoded _t1 _b_t1 :
      (t1__encode_polynomial_spec _t1_encoded _b_t1_encoded _t1 _b_t1).
proof.
hint +safety.
rewrite /t1__encode_polynomial_spec; proc.
conseq (_ :
     b_t1 = BArray1024.init_arr (W8.of_int 255)
  ==> BArray320.is_init b_t1_encoded 0 (((23 - 13) * 256) %/ 8)
   /\ valid trace_t1__encode_polynomial).
+ by move=> &hr />; rewrite -!(BI1024.is_init_full _ 1024) //.
do 2! (unroll for ^while).
cfold* ^output_offset<-.
auto; ecall (t1__coefficients_to_bytestream_proof param_0).
auto; ecall (t1__coefficients_to_bytestream_proof param).
auto; ecall (t1__coefficients_to_bytestream_proof param).
auto; ecall (t1__coefficients_to_bytestream_proof param).
auto; ecall (t1__coefficients_to_bytestream_proof param).
auto; ecall (t1__coefficients_to_bytestream_proof param).
auto; ecall (t1__coefficients_to_bytestream_proof param).
auto; ecall (t1__coefficients_to_bytestream_proof param).
auto; ecall (t1__coefficients_to_bytestream_proof param).
auto; ecall (t1__coefficients_to_bytestream_proof param).
auto; ecall (t1__coefficients_to_bytestream_proof param).
auto; ecall (t1__coefficients_to_bytestream_proof param).
auto; ecall (t1__coefficients_to_bytestream_proof param).
auto; ecall (t1__coefficients_to_bytestream_proof param).
auto; ecall (t1__coefficients_to_bytestream_proof param).
auto; ecall (t1__coefficients_to_bytestream_proof param).
auto; ecall (t1__coefficients_to_bytestream_proof param).
auto; ecall (t1__coefficients_to_bytestream_proof param).
auto; ecall (t1__coefficients_to_bytestream_proof param).
auto; ecall (t1__coefficients_to_bytestream_proof param).
auto; ecall (t1__coefficients_to_bytestream_proof param).
auto; ecall (t1__coefficients_to_bytestream_proof param).
auto; ecall (t1__coefficients_to_bytestream_proof param).
auto; ecall (t1__coefficients_to_bytestream_proof param).
auto; ecall (t1__coefficients_to_bytestream_proof param).
auto; ecall (t1__coefficients_to_bytestream_proof param).
auto; ecall (t1__coefficients_to_bytestream_proof param).
auto; ecall (t1__coefficients_to_bytestream_proof param).
auto; ecall (t1__coefficients_to_bytestream_proof param).
auto; ecall (t1__coefficients_to_bytestream_proof param).
auto; ecall (t1__coefficients_to_bytestream_proof param).
auto; ecall (t1__coefficients_to_bytestream_proof param).
by auto => /> *.
qed.

lemma t1____encode_proof _encoded _b_encoded _t1 _b_t1 :
      (t1____encode_spec _encoded _b_encoded _t1 _b_t1).
proof.
hint +safety.
rewrite /t1____encode_spec; proc.
conseq (_ :
     b_t1 = BArray8192.init_arr (W8.of_int 255)
  ==> BArray2560.is_init b_encoded 0 (8 * (((23 - 13) * 256) %/ 8))
   /\ valid trace_t1____encode).
+ by move=> &hr />; rewrite -!(BI8192.is_init_full _ 8192) //.
unroll for ^while.
auto; ecall (t1__encode_polynomial_proof param_0 b_param_0 param b_param).
auto; ecall (t1__encode_polynomial_proof param_0 b_param_0 param b_param).
auto; ecall (t1__encode_polynomial_proof param_0 b_param_0 param b_param).
auto; ecall (t1__encode_polynomial_proof param_0 b_param_0 param b_param).
auto; ecall (t1__encode_polynomial_proof param_0 b_param_0 param b_param).
auto; ecall (t1__encode_polynomial_proof param_0 b_param_0 param b_param).
auto; ecall (t1__encode_polynomial_proof param_0 b_param_0 param b_param).
auto; ecall (t1__encode_polynomial_proof param_0 b_param_0 param b_param).
by auto => /> *.
qed.

lemma t1__decode_polynomial_proof _t1 _b_t1 _t1_encoded _b_t1_encoded :
      (t1__decode_polynomial_spec _t1 _b_t1 _t1_encoded _b_t1_encoded).
proof.
hint +safety.
rewrite /t1__decode_polynomial_spec; proc.
conseq (_ :
     b_t1_encoded = BArray320.init_arr (W8.of_int 255)
  ==> BArray1024.is_init b_t1 0 (4 * 256)
   /\ valid trace_t1__decode_polynomial).
+ by move=> &hr />; rewrite -!(BI320.is_init_full _ 320) //.
unroll for ^while.
cfold* ^input_offset<-.
by auto => /> *.
qed.

lemma signature____encode_hint_proof _signature _b_signature _hint _b_hint :
  signature____encode_hint_spec _signature _b_signature _hint _b_hint.
proof.
hint +safety.
rewrite /signature____encode_hint_spec; proc.
conseq (_ :
     b_hint = BArray8192.init_arr (W8.of_int 255)
  /\ BArray4627.is_init b_signature 0 4544
  ==> BArray4627.is_init b_signature 0 ((64 + (7 * ((20 * 256) %/ 8))) + (75 + 8))
   /\ valid trace_signature____encode_hint).
+ by move=> &hr />; rewrite -!(BI8192.is_init_full _ 8192) //.
do 2! (unroll for ^while).
(* the hint section of the signature is zeroed first, then written in place:
   the signature stays initialised throughout the three nested loops *)
while (b_hint = BArray8192.init_arr (W8.of_int 255) /\ BArray4627.is_init b_signature 0 4627
    /\ 0 <= hints_written <= 75 /\ 0 <= i <= 8 /\ condition_row = (i < 8)
    /\ valid trace_signature____encode_hint).
+ wp.
  while (b_hint = BArray8192.init_arr (W8.of_int 255) /\ BArray4627.is_init b_signature 0 4627
      /\ 0 <= hints_written <= 75 /\ 0 <= i < 8 /\ 0 <= j /\ 4 * j = offset - i * 1024
      /\ 0 <= offset /\ offset %% 32 = 0 /\ offset <= bound /\ bound = i * 1024 + 1024
      /\ condition_group = (offset < bound) /\ valid trace_signature____encode_hint).
  + wp.
    while (b_hint = BArray8192.init_arr (W8.of_int 255) /\ BArray4627.is_init b_signature 0 4627
        /\ 0 <= hints_written <= 75 /\ 0 <= i < 8 /\ 0 <= j /\ 4 * j = offset - i * 1024
        /\ 0 <= offset /\ offset %% 32 = 0 /\ offset < bound /\ bound = i * 1024 + 1024
        /\ valid trace_signature____encode_hint).
    + auto => /> &hr hinit hw0 hw hi0 hi hj0 hj ho0 hmod hob hvalid hbit.
      split; last smt().
      move=> hroom.
      rewrite BI4627.is_init_set8_in 1,2:/# /=.
      split; last smt().
      smt(BI4627.is_init_sub).
    wp; ecall (__lane_signs_proof param).
    auto => /> &hr hinit hw0 hw hi0 hi hj0 hj ho0 hmod hob hvalid hlt.
    smt().
  auto => /> &hr hinit hw0 hw hi0 hi hvalid hlt.
  rewrite /JUtils.(`<<`) /=.
  split; first smt().
  move=> b_sig hw' offset0 cg hinit' hw0' hw'' ho0 hmod hob hvalid'.
  rewrite BI4627.is_init_set8_in 1,2:/# /=.
  smt(BI4627.is_init_sub).
by auto => /> &hr hinit.
qed.

lemma signature____zero_proof _signature _b_signature :
  signature____zero_spec _signature _b_signature.
proof.
hint +safety.
rewrite /signature____zero_spec; proc.
(* the bytes of the signature are written one after the other *)
while (0 <= i <= 4627 /\ BArray4627.is_init b_signature 0 i /\ valid trace_signature____zero).
+ auto => /> &hr hi0 hi hinit hvalid hlt.
  by rewrite BI4627.is_init_set8_in 1,2:/# /=; smt(BI4627.is_init_le0).
by auto => /> *; smt().
qed.

lemma signature____encode_proof _signature _b_signature _commitment_hash _b_commitment_hash _signer_response _b_signer_response _hint _b_hint :
      (signature____encode_spec _signature _b_signature _commitment_hash
      _b_commitment_hash _signer_response _b_signer_response _hint _b_hint).
proof.
hint +safety.
rewrite /signature____encode_spec; proc.
conseq (_ :
     b_commitment_hash = BArray64.init_arr (W8.of_int 255)
  /\ b_signer_response = BArray7168.init_arr (W8.of_int 255)
  /\ b_hint = BArray8192.init_arr (W8.of_int 255)
  ==> BArray4627.is_init b_signature 0 ((64 + (7 * ((20 * 256) %/ 8))) + (75 + 8))
   /\ valid trace_signature____encode).
+ by move=> &hr />; rewrite -!(BI64.is_init_full _ 64) // -!(BI7168.is_init_full _ 7168) // -!(BI8192.is_init_full _ 8192) //.
unroll for ^while.
auto; ecall (signature____encode_hint_proof param_2 b_param param_1 ((BArray8192.init_arr (W8.of_int 255)))).
auto; ecall (gamma1____encode_proof param_0 b_param_0 param ((BArray7168.init_arr (W8.of_int 255)))).
by auto => /> *.
qed.

lemma signature____decode_hint_proof _hints _b_hints _hint_encoded _b_hint_encoded :
  signature____decode_hint_spec _hints _b_hints _hint_encoded _b_hint_encoded.
proof.
hint +safety.
rewrite /signature____decode_hint_spec; proc.
conseq (_ :
     b_hint_encoded = BArray83.init_arr (W8.of_int 255)
  ==> (!(ill_formed_hint = W64.zero) \/ (BArray8192.is_init b_hints 0 (4 * (8 * 256))))
   /\ valid trace_signature____decode_hint).
+ by move=> &hr />; rewrite -!(BI83.is_init_full _ 83) //.
+ by move=> &hr _ ? ? ? ? [h ->] /=; rewrite BI8192.is_init_if /#.
have h10 : W64.one <> W64.zero by rewrite W64.to_uint_eq.
(* the hints are decoded row by row: a row is zeroed, then the positions of
   its hints are read from the encoding and set, until the encoding is found
   ill-formed; the padding of the encoding is checked last *)
wp.
while (b_hint_encoded = BArray83.init_arr (W8.of_int 255)
    /\ (ill_formed_hint = W64.zero \/ ill_formed_hint = W64.one)
    /\ 0 <= encoded_offset <= 75
    /\ not_done3 = (encoded_offset < 75 /\ ill_formed_hint = W64.zero)
    /\ (ill_formed_hint = W64.zero => BArray8192.is_init b_hints 0 8192)
    /\ valid trace_signature____decode_hint).
+ by auto => /> *; rewrite !setcc_or_eq0 //=; smt().
wp.
while (b_hint_encoded = BArray83.init_arr (W8.of_int 255)
    /\ (ill_formed_hint = W64.zero \/ ill_formed_hint = W64.one)
    /\ 0 <= encoded_offset <= 8 /\ 0 <= previous_true_hints_seen <= 75
    /\ not_done1 = (encoded_offset < 8 /\ ill_formed_hint = W64.zero)
    /\ (ill_formed_hint = W64.zero => BArray8192.is_init b_hints 0 (1024 * encoded_offset))
    /\ valid trace_signature____decode_hint).
+ (* a row: zeroed first *)
  seq 13 : (b_hint_encoded = BArray83.init_arr (W8.of_int 255)
      /\ ill_formed_hint = W64.zero /\ 0 <= encoded_offset < 8
      /\ 0 <= previous_true_hints_seen <= 75 /\ decoded_offset = 256 * encoded_offset
      /\ BArray8192.is_init b_hints 0 (1024 * (encoded_offset + 1))
      /\ 0 <= current_true_hints_seen < 256
      /\ condition_decreasing = (current_true_hints_seen < previous_true_hints_seen)
      /\ valid trace_signature____decode_hint).
  + wp.
    while (b_hint_encoded = BArray83.init_arr (W8.of_int 255)
        /\ ill_formed_hint = W64.zero /\ 0 <= encoded_offset < 8
        /\ 0 <= previous_true_hints_seen <= 75 /\ decoded_offset = 256 * encoded_offset
        /\ 0 <= k <= 32
        /\ BArray8192.is_init b_hints 0 (1024 * encoded_offset + 32 * k)
        /\ valid trace_signature____decode_hint).
    + auto => /> *.
      rewrite BI8192.is_init_set256d_in 1,2:/# /=.
      smt(BI8192.is_init_sub).
    auto => /> *.
    rewrite /JUtils.(`<<`) /SLH64.protect_64 /=.
    split; first smt().
    move=> *; rewrite ?W8u8.to_uint_zeroextu64; smt(to_uint_W8_lt256).
  (* then the hints of the row *)
  wp.
  if.
  + by auto => /> *; rewrite !setcc_or_eq0 //=; smt().
  sp.
  if.
  + by auto => /> *; rewrite !setcc_or_eq0 //=; smt().
  wp.
  while (b_hint_encoded = BArray83.init_arr (W8.of_int 255)
      /\ (ill_formed_hint = W64.zero \/ ill_formed_hint = W64.one)
      /\ 0 <= encoded_offset < 8 /\ decoded_offset = 256 * encoded_offset
      /\ 0 <= previous_true_hints_seen <= 75 /\ 0 <= current_true_hints_seen <= 75
      /\ previous_true_hints_seen <= j <= current_true_hints_seen
      /\ not_done2 = (j < current_true_hints_seen /\ ill_formed_hint = W64.zero)
      /\ BArray8192.is_init b_hints 0 (1024 * (encoded_offset + 1))
      /\ valid trace_signature____decode_hint).
  + auto => /> &hr *.
    rewrite /SLH64.protect_64 !W8u8.to_uint_zeroextu64 !setcc_or_eq0 //=.
    have hb := to_uint_W8_lt256 hint_encoded{hr}.[j{hr}].
    rewrite BI8192.is_init_set32d_in 1,2:/# /=.
    smt(BI8192.is_init_sub).
  auto => /> *; rewrite !setcc_or_eq0 //=.
  split; first smt().
  by move=> *; rewrite !setcc_or_eq0 //=; smt().
auto => /> *; rewrite !setcc_or_eq0 //=.
split; first smt().
(* the result is negated on return: 0 stays 0, 1 becomes all ones *)
move=> eo1 ill1 nd3 tr1 hnd hill h0 h75 hf hinit hv.
case: hill => hz; [right; exact (hinit hz) | left].
by rewrite hz W64.to_uint_eq W64.to_uintN /=.
qed.

lemma signature____decode_proof _signer_response _b_signer_response _hints _b_hints _signature_encoded _b_signature_encoded :
      (signature____decode_spec _signer_response _b_signer_response _hints
      _b_hints _signature_encoded _b_signature_encoded).
proof.
hint +safety.
rewrite /signature____decode_spec; proc.
conseq (_ :
     b_signature_encoded = BArray4627.init_arr (W8.of_int 255)
  ==> BArray7168.is_init b_signer_response 0 (4 * (7 * 256))
   /\ ((result <> (W64.of_int 0)) \/ (BArray8192.is_init b_hints 0 (4 * (8 * 256))))
   /\ valid trace_signature____decode).
+ by move=> &hr />; rewrite -!(BI4627.is_init_full _ 4627) //.
+ by move=> &hr _ * /=; rewrite BI8192.is_init_if /#.
auto; ecall (signature____decode_hint_proof param_2 b_param_0 param_1 b_param).
auto; ecall (gamma1____decode_proof param_0 b_param_2 param b_param_1).
by auto => /> *; rewrite -BI8192.is_init_if.
qed.

lemma s1____encode_proof _encoded _b_encoded _s1 _b_s1 :
      (s1____encode_spec _encoded _b_encoded _s1 _b_s1).
proof.
hint +safety.
rewrite /s1____encode_spec; proc.
conseq (_ :
     b_s1 = BArray7168.init_arr (W8.of_int 255)
  ==> BArray672.is_init b_encoded 0 (7 * 96)
   /\ valid trace_s1____encode).
+ by move=> &hr />; rewrite -!(BI7168.is_init_full _ 7168) //.
unroll for ^while.
auto; ecall (error_polynomial__encode_proof param_0 b_param_0 param b_param).
auto; ecall (error_polynomial__encode_proof param_0 b_param_0 param b_param).
auto; ecall (error_polynomial__encode_proof param_0 b_param_0 param b_param).
auto; ecall (error_polynomial__encode_proof param_0 b_param_0 param b_param).
auto; ecall (error_polynomial__encode_proof param_0 b_param_0 param b_param).
auto; ecall (error_polynomial__encode_proof param_0 b_param_0 param b_param).
auto; ecall (error_polynomial__encode_proof param_0 b_param_0 param b_param).
by auto => /> *.
qed.

lemma s1____decode_proof _s1 _b_s1 _encoded _b_encoded :
      (s1____decode_spec _s1 _b_s1 _encoded _b_encoded).
proof.
hint +safety.
rewrite /s1____decode_spec; proc.
conseq (_ :
     b_encoded = BArray672.init_arr (W8.of_int 255)
  ==> BArray7168.is_init b_s1 0 (4 * (7 * 256))
   /\ valid trace_s1____decode).
+ by move=> &hr />; rewrite -!(BI672.is_init_full _ 672) //.
unroll for ^while.
auto; ecall (error_polynomial__decode_proof param_0 b_param_0 param b_param).
auto; ecall (error_polynomial__decode_proof param_0 b_param_0 param b_param).
auto; ecall (error_polynomial__decode_proof param_0 b_param_0 param b_param).
auto; ecall (error_polynomial__decode_proof param_0 b_param_0 param b_param).
auto; ecall (error_polynomial__decode_proof param_0 b_param_0 param b_param).
auto; ecall (error_polynomial__decode_proof param_0 b_param_0 param b_param).
auto; ecall (error_polynomial__decode_proof param_0 b_param_0 param b_param).
by auto => /> *.
qed.

lemma s2____encode_proof _encoded _b_encoded _s2 _b_s2 :
      (s2____encode_spec _encoded _b_encoded _s2 _b_s2).
proof.
hint +safety.
rewrite /s2____encode_spec; proc.
conseq (_ :
     b_s2 = BArray8192.init_arr (W8.of_int 255)
  ==> BArray768.is_init b_encoded 0 (8 * 96)
   /\ valid trace_s2____encode).
+ by move=> &hr />; rewrite -!(BI8192.is_init_full _ 8192) //.
unroll for ^while.
auto; ecall (error_polynomial__encode_proof param_0 b_param_0 param b_param).
auto; ecall (error_polynomial__encode_proof param_0 b_param_0 param b_param).
auto; ecall (error_polynomial__encode_proof param_0 b_param_0 param b_param).
auto; ecall (error_polynomial__encode_proof param_0 b_param_0 param b_param).
auto; ecall (error_polynomial__encode_proof param_0 b_param_0 param b_param).
auto; ecall (error_polynomial__encode_proof param_0 b_param_0 param b_param).
auto; ecall (error_polynomial__encode_proof param_0 b_param_0 param b_param).
auto; ecall (error_polynomial__encode_proof param_0 b_param_0 param b_param).
by auto => /> *.
qed.

lemma s2____decode_proof _s2 _b_s2 _encoded _b_encoded :
      (s2____decode_spec _s2 _b_s2 _encoded _b_encoded).
proof.
hint +safety.
rewrite /s2____decode_spec; proc.
conseq (_ :
     b_encoded = BArray768.init_arr (W8.of_int 255)
  ==> BArray8192.is_init b_s2 0 (4 * (8 * 256))
   /\ valid trace_s2____decode).
+ by move=> &hr />; rewrite -!(BI768.is_init_full _ 768) //.
unroll for ^while.
auto; ecall (error_polynomial__decode_proof param_0 b_param_0 param b_param).
auto; ecall (error_polynomial__decode_proof param_0 b_param_0 param b_param).
auto; ecall (error_polynomial__decode_proof param_0 b_param_0 param b_param).
auto; ecall (error_polynomial__decode_proof param_0 b_param_0 param b_param).
auto; ecall (error_polynomial__decode_proof param_0 b_param_0 param b_param).
auto; ecall (error_polynomial__decode_proof param_0 b_param_0 param b_param).
auto; ecall (error_polynomial__decode_proof param_0 b_param_0 param b_param).
auto; ecall (error_polynomial__decode_proof param_0 b_param_0 param b_param).
by auto => /> *.
qed.

lemma error_4x____bytestream_to_coefficients_proof _bytestream _nibble_mask :
      (error_4x____bytestream_to_coefficients_spec _bytestream _nibble_mask).
proof.
hint +safety.
rewrite /error_4x____bytestream_to_coefficients_spec; proc.
conseq (_ : _ ==> valid trace_error_4x____bytestream_to_coefficients).
by auto => /> *.
qed.

(* the write-out of a group, with the bound on the bytes it adds: 32 bytes are
   written at bytes_filled, which advances by 4 bytes per accepted candidate.
   The acceptance mask of the group is a byte: its row of the compaction
   table is in bounds, and at most 8 candidates are accepted *)
lemma error_4x____write_out_8_coefficients_exact _error _b_error _bytes_filled _good_overall
    _coefficient_block _table _b_table :
  hoare [M.error_4x____write_out_8_coefficients :
       _b_table = b_shuffle_table_pointer /\ _table = shuffle_table_pointer
    /\ _coefficient_block = coefficient_block /\ _good_overall = good_overall
    /\ _bytes_filled = bytes_filled /\ _b_error = b_error /\ _error = error
    /\ BArray1024.is_init _b_error 0 (to_uint _bytes_filled)
    /\ BArray2048.is_init _b_table 0 2048
    /\ to_uint _bytes_filled <= 992 /\ to_uint _bytes_filled %% 4 = 0
    ==>
       BArray1024.is_init res.`2 0 (to_uint res.`3)
    /\ to_uint _bytes_filled <= to_uint res.`3 <= to_uint _bytes_filled + 32
    /\ to_uint res.`3 %% 4 = 0
    /\ valid res.`5 ].
proof.
hint +safety.
proc; auto => /> hinit htab hle hmod.
have hg : to_uint (zeroextu64 (truncateu8 _good_overall)) < 256.
+ by rewrite W8u8.to_uint_zeroextu64; smt(to_uint_W8_lt256).
have hp := to_uint_popcnt64_byte _ hg.
have hcmp := W64.to_uint_cmp _bytes_filled.
rewrite (W64.to_uintM_small (W64.of_int 8)) /= 1:/#.
rewrite /LEA_64 WE64.to_uint_addmul_small /= 1:/#.
rewrite BI1024.is_init_set256d_grow //= 1:/# W64.uleE WE64.umod_eq0 /= hmod /=.
by smt(W64.to_uint_cmp).
qed.

lemma error_4x____write_out_8_coefficients_proof _error _b_error _bytes_filled _good_overall
    _coefficient_block _table _b_table :
  error_4x____write_out_8_coefficients_spec _error _b_error _bytes_filled _good_overall
    _coefficient_block _table _b_table.
proof.
rewrite /error_4x____write_out_8_coefficients_spec.
conseq (error_4x____write_out_8_coefficients_exact _error _b_error _bytes_filled
          _good_overall _coefficient_block _table _b_table).
+ by move=> &hr />; rewrite W64.uleE WE64.umod_eq0.
move=> &hr /> hinit htab; rewrite W64.uleE WE64.umod_eq0 /= => hle hmod r hri hlo hhi hrm hv.
by rewrite W64.uleE WE64.umod_eq0 /= hrm /= /#.
qed.

(* the write-out of a block: four groups *)
lemma error_4x____write_out_32_coefficients_exact _error _b_error _bytes_filled _good_overall
    _coefficients _table _b_table :
  hoare [M.error_4x____write_out_32_coefficients :
       _b_table = b_shuffle_table_pointer /\ _table = shuffle_table_pointer
    /\ _coefficients = coefficients /\ _good_overall = good_overall
    /\ _bytes_filled = bytes_filled /\ _b_error = b_error /\ _error = error
    /\ BArray1024.is_init _b_error 0 (to_uint _bytes_filled)
    /\ BArray2048.is_init _b_table 0 2048
    /\ to_uint _bytes_filled <= 896 /\ to_uint _bytes_filled %% 4 = 0
    ==>
       BArray1024.is_init res.`2 0 (to_uint res.`3)
    /\ to_uint _bytes_filled <= to_uint res.`3 <= to_uint _bytes_filled + 128
    /\ to_uint res.`3 %% 4 = 0
    /\ valid res.`4 ].
proof.
hint +safety.
proc.
auto; ecall (error_4x____write_out_8_coefficients_exact param_18 b_param param_17 param_16
               param_15 param_14 (BArray2048.init_arr (W8.of_int 255))).
auto; ecall (error_4x____write_out_8_coefficients_exact param_13 b_param_0 param_12 param_11
               param_10 param_9 (BArray2048.init_arr (W8.of_int 255))).
auto; ecall (error_4x____write_out_8_coefficients_exact param_8 b_param_1 param_7 param_6
               param_5 param_4 (BArray2048.init_arr (W8.of_int 255))).
auto; ecall (error_4x____write_out_8_coefficients_exact param_3 b_param_2 param_2 param_1
               param_0 param (BArray2048.init_arr (W8.of_int 255))).
auto => /> hinit htab hle hmod.
split; first by smt().
move=> _ r0 hi0 hl0 hh0 hm0 hv0; split; first by smt().
move=> _ r1 hi1 hl1 hh1 hm1 hv1; split; first by smt().
move=> _ r2 hi2 hl2 hh2 hm2 hv2; split; first by smt().
move=> _ r3 hi3 hl3 hh3 hm3 hv3.
rewrite !W64.uleE !WE64.umod_eq0 /= hmod hm0 hm1 hm2 hm3 /=.
by smt().
qed.

lemma error_4x____write_out_32_coefficients_proof _error _b_error _bytes_filled _good_overall
    _coefficients _table _b_table :
  error_4x____write_out_32_coefficients_spec _error _b_error _bytes_filled _good_overall
    _coefficients _table _b_table.
proof.
rewrite /error_4x____write_out_32_coefficients_spec.
conseq (error_4x____write_out_32_coefficients_exact _error _b_error _bytes_filled
          _good_overall _coefficients _table _b_table).
+ by move=> &hr />; rewrite W64.uleE WE64.umod_eq0.
move=> &hr /> hinit htab; rewrite W64.uleE WE64.umod_eq0 /= => hle hmod r hri hlo hhi hrm hv.
by rewrite W64.uleE WE64.umod_eq0 /= hrm /= /#.
qed.

lemma error_4x__rejection_sample_multiple_blocks_proof _error _b_error _randombytes _b_randombytes :
  error_4x__rejection_sample_multiple_blocks_spec _error _b_error _randombytes _b_randombytes.
proof.
hint +safety.
rewrite /error_4x__rejection_sample_multiple_blocks_spec; proc.
inline error_4x____reduce_coefficient.
conseq (_ :
     b_randombytes = BArray272.init_arr (W8.of_int 255)
  ==> BArray1024.is_init b_error 0 (W64.to_uint ((W64.of_int 4) * filled))
   /\ filled \ule (W64.of_int 256)
   /\ valid trace_error_4x__rejection_sample_multiple_blocks).
+ by move=> &hr />; rewrite -!(BI272.is_init_full _ 272) //.
+ by move=> />.
wp.
(* one candidate at a time, stored at the first missing position, which
   advances by the acceptance bit of the candidate *)
while (b_randombytes = BArray272.init_arr (W8.of_int 255)
    /\ to_uint filled <= 256 /\ BArray1024.is_init b_error 0 (4 * to_uint filled)
    /\ to_uint candidate_index <= 544
    /\ condition_loop = (to_uint filled < 256 /\ to_uint candidate_index < 544)
    /\ valid trace_error_4x__rejection_sample_multiple_blocks).
+ auto => /> &hr hle hinit hci hvalid hf hn.
  rewrite /SLH64.protect_32.
  have hc1 : to_uint (candidate_index{hr} + W64.one) = to_uint candidate_index{hr} + 1.
  + by rewrite W64.to_uintD_small /= /#.
  pose a := W2u32.zeroextu64 _.
  have ha : 0 <= to_uint a <= 1.
  + by rewrite /a to_uint_zeroextu64 /(`>>`) /= WE32.to_uint_shr_msb; case: (W32.msb _).
  have hfD : to_uint (filled{hr} + a) = to_uint filled{hr} + to_uint a.
  + by rewrite W64.to_uintD_small; smt(W64.to_uint_cmp).
  rewrite W64.shr_div_le //= hc1 hfD.
  rewrite BI1024.is_init_set32d_grow /= 1:mulzC // 1:/#.
  rewrite WE64.slt0_andw !WE64.slt0_sub //= ?hfD ?hc1; 1,2: smt(W64.to_uint_cmp).
  by smt(W64.to_uint_cmp).
wp.
(* groups of 8 candidates while 8 more coefficients fit *)
while (b_randombytes = BArray272.init_arr (W8.of_int 255)
    /\ to_uint bytes_filled <= 1024 /\ to_uint bytes_filled %% 4 = 0
    /\ BArray1024.is_init b_error 0 (to_uint bytes_filled)
    /\ to_uint xof_offset <= 272
    /\ condition_loop = (to_uint bytes_filled <= 992 /\ to_uint xof_offset <= 256)
    /\ valid trace_error_4x__rejection_sample_multiple_blocks).
+ auto; ecall (error_4x____write_out_8_coefficients_exact param_19 b_param param_18 param_17
                 param_16 param_15 (BArray2048.init_arr (W8.of_int 255))).
  auto; ecall (error_4x____bytestream_to_coefficients_proof param_14 param_13).
  auto => /> &hr hle hmod hinit hxo hvalid hbf hoff.
  have hx4 : to_uint (xof_offset{hr} + W64.of_int 4) = to_uint xof_offset{hr} + 4.
  + by rewrite W64.to_uintD_small W64.of_uintK /= /#.
  move=> r0 hv0 r1 h1 h2 h3 h4 h5.
  rewrite WE64.sge0_orw !WE64.sge0_sub //= ?hx4 1,2:/#.
  rewrite W64.uleE WE64.umod_eq0 /= h4 /=.
  by smt(W64.to_uint_cmp).
wp.
(* whole blocks while 32 more coefficients fit *)
while (b_randombytes = BArray272.init_arr (W8.of_int 255)
    /\ to_uint bytes_filled <= 1024 /\ to_uint bytes_filled %% 4 = 0
    /\ BArray1024.is_init b_error 0 (to_uint bytes_filled)
    /\ to_uint xof_offset <= 272
    /\ condition_loop = (to_uint bytes_filled <= 896 /\ to_uint xof_offset <= 256)
    /\ valid trace_error_4x__rejection_sample_multiple_blocks).
+ auto; ecall (error_4x____write_out_32_coefficients_exact param_12 b_param_0 param_11 param_10
                 param_9 param_8 (BArray2048.init_arr (W8.of_int 255))).
  auto; ecall (error_4x____bytestream_to_coefficients_proof param_7 param_6).
  auto => /> &hr hle hmod hinit hxo hvalid hbf hoff.
  have hx16 : to_uint (xof_offset{hr} + W64.of_int 16) = to_uint xof_offset{hr} + 16.
  + by rewrite W64.to_uintD_small W64.of_uintK /= /#.
  move=> r0 hv0 r1 h1 h2 h3 h4 h5.
  rewrite WE64.sge0_orw !WE64.sge0_sub //= ?hx16 1,2:/#.
  rewrite W64.uleE WE64.umod_eq0 /= h4 /=.
  by smt(W64.to_uint_cmp).
wp.
(* the first 8 blocks: at most 8 bytes of coefficients per byte so far *)
while (b_randombytes = BArray272.init_arr (W8.of_int 255)
    /\ to_uint bytes_filled <= 1024 /\ to_uint bytes_filled %% 4 = 0
    /\ BArray1024.is_init b_error 0 (to_uint bytes_filled)
    /\ to_uint xof_offset <= 128 /\ to_uint xof_offset %% 16 = 0
    /\ to_uint bytes_filled <= 8 * to_uint xof_offset
    /\ condition_loop = (to_uint xof_offset < 128)
    /\ valid trace_error_4x__rejection_sample_multiple_blocks).
+ auto; ecall (error_4x____write_out_32_coefficients_exact param_5 b_param_1 param_4 param_3
                 param_2 param_1 (BArray2048.init_arr (W8.of_int 255))).
  auto; ecall (error_4x____bytestream_to_coefficients_proof param_0 param).
  auto => /> &hr hle hmod hinit hxo hxm hb8 hvalid hoff.
  have hx16 : to_uint (xof_offset{hr} + W64.of_int 16) = to_uint xof_offset{hr} + 16.
  + by rewrite W64.to_uintD_small W64.of_uintK /= /#.
  move=> r0 hv0; (split; first by smt()) => _ r1 h1 h2 h3 h4 h5.
  rewrite W64.ultE /= hx16 W64.uleE WE64.umod_eq0 /= h4 /=.
  by smt(W64.to_uint_cmp).
(* between the loops *)
auto => />.
move=> b0 bf0 cl0 tr0 off0 _ hbf0 hmod0 hi0 hoff0 _ _ _ hv0.
split; first by rewrite WE64.sge0_orw !WE64.sge0_sub //=; smt().
move=> b1 bf1 cl1 tr1 off1 _ hbf1 hmod1 hi1 hoff1 _ hv1.
split; first by rewrite WE64.sge0_orw !WE64.sge0_sub //=; smt().
move=> b2 bf2 cl2 tr2 off2 _ hbf2 hmod2 hi2 hoff2 _ hv2.
have hsr : to_uint (bf2 `>>` W8.of_int 2) = to_uint bf2 %/ 4 by rewrite W64.shr_div_le.
have hsl : to_uint (off2 `<<` W8.one) = 2 * to_uint off2.
+ by rewrite /(`<<`) /= WE64.to_uint_shl_small //= /#.
rewrite WE64.slt0_andw !WE64.slt0_sub //= ?hsr ?hsl; 1,2: smt().
have -> : 4 * (to_uint bf2 %/ 4) = to_uint bf2 by smt().
split; first by rewrite hi2 /=; smt().
move=> b3 ci cl3 f tr3 _ hf hi3 hci _ hv3.
by rewrite to_uint_mul4 1:/# hi3 W64.uleE /=.
qed.

lemma error_4x__rejection_sample_one_block_proof _error _b_error _filled _randombytes _b_randombytes :
  error_4x__rejection_sample_one_block_spec _error _b_error _filled _randombytes _b_randombytes.
proof.
hint +safety.
rewrite /error_4x__rejection_sample_one_block_spec; proc.
inline error_4x____reduce_coefficient.
conseq (_ :
     b_randombytes = BArray136.init_arr (W8.of_int 255)
  /\ BArray1024.is_init b_error 0 (4 * to_uint filled)
  /\ to_uint filled < 256
  ==> BArray1024.is_init b_error 0 (W64.to_uint ((W64.of_int 4) * filled))
   /\ filled \ule (W64.of_int 256)
   /\ valid trace_error_4x__rejection_sample_one_block).
+ move=> &hr /> hb hinit hle.
  move: hle hinit; rewrite W64.ultE /= => hle; rewrite to_uint_mul4 1:/# => hinit.
  by rewrite -(BI136.is_init_full _ 136) // hb.
+ by move=> />.
have h01 : W64.zero <> W64.one by rewrite W64.to_uint_eq.
(* each byte of the block gives two candidate coefficients, kept when they
   are below the rejection bound, until the polynomial is full or the block
   exhausted; the stop flag is only raised, never reset, inside the loop *)
while (b_randombytes = BArray136.init_arr (W8.of_int 255)
    /\ to_uint filled <= 256 /\ BArray1024.is_init b_error 0 (4 * to_uint filled)
    /\ to_uint xof_offset <= 136
    /\ (stop_sampling = W64.zero \/ stop_sampling = W64.one)
    /\ condition_loop = (stop_sampling <> W64.one)
    /\ (stop_sampling = W64.zero => to_uint xof_offset < 136 /\ to_uint filled < 256)
    /\ valid trace_error_4x__rejection_sample_one_block).
+ auto => /> &hr hle hinit hxo hstop hbnd hvalid hne.
  have hz : stop_sampling{hr} = W64.zero by smt().
  have [hlt hlt2] := hbnd hz.
  have hf0 := W64.to_uint_cmp filled{hr}; have hx0 := W64.to_uint_cmp xof_offset{hr}.
  have hx1 : to_uint (xof_offset{hr} + W64.of_int 1) = to_uint xof_offset{hr} + 1.
  + by rewrite W64.to_uintD_small W64.of_uintK /= /#.
  have hf1 : to_uint (filled{hr} + W64.of_int 1) = to_uint filled{hr} + 1.
  + by rewrite W64.to_uintD_small W64.of_uintK /= /#.
  have hf2 : to_uint (filled{hr} + W64.of_int 1 + W64.of_int 1) = to_uint filled{hr} + 2.
  + by rewrite W64.to_uintD_small hf1 W64.of_uintK /= /#.
  have hs1 : BArray1024.is_init
      (BArray1024.set32d b_error{hr} (to_uint filled{hr} * 4) (W32.of_int 4294967295))
      0 (4 * (to_uint filled{hr} + 1)).
  + by rewrite BI1024.is_init_set32d_in 1,2:/# /=; smt(BI1024.is_init_le0).
  have hs2 : BArray1024.is_init
      (BArray1024.set32d
         (BArray1024.set32d b_error{hr} (to_uint filled{hr} * 4) (W32.of_int 4294967295))
         ((to_uint filled{hr} + 1) * 4) (W32.of_int 4294967295))
      0 (4 * (to_uint filled{hr} + 2)).
  + by rewrite BI1024.is_init_set32d_in 1,2:/# /=; smt(BI1024.is_init_le0).
  rewrite ?W64.uleE ?W64.ultE ?hx1 ?hf1 ?hf2 /=.
  smt().
auto => /> &hr hle hinit.
rewrite ?W64.uleE ?W64.ultE /= to_uint_mul4 1:/#.
by split; [smt() | move=> *; rewrite to_uint_mul4 1:/# W64.uleE /= /#].
qed.

lemma error_4x____shake256_squeeze_multiple_blocks_4x_proof _state _b_state _b0 _b_b0 _b1 _b_b1 _b2 _b_b2 _b3 _b_b3 :
      (error_4x____shake256_squeeze_multiple_blocks_4x_spec _state _b_state
      _b0 _b_b0 _b1 _b_b1 _b2 _b_b2 _b3 _b_b3).
proof.
hint +safety.
rewrite /error_4x____shake256_squeeze_multiple_blocks_4x_spec; proc.
conseq (_ :
     b_state = BArray800.init_arr (W8.of_int 255)
  ==> BArray800.is_init b_state 0 (32 * 25)
   /\ BArray272.is_init b_b0 0 (2 * 136)
   /\ BArray272.is_init b_b1 0 (2 * 136)
   /\ BArray272.is_init b_b2 0 (2 * 136)
   /\ BArray272.is_init b_b3 0 (2 * 136)
   /\ valid trace_error_4x____shake256_squeeze_multiple_blocks_4x).
+ by move=> &hr />; rewrite -!(BI800.is_init_full _ 800) //.
+ by move=> />.
unroll for ^while.
auto; ecall (shake256_squeezeblock4x_proof param_3 ((BArray800.init_arr (W8.of_int 255))) param_2 b_param_2 param_1 b_param_1 param_0 b_param_0 param b_param).
auto; ecall (shake256_squeezeblock4x_proof param_3 ((BArray800.init_arr (W8.of_int 255))) param_2 b_param_2 param_1 b_param_1 param_0 b_param_0 param b_param).
by auto => /> *.
qed.

lemma error_4x____sample_polynomials_proof _rho_prime _b_rho_prime _starting_domain_separator :
  error_4x____sample_polynomials_spec _rho_prime _b_rho_prime _starting_domain_separator.
proof.
hint +safety.
rewrite /error_4x____sample_polynomials_spec; proc.
have h01 : W64.zero <> W64.one by rewrite W64.to_uint_eq.
(* a polynomial is complete once its count of coefficients reaches 256 *)
have hfull : forall (b : BArray1024.t) (f : W64.t),
    BArray1024.is_init b 0 (to_uint (W64.of_int 4 * f)) => f \ule W64.of_int 256 =>
    !(f \ult W64.of_int 256) => BArray1024.is_init b 0 1024.
+ move=> b f hb; rewrite W64.uleE W64.ultE /= => hle hlt.
  by move: hb; rewrite to_uint_mul4 1:/# => hb; smt().
(* the loop squeezes one more block per polynomial and extends the
   incomplete ones; it stops when the four are complete *)
while (b_buf0 = BArray272.init_arr (W8.of_int 255) /\ b_buf1 = BArray272.init_arr (W8.of_int 255)
    /\ b_buf2 = BArray272.init_arr (W8.of_int 255) /\ b_buf3 = BArray272.init_arr (W8.of_int 255)
    /\ BArray1024.is_init b_polynomial0 0 (to_uint (W64.of_int 4 * filled0))
    /\ filled0 \ule W64.of_int 256
    /\ BArray1024.is_init b_polynomial1 0 (to_uint (W64.of_int 4 * filled1))
    /\ filled1 \ule W64.of_int 256
    /\ BArray1024.is_init b_polynomial2 0 (to_uint (W64.of_int 4 * filled2))
    /\ filled2 \ule W64.of_int 256
    /\ BArray1024.is_init b_polynomial3 0 (to_uint (W64.of_int 4 * filled3))
    /\ filled3 \ule W64.of_int 256
    /\ (stop_sampling = W64.zero \/ stop_sampling = W64.one)
    /\ (stop_sampling = W64.one =>
          !(filled0 \ult W64.of_int 256) /\ !(filled1 \ult W64.of_int 256)
          /\ !(filled2 \ult W64.of_int 256) /\ !(filled3 \ult W64.of_int 256))
    /\ valid trace_error_4x____sample_polynomials).
+ seq 32 : (b_buf0 = BArray272.init_arr (W8.of_int 255) /\ b_buf1 = BArray272.init_arr (W8.of_int 255)
      /\ b_buf2 = BArray272.init_arr (W8.of_int 255) /\ b_buf3 = BArray272.init_arr (W8.of_int 255)
      /\ BArray1024.is_init b_polynomial0 0 (to_uint (W64.of_int 4 * filled0))
      /\ filled0 \ule W64.of_int 256
      /\ BArray1024.is_init b_polynomial1 0 (to_uint (W64.of_int 4 * filled1))
      /\ filled1 \ule W64.of_int 256
      /\ BArray1024.is_init b_polynomial2 0 (to_uint (W64.of_int 4 * filled2))
      /\ filled2 \ule W64.of_int 256
      /\ BArray1024.is_init b_polynomial3 0 (to_uint (W64.of_int 4 * filled3))
      /\ filled3 \ule W64.of_int 256
      /\ valid trace_error_4x____sample_polynomials).
  + auto; ecall (shake256_squeezeblock4x_proof param_19 (BArray800.init_arr (W8.of_int 255))
                   param_18 b_param_10 param_17 b_param_9 param_16 b_param_8 param_15 b_param_7).
    by auto => /> *; smt().
  seq 1 : (b_buf0 = BArray272.init_arr (W8.of_int 255) /\ b_buf1 = BArray272.init_arr (W8.of_int 255)
      /\ b_buf2 = BArray272.init_arr (W8.of_int 255) /\ b_buf3 = BArray272.init_arr (W8.of_int 255)
      /\ BArray1024.is_init b_polynomial0 0 (to_uint (W64.of_int 4 * filled0))
      /\ filled0 \ule W64.of_int 256
      /\ BArray1024.is_init b_polynomial1 0 (to_uint (W64.of_int 4 * filled1))
      /\ filled1 \ule W64.of_int 256
      /\ BArray1024.is_init b_polynomial2 0 (to_uint (W64.of_int 4 * filled2))
      /\ filled2 \ule W64.of_int 256
      /\ BArray1024.is_init b_polynomial3 0 (to_uint (W64.of_int 4 * filled3))
      /\ filled3 \ule W64.of_int 256
      /\ valid trace_error_4x____sample_polynomials).
  + if; last by auto.
    auto; ecall (error_4x__rejection_sample_one_block_proof param_22 b_param_6 param_21 param_20 b_param_5).
    by auto => /> *; rewrite SBI272_136.get_sub_init_arr //=; smt().
  seq 1 : (b_buf0 = BArray272.init_arr (W8.of_int 255) /\ b_buf1 = BArray272.init_arr (W8.of_int 255)
      /\ b_buf2 = BArray272.init_arr (W8.of_int 255) /\ b_buf3 = BArray272.init_arr (W8.of_int 255)
      /\ BArray1024.is_init b_polynomial0 0 (to_uint (W64.of_int 4 * filled0))
      /\ filled0 \ule W64.of_int 256
      /\ BArray1024.is_init b_polynomial1 0 (to_uint (W64.of_int 4 * filled1))
      /\ filled1 \ule W64.of_int 256
      /\ BArray1024.is_init b_polynomial2 0 (to_uint (W64.of_int 4 * filled2))
      /\ filled2 \ule W64.of_int 256
      /\ BArray1024.is_init b_polynomial3 0 (to_uint (W64.of_int 4 * filled3))
      /\ filled3 \ule W64.of_int 256
      /\ valid trace_error_4x____sample_polynomials).
  + if; last by auto.
    auto; ecall (error_4x__rejection_sample_one_block_proof param_25 b_param_4 param_24 param_23 b_param_3).
    by auto => /> *; rewrite SBI272_136.get_sub_init_arr //=; smt().
  seq 1 : (b_buf0 = BArray272.init_arr (W8.of_int 255) /\ b_buf1 = BArray272.init_arr (W8.of_int 255)
      /\ b_buf2 = BArray272.init_arr (W8.of_int 255) /\ b_buf3 = BArray272.init_arr (W8.of_int 255)
      /\ BArray1024.is_init b_polynomial0 0 (to_uint (W64.of_int 4 * filled0))
      /\ filled0 \ule W64.of_int 256
      /\ BArray1024.is_init b_polynomial1 0 (to_uint (W64.of_int 4 * filled1))
      /\ filled1 \ule W64.of_int 256
      /\ BArray1024.is_init b_polynomial2 0 (to_uint (W64.of_int 4 * filled2))
      /\ filled2 \ule W64.of_int 256
      /\ BArray1024.is_init b_polynomial3 0 (to_uint (W64.of_int 4 * filled3))
      /\ filled3 \ule W64.of_int 256
      /\ valid trace_error_4x____sample_polynomials).
  + if; last by auto.
    auto; ecall (error_4x__rejection_sample_one_block_proof param_28 b_param_2 param_27 param_26 b_param_1).
    by auto => /> *; rewrite SBI272_136.get_sub_init_arr //=; smt().
  seq 1 : (b_buf0 = BArray272.init_arr (W8.of_int 255) /\ b_buf1 = BArray272.init_arr (W8.of_int 255)
      /\ b_buf2 = BArray272.init_arr (W8.of_int 255) /\ b_buf3 = BArray272.init_arr (W8.of_int 255)
      /\ BArray1024.is_init b_polynomial0 0 (to_uint (W64.of_int 4 * filled0))
      /\ filled0 \ule W64.of_int 256
      /\ BArray1024.is_init b_polynomial1 0 (to_uint (W64.of_int 4 * filled1))
      /\ filled1 \ule W64.of_int 256
      /\ BArray1024.is_init b_polynomial2 0 (to_uint (W64.of_int 4 * filled2))
      /\ filled2 \ule W64.of_int 256
      /\ BArray1024.is_init b_polynomial3 0 (to_uint (W64.of_int 4 * filled3))
      /\ filled3 \ule W64.of_int 256
      /\ valid trace_error_4x____sample_polynomials).
  + if; last by auto.
    auto; ecall (error_4x__rejection_sample_one_block_proof param_31 b_param_0 param_30 param_29 b_param).
    by auto => /> *; rewrite SBI272_136.get_sub_init_arr //=; smt().
  by auto => /> *; smt().
(* the first blocks are squeezed four at a time and consumed in full *)
auto; ecall (error_4x__rejection_sample_multiple_blocks_proof param_14 b_param_11 param_13
               (BArray272.init_arr (W8.of_int 255))).
auto; ecall (error_4x__rejection_sample_multiple_blocks_proof param_12 b_param_12 param_11
               (BArray272.init_arr (W8.of_int 255))).
auto; ecall (error_4x__rejection_sample_multiple_blocks_proof param_10 b_param_13 param_9
               (BArray272.init_arr (W8.of_int 255))).
auto; ecall (error_4x__rejection_sample_multiple_blocks_proof param_8 b_param_14 param_7
               (BArray272.init_arr (W8.of_int 255))).
auto; ecall (error_4x____shake256_squeeze_multiple_blocks_4x_proof param_6
               (BArray800.init_arr (W8.of_int 255)) param_5 b_param_18 param_4 b_param_17
               param_3 b_param_16 param_2 b_param_15).
auto; ecall (shake256_absorb_66_4x_proof param_1 b_param_19 param_0
               (BArray64.init_arr (W8.of_int 255)) param).
by auto => /> *; smt().
qed.

lemma sample____error_vectors_proof _rho_prime _b_rho_prime :
      (sample____error_vectors_spec _rho_prime _b_rho_prime).
proof.
hint +safety.
rewrite /sample____error_vectors_spec; proc.
conseq (_ :
     b_rho_prime = BArray64.init_arr (W8.of_int 255)
  ==> BArray8192.is_init b_s2 0 8192
   /\ BArray7168.is_init b_s1 0 7168
   /\ valid trace_sample____error_vectors).
+ by move=> &hr />; rewrite -!(BI64.is_init_full _ 64) //.
+ by move=> />.
auto; ecall (error_4x____sample_polynomials_proof param_6 ((BArray64.init_arr (W8.of_int 255))) param_5).
auto; ecall (error_4x____sample_polynomials_proof param_4 ((BArray64.init_arr (W8.of_int 255))) param_3).
auto; ecall (error_4x____sample_polynomials_proof param_2 ((BArray64.init_arr (W8.of_int 255))) param_1).
auto; ecall (error_4x____sample_polynomials_proof param_0 ((BArray64.init_arr (W8.of_int 255))) param).
by auto => /> *.
qed.

lemma sample____matrix_A_proof _rho _b_rho :
      (sample____matrix_A_spec _rho _b_rho).
proof.
hint +safety.
rewrite /sample____matrix_A_spec; proc.
conseq (_ :
     b_rho = BArray32.init_arr (W8.of_int 255)
  ==> BArray57344.is_init b_matrix_A 0 57344
   /\ valid trace_sample____matrix_A).
+ by move=> &hr />; rewrite -!(BI32.is_init_full _ 32) //.
do 15! (unroll for ^while).
auto; ecall (matrix_A____sample_4_polynomials_proof param_0 b_param_0 param b_param).
auto; ecall (matrix_A____sample_4_polynomials_proof param_0 b_param_0 param b_param).
auto; ecall (matrix_A____sample_4_polynomials_proof param_0 b_param_0 param b_param).
auto; ecall (matrix_A____sample_4_polynomials_proof param_0 b_param_0 param b_param).
auto; ecall (matrix_A____sample_4_polynomials_proof param_0 b_param_0 param b_param).
auto; ecall (matrix_A____sample_4_polynomials_proof param_0 b_param_0 param b_param).
auto; ecall (matrix_A____sample_4_polynomials_proof param_0 b_param_0 param b_param).
auto; ecall (matrix_A____sample_4_polynomials_proof param_0 b_param_0 param b_param).
auto; ecall (matrix_A____sample_4_polynomials_proof param_0 b_param_0 param b_param).
auto; ecall (matrix_A____sample_4_polynomials_proof param_0 b_param_0 param b_param).
auto; ecall (matrix_A____sample_4_polynomials_proof param_0 b_param_0 param b_param).
auto; ecall (matrix_A____sample_4_polynomials_proof param_0 b_param_0 param b_param).
auto; ecall (matrix_A____sample_4_polynomials_proof param_0 b_param_0 param b_param).
auto; ecall (matrix_A____sample_4_polynomials_proof param_0 b_param_0 param b_param).
by auto => /> *.
qed.

lemma __keygen_prf_proof _prf_output _b_prf_output _randomness _b_randomness :
      (__keygen_prf_spec _prf_output _b_prf_output _randomness _b_randomness).
proof.
hint +safety.
rewrite /__keygen_prf_spec; proc.
conseq (_ :
     b_randomness = BArray32.init_arr (W8.of_int 255)
  ==> BArray128.is_init b_prf_output 0 128
   /\ valid trace___keygen_prf).
+ by move=> &hr />; rewrite -!(BI32.is_init_full _ 32) //.
auto; ecall (_shake256_A128__A32_A2_proof param_1 b_param_0 param_0 ((BArray32.init_arr (W8.of_int 255))) param b_param).
by auto => /> *.
qed.

lemma __compute_t0_t1_proof _matrix_A _b_matrix_A _s1 _b_s1 _s2 _b_s2 :
      (__compute_t0_t1_spec _matrix_A _b_matrix_A _s1 _b_s1 _s2 _b_s2).
proof.
hint +safety.
rewrite /__compute_t0_t1_spec; proc.
conseq (_ :
     b_s2 = BArray8192.init_arr (W8.of_int 255)
  /\ b_s1 = BArray7168.init_arr (W8.of_int 255)
  /\ b_matrix_A = BArray57344.init_arr (W8.of_int 255)
  ==> BArray8192.is_init b_t0 0 8192
   /\ BArray8192.is_init b_t1 0 8192
   /\ valid trace___compute_t0_t1).
+ by move=> &hr />; rewrite -!(BI7168.is_init_full _ 7168) // -!(BI8192.is_init_full _ 8192) // -!(BI57344.is_init_full _ 57344) //.
+ by move=> />.
auto; ecall (column_vector____power2round_proof param_5 ((BArray8192.init_arr (W8.of_int 255)))).
auto; ecall (column_vector____conditionally_add_modulus_proof param_4 ((BArray8192.init_arr (W8.of_int 255)))).
auto; ecall (column_vector____add_proof param_3 ((BArray8192.init_arr (W8.of_int 255))) param_2 ((BArray8192.init_arr (W8.of_int 255)))).
auto; ecall (column_vector__invert_ntt_montgomery_proof param_1 ((BArray8192.init_arr (W8.of_int 255)))).
auto; ecall (row_vector____multiply_with_matrix_A_proof param_0 ((BArray57344.init_arr (W8.of_int 255))) param ((BArray7168.init_arr (W8.of_int 255)))).
by auto => /> *.
qed.

lemma __encode_s1_into_signing_key_proof _signing_key _b_signing_key _s1 _b_s1 :
      (__encode_s1_into_signing_key_spec _signing_key _b_signing_key 
      _s1 _b_s1).
proof.
hint +safety.
rewrite /__encode_s1_into_signing_key_spec; proc.
conseq (_ :
     b_s1 = BArray7168.init_arr (W8.of_int 255)
  /\ BArray4896.is_init b_signing_key 0 (32 + 32)
  ==> BArray4896.is_init b_signing_key 0 (32 + 32)
   /\ BArray4896.is_init b_signing_key ((32 + 32) + 64) (7 * 96)
   /\ valid trace___encode_s1_into_signing_key).
+ by move=> &hr />; rewrite -!(BI7168.is_init_full _ 7168) //.
+ by move=> />.
auto; ecall (s1____encode_proof param_0 b_param param ((BArray7168.init_arr (W8.of_int 255)))).
by auto => /> *.
qed.

lemma __encode_s2_into_signing_key_proof _signing_key _b_signing_key _s2 _b_s2 :
      (__encode_s2_into_signing_key_spec _signing_key _b_signing_key 
      _s2 _b_s2).
proof.
hint +safety.
rewrite /__encode_s2_into_signing_key_spec; proc.
conseq (_ :
     b_s2 = BArray8192.init_arr (W8.of_int 255)
  /\ BArray4896.is_init b_signing_key 0 (32 + 32)
  /\ BArray4896.is_init b_signing_key ((32 + 32) + 64) (7 * 96)
  ==> BArray4896.is_init b_signing_key 0 (32 + 32)
   /\ BArray4896.is_init b_signing_key ((32 + 32) + 64) ((7 * 96) + (8 * 96))
   /\ valid trace___encode_s2_into_signing_key).
+ by move=> &hr />; rewrite -!(BI8192.is_init_full _ 8192) //.
+ by move=> />.
auto; ecall (s2____encode_proof param_0 b_param param ((BArray8192.init_arr (W8.of_int 255)))).
by auto => /> *.
qed.

lemma __keygen_internal_proof _verification_key _b_verification_key _signing_key _b_signing_key _randomness _b_randomness :
      (__keygen_internal_spec _verification_key _b_verification_key
      _signing_key _b_signing_key _randomness _b_randomness).
proof.
hint +safety.
rewrite /__keygen_internal_spec; proc.
conseq (_ :
     b_randomness = BArray32.init_arr (W8.of_int 255)
  ==> BArray2592.is_init b_verification_key 0 (32 + (8 * (((23 - 13) * 256) %/ 8)))
   /\ BArray4896.is_init b_signing_key 0 (((((32 + 32) + 64) + (7 * 96)) + (8 * 96)) + (8 * ((13 * 256) %/ 8)))
   /\ valid trace___keygen_internal).
+ by move=> &hr />; rewrite -!(BI32.is_init_full _ 32) //.
+ by move=> />.
auto; ecall (t0____encode_proof param_16 b_param param_15 ((BArray8192.init_arr (W8.of_int 255)))).
auto; ecall (hash_verification_key_proof param_14 b_param_1 param_13 b_param_0).
auto; ecall (t1____encode_proof param_12 b_param_2 param_11 ((BArray8192.init_arr (W8.of_int 255)))).
auto; ecall (__compute_t0_t1_proof param_10 ((BArray57344.init_arr (W8.of_int 255))) param_9 ((BArray7168.init_arr (W8.of_int 255))) param_8 ((BArray8192.init_arr (W8.of_int 255)))).
auto; ecall (row_vector__ntt_proof param_7 ((BArray7168.init_arr (W8.of_int 255)))).
auto; ecall (__encode_s2_into_signing_key_proof param_6 b_param_3 param_5 ((BArray8192.init_arr (W8.of_int 255)))).
auto; ecall (__encode_s1_into_signing_key_proof param_4 b_param_4 param_3 ((BArray7168.init_arr (W8.of_int 255)))).
auto; ecall (sample____error_vectors_proof param_2 b_param_5).
auto; ecall (sample____matrix_A_proof param_1 b_param_6).
auto; ecall (__keygen_prf_proof param_0 b_param_7 param ((BArray32.init_arr (W8.of_int 255)))).
by auto => /> *.
qed.

lemma sample____mask_proof _rho_prime _b_rho_prime _domain_separator :
      (sample____mask_spec _rho_prime _b_rho_prime _domain_separator).
proof.
hint +safety.
rewrite /sample____mask_spec; proc.
conseq (_ :
     b_rho_prime = BArray64.init_arr (W8.of_int 255)
  ==> BArray7168.is_init b_mask 0 7168
   /\ valid trace_sample____mask).
+ by move=> &hr />; rewrite -!(BI64.is_init_full _ 64) //.
auto; ecall (__sample_mask_polynomial_4x_proof param_2 ((BArray64.init_arr (W8.of_int 255))) param_1).
auto; ecall (__sample_mask_polynomial_4x_proof param_0 ((BArray64.init_arr (W8.of_int 255))) param).
by auto => /> *.
qed.

lemma commitment____encode_polynomial_bits4_proof _encoded _b_encoded _commitment _b_commitment :
      (commitment____encode_polynomial_bits4_spec _encoded _b_encoded
      _commitment _b_commitment).
proof.
hint +safety.
rewrite /commitment____encode_polynomial_bits4_spec; proc.
conseq (_ :
     b_commitment = BArray1024.init_arr (W8.of_int 255)
  ==> BArray128.is_init b_encoded 0 ((4 * 256) %/ 8)
   /\ valid trace_commitment____encode_polynomial_bits4).
+ by move=> &hr />; rewrite -!(BI1024.is_init_full _ 1024) //.
unroll for ^while.
cfold* ^input_offset<-.
by auto => /> *.
qed.

lemma commitment____encode_polynomial_proof _encoded _b_encoded _commitment _b_commitment :
      (commitment____encode_polynomial_spec _encoded _b_encoded _commitment
      _b_commitment).
proof.
hint +safety.
rewrite /commitment____encode_polynomial_spec; proc.
conseq (_ :
     b_commitment = BArray1024.init_arr (W8.of_int 255)
  ==> BArray128.is_init b_encoded 0 ((4 * 256) %/ 8)
   /\ valid trace_commitment____encode_polynomial).
+ by move=> &hr />; rewrite -!(BI1024.is_init_full _ 1024) //.
auto; ecall (commitment____encode_polynomial_bits4_proof param_0 b_param param ((BArray1024.init_arr (W8.of_int 255)))).
by auto => /> *.
qed.

lemma commitment____encode_proof _commitment _b_commitment :
      (commitment____encode_spec _commitment _b_commitment).
proof.
hint +safety.
rewrite /commitment____encode_spec; proc.
conseq (_ :
     b_commitment = BArray8192.init_arr (W8.of_int 255)
  ==> BArray1024.is_init b_encoded_commitment 0 1024
   /\ valid trace_commitment____encode).
+ by move=> &hr />; rewrite -!(BI8192.is_init_full _ 8192) //.
unroll for ^while.
auto; ecall (commitment____encode_polynomial_proof param_0 b_param_0 param b_param).
auto; ecall (commitment____encode_polynomial_proof param_0 b_param_0 param b_param).
auto; ecall (commitment____encode_polynomial_proof param_0 b_param_0 param b_param).
auto; ecall (commitment____encode_polynomial_proof param_0 b_param_0 param b_param).
auto; ecall (commitment____encode_polynomial_proof param_0 b_param_0 param b_param).
auto; ecall (commitment____encode_polynomial_proof param_0 b_param_0 param b_param).
auto; ecall (commitment____encode_polynomial_proof param_0 b_param_0 param b_param).
auto; ecall (commitment____encode_polynomial_proof param_0 b_param_0 param b_param).
by auto => /> *.
qed.

lemma derive_seed_for_mask_proof _k _b_k _randomness _b_randomness _message_representative _b_message_representative _seed_for_mask _b_seed_for_mask :
      (derive_seed_for_mask_spec _k _b_k _randomness _b_randomness
      _message_representative _b_message_representative _seed_for_mask
      _b_seed_for_mask).
proof.
hint +safety.
rewrite /derive_seed_for_mask_spec; proc.
conseq (_ :
     b_k = BArray32.init_arr (W8.of_int 255)
  /\ b_randomness = BArray32.init_arr (W8.of_int 255)
  /\ b_message_representative = BArray64.init_arr (W8.of_int 255)
  ==> BArray64.is_init b_seed_for_mask 0 64
   /\ valid trace_derive_seed_for_mask).
+ by move=> &hr />; rewrite -!(BI32.is_init_full _ 32) // -!(BI64.is_init_full _ 64) //.
auto; ecall (_shake256_A64__A128_proof param_0 b_param_0 param b_param).
by auto => /> *.
qed.

(* the contract of the challenge sampler, with its tau non-zero coefficients *)
lemma sample____challenge_full _output_challenge _b_output_challenge _seed _b_seed :
  hoare [M.sample____challenge :
    output_challenge = _output_challenge /\ b_output_challenge = _b_output_challenge
    /\ seed = _seed /\ b_seed = _b_seed /\ BArray64.is_init _b_seed 0 64
    ==> (BArray1024.is_init res.`2 0 1024 /\ valid res.`3) /\ cnz res.`1 = 60].
proof.
have h := sample____challenge_proof _output_challenge _b_output_challenge _seed _b_seed.
rewrite /sample____challenge_spec in h.
conseq h sample____challenge_cnz => /> /#.
qed.

(* The products by the challenge need pos_ok of the positions, which the
   contracts cannot state: the four lemmas below are the contracts of the
   procedures with that precondition added. *)
lemma __compute_signer_response_element_proof _s1_doubled _b_s1_doubled _challenge_positions
    _b_challenge_positions _mask_element _b_mask_element _signer_response_element
    _b_signer_response_element :
  hoare [M.__compute_signer_response_element :
    s1_doubled = _s1_doubled /\ b_s1_doubled = _b_s1_doubled
    /\ challenge_positions = _challenge_positions
    /\ b_challenge_positions = _b_challenge_positions
    /\ mask_element = _mask_element /\ b_mask_element = _b_mask_element
    /\ signer_response_element = _signer_response_element
    /\ b_signer_response_element = _b_signer_response_element
    /\ BArray1024.is_init _b_s1_doubled 0 1024
    /\ BArray244.is_init _b_challenge_positions 0 244
    /\ BArray1024.is_init _b_mask_element 0 1024 /\ pos_ok _challenge_positions
    ==> BArray1024.is_init res.`2 0 1024 /\ valid res.`4].
proof.
hint +safety.
proc.
conseq (_ :
     b_s1_doubled = BArray1024.init_arr (W8.of_int 255)
  /\ b_challenge_positions = BArray244.init_arr (W8.of_int 255)
  /\ b_mask_element = BArray1024.init_arr (W8.of_int 255) /\ pos_ok challenge_positions
  ==> BArray1024.is_init b_signer_response_element 0 1024
   /\ valid trace___compute_signer_response_element).
+ by move=> &hr />; rewrite -!(BI1024.is_init_full _ 1024) // -(BI244.is_init_full _ 244).
auto; ecall (polynomial____add_reduce32_check_infinity_norm_proof param_5 b_param param_4
               (BArray1024.init_arr (W8.of_int 255)) param_3 (BArray1024.init_arr (W8.of_int 255))
               param_2).
auto; ecall (polynomial____sparse_multiply_16_proof param_1 b_param_0 param_0
               (BArray1024.init_arr (W8.of_int 255)) param (BArray244.init_arr (W8.of_int 255))).
by auto => /> *.
qed.

lemma __compute_z_and_check_norm_proof _s1_doubled _b_s1_doubled _challenge_positions
    _b_challenge_positions _mask _b_mask _signer_response _b_signer_response
    _infinity_norm_check_result :
  hoare [M.__compute_z_and_check_norm :
    s1_doubled = _s1_doubled /\ b_s1_doubled = _b_s1_doubled
    /\ challenge_positions = _challenge_positions
    /\ b_challenge_positions = _b_challenge_positions
    /\ mask = _mask /\ b_mask = _b_mask
    /\ signer_response = _signer_response /\ b_signer_response = _b_signer_response
    /\ infinity_norm_check_result = _infinity_norm_check_result
    /\ BArray7168.is_init _b_s1_doubled 0 7168
    /\ BArray244.is_init _b_challenge_positions 0 244
    /\ BArray7168.is_init _b_mask 0 7168 /\ pos_ok _challenge_positions
    ==> (res.`3 <> W64.zero \/ BArray7168.is_init res.`2 0 7168)
     /\ (_infinity_norm_check_result = W64.zero \/ res.`3 <> W64.zero)
     /\ valid res.`4].
proof.
hint +safety.
proc.
conseq (_ :
     _infinity_norm_check_result = infinity_norm_check_result
  /\ b_s1_doubled = BArray7168.init_arr (W8.of_int 255)
  /\ b_challenge_positions = BArray244.init_arr (W8.of_int 255)
  /\ b_mask = BArray7168.init_arr (W8.of_int 255) /\ pos_ok challenge_positions
  ==> (infinity_norm_check_result <> W64.of_int 0 \/ BArray7168.is_init b_signer_response 0 7168)
   /\ (_infinity_norm_check_result = W64.of_int 0 \/ infinity_norm_check_result <> W64.of_int 0)
   /\ valid trace___compute_z_and_check_norm).
+ by move=> &hr />; rewrite -!(BI7168.is_init_full _ 7168) // -!(BI244.is_init_full _ 244) //.
(* one element of the response per iteration; the loop stops early when the
   norm check of an element fails, and the response is complete otherwise; a
   failure reported on entry is kept *)
while (b_s1_doubled = BArray7168.init_arr (W8.of_int 255)
    /\ b_challenge_positions = BArray244.init_arr (W8.of_int 255)
    /\ b_mask = BArray7168.init_arr (W8.of_int 255) /\ pos_ok challenge_positions
    /\ 0 <= base <= 1792 /\ base %% 256 = 0
    /\ (base < 1792 => infinity_norm_check_result = W64.of_int 0)
    /\ (infinity_norm_check_result = W64.of_int 0
        => BArray7168.is_init b_signer_response 0 (4 * base))
    /\ (_infinity_norm_check_result = W64.of_int 0 \/ infinity_norm_check_result <> W64.of_int 0)
    /\ valid trace___compute_z_and_check_norm).
+ auto; ecall (__compute_signer_response_element_proof param_2 b_param_1 param_1
                 (BArray244.init_arr (W8.of_int 255)) param_0 b_param_0 param b_param).
  auto => /> &hr hpos hp60 h0 h1792 hmod hres hinit hmono hvalid hlt.
  rewrite SBI7168_1024.get_sub_init_arr 1,2:/# /=.
  move=> r hr2 hv.
  have hi := hinit (hres hlt).
  rewrite SBI7168_1024.is_init_set_sub_in 1..6:/# /= hi /=.
  smt().
by auto => /> *; smt().
qed.

lemma __apply_cs2_and_check_norm_proof _w0_minus_cs2 _b_w0_minus_cs2 _w0 _b_w0 _s2_doubled
    _b_s2_doubled _challenge_positions _b_challenge_positions _infinity_norm_check_result :
  hoare [M.__apply_cs2_and_check_norm :
    w0_minus_cs2 = _w0_minus_cs2 /\ b_w0_minus_cs2 = _b_w0_minus_cs2
    /\ w0 = _w0 /\ b_w0 = _b_w0 /\ s2_doubled = _s2_doubled /\ b_s2_doubled = _b_s2_doubled
    /\ challenge_positions = _challenge_positions
    /\ b_challenge_positions = _b_challenge_positions
    /\ infinity_norm_check_result = _infinity_norm_check_result
    /\ BArray8192.is_init _b_w0 0 8192 /\ BArray8192.is_init _b_s2_doubled 0 8192
    /\ BArray244.is_init _b_challenge_positions 0 244 /\ pos_ok _challenge_positions
    ==> (res.`3 <> W64.zero \/ BArray8192.is_init res.`2 0 8192)
     /\ (_infinity_norm_check_result = W64.zero \/ res.`3 <> W64.zero)
     /\ valid res.`4].
proof.
hint +safety.
proc.
conseq (_ :
     _infinity_norm_check_result = infinity_norm_check_result
  /\ b_w0 = BArray8192.init_arr (W8.of_int 255)
  /\ b_s2_doubled = BArray8192.init_arr (W8.of_int 255)
  /\ b_challenge_positions = BArray244.init_arr (W8.of_int 255) /\ pos_ok challenge_positions
  ==> (infinity_norm_check_result <> W64.of_int 0 \/ BArray8192.is_init b_w0_minus_cs2 0 8192)
   /\ (_infinity_norm_check_result = W64.of_int 0 \/ infinity_norm_check_result <> W64.of_int 0)
   /\ valid trace___apply_cs2_and_check_norm).
+ by move=> &hr />; rewrite -!(BI8192.is_init_full _ 8192) // -!(BI244.is_init_full _ 244) //.
(* one row per iteration; the loop stops early when the norm check of a row
   fails, and the difference is complete otherwise; a failure reported on
   entry is kept *)
while (b_w0 = BArray8192.init_arr (W8.of_int 255)
    /\ b_s2_doubled = BArray8192.init_arr (W8.of_int 255)
    /\ b_challenge_positions = BArray244.init_arr (W8.of_int 255) /\ pos_ok challenge_positions
    /\ 0 <= base <= 2048 /\ base %% 256 = 0
    /\ (base < 2048 => infinity_norm_check_result = W64.of_int 0)
    /\ (infinity_norm_check_result = W64.of_int 0
        => BArray8192.is_init b_w0_minus_cs2 0 (4 * base))
    /\ (_infinity_norm_check_result = W64.of_int 0 \/ infinity_norm_check_result <> W64.of_int 0)
    /\ valid trace___apply_cs2_and_check_norm).
+ auto; ecall (polynomial____subtract_reduce32_check_infinity_norm_proof param_5 b_param_0 param_4
                 b_param param_3 (BArray1024.init_arr (W8.of_int 255)) param_2).
  auto; ecall (polynomial____sparse_multiply_16_proof param_1 b_param_2 param_0 b_param_1 param
                 (BArray244.init_arr (W8.of_int 255))).
  auto => /> &hr hpos hp60 h0 h2048 hmod hres hinit hmono hvalid hlt.
  rewrite SBI8192_1024.get_sub_init_arr 1,2:/# /=.
  move=> r0 hb0 hv0 r1 hb1 hv1.
  have hi := hinit (hres hlt).
  rewrite SBI8192_1024.is_init_set_sub_in 1..6:/# /= hi /=.
  smt().
by auto => /> *; smt().
qed.

lemma __apply_ct0_and_check_norm_proof _w0_minus_cs2_plus_ct0 _b_w0_minus_cs2_plus_ct0
    _w0_minus_cs2 _b_w0_minus_cs2 _t0_doubled _b_t0_doubled _challenge_positions
    _b_challenge_positions _infinity_norm_check_result :
  hoare [M.__apply_ct0_and_check_norm :
    w0_minus_cs2_plus_ct0 = _w0_minus_cs2_plus_ct0
    /\ b_w0_minus_cs2_plus_ct0 = _b_w0_minus_cs2_plus_ct0
    /\ w0_minus_cs2 = _w0_minus_cs2 /\ b_w0_minus_cs2 = _b_w0_minus_cs2
    /\ t0_doubled = _t0_doubled /\ b_t0_doubled = _b_t0_doubled
    /\ challenge_positions = _challenge_positions
    /\ b_challenge_positions = _b_challenge_positions
    /\ infinity_norm_check_result = _infinity_norm_check_result
    /\ BArray16384.is_init _b_t0_doubled 0 16384
    /\ BArray244.is_init _b_challenge_positions 0 244
    /\ (_infinity_norm_check_result <> W64.zero \/ BArray8192.is_init _b_w0_minus_cs2 0 8192)
    /\ pos_ok _challenge_positions
    ==> (_infinity_norm_check_result <> W64.zero \/ BArray8192.is_init res.`2 0 8192)
     /\ valid res.`4].
proof.
hint +safety.
proc.
conseq (_ :
     _infinity_norm_check_result = infinity_norm_check_result
  /\ (_infinity_norm_check_result <> W64.of_int 0
      \/ b_w0_minus_cs2 = BArray8192.init_arr (W8.of_int 255))
  /\ b_t0_doubled = BArray16384.init_arr (W8.of_int 255)
  /\ b_challenge_positions = BArray244.init_arr (W8.of_int 255) /\ pos_ok challenge_positions
  ==> (_infinity_norm_check_result <> W64.of_int 0
       \/ BArray8192.is_init b_w0_minus_cs2_plus_ct0 0 8192)
   /\ valid trace___apply_ct0_and_check_norm).
+ by move=> &hr />; rewrite -!(BI8192.is_init_full _ 8192) // -!(BI16384.is_init_full _ 16384) //
    -!(BI244.is_init_full _ 244).
(* one row per iteration; the whole loop is skipped when an earlier norm
   check failed, and the difference is read only in the loop *)
wp; while ((infinity_norm_check_result = W64.of_int 0
            => b_w0_minus_cs2 = BArray8192.init_arr (W8.of_int 255))
    /\ b_t0_doubled = BArray16384.init_arr (W8.of_int 255)
    /\ b_challenge_positions = BArray244.init_arr (W8.of_int 255) /\ pos_ok challenge_positions
    /\ _infinity_norm_check_result = infinity_norm_check_result
    /\ 0 <= base <= 2048 /\ base %% 256 = 0
    /\ (base < 2048 => infinity_norm_check_result = W64.of_int 0)
    /\ (infinity_norm_check_result = W64.of_int 0
        => BArray8192.is_init b_w0_minus_cs2_plus_ct0 0 (4 * base))
    /\ valid trace___apply_ct0_and_check_norm).
+ auto; ecall (polynomial____add_reduce32_check_infinity_norm_rhs_proof param_7 b_param_0 param_6
                 b_param param_5 (BArray1024.init_arr (W8.of_int 255)) param_4 param_3).
  auto; ecall (polynomial____sparse_multiply_32_proof param_2 b_param_2 param_1 b_param_1 param_0
                 (BArray244.init_arr (W8.of_int 255)) param).
  auto => /> &hr hw hpos hp60 h0 h2048 hmod hres hinit hvalid hlt.
  have -> := hw (hres hlt).
  rewrite SBI16384_2048.get_sub_init_arr 1,2:/# SBI8192_1024.get_sub_init_arr 1,2:/# /=.
  move=> r0 hb0 hv0 r1 hb1 hv1.
  rewrite SBI8192_1024.is_init_set_sub_in 1..6:/# /=.
  smt().
by auto => /> *; smt(BI8192.is_init_init_arr).
qed.

lemma __make_hint_vector_proof _w0_minus_cs2_plus_ct0 _b_w0_minus_cs2_plus_ct0 _w1 _b_w1 _hint
    _b_hint _infinity_norm_check_result :
  __make_hint_vector_spec _w0_minus_cs2_plus_ct0 _b_w0_minus_cs2_plus_ct0 _w1 _b_w1 _hint
    _b_hint _infinity_norm_check_result.
proof.
hint +safety.
rewrite /__make_hint_vector_spec; proc.
conseq (_ :
     _infinity_norm_check_result = infinity_norm_check_result
  /\ (_infinity_norm_check_result <> W64.of_int 0 \/ b_w0_minus_cs2_plus_ct0 = BArray8192.init_arr (W8.of_int 255))
  /\ b_w1 = BArray8192.init_arr (W8.of_int 255)
  ==> ((infinity_norm_check_result <> (W64.of_int 0)) \/ (BArray8192.is_init b_hint 0 (4 * (8 * 256))))
   /\ ((_infinity_norm_check_result = (W64.of_int 0)) \/ (infinity_norm_check_result <> (W64.of_int 0)))
   /\ valid trace___make_hint_vector).
+ by move=> &hr />; rewrite BI8192.is_init_if -!(BI8192.is_init_full _ 8192).
+ by move=> &hr _ * /=; rewrite BI8192.is_init_if /#.
(* one row of hints per iteration, at most 256 hints per row; the loop stops
   early when the hint weight exceeds its bound, and the sum it reads is
   needed only then; a failure reported on entry is kept *)
while ((infinity_norm_check_result = W64.of_int 0
        => b_w0_minus_cs2_plus_ct0 = BArray8192.init_arr (W8.of_int 255))
    /\ b_w1 = BArray8192.init_arr (W8.of_int 255)
    /\ 0 <= base <= 2048 /\ base %% 256 = 0
    /\ 0 <= total_ones_in_hint <= base
    /\ (base < 2048 => infinity_norm_check_result = W64.of_int 0)
    /\ (infinity_norm_check_result = W64.of_int 0 => BArray8192.is_init b_hint 0 (4 * base))
    /\ (_infinity_norm_check_result = W64.of_int 0 \/ infinity_norm_check_result <> W64.of_int 0)
    /\ valid trace___make_hint_vector).
+ auto; ecall (polynomial____make_hint_proof param_1 b_param_1 param_0 b_param_0 param b_param).
  auto => /> &hr hw h0 h2048 hmod ht0 ht hres hinit hmono hvalid hlt.
  have -> := hw (hres hlt).
  rewrite SBI8192_1024.get_sub_init_arr 1,2:/# /=.
  move=> r hr2 hv.
  have hi := hinit (hres hlt).
  rewrite SBI8192_1024.is_init_set_sub_in 1..6:/# /= hi /=.
  smt().
by auto => /> *; smt(BI8192.is_init_init_arr).
qed.

lemma __sign_internal_proof _signature _b_signature _signing_key _b_signing_key _context_pointer
    _context_size _message_pointer _message_size _randomness _b_randomness :
  __sign_internal_spec _signature _b_signature _signing_key _b_signing_key _context_pointer
    _context_size _message_pointer _message_size _randomness _b_randomness.
proof.
hint +safety.
rewrite /__sign_internal_spec; proc.
have hz : W64.zero = W64.of_int 0 by done.
conseq (_ :
     b_signing_key = BArray4896.init_arr (W8.of_int 255)
  /\ b_randomness = BArray32.init_arr (W8.of_int 255)
  /\ 0 <= context_pointer <= 18446744073709551615
  /\ 0 <= context_size <= 18446744073709551615
  /\ 0 <= message_pointer <= 18446744073709551615
  /\ 0 <= message_size <= 18446744073709551615
  /\ is_valid ptr_modulus Glob.mem_v context_pointer context_size
  /\ context_size <= 18446744073709551360
  /\ is_valid ptr_modulus Glob.mem_v message_pointer message_size
  /\ message_size <= 18446744073709551360
  ==> _).
+ by move=> &hr />; rewrite -!(BI4896.is_init_full _ 4896) // -!(BI32.is_init_full _ 32) //.
(* the rejection sampling loop runs until an attempt passes every norm check
   or the budget of attempts is exhausted; the signature is encoded from the
   last attempt *)
seq < ^if : (exit_rejection_sampling_loop <> W64.zero
    /\ b_commitment_hash = BArray64.init_arr (W8.of_int 255)
    /\ (last_norm_check_result = W64.zero =>
          BArray7168.is_init b_signer_response 0 7168 /\ BArray8192.is_init b_hint 0 8192)
    /\ valid trace___sign_internal).
+ wp; while ((exit_rejection_sampling_loop <> W64.zero =>
            b_commitment_hash = BArray64.init_arr (W8.of_int 255)
            /\ (last_norm_check_result = W64.zero =>
                  BArray7168.is_init b_signer_response 0 7168
                  /\ BArray8192.is_init b_hint 0 8192))
      /\ b_s1_doubled = BArray7168.init_arr (W8.of_int 255)
      /\ b_s2_doubled = BArray8192.init_arr (W8.of_int 255)
      /\ b_t0_doubled = BArray16384.init_arr (W8.of_int 255)
      /\ valid trace___sign_internal).
  + (* one attempt; the norm checks are chained: a failed check is reported
       by every later one *)
    seq 12 : (BArray7168.is_init b_mask_as_ntt 0 7168
        /\ b_s1_doubled = BArray7168.init_arr (W8.of_int 255)
        /\ b_s2_doubled = BArray8192.init_arr (W8.of_int 255)
        /\ b_t0_doubled = BArray16384.init_arr (W8.of_int 255)
        /\ valid trace___sign_internal).
    + (* the mask is copied 32 bytes at a time *)
      while (0 <= j <= 7168 /\ j %% 32 = 0 /\ BArray7168.is_init b_mask_as_ntt 0 j
          /\ b_s1_doubled = BArray7168.init_arr (W8.of_int 255)
          /\ b_s2_doubled = BArray8192.init_arr (W8.of_int 255)
          /\ b_t0_doubled = BArray16384.init_arr (W8.of_int 255)
          /\ valid trace___sign_internal).
      + auto => /> &hr h0 h1 hmod hinit hv hlt.
        by rewrite BI7168.is_init_set256d_in 1,2:/# /=; smt(BI7168.is_init_le0).
      auto; ecall (sample____mask_proof param_23 (BArray64.init_arr (W8.of_int 255)) param_22).
      by auto => /> *; smt().
    auto; ecall (__make_hint_vector_proof param_54 b_param_5 param_53
                  (BArray8192.init_arr (W8.of_int 255)) param_52 b_param_4 param_51).
    auto; ecall (__apply_ct0_and_check_norm_proof param_50 b_param_8 param_49 b_param_7 param_48
                  b_param_6 param_47 (BArray244.init_arr (W8.of_int 255)) param_46).
    auto; ecall (__apply_cs2_and_check_norm_proof param_45 b_param_10 param_44
                  (BArray8192.init_arr (W8.of_int 255)) param_43 b_param_9 param_42
                  (BArray244.init_arr (W8.of_int 255)) param_41).
    auto; ecall (__compute_z_and_check_norm_proof param_40 b_param_12 param_39
                  (BArray244.init_arr (W8.of_int 255))
                  param_38 (BArray7168.init_arr (W8.of_int 255))
                  param_37 b_param_11 param_36).
    (* the positions of the challenge, from its tau non-zero coefficients *)
    auto; ecall (polynomial____challenge_positions_proof param_35
                  (BArray1024.init_arr (W8.of_int 255))).
    auto; ecall (sample____challenge_full param_34 b_param_13 param_33
                  (BArray64.init_arr (W8.of_int 255))).
    auto; ecall (__derive_commitment_hash_proof param_32 b_param_14 param_31
                  (BArray64.init_arr (W8.of_int 255))
                  param_30 (BArray1024.init_arr (W8.of_int 255))).
    auto; ecall (commitment____encode_proof param_29 (BArray8192.init_arr (W8.of_int 255))).
    auto; ecall (column_vector____decompose_proof param_28 (BArray8192.init_arr (W8.of_int 255))).
    auto; ecall (column_vector__invert_ntt_montgomery_proof param_27
                  (BArray8192.init_arr (W8.of_int 255))).
    auto; ecall (row_vector____multiply_with_matrix_A_proof param_26
                  (BArray57344.init_arr (W8.of_int 255))
                  param_25 (BArray7168.init_arr (W8.of_int 255))).
    auto; ecall (row_vector__ntt_proof param_24 b_param_15).
    by auto => /> *; smt(orw_eq0).
  (* the key is decoded, s1, s2 and t0 doubled, and the seeds derived before
     the loop *)
  unroll for ^while{2}; unroll for ^while.
  wp.
  do 8! (ecall (polynomial____double_32_proof param_21 b_param_17 param_20 b_param_16); wp;
         ecall (polynomial____double_16_proof param_19 b_param_19 param_18 b_param_18); wp).
  do 7! (ecall (polynomial____double_16_proof param_17 b_param_21 param_16 b_param_20); wp).
  ecall (t0__decode_proof param_15 b_param_23 param_14 b_param_22).
  auto; ecall (s2____decode_proof param_13 b_param_25 param_12 b_param_24).
  auto; ecall (s1____decode_proof param_11 b_param_27 param_10 b_param_26).
  auto; ecall (derive_seed_for_mask_proof param_9 b_param_29 param_8
                (BArray32.init_arr (W8.of_int 255)) param_7 (BArray64.init_arr (W8.of_int 255))
                param_6 b_param_28).
  auto; ecall (__derive_message_representative_proof param_5 b_param_31 param_4 b_param_30 param_3
                param_2 param_1 param_0).
  auto; ecall (sample____matrix_A_proof param b_param_32).
  auto => /> *.
  by rewrite -(BI7168.is_init_full _ 7168) // -(BI8192.is_init_full _ 8192) //
    -(BI16384.is_init_full _ 16384).
(* the signature is encoded only when the exiting attempt passed every norm
   check; otherwise every byte of it is set to zero *)
wp; if.
+ auto; ecall (signature____encode_proof param_58 b_param_2 param_57 b_param_1 param_56 b_param_0
                param_55 b_param).
  by auto => /> /#.
auto; ecall (signature____zero_proof param_59 b_param_3).
by auto => /> *.
qed.

lemma __compare_commitment_hashes_proof _lhs _b_lhs _rhs _b_rhs :
      (__compare_commitment_hashes_spec _lhs _b_lhs _rhs _b_rhs).
proof.
hint +safety.
rewrite /__compare_commitment_hashes_spec; proc.
conseq (_ :
     b_rhs = BArray64.init_arr (W8.of_int 255)
  /\ b_lhs = BArray64.init_arr (W8.of_int 255)
  ==> valid trace___compare_commitment_hashes).
+ by move=> &hr />; rewrite -!(BI64.is_init_full _ 64) //.
unroll ^while; rcondt ^if; first by auto.
unroll ^while; rcondt ^if; first by auto.
unroll ^while; rcondt ^if; first by auto.
rcondf ^while; first by auto.
cfold* ^offset<-.
by auto => /> *.
qed.

lemma reconstruct_signer_commitment_proof _t1_encoded _b_t1_encoded _challenge_as_ntt _b_challenge_as_ntt _a_times_signer_response _b_A_times_signer_response _hints _b_hints :
      (reconstruct_signer_commitment_spec _t1_encoded _b_t1_encoded
      _challenge_as_ntt _b_challenge_as_ntt _a_times_signer_response
      _b_A_times_signer_response _hints _b_hints).
proof.
hint +safety.
rewrite /reconstruct_signer_commitment_spec; proc.
conseq (_ :
     b_hints = BArray8192.init_arr (W8.of_int 255)
  /\ b_A_times_signer_response = BArray8192.init_arr (W8.of_int 255)
  /\ b_challenge_as_ntt = BArray1024.init_arr (W8.of_int 255)
  /\ b_t1_encoded = BArray2560.init_arr (W8.of_int 255)
  ==> BArray1024.is_init b_commitment_encoded 0 1024
   /\ valid trace_reconstruct_signer_commitment).
+ by move=> &hr />; rewrite -!(BI1024.is_init_full _ 1024) // -!(BI2560.is_init_full _ 2560) // -!(BI8192.is_init_full _ 8192) //.
unroll for ^while.
auto; ecall (commitment____encode_proof param_12 b_param).
auto; ecall (polynomial__use_hints_proof param_11 ((BArray1024.init_arr (W8.of_int 255))) param_10 b_param_0).
auto; ecall (polynomial__invert_ntt_montgomery_proof param_9 ((BArray1024.init_arr (W8.of_int 255)))).
auto; ecall (polynomial__subtract_to_intt_range_proof param_8 b_param_2 param_7 b_param_1 param_6 ((BArray1024.init_arr (W8.of_int 255)))).
auto; ecall (polynomial__pointwise_montgomery_multiply_and_reduce_proof param_5 b_param_3 param_4 ((BArray1024.init_arr (W8.of_int 255))) param_3 ((BArray1024.init_arr (W8.of_int 255)))).
auto; ecall (polynomial__ntt_proof param_2 ((BArray1024.init_arr (W8.of_int 255)))).
auto; ecall (polynomial____shift_coefficients_left_proof param_1 ((BArray1024.init_arr (W8.of_int 255)))).
auto; ecall (t1__decode_polynomial_proof param_0 b_param_5 param b_param_4).
auto; ecall (polynomial__use_hints_proof param_11 ((BArray1024.init_arr (W8.of_int 255))) param_10 b_param_0).
auto; ecall (polynomial__invert_ntt_montgomery_proof param_9 ((BArray1024.init_arr (W8.of_int 255)))).
auto; ecall (polynomial__subtract_to_intt_range_proof param_8 b_param_2 param_7 b_param_1 param_6 ((BArray1024.init_arr (W8.of_int 255)))).
auto; ecall (polynomial__pointwise_montgomery_multiply_and_reduce_proof param_5 b_param_3 param_4 ((BArray1024.init_arr (W8.of_int 255))) param_3 ((BArray1024.init_arr (W8.of_int 255)))).
auto; ecall (polynomial__ntt_proof param_2 ((BArray1024.init_arr (W8.of_int 255)))).
auto; ecall (polynomial____shift_coefficients_left_proof param_1 ((BArray1024.init_arr (W8.of_int 255)))).
auto; ecall (t1__decode_polynomial_proof param_0 b_param_5 param b_param_4).
auto; ecall (polynomial__use_hints_proof param_11 ((BArray1024.init_arr (W8.of_int 255))) param_10 b_param_0).
auto; ecall (polynomial__invert_ntt_montgomery_proof param_9 ((BArray1024.init_arr (W8.of_int 255)))).
auto; ecall (polynomial__subtract_to_intt_range_proof param_8 b_param_2 param_7 b_param_1 param_6 ((BArray1024.init_arr (W8.of_int 255)))).
auto; ecall (polynomial__pointwise_montgomery_multiply_and_reduce_proof param_5 b_param_3 param_4 ((BArray1024.init_arr (W8.of_int 255))) param_3 ((BArray1024.init_arr (W8.of_int 255)))).
auto; ecall (polynomial__ntt_proof param_2 ((BArray1024.init_arr (W8.of_int 255)))).
auto; ecall (polynomial____shift_coefficients_left_proof param_1 ((BArray1024.init_arr (W8.of_int 255)))).
auto; ecall (t1__decode_polynomial_proof param_0 b_param_5 param b_param_4).
auto; ecall (polynomial__use_hints_proof param_11 ((BArray1024.init_arr (W8.of_int 255))) param_10 b_param_0).
auto; ecall (polynomial__invert_ntt_montgomery_proof param_9 ((BArray1024.init_arr (W8.of_int 255)))).
auto; ecall (polynomial__subtract_to_intt_range_proof param_8 b_param_2 param_7 b_param_1 param_6 ((BArray1024.init_arr (W8.of_int 255)))).
auto; ecall (polynomial__pointwise_montgomery_multiply_and_reduce_proof param_5 b_param_3 param_4 ((BArray1024.init_arr (W8.of_int 255))) param_3 ((BArray1024.init_arr (W8.of_int 255)))).
auto; ecall (polynomial__ntt_proof param_2 ((BArray1024.init_arr (W8.of_int 255)))).
auto; ecall (polynomial____shift_coefficients_left_proof param_1 ((BArray1024.init_arr (W8.of_int 255)))).
auto; ecall (t1__decode_polynomial_proof param_0 b_param_5 param b_param_4).
auto; ecall (polynomial__use_hints_proof param_11 ((BArray1024.init_arr (W8.of_int 255))) param_10 b_param_0).
auto; ecall (polynomial__invert_ntt_montgomery_proof param_9 ((BArray1024.init_arr (W8.of_int 255)))).
auto; ecall (polynomial__subtract_to_intt_range_proof param_8 b_param_2 param_7 b_param_1 param_6 ((BArray1024.init_arr (W8.of_int 255)))).
auto; ecall (polynomial__pointwise_montgomery_multiply_and_reduce_proof param_5 b_param_3 param_4 ((BArray1024.init_arr (W8.of_int 255))) param_3 ((BArray1024.init_arr (W8.of_int 255)))).
auto; ecall (polynomial__ntt_proof param_2 ((BArray1024.init_arr (W8.of_int 255)))).
auto; ecall (polynomial____shift_coefficients_left_proof param_1 ((BArray1024.init_arr (W8.of_int 255)))).
auto; ecall (t1__decode_polynomial_proof param_0 b_param_5 param b_param_4).
auto; ecall (polynomial__use_hints_proof param_11 ((BArray1024.init_arr (W8.of_int 255))) param_10 b_param_0).
auto; ecall (polynomial__invert_ntt_montgomery_proof param_9 ((BArray1024.init_arr (W8.of_int 255)))).
auto; ecall (polynomial__subtract_to_intt_range_proof param_8 b_param_2 param_7 b_param_1 param_6 ((BArray1024.init_arr (W8.of_int 255)))).
auto; ecall (polynomial__pointwise_montgomery_multiply_and_reduce_proof param_5 b_param_3 param_4 ((BArray1024.init_arr (W8.of_int 255))) param_3 ((BArray1024.init_arr (W8.of_int 255)))).
auto; ecall (polynomial__ntt_proof param_2 ((BArray1024.init_arr (W8.of_int 255)))).
auto; ecall (polynomial____shift_coefficients_left_proof param_1 ((BArray1024.init_arr (W8.of_int 255)))).
auto; ecall (t1__decode_polynomial_proof param_0 b_param_5 param b_param_4).
auto; ecall (polynomial__use_hints_proof param_11 ((BArray1024.init_arr (W8.of_int 255))) param_10 b_param_0).
auto; ecall (polynomial__invert_ntt_montgomery_proof param_9 ((BArray1024.init_arr (W8.of_int 255)))).
auto; ecall (polynomial__subtract_to_intt_range_proof param_8 b_param_2 param_7 b_param_1 param_6 ((BArray1024.init_arr (W8.of_int 255)))).
auto; ecall (polynomial__pointwise_montgomery_multiply_and_reduce_proof param_5 b_param_3 param_4 ((BArray1024.init_arr (W8.of_int 255))) param_3 ((BArray1024.init_arr (W8.of_int 255)))).
auto; ecall (polynomial__ntt_proof param_2 ((BArray1024.init_arr (W8.of_int 255)))).
auto; ecall (polynomial____shift_coefficients_left_proof param_1 ((BArray1024.init_arr (W8.of_int 255)))).
auto; ecall (t1__decode_polynomial_proof param_0 b_param_5 param b_param_4).
auto; ecall (polynomial__use_hints_proof param_11 ((BArray1024.init_arr (W8.of_int 255))) param_10 b_param_0).
auto; ecall (polynomial__invert_ntt_montgomery_proof param_9 ((BArray1024.init_arr (W8.of_int 255)))).
auto; ecall (polynomial__subtract_to_intt_range_proof param_8 b_param_2 param_7 b_param_1 param_6 ((BArray1024.init_arr (W8.of_int 255)))).
auto; ecall (polynomial__pointwise_montgomery_multiply_and_reduce_proof param_5 b_param_3 param_4 ((BArray1024.init_arr (W8.of_int 255))) param_3 ((BArray1024.init_arr (W8.of_int 255)))).
auto; ecall (polynomial__ntt_proof param_2 ((BArray1024.init_arr (W8.of_int 255)))).
auto; ecall (polynomial____shift_coefficients_left_proof param_1 ((BArray1024.init_arr (W8.of_int 255)))).
auto; ecall (t1__decode_polynomial_proof param_0 b_param_5 param b_param_4).
by auto => /> *.
qed.

lemma __verify_internal_proof _verification_key _b_verification_key _context_pointer _context_size
    _message_pointer _message_size _signature_encoded _b_signature_encoded :
  __verify_internal_spec _verification_key _b_verification_key _context_pointer _context_size
    _message_pointer _message_size _signature_encoded _b_signature_encoded.
proof.
hint +safety.
rewrite /__verify_internal_spec; proc.
have hz : W64.zero = W64.of_int 0 by done.
(* the signature is decoded and the norm of the response checked; the
   commitment is reconstructed only when both succeed *)
seq 108 : (b_verification_key = BArray2592.init_arr (W8.of_int 255)
    /\ b_signature_encoded = BArray4627.init_arr (W8.of_int 255)
    /\ 0 <= context_pointer <= 18446744073709551615 /\ 0 <= context_size <= 18446744073709551615
    /\ 0 <= message_pointer <= 18446744073709551615 /\ 0 <= message_size <= 18446744073709551615
    /\ is_valid ptr_modulus Glob.mem_v context_pointer context_size
    /\ context_size <= 18446744073709551360
    /\ is_valid ptr_modulus Glob.mem_v message_pointer message_size
    /\ message_size <= 18446744073709551360
    /\ (result = W64.zero => BArray8192.is_init b_hints 0 8192)
    /\ valid trace___verify_internal).
+ auto; ecall (row_vector____check_infinity_norm_proof param_3 (BArray7168.init_arr (W8.of_int 255))
                param_2).
  auto; ecall (signature____decode_proof param_1 b_param_9 param_0 b_param_8 param
                (BArray4627.init_arr (W8.of_int 255))).
  auto => />.
  rewrite -!(BI2592.is_init_full _ 2592) // -!(BI4627.is_init_full _ 4627) //.
  by move=> *; smt(orw_eq0).
if; last by auto => /> /#.
auto; ecall (__compare_commitment_hashes_proof param_27 (BArray64.init_arr (W8.of_int 255))
              param_26 b_param).
auto; ecall (__derive_commitment_hash_proof param_25 b_param_0 param_24
              (BArray64.init_arr (W8.of_int 255)) param_23 (BArray1024.init_arr (W8.of_int 255))).
auto; ecall (__derive_message_representative_proof param_22 b_param_1 param_21
              (BArray64.init_arr (W8.of_int 255)) param_20 param_19 param_18 param_17).
auto; ecall (hash_verification_key_proof param_16 b_param_2 param_15
              (BArray2592.init_arr (W8.of_int 255))).
auto; ecall (reconstruct_signer_commitment_proof param_14 b_param_4 param_13
              (BArray1024.init_arr (W8.of_int 255)) param_12 (BArray8192.init_arr (W8.of_int 255))
              param_11 b_param_3).
auto; ecall (polynomial__ntt_proof param_10 (BArray1024.init_arr (W8.of_int 255))).
auto; ecall (sample____challenge_proof param_9 b_param_6 param_8 b_param_5).
auto; ecall (row_vector____multiply_with_matrix_A_proof param_7
              (BArray57344.init_arr (W8.of_int 255)) param_6 (BArray7168.init_arr (W8.of_int 255))).
auto; ecall (row_vector__ntt_proof param_5 (BArray7168.init_arr (W8.of_int 255))).
auto; ecall (sample____matrix_A_proof param_4 b_param_7).
by auto => /> *; smt().
qed.

lemma ml_dsa_87_keygen_proof _verification_key _b_verification_key _signing_key _b_signing_key _randomness _b_randomness :
      (ml_dsa_87_keygen_spec _verification_key _b_verification_key
      _signing_key _b_signing_key _randomness _b_randomness).
proof.
hint +safety.
rewrite /ml_dsa_87_keygen_spec; proc.
conseq (_ :
     b_randomness = BArray32.init_arr (W8.of_int 255)
  ==> BArray2592.is_init b_verification_key 0 (32 + (8 * (((23 - 13) * 256) %/ 8)))
   /\ BArray4896.is_init b_signing_key 0 (((((32 + 32) + 64) + (7 * 96)) + (8 * 96)) + (8 * ((13 * 256) %/ 8)))
   /\ valid trace_ml_dsa_87_keygen).
+ by move=> &hr />; rewrite -!(BI32.is_init_full _ 32) //.
+ by move=> />.
auto; ecall (__keygen_internal_proof param_1 b_param_0 param_0 b_param param ((BArray32.init_arr (W8.of_int 255)))).
by auto => /> *.
qed.

lemma ml_dsa_87_sign_proof _signature _b_signature _signing_key _b_signing_key _context
    _b_context _message_pointer _message_size _randomness _b_randomness :
  ml_dsa_87_sign_spec _signature _b_signature _signing_key _b_signing_key _context
    _b_context _message_pointer _message_size _randomness _b_randomness.
proof.
hint +safety.
rewrite /ml_dsa_87_sign_spec; proc.
have hne : W64.of_int 18446744073709551615 <> W64.of_int 0.
+ by rewrite W64.to_uint_eq !W64.of_uintK /=.
(* the context holds a pointer and a size; a context longer than 255 bytes
   is rejected without signing *)
sp; if.
+ auto; ecall (__sign_internal_proof param_5 b_param param_4 (BArray4896.init_arr (W8.of_int 255))
                param_3 param_2 param_1 param_0 param (BArray32.init_arr (W8.of_int 255))).
  auto => /> *.
  have /= := W64.to_uint_cmp (BArray16.get64d _context 8).
  by have /= := W64.to_uint_cmp (BArray16.get64d _context 0); smt().
by auto => /> /#.
qed.

lemma ml_dsa_87_verify_proof _verification_key _b_verification_key _context _b_context
    _message_pointer _message_size _signature _b_signature :
  ml_dsa_87_verify_spec _verification_key _b_verification_key _context _b_context
    _message_pointer _message_size _signature _b_signature.
proof.
hint +safety.
rewrite /ml_dsa_87_verify_spec; proc.
(* the context holds a pointer and a size; a context longer than 255 bytes
   is rejected without verifying *)
sp; if.
+ auto; ecall (__verify_internal_proof param_4 (BArray2592.init_arr (W8.of_int 255)) param_3
                param_2 param_1 param_0 param (BArray4627.init_arr (W8.of_int 255))).
  auto => /> *.
  have /= := W64.to_uint_cmp (BArray16.get64d _context 8).
  by have /= := W64.to_uint_cmp (BArray16.get64d _context 0); smt().
by auto => /> /#.
qed.

