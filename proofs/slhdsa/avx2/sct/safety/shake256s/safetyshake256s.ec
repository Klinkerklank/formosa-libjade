(* Safety of the SLH-DSA-SHAKE256S AVX2 implementation: every procedure of
   the safety model meets its contract (`<f>_spec`), i.e. the trace of the
   safety checks of a run from initialised inputs is valid and the outputs
   are initialised. The contracts are the #[safety] annotations of the
   sources (src/slhdsa/avx2/sct), or the default one (every array argument
   and every returned array initialised).

   Skeleton (skeleton.py): the lemmas are stated, in the order of the model
   (callees first) and grouped by source file, and admitted. *)
require import AllCore IntDiv CoreMap List Distr.
from Jasmin require import JModel_x86 Jcheck JSafety.
from JazzEC require import Jslhdsashake256s_safety.
require import ByteArrayInit SlhdsaSafetyLib.

from JazzEC require import BArray1 BArray2 BArray7 BArray12 BArray16 BArray32 BArray39 BArray40
  BArray47 BArray48 BArray64 BArray88 BArray96 BArray128 BArray160 BArray192 BArray200
  BArray224 BArray256 BArray268 BArray272 BArray704 BArray768 BArray800 BArray2144
  BArray2176 BArray2400 BArray8576 BArray10560 BArray16352 BArray19200 BArray29792
  BArray1048544.
from JazzEC require import SBArray32_32 SBArray47_1 SBArray47_7 SBArray47_39 SBArray64_32 SBArray96_32
  SBArray128_32 SBArray128_128 SBArray268_12 SBArray268_256 SBArray768_704 SBArray2176_128
  SBArray2400_32 SBArray2400_2144 SBArray10560_32 SBArray16352_32 SBArray16352_128
  SBArray16352_256 SBArray19200_2400 SBArray29792_32 SBArray29792_10560 SBArray29792_19200
  SBArray1048544_32 SBArray1048544_128 SBArray1048544_256.
clone ByteArrayInit as BI1 with theory A <- BArray1.
clone ByteArrayInit as BI2 with theory A <- BArray2.
clone ByteArrayInit as BI7 with theory A <- BArray7.
clone ByteArrayInit as BI12 with theory A <- BArray12.
clone ByteArrayInit as BI16 with theory A <- BArray16.
clone ByteArrayInit as BI32 with theory A <- BArray32.
clone ByteArrayInit as BI39 with theory A <- BArray39.
clone ByteArrayInit as BI40 with theory A <- BArray40.
clone ByteArrayInit as BI47 with theory A <- BArray47.
clone ByteArrayInit as BI48 with theory A <- BArray48.
clone ByteArrayInit as BI64 with theory A <- BArray64.
clone ByteArrayInit as BI88 with theory A <- BArray88.
clone ByteArrayInit as BI96 with theory A <- BArray96.
clone ByteArrayInit as BI128 with theory A <- BArray128.
clone ByteArrayInit as BI160 with theory A <- BArray160.
clone ByteArrayInit as BI192 with theory A <- BArray192.
clone ByteArrayInit as BI200 with theory A <- BArray200.
clone ByteArrayInit as BI224 with theory A <- BArray224.
clone ByteArrayInit as BI256 with theory A <- BArray256.
clone ByteArrayInit as BI268 with theory A <- BArray268.
clone ByteArrayInit as BI272 with theory A <- BArray272.
clone ByteArrayInit as BI704 with theory A <- BArray704.
clone ByteArrayInit as BI768 with theory A <- BArray768.
clone ByteArrayInit as BI800 with theory A <- BArray800.
clone ByteArrayInit as BI2144 with theory A <- BArray2144.
clone ByteArrayInit as BI2176 with theory A <- BArray2176.
clone ByteArrayInit as BI2400 with theory A <- BArray2400.
clone ByteArrayInit as BI8576 with theory A <- BArray8576.
clone ByteArrayInit as BI10560 with theory A <- BArray10560.
clone ByteArrayInit as BI16352 with theory A <- BArray16352.
clone ByteArrayInit as BI19200 with theory A <- BArray19200.
clone ByteArrayInit as BI29792 with theory A <- BArray29792.
clone ByteArrayInit as BI1048544 with theory A <- BArray1048544.
clone SubByteArrayInit as SBI32_32 with theory SB <- SBArray32_32.
clone SubByteArrayInit as SBI47_1 with theory SB <- SBArray47_1.
clone SubByteArrayInit as SBI47_7 with theory SB <- SBArray47_7.
clone SubByteArrayInit as SBI47_39 with theory SB <- SBArray47_39.
clone SubByteArrayInit as SBI64_32 with theory SB <- SBArray64_32.
clone SubByteArrayInit as SBI96_32 with theory SB <- SBArray96_32.
clone SubByteArrayInit as SBI128_32 with theory SB <- SBArray128_32.
clone SubByteArrayInit as SBI128_128 with theory SB <- SBArray128_128.
clone SubByteArrayInit as SBI268_12 with theory SB <- SBArray268_12.
clone SubByteArrayInit as SBI268_256 with theory SB <- SBArray268_256.
clone SubByteArrayInit as SBI768_704 with theory SB <- SBArray768_704.
clone SubByteArrayInit as SBI2176_128 with theory SB <- SBArray2176_128.
clone SubByteArrayInit as SBI2400_32 with theory SB <- SBArray2400_32.
clone SubByteArrayInit as SBI2400_2144 with theory SB <- SBArray2400_2144.
clone SubByteArrayInit as SBI10560_32 with theory SB <- SBArray10560_32.
clone SubByteArrayInit as SBI16352_32 with theory SB <- SBArray16352_32.
clone SubByteArrayInit as SBI16352_128 with theory SB <- SBArray16352_128.
clone SubByteArrayInit as SBI16352_256 with theory SB <- SBArray16352_256.
clone SubByteArrayInit as SBI19200_2400 with theory SB <- SBArray19200_2400.
clone SubByteArrayInit as SBI29792_32 with theory SB <- SBArray29792_32.
clone SubByteArrayInit as SBI29792_10560 with theory SB <- SBArray29792_10560.
clone SubByteArrayInit as SBI29792_19200 with theory SB <- SBArray29792_19200.
clone SubByteArrayInit as SBI1048544_32 with theory SB <- SBArray1048544_32.
clone SubByteArrayInit as SBI1048544_128 with theory SB <- SBArray1048544_128.
clone SubByteArrayInit as SBI1048544_256 with theory SB <- SBArray1048544_256.


(* ---- the Keccak procedures, from the safety proofs of fips202 ---- *)
from JazzEC require Keccak1600_Jazz_safety.
require Keccak1600_common_safety Keccakf1600_safety Keccak1600_safety
  Keccak1600_avx2_safety Keccakf1600x4_safety.
clone Keccak1600_avx2_safety.KeccakArrayAvx2Safety as KA_32
  with op _ASIZE <- 32, theory A <- BArray32
  proof _ASIZE_ge0 by done, _ASIZE_u64 by done.
clone Keccak1600_avx2_safety.KeccakArrayAvx2Safety as KA_N
  with op _ASIZE <- 32, theory A <- BArray32
  proof _ASIZE_ge0 by done, _ASIZE_u64 by done.
clone Keccak1600_avx2_safety.KeccakArrayAvx2Safety as KA_LENN
  with op _ASIZE <- 2144, theory A <- BArray2144
  proof _ASIZE_ge0 by done, _ASIZE_u64 by done.
clone Keccak1600_avx2_safety.KeccakArrayAvx2Safety as KA_KN
  with op _ASIZE <- 704, theory A <- BArray704
  proof _ASIZE_ge0 by done, _ASIZE_u64 by done.
(* ---- slhdsa/avx2/sct/common/adrs/adrs.jinc ---- *)

lemma __adrs_to_bytes_proof _bytes _b_bytes _adrs _b_adrs :
  __adrs_to_bytes_spec _bytes _b_bytes _adrs _b_adrs.
proof.
admit.
qed.

lemma __adrs_init_proof _adrs _b_adrs :
  __adrs_init_spec _adrs _b_adrs.
proof.
admit.
qed.

lemma __adrs_clone_proof _adrs_new _b_adrs_new _adrs _b_adrs :
  __adrs_clone_spec _adrs_new _b_adrs_new _adrs _b_adrs.
proof.
admit.
qed.

lemma __adrs_set_layer_addr_proof _adrs _b_adrs _layer :
  __adrs_set_layer_addr_spec _adrs _b_adrs _layer.
proof.
admit.
qed.

lemma __adrs_set_tree_addr_proof _adrs _b_adrs _tree _b_tree :
  __adrs_set_tree_addr_spec _adrs _b_adrs _tree _b_tree.
proof.
admit.
qed.

lemma __adrs_set_type_and_clear_proof _adrs _b_adrs _t :
  __adrs_set_type_and_clear_spec _adrs _b_adrs _t.
proof.
admit.
qed.

lemma __adrs_set_key_pair_addr_proof _adrs _b_adrs _keypair :
  __adrs_set_key_pair_addr_spec _adrs _b_adrs _keypair.
proof.
admit.
qed.

lemma __adrs_set_tree_height_proof _adrs _b_adrs _height :
  __adrs_set_tree_height_spec _adrs _b_adrs _height.
proof.
admit.
qed.

lemma __adrs_set_tree_index_proof _adrs _b_adrs _treeindex :
  __adrs_set_tree_index_spec _adrs _b_adrs _treeindex.
proof.
admit.
qed.

lemma __adrs_get_key_pair_addr_proof _adrs _b_adrs :
  __adrs_get_key_pair_addr_spec _adrs _b_adrs.
proof.
admit.
qed.

lemma __adrs_get_tree_index_proof _adrs _b_adrs :
  __adrs_get_tree_index_spec _adrs _b_adrs.
proof.
admit.
qed.

(* ---- fips202/common/keccak1600_generic.jinc ---- *)

lemma __HAS_FEATURE_proof _sELECTION _fEATURES :
  __HAS_FEATURE_spec _sELECTION _fEATURES.
proof.
have h := Keccak1600_common_safety.__HAS_FEATURE_proof _sELECTION _fEATURES.
have e : equiv [Jslhdsashake256s_safety.M.__HAS_FEATURE ~ Keccak1600_Jazz_safety.M.__HAS_FEATURE :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /__HAS_FEATURE_spec.
rewrite /Keccak1600_Jazz_safety.__HAS_FEATURE_spec in h.
by conseq e h => /> /#.
qed.

lemma __SHLQ_proof _x _shbytes :
  __SHLQ_spec _x _shbytes.
proof.
have h := Keccak1600_common_safety.__SHLQ_proof _x _shbytes.
have e : equiv [Jslhdsashake256s_safety.M.__SHLQ ~ Keccak1600_Jazz_safety.M.__SHLQ :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /__SHLQ_spec.
rewrite /Keccak1600_Jazz_safety.__SHLQ_spec in h.
by conseq e h => /> /#.
qed.

lemma __SHLDQ_proof _x _shbytes :
  __SHLDQ_spec _x _shbytes.
proof.
have h := Keccak1600_common_safety.__SHLDQ_proof _x _shbytes.
have e : equiv [Jslhdsashake256s_safety.M.__SHLDQ ~ Keccak1600_Jazz_safety.M.__SHLDQ :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /__SHLDQ_spec.
rewrite /Keccak1600_Jazz_safety.__SHLDQ_spec in h.
by conseq e h => /> /#.
qed.

lemma __SHLQ_256_proof _x _shbytes :
  __SHLQ_256_spec _x _shbytes.
proof.
have h := Keccak1600_common_safety.__SHLQ_256_proof _x _shbytes.
have e : equiv [Jslhdsashake256s_safety.M.__SHLQ_256 ~ Keccak1600_Jazz_safety.M.__SHLQ_256 :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /__SHLQ_256_spec.
rewrite /Keccak1600_Jazz_safety.__SHLQ_256_spec in h.
by conseq e h => /> /#.
qed.

(* ---- fips202/common/keccakf1600_generic.jinc ---- *)

lemma __KECCAK_F_proof _pERMUTATION :
  __KECCAK_F_spec _pERMUTATION.
proof.
have h := Keccak1600_common_safety.__KECCAK_F_proof _pERMUTATION.
have e : equiv [Jslhdsashake256s_safety.M.__KECCAK_F ~ Keccak1600_Jazz_safety.M.__KECCAK_F :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /__KECCAK_F_spec.
rewrite /Keccak1600_Jazz_safety.__KECCAK_F_spec in h.
by conseq e h => /> /#.
qed.

lemma __KECCAK_Fx4_proof _pERMUTATION :
  __KECCAK_Fx4_spec _pERMUTATION.
proof.
have h := Keccak1600_common_safety.__KECCAK_Fx4_proof _pERMUTATION.
have e : equiv [Jslhdsashake256s_safety.M.__KECCAK_Fx4 ~ Keccak1600_Jazz_safety.M.__KECCAK_Fx4 :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /__KECCAK_Fx4_spec.
rewrite /Keccak1600_Jazz_safety.__KECCAK_Fx4_spec in h.
by conseq e h => /> /#.
qed.

lemma keccakf1600_index_proof _x _y :
  keccakf1600_index_spec _x _y.
proof.
have h := Keccak1600_common_safety.keccakf1600_index_proof _x _y.
have e : equiv [Jslhdsashake256s_safety.M.keccakf1600_index ~ Keccak1600_Jazz_safety.M.keccakf1600_index :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /keccakf1600_index_spec.
rewrite /Keccak1600_Jazz_safety.keccakf1600_index_spec in h.
by conseq e h => /> /#.
qed.

lemma keccakf1600_rho_offsets_proof _i :
  keccakf1600_rho_offsets_spec _i.
proof.
have h := Keccak1600_common_safety.keccakf1600_rho_offsets_proof _i.
have e : equiv [Jslhdsashake256s_safety.M.keccakf1600_rho_offsets ~ Keccak1600_Jazz_safety.M.keccakf1600_rho_offsets :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /keccakf1600_rho_offsets_spec.
rewrite /Keccak1600_Jazz_safety.keccakf1600_rho_offsets_spec in h.
by conseq e h => /> /#.
qed.

lemma keccakf1600_rhotates_proof _x _y :
  keccakf1600_rhotates_spec _x _y.
proof.
have h := Keccak1600_common_safety.keccakf1600_rhotates_proof _x _y.
have e : equiv [Jslhdsashake256s_safety.M.keccakf1600_rhotates ~ Keccak1600_Jazz_safety.M.keccakf1600_rhotates :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /keccakf1600_rhotates_spec.
rewrite /Keccak1600_Jazz_safety.keccakf1600_rhotates_spec in h.
by conseq e h => /> /#.
qed.

(* ---- fips202/ref/common/keccakf1600_ref.jinc ---- *)

lemma __andn_u64_ref_proof _a _b :
  __andn_u64_ref_spec _a _b.
proof.
have h := Keccakf1600_safety.__andn_u64_ref_proof _a _b.
have e : equiv [Jslhdsashake256s_safety.M.__andn_u64_ref ~ Keccak1600_Jazz_safety.M.__andn_u64_ref :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /__andn_u64_ref_spec.
rewrite /Keccak1600_Jazz_safety.__andn_u64_ref_spec in h.
by conseq e h => /> /#.
qed.

lemma __rol_u64_ref_proof _x _i :
  __rol_u64_ref_spec _x _i.
proof.
have h := Keccakf1600_safety.__rol_u64_ref_proof _x _i.
have e : equiv [Jslhdsashake256s_safety.M.__rol_u64_ref ~ Keccak1600_Jazz_safety.M.__rol_u64_ref :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /__rol_u64_ref_spec.
rewrite /Keccak1600_Jazz_safety.__rol_u64_ref_spec in h.
by conseq e h => /> /#.
qed.

lemma __theta_sum_ref_proof _a _b_a :
  __theta_sum_ref_spec _a _b_a.
proof.
have h := Keccakf1600_safety.__theta_sum_ref_proof _a _b_a.
have e : equiv [Jslhdsashake256s_safety.M.__theta_sum_ref ~ Keccak1600_Jazz_safety.M.__theta_sum_ref :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /__theta_sum_ref_spec.
rewrite /Keccak1600_Jazz_safety.__theta_sum_ref_spec in h.
by conseq e h => /> /#.
qed.

lemma __theta_rol_ref_proof _c _b_c :
  __theta_rol_ref_spec _c _b_c.
proof.
have h := Keccakf1600_safety.__theta_rol_ref_proof _c _b_c.
have e : equiv [Jslhdsashake256s_safety.M.__theta_rol_ref ~ Keccak1600_Jazz_safety.M.__theta_rol_ref :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /__theta_rol_ref_spec.
rewrite /Keccak1600_Jazz_safety.__theta_rol_ref_spec in h.
by conseq e h => /> /#.
qed.

lemma __rol_sum_ref_proof _a _b_a _d _b_d _y :
  __rol_sum_ref_spec _a _b_a _d _b_d _y.
proof.
have h := Keccakf1600_safety.__rol_sum_ref_proof _a _b_a _d _b_d _y.
have e : equiv [Jslhdsashake256s_safety.M.__rol_sum_ref ~ Keccak1600_Jazz_safety.M.__rol_sum_ref :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /__rol_sum_ref_spec.
rewrite /Keccak1600_Jazz_safety.__rol_sum_ref_spec in h.
by conseq e h => /> /#.
qed.

lemma __set_row_ref_proof _e _b_e _b _b_b _y :
  __set_row_ref_spec _e _b_e _b _b_b _y.
proof.
have h := Keccakf1600_safety.__set_row_ref_proof _e _b_e _b _b_b _y.
have e : equiv [Jslhdsashake256s_safety.M.__set_row_ref ~ Keccak1600_Jazz_safety.M.__set_row_ref :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /__set_row_ref_spec.
rewrite /Keccak1600_Jazz_safety.__set_row_ref_spec in h.
by conseq e h => /> /#.
qed.

lemma _pround_ref_proof _e _b_e _a _b_a :
  _pround_ref_spec _e _b_e _a _b_a.
proof.
have h := Keccakf1600_safety._pround_ref_proof _e _b_e _a _b_a.
have e : equiv [Jslhdsashake256s_safety.M._pround_ref ~ Keccak1600_Jazz_safety.M._pround_ref :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /_pround_ref_spec.
rewrite /Keccak1600_Jazz_safety._pround_ref_spec in h.
by conseq e h => /> /#.
qed.

lemma __keccakf1600_ref_proof _a _b_a :
  __keccakf1600_ref_spec _a _b_a.
proof.
have h := Keccakf1600_safety.__keccakf1600_ref_proof _a _b_a.
have e : equiv [Jslhdsashake256s_safety.M.__keccakf1600_ref ~ Keccak1600_Jazz_safety.M.__keccakf1600_ref :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /__keccakf1600_ref_spec.
rewrite /Keccak1600_Jazz_safety.__keccakf1600_ref_spec in h.
by conseq e h => /> /#.
qed.

lemma _keccakf1600_ref_proof _a _b_a :
  _keccakf1600_ref_spec _a _b_a.
proof.
have h := Keccakf1600_safety._keccakf1600_ref_proof _a _b_a.
have e : equiv [Jslhdsashake256s_safety.M._keccakf1600_ref ~ Keccak1600_Jazz_safety.M._keccakf1600_ref :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /_keccakf1600_ref_spec.
rewrite /Keccak1600_Jazz_safety._keccakf1600_ref_spec in h.
by conseq e h => /> /#.
qed.

(* ---- fips202/ref/common/keccakf1600_pround_basic_inlined.jinc ---- *)

lemma __pround_basic_inlined_proof _e _b_e _a _b_a :
  __pround_basic_inlined_spec _e _b_e _a _b_a.
proof.
have h := Keccakf1600_safety.__pround_basic_inlined_proof _e _b_e _a _b_a.
have e : equiv [Jslhdsashake256s_safety.M.__pround_basic_inlined ~ Keccak1600_Jazz_safety.M.__pround_basic_inlined :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /__pround_basic_inlined_spec.
rewrite /Keccak1600_Jazz_safety.__pround_basic_inlined_spec in h.
by conseq e h => /> /#.
qed.

(* ---- fips202/ref/common/keccakf1600_basic.jinc ---- *)

lemma __not_lane_basic_proof _st _b_st _idx :
  __not_lane_basic_spec _st _b_st _idx.
proof.
have h := Keccakf1600_safety.__not_lane_basic_proof _st _b_st _idx.
have e : equiv [Jslhdsashake256s_safety.M.__not_lane_basic ~ Keccak1600_Jazz_safety.M.__not_lane_basic :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /__not_lane_basic_spec.
rewrite /Keccak1600_Jazz_safety.__not_lane_basic_spec in h.
by conseq e h => /> /#.
qed.

lemma __complement_lanes_basic_proof _st _b_st :
  __complement_lanes_basic_spec _st _b_st.
proof.
have h := Keccakf1600_safety.__complement_lanes_basic_proof _st _b_st.
have e : equiv [Jslhdsashake256s_safety.M.__complement_lanes_basic ~ Keccak1600_Jazz_safety.M.__complement_lanes_basic :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /__complement_lanes_basic_spec.
rewrite /Keccak1600_Jazz_safety.__complement_lanes_basic_spec in h.
by conseq e h => /> /#.
qed.

lemma __keccakf1600_basic_proof _a _b_a :
  __keccakf1600_basic_spec _a _b_a.
proof.
have h := Keccakf1600_safety.__keccakf1600_basic_proof _a _b_a.
have e : equiv [Jslhdsashake256s_safety.M.__keccakf1600_basic ~ Keccak1600_Jazz_safety.M.__keccakf1600_basic :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /__keccakf1600_basic_spec.
rewrite /Keccak1600_Jazz_safety.__keccakf1600_basic_spec in h.
by conseq e h => /> /#.
qed.

lemma _keccakf1600_basic_proof _a _b_a :
  _keccakf1600_basic_spec _a _b_a.
proof.
have h := Keccakf1600_safety._keccakf1600_basic_proof _a _b_a.
have e : equiv [Jslhdsashake256s_safety.M._keccakf1600_basic ~ Keccak1600_Jazz_safety.M._keccakf1600_basic :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /_keccakf1600_basic_spec.
rewrite /Keccak1600_Jazz_safety._keccakf1600_basic_spec in h.
by conseq e h => /> /#.
qed.

(* ---- fips202/ref/common/keccakf1600_opt.jinc ---- *)

lemma keccakf1600_opt_loop_body_proof _rax _rbp _rdi _r13 _r10 _r11 _r8 _rsi _r15 _rbx _a _b_a _e _b_e :
  keccakf1600_opt_loop_body_spec _rax _rbp _rdi _r13 _r10 _r11 _r8 _rsi _r15 _rbx _a _b_a _e _b_e.
proof.
have h := Keccakf1600_safety.keccakf1600_opt_loop_body_proof _rax _rbp _rdi _r13 _r10 _r11 _r8 _rsi _r15 _rbx _a _b_a _e _b_e.
have e : equiv [Jslhdsashake256s_safety.M.keccakf1600_opt_loop_body ~ Keccak1600_Jazz_safety.M.keccakf1600_opt_loop_body :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /keccakf1600_opt_loop_body_spec.
rewrite /Keccak1600_Jazz_safety.keccakf1600_opt_loop_body_spec in h.
by conseq e h => /> /#.
qed.

lemma read_regs_opt_proof _a _b_a :
  read_regs_opt_spec _a _b_a.
proof.
have h := Keccakf1600_safety.read_regs_opt_proof _a _b_a.
have e : equiv [Jslhdsashake256s_safety.M.read_regs_opt ~ Keccak1600_Jazz_safety.M.read_regs_opt :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /read_regs_opt_spec.
rewrite /Keccak1600_Jazz_safety.read_regs_opt_spec in h.
by conseq e h => /> /#.
qed.

lemma store_regs_opt_proof _a _b_a _rbp _rdi _r13 _r10 _r11 _r8 _rsi _r15 _rbx :
  store_regs_opt_spec _a _b_a _rbp _rdi _r13 _r10 _r11 _r8 _rsi _r15 _rbx.
proof.
have h := Keccakf1600_safety.store_regs_opt_proof _a _b_a _rbp _rdi _r13 _r10 _r11 _r8 _rsi _r15 _rbx.
have e : equiv [Jslhdsashake256s_safety.M.store_regs_opt ~ Keccak1600_Jazz_safety.M.store_regs_opt :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /store_regs_opt_spec.
rewrite /Keccak1600_Jazz_safety.store_regs_opt_spec in h.
by conseq e h => /> /#.
qed.

lemma __keccakf1600_opt_proof _a _b_a :
  __keccakf1600_opt_spec _a _b_a.
proof.
have h := Keccakf1600_safety.__keccakf1600_opt_proof _a _b_a.
have e : equiv [Jslhdsashake256s_safety.M.__keccakf1600_opt ~ Keccak1600_Jazz_safety.M.__keccakf1600_opt :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /__keccakf1600_opt_spec.
rewrite /Keccak1600_Jazz_safety.__keccakf1600_opt_spec in h.
by conseq e h => /> /#.
qed.

lemma _keccakf1600_opt_proof _a _b_a :
  _keccakf1600_opt_spec _a _b_a.
proof.
have h := Keccakf1600_safety._keccakf1600_opt_proof _a _b_a.
have e : equiv [Jslhdsashake256s_safety.M._keccakf1600_opt ~ Keccak1600_Jazz_safety.M._keccakf1600_opt :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /_keccakf1600_opt_spec.
rewrite /Keccak1600_Jazz_safety._keccakf1600_opt_spec in h.
by conseq e h => /> /#.
qed.

(* ---- fips202/avx2/common/keccakf1600.jinc ---- *)

lemma __keccakf1600_pround_avx2_proof _state _b_state :
  __keccakf1600_pround_avx2_spec _state _b_state.
proof.
have h := Keccakf1600_safety.__keccakf1600_pround_avx2_proof _state _b_state.
have e : equiv [Jslhdsashake256s_safety.M.__keccakf1600_pround_avx2 ~ Keccak1600_Jazz_safety.M.__keccakf1600_pround_avx2 :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /__keccakf1600_pround_avx2_spec.
rewrite /Keccak1600_Jazz_safety.__keccakf1600_pround_avx2_spec in h.
by conseq e h => /> /#.
qed.

lemma __keccakf1600_avx2_proof _state _b_state :
  __keccakf1600_avx2_spec _state _b_state.
proof.
have h := Keccakf1600_safety.__keccakf1600_avx2_proof _state _b_state.
have e : equiv [Jslhdsashake256s_safety.M.__keccakf1600_avx2 ~ Keccak1600_Jazz_safety.M.__keccakf1600_avx2 :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /__keccakf1600_avx2_spec.
rewrite /Keccak1600_Jazz_safety.__keccakf1600_avx2_spec in h.
by conseq e h => /> /#.
qed.

lemma _keccakf1600_avx2_proof _state _b_state :
  _keccakf1600_avx2_spec _state _b_state.
proof.
have h := Keccakf1600_safety._keccakf1600_avx2_proof _state _b_state.
have e : equiv [Jslhdsashake256s_safety.M._keccakf1600_avx2 ~ Keccak1600_Jazz_safety.M._keccakf1600_avx2 :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /_keccakf1600_avx2_spec.
rewrite /Keccak1600_Jazz_safety._keccakf1600_avx2_spec in h.
by conseq e h => /> /#.
qed.

lemma __stavx2_pack_proof _st _b_st :
  __stavx2_pack_spec _st _b_st.
proof.
have h := Keccakf1600_safety.__stavx2_pack_proof _st _b_st.
have e : equiv [Jslhdsashake256s_safety.M.__stavx2_pack ~ Keccak1600_Jazz_safety.M.__stavx2_pack :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /__stavx2_pack_spec.
rewrite /Keccak1600_Jazz_safety.__stavx2_pack_spec in h.
by conseq e h => /> /#.
qed.

lemma __stavx2_unpack_proof _st _b_st _state _b_state :
  __stavx2_unpack_spec _st _b_st _state _b_state.
proof.
have h := Keccakf1600_safety.__stavx2_unpack_proof _st _b_st _state _b_state.
have e : equiv [Jslhdsashake256s_safety.M.__stavx2_unpack ~ Keccak1600_Jazz_safety.M.__stavx2_unpack :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /__stavx2_unpack_spec.
rewrite /Keccak1600_Jazz_safety.__stavx2_unpack_spec in h.
by conseq e h => /> /#.
qed.

lemma _keccakf1600_st25_avx2_proof _st25 _b_st25 :
  _keccakf1600_st25_avx2_spec _st25 _b_st25.
proof.
have h := Keccakf1600_safety._keccakf1600_st25_avx2_proof _st25 _b_st25.
have e : equiv [Jslhdsashake256s_safety.M._keccakf1600_st25_avx2 ~ Keccak1600_Jazz_safety.M._keccakf1600_st25_avx2 :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /_keccakf1600_st25_avx2_spec.
rewrite /Keccak1600_Jazz_safety._keccakf1600_st25_avx2_spec in h.
by conseq e h => /> /#.
qed.

(* ---- fips202/ref/common/keccakf1600.jinc ---- *)

lemma _keccakf1600_proof _a _b_a :
  _keccakf1600_spec _a _b_a.
proof.
have h := Keccakf1600_safety._keccakf1600_proof _a _b_a.
have e : equiv [Jslhdsashake256s_safety.M._keccakf1600 ~ Keccak1600_Jazz_safety.M._keccakf1600 :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /_keccakf1600_spec.
rewrite /Keccak1600_Jazz_safety._keccakf1600_spec in h.
by conseq e h => /> /#.
qed.

(* ---- fips202/ref/common/keccak1600.jinc ---- *)

lemma __state_init_proof _st _b_st :
  __state_init_spec _st _b_st.
proof.
have h := Keccak1600_safety.__state_init_proof _st _b_st.
have e : equiv [Jslhdsashake256s_safety.M.__state_init ~ Keccak1600_Jazz_safety.M.__state_init :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /__state_init_spec.
rewrite /Keccak1600_Jazz_safety.__state_init_spec in h.
by conseq e h => /> /#.
qed.

(* ---- fips202/avx2/common/keccak1600.jinc ---- *)

lemma __u64_to_u256_proof _x _l :
  __u64_to_u256_spec _x _l.
proof.
have h := Keccak1600_avx2_safety.__u64_to_u256_proof _x _l.
have e : equiv [Jslhdsashake256s_safety.M.__u64_to_u256 ~ Keccak1600_Jazz_safety.M.__u64_to_u256 :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /__u64_to_u256_spec.
rewrite /Keccak1600_Jazz_safety.__u64_to_u256_spec in h.
by conseq e h => /> /#.
qed.

lemma __state_init_avx2_proof :
  __state_init_avx2_spec.
proof.
have h := Keccak1600_avx2_safety.__state_init_avx2_proof.
have e : equiv [Jslhdsashake256s_safety.M.__state_init_avx2 ~ Keccak1600_Jazz_safety.M.__state_init_avx2 :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /__state_init_avx2_spec.
rewrite /Keccak1600_Jazz_safety.__state_init_avx2_spec in h.
by conseq e h => /> /#.
qed.

lemma __perm_reg3456_avx2_proof _r3 _r4 _r5 _r6 :
  __perm_reg3456_avx2_spec _r3 _r4 _r5 _r6.
proof.
have h := Keccak1600_avx2_safety.__perm_reg3456_avx2_proof _r3 _r4 _r5 _r6.
have e : equiv [Jslhdsashake256s_safety.M.__perm_reg3456_avx2 ~ Keccak1600_Jazz_safety.M.__perm_reg3456_avx2 :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /__perm_reg3456_avx2_spec.
rewrite /Keccak1600_Jazz_safety.__perm_reg3456_avx2_spec in h.
by conseq e h => /> /#.
qed.

lemma __addstate_r3456_avx2_proof _st _b_st _r3 _r4 _r5 _r6 :
  __addstate_r3456_avx2_spec _st _b_st _r3 _r4 _r5 _r6.
proof.
have h := Keccak1600_avx2_safety.__addstate_r3456_avx2_proof _st _b_st _r3 _r4 _r5 _r6.
have e : equiv [Jslhdsashake256s_safety.M.__addstate_r3456_avx2 ~ Keccak1600_Jazz_safety.M.__addstate_r3456_avx2 :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /__addstate_r3456_avx2_spec.
rewrite /Keccak1600_Jazz_safety.__addstate_r3456_avx2_spec in h.
by conseq e h => /> /#.
qed.

lemma __stavx2_pos_avx2_proof _pOS :
  __stavx2_pos_avx2_spec _pOS.
proof.
have h := Keccak1600_avx2_safety.__stavx2_pos_avx2_proof _pOS.
have e : equiv [Jslhdsashake256s_safety.M.__stavx2_pos_avx2 ~ Keccak1600_Jazz_safety.M.__stavx2_pos_avx2 :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /__stavx2_pos_avx2_spec.
rewrite /Keccak1600_Jazz_safety.__stavx2_pos_avx2_spec in h.
by conseq e h => /> /#.
qed.

lemma __addratebit_avx2_proof _st _b_st _rATE_8 :
  __addratebit_avx2_spec _st _b_st _rATE_8.
proof.
have h := Keccak1600_avx2_safety.__addratebit_avx2_proof _st _b_st _rATE_8.
have e : equiv [Jslhdsashake256s_safety.M.__addratebit_avx2 ~ Keccak1600_Jazz_safety.M.__addratebit_avx2 :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /__addratebit_avx2_spec.
rewrite /Keccak1600_Jazz_safety.__addratebit_avx2_spec in h.
by conseq e h => /> /#.
qed.

(* ---- fips202/avx2/common/keccakf1600x4_pround_ref_inlined.jinc ---- *)

lemma _keccakf1600_4x_pround_ref_proof _e _b_e _a _b_a _r8 _r56 :
  _keccakf1600_4x_pround_ref_spec _e _b_e _a _b_a _r8 _r56.
proof.
have h := Keccakf1600x4_safety._keccakf1600_4x_pround_ref_proof _e _b_e _a _b_a _r8 _r56.
have e : equiv [Jslhdsashake256s_safety.M._keccakf1600_4x_pround_ref ~ Keccak1600_Jazz_safety.M._keccakf1600_4x_pround_ref :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /_keccakf1600_4x_pround_ref_spec.
rewrite /Keccak1600_Jazz_safety._keccakf1600_4x_pround_ref_spec in h.
by conseq e h => /> /#.
qed.

(* ---- fips202/avx2/common/keccakf1600x4_ref.jinc ---- *)

lemma __keccakf1600_avx2x4_ref_proof _a _b_a :
  __keccakf1600_avx2x4_ref_spec _a _b_a.
proof.
have h := Keccakf1600x4_safety.__keccakf1600_avx2x4_ref_proof _a _b_a.
have e : equiv [Jslhdsashake256s_safety.M.__keccakf1600_avx2x4_ref ~ Keccak1600_Jazz_safety.M.__keccakf1600_avx2x4_ref :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /__keccakf1600_avx2x4_ref_spec.
rewrite /Keccak1600_Jazz_safety.__keccakf1600_avx2x4_ref_spec in h.
by conseq e h => /> /#.
qed.

lemma _keccakf1600_avx2x4_ref_proof _a _b_a :
  _keccakf1600_avx2x4_ref_spec _a _b_a.
proof.
have h := Keccakf1600x4_safety._keccakf1600_avx2x4_ref_proof _a _b_a.
have e : equiv [Jslhdsashake256s_safety.M._keccakf1600_avx2x4_ref ~ Keccak1600_Jazz_safety.M._keccakf1600_avx2x4_ref :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /_keccakf1600_avx2x4_ref_spec.
rewrite /Keccak1600_Jazz_safety._keccakf1600_avx2x4_ref_spec in h.
by conseq e h => /> /#.
qed.

(* ---- fips202/avx2/common/keccakf1600x4_alt.jinc ---- *)

lemma __rol_4u64_rho56_proof _a :
  __rol_4u64_rho56_spec _a.
proof.
have h := Keccakf1600x4_safety.__rol_4u64_rho56_proof _a.
have e : equiv [Jslhdsashake256s_safety.M.__rol_4u64_rho56 ~ Keccak1600_Jazz_safety.M.__rol_4u64_rho56 :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /__rol_4u64_rho56_spec.
rewrite /Keccak1600_Jazz_safety.__rol_4u64_rho56_spec in h.
by conseq e h => /> /#.
qed.

lemma __rol_4u64_rho8_proof _a :
  __rol_4u64_rho8_spec _a.
proof.
have h := Keccakf1600x4_safety.__rol_4u64_rho8_proof _a.
have e : equiv [Jslhdsashake256s_safety.M.__rol_4u64_rho8 ~ Keccak1600_Jazz_safety.M.__rol_4u64_rho8 :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /__rol_4u64_rho8_spec.
rewrite /Keccak1600_Jazz_safety.__rol_4u64_rho8_spec in h.
by conseq e h => /> /#.
qed.

lemma __rol_4u64_proof _a _o :
  __rol_4u64_spec _a _o.
proof.
have h := Keccakf1600x4_safety.__rol_4u64_proof _a _o.
have e : equiv [Jslhdsashake256s_safety.M.__rol_4u64 ~ Keccak1600_Jazz_safety.M.__rol_4u64 :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /__rol_4u64_spec.
rewrite /Keccak1600_Jazz_safety.__rol_4u64_spec in h.
by conseq e h => /> /#.
qed.

lemma __prepare_theta_proof _a_4x _b_A_4x :
  __prepare_theta_spec _a_4x _b_A_4x.
proof.
have h := Keccakf1600x4_safety.__prepare_theta_proof _a_4x _b_A_4x.
have e : equiv [Jslhdsashake256s_safety.M.__prepare_theta ~ Keccak1600_Jazz_safety.M.__prepare_theta :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /__prepare_theta_spec.
rewrite /Keccak1600_Jazz_safety.__prepare_theta_spec in h.
by conseq e h => /> /#.
qed.

lemma __first_proof _ca _ce _ci _co _cu :
  __first_spec _ca _ce _ci _co _cu.
proof.
have h := Keccakf1600x4_safety.__first_proof _ca _ce _ci _co _cu.
have e : equiv [Jslhdsashake256s_safety.M.__first ~ Keccak1600_Jazz_safety.M.__first :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /__first_spec.
rewrite /Keccak1600_Jazz_safety.__first_spec in h.
by conseq e h => /> /#.
qed.

lemma __second_even_proof _a_4x _b_A_4x _e_4x _b_E_4x _rc_index _ca _ce _ci _co _cu _da _de _di _do _du :
  __second_even_spec _a_4x _b_A_4x _e_4x _b_E_4x _rc_index _ca _ce _ci _co _cu _da _de _di _do _du.
proof.
have h := Keccakf1600x4_safety.__second_even_proof _a_4x _b_A_4x _e_4x _b_E_4x _rc_index _ca _ce _ci _co _cu _da _de _di _do _du.
have e : equiv [Jslhdsashake256s_safety.M.__second_even ~ Keccak1600_Jazz_safety.M.__second_even :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /__second_even_spec.
rewrite /Keccak1600_Jazz_safety.__second_even_spec in h.
by conseq e h => /> /#.
qed.

lemma __third_even_proof _a_4x _b_A_4x _e_4x _b_E_4x _ca _ce _ci _co _cu _da _de _di _do _du :
  __third_even_spec _a_4x _b_A_4x _e_4x _b_E_4x _ca _ce _ci _co _cu _da _de _di _do _du.
proof.
have h := Keccakf1600x4_safety.__third_even_proof _a_4x _b_A_4x _e_4x _b_E_4x _ca _ce _ci _co _cu _da _de _di _do _du.
have e : equiv [Jslhdsashake256s_safety.M.__third_even ~ Keccak1600_Jazz_safety.M.__third_even :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /__third_even_spec.
rewrite /Keccak1600_Jazz_safety.__third_even_spec in h.
by conseq e h => /> /#.
qed.

lemma __fourth_even_proof _a_4x _b_A_4x _e_4x _b_E_4x _ca _ce _ci _co _cu _da _de _di _do _du :
  __fourth_even_spec _a_4x _b_A_4x _e_4x _b_E_4x _ca _ce _ci _co _cu _da _de _di _do _du.
proof.
have h := Keccakf1600x4_safety.__fourth_even_proof _a_4x _b_A_4x _e_4x _b_E_4x _ca _ce _ci _co _cu _da _de _di _do _du.
have e : equiv [Jslhdsashake256s_safety.M.__fourth_even ~ Keccak1600_Jazz_safety.M.__fourth_even :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /__fourth_even_spec.
rewrite /Keccak1600_Jazz_safety.__fourth_even_spec in h.
by conseq e h => /> /#.
qed.

lemma __fifth_even_proof _a_4x _b_A_4x _e_4x _b_E_4x _ca _ce _ci _co _cu _da _de _di _do _du :
  __fifth_even_spec _a_4x _b_A_4x _e_4x _b_E_4x _ca _ce _ci _co _cu _da _de _di _do _du.
proof.
have h := Keccakf1600x4_safety.__fifth_even_proof _a_4x _b_A_4x _e_4x _b_E_4x _ca _ce _ci _co _cu _da _de _di _do _du.
have e : equiv [Jslhdsashake256s_safety.M.__fifth_even ~ Keccak1600_Jazz_safety.M.__fifth_even :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /__fifth_even_spec.
rewrite /Keccak1600_Jazz_safety.__fifth_even_spec in h.
by conseq e h => /> /#.
qed.

lemma __sixth_even_proof _a_4x _b_A_4x _e_4x _b_E_4x _ca _ce _ci _co _cu _da _de _di _do _du :
  __sixth_even_spec _a_4x _b_A_4x _e_4x _b_E_4x _ca _ce _ci _co _cu _da _de _di _do _du.
proof.
have h := Keccakf1600x4_safety.__sixth_even_proof _a_4x _b_A_4x _e_4x _b_E_4x _ca _ce _ci _co _cu _da _de _di _do _du.
have e : equiv [Jslhdsashake256s_safety.M.__sixth_even ~ Keccak1600_Jazz_safety.M.__sixth_even :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /__sixth_even_spec.
rewrite /Keccak1600_Jazz_safety.__sixth_even_spec in h.
by conseq e h => /> /#.
qed.

lemma __second_odd_proof _a_4x _b_A_4x _e_4x _b_E_4x _rc_index _ca _ce _ci _co _cu _da _de _di _do _du :
  __second_odd_spec _a_4x _b_A_4x _e_4x _b_E_4x _rc_index _ca _ce _ci _co _cu _da _de _di _do _du.
proof.
have h := Keccakf1600x4_safety.__second_odd_proof _a_4x _b_A_4x _e_4x _b_E_4x _rc_index _ca _ce _ci _co _cu _da _de _di _do _du.
have e : equiv [Jslhdsashake256s_safety.M.__second_odd ~ Keccak1600_Jazz_safety.M.__second_odd :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /__second_odd_spec.
rewrite /Keccak1600_Jazz_safety.__second_odd_spec in h.
by conseq e h => /> /#.
qed.

lemma __third_odd_proof _a_4x _b_A_4x _e_4x _b_E_4x _ca _ce _ci _co _cu _da _de _di _do _du :
  __third_odd_spec _a_4x _b_A_4x _e_4x _b_E_4x _ca _ce _ci _co _cu _da _de _di _do _du.
proof.
have h := Keccakf1600x4_safety.__third_odd_proof _a_4x _b_A_4x _e_4x _b_E_4x _ca _ce _ci _co _cu _da _de _di _do _du.
have e : equiv [Jslhdsashake256s_safety.M.__third_odd ~ Keccak1600_Jazz_safety.M.__third_odd :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /__third_odd_spec.
rewrite /Keccak1600_Jazz_safety.__third_odd_spec in h.
by conseq e h => /> /#.
qed.

lemma __fourth_odd_proof _a_4x _b_A_4x _e_4x _b_E_4x _ca _ce _ci _co _cu _da _de _di _do _du :
  __fourth_odd_spec _a_4x _b_A_4x _e_4x _b_E_4x _ca _ce _ci _co _cu _da _de _di _do _du.
proof.
have h := Keccakf1600x4_safety.__fourth_odd_proof _a_4x _b_A_4x _e_4x _b_E_4x _ca _ce _ci _co _cu _da _de _di _do _du.
have e : equiv [Jslhdsashake256s_safety.M.__fourth_odd ~ Keccak1600_Jazz_safety.M.__fourth_odd :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /__fourth_odd_spec.
rewrite /Keccak1600_Jazz_safety.__fourth_odd_spec in h.
by conseq e h => /> /#.
qed.

lemma __fifth_odd_proof _a_4x _b_A_4x _e_4x _b_E_4x _ca _ce _ci _co _cu _da _de _di _do _du :
  __fifth_odd_spec _a_4x _b_A_4x _e_4x _b_E_4x _ca _ce _ci _co _cu _da _de _di _do _du.
proof.
have h := Keccakf1600x4_safety.__fifth_odd_proof _a_4x _b_A_4x _e_4x _b_E_4x _ca _ce _ci _co _cu _da _de _di _do _du.
have e : equiv [Jslhdsashake256s_safety.M.__fifth_odd ~ Keccak1600_Jazz_safety.M.__fifth_odd :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /__fifth_odd_spec.
rewrite /Keccak1600_Jazz_safety.__fifth_odd_spec in h.
by conseq e h => /> /#.
qed.

lemma __sixth_odd_proof _a_4x _b_A_4x _e_4x _b_E_4x _ca _ce _ci _co _cu _da _de _di _do _du :
  __sixth_odd_spec _a_4x _b_A_4x _e_4x _b_E_4x _ca _ce _ci _co _cu _da _de _di _do _du.
proof.
have h := Keccakf1600x4_safety.__sixth_odd_proof _a_4x _b_A_4x _e_4x _b_E_4x _ca _ce _ci _co _cu _da _de _di _do _du.
have e : equiv [Jslhdsashake256s_safety.M.__sixth_odd ~ Keccak1600_Jazz_safety.M.__sixth_odd :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /__sixth_odd_spec.
rewrite /Keccak1600_Jazz_safety.__sixth_odd_spec in h.
by conseq e h => /> /#.
qed.

lemma __second_last_proof _a_4x _b_A_4x _e_4x _b_E_4x _rc_index _da _de _di _do _du :
  __second_last_spec _a_4x _b_A_4x _e_4x _b_E_4x _rc_index _da _de _di _do _du.
proof.
have h := Keccakf1600x4_safety.__second_last_proof _a_4x _b_A_4x _e_4x _b_E_4x _rc_index _da _de _di _do _du.
have e : equiv [Jslhdsashake256s_safety.M.__second_last ~ Keccak1600_Jazz_safety.M.__second_last :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /__second_last_spec.
rewrite /Keccak1600_Jazz_safety.__second_last_spec in h.
by conseq e h => /> /#.
qed.

lemma __third_last_proof _a_4x _b_A_4x _e_4x _b_E_4x _da _de _di _do _du :
  __third_last_spec _a_4x _b_A_4x _e_4x _b_E_4x _da _de _di _do _du.
proof.
have h := Keccakf1600x4_safety.__third_last_proof _a_4x _b_A_4x _e_4x _b_E_4x _da _de _di _do _du.
have e : equiv [Jslhdsashake256s_safety.M.__third_last ~ Keccak1600_Jazz_safety.M.__third_last :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /__third_last_spec.
rewrite /Keccak1600_Jazz_safety.__third_last_spec in h.
by conseq e h => /> /#.
qed.

lemma __fourth_last_proof _a_4x _b_A_4x _e_4x _b_E_4x _da _de _di _do _du :
  __fourth_last_spec _a_4x _b_A_4x _e_4x _b_E_4x _da _de _di _do _du.
proof.
have h := Keccakf1600x4_safety.__fourth_last_proof _a_4x _b_A_4x _e_4x _b_E_4x _da _de _di _do _du.
have e : equiv [Jslhdsashake256s_safety.M.__fourth_last ~ Keccak1600_Jazz_safety.M.__fourth_last :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /__fourth_last_spec.
rewrite /Keccak1600_Jazz_safety.__fourth_last_spec in h.
by conseq e h => /> /#.
qed.

lemma __fifth_last_proof _a_4x _b_A_4x _e_4x _b_E_4x _da _de _di _do _du :
  __fifth_last_spec _a_4x _b_A_4x _e_4x _b_E_4x _da _de _di _do _du.
proof.
have h := Keccakf1600x4_safety.__fifth_last_proof _a_4x _b_A_4x _e_4x _b_E_4x _da _de _di _do _du.
have e : equiv [Jslhdsashake256s_safety.M.__fifth_last ~ Keccak1600_Jazz_safety.M.__fifth_last :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /__fifth_last_spec.
rewrite /Keccak1600_Jazz_safety.__fifth_last_spec in h.
by conseq e h => /> /#.
qed.

lemma __sixth_last_proof _a_4x _b_A_4x _e_4x _b_E_4x _da _de _di _do _du :
  __sixth_last_spec _a_4x _b_A_4x _e_4x _b_E_4x _da _de _di _do _du.
proof.
have h := Keccakf1600x4_safety.__sixth_last_proof _a_4x _b_A_4x _e_4x _b_E_4x _da _de _di _do _du.
have e : equiv [Jslhdsashake256s_safety.M.__sixth_last ~ Keccak1600_Jazz_safety.M.__sixth_last :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /__sixth_last_spec.
rewrite /Keccak1600_Jazz_safety.__sixth_last_spec in h.
by conseq e h => /> /#.
qed.

lemma _theta_rho_pi_chi_iota_prepare_theta_even_proof _a_4x _b_A_4x _e_4x _b_E_4x _rc_index _ca _ce _ci _co _cu :
  _theta_rho_pi_chi_iota_prepare_theta_even_spec _a_4x _b_A_4x _e_4x _b_E_4x _rc_index _ca _ce _ci _co _cu.
proof.
have h := Keccakf1600x4_safety._theta_rho_pi_chi_iota_prepare_theta_even_proof _a_4x _b_A_4x _e_4x _b_E_4x _rc_index _ca _ce _ci _co _cu.
have e : equiv [Jslhdsashake256s_safety.M._theta_rho_pi_chi_iota_prepare_theta_even ~ Keccak1600_Jazz_safety.M._theta_rho_pi_chi_iota_prepare_theta_even :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /_theta_rho_pi_chi_iota_prepare_theta_even_spec.
rewrite /Keccak1600_Jazz_safety._theta_rho_pi_chi_iota_prepare_theta_even_spec in h.
by conseq e h => /> /#.
qed.

lemma _theta_rho_pi_chi_iota_prepare_theta_odd_proof _a_4x _b_A_4x _e_4x _b_E_4x _rc_index _ca _ce _ci _co _cu :
  _theta_rho_pi_chi_iota_prepare_theta_odd_spec _a_4x _b_A_4x _e_4x _b_E_4x _rc_index _ca _ce _ci _co _cu.
proof.
have h := Keccakf1600x4_safety._theta_rho_pi_chi_iota_prepare_theta_odd_proof _a_4x _b_A_4x _e_4x _b_E_4x _rc_index _ca _ce _ci _co _cu.
have e : equiv [Jslhdsashake256s_safety.M._theta_rho_pi_chi_iota_prepare_theta_odd ~ Keccak1600_Jazz_safety.M._theta_rho_pi_chi_iota_prepare_theta_odd :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /_theta_rho_pi_chi_iota_prepare_theta_odd_spec.
rewrite /Keccak1600_Jazz_safety._theta_rho_pi_chi_iota_prepare_theta_odd_spec in h.
by conseq e h => /> /#.
qed.

lemma __theta_rho_pi_chi_iota_proof _a_4x _b_A_4x _e_4x _b_E_4x _rc_index _ca _ce _ci _co _cu :
  __theta_rho_pi_chi_iota_spec _a_4x _b_A_4x _e_4x _b_E_4x _rc_index _ca _ce _ci _co _cu.
proof.
have h := Keccakf1600x4_safety.__theta_rho_pi_chi_iota_proof _a_4x _b_A_4x _e_4x _b_E_4x _rc_index _ca _ce _ci _co _cu.
have e : equiv [Jslhdsashake256s_safety.M.__theta_rho_pi_chi_iota ~ Keccak1600_Jazz_safety.M.__theta_rho_pi_chi_iota :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /__theta_rho_pi_chi_iota_spec.
rewrite /Keccak1600_Jazz_safety.__theta_rho_pi_chi_iota_spec in h.
by conseq e h => /> /#.
qed.

lemma __keccakf1600_avx2x4_alt_proof _a_4x _b_A_4x :
  __keccakf1600_avx2x4_alt_spec _a_4x _b_A_4x.
proof.
have h := Keccakf1600x4_safety.__keccakf1600_avx2x4_alt_proof _a_4x _b_A_4x.
have e : equiv [Jslhdsashake256s_safety.M.__keccakf1600_avx2x4_alt ~ Keccak1600_Jazz_safety.M.__keccakf1600_avx2x4_alt :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /__keccakf1600_avx2x4_alt_spec.
rewrite /Keccak1600_Jazz_safety.__keccakf1600_avx2x4_alt_spec in h.
by conseq e h => /> /#.
qed.

lemma _keccakf1600_avx2x4_alt_proof _a _b_a :
  _keccakf1600_avx2x4_alt_spec _a _b_a.
proof.
have h := Keccakf1600x4_safety._keccakf1600_avx2x4_alt_proof _a _b_a.
have e : equiv [Jslhdsashake256s_safety.M._keccakf1600_avx2x4_alt ~ Keccak1600_Jazz_safety.M._keccakf1600_avx2x4_alt :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /_keccakf1600_avx2x4_alt_spec.
rewrite /Keccak1600_Jazz_safety._keccakf1600_avx2x4_alt_spec in h.
by conseq e h => /> /#.
qed.

(* ---- fips202/avx2/common/keccakf1600x4_nat.jinc ---- *)

lemma __f1600_loopbody_native_proof _st _b_st _rol8 _b_rol8 _rol56 _b_rol56 _rC _b_RC _i _y10 _y14 _y8 _y15 _y9 _y13 _y3 _y7 _y2 :
  __f1600_loopbody_native_spec _st _b_st _rol8 _b_rol8 _rol56 _b_rol56 _rC _b_RC _i _y10 _y14 _y8 _y15 _y9 _y13 _y3 _y7 _y2.
proof.
have h := Keccakf1600x4_safety.__f1600_loopbody_native_proof _st _b_st _rol8 _b_rol8 _rol56 _b_rol56 _rC _b_RC _i _y10 _y14 _y8 _y15 _y9 _y13 _y3 _y7 _y2.
have e : equiv [Jslhdsashake256s_safety.M.__f1600_loopbody_native ~ Keccak1600_Jazz_safety.M.__f1600_loopbody_native :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /__f1600_loopbody_native_spec.
rewrite /Keccak1600_Jazz_safety.__f1600_loopbody_native_spec in h.
by conseq e h => /> /#.
qed.

lemma __regs_fetch_proof _st _b_st :
  __regs_fetch_spec _st _b_st.
proof.
have h := Keccakf1600x4_safety.__regs_fetch_proof _st _b_st.
have e : equiv [Jslhdsashake256s_safety.M.__regs_fetch ~ Keccak1600_Jazz_safety.M.__regs_fetch :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /__regs_fetch_spec.
rewrite /Keccak1600_Jazz_safety.__regs_fetch_spec in h.
by conseq e h => /> /#.
qed.

lemma __regs_unfetch_proof _st _b_st _y10 _y14 _y8 _y15 _y9 _y13 _y3 _y7 _y2 :
  __regs_unfetch_spec _st _b_st _y10 _y14 _y8 _y15 _y9 _y13 _y3 _y7 _y2.
proof.
have h := Keccakf1600x4_safety.__regs_unfetch_proof _st _b_st _y10 _y14 _y8 _y15 _y9 _y13 _y3 _y7 _y2.
have e : equiv [Jslhdsashake256s_safety.M.__regs_unfetch ~ Keccak1600_Jazz_safety.M.__regs_unfetch :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /__regs_unfetch_spec.
rewrite /Keccak1600_Jazz_safety.__regs_unfetch_spec in h.
by conseq e h => /> /#.
qed.

lemma __keccakf1600_avx2x4_nat_proof _st _b_st :
  __keccakf1600_avx2x4_nat_spec _st _b_st.
proof.
have h := Keccakf1600x4_safety.__keccakf1600_avx2x4_nat_proof _st _b_st.
have e : equiv [Jslhdsashake256s_safety.M.__keccakf1600_avx2x4_nat ~ Keccak1600_Jazz_safety.M.__keccakf1600_avx2x4_nat :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /__keccakf1600_avx2x4_nat_spec.
rewrite /Keccak1600_Jazz_safety.__keccakf1600_avx2x4_nat_spec in h.
by conseq e h => /> /#.
qed.

lemma _keccakf1600_avx2x4_nat_proof _st _b_st :
  _keccakf1600_avx2x4_nat_spec _st _b_st.
proof.
have h := Keccakf1600x4_safety._keccakf1600_avx2x4_nat_proof _st _b_st.
have e : equiv [Jslhdsashake256s_safety.M._keccakf1600_avx2x4_nat ~ Keccak1600_Jazz_safety.M._keccakf1600_avx2x4_nat :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /_keccakf1600_avx2x4_nat_spec.
rewrite /Keccak1600_Jazz_safety._keccakf1600_avx2x4_nat_spec in h.
by conseq e h => /> /#.
qed.

(* ---- fips202/avx2/common/keccakf1600x4.jinc ---- *)

lemma _keccakf1600_avx2x4_proof _a _b_a :
  _keccakf1600_avx2x4_spec _a _b_a.
proof.
have h := Keccakf1600x4_safety._keccakf1600_avx2x4_proof _a _b_a.
have e : equiv [Jslhdsashake256s_safety.M._keccakf1600_avx2x4 ~ Keccak1600_Jazz_safety.M._keccakf1600_avx2x4 :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /_keccakf1600_avx2x4_spec.
rewrite /Keccak1600_Jazz_safety._keccakf1600_avx2x4_spec in h.
by conseq e h => /> /#.
qed.

(* ---- slhdsa/avx2/sct/common/hash/shake256_x4/thash_x4.jinc (namespace thash_x4_n) ---- *)

lemma thash_x4_n____thash_x4_proof _out _b_out _in _b_in _pkseed _b_pkseed _adrs _b_adrs _w67 _b_w67 :
  thash_x4_n____thash_x4_spec _out _b_out _in _b_in _pkseed _b_pkseed _adrs _b_adrs _w67 _b_w67.
proof.
admit.
qed.

lemma thash_x4_n__thash_x4_proof _out _b_out _in _b_in _pkseed _b_pkseed _adrs _b_adrs _w67 _b_w67 :
  thash_x4_n__thash_x4_spec _out _b_out _in _b_in _pkseed _b_pkseed _adrs _b_adrs _w67 _b_w67.
proof.
admit.
qed.

lemma thash_x4_n__thash_x4_io_proof _io _b_io _pkseed _b_pkseed _adrs _b_adrs _w67 _b_w67 :
  thash_x4_n__thash_x4_io_spec _io _b_io _pkseed _b_pkseed _adrs _b_adrs _w67 _b_w67.
proof.
admit.
qed.

(* ---- slhdsa/avx2/sct/common/hash/shake256_x4/thash_x4.jinc (namespace thash_x4_n_kp) ---- *)

lemma thash_x4_n_kp____thash_x4_proof _out _b_out _in _b_in _pkseed _b_pkseed _adrs _b_adrs _w67 _b_w67 :
  thash_x4_n_kp____thash_x4_spec _out _b_out _in _b_in _pkseed _b_pkseed _adrs _b_adrs _w67 _b_w67.
proof.
admit.
qed.

lemma thash_x4_n_kp__thash_x4_proof _out _b_out _in _b_in _pkseed _b_pkseed _adrs _b_adrs _w67 _b_w67 :
  thash_x4_n_kp__thash_x4_spec _out _b_out _in _b_in _pkseed _b_pkseed _adrs _b_adrs _w67 _b_w67.
proof.
admit.
qed.

(* ---- slhdsa/avx2/sct/common/hash/shake256_x4/thash_x4.jinc (namespace thash_x4_2n) ---- *)

lemma thash_x4_2n____thash_x4_proof _out _b_out _in _b_in _pkseed _b_pkseed _adrs _b_adrs _w67 _b_w67 :
  thash_x4_2n____thash_x4_spec _out _b_out _in _b_in _pkseed _b_pkseed _adrs _b_adrs _w67 _b_w67.
proof.
admit.
qed.

lemma thash_x4_2n__thash_x4_proof _out _b_out _in _b_in _pkseed _b_pkseed _adrs _b_adrs _w67 _b_w67 :
  thash_x4_2n__thash_x4_spec _out _b_out _in _b_in _pkseed _b_pkseed _adrs _b_adrs _w67 _b_w67.
proof.
admit.
qed.

(* ---- slhdsa/avx2/sct/common/hash/shake256_x4/tlen_x4.jinc ---- *)

lemma t_len_x4_proof _out _b_out _in _b_in _pkseed _b_pkseed _adrs _b_adrs _kp _b_kp :
  t_len_x4_spec _out _b_out _in _b_in _pkseed _b_pkseed _adrs _b_adrs _kp _b_kp.
proof.
admit.
qed.

(* ---- fips202/common/subreadwrite_ASIZE.jinc (namespace A_1) ---- *)

lemma a_32____a_ilen_read_upto8_at_proof _buf _b_buf _offset _dELTA _lEN _tRAIL _cUR _aT :
  a_32____a_ilen_read_upto8_at_spec _buf _b_buf _offset _dELTA _lEN _tRAIL _cUR _aT.
proof.
have h := KA_32.RW.__a_ilen_read_upto8_at_proof _buf _b_buf _offset _dELTA _lEN _tRAIL _cUR _aT.
have e : equiv [Jslhdsashake256s_safety.M.a_32____a_ilen_read_upto8_at ~ KA_32.RW.MM.__a_ilen_read_upto8_at :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /a_32____a_ilen_read_upto8_at_spec.
rewrite /KA_32.RW.__a_ilen_read_upto8_at_spec in h.
by conseq e h => /> /#.
qed.

lemma a_32____a_ilen_read_upto16_at_proof _buf _b_buf _offset _dELTA _lEN _tRAIL _cUR _aT :
  a_32____a_ilen_read_upto16_at_spec _buf _b_buf _offset _dELTA _lEN _tRAIL _cUR _aT.
proof.
have h := KA_32.RW.__a_ilen_read_upto16_at_proof _buf _b_buf _offset _dELTA _lEN _tRAIL _cUR _aT.
have e : equiv [Jslhdsashake256s_safety.M.a_32____a_ilen_read_upto16_at ~ KA_32.RW.MM.__a_ilen_read_upto16_at :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /a_32____a_ilen_read_upto16_at_spec.
rewrite /KA_32.RW.__a_ilen_read_upto16_at_spec in h.
by conseq e h => /> /#.
qed.

lemma a_32____a_ilen_read_upto32_at_proof _buf _b_buf _offset _dELTA _lEN _tRAIL _cUR _aT :
  a_32____a_ilen_read_upto32_at_spec _buf _b_buf _offset _dELTA _lEN _tRAIL _cUR _aT.
proof.
have h := KA_32.RW.__a_ilen_read_upto32_at_proof _buf _b_buf _offset _dELTA _lEN _tRAIL _cUR _aT.
have e : equiv [Jslhdsashake256s_safety.M.a_32____a_ilen_read_upto32_at ~ KA_32.RW.MM.__a_ilen_read_upto32_at :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /a_32____a_ilen_read_upto32_at_spec.
rewrite /KA_32.RW.__a_ilen_read_upto32_at_spec in h.
by conseq e h => /> /#.
qed.

lemma a_32____a_ilen_read_bcast_upto8_at_proof _buf _b_buf _offset _dELTA _lEN _tRAIL _cUR _aT :
  a_32____a_ilen_read_bcast_upto8_at_spec _buf _b_buf _offset _dELTA _lEN _tRAIL _cUR _aT.
proof.
have h := KA_32.RW.__a_ilen_read_bcast_upto8_at_proof _buf _b_buf _offset _dELTA _lEN _tRAIL _cUR _aT.
have e : equiv [Jslhdsashake256s_safety.M.a_32____a_ilen_read_bcast_upto8_at ~ KA_32.RW.MM.__a_ilen_read_bcast_upto8_at :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /a_32____a_ilen_read_bcast_upto8_at_spec.
rewrite /KA_32.RW.__a_ilen_read_bcast_upto8_at_spec in h.
by conseq e h => /> /#.
qed.

(* ---- fips202/avx2/common/keccak1600_fixedsizes_ASIZE.jinc (namespace A_1) ---- *)

lemma a_32____addstate_avx2_proof _st _b_st _aT _buf _b_buf _offset __LEN __TRAILB :
  a_32____addstate_avx2_spec _st _b_st _aT _buf _b_buf _offset __LEN __TRAILB.
proof.
have h := KA_32.__addstate_avx2_proof _st _b_st _aT _buf _b_buf _offset __LEN __TRAILB.
have e : equiv [Jslhdsashake256s_safety.M.a_32____addstate_avx2 ~ KA_32.MM.__addstate_avx2 :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /a_32____addstate_avx2_spec.
rewrite /KA_32.__addstate_avx2_spec in h.
by conseq e h => /> /#.
qed.

lemma a_32____absorb_avx2_proof _st _b_st _aT _buf _b_buf __TRAILB __RATE8 :
  a_32____absorb_avx2_spec _st _b_st _aT _buf _b_buf __TRAILB __RATE8.
proof.
have h := KA_32.__absorb_avx2_proof _st _b_st _aT _buf _b_buf __TRAILB __RATE8.
have e : equiv [Jslhdsashake256s_safety.M.a_32____absorb_avx2 ~ KA_32.MM.__absorb_avx2 :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /a_32____absorb_avx2_spec.
rewrite /KA_32.__absorb_avx2_spec in h.
by conseq e h => /> /#.
qed.

(* ---- fips202/common/subreadwrite_ASIZE.jinc (namespace A_1) ---- *)

lemma a_N____a_ilen_read_upto8_at_proof _buf _b_buf _offset _dELTA _lEN _tRAIL _cUR _aT :
  a_N____a_ilen_read_upto8_at_spec _buf _b_buf _offset _dELTA _lEN _tRAIL _cUR _aT.
proof.
have h := KA_N.RW.__a_ilen_read_upto8_at_proof _buf _b_buf _offset _dELTA _lEN _tRAIL _cUR _aT.
have e : equiv [Jslhdsashake256s_safety.M.a_N____a_ilen_read_upto8_at ~ KA_N.RW.MM.__a_ilen_read_upto8_at :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /a_N____a_ilen_read_upto8_at_spec.
rewrite /KA_N.RW.__a_ilen_read_upto8_at_spec in h.
by conseq e h => /> /#.
qed.

lemma a_N____a_ilen_read_upto16_at_proof _buf _b_buf _offset _dELTA _lEN _tRAIL _cUR _aT :
  a_N____a_ilen_read_upto16_at_spec _buf _b_buf _offset _dELTA _lEN _tRAIL _cUR _aT.
proof.
have h := KA_N.RW.__a_ilen_read_upto16_at_proof _buf _b_buf _offset _dELTA _lEN _tRAIL _cUR _aT.
have e : equiv [Jslhdsashake256s_safety.M.a_N____a_ilen_read_upto16_at ~ KA_N.RW.MM.__a_ilen_read_upto16_at :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /a_N____a_ilen_read_upto16_at_spec.
rewrite /KA_N.RW.__a_ilen_read_upto16_at_spec in h.
by conseq e h => /> /#.
qed.

lemma a_N____a_ilen_read_upto32_at_proof _buf _b_buf _offset _dELTA _lEN _tRAIL _cUR _aT :
  a_N____a_ilen_read_upto32_at_spec _buf _b_buf _offset _dELTA _lEN _tRAIL _cUR _aT.
proof.
have h := KA_N.RW.__a_ilen_read_upto32_at_proof _buf _b_buf _offset _dELTA _lEN _tRAIL _cUR _aT.
have e : equiv [Jslhdsashake256s_safety.M.a_N____a_ilen_read_upto32_at ~ KA_N.RW.MM.__a_ilen_read_upto32_at :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /a_N____a_ilen_read_upto32_at_spec.
rewrite /KA_N.RW.__a_ilen_read_upto32_at_spec in h.
by conseq e h => /> /#.
qed.

lemma a_N____a_ilen_read_bcast_upto8_at_proof _buf _b_buf _offset _dELTA _lEN _tRAIL _cUR _aT :
  a_N____a_ilen_read_bcast_upto8_at_spec _buf _b_buf _offset _dELTA _lEN _tRAIL _cUR _aT.
proof.
have h := KA_N.RW.__a_ilen_read_bcast_upto8_at_proof _buf _b_buf _offset _dELTA _lEN _tRAIL _cUR _aT.
have e : equiv [Jslhdsashake256s_safety.M.a_N____a_ilen_read_bcast_upto8_at ~ KA_N.RW.MM.__a_ilen_read_bcast_upto8_at :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /a_N____a_ilen_read_bcast_upto8_at_spec.
rewrite /KA_N.RW.__a_ilen_read_bcast_upto8_at_spec in h.
by conseq e h => /> /#.
qed.

lemma a_N____a_ilen_write_upto8_proof _buf _b_buf _offset _dELTA _lEN _w :
  a_N____a_ilen_write_upto8_spec _buf _b_buf _offset _dELTA _lEN _w.
proof.
have h := KA_N.RW.__a_ilen_write_upto8_proof _buf _b_buf _offset _dELTA _lEN _w.
have e : equiv [Jslhdsashake256s_safety.M.a_N____a_ilen_write_upto8 ~ KA_N.RW.MM.__a_ilen_write_upto8 :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /a_N____a_ilen_write_upto8_spec.
rewrite /KA_N.RW.__a_ilen_write_upto8_spec in h.
by conseq e h => /> /#.
qed.

lemma a_N____a_ilen_write_upto16_proof _buf _b_buf _offset _dELTA _lEN _w :
  a_N____a_ilen_write_upto16_spec _buf _b_buf _offset _dELTA _lEN _w.
proof.
have h := KA_N.RW.__a_ilen_write_upto16_proof _buf _b_buf _offset _dELTA _lEN _w.
have e : equiv [Jslhdsashake256s_safety.M.a_N____a_ilen_write_upto16 ~ KA_N.RW.MM.__a_ilen_write_upto16 :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /a_N____a_ilen_write_upto16_spec.
rewrite /KA_N.RW.__a_ilen_write_upto16_spec in h.
by conseq e h => /> /#.
qed.

lemma a_N____a_ilen_write_upto32_proof _buf _b_buf _offset _dELTA _lEN _w :
  a_N____a_ilen_write_upto32_spec _buf _b_buf _offset _dELTA _lEN _w.
proof.
have h := KA_N.RW.__a_ilen_write_upto32_proof _buf _b_buf _offset _dELTA _lEN _w.
have e : equiv [Jslhdsashake256s_safety.M.a_N____a_ilen_write_upto32 ~ KA_N.RW.MM.__a_ilen_write_upto32 :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /a_N____a_ilen_write_upto32_spec.
rewrite /KA_N.RW.__a_ilen_write_upto32_spec in h.
by conseq e h => /> /#.
qed.

(* ---- fips202/avx2/common/keccak1600_fixedsizes_ASIZE.jinc (namespace A_1) ---- *)

lemma a_N____addstate_avx2_proof _st _b_st _aT _buf _b_buf _offset __LEN __TRAILB :
  a_N____addstate_avx2_spec _st _b_st _aT _buf _b_buf _offset __LEN __TRAILB.
proof.
have h := KA_N.__addstate_avx2_proof _st _b_st _aT _buf _b_buf _offset __LEN __TRAILB.
have e : equiv [Jslhdsashake256s_safety.M.a_N____addstate_avx2 ~ KA_N.MM.__addstate_avx2 :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /a_N____addstate_avx2_spec.
rewrite /KA_N.__addstate_avx2_spec in h.
by conseq e h => /> /#.
qed.

lemma a_N____absorb_avx2_proof _st _b_st _aT _buf _b_buf __TRAILB __RATE8 :
  a_N____absorb_avx2_spec _st _b_st _aT _buf _b_buf __TRAILB __RATE8.
proof.
have h := KA_N.__absorb_avx2_proof _st _b_st _aT _buf _b_buf __TRAILB __RATE8.
have e : equiv [Jslhdsashake256s_safety.M.a_N____absorb_avx2 ~ KA_N.MM.__absorb_avx2 :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /a_N____absorb_avx2_spec.
rewrite /KA_N.__absorb_avx2_spec in h.
by conseq e h => /> /#.
qed.

lemma a_N____dumpstate_avx2_proof _buf _b_buf _offset __LEN _st _b_st :
  a_N____dumpstate_avx2_spec _buf _b_buf _offset __LEN _st _b_st.
proof.
have h := KA_N.__dumpstate_avx2_proof _buf _b_buf _offset __LEN _st _b_st.
have e : equiv [Jslhdsashake256s_safety.M.a_N____dumpstate_avx2 ~ KA_N.MM.__dumpstate_avx2 :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /a_N____dumpstate_avx2_spec.
rewrite /KA_N.__dumpstate_avx2_spec in h.
by conseq e h => /> /#.
qed.

lemma a_N____squeeze_avx2_proof _st _b_st _buf _b_buf __RATE8 :
  a_N____squeeze_avx2_spec _st _b_st _buf _b_buf __RATE8.
proof.
have h := KA_N.__squeeze_avx2_proof _st _b_st _buf _b_buf __RATE8.
have e : equiv [Jslhdsashake256s_safety.M.a_N____squeeze_avx2 ~ KA_N.MM.__squeeze_avx2 :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /a_N____squeeze_avx2_spec.
rewrite /KA_N.__squeeze_avx2_spec in h.
by conseq e h => /> /#.
qed.

(* ---- fips202/common/subreadwrite_ASIZE.jinc (namespace A_1) ---- *)

lemma a_LENN____a_ilen_read_upto8_at_proof _buf _b_buf _offset _dELTA _lEN _tRAIL _cUR _aT :
  a_LENN____a_ilen_read_upto8_at_spec _buf _b_buf _offset _dELTA _lEN _tRAIL _cUR _aT.
proof.
have h := KA_LENN.RW.__a_ilen_read_upto8_at_proof _buf _b_buf _offset _dELTA _lEN _tRAIL _cUR _aT.
have e : equiv [Jslhdsashake256s_safety.M.a_LENN____a_ilen_read_upto8_at ~ KA_LENN.RW.MM.__a_ilen_read_upto8_at :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /a_LENN____a_ilen_read_upto8_at_spec.
rewrite /KA_LENN.RW.__a_ilen_read_upto8_at_spec in h.
by conseq e h => /> /#.
qed.

lemma a_LENN____a_ilen_read_upto16_at_proof _buf _b_buf _offset _dELTA _lEN _tRAIL _cUR _aT :
  a_LENN____a_ilen_read_upto16_at_spec _buf _b_buf _offset _dELTA _lEN _tRAIL _cUR _aT.
proof.
have h := KA_LENN.RW.__a_ilen_read_upto16_at_proof _buf _b_buf _offset _dELTA _lEN _tRAIL _cUR _aT.
have e : equiv [Jslhdsashake256s_safety.M.a_LENN____a_ilen_read_upto16_at ~ KA_LENN.RW.MM.__a_ilen_read_upto16_at :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /a_LENN____a_ilen_read_upto16_at_spec.
rewrite /KA_LENN.RW.__a_ilen_read_upto16_at_spec in h.
by conseq e h => /> /#.
qed.

lemma a_LENN____a_ilen_read_upto32_at_proof _buf _b_buf _offset _dELTA _lEN _tRAIL _cUR _aT :
  a_LENN____a_ilen_read_upto32_at_spec _buf _b_buf _offset _dELTA _lEN _tRAIL _cUR _aT.
proof.
have h := KA_LENN.RW.__a_ilen_read_upto32_at_proof _buf _b_buf _offset _dELTA _lEN _tRAIL _cUR _aT.
have e : equiv [Jslhdsashake256s_safety.M.a_LENN____a_ilen_read_upto32_at ~ KA_LENN.RW.MM.__a_ilen_read_upto32_at :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /a_LENN____a_ilen_read_upto32_at_spec.
rewrite /KA_LENN.RW.__a_ilen_read_upto32_at_spec in h.
by conseq e h => /> /#.
qed.

lemma a_LENN____a_ilen_read_bcast_upto8_at_proof _buf _b_buf _offset _dELTA _lEN _tRAIL _cUR _aT :
  a_LENN____a_ilen_read_bcast_upto8_at_spec _buf _b_buf _offset _dELTA _lEN _tRAIL _cUR _aT.
proof.
have h := KA_LENN.RW.__a_ilen_read_bcast_upto8_at_proof _buf _b_buf _offset _dELTA _lEN _tRAIL _cUR _aT.
have e : equiv [Jslhdsashake256s_safety.M.a_LENN____a_ilen_read_bcast_upto8_at ~ KA_LENN.RW.MM.__a_ilen_read_bcast_upto8_at :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /a_LENN____a_ilen_read_bcast_upto8_at_spec.
rewrite /KA_LENN.RW.__a_ilen_read_bcast_upto8_at_spec in h.
by conseq e h => /> /#.
qed.

(* ---- fips202/avx2/common/keccak1600_fixedsizes_ASIZE.jinc (namespace A_1) ---- *)

lemma a_LENN____addstate_avx2_proof _st _b_st _aT _buf _b_buf _offset __LEN __TRAILB :
  a_LENN____addstate_avx2_spec _st _b_st _aT _buf _b_buf _offset __LEN __TRAILB.
proof.
have h := KA_LENN.__addstate_avx2_proof _st _b_st _aT _buf _b_buf _offset __LEN __TRAILB.
have e : equiv [Jslhdsashake256s_safety.M.a_LENN____addstate_avx2 ~ KA_LENN.MM.__addstate_avx2 :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /a_LENN____addstate_avx2_spec.
rewrite /KA_LENN.__addstate_avx2_spec in h.
by conseq e h => /> /#.
qed.

lemma a_LENN____absorb_avx2_proof _st _b_st _aT _buf _b_buf __TRAILB __RATE8 :
  a_LENN____absorb_avx2_spec _st _b_st _aT _buf _b_buf __TRAILB __RATE8.
proof.
have h := KA_LENN.__absorb_avx2_proof _st _b_st _aT _buf _b_buf __TRAILB __RATE8.
have e : equiv [Jslhdsashake256s_safety.M.a_LENN____absorb_avx2 ~ KA_LENN.MM.__absorb_avx2 :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /a_LENN____absorb_avx2_spec.
rewrite /KA_LENN.__absorb_avx2_spec in h.
by conseq e h => /> /#.
qed.

(* ---- fips202/common/subreadwrite_ASIZE.jinc (namespace A_1) ---- *)

lemma a_KN____a_ilen_read_upto8_at_proof _buf _b_buf _offset _dELTA _lEN _tRAIL _cUR _aT :
  a_KN____a_ilen_read_upto8_at_spec _buf _b_buf _offset _dELTA _lEN _tRAIL _cUR _aT.
proof.
have h := KA_KN.RW.__a_ilen_read_upto8_at_proof _buf _b_buf _offset _dELTA _lEN _tRAIL _cUR _aT.
have e : equiv [Jslhdsashake256s_safety.M.a_KN____a_ilen_read_upto8_at ~ KA_KN.RW.MM.__a_ilen_read_upto8_at :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /a_KN____a_ilen_read_upto8_at_spec.
rewrite /KA_KN.RW.__a_ilen_read_upto8_at_spec in h.
by conseq e h => /> /#.
qed.

lemma a_KN____a_ilen_read_upto16_at_proof _buf _b_buf _offset _dELTA _lEN _tRAIL _cUR _aT :
  a_KN____a_ilen_read_upto16_at_spec _buf _b_buf _offset _dELTA _lEN _tRAIL _cUR _aT.
proof.
have h := KA_KN.RW.__a_ilen_read_upto16_at_proof _buf _b_buf _offset _dELTA _lEN _tRAIL _cUR _aT.
have e : equiv [Jslhdsashake256s_safety.M.a_KN____a_ilen_read_upto16_at ~ KA_KN.RW.MM.__a_ilen_read_upto16_at :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /a_KN____a_ilen_read_upto16_at_spec.
rewrite /KA_KN.RW.__a_ilen_read_upto16_at_spec in h.
by conseq e h => /> /#.
qed.

lemma a_KN____a_ilen_read_upto32_at_proof _buf _b_buf _offset _dELTA _lEN _tRAIL _cUR _aT :
  a_KN____a_ilen_read_upto32_at_spec _buf _b_buf _offset _dELTA _lEN _tRAIL _cUR _aT.
proof.
have h := KA_KN.RW.__a_ilen_read_upto32_at_proof _buf _b_buf _offset _dELTA _lEN _tRAIL _cUR _aT.
have e : equiv [Jslhdsashake256s_safety.M.a_KN____a_ilen_read_upto32_at ~ KA_KN.RW.MM.__a_ilen_read_upto32_at :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /a_KN____a_ilen_read_upto32_at_spec.
rewrite /KA_KN.RW.__a_ilen_read_upto32_at_spec in h.
by conseq e h => /> /#.
qed.

lemma a_KN____a_ilen_read_bcast_upto8_at_proof _buf _b_buf _offset _dELTA _lEN _tRAIL _cUR _aT :
  a_KN____a_ilen_read_bcast_upto8_at_spec _buf _b_buf _offset _dELTA _lEN _tRAIL _cUR _aT.
proof.
have h := KA_KN.RW.__a_ilen_read_bcast_upto8_at_proof _buf _b_buf _offset _dELTA _lEN _tRAIL _cUR _aT.
have e : equiv [Jslhdsashake256s_safety.M.a_KN____a_ilen_read_bcast_upto8_at ~ KA_KN.RW.MM.__a_ilen_read_bcast_upto8_at :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /a_KN____a_ilen_read_bcast_upto8_at_spec.
rewrite /KA_KN.RW.__a_ilen_read_bcast_upto8_at_spec in h.
by conseq e h => /> /#.
qed.

(* ---- fips202/avx2/common/keccak1600_fixedsizes_ASIZE.jinc (namespace A_1) ---- *)

lemma a_KN____addstate_avx2_proof _st _b_st _aT _buf _b_buf _offset __LEN __TRAILB :
  a_KN____addstate_avx2_spec _st _b_st _aT _buf _b_buf _offset __LEN __TRAILB.
proof.
have h := KA_KN.__addstate_avx2_proof _st _b_st _aT _buf _b_buf _offset __LEN __TRAILB.
have e : equiv [Jslhdsashake256s_safety.M.a_KN____addstate_avx2 ~ KA_KN.MM.__addstate_avx2 :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /a_KN____addstate_avx2_spec.
rewrite /KA_KN.__addstate_avx2_spec in h.
by conseq e h => /> /#.
qed.

lemma a_KN____absorb_avx2_proof _st _b_st _aT _buf _b_buf __TRAILB __RATE8 :
  a_KN____absorb_avx2_spec _st _b_st _aT _buf _b_buf __TRAILB __RATE8.
proof.
have h := KA_KN.__absorb_avx2_proof _st _b_st _aT _buf _b_buf __TRAILB __RATE8.
have e : equiv [Jslhdsashake256s_safety.M.a_KN____absorb_avx2 ~ KA_KN.MM.__absorb_avx2 :
  ={arg, Glob.mem, Glob.mem_v} ==> ={res}] by sim.
rewrite /a_KN____absorb_avx2_spec.
rewrite /KA_KN.__absorb_avx2_spec in h.
by conseq e h => /> /#.
qed.

(* ---- slhdsa/avx2/sct/common/hash/hash_shake256.jinc ---- *)

lemma __shake256_consider_permute_proof _state _b_state _offset :
  __shake256_consider_permute_spec _state _b_state _offset.
proof.
admit.
qed.

lemma h_msg_proof _out _b_out _r _b_r _pkseed _b_pkseed _pkroot _b_pkroot _ctx_ptr _ctx_len _msg_ptr _msg_len :
  h_msg_spec _out _b_out _r _b_r _pkseed _b_pkseed _pkroot _b_pkroot _ctx_ptr _ctx_len _msg_ptr _msg_len.
proof.
admit.
qed.

lemma __H_msg_proof _out _b_out _r _b_r _pkseed _b_pkseed _pkroot _b_pkroot _ctx_ptr _ctx_len _msg_ptr _msg_len :
  __H_msg_spec _out _b_out _r _b_r _pkseed _b_pkseed _pkroot _b_pkroot _ctx_ptr _ctx_len _msg_ptr _msg_len.
proof.
admit.
qed.

lemma pRF_msg_proof _out _b_out _skprf _b_skprf _optrand _b_optrand _ctx_ptr _ctx_len _msg_ptr _msg_len :
  pRF_msg_spec _out _b_out _skprf _b_skprf _optrand _b_optrand _ctx_ptr _ctx_len _msg_ptr _msg_len.
proof.
admit.
qed.

lemma __PRF_msg_proof _out _b_out _skprf _b_skprf _optrand _b_optrand _ctx_ptr _ctx_len _msg_ptr _msg_len :
  __PRF_msg_spec _out _b_out _skprf _b_skprf _optrand _b_optrand _ctx_ptr _ctx_len _msg_ptr _msg_len.
proof.
admit.
qed.

lemma pRF_proof _out _b_out _pkseed _b_pkseed _skseed _b_skseed _adrs _b_adrs :
  pRF_spec _out _b_out _pkseed _b_pkseed _skseed _b_skseed _adrs _b_adrs.
proof.
admit.
qed.

lemma __PRF_proof _out _b_out _pkseed _b_pkseed _skseed _b_skseed _adrs _b_adrs :
  __PRF_spec _out _b_out _pkseed _b_pkseed _skseed _b_skseed _adrs _b_adrs.
proof.
admit.
qed.

lemma f_proof _out _b_out _pkseed _b_pkseed _adrs _b_adrs :
  f_spec _out _b_out _pkseed _b_pkseed _adrs _b_adrs.
proof.
admit.
qed.

lemma __F_proof _out _b_out _pkseed _b_pkseed _adrs _b_adrs :
  __F_spec _out _b_out _pkseed _b_pkseed _adrs _b_adrs.
proof.
admit.
qed.

lemma h_proof _out _b_out _pkseed _b_pkseed _adrs _b_adrs _in1 _b_in1 _in2 _b_in2 :
  h_spec _out _b_out _pkseed _b_pkseed _adrs _b_adrs _in1 _b_in1 _in2 _b_in2.
proof.
admit.
qed.

lemma __H_proof _out _b_out _pkseed _b_pkseed _adrs _b_adrs _in1 _b_in1 _in2 _b_in2 :
  __H_spec _out _b_out _pkseed _b_pkseed _adrs _b_adrs _in1 _b_in1 _in2 _b_in2.
proof.
admit.
qed.

lemma t_len_proof _out _b_out _pkseed _b_pkseed _adrs _b_adrs _chains _b_chains :
  t_len_spec _out _b_out _pkseed _b_pkseed _adrs _b_adrs _chains _b_chains.
proof.
admit.
qed.

lemma __T_len_proof _out _b_out _pkseed _b_pkseed _adrs _b_adrs _chains _b_chains :
  __T_len_spec _out _b_out _pkseed _b_pkseed _adrs _b_adrs _chains _b_chains.
proof.
admit.
qed.

lemma t_k_proof _out _b_out _pkseed _b_pkseed _adrs _b_adrs _roots _b_roots :
  t_k_spec _out _b_out _pkseed _b_pkseed _adrs _b_adrs _roots _b_roots.
proof.
admit.
qed.

lemma __T_k_proof _out _b_out _pkseed _b_pkseed _adrs _b_adrs _roots _b_roots :
  __T_k_spec _out _b_out _pkseed _b_pkseed _adrs _b_adrs _roots _b_roots.
proof.
admit.
qed.

(* ---- slhdsa/avx2/sct/common/stdlib/memcpy/memcpy.jinc ---- *)

lemma __copy_nbytes_proof _out _b_out _in _b_in :
  __copy_nbytes_spec _out _b_out _in _b_in.
proof.
admit.
qed.

(* ---- slhdsa/avx2/sct/common/stdlib/memcmp/memcmp.jinc ---- *)

lemma __memcmp_proof _a _b_a _b _b_b :
  __memcmp_spec _a _b_a _b _b_b.
proof.
admit.
qed.

(* ---- slhdsa/avx2/sct/common/misc/baseb.jinc (namespace baseb_wots_m) ---- *)

lemma baseb_wots_m____base_b_proof _baseb _b_baseb _input _b_input :
  baseb_wots_m____base_b_spec _baseb _b_baseb _input _b_input.
proof.
admit.
qed.

(* ---- slhdsa/avx2/sct/common/misc/baseb.jinc (namespace baseb_wots_c) ---- *)

lemma baseb_wots_c____base_b_proof _baseb _b_baseb _input _b_input :
  baseb_wots_c____base_b_spec _baseb _b_baseb _input _b_input.
proof.
admit.
qed.

(* ---- slhdsa/avx2/sct/common/wots/wots_shake.jinc ---- *)

lemma __csum_proof _msg _b_msg :
  __csum_spec _msg _b_msg.
proof.
admit.
qed.

lemma __chain_lengths_proof _lengths _b_lengths _msg _b_msg :
  __chain_lengths_spec _lengths _b_lengths _msg _b_msg.
proof.
admit.
qed.

lemma wots_chains_x4_proof _chains _b_chains _pkseed _b_pkseed _adrs _b_adrs :
  wots_chains_x4_spec _chains _b_chains _pkseed _b_pkseed _adrs _b_adrs.
proof.
admit.
qed.

lemma __wots_chains_x4_proof _chains _b_chains _pkseed _b_pkseed _adrs _b_adrs :
  __wots_chains_x4_spec _chains _b_chains _pkseed _b_pkseed _adrs _b_adrs.
proof.
admit.
qed.

lemma wots_chains_refill_x4_proof _chains _b_chains _start _b_start _stop _b_stop _pkseed _b_pkseed _adrs _b_adrs :
  wots_chains_refill_x4_spec _chains _b_chains _start _b_start _stop _b_stop _pkseed _b_pkseed _adrs _b_adrs.
proof.
admit.
qed.

lemma __wots_chains_refill_x4_proof _chains _b_chains _start _b_start _stop _b_stop _pkseed _b_pkseed _adrs _b_adrs :
  __wots_chains_refill_x4_spec _chains _b_chains _start _b_start _stop _b_stop _pkseed _b_pkseed _adrs _b_adrs.
proof.
admit.
qed.

lemma wots_sk_x4_proof _chains _b_chains _skseed _b_skseed _pkseed _b_pkseed _skadrs _b_skadrs :
  wots_sk_x4_spec _chains _b_chains _skseed _b_skseed _pkseed _b_pkseed _skadrs _b_skadrs.
proof.
admit.
qed.

lemma __wots_sk_x4_proof _chains _b_chains _skseed _b_skseed _pkseed _b_pkseed _skadrs _b_skadrs :
  __wots_sk_x4_spec _chains _b_chains _skseed _b_skseed _pkseed _b_pkseed _skadrs _b_skadrs.
proof.
admit.
qed.

lemma wots_leaves_x4_proof _leaves _b_leaves _skseed _b_skseed _pkseed _b_pkseed _adrs _b_adrs _idx :
  wots_leaves_x4_spec _leaves _b_leaves _skseed _b_skseed _pkseed _b_pkseed _adrs _b_adrs _idx.
proof.
admit.
qed.

lemma __wots_leaves_x4_proof _leaves _b_leaves _skseed _b_skseed _pkseed _b_pkseed _adrs _b_adrs _idx :
  __wots_leaves_x4_spec _leaves _b_leaves _skseed _b_skseed _pkseed _b_pkseed _adrs _b_adrs _idx.
proof.
admit.
qed.

lemma wots_pkgen_proof _pk _b_pk _skseed _b_skseed _pkseed _b_pkseed _adrs _b_adrs :
  wots_pkgen_spec _pk _b_pk _skseed _b_skseed _pkseed _b_pkseed _adrs _b_adrs.
proof.
admit.
qed.

lemma __wots_pkgen_proof _pk _b_pk _skseed _b_skseed _pkseed _b_pkseed _adrs _b_adrs :
  __wots_pkgen_spec _pk _b_pk _skseed _b_skseed _pkseed _b_pkseed _adrs _b_adrs.
proof.
admit.
qed.

lemma wots_sign_proof _sig_wots _b_sig_wots _m _b_m _skseed _b_skseed _pkseed _b_pkseed _adrs _b_adrs :
  wots_sign_spec _sig_wots _b_sig_wots _m _b_m _skseed _b_skseed _pkseed _b_pkseed _adrs _b_adrs.
proof.
admit.
qed.

lemma __wots_sign_proof _sig_wots _b_sig_wots _m _b_m _skseed _b_skseed _pkseed _b_pkseed _adrs _b_adrs :
  __wots_sign_spec _sig_wots _b_sig_wots _m _b_m _skseed _b_skseed _pkseed _b_pkseed _adrs _b_adrs.
proof.
admit.
qed.

lemma wots_pkfromsig_proof _pk_wots _b_pk_wots _sig_wots _b_sig_wots _m _b_m _pkseed _b_pkseed _adrs _b_adrs :
  wots_pkfromsig_spec _pk_wots _b_pk_wots _sig_wots _b_sig_wots _m _b_m _pkseed _b_pkseed _adrs _b_adrs.
proof.
admit.
qed.

lemma __wots_pkfromsig_proof _pk_wots _b_pk_wots _sig_wots _b_sig_wots _m _b_m _pkseed _b_pkseed _adrs _b_adrs :
  __wots_pkfromsig_spec _pk_wots _b_pk_wots _sig_wots _b_sig_wots _m _b_m _pkseed _b_pkseed _adrs _b_adrs.
proof.
admit.
qed.

(* ---- slhdsa/avx2/sct/common/xmss/xmss_shake.jinc ---- *)

lemma __tree_label_proof _i _z :
  __tree_label_spec _i _z.
proof.
admit.
qed.

lemma xmss_node_proof _root _b_root _skseed _b_skseed _i _z _pkseed _b_pkseed _adrs _b_adrs :
  xmss_node_spec _root _b_root _skseed _b_skseed _i _z _pkseed _b_pkseed _adrs _b_adrs.
proof.
admit.
qed.

lemma __xmss_node_proof _root _b_root _skseed _b_skseed _i _z _pkseed _b_pkseed _adrs _b_adrs :
  __xmss_node_spec _root _b_root _skseed _b_skseed _i _z _pkseed _b_pkseed _adrs _b_adrs.
proof.
admit.
qed.

lemma xmss_sign_proof _sig_xmss _b_sig_xmss _m _b_m _skseed _b_skseed _idx _pkseed _b_pkseed _adrs _b_adrs :
  xmss_sign_spec _sig_xmss _b_sig_xmss _m _b_m _skseed _b_skseed _idx _pkseed _b_pkseed _adrs _b_adrs.
proof.
admit.
qed.

lemma __xmss_sign_proof _sig_xmss _b_sig_xmss _m _b_m _skseed _b_skseed _idx _pkseed _b_pkseed _adrs _b_adrs :
  __xmss_sign_spec _sig_xmss _b_sig_xmss _m _b_m _skseed _b_skseed _idx _pkseed _b_pkseed _adrs _b_adrs.
proof.
admit.
qed.

lemma xmss_pkfromsig_proof _pk_xmss _b_pk_xmss _idx _sig_xmss _b_sig_xmss _m _b_m _pkseed _b_pkseed _adrs _b_adrs :
  xmss_pkfromsig_spec _pk_xmss _b_pk_xmss _idx _sig_xmss _b_sig_xmss _m _b_m _pkseed _b_pkseed _adrs _b_adrs.
proof.
admit.
qed.

lemma __xmss_pkfromsig_proof _pk_xmss _b_pk_xmss _idx _sig_xmss _b_sig_xmss _m _b_m _pkseed _b_pkseed _adrs _b_adrs :
  __xmss_pkfromsig_spec _pk_xmss _b_pk_xmss _idx _sig_xmss _b_sig_xmss _m _b_m _pkseed _b_pkseed _adrs _b_adrs.
proof.
admit.
qed.

(* ---- slhdsa/avx2/sct/common/ht/ht_shake.jinc ---- *)

lemma __ht_update_idx_proof _idx_leaf _idx_tree _b_idx_tree :
  __ht_update_idx_spec _idx_leaf _idx_tree _b_idx_tree.
proof.
admit.
qed.

lemma ht_sign_proof _sig_ht _b_sig_ht _pk_fors _b_pk_fors _skseed _b_skseed _pkseed _b_pkseed _tree _b_tree _leaf :
  ht_sign_spec _sig_ht _b_sig_ht _pk_fors _b_pk_fors _skseed _b_skseed _pkseed _b_pkseed _tree _b_tree _leaf.
proof.
admit.
qed.

lemma __ht_sign_proof _sig_ht _b_sig_ht _pk_fors _b_pk_fors _skseed _b_skseed _pkseed _b_pkseed _tree _b_tree _leaf :
  __ht_sign_spec _sig_ht _b_sig_ht _pk_fors _b_pk_fors _skseed _b_skseed _pkseed _b_pkseed _tree _b_tree _leaf.
proof.
admit.
qed.

lemma ht_verify_proof _pk_fors _b_pk_fors _sig_ht _b_sig_ht _pkseed _b_pkseed _tree _b_tree _leaf _pkroot _b_pkroot :
  ht_verify_spec _pk_fors _b_pk_fors _sig_ht _b_sig_ht _pkseed _b_pkseed _tree _b_tree _leaf _pkroot _b_pkroot.
proof.
admit.
qed.

lemma __ht_verify_proof _pk_fors _b_pk_fors _sig_ht _b_sig_ht _pkseed _b_pkseed _tree _b_tree _leaf _pkroot _b_pkroot :
  __ht_verify_spec _pk_fors _b_pk_fors _sig_ht _b_sig_ht _pkseed _b_pkseed _tree _b_tree _leaf _pkroot _b_pkroot.
proof.
admit.
qed.

(* ---- slhdsa/avx2/sct/common/misc/baseb.jinc (namespace baseb_fors) ---- *)

lemma baseb_fors____base_b_proof _baseb _b_baseb _input _b_input :
  baseb_fors____base_b_spec _baseb _b_baseb _input _b_input.
proof.
admit.
qed.

(* ---- slhdsa/avx2/sct/common/fors/fors_shake.jinc ---- *)

lemma __forest_label_proof _i _z :
  __forest_label_spec _i _z.
proof.
admit.
qed.

lemma fors_skgen_proof _sk _b_sk _skseed _b_skseed _pkseed _b_pkseed _adrs _b_adrs _idx :
  fors_skgen_spec _sk _b_sk _skseed _b_skseed _pkseed _b_pkseed _adrs _b_adrs _idx.
proof.
admit.
qed.

lemma __fors_skgen_proof _sk _b_sk _skseed _b_skseed _pkseed _b_pkseed _adrs _b_adrs _idx :
  __fors_skgen_spec _sk _b_sk _skseed _b_skseed _pkseed _b_pkseed _adrs _b_adrs _idx.
proof.
admit.
qed.

lemma fors_leaves_x4_proof _leaves _b_leaves _skseed _b_skseed _pkseed _b_pkseed _adrs _b_adrs _idx :
  fors_leaves_x4_spec _leaves _b_leaves _skseed _b_skseed _pkseed _b_pkseed _adrs _b_adrs _idx.
proof.
admit.
qed.

lemma __fors_leaves_x4_proof _leaves _b_leaves _skseed _b_skseed _pkseed _b_pkseed _adrs _b_adrs _idx :
  __fors_leaves_x4_spec _leaves _b_leaves _skseed _b_skseed _pkseed _b_pkseed _adrs _b_adrs _idx.
proof.
admit.
qed.

lemma fors_node_proof _root _b_root _skseed _b_skseed _i _z _pkseed _b_pkseed _adrs _b_adrs :
  fors_node_spec _root _b_root _skseed _b_skseed _i _z _pkseed _b_pkseed _adrs _b_adrs.
proof.
admit.
qed.

lemma __fors_node_proof _root _b_root _skseed _b_skseed _i _z _pkseed _b_pkseed _adrs _b_adrs :
  __fors_node_spec _root _b_root _skseed _b_skseed _i _z _pkseed _b_pkseed _adrs _b_adrs.
proof.
admit.
qed.

lemma fors_sign_proof _sig_fors _b_sig_fors _md _b_md _skseed _b_skseed _pkseed _b_pkseed _adrs _b_adrs :
  fors_sign_spec _sig_fors _b_sig_fors _md _b_md _skseed _b_skseed _pkseed _b_pkseed _adrs _b_adrs.
proof.
admit.
qed.

lemma __fors_sign_proof _sig_fors _b_sig_fors _md _b_md _skseed _b_skseed _pkseed _b_pkseed _adrs _b_adrs :
  __fors_sign_spec _sig_fors _b_sig_fors _md _b_md _skseed _b_skseed _pkseed _b_pkseed _adrs _b_adrs.
proof.
admit.
qed.

lemma fors_pkfromsig_proof _pk_fors _b_pk_fors _sig_fors _b_sig_fors _md _b_md _pkseed _b_pkseed _adrs _b_adrs :
  fors_pkfromsig_spec _pk_fors _b_pk_fors _sig_fors _b_sig_fors _md _b_md _pkseed _b_pkseed _adrs _b_adrs.
proof.
admit.
qed.

lemma __fors_pkfromsig_proof _pk_fors _b_pk_fors _sig_fors _b_sig_fors _md _b_md _pkseed _b_pkseed _adrs _b_adrs :
  __fors_pkfromsig_spec _pk_fors _b_pk_fors _sig_fors _b_sig_fors _md _b_md _pkseed _b_pkseed _adrs _b_adrs.
proof.
admit.
qed.

(* ---- slhdsa/avx2/sct/common/spx/spx_shake.jinc ---- *)

lemma __indices_to_regs_proof _tmp_idx_tree _b_tmp_idx_tree _tmp_idx_leaf _b_tmp_idx_leaf :
  __indices_to_regs_spec _tmp_idx_tree _b_tmp_idx_tree _tmp_idx_leaf _b_tmp_idx_leaf.
proof.
admit.
qed.

lemma slh_keygen_internal__proof _sk _b_sk _pk _b_pk _keyrnd _b_keyrnd :
  slh_keygen_internal__spec _sk _b_sk _pk _b_pk _keyrnd _b_keyrnd.
proof.
admit.
qed.

lemma __slh_keygen_internal_proof _sk _b_sk _pk _b_pk _keyrnd _b_keyrnd :
  __slh_keygen_internal_spec _sk _b_sk _pk _b_pk _keyrnd _b_keyrnd.
proof.
admit.
qed.

lemma slh_sign_internal__proof _sig_slh _b_sig_slh _ctx_ptr _ctx_len _msg_ptr _msg_len _sk _b_sk _addrnd _b_addrnd :
  slh_sign_internal__spec _sig_slh _b_sig_slh _ctx_ptr _ctx_len _msg_ptr _msg_len _sk _b_sk _addrnd _b_addrnd.
proof.
admit.
qed.

lemma __slh_sign_internal_proof _sig_slh _b_sig_slh _ctx_ptr _ctx_len _msg_ptr _msg_len _sk _b_sk _addrnd _b_addrnd :
  __slh_sign_internal_spec _sig_slh _b_sig_slh _ctx_ptr _ctx_len _msg_ptr _msg_len _sk _b_sk _addrnd _b_addrnd.
proof.
admit.
qed.

lemma slh_verify_internal__proof _ctx_ptr _ctx_len _msg_ptr _msg_len _sig_slh _b_sig_slh _pk _b_pk :
  slh_verify_internal__spec _ctx_ptr _ctx_len _msg_ptr _msg_len _sig_slh _b_sig_slh _pk _b_pk.
proof.
admit.
qed.

lemma __slh_verify_internal_proof _ctx_ptr _ctx_len _msg_ptr _msg_len _sig_slh _b_sig_slh _pk _b_pk :
  __slh_verify_internal_spec _ctx_ptr _ctx_len _msg_ptr _msg_len _sig_slh _b_sig_slh _pk _b_pk.
proof.
admit.
qed.

(* ---- slhdsa/avx2/sct/common/slhdsa.jinc ---- *)

lemma __slh_dsa_keygen_proof _verification_key _b_verification_key _signing_key _b_signing_key _randomness _b_randomness :
  __slh_dsa_keygen_spec _verification_key _b_verification_key _signing_key _b_signing_key _randomness _b_randomness.
proof.
admit.
qed.

lemma __slh_dsa_sign_proof _signature _b_signature _signing_key _b_signing_key _context _b_context _message_pointer _message_size _randomness _b_randomness :
  __slh_dsa_sign_spec _signature _b_signature _signing_key _b_signing_key _context _b_context _message_pointer _message_size _randomness _b_randomness.
proof.
admit.
qed.

lemma __slh_dsa_verify_proof _verification_key _b_verification_key _context _b_context _message_pointer _message_size _signature _b_signature :
  __slh_dsa_verify_spec _verification_key _b_verification_key _context _b_context _message_pointer _message_size _signature _b_signature.
proof.
admit.
qed.

(* ---- slhdsa/avx2/sct/shake256s/slhdsa.jazz ---- *)

lemma slh_dsa_shake256s_keygen_proof _verification_key _b_verification_key _signing_key _b_signing_key _randomness _b_randomness :
  slh_dsa_shake256s_keygen_spec _verification_key _b_verification_key _signing_key _b_signing_key _randomness _b_randomness.
proof.
admit.
qed.

lemma slh_dsa_shake256s_sign_proof _signature _b_signature _signing_key _b_signing_key _context _b_context _message_pointer _message_size _randomness _b_randomness :
  slh_dsa_shake256s_sign_spec _signature _b_signature _signing_key _b_signing_key _context _b_context _message_pointer _message_size _randomness _b_randomness.
proof.
admit.
qed.

lemma slh_dsa_shake256s_verify_proof _verification_key _b_verification_key _context _b_context _message_pointer _message_size _signature _b_signature :
  slh_dsa_shake256s_verify_spec _verification_key _b_verification_key _context _b_context _message_pointer _message_size _signature _b_signature.
proof.
admit.
qed.
