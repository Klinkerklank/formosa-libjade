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

(* the flat tree of xmss_node: writes that keep what is initialised *)
clone SubInitKeep as SK16352_32 with theory SB <- SBArray16352_32.
clone SubInitKeep as SK16352_128 with theory SB <- SBArray16352_128.
clone SubInitKeep as SK16352_256 with theory SB <- SBArray16352_256.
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
hint +safety.
rewrite /__adrs_to_bytes_spec.
proc.
unroll for ^while.
by auto.
qed.

lemma __adrs_init_proof _adrs _b_adrs :
  __adrs_init_spec _adrs _b_adrs.
proof.
hint +safety.
rewrite /__adrs_init_spec.
proc.
unroll for ^while.
by auto.
qed.

lemma __adrs_clone_proof _adrs_new _b_adrs_new _adrs _b_adrs :
  __adrs_clone_spec _adrs_new _b_adrs_new _adrs _b_adrs.
proof.
hint +safety.
rewrite /__adrs_clone_spec.
proc.
unroll for ^while.
by auto.
qed.

lemma __adrs_set_layer_addr_proof _adrs _b_adrs _layer :
  __adrs_set_layer_addr_spec _adrs _b_adrs _layer.
proof.
hint +safety.
rewrite /__adrs_set_layer_addr_spec.
proc.
by auto.
qed.

lemma __adrs_set_tree_addr_proof _adrs _b_adrs _tree _b_tree :
  __adrs_set_tree_addr_spec _adrs _b_adrs _tree _b_tree.
proof.
hint +safety.
rewrite /__adrs_set_tree_addr_spec.
proc.
unroll for ^while.
by auto.
qed.

lemma __adrs_set_type_and_clear_proof _adrs _b_adrs _t :
  __adrs_set_type_and_clear_spec _adrs _b_adrs _t.
proof.
hint +safety.
rewrite /__adrs_set_type_and_clear_spec.
proc.
unroll for ^while.
by auto.
qed.

lemma __adrs_set_key_pair_addr_proof _adrs _b_adrs _keypair :
  __adrs_set_key_pair_addr_spec _adrs _b_adrs _keypair.
proof.
hint +safety.
rewrite /__adrs_set_key_pair_addr_spec.
proc.
by auto.
qed.

lemma __adrs_set_tree_height_proof _adrs _b_adrs _height :
  __adrs_set_tree_height_spec _adrs _b_adrs _height.
proof.
hint +safety.
rewrite /__adrs_set_tree_height_spec.
proc.
by auto.
qed.

lemma __adrs_set_tree_index_proof _adrs _b_adrs _treeindex :
  __adrs_set_tree_index_spec _adrs _b_adrs _treeindex.
proof.
hint +safety.
rewrite /__adrs_set_tree_index_spec.
proc.
by auto.
qed.

lemma __adrs_get_key_pair_addr_proof _adrs _b_adrs :
  __adrs_get_key_pair_addr_spec _adrs _b_adrs.
proof.
hint +safety.
rewrite /__adrs_get_key_pair_addr_spec.
proc.
by auto.
qed.

lemma __adrs_get_tree_index_proof _adrs _b_adrs :
  __adrs_get_tree_index_spec _adrs _b_adrs.
proof.
hint +safety.
rewrite /__adrs_get_tree_index_spec.
proc.
by auto.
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
hint +safety.
rewrite /thash_x4_n____thash_x4_spec.
proc.
do 8!(unroll for ^while).
wp.
ecall (_keccakf1600_avx2x4_proof param b_param).
by auto.
qed.

lemma thash_x4_n__thash_x4_proof _out _b_out _in _b_in _pkseed _b_pkseed _adrs _b_adrs _w67 _b_w67 :
  thash_x4_n__thash_x4_spec _out _b_out _in _b_in _pkseed _b_pkseed _adrs _b_adrs _w67 _b_w67.
proof.
hint +safety.
rewrite /thash_x4_n__thash_x4_spec.
proc.
wp.
ecall (thash_x4_n____thash_x4_proof param_3 b_param param_2 (BArray128.init_arr (W8.of_int 255)) param_1 (BArray32.init_arr (W8.of_int 255)) param_0 (BArray32.init_arr (W8.of_int 255)) param (BArray32.init_arr (W8.of_int 255))).
by auto.
qed.

lemma thash_x4_n__thash_x4_io_proof _io _b_io _pkseed _b_pkseed _adrs _b_adrs _w67 _b_w67 :
  thash_x4_n__thash_x4_io_spec _io _b_io _pkseed _b_pkseed _adrs _b_adrs _w67 _b_w67.
proof.
hint +safety.
rewrite /thash_x4_n__thash_x4_io_spec.
proc.
wp.
ecall (thash_x4_n____thash_x4_proof param_3 b_param param_2 (BArray128.init_arr (W8.of_int 255)) param_1 (BArray32.init_arr (W8.of_int 255)) param_0 (BArray32.init_arr (W8.of_int 255)) param (BArray32.init_arr (W8.of_int 255))).
by auto.
qed.

(* ---- slhdsa/avx2/sct/common/hash/shake256_x4/thash_x4.jinc (namespace thash_x4_n_kp) ---- *)

lemma thash_x4_n_kp____thash_x4_proof _out _b_out _in _b_in _pkseed _b_pkseed _adrs _b_adrs _w67 _b_w67 :
  thash_x4_n_kp____thash_x4_spec _out _b_out _in _b_in _pkseed _b_pkseed _adrs _b_adrs _w67 _b_w67.
proof.
hint +safety.
rewrite /thash_x4_n_kp____thash_x4_spec.
proc.
do 8!(unroll for ^while).
wp.
ecall (_keccakf1600_avx2x4_proof param b_param).
by auto.
qed.

lemma thash_x4_n_kp__thash_x4_proof _out _b_out _in _b_in _pkseed _b_pkseed _adrs _b_adrs _w67 _b_w67 :
  thash_x4_n_kp__thash_x4_spec _out _b_out _in _b_in _pkseed _b_pkseed _adrs _b_adrs _w67 _b_w67.
proof.
hint +safety.
rewrite /thash_x4_n_kp__thash_x4_spec.
proc.
wp.
ecall (thash_x4_n_kp____thash_x4_proof param_3 b_param param_2 (BArray128.init_arr (W8.of_int 255)) param_1 (BArray32.init_arr (W8.of_int 255)) param_0 (BArray32.init_arr (W8.of_int 255)) param (BArray48.init_arr (W8.of_int 255))).
by auto.
qed.

(* ---- slhdsa/avx2/sct/common/hash/shake256_x4/thash_x4.jinc (namespace thash_x4_2n) ---- *)

lemma thash_x4_2n____thash_x4_proof _out _b_out _in _b_in _pkseed _b_pkseed _adrs _b_adrs _w67 _b_w67 :
  thash_x4_2n____thash_x4_spec _out _b_out _in _b_in _pkseed _b_pkseed _adrs _b_adrs _w67 _b_w67.
proof.
hint +safety.
rewrite /thash_x4_2n____thash_x4_spec.
proc.
do 8!(unroll for ^while).
wp.
ecall (_keccakf1600_avx2x4_proof param b_param).
by auto.
qed.

lemma thash_x4_2n__thash_x4_proof _out _b_out _in _b_in _pkseed _b_pkseed _adrs _b_adrs _w67 _b_w67 :
  thash_x4_2n__thash_x4_spec _out _b_out _in _b_in _pkseed _b_pkseed _adrs _b_adrs _w67 _b_w67.
proof.
hint +safety.
rewrite /thash_x4_2n__thash_x4_spec.
proc.
wp.
ecall (thash_x4_2n____thash_x4_proof param_3 b_param param_2 (BArray256.init_arr (W8.of_int 255)) param_1 (BArray32.init_arr (W8.of_int 255)) param_0 (BArray32.init_arr (W8.of_int 255)) param (BArray32.init_arr (W8.of_int 255))).
by auto.
qed.

(* ---- slhdsa/avx2/sct/common/hash/shake256_x4/tlen_x4.jinc ---- *)

lemma t_len_x4_proof _out _b_out _in _b_in _pkseed _b_pkseed _adrs _b_adrs _kp _b_kp :
  t_len_x4_spec _out _b_out _in _b_in _pkseed _b_pkseed _adrs _b_adrs _kp _b_kp.
proof.
hint +safety.
rewrite /t_len_x4_spec.
proc.

(* the four outputs, 32 bytes per lane *)
while (0 <= l <= 4 /\ is_init b_out 0 (32 * l) /\ valid trace_t_len_x4).
- wp.
  while (0 <= k <= 4 /\ 0 <= l < 4 /\ is_init b_out 0 (32 * l + 8 * k)
         /\ valid trace_t_len_x4).
  + auto => &hr [[hk [hl [ho hv]]] hlt] /=.
    rewrite hv /=.
    split.
    - by smt().
    split.
    - by smt().
    split.
    - apply BI128.is_init_set64d_grow.
      - by smt().
      by smt().
    by smt().
  by auto => /#.
wp.
ecall (_keccakf1600_avx2x4_proof param_1 (BArray800.init_arr (W8.of_int 255))).
wp.

(* the padding and the last block: bounds only *)
while (0 <= l <= 4 /\ valid trace_t_len_x4).
- by auto => /#.
wp.
while (0 <= k <= 4 /\ valid trace_t_len_x4).
- wp.
  while (0 <= l <= 4 /\ 0 <= k < 4 /\ valid trace_t_len_x4).
  + by auto => /#.
  by auto => /#.
wp.

(* the fifteen full blocks: block blk starts at byte 72 + 136 blk of each
   lane's 2144 input bytes *)
while (to_uint blk <= 15 /\ to_uint off = 72 + 136 * to_uint blk
       /\ valid trace_t_len_x4).
- wp.
  ecall (_keccakf1600_avx2x4_proof param_0 (BArray800.init_arr (W8.of_int 255))).
  wp.
  while (0 <= k <= 17 /\ to_uint blk < 15 /\ to_uint off = 72 + 136 * to_uint blk
         /\ valid trace_t_len_x4).
  + wp.
    while (0 <= l <= 4 /\ 0 <= k < 17 /\ to_uint blk < 15
           /\ to_uint off = 72 + 136 * to_uint blk
           /\ valid trace_t_len_x4).
    * auto => &hr [[hl [hk [hb [ho hv]]]] hlt] /=.
      have h1 : to_uint (W64.of_int (l{hr} * 2144) + off{hr}) = l{hr} * 2144 + to_uint off{hr}.
      - rewrite W64.to_uintD_small W64.of_uintK /ptr_modulus /=.
        - by smt().
        by smt().
      have hoff : to_uint (W64.of_int (l{hr} * 2144) + off{hr} + W64.of_int (8 * k{hr}))
                  = l{hr} * 2144 + to_uint off{hr} + 8 * k{hr}.
      - rewrite W64.to_uintD_small h1 W64.of_uintK /ptr_modulus /=.
        - by smt().
        by smt().
      rewrite hoff hv /=.
      by smt(W64.to_uint_cmp).
    by auto => /#.
  auto => &hr [[hb [ho hv]] hlt] /=.
  move: hlt.
  rewrite W64.ultE /= => hlt.
  rewrite hv /=.
  split.
  - by smt().
  move=> k0 t0 hexit [_ [_ [_ hv0]]] r [hr2 hvr].
  rewrite hv0 hvr hr2 /=.
  rewrite W64.to_uintD_small /=.
  - by smt().
  rewrite W64.to_uintD_small /=.
  - by smt().
  by smt().
wp.
ecall (_keccakf1600_avx2x4_proof param b_param).
wp.

(* the state is fully initialised by the zeroing loop; the writes of the
   seed, the address, the key pair and the first input bytes keep it so *)
while (0 <= k <= 9 /\ is_init b_st 0 800 /\ valid trace_t_len_x4).
- wp.
  while (0 <= l <= 4 /\ 0 <= k < 9 /\ is_init b_st 0 800 /\ valid trace_t_len_x4).
  + auto => &hr [[hl [hk [hs hv]]] hlt] /=.
    rewrite hv BI800.is_init_set64d_mono 1:// /=.
    by smt().
  by auto => /#.
wp.
while (0 <= l <= 4 /\ is_init b_st 0 800 /\ valid trace_t_len_x4).
- auto => &hr [[hl [hs hv]] hlt] /=.
  rewrite hv BI800.is_init_set32d_mono 1:// /=.
  by smt().
wp.
while (0 <= k <= 4 /\ is_init b_st 0 800 /\ valid trace_t_len_x4).
- wp.
  while (0 <= l <= 4 /\ 0 <= k < 4 /\ is_init b_st 0 800 /\ valid trace_t_len_x4).
  + auto => &hr [[hl [hk [hs hv]]] hlt] /=.
    rewrite hv !BI800.is_init_set32d_mono 1:// /=.
    by smt().
  by auto => /#.
wp.
while (0 <= k <= 4 /\ is_init b_st 0 800 /\ valid trace_t_len_x4).
- wp.
  while (0 <= l <= 4 /\ 0 <= k < 4 /\ is_init b_st 0 800 /\ valid trace_t_len_x4).
  + auto => &hr [[hl [hk [hs hv]]] hlt] /=.
    rewrite hv BI800.is_init_set64d_mono 1:// /=.
    by smt().
  by auto => /#.
wp.
while (0 <= k <= 25 /\ is_init b_st 0 (32 * k) /\ valid trace_t_len_x4).
- auto => &hr [[hk [hs hv]] hlt] /=.
  rewrite hv /=.
  split.
  - by smt().
  split.
  - apply BI800.is_init_set256d_grow.
    - by smt().
    by smt().
  by smt().

(* the loops chain up *)
auto => &hr [[e1 [_ [e3 [_ [e5 [_ [e7 _]]]]]]] [[[hin hpk] had] hkp]] /=.
rewrite -e1 -e3 -e5 -e7 hin hpk had hkp /=.
move=> s0 k0 t0 hexit [hk0 [hs0 hv0]].
have hk25 : k0 = 25.
- by smt().
move: hs0.
rewrite hk25 /= => hs0.
rewrite hs0 hv0 /=.
move=> s1 k1 t1 _ [_ [hs1 hv1]].
rewrite hs1 hv1 /=.
move=> s2 k2 t2 _ [_ [hs2 hv2]].
rewrite hs2 hv2 /=.
move=> s3 l0 t3 _ [_ [hs3 hv3]].
rewrite hs3 hv3 /=.
move=> s4 k3 t4 _ [_ [hs4 hv4]].
rewrite hs4 /=.
move=> r0 [hr0 hvr0].
rewrite hv4 hvr0 hr0 /=.
move=> b0 o0 t5 _ [_ [_ hv5]].
rewrite hv5 /=.
move=> k4 t6 _ [_ hv6].
rewrite hv6 /=.
move=> l1 t7 _ [_ hv7] r1 [hr1 hvr1].
rewrite hv7 hvr1 hr1 /=.
move=> bo0 l2 t8 hexit2 [hl2 [ho2 hv8]].
rewrite hv8 /=.
move: ho2.
rewrite (_ : l2 = 4) 1:/#.
by done.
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
hint +safety.
rewrite /__shake256_consider_permute_spec.
proc.
wp.
sp.

if.

(* the rate is full: permute and restart at 0 *)
wp.
ecall (_keccakf1600_proof param (BArray200.init_arr (W8.of_int 255))).
by auto.

(* room left: offset < 136 already *)
auto => /> _ h.
by rewrite W64.ultNge.
qed.

lemma h_msg_proof _out _b_out _r _b_r _pkseed _b_pkseed _pkroot _b_pkroot _ctx_ptr _ctx_len _msg_ptr _msg_len :
  h_msg_spec _out _b_out _r _b_r _pkseed _b_pkseed _pkroot _b_pkroot _ctx_ptr _ctx_len _msg_ptr _msg_len.
proof.
hint +safety.
rewrite /h_msg_spec.
proc.

(* copy the 47 output bytes *)
while (0 <= i <= 47 /\ BArray47.is_init b_out 0 i /\ valid trace_h_msg).
- auto => /> &hr h0 _ hi hv hc.
  split.
  - by smt().
  split.
  - apply BI47.is_init_set8_grow.
    - by rewrite /= hi.
    by done.
  by smt().

(* finalise: separator byte, padding and the last permutation *)
wp.
ecall (_keccakf1600_proof param_6 (BArray200.init_arr (W8.of_int 255))).
wp.
ecall (__shake256_consider_permute_proof param_5 (BArray200.init_arr (W8.of_int 255)) param_4).
wp.
ecall (__shake256_consider_permute_proof param_3 (BArray200.init_arr (W8.of_int 255)) param_2).
wp.

(* absorb the message bytes: the offset stays at most the rate *)
while (to_uint state_offset <= 136 /\ valid trace_h_msg
       /\ msg_ptr = _msg_ptr /\ msg_len = _msg_len
       /\ is_valid ptr_modulus Glob.mem_v (to_uint _msg_ptr) (to_uint _msg_len)).
- seq 1 : (to_uint state_offset < 136 /\ valid trace_h_msg
           /\ msg_ptr = _msg_ptr /\ msg_len = _msg_len
           /\ is_valid ptr_modulus Glob.mem_v (to_uint _msg_ptr) (to_uint _msg_len)
           /\ msg_offset \ult msg_len).

  - if.

    (* the rate is full: permute, restart at 0 *)
    - wp.
      ecall (_keccakf1600_proof param_1 (BArray200.init_arr (W8.of_int 255))).
      by auto.

    (* room left *)
    auto => &hr [[[_ [hv [-> [-> hm]]]] ho] hn] /=.
    rewrite hv hm ho /=.
    move: hn.
    by rewrite W64.uleNgt /= W64.ultE.
  auto => &hr [hs [hv [-> [-> [hm ho]]]]] /=.
  have hs1 : to_uint (state_offset{hr} + W64.one) = to_uint state_offset{hr} + 1.
  - by rewrite W64.to_uintD_small /= /#.
  have hb := is_valid_byte _ _ _ _ hm ho.
  have [hs0 _] := W64.to_uint_cmp state_offset{hr}.
  rewrite hs1 hv hb hm /=.
  by smt().

(* absorb the context bytes, the same way *)
wp.
while (to_uint state_offset <= 136 /\ valid trace_h_msg
       /\ ctx_ptr = _ctx_ptr /\ ctx_len = _ctx_len /\ msg_ptr = _msg_ptr /\ msg_len = _msg_len
       /\ is_valid ptr_modulus Glob.mem_v (to_uint _ctx_ptr) (to_uint _ctx_len)
       /\ is_valid ptr_modulus Glob.mem_v (to_uint _msg_ptr) (to_uint _msg_len)).
- seq 1 : (to_uint state_offset < 136 /\ valid trace_h_msg
           /\ ctx_ptr = _ctx_ptr /\ ctx_len = _ctx_len /\ msg_ptr = _msg_ptr /\ msg_len = _msg_len
           /\ is_valid ptr_modulus Glob.mem_v (to_uint _ctx_ptr) (to_uint _ctx_len)
           /\ is_valid ptr_modulus Glob.mem_v (to_uint _msg_ptr) (to_uint _msg_len)
           /\ ctx_offset \ult ctx_len).

  - if.

    (* the rate is full: permute, restart at 0 *)
    - wp.
      ecall (_keccakf1600_proof param_0 (BArray200.init_arr (W8.of_int 255))).
      by auto.

    (* room left *)
    auto => &hr [[[_ [hv [-> [-> [-> [-> [hc hm]]]]]]] ho] hn] /=.
    rewrite hv hc hm ho /=.
    move: hn.
    by rewrite W64.uleNgt /= W64.ultE.
  auto => &hr [hs [hv [-> [-> [-> [-> [hc [hm ho]]]]]]]] /=.
  have hs1 : to_uint (state_offset{hr} + W64.one) = to_uint state_offset{hr} + 1.
  - by rewrite W64.to_uintD_small /= /#.
  have hb := is_valid_byte _ _ _ _ hc ho.
  have [hs0 _] := W64.to_uint_cmp state_offset{hr}.
  rewrite hs1 hv hb hc hm /=.
  by smt().

(* initialise the state; the offset after the message is below the rate *)
wp.
ecall (__state_init_proof param b_param).
auto => />.
move=> &hr _ _ _ _ _ _ _ _ _ _ _ r0 _ _ c0 s0 t0 _ _ _ m0 s1 t1 _ _ _ r1 _.
rewrite W64.ultE /=.
move=> h1 _ r2 _ _ _ r3 _ _.
have [h0 _] := W64.to_uint_cmp r1.`3.
split.
- by smt().
move=> b i t hi0 _ hi1 hb _.
have e : i = 47 by smt().
by rewrite -e.
qed.

lemma __H_msg_proof _out _b_out _r _b_r _pkseed _b_pkseed _pkroot _b_pkroot _ctx_ptr _ctx_len _msg_ptr _msg_len :
  __H_msg_spec _out _b_out _r _b_r _pkseed _b_pkseed _pkroot _b_pkroot _ctx_ptr _ctx_len _msg_ptr _msg_len.
proof.
hint +safety.
rewrite /__H_msg_spec.
proc.
wp.
ecall (h_msg_proof param_6 b_param param_5 (BArray32.init_arr (W8.of_int 255)) param_4 (BArray32.init_arr (W8.of_int 255)) param_3 (BArray32.init_arr (W8.of_int 255)) param_2 param_1 param_0 param).
by auto.
qed.

lemma pRF_msg_proof _out _b_out _skprf _b_skprf _optrand _b_optrand _ctx_ptr _ctx_len _msg_ptr _msg_len :
  pRF_msg_spec _out _b_out _skprf _b_skprf _optrand _b_optrand _ctx_ptr _ctx_len _msg_ptr _msg_len.
proof.
hint +safety.
rewrite /pRF_msg_spec.
proc.

(* finalise, and copy the 32 output bytes *)
wp.
ecall (_keccakf1600_proof param_6 (BArray200.init_arr (W8.of_int 255))).
wp.
ecall (__shake256_consider_permute_proof param_5 (BArray200.init_arr (W8.of_int 255)) param_4).
wp.
ecall (__shake256_consider_permute_proof param_3 (BArray200.init_arr (W8.of_int 255)) param_2).
wp.

(* absorb the message bytes: the offset stays at most the rate *)
while (to_uint state_offset <= 136 /\ valid trace_pRF_msg
       /\ msg_ptr = _msg_ptr /\ msg_len = _msg_len
       /\ is_valid ptr_modulus Glob.mem_v (to_uint _msg_ptr) (to_uint _msg_len)).
- seq 1 : (to_uint state_offset < 136 /\ valid trace_pRF_msg
           /\ msg_ptr = _msg_ptr /\ msg_len = _msg_len
           /\ is_valid ptr_modulus Glob.mem_v (to_uint _msg_ptr) (to_uint _msg_len)
           /\ msg_offset \ult msg_len).

  - if.

    (* the rate is full: permute, restart at 0 *)
    - wp.
      ecall (_keccakf1600_proof param_1 (BArray200.init_arr (W8.of_int 255))).
      by auto.

    (* room left *)
    auto => &hr [[[_ [hv [-> [-> hm]]]] ho] hn] /=.
    rewrite hv hm ho /=.
    move: hn.
    by rewrite W64.uleNgt /= W64.ultE.
  auto => &hr [hs [hv [-> [-> [hm ho]]]]] /=.
  have hs1 : to_uint (state_offset{hr} + W64.one) = to_uint state_offset{hr} + 1.
  - by rewrite W64.to_uintD_small /= /#.
  have hb := is_valid_byte _ _ _ _ hm ho.
  have [hs0 _] := W64.to_uint_cmp state_offset{hr}.
  rewrite hs1 hv hb hm /=.
  by smt().

(* absorb the context bytes, the same way *)
wp.
while (to_uint state_offset <= 136 /\ valid trace_pRF_msg
       /\ ctx_ptr = _ctx_ptr /\ ctx_len = _ctx_len /\ msg_ptr = _msg_ptr /\ msg_len = _msg_len
       /\ is_valid ptr_modulus Glob.mem_v (to_uint _ctx_ptr) (to_uint _ctx_len)
       /\ is_valid ptr_modulus Glob.mem_v (to_uint _msg_ptr) (to_uint _msg_len)).
- seq 1 : (to_uint state_offset < 136 /\ valid trace_pRF_msg
           /\ ctx_ptr = _ctx_ptr /\ ctx_len = _ctx_len /\ msg_ptr = _msg_ptr /\ msg_len = _msg_len
           /\ is_valid ptr_modulus Glob.mem_v (to_uint _ctx_ptr) (to_uint _ctx_len)
           /\ is_valid ptr_modulus Glob.mem_v (to_uint _msg_ptr) (to_uint _msg_len)
           /\ ctx_offset \ult ctx_len).

  - if.

    (* the rate is full: permute, restart at 0 *)
    - wp.
      ecall (_keccakf1600_proof param_0 (BArray200.init_arr (W8.of_int 255))).
      by auto.

    (* room left *)
    auto => &hr [[[_ [hv [-> [-> [-> [-> [hc hm]]]]]]] ho] hn] /=.
    rewrite hv hc hm ho /=.
    move: hn.
    by rewrite W64.uleNgt /= W64.ultE.
  auto => &hr [hs [hv [-> [-> [-> [-> [hc [hm ho]]]]]]]] /=.
  have hs1 : to_uint (state_offset{hr} + W64.one) = to_uint state_offset{hr} + 1.
  - by rewrite W64.to_uintD_small /= /#.
  have hb := is_valid_byte _ _ _ _ hc ho.
  have [hs0 _] := W64.to_uint_cmp state_offset{hr}.
  rewrite hs1 hv hb hc hm /=.
  by smt().

(* initialise the state; the offset after the message is below the rate *)
wp.
ecall (__state_init_proof param b_param).
auto => />.
move=> &hr _ _ _ _ _ _ _ _ _ _ r0 _ _ c0 s0 t0 _ _ _ m0 s1 t1 _ _ _ r1 _.
rewrite W64.ultE /=.
move=> h1 _ r2 _ _ _ r3 _ _.
have [h0 _] := W64.to_uint_cmp r1.`3.
by smt().
qed.

lemma __PRF_msg_proof _out _b_out _skprf _b_skprf _optrand _b_optrand _ctx_ptr _ctx_len _msg_ptr _msg_len :
  __PRF_msg_spec _out _b_out _skprf _b_skprf _optrand _b_optrand _ctx_ptr _ctx_len _msg_ptr _msg_len.
proof.
hint +safety.
rewrite /__PRF_msg_spec.
proc.
wp.
ecall (pRF_msg_proof param_5 b_param param_4 (BArray32.init_arr (W8.of_int 255)) param_3 (BArray32.init_arr (W8.of_int 255)) param_2 param_1 param_0 param).
by auto.
qed.

lemma pRF_proof _out _b_out _pkseed _b_pkseed _skseed _b_skseed _adrs _b_adrs :
  pRF_spec _out _b_out _pkseed _b_pkseed _skseed _b_skseed _adrs _b_adrs.
proof.
hint +safety.
rewrite /pRF_spec.
proc.
wp.
ecall (a_N____squeeze_avx2_proof param_18 (BArray224.init_arr (W8.of_int 255)) param_17 b_param param_16).
wp.
ecall (a_N____absorb_avx2_proof param_15 (BArray224.init_arr (W8.of_int 255)) param_14 param_13 (BArray32.init_arr (W8.of_int 255)) param_12 param_11).
wp.
ecall (a_32____absorb_avx2_proof param_10 (BArray224.init_arr (W8.of_int 255)) param_9 param_8 (BArray32.init_arr (W8.of_int 255)) param_7 param_6).
wp.
ecall (__adrs_to_bytes_proof param_5 b_param_0 param_4 (BArray32.init_arr (W8.of_int 255))).
wp.
ecall (a_N____absorb_avx2_proof param_3 (BArray224.init_arr (W8.of_int 255)) param_2 param_1 (BArray32.init_arr (W8.of_int 255)) param_0 param).
wp.
ecall (__state_init_avx2_proof).
by auto.
qed.

lemma __PRF_proof _out _b_out _pkseed _b_pkseed _skseed _b_skseed _adrs _b_adrs :
  __PRF_spec _out _b_out _pkseed _b_pkseed _skseed _b_skseed _adrs _b_adrs.
proof.
hint +safety.
rewrite /__PRF_spec.
proc.
wp.
ecall (pRF_proof param_2 b_param param_1 (BArray32.init_arr (W8.of_int 255)) param_0 (BArray32.init_arr (W8.of_int 255)) param (BArray32.init_arr (W8.of_int 255))).
by auto.
qed.

lemma f_proof _out _b_out _pkseed _b_pkseed _adrs _b_adrs :
  f_spec _out _b_out _pkseed _b_pkseed _adrs _b_adrs.
proof.
hint +safety.
rewrite /f_spec.
proc.
wp.
ecall (a_N____squeeze_avx2_proof param_18 (BArray224.init_arr (W8.of_int 255)) param_17 (BArray32.init_arr (W8.of_int 255)) param_16).
wp.
ecall (a_N____absorb_avx2_proof param_15 (BArray224.init_arr (W8.of_int 255)) param_14 param_13 (BArray32.init_arr (W8.of_int 255)) param_12 param_11).
wp.
ecall (a_32____absorb_avx2_proof param_10 (BArray224.init_arr (W8.of_int 255)) param_9 param_8 (BArray32.init_arr (W8.of_int 255)) param_7 param_6).
wp.
ecall (__adrs_to_bytes_proof param_5 b_param param_4 (BArray32.init_arr (W8.of_int 255))).
wp.
ecall (a_N____absorb_avx2_proof param_3 (BArray224.init_arr (W8.of_int 255)) param_2 param_1 (BArray32.init_arr (W8.of_int 255)) param_0 param).
wp.
ecall (__state_init_avx2_proof).
by auto.
qed.

lemma __F_proof _out _b_out _pkseed _b_pkseed _adrs _b_adrs :
  __F_spec _out _b_out _pkseed _b_pkseed _adrs _b_adrs.
proof.
hint +safety.
rewrite /__F_spec.
proc.
wp.
ecall (f_proof param_1 (BArray32.init_arr (W8.of_int 255)) param_0 (BArray32.init_arr (W8.of_int 255)) param (BArray32.init_arr (W8.of_int 255))).
by auto.
qed.

lemma h_proof _out _b_out _pkseed _b_pkseed _adrs _b_adrs _in1 _b_in1 _in2 _b_in2 :
  h_spec _out _b_out _pkseed _b_pkseed _adrs _b_adrs _in1 _b_in1 _in2 _b_in2.
proof.
hint +safety.
rewrite /h_spec.
proc.
wp.
ecall (a_N____squeeze_avx2_proof param_23 (BArray224.init_arr (W8.of_int 255)) param_22 b_param param_21).
wp.
ecall (a_N____absorb_avx2_proof param_20 (BArray224.init_arr (W8.of_int 255)) param_19 param_18 (BArray32.init_arr (W8.of_int 255)) param_17 param_16).
wp.
ecall (a_N____absorb_avx2_proof param_15 (BArray224.init_arr (W8.of_int 255)) param_14 param_13 (BArray32.init_arr (W8.of_int 255)) param_12 param_11).
wp.
ecall (a_32____absorb_avx2_proof param_10 (BArray224.init_arr (W8.of_int 255)) param_9 param_8 (BArray32.init_arr (W8.of_int 255)) param_7 param_6).
wp.
ecall (__adrs_to_bytes_proof param_5 b_param_0 param_4 (BArray32.init_arr (W8.of_int 255))).
wp.
ecall (a_N____absorb_avx2_proof param_3 (BArray224.init_arr (W8.of_int 255)) param_2 param_1 (BArray32.init_arr (W8.of_int 255)) param_0 param).
wp.
ecall (__state_init_avx2_proof).
by auto.
qed.

lemma __H_proof _out _b_out _pkseed _b_pkseed _adrs _b_adrs _in1 _b_in1 _in2 _b_in2 :
  __H_spec _out _b_out _pkseed _b_pkseed _adrs _b_adrs _in1 _b_in1 _in2 _b_in2.
proof.
hint +safety.
rewrite /__H_spec.
proc.
wp.
ecall (h_proof param_3 b_param param_2 (BArray32.init_arr (W8.of_int 255)) param_1 (BArray32.init_arr (W8.of_int 255)) param_0 (BArray32.init_arr (W8.of_int 255)) param (BArray32.init_arr (W8.of_int 255))).
by auto.
qed.

lemma t_len_proof _out _b_out _pkseed _b_pkseed _adrs _b_adrs _chains _b_chains :
  t_len_spec _out _b_out _pkseed _b_pkseed _adrs _b_adrs _chains _b_chains.
proof.
hint +safety.
rewrite /t_len_spec.
proc.
wp.
ecall (a_N____squeeze_avx2_proof param_18 (BArray224.init_arr (W8.of_int 255)) param_17 b_param param_16).
wp.
ecall (a_LENN____absorb_avx2_proof param_15 (BArray224.init_arr (W8.of_int 255)) param_14 param_13 (BArray2144.init_arr (W8.of_int 255)) param_12 param_11).
wp.
ecall (a_32____absorb_avx2_proof param_10 (BArray224.init_arr (W8.of_int 255)) param_9 param_8 (BArray32.init_arr (W8.of_int 255)) param_7 param_6).
wp.
ecall (__adrs_to_bytes_proof param_5 b_param_0 param_4 (BArray32.init_arr (W8.of_int 255))).
wp.
ecall (a_N____absorb_avx2_proof param_3 (BArray224.init_arr (W8.of_int 255)) param_2 param_1 (BArray32.init_arr (W8.of_int 255)) param_0 param).
wp.
ecall (__state_init_avx2_proof).
by auto.
qed.

lemma __T_len_proof _out _b_out _pkseed _b_pkseed _adrs _b_adrs _chains _b_chains :
  __T_len_spec _out _b_out _pkseed _b_pkseed _adrs _b_adrs _chains _b_chains.
proof.
hint +safety.
rewrite /__T_len_spec.
proc.
wp.
ecall (t_len_proof param_2 b_param param_1 (BArray32.init_arr (W8.of_int 255)) param_0 (BArray32.init_arr (W8.of_int 255)) param (BArray2144.init_arr (W8.of_int 255))).
by auto.
qed.

lemma t_k_proof _out _b_out _pkseed _b_pkseed _adrs _b_adrs _roots _b_roots :
  t_k_spec _out _b_out _pkseed _b_pkseed _adrs _b_adrs _roots _b_roots.
proof.
hint +safety.
rewrite /t_k_spec.
proc.
wp.
ecall (a_N____squeeze_avx2_proof param_18 (BArray224.init_arr (W8.of_int 255)) param_17 b_param param_16).
wp.
ecall (a_KN____absorb_avx2_proof param_15 (BArray224.init_arr (W8.of_int 255)) param_14 param_13 (BArray704.init_arr (W8.of_int 255)) param_12 param_11).
wp.
ecall (a_32____absorb_avx2_proof param_10 (BArray224.init_arr (W8.of_int 255)) param_9 param_8 (BArray32.init_arr (W8.of_int 255)) param_7 param_6).
wp.
ecall (__adrs_to_bytes_proof param_5 b_param_0 param_4 (BArray32.init_arr (W8.of_int 255))).
wp.
ecall (a_N____absorb_avx2_proof param_3 (BArray224.init_arr (W8.of_int 255)) param_2 param_1 (BArray32.init_arr (W8.of_int 255)) param_0 param).
wp.
ecall (__state_init_avx2_proof).
by auto.
qed.

lemma __T_k_proof _out _b_out _pkseed _b_pkseed _adrs _b_adrs _roots _b_roots :
  __T_k_spec _out _b_out _pkseed _b_pkseed _adrs _b_adrs _roots _b_roots.
proof.
hint +safety.
rewrite /__T_k_spec.
proc.
wp.
ecall (t_k_proof param_2 b_param param_1 (BArray32.init_arr (W8.of_int 255)) param_0 (BArray32.init_arr (W8.of_int 255)) param (BArray704.init_arr (W8.of_int 255))).
by auto.
qed.

(* ---- slhdsa/avx2/sct/common/stdlib/memcpy/memcpy.jinc ---- *)

lemma __copy_nbytes_proof _out _b_out _in _b_in :
  __copy_nbytes_spec _out _b_out _in _b_in.
proof.
hint +safety.
rewrite /__copy_nbytes_spec.
proc.
unroll for ^while.
by auto.
qed.

(* ---- slhdsa/avx2/sct/common/stdlib/memcmp/memcmp.jinc ---- *)

lemma __memcmp_proof _a _b_a _b _b_b :
  __memcmp_spec _a _b_a _b _b_b.
proof.
hint +safety.
rewrite /__memcmp_spec.
proc.
unroll for ^while.
by auto.
qed.

(* ---- slhdsa/avx2/sct/common/misc/baseb.jinc (namespace baseb_wots_m) ---- *)

lemma baseb_wots_m____base_b_proof _baseb _b_baseb _input _b_input :
  baseb_wots_m____base_b_spec _baseb _b_baseb _input _b_input.
proof.
hint +safety.
rewrite /baseb_wots_m____base_b_spec.
proc.

(* invariant: 8 bits per byte read = 4 bits per digit written + the bits
   left in total *)
while (0 <= out <= 64 /\ to_uint in_0 * 8 = out * 4 + to_uint bits /\ to_uint bits < 8
       /\ BArray256.is_init b_baseb 0 (out * 4) /\ valid trace_baseb_wots_m____base_b).
- wp.

  (* refill: a byte is read only while fewer than 4 bits are left *)
  while (0 <= out < 64 /\ to_uint in_0 * 8 = out * 4 + to_uint bits /\ to_uint bits < 12
         /\ BArray256.is_init b_baseb 0 (out * 4) /\ valid trace_baseb_wots_m____base_b).
  - auto => &hr [[[ho0 ho1] [he [hb [hi hv]]]] hc] /=.
    rewrite W32.ultE /= in hc.
    have hin : to_uint in_0{hr} <= 31 by smt().
    have e1 : to_uint (in_0{hr} + W64.one) = to_uint in_0{hr} + 1.
    - by rewrite W64.to_uintD_small /= /#.
    have e2 : to_uint (bits{hr} + W32.of_int 8) = to_uint bits{hr} + 8.
    - by rewrite W32.to_uintD_small /= /#.
    have [hi0 _] := W64.to_uint_cmp in_0{hr}.
    rewrite e1 e2 hi hv /=.
    by smt().

  (* take one digit *)
  auto => &hr [[[ho0 ho1] [he [hb [hi hv]]]] hc] /=.
  split.
  - by smt().
  move=> b i t hc2 [[_ _] [he2 [hb2 [_ hv2]]]].
  have h4 : W32.of_int 4 \ule b by rewrite W32.uleNgt.
  have e : to_uint (b - W32.of_int 4) = to_uint b - 4 by rewrite W32.to_uintB.
  rewrite W32.uleE /= in h4.
  rewrite e hv2 /=.
  split.
  - by smt().
  split.
  - by smt().
  split.
  - by smt().
  split.
  - apply BI256.is_init_set32d_grow.
    - by rewrite /= hi.
    by smt().
  by smt().

(* all 64 digits written *)
auto => &hr [[-> _] hin] /=.
split.
- by exact hin.
move=> bb bits in0 o t ho [[_ ho1] [_ [_ [hi hv]]]].
have ho48 : o = 64 by smt().
rewrite hv /=.
move: hi.
rewrite ho48.
by done.
qed.

(* ---- slhdsa/avx2/sct/common/misc/baseb.jinc (namespace baseb_wots_c) ---- *)

lemma baseb_wots_c____base_b_proof _baseb _b_baseb _input _b_input :
  baseb_wots_c____base_b_spec _baseb _b_baseb _input _b_input.
proof.
hint +safety.
rewrite /baseb_wots_c____base_b_spec.
proc.

(* invariant: 8 bits per byte read = 4 bits per digit written + the bits
   left in total *)
while (0 <= out <= 3 /\ to_uint in_0 * 8 = out * 4 + to_uint bits /\ to_uint bits < 8
       /\ BArray12.is_init b_baseb 0 (out * 4) /\ valid trace_baseb_wots_c____base_b).
- wp.

  (* refill: a byte is read only while fewer than 4 bits are left *)
  while (0 <= out < 3 /\ to_uint in_0 * 8 = out * 4 + to_uint bits /\ to_uint bits < 12
         /\ BArray12.is_init b_baseb 0 (out * 4) /\ valid trace_baseb_wots_c____base_b).
  - auto => &hr [[[ho0 ho1] [he [hb [hi hv]]]] hc] /=.
    rewrite W32.ultE /= in hc.
    have hin : to_uint in_0{hr} <= 1 by smt().
    have e1 : to_uint (in_0{hr} + W64.one) = to_uint in_0{hr} + 1.
    - by rewrite W64.to_uintD_small /= /#.
    have e2 : to_uint (bits{hr} + W32.of_int 8) = to_uint bits{hr} + 8.
    - by rewrite W32.to_uintD_small /= /#.
    have [hi0 _] := W64.to_uint_cmp in_0{hr}.
    rewrite e1 e2 hi hv /=.
    by smt().

  (* take one digit *)
  auto => &hr [[[ho0 ho1] [he [hb [hi hv]]]] hc] /=.
  split.
  - by smt().
  move=> b i t hc2 [[_ _] [he2 [hb2 [_ hv2]]]].
  have h4 : W32.of_int 4 \ule b by rewrite W32.uleNgt.
  have e : to_uint (b - W32.of_int 4) = to_uint b - 4 by rewrite W32.to_uintB.
  rewrite W32.uleE /= in h4.
  rewrite e hv2 /=.
  split.
  - by smt().
  split.
  - by smt().
  split.
  - by smt().
  split.
  - apply BI12.is_init_set32d_grow.
    - by rewrite /= hi.
    by smt().
  by smt().

(* all 3 digits written *)
auto => &hr [[-> _] hin] /=.
split.
- by exact hin.
move=> bb bits in0 o t ho [[_ ho1] [_ [_ [hi hv]]]].
have ho3 : o = 3 by smt().
rewrite hv /=.
move: hi.
rewrite ho3.
by done.
qed.

(* ---- slhdsa/avx2/sct/common/wots/wots_shake.jinc ---- *)

lemma __csum_proof _msg _b_msg :
  __csum_spec _msg _b_msg.
proof.
hint +safety.
rewrite /__csum_spec.
proc.
unroll for ^while.
by auto.
qed.

lemma __chain_lengths_proof _lengths _b_lengths _msg _b_msg :
  __chain_lengths_spec _lengths _b_lengths _msg _b_msg.
proof.
hint +safety.
rewrite /__chain_lengths_spec.
proc.
unroll for ^while.
wp.
ecall (baseb_wots_c____base_b_proof param_3 b_param_0 param_2 b_param).
wp.
ecall (__csum_proof param_1 b_param_1).
wp.
ecall (baseb_wots_m____base_b_proof param_0 b_param_2 param (BArray32.init_arr (W8.of_int 255))).
by auto.
qed.

lemma wots_chains_x4_proof _chains _b_chains _pkseed _b_pkseed _adrs _b_adrs :
  wots_chains_x4_spec _chains _b_chains _pkseed _b_pkseed _adrs _b_adrs.
proof.
hint +safety.
rewrite /wots_chains_x4_spec.
proc.

(* copy the 268 chain words back from work *)
wp.
while (0 <= i <= 268 /\ BArray2176.is_init b_work 0 2176 /\ valid trace_wots_chains_x4).
- auto => &hr [[[hi0 hi1] [hw hv]] hc] /=.
  rewrite hw hv /=.
  have := BI2176.is_init_sub _ 0 2176 (8 * i{hr}) 8 hw.
  by smt().

(* the 17 batches of 4 chains: work stays initialised *)
wp.
while (to_uint batch <= 17 /\ BArray2176.is_init b_work 0 2176 /\ valid trace_wots_chains_x4).
- wp.

  (* the 15 positions: the even words of w67 (the chain indices) stay
     initialised, the odd ones (the position) are written each time *)
  while (to_uint pos <= 15 /\ to_uint boff = to_uint batch * 128 /\ to_uint batch < 17
         /\ BArray2176.is_init b_work 0 2176
         /\ BArray32.is_init b_w67 0 4 /\ BArray32.is_init b_w67 8 4
         /\ BArray32.is_init b_w67 16 4 /\ BArray32.is_init b_w67 24 4
         /\ valid trace_wots_chains_x4).
  - unroll for ^while.
    wp.
    ecall (thash_x4_n__thash_x4_io_proof param_6 b_param_0 param_5 (BArray32.init_arr (W8.of_int 255)) param_4 (BArray32.init_arr (W8.of_int 255)) param_3 b_param).
    auto => &hr [[hp [hb [hb13 [hw [h0 [h8 [h16 [h24 hv]]]]]]]] hc] /=.
    rewrite W32.ultE /= in hc.
    have [hba0 _] := W64.to_uint_cmp batch{hr}.
    have hbo0 : 0 <= to_uint boff{hr} by smt().
    have hbo1 : to_uint boff{hr} + 128 <= 2176 by smt().
    have hp1 : to_uint (pos{hr} + W32.one) = to_uint pos{hr} + 1.
    - by rewrite W32.to_uintD_small /= /#.
    rewrite h0 h8 h16 h24 hv hbo0 hbo1 hp1 /=.
    split.
    - rewrite SBI2176_128.is_init_get_sub //=.
      by smt().
    move=> _ r [hr2 hr3].
    rewrite hr2 hr3 /=.
    split.
    - by smt().
    rewrite SBI2176_128.is_init_set_sub_in //=.
    split.
    - by exact hb.
    split.
    - by exact hb13.
    split.
    - by apply (BI2176.is_init_sub _ 0 2176 _ _ hw) => /#.
    by apply (BI2176.is_init_sub _ 0 2176 _ _ hw) => /#.

  (* the chain indices into the even words of w67 *)
  unroll for ^while.
  auto => &hr [[hb [hw hv]] hc] /=.
  rewrite W64.ultE /= in hc.
  have [hba0 _] := W64.to_uint_cmp batch{hr}.
  have hm : to_uint (batch{hr} * W64.of_int 128) = to_uint batch{hr} * 128.
  - by rewrite W64.to_uintM_small /= /#.
  have hb1 : to_uint (batch{hr} + W64.one) = to_uint batch{hr} + 1.
  - by rewrite W64.to_uintD_small /= /#.
  rewrite hm hb1 hw hv /=.
  split.
  - by smt().
  move=> b w p t _ [_ [_ [hw2 [_ [_ [_ [_ hv2]]]]]]].
  rewrite hw2 hv2 /=.
  by smt().

(* the seed and address copies *)
wp.
ecall (__adrs_clone_proof param_2 b_param_1 param_1 (BArray32.init_arr (W8.of_int 255))).
wp.
ecall (__copy_nbytes_proof param_0 b_param_2 param (BArray32.init_arr (W8.of_int 255))).

(* the two padding words of work *)
wp.
while (268 <= i <= 272 /\ BArray2176.is_init b_work 0 (8 * i) /\ valid trace_wots_chains_x4).
- auto => &hr [[[hi0 hi1] [hw hv]] hc] /=.
  rewrite hv /=.
  split.
  - by smt().
  split.
  - apply BI2176.is_init_set64d_grow.
    - by rewrite /= hw.
    by smt().
  by smt().

(* the 268 chain words into work *)
wp.
while (0 <= i <= 268 /\ BArray2176.is_init b_work 0 (8 * i) /\ valid trace_wots_chains_x4).
- auto => &hr [[[hi0 hi1] [hw hv]] hc] /=.
  rewrite hv /=.
  split.
  - by smt().
  split.
  - apply BI2176.is_init_set64d_grow.
    - by rewrite /= hw.
    by smt().
  by smt().
auto => />.
move=> _ _ _ w0 i0 t0 hc0 _ hi0 hw0 _.
have hi153 : i0 = 268 by smt().
split.
- move: hw0.
  rewrite hi153.
  by done.
move=> w1 i1 t1 hc1 _ hi1 hw1 _ _ _ _ _ _ _.
have hi156 : i1 = 272 by smt().
move: hw1.
rewrite hi156.
by done.
qed.

lemma __wots_chains_x4_proof _chains _b_chains _pkseed _b_pkseed _adrs _b_adrs :
  __wots_chains_x4_spec _chains _b_chains _pkseed _b_pkseed _adrs _b_adrs.
proof.
hint +safety.
rewrite /__wots_chains_x4_spec.
proc.
wp.
ecall (wots_chains_x4_proof param_1 (BArray2144.init_arr (W8.of_int 255)) param_0 (BArray32.init_arr (W8.of_int 255)) param (BArray32.init_arr (W8.of_int 255))).
by auto.
qed.

(* -------------------------------------------------------------------- *)
(* wots_chains_refill_x4: the lane-chain offset 16 c of a chain c <= 35
   (the dummy chain is 35), and the counters of the chain queue *)
lemma refill_off (c : W32.t) :
  to_uint c <= 67 => to_uint (zeroextu64 c * W64.of_int 32) = 32 * to_uint c.
proof.
move=> hc.
rewrite W64.to_uintM_small W2u32.to_uint_zeroextu64 /=.
- by smt(W32.to_uint_cmp).
by smt().
qed.

lemma refill_offw (off : W64.t) (w : int) :
  to_uint off <= 2144 => 0 <= w < 4 =>
  to_uint (off + W64.of_int (8 * w)) = to_uint off + 8 * w.
proof.
move=> ho hw.
rewrite W64.to_uintD_small W64.of_uintK /=.
- by smt(W64.to_uint_cmp).
by smt().
qed.

lemma refill_add01 (x : W32.t) (b : bool) :
  to_uint x <= 67 =>
  to_uint (x + (b ? W32.of_int 1 : W32.of_int 0)) <= to_uint x + 1.
proof.
move=> hx.
case: b => _ /=.
- rewrite W32.to_uintD_small /=.
  - by smt().
  by smt().
by smt().
qed.

lemma refill_and01 (b1 b2 : bool) :
  (b1 ? W32.of_int 1 : W32.of_int 0) `&` (b2 ? W32.of_int 1 : W32.of_int 0)
  = ((b1 /\ b2) ? W32.of_int 1 : W32.of_int 0).
proof.
case: b1 => _.
- case: b2 => _.
  - by done.
  by done.
by done.
qed.

(* the queue index only moves when a chain is left (q < nq) *)
lemma refill_qstep (q nq : W32.t) (b : bool) :
  to_uint q <= to_uint nq => to_uint nq <= 67 =>
  to_uint (q + ((b /\ q \ult nq) ? W32.of_int 1 : W32.of_int 0)) <= to_uint nq.
proof.
move=> hq hn.
case: (b /\ q \ult nq) => hb /=.
- rewrite W32.to_uintD_small /=.
  - by smt().
  by smt(W32.ultE).
by done.
qed.

lemma wots_chains_refill_x4_proof _chains _b_chains _start _b_start _stop _b_stop _pkseed _b_pkseed _adrs _b_adrs :
  wots_chains_refill_x4_spec _chains _b_chains _start _b_start _stop _b_stop _pkseed _b_pkseed _adrs _b_adrs.
proof.
hint +safety.
rewrite /wots_chains_refill_x4_spec.
proc.

(* the chains back from the work array *)
wp.
while (0 <= i <= 268 /\ is_init b_work 0 2176 /\ valid trace_wots_chains_refill_x4).
- auto => &hr [[hi [hw hv]] hlt] /=.
  rewrite hv /=.
  split.
  - by smt(BI2176.is_init_sub).
  by smt().
wp.

(* the steps: every array is fully initialised, the queue counters stay
   below 68 and every queue entry and lane chain is a chain (<= 67) *)
while (is_init b_work 0 2176 /\ is_init b_cur 0 128 /\ is_init b_lpos 0 16
       /\ is_init b_lstop 0 16 /\ is_init b_lchain 0 16 /\ is_init b_queue 0 272
       /\ is_init b_st 0 272 /\ is_init b_en 0 272
       /\ to_uint q_s <= to_uint nq_s <= 67
       /\ (forall n, 0 <= n < 68 => to_uint (BArray272.get32 queue n) <= 67)
       /\ (forall n, 0 <= n < 4 => to_uint (BArray16.get32 lchain n) <= 67)
       /\ valid trace_wots_chains_refill_x4).
- wp.
  while (0 <= j <= 4 /\ one = W32.of_int 1 /\ nq = nq_s /\ to_uint q <= to_uint nq_s <= 67
         /\ is_init b_work 0 2176 /\ is_init b_cur 0 128 /\ is_init b_lpos 0 16
         /\ is_init b_lstop 0 16 /\ is_init b_lchain 0 16 /\ is_init b_queue 0 272
         /\ is_init b_st 0 272 /\ is_init b_en 0 272
         /\ (forall n, 0 <= n < 68 => to_uint (BArray272.get32 queue n) <= 67)
         /\ (forall n, 0 <= n < 4 => to_uint (BArray16.get32 lchain n) <= 67)
         /\ valid trace_wots_chains_refill_x4).
  + unroll for ^while.
    unroll for ^while.
    wp.
    skip => &hr [[hj [h1 [hnq [hq [hw [hc [hp [hs [hl [hqu [hst [hen [hqb [hlb hv]]]]]]]]]]]]]] hlt].
    have hc0 := hlb j{hr} _.
    - by smt().
    have hqq : to_uint q{hr} <= 67.
    - by smt().
    have hnc := hqb (to_uint q{hr}) _.
    - by smt(W32.to_uint_cmp).
    rewrite /SLH64.protect_32 h1 hnq /=.
    rewrite !W2u32.to_uint_zeroextu64 (refill_off _ hc0) (refill_off _ hnc) /=.
    have ho0 : to_uint (zeroextu64 (get32d lchain{hr} (4 * j{hr})) * W64.of_int 32 + W64.of_int 8)
               = 32 * to_uint (get32d lchain{hr} (4 * j{hr})) + 8.
    - have := refill_offw (zeroextu64 (get32d lchain{hr} (4 * j{hr})) * W64.of_int 32) 1 _ _.
      - rewrite refill_off //.
        by smt().
      - by done.
      by rewrite refill_off.
    have ho0w2 : to_uint (zeroextu64 (get32d lchain{hr} (4 * j{hr})) * W64.of_int 32 + W64.of_int 16)
               = 32 * to_uint (get32d lchain{hr} (4 * j{hr})) + 16.
    - have := refill_offw (zeroextu64 (get32d lchain{hr} (4 * j{hr})) * W64.of_int 32) 2 _ _.
      - rewrite refill_off //.
        by smt().
      - by done.
      by rewrite refill_off.
    have ho0w3 : to_uint (zeroextu64 (get32d lchain{hr} (4 * j{hr})) * W64.of_int 32 + W64.of_int 24)
               = 32 * to_uint (get32d lchain{hr} (4 * j{hr})) + 24.
    - have := refill_offw (zeroextu64 (get32d lchain{hr} (4 * j{hr})) * W64.of_int 32) 3 _ _.
      - rewrite refill_off //.
        by smt().
      - by done.
      by rewrite refill_off.
    have ho1 : to_uint (zeroextu64 (get32d queue{hr} (4 * to_uint q{hr})) * W64.of_int 32 + W64.of_int 8)
               = 32 * to_uint (get32d queue{hr} (4 * to_uint q{hr})) + 8.
    - have := refill_offw (zeroextu64 (get32d queue{hr} (4 * to_uint q{hr})) * W64.of_int 32) 1 _ _.
      - rewrite refill_off //.
        by smt().
      - by done.
      by rewrite refill_off.
    have ho1w2 : to_uint (zeroextu64 (get32d queue{hr} (4 * to_uint q{hr})) * W64.of_int 32 + W64.of_int 16)
               = 32 * to_uint (get32d queue{hr} (4 * to_uint q{hr})) + 16.
    - have := refill_offw (zeroextu64 (get32d queue{hr} (4 * to_uint q{hr})) * W64.of_int 32) 2 _ _.
      - rewrite refill_off //.
        by smt().
      - by done.
      by rewrite refill_off.
    have ho1w3 : to_uint (zeroextu64 (get32d queue{hr} (4 * to_uint q{hr})) * W64.of_int 32 + W64.of_int 24)
               = 32 * to_uint (get32d queue{hr} (4 * to_uint q{hr})) + 24.
    - have := refill_offw (zeroextu64 (get32d queue{hr} (4 * to_uint q{hr})) * W64.of_int 32) 3 _ _.
      - rewrite refill_off //.
        by smt().
      - by done.
      by rewrite refill_off.
    rewrite ho0 ho0w2 ho0w3 ho1 ho1w2 ho1w3 hv /=.
    have hw2 : is_init
      (set64d
        (set64d
          (set64d
            (set64d
              b_work{hr} (32 * to_uint (get32d lchain{hr} (4 * j{hr})))
                (W64.of_int 18446744073709551615))
            (32 * to_uint (get32d lchain{hr} (4 * j{hr})) + 8) (W64.of_int 18446744073709551615))
          (32 * to_uint (get32d lchain{hr} (4 * j{hr})) + 16) (W64.of_int 18446744073709551615))
        (32 * to_uint (get32d lchain{hr} (4 * j{hr})) + 24) (W64.of_int 18446744073709551615))
      0 2176.
    - apply BI2176.is_init_set64d_mono.
      apply BI2176.is_init_set64d_mono.
      apply BI2176.is_init_set64d_mono.
      apply BI2176.is_init_set64d_mono.
      by exact hw.
    rewrite hw2 /=.
    split.
    - by smt().
    split.
    - split.
      - rewrite refill_and01.
        apply refill_qstep.
        - by smt().
        by smt().
      by smt().
    have hr1 := BI16.is_init_sub _ _ _ (j{hr} * 4) 4 hp _ _.
    - by smt().
    - by smt().
    have hr2 := BI16.is_init_sub _ _ _ (j{hr} * 4) 4 hs _ _.
    - by smt().
    - by smt().
    have hr3 := BI16.is_init_sub _ _ _ (j{hr} * 4) 4 hl _ _.
    - by smt().
    - by smt().
    have hr4 := BI128.is_init_sub _ _ _ (j{hr} * 32) 8 hc _ _.
    - by smt().
    - by smt().
    have hr5 := BI128.is_init_sub _ _ _ (j{hr} * 32 + 8) 8 hc _ _.
    - by smt().
    - by smt().
    have hr5w2 := BI128.is_init_sub _ _ _ (j{hr} * 32 + 16) 8 hc _ _.
    - by smt().
    - by smt().
    have hr5w3 := BI128.is_init_sub _ _ _ (j{hr} * 32 + 24) 8 hc _ _.
    - by smt().
    - by smt().
    have hr6 := BI272.is_init_sub _ _ _ (to_uint q{hr} * 4) 4 hqu _ _.
    - by smt(W32.to_uint_cmp).
    - by smt().
    have hr7 := BI272.is_init_sub _ _ _ (to_uint (get32d queue{hr} (4 * to_uint q{hr})) * 4) 4 hst _ _.
    - by smt(W32.to_uint_cmp).
    - by smt().
    have hr8 := BI272.is_init_sub _ _ _ (to_uint (get32d queue{hr} (4 * to_uint q{hr})) * 4) 4 hen _ _.
    - by smt(W32.to_uint_cmp).
    - by smt().
    have hr9 := BI2176.is_init_sub _ _ _ (32 * to_uint (get32d queue{hr} (4 * to_uint q{hr}))) 8 hw2 _ _.
    - by smt(W32.to_uint_cmp).
    - by smt().
    have hr10 := BI2176.is_init_sub _ _ _ (32 * to_uint (get32d queue{hr} (4 * to_uint q{hr})) + 8) 8 hw2 _ _.
    - by smt(W32.to_uint_cmp).
    - by smt().
    have hr10w2 := BI2176.is_init_sub _ _ _ (32 * to_uint (get32d queue{hr} (4 * to_uint q{hr})) + 16) 8 hw2 _ _.
    - by smt(W32.to_uint_cmp).
    - by smt().
    have hr10w3 := BI2176.is_init_sub _ _ _ (32 * to_uint (get32d queue{hr} (4 * to_uint q{hr})) + 24) 8 hw2 _ _.
    - by smt(W32.to_uint_cmp).
    - by smt().
    rewrite hr1 hr2 hr3 hr4 hr5 hr5w2 hr5w3 hr6 hr7 hr8 hr9 hr10 hr10w2 hr10w3 hqu hst hen /=.
    rewrite (BI128.is_init_set64d_mono _ _ _ _ hr5w2)
            (BI128.is_init_set64d_mono _ _ _ _ (BI128.is_init_set64d_mono _ _ _ _ hr5w3)) /=.
    split.
    - apply BI128.is_init_set64d_mono.
      apply BI128.is_init_set64d_mono.
      apply BI128.is_init_set64d_mono.
      apply BI128.is_init_set64d_mono.
      by exact hc.
    split.
    - apply BI16.is_init_set32d_mono.
      by exact hp.
    split.
    - apply BI16.is_init_set32d_mono.
      by exact hs.
    split.
    - apply BI16.is_init_set32d_mono.
      by exact hl.
    split.
    - by exact hqb.
    split.
    - move=> n hn.
      rewrite BArray16.get_set32E.
      - by smt().
      - by smt().
      case: (j{hr} = n) => hjn /=.
      - by smt().
      by smt().
    by smt(W32.to_uint_cmp).
  wp.
  ecall (thash_x4_n__thash_x4_io_proof param_6 b_param_0 param_5 (BArray32.init_arr (W8.of_int 255))
           param_4 (BArray32.init_arr (W8.of_int 255)) param_3 b_param).
  wp.
  while (0 <= j <= 4 /\ is_init b_w67 0 (8 * j)
         /\ is_init b_work 0 2176 /\ is_init b_cur 0 128 /\ is_init b_lpos 0 16
         /\ is_init b_lstop 0 16 /\ is_init b_lchain 0 16 /\ is_init b_queue 0 272
         /\ is_init b_st 0 272 /\ is_init b_en 0 272
         /\ to_uint q_s <= to_uint nq_s <= 67
         /\ (forall n, 0 <= n < 68 => to_uint (BArray272.get32 queue n) <= 67)
         /\ (forall n, 0 <= n < 4 => to_uint (BArray16.get32 lchain n) <= 67)
         /\ valid trace_wots_chains_refill_x4).
  + auto => &hr [[hj [hw67 [hw [hc [hp [hs [hl [hqu [hst [hen [hq [hqb [hlb hv]]]]]]]]]]]]] hlt] /=.
    have hr1 := BI16.is_init_sub _ _ _ (j{hr} * 4) 4 hp _ _.
    - by smt().
    - by smt().
    have hr3 := BI16.is_init_sub _ _ _ (j{hr} * 4) 4 hl _ _.
    - by smt().
    - by smt().
    rewrite hr1 hr3 hw hc hp hs hl hqu hst hen hv /=.
    split.
    - by smt().
    split.
    - apply BI32.is_init_set32d_grow.
      - apply BI32.is_init_set32d_grow.
        - by smt().
        by smt().
      by smt().
    by smt().
  auto => &hr [[hw [hc [hp [hs [hl [hqu [hst [hen [hq [hqb [hlb hv]]]]]]]]]]] _] /=.
  split.
  - by smt().
  move=> bw j0 t0 hj0 [hj0r [hbw [_ [_ [_ [_ [_ [_ [_ [_ [_ [_ [_ hv0]]]]]]]]]]]]].
  have hj4 : j0 = 4.
  - by smt().
  move: hbw.
  rewrite hj4 /= => hbw.
  rewrite hbw hc /=.
  move=> r [hr hvr].
  rewrite hv0 hvr hr /=.
  by smt().

(* the first fill of the lanes *)
wp.
while (0 <= j <= 4 /\ one = W32.of_int 1 /\ nq = nq_s /\ to_uint q <= to_uint nq_s <= 67
       /\ is_init b_work 0 2176 /\ is_init b_cur 0 128 /\ is_init b_lpos 0 16
       /\ is_init b_lstop 0 16 /\ is_init b_lchain 0 16 /\ is_init b_queue 0 272
       /\ is_init b_st 0 272 /\ is_init b_en 0 272
       /\ (forall n, 0 <= n < 68 => to_uint (BArray272.get32 queue n) <= 67)
       /\ (forall n, 0 <= n < 4 => to_uint (BArray16.get32 lchain n) <= 67)
       /\ valid trace_wots_chains_refill_x4).
- unroll for ^while.
  unroll for ^while.
  wp.
  skip => &hr [[hj [h1 [hnq [hq [hw [hc [hp [hs [hl [hqu [hst [hen [hqb [hlb hv]]]]]]]]]]]]]] hlt].
  have hc0 := hlb j{hr} _.
  - by smt().
  have hqq : to_uint q{hr} <= 67.
  - by smt().
  have hnc := hqb (to_uint q{hr}) _.
  - by smt(W32.to_uint_cmp).
  rewrite /SLH64.protect_32 h1 hnq /=.
  rewrite !W2u32.to_uint_zeroextu64 (refill_off _ hc0) (refill_off _ hnc) /=.
  have ho0 : to_uint (zeroextu64 (get32d lchain{hr} (4 * j{hr})) * W64.of_int 32 + W64.of_int 8)
             = 32 * to_uint (get32d lchain{hr} (4 * j{hr})) + 8.
  - have := refill_offw (zeroextu64 (get32d lchain{hr} (4 * j{hr})) * W64.of_int 32) 1 _ _.
    - rewrite refill_off //.
      by smt().
    - by done.
    by rewrite refill_off.
  have ho0w2 : to_uint (zeroextu64 (get32d lchain{hr} (4 * j{hr})) * W64.of_int 32 + W64.of_int 16)
             = 32 * to_uint (get32d lchain{hr} (4 * j{hr})) + 16.
  - have := refill_offw (zeroextu64 (get32d lchain{hr} (4 * j{hr})) * W64.of_int 32) 2 _ _.
    - rewrite refill_off //.
      by smt().
    - by done.
    by rewrite refill_off.
  have ho0w3 : to_uint (zeroextu64 (get32d lchain{hr} (4 * j{hr})) * W64.of_int 32 + W64.of_int 24)
             = 32 * to_uint (get32d lchain{hr} (4 * j{hr})) + 24.
  - have := refill_offw (zeroextu64 (get32d lchain{hr} (4 * j{hr})) * W64.of_int 32) 3 _ _.
    - rewrite refill_off //.
      by smt().
    - by done.
    by rewrite refill_off.
  have ho1 : to_uint (zeroextu64 (get32d queue{hr} (4 * to_uint q{hr})) * W64.of_int 32 + W64.of_int 8)
             = 32 * to_uint (get32d queue{hr} (4 * to_uint q{hr})) + 8.
  - have := refill_offw (zeroextu64 (get32d queue{hr} (4 * to_uint q{hr})) * W64.of_int 32) 1 _ _.
    - rewrite refill_off //.
      by smt().
    - by done.
    by rewrite refill_off.
  have ho1w2 : to_uint (zeroextu64 (get32d queue{hr} (4 * to_uint q{hr})) * W64.of_int 32 + W64.of_int 16)
             = 32 * to_uint (get32d queue{hr} (4 * to_uint q{hr})) + 16.
  - have := refill_offw (zeroextu64 (get32d queue{hr} (4 * to_uint q{hr})) * W64.of_int 32) 2 _ _.
    - rewrite refill_off //.
      by smt().
    - by done.
    by rewrite refill_off.
  have ho1w3 : to_uint (zeroextu64 (get32d queue{hr} (4 * to_uint q{hr})) * W64.of_int 32 + W64.of_int 24)
             = 32 * to_uint (get32d queue{hr} (4 * to_uint q{hr})) + 24.
  - have := refill_offw (zeroextu64 (get32d queue{hr} (4 * to_uint q{hr})) * W64.of_int 32) 3 _ _.
    - rewrite refill_off //.
      by smt().
    - by done.
    by rewrite refill_off.
  rewrite ho0 ho0w2 ho0w3 ho1 ho1w2 ho1w3 hv /=.
  have hw2 : is_init
    (set64d
      (set64d
        (set64d
          (set64d
            b_work{hr} (32 * to_uint (get32d lchain{hr} (4 * j{hr})))
              (W64.of_int 18446744073709551615))
          (32 * to_uint (get32d lchain{hr} (4 * j{hr})) + 8) (W64.of_int 18446744073709551615))
        (32 * to_uint (get32d lchain{hr} (4 * j{hr})) + 16) (W64.of_int 18446744073709551615))
      (32 * to_uint (get32d lchain{hr} (4 * j{hr})) + 24) (W64.of_int 18446744073709551615))
    0 2176.
  - apply BI2176.is_init_set64d_mono.
    apply BI2176.is_init_set64d_mono.
    apply BI2176.is_init_set64d_mono.
    apply BI2176.is_init_set64d_mono.
    by exact hw.
  rewrite hw2 /=.
  split.
  - by smt().
  split.
  - split.
    - rewrite refill_and01.
      apply refill_qstep.
      - by smt().
      by smt().
    by smt().
  have hr1 := BI16.is_init_sub _ _ _ (j{hr} * 4) 4 hp _ _.
  - by smt().
  - by smt().
  have hr2 := BI16.is_init_sub _ _ _ (j{hr} * 4) 4 hs _ _.
  - by smt().
  - by smt().
  have hr3 := BI16.is_init_sub _ _ _ (j{hr} * 4) 4 hl _ _.
  - by smt().
  - by smt().
  have hr4 := BI128.is_init_sub _ _ _ (j{hr} * 32) 8 hc _ _.
  - by smt().
  - by smt().
  have hr5 := BI128.is_init_sub _ _ _ (j{hr} * 32 + 8) 8 hc _ _.
  - by smt().
  - by smt().
  have hr5w2 := BI128.is_init_sub _ _ _ (j{hr} * 32 + 16) 8 hc _ _.
  - by smt().
  - by smt().
  have hr5w3 := BI128.is_init_sub _ _ _ (j{hr} * 32 + 24) 8 hc _ _.
  - by smt().
  - by smt().
  have hr6 := BI272.is_init_sub _ _ _ (to_uint q{hr} * 4) 4 hqu _ _.
  - by smt(W32.to_uint_cmp).
  - by smt().
  have hr7 := BI272.is_init_sub _ _ _ (to_uint (get32d queue{hr} (4 * to_uint q{hr})) * 4) 4 hst _ _.
  - by smt(W32.to_uint_cmp).
  - by smt().
  have hr8 := BI272.is_init_sub _ _ _ (to_uint (get32d queue{hr} (4 * to_uint q{hr})) * 4) 4 hen _ _.
  - by smt(W32.to_uint_cmp).
  - by smt().
  have hr9 := BI2176.is_init_sub _ _ _ (32 * to_uint (get32d queue{hr} (4 * to_uint q{hr}))) 8 hw2 _ _.
  - by smt(W32.to_uint_cmp).
  - by smt().
  have hr10 := BI2176.is_init_sub _ _ _ (32 * to_uint (get32d queue{hr} (4 * to_uint q{hr})) + 8) 8 hw2 _ _.
  - by smt(W32.to_uint_cmp).
  - by smt().
  have hr10w2 := BI2176.is_init_sub _ _ _ (32 * to_uint (get32d queue{hr} (4 * to_uint q{hr})) + 16) 8 hw2 _ _.
  - by smt(W32.to_uint_cmp).
  - by smt().
  have hr10w3 := BI2176.is_init_sub _ _ _ (32 * to_uint (get32d queue{hr} (4 * to_uint q{hr})) + 24) 8 hw2 _ _.
  - by smt(W32.to_uint_cmp).
  - by smt().
  rewrite hr1 hr2 hr3 hr4 hr5 hr5w2 hr5w3 hr6 hr7 hr8 hr9 hr10 hr10w2 hr10w3 hqu hst hen /=.
  rewrite (BI128.is_init_set64d_mono _ _ _ _ hr5w2)
          (BI128.is_init_set64d_mono _ _ _ _ (BI128.is_init_set64d_mono _ _ _ _ hr5w3)) /=.
  split.
  - apply BI128.is_init_set64d_mono.
    apply BI128.is_init_set64d_mono.
    apply BI128.is_init_set64d_mono.
    apply BI128.is_init_set64d_mono.
    by exact hc.
  split.
  - apply BI16.is_init_set32d_mono.
    by exact hp.
  split.
  - apply BI16.is_init_set32d_mono.
    by exact hs.
  split.
  - apply BI16.is_init_set32d_mono.
    by exact hl.
  split.
  - by exact hqb.
  split.
  - move=> n hn.
    rewrite BArray16.get_set32E.
    - by smt().
    - by smt().
    case: (j{hr} = n) => hjn /=.
    - by smt().
    by smt().
  by smt(W32.to_uint_cmp).
wp.
ecall (__adrs_clone_proof param_2 b_param_1 param_1 (BArray32.init_arr (W8.of_int 255))).
wp.
ecall (__copy_nbytes_proof param_0 b_param_2 param (BArray32.init_arr (W8.of_int 255))).
wp.

(* the lanes start on the dummy chain *)
while (0 <= j <= 4 /\ is_init b_lpos 0 (4 * j) /\ is_init b_lstop 0 (4 * j)
       /\ is_init b_lchain 0 (4 * j) /\ is_init b_cur 0 (32 * j)
       /\ (forall n, 0 <= n < j => to_uint (BArray16.get32 lchain n) <= 67)
       /\ is_init b_work 0 2176 /\ is_init b_queue 0 272 /\ is_init b_st 0 272
       /\ is_init b_en 0 272 /\ to_uint nq_s <= 67 /\ q_s = W32.zero
       /\ (forall n, 0 <= n < 68 => to_uint (BArray272.get32 queue n) <= 67)
       /\ valid trace_wots_chains_refill_x4).
- unroll for ^while.
  wp.
  skip => &hr [[hj [hp [hs [hl [hc [hlb [hw [hqu [hst [hen [hn [hq0 [hqb hv]]]]]]]]]]]]] hlt].
  simplify.
  rewrite hv hw hqu hst hen hn hq0 /=.
  split.
  - by smt().
  split.
  - apply BI16.is_init_set32d_grow.
    - by smt().
    by smt().
  split.
  - apply BI16.is_init_set32d_grow.
    - by smt().
    by smt().
  split.
  - apply BI16.is_init_set32d_grow.
    - by smt().
    by smt().
  split.
  - apply BI128.is_init_set64d_grow.
    - apply BI128.is_init_set64d_grow.
      - apply BI128.is_init_set64d_grow.
        - apply BI128.is_init_set64d_grow.
          - by smt().
          by smt().
        by smt().
      by smt().
    by smt().
  split.
  - move=> n hn2.
    rewrite BArray16.get_set32E.
    - by smt().
    - by smt().
    case: (j{hr} = n) => hjn /=.
    - by done.
    by smt().
  split.
  - by exact hqb.
  by smt().

(* the work array: the chains, then the dummy chain *)
wp.
while (268 <= i <= 272 /\ is_init b_work 0 (8 * i)
       /\ is_init b_queue 0 272 /\ is_init b_st 0 272
       /\ is_init b_en 0 272 /\ to_uint nq_s <= 67 /\ q_s = W32.zero
       /\ (forall n, 0 <= n < 68 => to_uint (BArray272.get32 queue n) <= 67)
       /\ valid trace_wots_chains_refill_x4).
- auto => &hr [[hi [hw [hqu [hst [hen [hn [hq0 [hqb hv]]]]]]]] hlt] /=.
  rewrite hv hqu hst hen hn hq0 /=.
  split.
  - by smt().
  split.
  - apply BI2176.is_init_set64d_grow.
    - by smt().
    by smt().
  split.
  - by exact hqb.
  by smt().
wp.
while (0 <= i <= 268 /\ is_init b_work 0 (8 * i) /\ is_init b_chains 0 2144
       /\ is_init b_queue 0 272 /\ is_init b_st 0 272
       /\ is_init b_en 0 272 /\ to_uint nq_s <= 67 /\ q_s = W32.zero
       /\ (forall n, 0 <= n < 68 => to_uint (BArray272.get32 queue n) <= 67)
       /\ valid trace_wots_chains_refill_x4).
- auto => &hr [[hi [hw [hch [hqu [hst [hen [hn [hq0 [hqb hv]]]]]]]]] hlt] /=.
  rewrite hv hch hqu hst hen hn hq0 /=.
  split.
  - by smt().
  split.
  - apply BI2176.is_init_set64d_grow.
    - by smt().
    by smt().
  split.
  - by exact hqb.
  by smt().
wp.

(* the queue: nq <= i chains with steps so far, every entry a chain *)
while (0 <= i <= 67 /\ one = W32.one /\ to_uint nq <= i /\ is_init b_queue 0 272
       /\ is_init b_st 0 (4 * i) /\ is_init b_en 0 (4 * i) /\ is_init b_chains 0 2144
       /\ is_init b_start 0 268 /\ is_init b_stop 0 268
       /\ (forall n, 0 <= n < 68 => to_uint (BArray272.get32 queue n) <= 67)
       /\ valid trace_wots_chains_refill_x4).
- auto => &hr [[hi [h1 [hn [hqu [hst [hen [hch [hsa [hso [hqb hv]]]]]]]]]] hlt] /=.
  rewrite /SLH64.protect_32 h1 !W2u32.to_uint_zeroextu64 /=.
  rewrite hv hch hsa hso /=.
  split.
  - by smt().
  split.
  - have := refill_add01 nq{hr} (get32d start{hr} (4 * i{hr}) \ult get32d stop{hr} (4 * i{hr})) _.
    - by smt().
    by smt().
  split.
  - apply BI272.is_init_set32d_mono.
    by exact hqu.
  split.
  - apply BI272.is_init_set32d_grow.
    - by smt().
    by smt().
  split.
  - apply BI272.is_init_set32d_grow.
    - by smt().
    by smt().
  split.
  - move=> n hn2.
    rewrite BArray272.get_set32E.
    - by smt(W32.to_uint_cmp).
    - by smt().
    case: (to_uint nq{hr} = n) => hnn /=.
    - rewrite W32.of_uintK.
      by smt().
    by smt().
  by smt(W32.to_uint_cmp).
wp.
while (0 <= i <= 68 /\ is_init b_queue 0 (4 * i)
       /\ (forall n, 0 <= n < i => to_uint (BArray272.get32 queue n) <= 67)
       /\ is_init b_chains 0 2144 /\ is_init b_start 0 268 /\ is_init b_stop 0 268
       /\ valid trace_wots_chains_refill_x4).
- auto => &hr [[hi [hqu [hqb [hch [hsa [hso hv]]]]]] hlt] /=.
  rewrite hv hch hsa hso /=.
  split.
  - by smt().
  split.
  - apply BI272.is_init_set32d_grow.
    - by smt().
    by smt().
  split.
  - move=> n hn2.
    rewrite BArray272.get_set32E.
    - by smt().
    - by smt().
    case: (i{hr} = n) => hin /=.
    - by done.
    by smt().
  by smt().

(* the loops chain up *)
auto => &hr [[e1 [_ [e3 [_ [e5 [_ [e7 [_ [e9 _]]]]]]]]] [had [hpk [hso [hsa hch]]]]] /=.
rewrite -e1 -e3 -e5 -e7 -e9 had hpk hso hsa hch /=.
split.
- by smt().
move=> bq0 i0 qu0 t0 hi0 [hi0r [hbq [hqb0 hv0]]].
have hi36 : i0 = 68.
- by smt().
move: hbq hqb0.
rewrite hi36 /= => hbq hqb0.
rewrite hbq hv0 /=.
split.
- by exact hqb0.
move=> be0 bq1 bs0 i1 nq0 qu1 t1 hi1 [hi1r [hn0 [hbq1 [hbs [hbe [hqb1 hv1]]]]]].
have hi35 : i1 = 67.
- by smt().
move: hbs hbe.
rewrite hi35 /= => hbs hbe.
have hnq : to_uint nq0 <= 67.
- by smt().
have hqb2 : forall n, 0 <= n < 68 =>
  to_uint (get32d (set32d qu1 (4 * to_uint (zeroextu64 nq0)) (W32.of_int 67)) (4 * n)) <= 67.
- move=> n hn.
  rewrite BArray272.get_set32E.
  - by smt(W32.to_uint_cmp W2u32.to_uint_zeroextu64).
  - by smt(W2u32.to_uint_zeroextu64).
  case: (to_uint (zeroextu64 nq0) = n) => hn2 /=.
  - by done.
  by smt().
have hbq2 : is_init (set32d bq1 (to_uint (zeroextu64 nq0) * 4) (W32.of_int 4294967295)) 0 272.
- apply BI272.is_init_set32d_mono.
  by exact hbq1.
rewrite hbq2 hbs hbe hnq hv1 W2u32.to_uint_zeroextu64 /=.
move: hqb2.
rewrite W2u32.to_uint_zeroextu64 => hqb2.
split.
- split.
  - by exact hqb2.
  by smt(W32.to_uint_cmp).
move=> bw0 i2 t2 hi2 [hi2r [hbw0 [_ hv2]]].
have hi70 : i2 = 268.
- by smt().
move: hbw0.
rewrite hi70 /= => hbw0.
rewrite hbw0 hv2 /=.
split.
- by exact hqb2.
move=> bw1 i3 t3 hi3 [hi3r [hbw1 [_ hv3]]].
have hi72 : i3 = 272.
- by smt().
move: hbw1.
rewrite hi72 /= => hbw1.
rewrite hbw1 hv3 /=.
split.
- split.
  - by smt().
  by exact hqb2.
move=> bc0 bl0 bp0 bs1 j0 lc0 t4 hj0 [hj0r [hbp [hbs1 [hbl [hbc [hlb0 [_ hv4]]]]]]].
have hj4 : j0 = 4.
- by smt().
move: hbp hbs1 hbl hbc hlb0.
rewrite hj4 /= => hbp hbs1 hbl hbc hlb0.
move=> r0 [hr0 hvr0] r1 [hr1 hvr1].
rewrite hbp hbs1 hbl hbc hv4 hvr0 hr0 hvr1 hr1 /=.
split.
- split.
  - by smt(W32.to_uint_cmp).
  split.
  - by exact hqb2.
  by exact hlb0.
by smt().
qed.

lemma __wots_chains_refill_x4_proof _chains _b_chains _start _b_start _stop _b_stop _pkseed _b_pkseed _adrs _b_adrs :
  __wots_chains_refill_x4_spec _chains _b_chains _start _b_start _stop _b_stop _pkseed _b_pkseed _adrs _b_adrs.
proof.
hint +safety.
rewrite /__wots_chains_refill_x4_spec.
proc.
wp.
ecall (wots_chains_refill_x4_proof param_3 (BArray2144.init_arr (W8.of_int 255)) param_2 (BArray268.init_arr (W8.of_int 255)) param_1 (BArray268.init_arr (W8.of_int 255)) param_0 (BArray32.init_arr (W8.of_int 255)) param (BArray32.init_arr (W8.of_int 255))).
by auto.
qed.

lemma wots_sk_x4_proof _chains _b_chains _skseed _b_skseed _pkseed _b_pkseed _skadrs _b_skadrs :
  wots_sk_x4_spec _chains _b_chains _skseed _b_skseed _pkseed _b_pkseed _skadrs _b_skadrs.
proof.
hint +safety.
rewrite /wots_sk_x4_spec.
proc.

(* copy the 268 secret chain words into chains *)
while (0 <= i <= 268 /\ BArray2144.is_init b_chains 0 (8 * i)
       /\ BArray2176.is_init b_work 0 2176 /\ valid trace_wots_sk_x4).
- auto => &hr [[[hi0 hi1] [hc [hw hv]]] hl] /=.
  rewrite hw hv /=.
  split.
  - by smt().
  split.
  - apply BI2144.is_init_set64d_grow.
    - by rewrite /= hc.
    by smt().
  split.
  - split.
    - by smt().
    by apply (BI2176.is_init_sub _ 0 2176 _ _ hw) => /#.
  by smt().

(* the 17 batches of 4 secret values: work fills up 128 bytes at a time *)
wp.
while (to_uint batch <= 17 /\ BArray2176.is_init b_work 0 (to_uint batch * 128)
       /\ BArray128.is_init b_seeds 0 128 /\ valid trace_wots_sk_x4).
- unroll for ^while.
  wp.
  ecall (thash_x4_n__thash_x4_proof param_9 b_param_1 param_8 b_param_0 param_7 (BArray32.init_arr (W8.of_int 255)) param_6 (BArray32.init_arr (W8.of_int 255)) param_5 b_param).
  auto => &hr [[hb [hw [hs hv]]] hc] /=.
  rewrite W64.ultE /= in hc.
  have [hba0 _] := W64.to_uint_cmp batch{hr}.
  have hm : to_uint (batch{hr} * W64.of_int 128) = to_uint batch{hr} * 128.
  - by rewrite W64.to_uintM_small /= /#.
  have hb1 : to_uint (batch{hr} + W64.one) = to_uint batch{hr} + 1.
  - by rewrite W64.to_uintD_small /= /#.
  rewrite hm hb1 hs hv /=.
  move=> r [hr2 hr3].
  rewrite hr2 hr3 /=.
  split.
  - by smt().
  rewrite SBI2176_128.is_init_set_sub_in //=.
  - by smt().
  - by smt().
  - by smt().
  - by smt().
  have hz : (to_uint batch{hr} + 1) * 128 - (to_uint batch{hr} * 128 + 128) = 0 by ring.
  rewrite hz (BI2176.is_init_le0 _ _ 0) // hw /=.
  by smt().

(* the 4 copies of the secret seed *)
wp.
while (0 <= j <= 4 /\ BArray128.is_init b_seeds 0 (32 * j) /\ valid trace_wots_sk_x4).
- wp.
  ecall (__copy_nbytes_proof param_4 b_param_2 param_3 (BArray32.init_arr (W8.of_int 255))).
  auto => &hr [[[hj0 hj1] [hs hv]] hc] /=.
  rewrite hv /=.
  move=> r [hr2 hr3].
  rewrite hr2 hr3 /=.
  split.
  - by smt().
  rewrite SBI128_32.is_init_set_sub_in //=.
  - by smt().
  - by smt().
  - by smt().
  - by smt().
  have hz : 32 * (j{hr} + 1) - (j{hr} * 32 + 32) = 0 by ring.
  have hjc : j{hr} * 32 = 32 * j{hr} by ring.
  rewrite hz (BI128.is_init_le0 _ _ 0) // hjc hs /=.
  by smt().

(* the public seed and the address *)
wp.
ecall (__adrs_clone_proof param_2 b_param_3 param_1 (BArray32.init_arr (W8.of_int 255))).
wp.
ecall (__copy_nbytes_proof param_0 b_param_4 param (BArray32.init_arr (W8.of_int 255))).
auto => />.
move=> _ _ _ _ _ _ _ _ _ s0 j0 _ hj0 _ hj1 hs0 _.
have hj4 : j0 = 4 by smt().
split.
- move: hs0.
  rewrite hj4.
  by done.
move=> w0 b0 _ hb0 hb1 hw0 _ _.
rewrite W64.ultE /= in hb0.
have hb13 : to_uint b0 = 17 by smt().
split.
- move: hw0.
  rewrite hb13.
  by done.
move=> c0 i0 _ hi0 _ hi1 hc0 _ _.
have hi153 : i0 = 268 by smt().
move: hc0.
rewrite hi153.
by done.
qed.

lemma __wots_sk_x4_proof _chains _b_chains _skseed _b_skseed _pkseed _b_pkseed _skadrs _b_skadrs :
  __wots_sk_x4_spec _chains _b_chains _skseed _b_skseed _pkseed _b_pkseed _skadrs _b_skadrs.
proof.
hint +safety.
rewrite /__wots_sk_x4_spec.
proc.
wp.
ecall (wots_sk_x4_proof param_2 b_param param_1 (BArray32.init_arr (W8.of_int 255)) param_0 (BArray32.init_arr (W8.of_int 255)) param (BArray32.init_arr (W8.of_int 255))).
by auto.
qed.

lemma wots_leaves_x4_proof _leaves _b_leaves _skseed _b_skseed _pkseed _b_pkseed _adrs _b_adrs _idx :
  wots_leaves_x4_spec _leaves _b_leaves _skseed _b_skseed _pkseed _b_pkseed _adrs _b_adrs _idx.
proof.
hint +safety.
rewrite /wots_leaves_x4_spec.
proc.

(* the closing t_len_x4 call needs all of pks *)
wp.
ecall (t_len_x4_proof param_39 b_param_1 param_38 b_param_0 param_37 (BArray32.init_arr (W8.of_int 255)) param_36 (BArray32.init_arr (W8.of_int 255)) param_35 b_param).

(* the 67 chains: each fills 32 more bytes of the four 2144-byte rows of pks *)
wp.
while (to_uint chain <= 67 /\ BArray48.is_init b_wh 32 16 /\ BArray16.is_init b_kp 0 16
       /\ BArray128.is_init b_seeds 0 128
       /\ BArray8576.is_init b_pks 0 (32 * to_uint chain)
       /\ BArray8576.is_init b_pks 2144 (32 * to_uint chain)
       /\ BArray8576.is_init b_pks 4288 (32 * to_uint chain)
       /\ BArray8576.is_init b_pks 6432 (32 * to_uint chain)
       /\ valid trace_wots_leaves_x4).
- wp.
  unroll for 36.
  unroll for 42.
  unroll for 40.
  unroll for 38.
  unroll for 36.
  wp.
  ecall (thash_x4_n_kp__thash_x4_proof param_34 b_param_3 param_33 (BArray128.init_arr (W8.of_int 255)) param_32 (BArray32.init_arr (W8.of_int 255)) param_31 (BArray32.init_arr (W8.of_int 255)) param_30 b_param_2).
  unroll for 19.
  wp.

  (* the 14 double steps of the chain: all of wh stays initialised *)
  while (to_uint chain < 67 /\ BArray48.is_init b_wh 0 48 /\ BArray16.is_init b_kp 0 16
         /\ BArray128.is_init b_seeds 0 128
         /\ BArray8576.is_init b_pks 0 (32 * to_uint chain)
         /\ BArray8576.is_init b_pks 2144 (32 * to_uint chain)
         /\ BArray8576.is_init b_pks 4288 (32 * to_uint chain)
         /\ BArray8576.is_init b_pks 6432 (32 * to_uint chain)
         /\ valid trace_wots_leaves_x4).
  - unroll for 18.
    wp.
    ecall (thash_x4_n_kp__thash_x4_proof param_29 (BArray128.init_arr (W8.of_int 255)) param_28 (BArray128.init_arr (W8.of_int 255)) param_27 (BArray32.init_arr (W8.of_int 255)) param_26 (BArray32.init_arr (W8.of_int 255)) param_25 b_param_4).
    wp.
    ecall (thash_x4_n_kp__thash_x4_proof param_24 b_param_6 param_23 (BArray128.init_arr (W8.of_int 255)) param_22 (BArray32.init_arr (W8.of_int 255)) param_21 (BArray32.init_arr (W8.of_int 255)) param_20 b_param_5).
    unroll for 2.
    auto => &hr [[hc [hw [hk [hs [h0 [h1 [h2 [h3 hv]]]]]]]] _] /=.
    have hwe : (((BArray48.is_init b_wh{hr} 0 4 /\ BArray48.is_init b_wh{hr} 8 4)
                 /\ BArray48.is_init b_wh{hr} 16 4) /\ BArray48.is_init b_wh{hr} 24 4)
               /\ BArray48.is_init b_wh{hr} 32 16.
    - by do !split; apply (BI48.is_init_sub _ 0 48 _ _ hw).
    rewrite hwe hk hs h0 h1 h2 h3 hv hc /=.
    move=> r0 [hr0 hr0v].
    rewrite hr0 hr0v /=.
    move=> r1 [hr1 hr1v].
    by rewrite hr1 hr1v.

  (* the first hash of the chain, after all 8 words of wh are written *)
  wp.
  ecall (thash_x4_n_kp__thash_x4_proof param_19 b_param_9 param_18 b_param_8 param_17 (BArray32.init_arr (W8.of_int 255)) param_16 (BArray32.init_arr (W8.of_int 255)) param_15 b_param_7).
  unroll for 2.
  auto => &hr [[hc [hw [hk [hs [h0 [h1 [h2 [h3 hv]]]]]]]] hlt] /=.
  rewrite W32.ultE /= in hlt.
  have [hc0 _] := W32.to_uint_cmp chain{hr}.
  have ho : to_uint (zeroextu64 chain{hr} * W64.of_int 32) = 32 * to_uint chain{hr}.
  - by rewrite W64.to_uintM_small W2u32.to_uint_zeroextu64 /= /#.
  have ho8 : to_uint (zeroextu64 chain{hr} * W64.of_int 32 + W64.of_int 8)
              = 32 * to_uint chain{hr} + 8.
  - by rewrite W64.to_uintD_small ho /= /#.
  have ho16 : to_uint (zeroextu64 chain{hr} * W64.of_int 32 + W64.of_int 16)
              = 32 * to_uint chain{hr} + 16.
  - by rewrite W64.to_uintD_small ho /= /#.
  have ho24 : to_uint (zeroextu64 chain{hr} * W64.of_int 32 + W64.of_int 24)
              = 32 * to_uint chain{hr} + 24.
  - by rewrite W64.to_uintD_small ho /= /#.
  have h2144 : to_uint (W64.of_int 2144 + zeroextu64 chain{hr} * W64.of_int 32)
               = 2144 + 32 * to_uint chain{hr}.
  - by rewrite W64.to_uintD_small ho /= /#.
  have h2152 : to_uint (W64.of_int 2144 + zeroextu64 chain{hr} * W64.of_int 32 + W64.of_int 8)
               = 2144 + 32 * to_uint chain{hr} + 8.
  - by rewrite W64.to_uintD_small h2144 /= /#.
  have h2160 : to_uint (W64.of_int 2144 + zeroextu64 chain{hr} * W64.of_int 32 + W64.of_int 16)
               = 2144 + 32 * to_uint chain{hr} + 16.
  - by rewrite W64.to_uintD_small h2144 /= /#.
  have h2168 : to_uint (W64.of_int 2144 + zeroextu64 chain{hr} * W64.of_int 32 + W64.of_int 24)
               = 2144 + 32 * to_uint chain{hr} + 24.
  - by rewrite W64.to_uintD_small h2144 /= /#.
  have h4288 : to_uint (W64.of_int 4288 + zeroextu64 chain{hr} * W64.of_int 32)
               = 4288 + 32 * to_uint chain{hr}.
  - by rewrite W64.to_uintD_small ho /= /#.
  have h4296 : to_uint (W64.of_int 4288 + zeroextu64 chain{hr} * W64.of_int 32 + W64.of_int 8)
               = 4288 + 32 * to_uint chain{hr} + 8.
  - by rewrite W64.to_uintD_small h4288 /= /#.
  have h4304 : to_uint (W64.of_int 4288 + zeroextu64 chain{hr} * W64.of_int 32 + W64.of_int 16)
               = 4288 + 32 * to_uint chain{hr} + 16.
  - by rewrite W64.to_uintD_small h4288 /= /#.
  have h4312 : to_uint (W64.of_int 4288 + zeroextu64 chain{hr} * W64.of_int 32 + W64.of_int 24)
               = 4288 + 32 * to_uint chain{hr} + 24.
  - by rewrite W64.to_uintD_small h4288 /= /#.
  have h6432 : to_uint (W64.of_int 6432 + zeroextu64 chain{hr} * W64.of_int 32)
               = 6432 + 32 * to_uint chain{hr}.
  - by rewrite W64.to_uintD_small ho /= /#.
  have h6440 : to_uint (W64.of_int 6432 + zeroextu64 chain{hr} * W64.of_int 32 + W64.of_int 8)
               = 6432 + 32 * to_uint chain{hr} + 8.
  - by rewrite W64.to_uintD_small h6432 /= /#.
  have h6448 : to_uint (W64.of_int 6432 + zeroextu64 chain{hr} * W64.of_int 32 + W64.of_int 16)
               = 6432 + 32 * to_uint chain{hr} + 16.
  - by rewrite W64.to_uintD_small h6432 /= /#.
  have h6456 : to_uint (W64.of_int 6432 + zeroextu64 chain{hr} * W64.of_int 32 + W64.of_int 24)
               = 6432 + 32 * to_uint chain{hr} + 24.
  - by rewrite W64.to_uintD_small h6432 /= /#.
  have hc1 : to_uint (chain{hr} + W32.one) = to_uint chain{hr} + 1.
  - by rewrite W32.to_uintD_small /= /#.
  rewrite ho ho8 ho16 ho24 h2144 h2152 h2160 h2168 h4288 h4296 h4304 h4312 h6432 h6440 h6448 h6456 hc1 hs hw hk hv h0 h1 h2 h3 hlt /=.
  move=> r0 [hr0 hr0v].
  rewrite hr0 hr0v /=.
  move=> w0 p0 t0 _ [hw0 ht0].
  have hwe : (((BArray48.is_init w0 0 4 /\ BArray48.is_init w0 8 4)
               /\ BArray48.is_init w0 16 4) /\ BArray48.is_init w0 24 4)
             /\ BArray48.is_init w0 32 16.
  - by do !split; apply (BI48.is_init_sub _ 0 48 _ _ hw0).
  rewrite hwe /=.
  move=> r1 [hr1 hr1v].
  rewrite hr1 hr1v ht0 /=.
  have hw32 : BArray48.is_init w0 32 16 by smt().
  rewrite hw32 /=.
  split.
  - by smt().

  (* each row grows by its own four writes; the other twelve writes keep it *)
  split.
  - do 12! apply BI8576.is_init_set64d_mono.
    apply BI8576.is_init_set64d_grow.
    - apply BI8576.is_init_set64d_grow.
      - apply BI8576.is_init_set64d_grow.
        - apply BI8576.is_init_set64d_grow.
          - by smt().
          by smt().
        by smt().
      by smt().
    by smt().
  split.
  - do 8! apply BI8576.is_init_set64d_mono.
    apply BI8576.is_init_set64d_grow.
    - apply BI8576.is_init_set64d_grow.
      - apply BI8576.is_init_set64d_grow.
        - apply BI8576.is_init_set64d_grow.
          - do 4! apply BI8576.is_init_set64d_mono.
            by smt().
          by smt().
        by smt().
      by smt().
    by smt().
  split.
  - do 4! apply BI8576.is_init_set64d_mono.
    apply BI8576.is_init_set64d_grow.
    - apply BI8576.is_init_set64d_grow.
      - apply BI8576.is_init_set64d_grow.
        - apply BI8576.is_init_set64d_grow.
          - do 8! apply BI8576.is_init_set64d_mono.
            by smt().
          by smt().
        by smt().
      by smt().
    by smt().
  split.
  - apply BI8576.is_init_set64d_grow.
    - apply BI8576.is_init_set64d_grow.
      - apply BI8576.is_init_set64d_grow.
        - apply BI8576.is_init_set64d_grow.
          - do 12! apply BI8576.is_init_set64d_mono.
            by smt().
          by smt().
        by smt().
      by smt().
    by smt().
  by smt().

(* key pair words of wh and kp, then the three addresses *)
wp.
unroll for 174.
wp.
ecall (__adrs_set_type_and_clear_proof param_14 (BArray32.init_arr (W8.of_int 255)) param_13).
wp.
ecall (__adrs_clone_proof param_12 b_param_10 param_11 (BArray32.init_arr (W8.of_int 255))).
wp.
ecall (__adrs_set_type_and_clear_proof param_10 (BArray32.init_arr (W8.of_int 255)) param_9).
wp.
ecall (__adrs_clone_proof param_8 b_param_11 param_7 (BArray32.init_arr (W8.of_int 255))).
wp.
ecall (__adrs_set_type_and_clear_proof param_6 (BArray32.init_arr (W8.of_int 255)) param_5).
wp.
ecall (__adrs_clone_proof param_4 b_param_12 param_3 (BArray32.init_arr (W8.of_int 255))).

(* the 4 copies of the secret seed *)
wp.
while (0 <= l <= 4 /\ BArray128.is_init b_seeds 0 (32 * l) /\ valid trace_wots_leaves_x4).
- wp.
  ecall (__copy_nbytes_proof param_2 b_param_13 param_1 (BArray32.init_arr (W8.of_int 255))).
  auto => &hr [[[hj0 hj1] [hs hv]] hc] /=.
  rewrite hv /=.
  move=> r [hr2 hr3].
  rewrite hr2 hr3 /=.
  split.
  - by smt().
  rewrite SBI128_32.is_init_set_sub_in //=.
  - by smt().
  - by smt().
  - by smt().
  - by smt().
  have hz : 32 * (l{hr} + 1) - (l{hr} * 32 + 32) = 0 by ring.
  have hjc : l{hr} * 32 = 32 * l{hr} by ring.
  rewrite hz (BI128.is_init_le0 _ _ 0) // hjc hs /=.
  by smt().

(* the public seed *)
wp.
ecall (__copy_nbytes_proof param_0 b_param_14 param (BArray32.init_arr (W8.of_int 255))).
auto => />.
move=> _ _ _ _ _ _ s0 l0 _ hl0 _ hl1 hs0 _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _.
have hl4 : l0 = 4 by smt().
split.
- move: hs0.
  rewrite hl4.
  by done.
move=> p0 _ c0 _ hc0 hc1 _ _ hp0 hp1 hp2 hp3 _.
rewrite W32.ultE /= in hc0.
have hc51 : to_uint c0 = 67 by smt().
move: hp0 hp1 hp2 hp3.
rewrite hc51 /=.
rewrite /is_init.
move=> hp0 hp1 hp2 hp3 j hj hj1.
by smt().
qed.

lemma __wots_leaves_x4_proof _leaves _b_leaves _skseed _b_skseed _pkseed _b_pkseed _adrs _b_adrs _idx :
  __wots_leaves_x4_spec _leaves _b_leaves _skseed _b_skseed _pkseed _b_pkseed _adrs _b_adrs _idx.
proof.
hint +safety.
rewrite /__wots_leaves_x4_spec.
proc.
wp.
ecall (wots_leaves_x4_proof param_3 b_param param_2 (BArray32.init_arr (W8.of_int 255)) param_1 (BArray32.init_arr (W8.of_int 255)) param_0 (BArray32.init_arr (W8.of_int 255)) param).
by auto.
qed.

lemma wots_pkgen_proof _pk _b_pk _skseed _b_skseed _pkseed _b_pkseed _adrs _b_adrs :
  wots_pkgen_spec _pk _b_pk _skseed _b_skseed _pkseed _b_pkseed _adrs _b_adrs.
proof.
hint +safety.
rewrite /wots_pkgen_spec.
proc.
wp.
ecall (__T_len_proof param_21 b_param param_20 (BArray32.init_arr (W8.of_int 255)) param_19 (BArray32.init_arr (W8.of_int 255)) param_18 (BArray2144.init_arr (W8.of_int 255))).
wp.
ecall (__adrs_set_key_pair_addr_proof param_17 (BArray32.init_arr (W8.of_int 255)) param_16).
wp.
ecall (__adrs_get_key_pair_addr_proof param_15 (BArray32.init_arr (W8.of_int 255))).
wp.
ecall (__adrs_set_type_and_clear_proof param_14 (BArray32.init_arr (W8.of_int 255)) param_13).
wp.
ecall (__wots_chains_x4_proof param_12 (BArray2144.init_arr (W8.of_int 255)) param_11 (BArray32.init_arr (W8.of_int 255)) param_10 (BArray32.init_arr (W8.of_int 255))).
wp.
ecall (__wots_sk_x4_proof param_9 b_param_0 param_8 (BArray32.init_arr (W8.of_int 255)) param_7 (BArray32.init_arr (W8.of_int 255)) param_6 (BArray32.init_arr (W8.of_int 255))).
wp.
ecall (__adrs_set_key_pair_addr_proof param_5 (BArray32.init_arr (W8.of_int 255)) param_4).
wp.
ecall (__adrs_get_key_pair_addr_proof param_3 (BArray32.init_arr (W8.of_int 255))).
wp.
ecall (__adrs_set_type_and_clear_proof param_2 (BArray32.init_arr (W8.of_int 255)) param_1).
wp.
ecall (__adrs_clone_proof param_0 b_param_1 param (BArray32.init_arr (W8.of_int 255))).
by auto.
qed.

lemma __wots_pkgen_proof _pk _b_pk _skseed _b_skseed _pkseed _b_pkseed _adrs _b_adrs :
  __wots_pkgen_spec _pk _b_pk _skseed _b_skseed _pkseed _b_pkseed _adrs _b_adrs.
proof.
hint +safety.
rewrite /__wots_pkgen_spec.
proc.
wp.
ecall (wots_pkgen_proof param_2 b_param param_1 (BArray32.init_arr (W8.of_int 255)) param_0 (BArray32.init_arr (W8.of_int 255)) param (BArray32.init_arr (W8.of_int 255))).
by auto.
qed.

lemma wots_sign_proof _sig_wots _b_sig_wots _m _b_m _skseed _b_skseed _pkseed _b_pkseed _adrs _b_adrs :
  wots_sign_spec _sig_wots _b_sig_wots _m _b_m _skseed _b_skseed _pkseed _b_pkseed _adrs _b_adrs.
proof.
hint +safety.
rewrite /wots_sign_spec.
proc.
unroll for ^while.
wp.
ecall (__wots_chains_refill_x4_proof param_16 (BArray2144.init_arr (W8.of_int 255)) param_15 b_param param_14 (BArray268.init_arr (W8.of_int 255)) param_13 (BArray32.init_arr (W8.of_int 255)) param_12 (BArray32.init_arr (W8.of_int 255))).
wp.
ecall (__wots_sk_x4_proof param_11 b_param_0 param_10 (BArray32.init_arr (W8.of_int 255)) param_9 (BArray32.init_arr (W8.of_int 255)) param_8 (BArray32.init_arr (W8.of_int 255))).
wp.
ecall (__adrs_set_key_pair_addr_proof param_7 (BArray32.init_arr (W8.of_int 255)) param_6).
wp.
ecall (__adrs_get_key_pair_addr_proof param_5 (BArray32.init_arr (W8.of_int 255))).
wp.
ecall (__adrs_set_type_and_clear_proof param_4 (BArray32.init_arr (W8.of_int 255)) param_3).
wp.
ecall (__adrs_clone_proof param_2 b_param_1 param_1 (BArray32.init_arr (W8.of_int 255))).
wp.
ecall (__chain_lengths_proof param_0 b_param_2 param (BArray32.init_arr (W8.of_int 255))).
by auto.
qed.

lemma __wots_sign_proof _sig_wots _b_sig_wots _m _b_m _skseed _b_skseed _pkseed _b_pkseed _adrs _b_adrs :
  __wots_sign_spec _sig_wots _b_sig_wots _m _b_m _skseed _b_skseed _pkseed _b_pkseed _adrs _b_adrs.
proof.
hint +safety.
rewrite /__wots_sign_spec.
proc.
wp.
ecall (wots_sign_proof param_3 b_param param_2 (BArray32.init_arr (W8.of_int 255)) param_1 (BArray32.init_arr (W8.of_int 255)) param_0 (BArray32.init_arr (W8.of_int 255)) param (BArray32.init_arr (W8.of_int 255))).
by auto.
qed.

lemma wots_pkfromsig_proof _pk_wots _b_pk_wots _sig_wots _b_sig_wots _m _b_m _pkseed _b_pkseed _adrs _b_adrs :
  wots_pkfromsig_spec _pk_wots _b_pk_wots _sig_wots _b_sig_wots _m _b_m _pkseed _b_pkseed _adrs _b_adrs.
proof.
hint +safety.
rewrite /wots_pkfromsig_spec.
proc.
wp.
ecall (__T_len_proof param_16 b_param param_15 (BArray32.init_arr (W8.of_int 255)) param_14 (BArray32.init_arr (W8.of_int 255)) param_13 (BArray2144.init_arr (W8.of_int 255))).
wp.
ecall (__adrs_set_key_pair_addr_proof param_12 (BArray32.init_arr (W8.of_int 255)) param_11).
wp.
ecall (__adrs_get_key_pair_addr_proof param_10 (BArray32.init_arr (W8.of_int 255))).
wp.
ecall (__adrs_set_type_and_clear_proof param_9 (BArray32.init_arr (W8.of_int 255)) param_8).
wp.
ecall (__adrs_clone_proof param_7 b_param_0 param_6 (BArray32.init_arr (W8.of_int 255))).
wp.
ecall (__wots_chains_refill_x4_proof param_5 b_param_2 param_4 (BArray268.init_arr (W8.of_int 255)) param_3 b_param_1 param_2 (BArray32.init_arr (W8.of_int 255)) param_1 (BArray32.init_arr (W8.of_int 255))).
wp.

(* every chain stops at position 15: stop is written word by word *)
while (0 <= j <= 67 /\ BArray268.is_init b_stop 0 (4 * j) /\ BArray2144.is_init b_sigvals 0 2144
       /\ valid trace_wots_pkfromsig).
- auto => &hr [[[hj0 hj1] [hs [hv hval]]] hlt] /=.
  rewrite hval hv /=.
  split.
  - by smt().
  split.
  - apply BI268.is_init_set32d_grow.
    - by rewrite (_ : j{hr} * 4 = 4 * j{hr}) 1:/#.
    by smt().
  by smt().
wp.

(* the signature is copied byte by byte into sigvals *)
while (0 <= j <= 2144 /\ BArray2144.is_init b_sigvals 0 j /\ valid trace_wots_pkfromsig).
- auto => &hr [[[hj0 hj1] [hs hval]] hlt] /=.
  rewrite hval /=.
  split.
  - by smt().
  split.
  - apply BI2144.is_init_set8_grow.
    - by rewrite /= hs.
    by done.
  by smt().
wp.
ecall (__chain_lengths_proof param_0 b_param_3 param (BArray32.init_arr (W8.of_int 255))).
auto => />.
move=> _ _ _ _ r _ _ b j t hj _ hj1 hb _.
have e : j = 2144 by smt().
rewrite -e hb /=.
move=> s k t1 hk _ hk1 hs _.
have e1 : 268 = 4 * k by smt().
by rewrite e1.
qed.

lemma __wots_pkfromsig_proof _pk_wots _b_pk_wots _sig_wots _b_sig_wots _m _b_m _pkseed _b_pkseed _adrs _b_adrs :
  __wots_pkfromsig_spec _pk_wots _b_pk_wots _sig_wots _b_sig_wots _m _b_m _pkseed _b_pkseed _adrs _b_adrs.
proof.
hint +safety.
rewrite /__wots_pkfromsig_spec.
proc.
wp.
ecall (wots_pkfromsig_proof param_3 b_param param_2 (BArray2144.init_arr (W8.of_int 255)) param_1 (BArray32.init_arr (W8.of_int 255)) param_0 (BArray32.init_arr (W8.of_int 255)) param (BArray32.init_arr (W8.of_int 255))).
by auto.
qed.

(* ---- slhdsa/avx2/sct/common/xmss/xmss_shake.jinc ---- *)

lemma __tree_label_proof _i _z :
  __tree_label_spec _i _z.
proof.
hint +safety.
rewrite /__tree_label_spec.
proc.
auto => &hr [[-> ->] hpre] /=.
move: hpre => [_ [_ [hz hi]]].
have [hz0 _] := W32.to_uint_cmp z{hr}.
have [hi0 _] := W32.to_uint_cmp i{hr}.

(* the two powers of 2: 2^(h' + 1) = 512 and 2^(h' + 1 - z) *)
have he2 : to_uint (W32.of_int 9 - z{hr}) = 9 - to_uint z{hr}.
- rewrite W32.to_uintB.
  - by rewrite W32.uleE /= /#.
  by done.
have hp1 := shl1_64 (W32.of_int 9) _.
- by done.
have hp2 := shl1_64 (W32.of_int 9 - z{hr}) _.
- by rewrite he2 /#.
rewrite /= in hp1.
rewrite he2 in hp2.
rewrite !W2u32.to_uint_zeroextu64 hz hi /=.
rewrite /(`<<`) /=.
move: hi.
rewrite /(`<<`) /=.
have -> /= : 0 <= 9 - to_uint z{hr} by smt().
have -> /= : 0 <= 8 - to_uint z{hr} by smt().
move=> hi.
have hx : 2 ^ (9 - to_uint z{hr}) = 2 * 2 ^ (8 - to_uint z{hr}).
- rewrite (_ : 9 - to_uint z{hr} = (8 - to_uint z{hr}) + 1) 1:/# exprS 1:/#.
  by ring.
have h8 : 2 ^ (8 - to_uint z{hr}) <= 256.
- have h : 2 ^ (8 - to_uint z{hr}) <= 2 ^ 8.
  - apply StdOrder.IntOrder.ler_weexpn2l => /#.
  move: h.
  by rewrite (_ : 2 ^ 8 = 256) 1://.
have h1 : 1 <= 2 ^ (8 - to_uint z{hr}).
- by apply StdOrder.IntOrder.exprn_ege1 => /#.

(* the difference does not wrap, nor does adding i *)
have hsub : to_uint ((SHL_64 W64.one (truncateu8 (W32.of_int 9))).`6
                     - (SHL_64 W64.one (truncateu8 (W32.of_int 9 - z{hr}))).`6)
            = 512 - 2 ^ (9 - to_uint z{hr}).
- rewrite W64.to_uintB.
  - rewrite W64.uleE hp1 hp2.
    by smt().
  by rewrite hp1 hp2.
rewrite W64.to_uintD_small hsub W2u32.to_uint_zeroextu64.
- by smt().
by smt().
qed.

lemma pow2_small k : 0 <= k <= 10 =>
  2 ^ k = if k = 0 then 1 else if k = 1 then 2 else if k = 2 then 4
          else if k = 3 then 8 else if k = 4 then 16 else if k = 5 then 32
          else if k = 6 then 64 else if k = 7 then 128 else if k = 8 then 256
          else if k = 9 then 512 else 1024.
proof.
move=> hk.
have : k = 0 \/ k = 1 \/ k = 2 \/ k = 3 \/ k = 4 \/ k = 5 \/ k = 6 \/ k = 7
       \/ k = 8 \/ k = 9 \/ k = 10 by smt().
by move=> [|[|[|[|[|[|[|[|[|[|]]]]]]]]]] ->.
qed.

lemma shl1E k : 0 <= k => 1 `<<` k = 2 ^ k.
proof.
move=> hk.
by rewrite /(`<<`) hk.
qed.

(* the state of the node loop of xmss_node: the layers below `layer` are
   done, and of `layer` the nodes below (i, z) from 2^(z - layer) * i up to
   `node`; the node address is that of (i, z) once it is written *)
op xmss_node_inv (z i layer rightmost node : W32.t) (node_addr : W64.t)
                 (f : BArray16352.t) =
  to_uint z <= 8 /\ to_uint i < 2 ^ (8 - to_uint z)
  /\ to_uint layer <= to_uint z
  /\ (forall l, 0 <= l < to_uint layer =>
        BArray16352.is_init f
          (32 * (512 - 2 ^ (9 - l) + 2 ^ (to_uint z - l) * to_uint i))
          (32 * 2 ^ (to_uint z - l)))
  /\ to_uint rightmost = 2 ^ (to_uint z - to_uint layer) * (to_uint i + 1)
  /\ 2 ^ (to_uint z - to_uint layer) * to_uint i <= to_uint node
  /\ to_uint node <= to_uint rightmost
  /\ BArray16352.is_init f
       (32 * (512 - 2 ^ (9 - to_uint layer) + 2 ^ (to_uint z - to_uint layer) * to_uint i))
       (32 * (to_uint node - 2 ^ (to_uint z - to_uint layer) * to_uint i))
  /\ (to_uint layer = to_uint z =>
      2 ^ (to_uint z - to_uint layer) * to_uint i < to_uint node =>
      to_uint node_addr = 32 * (512 - 2 ^ (9 - to_uint z) + to_uint i)).

(* one step of the node loop: c more nodes of the layer written (the flat
   tree only gains initialised bytes), and the node address set to that of
   (i, z) when the layer is z *)
lemma xmss_node_inv_step z i layer rightmost node node_addr (f f' : BArray16352.t)
                         c (n' : W32.t) (a' : W64.t) :
  xmss_node_inv z i layer rightmost node node_addr f =>
  1 <= c => to_uint node + c <= to_uint rightmost =>
  to_uint n' = to_uint node + c =>
  (forall k l, BArray16352.is_init f k l => BArray16352.is_init f' k l) =>
  BArray16352.is_init f' (32 * (512 - 2 ^ (9 - to_uint layer) + to_uint node)) (32 * c) =>
  (to_uint layer = to_uint z =>
   to_uint a' = 32 * (512 - 2 ^ (9 - to_uint z) + to_uint node)) =>
  xmss_node_inv z i layer rightmost n' a' f'.
proof.
rewrite /xmss_node_inv.
move=> [hz [hi [hl [hf [hr [hs [hn [hinit ha]]]]]]]] hc hcr hn' hm hnew ha'.
rewrite hz hi hl hr /=.
split.
- move=> l hl'.
  apply hm.
  by apply hf.
split.
- by smt().
split.
- by smt().
split.
- have h1 := hm _ _ hinit.
  move: h1 hnew.
  rewrite /is_init hn'.
  by smt().
move=> hlz hsn.
rewrite ha' //.
move: hs hr.
rewrite hlz (_ : to_uint z - to_uint z = 0) 1:/# expr0 /=.
by smt().
qed.

lemma xmss_node_proof _root _b_root _skseed _b_skseed _i _z _pkseed _b_pkseed _adrs _b_adrs :
  xmss_node_spec _root _b_root _skseed _b_skseed _i _z _pkseed _b_pkseed _adrs _b_adrs.
proof.
hint +safety.
rewrite /xmss_node_spec.
proc.

(* the root is copied out of the flat tree, at the label of node (i, z) *)
wp.
ecall (__copy_nbytes_proof param_39 b_param_0 param_38 b_param).

(* the layers: every finished layer l has its 2^(z - l) nodes below
   (i, z) initialised, at consecutive labels 2^(h'+1) - 2^(h'+1-l) + n *)
wp.
while (to_uint z <= 8 /\ to_uint i < 2 ^ (8 - to_uint z)
       /\ to_uint layer <= to_uint z + 1
       /\ (forall l, 0 <= l < to_uint layer =>
             BArray16352.is_init b_flat_tree
               (32 * (512 - 2 ^ (9 - l) + 2 ^ (to_uint z - l) * to_uint i))
               (32 * 2 ^ (to_uint z - l)))
       /\ (to_uint layer = to_uint z + 1 =>
             to_uint node_addr = 32 * (512 - 2 ^ (9 - to_uint z) + to_uint i))
       /\ valid trace_xmss_node).
- wp.

  (* the nodes of the layer: those below (i, z) from 2^(z - layer) * i up to
     node are initialised *)
  while (xmss_node_inv z i layer rightmost node node_addr b_flat_tree
         /\ valid trace_xmss_node).
  + wp.

    if.

    (* layer 0: the leaves, four at a time or one *)
    - seq 16 : (xmss_node_inv z i layer rightmost node node_addr b_flat_tree
                /\ valid trace_xmss_node /\ node \ult rightmost /\ layer = W32.zero).
      + wp.
        ecall (__adrs_set_key_pair_addr_proof param_2 (BArray32.init_arr (W8.of_int 255)) param_1).
        wp.
        ecall (__adrs_set_type_and_clear_proof param_0 (BArray32.init_arr (W8.of_int 255)) param).
        by auto.
      sp.

      if.

      (* four leaves, 128 bytes at 32 * node *)
      + wp.
        ecall (__wots_leaves_x4_proof param_7 b_param_1 param_6 (BArray32.init_arr (W8.of_int 255))
                 param_5 (BArray32.init_arr (W8.of_int 255)) param_4 (BArray32.init_arr (W8.of_int 255))
                 param_3).
        auto => &hr [[a0 [-> [-> [hinv [hv [hn hl0]]]]]] h4] /=.
        move=> r [hr2 hr3].
        have hinv0 := hinv.
        move: hinv0.
        rewrite /xmss_node_inv => [[hz [hi [hl [hf [hrm [hs [hnr _]]]]]]]].
        have hL : to_uint layer{hr} = 0 by rewrite hl0.
        have hn' : to_uint node{hr} < to_uint rightmost{hr} by rewrite -W32.ultE.
        have [hn0 _] := W32.to_uint_cmp node{hr}.
        have h4' : 4 <= to_uint rightmost{hr} - to_uint node{hr}.
        - move: h4.
          rewrite W32.uleE W32.to_uintB.
          - by rewrite W32.uleE /#.
          by done.
        have hR8 : to_uint rightmost{hr} <= 256.
        - rewrite hrm hL.
          by smt(pow2_small).
        have hna : to_uint (zeroextu64 node{hr} * W64.of_int 32) = 32 * to_uint node{hr}.
        - rewrite W64.to_uintM_small W2u32.to_uint_zeroextu64 /=.
          - by smt().
          by ring.
        split.
        - apply (xmss_node_inv_step z{hr} i{hr} layer{hr} rightmost{hr} node{hr} a0 b_flat_tree{hr} _ 4).
          - by exact hinv.
          - by done.
          - by smt().
          - rewrite W32.to_uintD_small /=.
            - by smt().
            by done.
          - move=> k l h.
            rewrite hna.
            by apply SK16352_128.is_init_set_sub_init.
          - rewrite hna hL (_ : 512 - 2 ^ (9 - 0) = 0) 1:// /=.
            rewrite SBI16352_128.is_init_set_sub_sub //=.
            - by smt().
            by smt().
          move=> hlz.
          rewrite hna -hlz hL (_ : 2 ^ (9 - 0) = 512) 1://.
          by ring.
        by smt().

      (* one leaf, 32 bytes at 32 * node *)
      wp.
      ecall (__wots_pkgen_proof param_11 b_param_2 param_10 (BArray32.init_arr (W8.of_int 255))
               param_9 (BArray32.init_arr (W8.of_int 255)) param_8 (BArray32.init_arr (W8.of_int 255))).
      auto => &hr [[a0 [-> [-> [hinv [hv [hn hl0]]]]]] h4] /=.
      move=> r [[hr2 hr4] hr5].
      have hinv0 := hinv.
      move: hinv0.
      rewrite /xmss_node_inv => [[hz [hi [hl [hf [hrm [hs [hnr _]]]]]]]].
      have hL : to_uint layer{hr} = 0 by rewrite hl0.
      have hn' : to_uint node{hr} < to_uint rightmost{hr} by rewrite -W32.ultE.
      have [hn0 _] := W32.to_uint_cmp node{hr}.
      have hR8 : to_uint rightmost{hr} <= 256.
      - rewrite hrm hL.
        by smt(pow2_small).
      have hna : to_uint (zeroextu64 node{hr} * W64.of_int 32) = 32 * to_uint node{hr}.
      - rewrite W64.to_uintM_small W2u32.to_uint_zeroextu64 /=.
        - by smt().
        by ring.
      split.
      - apply (xmss_node_inv_step z{hr} i{hr} layer{hr} rightmost{hr} node{hr} a0 b_flat_tree{hr} _ 1).
        - by exact hinv.
        - by done.
        - by smt().
        - rewrite W32.to_uintD_small /=.
          - by smt().
          by done.
        - move=> k l h.
          rewrite hna.
          by apply SK16352_32.is_init_set_sub_init.
        - rewrite hna hL (_ : 512 - 2 ^ (9 - 0) = 0) 1:// /=.
          rewrite SBI16352_32.is_init_set_sub_sub //=.
          - by smt().
          by smt().
        move=> hlz.
        rewrite hna -hlz hL (_ : 2 ^ (9 - 0) = 512) 1://.
        by ring.
      by smt().

    (* layer > 0: the parents of nodes of the layer below *)
    seq 41 : (xmss_node_inv z i layer rightmost node node_addr b_flat_tree
              /\ valid trace_xmss_node /\ node \ult rightmost /\ layer <> W32.zero
              /\ to_uint lnode = 32 * (512 - 2 ^ (10 - to_uint layer) + 2 * to_uint node)
              /\ to_uint result_8 = 512 - 2 ^ (9 - to_uint layer) + to_uint node).
    - wp.
      ecall (__tree_label_proof param_21 param_20).
      wp.
      ecall (__adrs_set_tree_index_proof param_19 (BArray32.init_arr (W8.of_int 255)) param_18).
      wp.
      ecall (__adrs_set_tree_height_proof param_17 (BArray32.init_arr (W8.of_int 255)) param_16).
      wp.
      ecall (__adrs_set_type_and_clear_proof param_15 (BArray32.init_arr (W8.of_int 255)) param_14).
      wp.
      ecall (__tree_label_proof param_13 param_12).
      auto => &hr [[[hinv hv] hn] hl0] /=.
      have hinv0 := hinv.
      move: hinv0.
      rewrite /xmss_node_inv => [[hz [hi [hl [hf [hrm [hs [hnr ha]]]]]]]].
      have hn' : to_uint node{hr} < to_uint rightmost{hr} by rewrite -W32.ultE.
      have [hn0 _] := W32.to_uint_cmp node{hr}.
      have [hl00 _] := W32.to_uint_cmp layer{hr}.
      have [hi0 _] := W32.to_uint_cmp i{hr}.
      have hL1 : 1 <= to_uint layer{hr}.
      - have : to_uint layer{hr} <> 0.
        - by smt(W32.to_uint_eq W32.to_uint0).
        by smt().
      have hRb : to_uint rightmost{hr} <= 2 ^ (8 - to_uint layer{hr}).
      - rewrite hrm.
        by smt(pow2_small).
      have hlm : to_uint (layer{hr} - W32.one) = to_uint layer{hr} - 1.
      - rewrite W32.to_uintB.
        - by rewrite W32.uleE /#.
        by done.
      have hn2 : to_uint (node{hr} * W32.of_int 2) = 2 * to_uint node{hr}.
      - rewrite W32.to_uintM_small /=.
        - by smt(pow2_small).
        by ring.
      rewrite hlm hn2 !W2u32.to_uint_zeroextu64 hlm hn2 /=.
      rewrite (_ : 8 - (to_uint layer{hr} - 1) = 9 - to_uint layer{hr}) 1:/#.
      rewrite (_ : 9 - (to_uint layer{hr} - 1) = 10 - to_uint layer{hr}) 1:/#.
      rewrite (shl1E 9) 1:// (shl1E (9 - to_uint layer{hr})) 1:/#.
      rewrite (shl1E (10 - to_uint layer{hr})) 1:/# (shl1E (8 - to_uint layer{hr})) 1:/#.
      rewrite (_ : 2 ^ 9 = 512) 1://.
      split.
      - by smt(pow2_small).
      move=> _ r0 [[_ [_ [_ h0]]] hv0] r1 [hr1 hv1] r2 [hr2 hv2] r3 [hr3 hv3].
      split.
      - by smt(pow2_small).
      move=> _ r4 [[_ [_ [_ h4]]] hv4].
      split.
      - by exact hinv.
      rewrite hv hv0 hv1 hv2 hv3 hv4 hr1 hr2 hr3 hn hl0 h0 h4 /=.
      rewrite W64.to_uintM_small h0 /=.
      - by smt(pow2_small).
      by smt(pow2_small).
    sp.

    if.

    (* four parents at once: thash_x4 over eight children *)
    - unroll for ^while.
      unroll for ^while.
      wp.
      ecall (__copy_nbytes_proof param_28 b_param_4 param_27 b_param_3).
      wp.
      ecall (__copy_nbytes_proof param_28 b_param_4 param_27 b_param_3).
      wp.
      ecall (__copy_nbytes_proof param_28 b_param_4 param_27 b_param_3).
      wp.
      ecall (__copy_nbytes_proof param_28 b_param_4 param_27 b_param_3).
      wp.
      ecall (thash_x4_2n__thash_x4_proof param_26 b_param_7 param_25 b_param_6 param_24 (BArray32.init_arr (W8.of_int 255)) param_23 (BArray32.init_arr (W8.of_int 255)) param_22 b_param_5).
      auto => &hr [[a0 [hlab [hna [hav [hinv [hv [hn [hl0 [hln h8]]]]]]]]] h4] /=.
      rewrite SK16352_256.set_sub_get_sub.
      have hinv0 := hinv.
      move: hinv0.
      rewrite /xmss_node_inv => [[hz [hi [hl [hf [hrm [hs [hnr [ha _]]]]]]]]].
      have [hn0 _] := W32.to_uint_cmp node{hr}.
      have [hl00 _] := W32.to_uint_cmp layer{hr}.
      have [hi0 _] := W32.to_uint_cmp i{hr}.
      have hL1 : 1 <= to_uint layer{hr}.
      - have : to_uint layer{hr} <> 0.
        - by smt(W32.to_uint_eq W32.to_uint0).
        by smt().
      have hRb : to_uint rightmost{hr} <= 2 ^ (8 - to_uint layer{hr}).
      - rewrite hrm.
        by smt(pow2_small).
      have h4' : to_uint node{hr} + 4 <= to_uint rightmost{hr}.
      - move: h4.
        rewrite hav W32.uleE W32.to_uintB.
        - by rewrite W32.uleE /#.
        by smt().
      have hna' : to_uint node_addr{hr} = 32 * (512 - 2 ^ (9 - to_uint layer{hr}) + to_uint node{hr}).
      - rewrite hna hlab W64.to_uintM_small h8 /=.
        - by smt(pow2_small).
        by ring.
      have hna24 : to_uint (node_addr{hr} + W64.of_int 32) = to_uint node_addr{hr} + 32.
      - rewrite W64.to_uintD_small /=.
        - by smt(pow2_small).
        by done.
      have hna48 : to_uint (node_addr{hr} + W64.of_int 64) = to_uint node_addr{hr} + 64.
      - rewrite W64.to_uintD_small /=.
        - by smt(pow2_small).
        by done.
      have hna72 : to_uint (node_addr{hr} + W64.of_int 96) = to_uint node_addr{hr} + 96.
      - rewrite W64.to_uintD_small /=.
        - by smt(pow2_small).
        by done.
      rewrite hna24 hna48 hna72.
      (* the children: the layer below, at the powers of layer - 1 *)
      have hp1 : 2 ^ (to_uint z{hr} - (to_uint layer{hr} - 1)) = 2 * 2 ^ (to_uint z{hr} - to_uint layer{hr}).
      - rewrite (_ : to_uint z{hr} - (to_uint layer{hr} - 1) = to_uint z{hr} - to_uint layer{hr} + 1) 1:/#.
        by rewrite exprS 1:/#.
      have hp2 : 2 ^ (9 - (to_uint layer{hr} - 1)) = 2 ^ (10 - to_uint layer{hr}).
      - by rewrite (_ : 9 - (to_uint layer{hr} - 1) = 10 - to_uint layer{hr}) 1:/#.
      have hch := hf (to_uint layer{hr} - 1) _.
      - by smt().
      move: hch.
      rewrite hp1 hp2 => hch.
      split.
      - rewrite SBI16352_256.is_init_get_sub //=.
        - by smt(pow2_small).
        - by smt(pow2_small).
        apply (BI16352.is_init_sub _ _ _ _ _ hch).
        - by smt().
        by smt().
      move=> _ r0 [hr0 hv0] r1 [hr1 hv1] r2 [hr2 hv2] r3 [hr3 hv3] r4 [hr4 hv4].
      rewrite hv hv0 hv1 hv2 hv3 hv4 hr0 hr1 hr2 hr3 hr4 /=.
      have hb : to_uint node_addr{hr} + 128 <= 16352 /\ 0 <= to_uint lnode{hr} /\ to_uint lnode{hr} + 256 <= 16352.
      - by smt(pow2_small).
      have hn4 : to_uint (node{hr} + W32.of_int 4) = to_uint node{hr} + 4.
      - rewrite W32.to_uintD_small /=.
        - by smt(pow2_small).
        by done.
      split.
      - have := xmss_node_inv_step z{hr} i{hr} layer{hr} rightmost{hr} node{hr} a0 b_flat_tree{hr}
          (SBArray16352_32.set_sub
            (SBArray16352_32.set_sub
              (SBArray16352_32.set_sub
                (SBArray16352_32.set_sub b_flat_tree{hr} (to_uint node_addr{hr})
                  (BArray32.init_arr (W8.of_int 255))) (to_uint node_addr{hr} + 32)
                (BArray32.init_arr (W8.of_int 255))) (to_uint node_addr{hr} + 64)
              (BArray32.init_arr (W8.of_int 255))) (to_uint node_addr{hr} + 96)
            (BArray32.init_arr (W8.of_int 255)))
          4 (node{hr} + W32.of_int 4) node_addr{hr} hinv _ _ _ _ _ _.
        - by done.
        - by smt().
        - by smt().
        - move=> k l h.
          by do 4! apply SK16352_32.is_init_set_sub_init.
        - rewrite /is_init => j hj1 hj2.
          rewrite !SBArray16352_32.is_init_cell_set.
          by smt(BArray32.init_arrP).
        - by smt(pow2_small).
        rewrite /xmss_node_inv.
        by done.
      by smt(W64.to_uint_cmp).

    (* one parent: H over the two children *)
    wp.
    ecall (__H_proof param_37 b_param_8 param_36 (BArray32.init_arr (W8.of_int 255)) param_35 (BArray32.init_arr (W8.of_int 255)) param_34 (BArray32.init_arr (W8.of_int 255)) param_33 (BArray32.init_arr (W8.of_int 255))).
    wp.
    ecall (__copy_nbytes_proof param_32 b_param_10 param_31 b_param_9).
    wp.
    ecall (__copy_nbytes_proof param_30 b_param_12 param_29 b_param_11).
    auto => &hr [[a0 [hlab [hna [hav [hinv [hv [hn [hl0 [hln h8]]]]]]]]] h4] /=.
    have hinv0 := hinv.
    move: hinv0.
    rewrite /xmss_node_inv => [[hz [hi [hl [hf [hrm [hs [hnr [ha _]]]]]]]]].
    have [hn0 _] := W32.to_uint_cmp node{hr}.
    have [hl00 _] := W32.to_uint_cmp layer{hr}.
    have [hi0 _] := W32.to_uint_cmp i{hr}.
    have hL1 : 1 <= to_uint layer{hr}.
    - have : to_uint layer{hr} <> 0.
      - by smt(W32.to_uint_eq W32.to_uint0).
      by smt().
    have hRb : to_uint rightmost{hr} <= 2 ^ (8 - to_uint layer{hr}).
    - rewrite hrm.
      by smt(pow2_small).
    have h1' : to_uint node{hr} + 1 <= to_uint rightmost{hr}.
    - move: hn.
      rewrite W32.ultE.
      by smt().
    have hrm' : to_uint rightmost{hr} = 2 ^ (to_uint z{hr} - to_uint layer{hr}) * to_uint i{hr} + 2 ^ (to_uint z{hr} - to_uint layer{hr}).
    - rewrite hrm.
      by ring.
    have hp1 : 2 ^ (to_uint z{hr} - (to_uint layer{hr} - 1)) = 2 * 2 ^ (to_uint z{hr} - to_uint layer{hr}).
    - rewrite (_ : to_uint z{hr} - (to_uint layer{hr} - 1) = to_uint z{hr} - to_uint layer{hr} + 1) 1:/#.
      rewrite exprS 1:/#.
      by done.
    have hp2 : 2 ^ (9 - (to_uint layer{hr} - 1)) = 2 ^ (10 - to_uint layer{hr}).
    - by rewrite (_ : 9 - (to_uint layer{hr} - 1) = 10 - to_uint layer{hr}) 1:/#.
    have hna' : to_uint node_addr{hr} = 32 * (512 - 2 ^ (9 - to_uint layer{hr}) + to_uint node{hr}).
    - rewrite hna hlab W64.to_uintM_small h8 /=.
      - by smt(pow2_small).
      by ring.
    have hln24 : to_uint (lnode{hr} + W64.of_int 32) = to_uint lnode{hr} + 32.
    - rewrite W64.to_uintD_small /=.
      - by smt(pow2_small).
      by done.
    have hch := hf (to_uint layer{hr} - 1) _.
    - by smt().
    move: hch.
    rewrite hp1 hp2 => hch.
    rewrite hln24.
    split.
    - rewrite SBI16352_32.is_init_get_sub //=.
      - by smt(pow2_small).
      - by smt(pow2_small).
      apply (BI16352.is_init_sub _ _ _ _ _ hch).
      - by smt().
      by smt().
    move=> _ r0 [hr0 hv0].
    split.
    - rewrite SBI16352_32.is_init_get_sub //=.
      - by smt(pow2_small).
      - by smt(pow2_small).
      apply (BI16352.is_init_sub _ _ _ _ _ hch).
      - by smt().
      by smt().
    move=> _ r1 [hr1 hv1] r2 [hr2 hv2].
    rewrite hv hv0 hv1 hv2 hr0 hr1 hr2 /=.
    split.
    - have := xmss_node_inv_step z{hr} i{hr} layer{hr} rightmost{hr} node{hr} a0 b_flat_tree{hr}
        (SBArray16352_32.set_sub b_flat_tree{hr} (to_uint node_addr{hr}) (BArray32.init_arr (W8.of_int 255)))
        1 (node{hr} + W32.one) node_addr{hr} hinv _ _ _ _ _ _.
      - by done.
      - by smt().
      - rewrite W32.to_uintD_small /=.
        - have := W32.to_uint_cmp rightmost{hr}.
          by smt().
        by done.
      - move=> k l h.
        by apply SK16352_32.is_init_set_sub_init.
      - rewrite /is_init => j hj1 hj2.
        rewrite SBArray16352_32.is_init_cell_set.
        by smt(BArray32.init_arrP).
      - by smt(pow2_small).
      rewrite /xmss_node_inv.
      by done.
    by smt(W64.to_uint_cmp pow2_small).

  (* the first node of the layer and the end, 2^(z - layer) * (i + 1) *)
  wp.
  auto => &hr [[hz [hi [hl [hf [_ hv]]]]] hle] /=.
  rewrite /xmss_node_inv.
  move: hle.
  rewrite W32.uleE => hle.
  have [hz0 _] := W32.to_uint_cmp z{hr}.
  have [hl0 _] := W32.to_uint_cmp layer{hr}.
  have [hi0 _] := W32.to_uint_cmp i{hr}.
  have hexp : to_uint (z{hr} - layer{hr}) = to_uint z{hr} - to_uint layer{hr}.
  - by rewrite W32.to_uintB 1:W32.uleE.
  have hpow := shl1_64 (z{hr} - layer{hr}) _.
  - by smt().
  rewrite hexp in hpow.
  have hp : to_uint (truncateu32 (SHL_64 W64.one (truncateu8 (z{hr} - layer{hr}))).`6)
            = 2 ^ (to_uint z{hr} - to_uint layer{hr}).
  - rewrite W2u32.to_uint_truncateu32 hpow modz_small //.
    by smt(pow2_small).
  move: hp.
  move: (truncateu32 (SHL_64 W64.one (truncateu8 (z{hr} - layer{hr}))).`6) => p hp.
  have hpi : to_uint (p * i{hr}) = 2 ^ (to_uint z{hr} - to_uint layer{hr}) * to_uint i{hr}.
  - rewrite W32.to_uintM_small hp //.
    by smt(pow2_small).
  have hrm : to_uint (p + p * i{hr})
             = 2 ^ (to_uint z{hr} - to_uint layer{hr}) * (to_uint i{hr} + 1).
  - rewrite W32.to_uintD_small hp hpi //.
    - by smt(pow2_small).
    by ring.
  rewrite hpi hrm hz hi hle hv /=.
  split.
  - split.
    - by exact hf.
    by smt(pow2_small).

  (* after the last node the layer is done *)
  move=> f0 n0 a0 t0.
  rewrite /xmss_node_inv W32.ultE hrm.
  move=> hn [[hf0 [hn1 [hn2 [hinit ha]]]] hv0].
  have hn0 : to_uint n0 = 2 ^ (to_uint z{hr} - to_uint layer{hr}) * (to_uint i{hr} + 1).
  - by smt().
  have hl1 : to_uint (layer{hr} + W32.one) = to_uint layer{hr} + 1.
  - rewrite W32.to_uintD_small //.
    by smt().
  rewrite hl1 hv0 /=.
  split.
  - by smt().
  split.
  - move=> l [hl0' hlt].
    case: (l < to_uint layer{hr}) => hll.
    - by apply hf0.
    have -> : l = to_uint layer{hr} by smt().
    move: hinit.
    rewrite hn0.
    by smt().
  move=> hzl.
  apply ha.
  - by smt().
  by smt(pow2_small).
auto => &hr [[e1 [_ [e3 [_ [e5 [e6 [e7 [_ [_ _]]]]]]]]] hpre] /=.
move: hpre.
rewrite e1 e3 e5 e6 e7 /=.
move=> [_ [_ [[[[hsk hpk] had] hz] hi]]].
have [hz0 _] := W32.to_uint_cmp z{hr}.
have [hi0 _] := W32.to_uint_cmp i{hr}.
move: hi.
rewrite shl1E 1:/#.
move=> hi.
rewrite hz hi hsk hpk had /=.
split.
- by smt(pow2_small).

(* after the last layer (z), node_addr is the label of (i, z) *)
move=> f0 l0 a0 t0 hl0 [hl1 [hf [ha hv]]].
rewrite W32.uleE /= in hl0.
have hl : to_uint l0 = to_uint z{hr} + 1 by smt().
have hf0 := hf (to_uint z{hr}) _.
- by smt().
move: hf0.
rewrite (_ : to_uint z{hr} - to_uint z{hr} = 0) 1:/# expr0 /=.
move=> hf0.
have ha0 := ha hl.
rewrite hv ha0 /=.
rewrite SBI16352_32.is_init_get_sub //=.
- by smt(pow2_small).
- by smt(pow2_small).
split.
- by smt().
move=> _ [x1 x2 x3] /= [h1 h2].
rewrite h1 h2 /=.
by smt(pow2_small).
qed.

lemma __xmss_node_proof _root _b_root _skseed _b_skseed _i _z _pkseed _b_pkseed _adrs _b_adrs :
  __xmss_node_spec _root _b_root _skseed _b_skseed _i _z _pkseed _b_pkseed _adrs _b_adrs.
proof.
hint +safety.
rewrite /__xmss_node_spec.
proc.
wp.
ecall (xmss_node_proof param_4 b_param param_3 (BArray32.init_arr (W8.of_int 255)) param_2 param_1 param_0 (BArray32.init_arr (W8.of_int 255)) param (BArray32.init_arr (W8.of_int 255))).
by auto.
qed.

lemma xmss_sign_proof _sig_xmss _b_sig_xmss _m _b_m _skseed _b_skseed _idx _pkseed _b_pkseed _adrs _b_adrs :
  xmss_sign_spec _sig_xmss _b_sig_xmss _m _b_m _skseed _b_skseed _idx _pkseed _b_pkseed _adrs _b_adrs.
proof.
hint +safety.
rewrite /xmss_sign_spec.
proc.
wp.
ecall (__wots_sign_proof param_13 b_param param_12 (BArray32.init_arr (W8.of_int 255)) param_11 (BArray32.init_arr (W8.of_int 255)) param_10 (BArray32.init_arr (W8.of_int 255)) param_9 (BArray32.init_arr (W8.of_int 255))).
wp.
ecall (__adrs_set_key_pair_addr_proof param_8 (BArray32.init_arr (W8.of_int 255)) param_7).
wp.
ecall (__adrs_set_type_and_clear_proof param_6 (BArray32.init_arr (W8.of_int 255)) param_5).
wp.

(* the authentication path: one node at offset 2144 + 32 j per height j,
   the sibling index k below 2^(h' - j) *)
while (to_uint j <= 8 /\ to_uint offset = 2144 + 32 * to_uint j
       /\ (to_uint j < 8 => to_uint k < 2 ^ (8 - to_uint j))
       /\ is_init b_sig_xmss 2144 (32 * to_uint j) /\ valid trace_xmss_sign).
- wp.
  ecall (__xmss_node_proof param_4 b_param_0 param_3 (BArray32.init_arr (W8.of_int 255)) param_2 param_1 param_0 (BArray32.init_arr (W8.of_int 255)) param (BArray32.init_arr (W8.of_int 255))).
  auto => &hr [[hj [ho [hk [hi hv]]]] hlt] /=.
  move: hlt.
  rewrite W32.ultE /= => hlt.
  have hj1 : to_uint (j{hr} + W32.one) = to_uint j{hr} + 1.
  - rewrite W32.to_uintD_small /=.
    - by smt().
    by done.
  have ho1 : to_uint (offset{hr} + W64.of_int 32) = to_uint offset{hr} + 32.
  - rewrite W64.to_uintD_small /=.
    - by smt().
    by done.
  have hsh : to_uint (k{hr} `>>` W8.one) = to_uint k{hr} %/ 2.
  - rewrite /(`>>`) W32.to_uint_shr /=.
    - by done.
    by done.
  rewrite hj1 ho1 (shl1E (8 - to_uint j{hr})) 1:/#.
  split.
  - have := W32.to_uint_cmp j{hr}.
    by smt(pow2_small).
  move=> _ r [[hr1 hr2] hvr].
  rewrite hv hvr hr1 hr2 /=.
  have hk' := hk hlt.
  have [hj0 _] := W32.to_uint_cmp j{hr}.
  split.
  - by smt().
  split.
  - by smt().
  split.
  - move=> h2.
    apply xor1_lt.
    - by smt().
    rewrite hsh ltz_divLR 1://.
    rewrite (_ : 8 - (to_uint j{hr} + 1) = 7 - to_uint j{hr}) 1:/#.
    rewrite (_ : 2 ^ (7 - to_uint j{hr}) * 2 = 2 ^ (8 - to_uint j{hr})).
    - rewrite (_ : 8 - to_uint j{hr} = 7 - to_uint j{hr} + 1) 1:/# exprS 1:/#.
      by ring.
    by exact hk'.
  split.
  - rewrite /is_init => i hi1 hi2.
    rewrite SBArray2400_32.is_init_cell_set.
    by smt(BArray32.init_arrP).
  by smt().

(* the start, and the WOTS+ signature before the path *)
auto => &hr h /=.
move: h => [[e1 [e2 [e3 [e4 [e5 [e6 [e7 [e8 [e9 [e10 e11]]]]]]]]]] [_ [hinit hidx]]].
move: hinit hidx.
rewrite e3 e5 e8 => hinit hidx.
move: hinit.
rewrite e1 e6 => hinit.
move: hidx.
rewrite /(`<<`) /= => hidx.
rewrite hinit hidx /=.
split.
- apply (xor1_lt _ 8).
  - by done.
  by exact hidx.
move=> b_sig j0 k0 off0 tr0 hexit [hj [ho [hk [hi hv]]]] r0 [hr0 hv0] r1 [hr1 hv1] r2 [[hr2 hr2'] hv2].
rewrite hv hv0 hv1 hv2 hr0 hr1 hr2 hr2' /=.
have hj3 : to_uint j0 = 8.
- move: hexit.
  rewrite W32.ultE /=.
  by smt().
move: hi.
by rewrite hj3.
qed.

lemma __xmss_sign_proof _sig_xmss _b_sig_xmss _m _b_m _skseed _b_skseed _idx _pkseed _b_pkseed _adrs _b_adrs :
  __xmss_sign_spec _sig_xmss _b_sig_xmss _m _b_m _skseed _b_skseed _idx _pkseed _b_pkseed _adrs _b_adrs.
proof.
hint +safety.
rewrite /__xmss_sign_spec.
proc.
wp.
ecall (xmss_sign_proof param_4 b_param param_3 (BArray32.init_arr (W8.of_int 255)) param_2 (BArray32.init_arr (W8.of_int 255)) param_1 param_0 (BArray32.init_arr (W8.of_int 255)) param (BArray32.init_arr (W8.of_int 255))).
by auto.
qed.

lemma xmss_pkfromsig_proof _pk_xmss _b_pk_xmss _idx _sig_xmss _b_sig_xmss _m _b_m _pkseed _b_pkseed _adrs _b_adrs :
  xmss_pkfromsig_spec _pk_xmss _b_pk_xmss _idx _sig_xmss _b_sig_xmss _m _b_m _pkseed _b_pkseed _adrs _b_adrs.
proof.
hint +safety.
rewrite /xmss_pkfromsig_spec.
proc.
wp.
ecall (__copy_nbytes_proof param_36 b_param param_35 (BArray32.init_arr (W8.of_int 255))).
wp.

(* up the tree: the authentication node k is read at 2144 + 32 k *)
while (to_uint k <= 8 /\ to_uint offset = 2144 + 32 * to_uint k
       /\ is_init b_sig_xmss 0 2400 /\ valid trace_xmss_pkfromsig).
- wp.
  ecall (__copy_nbytes_proof param_34 (BArray32.init_arr (W8.of_int 255)) param_33 (BArray32.init_arr (W8.of_int 255))).
  wp.
  ecall (__H_proof param_32 b_param_0 param_31 (BArray32.init_arr (W8.of_int 255)) param_30 (BArray32.init_arr (W8.of_int 255)) param_29 (BArray32.init_arr (W8.of_int 255)) param_28 (BArray32.init_arr (W8.of_int 255))).
  seq 12 : (to_uint k < 8 /\ to_uint offset = 2144 + 32 * to_uint k
            /\ is_init b_sig_xmss 0 2400 /\ valid trace_xmss_pkfromsig).
  - wp.
    ecall (__adrs_set_tree_height_proof param_13 (BArray32.init_arr (W8.of_int 255)) param_12).
    auto => &hr [[hk [ho [hi hv]]] hlt] /=.
    move: hlt.
    rewrite W32.ultE /= => hlt.
    rewrite hi hv /=.
    by smt().
  seq 1 : (to_uint k < 8 /\ to_uint offset = 2144 + 32 * to_uint k
           /\ is_init b_sig_xmss 0 2400 /\ valid trace_xmss_pkfromsig).

  - if.

    (* the authentication node is the right child *)
    - wp.
      ecall (__copy_nbytes_proof param_20 b_param_2 param_19 b_param_1).
      wp.
      ecall (__copy_nbytes_proof param_18 b_param_3 param_17 (BArray32.init_arr (W8.of_int 255))).
      wp.
      ecall (__adrs_set_tree_index_proof param_16 (BArray32.init_arr (W8.of_int 255)) param_15).
      wp.
      ecall (__adrs_get_tree_index_proof param_14 (BArray32.init_arr (W8.of_int 255))).
      auto => &hr [[hk [ho [hi hv]]] _] /=.
      rewrite hv /=.
      move=> r0 hv0 r1 [hr1 hv1] r2 [hr2 hv2].
      rewrite hk ho hi hv0 hv1 hv2 hr1 hr2 /=.
      split.
      - rewrite SBI2400_32.is_init_get_sub //=.
        - by smt(W32.to_uint_cmp).
        - by smt(W32.to_uint_cmp).
        apply (BI2400.is_init_sub _ _ _ _ _ hi).
        - by smt(W32.to_uint_cmp).
        by smt(W32.to_uint_cmp).
      move=> _ r3 [hr3 hv3].
      rewrite hr3 hv3 /=.
      by smt(W32.to_uint_cmp).

    (* the authentication node is the left child *)
    wp.
    ecall (__copy_nbytes_proof param_27 b_param_4 param_26 (BArray32.init_arr (W8.of_int 255))).
    wp.
    ecall (__copy_nbytes_proof param_25 b_param_6 param_24 b_param_5).
    wp.
    ecall (__adrs_set_tree_index_proof param_23 (BArray32.init_arr (W8.of_int 255)) param_22).
    wp.
    ecall (__adrs_get_tree_index_proof param_21 (BArray32.init_arr (W8.of_int 255))).
    auto => &hr [[hk [ho [hi hv]]] _] /=.
    move=> r0 hv0 r1 [hr1 hv1].
    rewrite ho hk hi hv hv0 hv1 hr1 /=.
    split.
    - rewrite SBI2400_32.is_init_get_sub //=.
      - by smt(W32.to_uint_cmp).
      - by smt(W32.to_uint_cmp).
      apply (BI2400.is_init_sub _ _ _ _ _ hi).
      - by smt(W32.to_uint_cmp).
      by smt(W32.to_uint_cmp).
    move=> _ r2 [hr2 hv2] r3 [hr3 hv3].
    rewrite hr2 hv2 hr3 hv3 /=.
    by smt(W32.to_uint_cmp).

  (* the parent, and the next height *)
  auto => &hr [hk [ho [hi hv]]] /=.
  move=> r0 [hr0 hv0] r1 [hr1 hv1].
  rewrite hi hv hv0 hv1 hr0 hr1 /=.
  rewrite W32.to_uintD_small /=.
  - by smt().
  rewrite W64.to_uintD_small /=.
  - by smt().
  by smt().

(* the WOTS+ public key, the leaf the path starts from *)
wp.
ecall (__adrs_set_tree_index_proof param_11 (BArray32.init_arr (W8.of_int 255)) param_10).
wp.
ecall (__adrs_set_type_and_clear_proof param_9 (BArray32.init_arr (W8.of_int 255)) param_8).
wp.
ecall (__wots_pkfromsig_proof param_7 b_param_8 param_6 b_param_7 param_5 (BArray32.init_arr (W8.of_int 255)) param_4 (BArray32.init_arr (W8.of_int 255)) param_3 (BArray32.init_arr (W8.of_int 255))).
wp.
ecall (__adrs_set_key_pair_addr_proof param_2 (BArray32.init_arr (W8.of_int 255)) param_1).
wp.
ecall (__adrs_set_type_and_clear_proof param_0 (BArray32.init_arr (W8.of_int 255)) param).
auto => &hr h /=.
move: h => [[e1 [e2 [e3 [e4 [e5 [e6 [e7 [e8 [e9 [e10 e11]]]]]]]]]] [[[hs hm] hp] ha]].
move: hs hm hp ha.
rewrite e1 e3 e5 e7 => hs hm hp ha.
move=> r0 [hr0 hv0] r1 [hr1 hv1].
split.
- apply (BI2400.is_init_sub _ _ _ _ _ hs).
  - by done.
  by done.
move=> _ r2 [[hr2 hr2'] hv2] r3 [hr3 hv3] r4 [hr4 hv4].
rewrite hs hm hp ha hr0 hv0 hr1 hv1 hr2 hr2' hv2 hr3 hv3 hr4 hv4 /=.
move=> k0 off0 tr0 _ [_ [_ hv]] r5 [hr5 hv5].
by rewrite hv hv5 hr5.
qed.

lemma __xmss_pkfromsig_proof _pk_xmss _b_pk_xmss _idx _sig_xmss _b_sig_xmss _m _b_m _pkseed _b_pkseed _adrs _b_adrs :
  __xmss_pkfromsig_spec _pk_xmss _b_pk_xmss _idx _sig_xmss _b_sig_xmss _m _b_m _pkseed _b_pkseed _adrs _b_adrs.
proof.
hint +safety.
rewrite /__xmss_pkfromsig_spec.
proc.
wp.
ecall (xmss_pkfromsig_proof param_4 b_param param_3 param_2 (BArray2400.init_arr (W8.of_int 255)) param_1 (BArray32.init_arr (W8.of_int 255)) param_0 (BArray32.init_arr (W8.of_int 255)) param (BArray32.init_arr (W8.of_int 255))).
by auto.
qed.

(* ---- slhdsa/avx2/sct/common/ht/ht_shake.jinc ---- *)

lemma __ht_update_idx_proof _idx_leaf _idx_tree _b_idx_tree :
  __ht_update_idx_spec _idx_leaf _idx_tree _b_idx_tree.
proof.
hint +safety.
rewrite /__ht_update_idx_spec.
proc.
auto => />.
move=> _.
rewrite W32.andwC.
apply: (StdOrder.IntOrder.ler_lt_trans _ _ _ (W32.to_uint_ule_andw _ _)).
by rewrite W32.of_uintK.
qed.

lemma ht_sign_proof _sig_ht _b_sig_ht _pk_fors _b_pk_fors _skseed _b_skseed _pkseed _b_pkseed _tree _b_tree _leaf :
  ht_sign_spec _sig_ht _b_sig_ht _pk_fors _b_pk_fors _skseed _b_skseed _pkseed _b_pkseed _tree _b_tree _leaf.
proof.
hint +safety.
rewrite /ht_sign_spec.
proc.
wp.

(* layers 1 .. d - 1: one XMSS signature of 2400 bytes each, at 2400 j *)
while (1 <= to_uint j <= 8 /\ to_uint offset = 2400 * to_uint j
       /\ is_init b_sig_ht 0 (2400 * to_uint j) /\ is_init b_idx_tree 0 12
       /\ valid trace_ht_sign).
- seq 59 : (1 <= to_uint j < 8 /\ to_uint offset = 2400 * to_uint j
            /\ is_init b_sig_ht 0 (2400 * to_uint j + 2400) /\ is_init b_idx_tree 0 12
            /\ valid trace_ht_sign).
  - wp.
    ecall (__xmss_sign_proof param_27 b_param param_26 (BArray32.init_arr (W8.of_int 255)) param_25 (BArray32.init_arr (W8.of_int 255)) param_24 param_23 (BArray32.init_arr (W8.of_int 255)) param_22 (BArray32.init_arr (W8.of_int 255))).
    wp.
    ecall (__copy_nbytes_proof param_21 b_param_0 param_20 (BArray32.init_arr (W8.of_int 255))).
    wp.
    ecall (__adrs_set_tree_addr_proof param_19 (BArray32.init_arr (W8.of_int 255)) param_18 (BArray12.init_arr (W8.of_int 255))).
    wp.
    ecall (__adrs_set_layer_addr_proof param_17 (BArray32.init_arr (W8.of_int 255)) param_16).
    wp.
    ecall (__ht_update_idx_proof param_15 param_14 b_param_1).
    auto => &hr [[[hj1 hj2] [ho [hs [ht hv]]]] hlt] /=.
    move: hlt.
    rewrite W32.ultE /= => hlt.
    rewrite ht /=.
    move=> r0 [[_ [hr0 hl0]] hv0] r1 [hr1 hv1] r2 [hr2 hv2] r3 [hr3 hv3].
    move: hl0.
    rewrite /(`<<`) /= => hl0.
    rewrite /(`<<`) /= hl0 /=.
    move=> r4 [[hr4 hr4'] hv4].
    rewrite hv hv0 hr0 hv1 hr1 hv2 hr2 hv3 hr3 hv4 hr4 hr4' ho /=.
    split.
    - by smt().
    split.
    - rewrite /is_init => i hi1 hi2.
      rewrite SBArray19200_2400.is_init_cell_set.
      by smt(BArray2400.init_arrP).
    by smt().
  seq 1 : (1 <= to_uint j < 8 /\ to_uint offset = 2400 * to_uint j
           /\ is_init b_sig_ht 0 (2400 * to_uint j + 2400) /\ is_init b_idx_tree 0 12
           /\ valid trace_ht_sign).

  - if.

    (* below the top layer: the root of this XMSS tree *)
    - wp.
      ecall (__xmss_pkfromsig_proof param_33 (BArray32.init_arr (W8.of_int 255)) param_32 param_31 (BArray2400.init_arr (W8.of_int 255)) param_30 (BArray32.init_arr (W8.of_int 255)) param_29 (BArray32.init_arr (W8.of_int 255)) param_28 (BArray32.init_arr (W8.of_int 255))).
      by auto.

    (* the top layer: its root is PK.root, not part of the signature *)
    by auto.

  (* the next layer *)
  auto => &hr [[hj1 hj2] [ho [hs [ht hv]]]] /=.
  rewrite ht hv /=.
  have hj : to_uint (j{hr} + W32.one) = to_uint j{hr} + 1.
  - rewrite W32.to_uintD_small /=.
    - by smt().
    by done.
  rewrite hj W64.to_uintD_small /=.
  - by smt().
  rewrite ho.
  split.
  - by smt().
  split.
  - by smt().
  by rewrite (_ : 2400 * (to_uint j{hr} + 1) = 2400 * to_uint j{hr} + 2400) 1:/#.

(* layer 0: the XMSS signature on the FORS public key, and its root *)
wp.
ecall (__xmss_pkfromsig_proof param_13 b_param_2 param_12 param_11 (BArray2400.init_arr (W8.of_int 255)) param_10 (BArray32.init_arr (W8.of_int 255)) param_9 (BArray32.init_arr (W8.of_int 255)) param_8 (BArray32.init_arr (W8.of_int 255))).
wp.
ecall (__xmss_sign_proof param_7 b_param_3 param_6 (BArray32.init_arr (W8.of_int 255)) param_5 (BArray32.init_arr (W8.of_int 255)) param_4 param_3 (BArray32.init_arr (W8.of_int 255)) param_2 (BArray32.init_arr (W8.of_int 255))).
wp.
ecall (__adrs_set_tree_addr_proof param_1 (BArray32.init_arr (W8.of_int 255)) param_0 b_param_4).
wp.
ecall (__adrs_init_proof param b_param_5).
wp.

(* copy the tree index, one 32-bit word at a time *)
while (0 <= i <= 3 /\ is_init b_idx_tree 0 (4 * i) /\ valid trace_ht_sign).
- auto => &hr [[hi [hb hv]] hlt] /=.
  rewrite hv /=.
  split.
  - by smt().
  split.
  - rewrite (_ : 4 * (i{hr} + 1) = i{hr} * 4 + 4) 1:/#.
    apply BI12.is_init_set32d_grow.
    - by rewrite /= (_ : i{hr} * 4 = 4 * i{hr}) 1:/# hb.
    by smt().
  by smt().

(* the start, and the exit of both loops; 1 << h' is 256 *)
auto => &hr h /=.
move: h.
rewrite /(`<<`) /= => h.
rewrite /(`<<`) /=.
move: h => [[e1 [e2 [e3 [e4 [e5 [e6 [e7 [e8 [e9 [e10 e11]]]]]]]]]] [[[[hf hs] hp] ht] hl]].
move: hf hs hp ht hl.
rewrite e1 e2 e4 e6 e8 => hf hs hp ht hl.
rewrite hf hs hp ht hl /=.
move=> bt i0 tr0 hi0 [hi [hb hv]] r0 [hr0 hv0].
have hi3 : i0 = 3.
- by smt().
move: hb.
rewrite hi3 /= => hb.
rewrite hb /=.
move=> r1 [hr1 hv1] r2 [[hr2 hr2'] hv2] r3 [[hr3 hr3'] hv3].
rewrite hv hv0 hr0 hv1 hr1 hv2 hr2 hr2' hv3 hr3 hr3' /=.
move=> bt1 bs0 j0 off0 tr1 hj0 [[hj1 hj2] [_ [hs0 [_ hv']]]].
have hj : to_uint j0 = 8.
- move: hj0.
  rewrite W32.ultE /=.
  by smt().
move: hs0.
by rewrite hj hv'.
qed.

lemma __ht_sign_proof _sig_ht _b_sig_ht _pk_fors _b_pk_fors _skseed _b_skseed _pkseed _b_pkseed _tree _b_tree _leaf :
  __ht_sign_spec _sig_ht _b_sig_ht _pk_fors _b_pk_fors _skseed _b_skseed _pkseed _b_pkseed _tree _b_tree _leaf.
proof.
hint +safety.
rewrite /__ht_sign_spec.
proc.
wp.
ecall (ht_sign_proof param_4 b_param param_3 (BArray32.init_arr (W8.of_int 255)) param_2 (BArray32.init_arr (W8.of_int 255)) param_1 (BArray32.init_arr (W8.of_int 255)) param_0 (BArray12.init_arr (W8.of_int 255)) param).
by auto.
qed.

lemma ht_verify_proof _pk_fors _b_pk_fors _sig_ht _b_sig_ht _pkseed _b_pkseed _tree _b_tree _leaf _pkroot _b_pkroot :
  ht_verify_spec _pk_fors _b_pk_fors _sig_ht _b_sig_ht _pkseed _b_pkseed _tree _b_tree _leaf _pkroot _b_pkroot.
proof.
hint +safety.
rewrite /ht_verify_spec.
proc.
wp.
ecall (__memcmp_proof param_23 (BArray32.init_arr (W8.of_int 255)) param_22 (BArray32.init_arr (W8.of_int 255))).
wp.

(* layers 1 .. d - 1: the XMSS signature of 2400 bytes at 2400 j *)
while (1 <= to_uint j <= 8 /\ to_uint offset = 2400 * to_uint j
       /\ is_init b_sig_ht 0 19200 /\ is_init b_idx_tree 0 12
       /\ valid trace_ht_verify).
- wp.
  ecall (__xmss_pkfromsig_proof param_21 (BArray32.init_arr (W8.of_int 255)) param_20 param_19 b_param param_18 (BArray32.init_arr (W8.of_int 255)) param_17 (BArray32.init_arr (W8.of_int 255)) param_16 (BArray32.init_arr (W8.of_int 255))).
  wp.
  ecall (__copy_nbytes_proof param_15 b_param_0 param_14 (BArray32.init_arr (W8.of_int 255))).
  wp.
  ecall (__adrs_set_tree_addr_proof param_13 (BArray32.init_arr (W8.of_int 255)) param_12 (BArray12.init_arr (W8.of_int 255))).
  wp.
  ecall (__adrs_set_layer_addr_proof param_11 (BArray32.init_arr (W8.of_int 255)) param_10).
  wp.
  ecall (__ht_update_idx_proof param_9 param_8 b_param_1).
  auto => &hr [[[hj1 hj2] [ho [hs [ht hv]]]] hlt] /=.
  move: hlt.
  rewrite W32.ultE /= => hlt.
  rewrite ht /=.
  move=> r0 [[hr0 hl0] hv0] r1 [hr1 hv1] r2 [hr2 hv2] r3 [hr3 hv3].
  split.
  - rewrite SBI19200_2400.is_init_get_sub //=.
    - by smt().
    - by smt().
    apply (BI19200.is_init_sub _ _ _ _ _ hs).
    - by smt().
    by smt().
  move=> _ r4 [[hr4 hr4'] hv4].
  rewrite hs hv hv0 hr0 hl0 hv1 hr1 hv2 hr2 hv3 hr3 hv4 hr4 hr4' /=.
  have hj : to_uint (j{hr} + W32.one) = to_uint j{hr} + 1.
  - rewrite W32.to_uintD_small /=.
    - by smt().
    by done.
  rewrite hj W64.to_uintD_small /=.
  - by smt().
  by smt().

(* layer 0: the root from the XMSS signature on the FORS public key *)
wp.
ecall (__xmss_pkfromsig_proof param_7 b_param_3 param_6 param_5 b_param_2 param_4 (BArray32.init_arr (W8.of_int 255)) param_3 (BArray32.init_arr (W8.of_int 255)) param_2 (BArray32.init_arr (W8.of_int 255))).
wp.
ecall (__adrs_set_tree_addr_proof param_1 (BArray32.init_arr (W8.of_int 255)) param_0 b_param_4).
wp.
ecall (__adrs_init_proof param b_param_5).
wp.

(* copy the tree index, one 32-bit word at a time *)
while (0 <= i <= 3 /\ is_init b_idx_tree 0 (4 * i) /\ valid trace_ht_verify).
- auto => &hr [[hi [hb hv]] hlt] /=.
  rewrite hv /=.
  split.
  - by smt().
  split.
  - rewrite (_ : 4 * (i{hr} + 1) = i{hr} * 4 + 4) 1:/#.
    apply BI12.is_init_set32d_grow.
    - by rewrite /= (_ : i{hr} * 4 = 4 * i{hr}) 1:/# hb.
    by smt().
  by smt().

(* the start, and the exit of both loops *)
auto => &hr h /=.
case: h => [[e1 [e2 [e3 [e4 [e5 [e6 [e7 [e8 [e9 [e10 e11]]]]]]]]]] h].
case: h => [hpr [htr [hps [hsg hpf]]]].
move: hpr htr hps hsg hpf.
rewrite e1 e4 e6 e8 e10 => hpr htr hps hsg hpf.
rewrite hpr htr hps hsg hpf /=.
move=> bt i0 tr0 hi0 [hi [hb hv]] r0 [hr0 hv0].
have hi3 : i0 = 3.
- by smt().
move: hb.
rewrite hi3 /= => hb.
rewrite hb /=.
move=> r1 [hr1 hv1].
split.
- apply (BI19200.is_init_sub _ _ _ _ _ hsg).
  - by done.
  by done.
move=> _ r2 [[hr2 hr2'] hv2].
rewrite hv hv0 hr0 hv1 hr1 hv2 hr2 hr2' /=.
move=> bt1 j0 off0 tr1 _ [_ [_ [_ hv']]] r3 hv3.
by rewrite hv' hv3.
qed.

lemma __ht_verify_proof _pk_fors _b_pk_fors _sig_ht _b_sig_ht _pkseed _b_pkseed _tree _b_tree _leaf _pkroot _b_pkroot :
  __ht_verify_spec _pk_fors _b_pk_fors _sig_ht _b_sig_ht _pkseed _b_pkseed _tree _b_tree _leaf _pkroot _b_pkroot.
proof.
hint +safety.
rewrite /__ht_verify_spec.
proc.
wp.
ecall (ht_verify_proof param_4 (BArray32.init_arr (W8.of_int 255)) param_3 (BArray19200.init_arr (W8.of_int 255)) param_2 (BArray32.init_arr (W8.of_int 255)) param_1 (BArray12.init_arr (W8.of_int 255)) param_0 param (BArray32.init_arr (W8.of_int 255))).
by auto.
qed.

(* ---- slhdsa/avx2/sct/common/misc/baseb.jinc (namespace baseb_fors) ---- *)

lemma baseb_fors____base_b_proof _baseb _b_baseb _input _b_input :
  baseb_fors____base_b_spec _baseb _b_baseb _input _b_input.
proof.
hint +safety.
rewrite /baseb_fors____base_b_spec.
proc.

(* invariant: 8 bits per byte read = 14 bits per digit written + the bits
   left in total *)
while (0 <= out <= 22 /\ to_uint in_0 * 8 = out * 14 + to_uint bits /\ to_uint bits < 8
       /\ BArray88.is_init b_baseb 0 (out * 4) /\ valid trace_baseb_fors____base_b).
- wp.

  (* refill: a byte is read only while fewer than 14 bits are left *)
  while (0 <= out < 22 /\ to_uint in_0 * 8 = out * 14 + to_uint bits /\ to_uint bits < 22
         /\ BArray88.is_init b_baseb 0 (out * 4) /\ valid trace_baseb_fors____base_b).
  - auto => &hr [[[ho0 ho1] [he [hb [hi hv]]]] hc] /=.
    rewrite W32.ultE /= in hc.
    have hin : to_uint in_0{hr} <= 38 by smt().
    have e1 : to_uint (in_0{hr} + W64.one) = to_uint in_0{hr} + 1.
    - by rewrite W64.to_uintD_small /= /#.
    have e2 : to_uint (bits{hr} + W32.of_int 8) = to_uint bits{hr} + 8.
    - by rewrite W32.to_uintD_small /= /#.
    have [hi0 _] := W64.to_uint_cmp in_0{hr}.
    rewrite e1 e2 hi hv /=.
    by smt().

  (* take one digit *)
  auto => &hr [[[ho0 ho1] [he [hb [hi hv]]]] hc] /=.
  split.
  - by smt().
  move=> b i t hc2 [[_ _] [he2 [hb2 [_ hv2]]]].
  have h4 : W32.of_int 14 \ule b by rewrite W32.uleNgt.
  have e : to_uint (b - W32.of_int 14) = to_uint b - 14 by rewrite W32.to_uintB.
  rewrite W32.uleE /= in h4.
  rewrite e hv2 /=.
  split.
  - by smt().
  split.
  - by smt().
  split.
  - by smt().
  split.
  - apply BI88.is_init_set32d_grow.
    - by rewrite /= hi.
    by smt().
  by smt().

(* all 22 digits written *)
auto => &hr [[-> _] hin] /=.
split.
- by exact hin.
move=> bb bits in0 o t ho [[_ ho1] [_ [_ [hi hv]]]].
have ho14 : o = 22 by smt().
rewrite hv /=.
move: hi.
rewrite ho14.
by done.
qed.

(* ---- slhdsa/avx2/sct/common/fors/fors_shake.jinc ---- *)

lemma __forest_label_proof _i _z :
  __forest_label_spec _i _z.
proof.
hint +safety.
rewrite /__forest_label_spec.
proc.
auto => &hr [[-> ->] hpre] /=.
rewrite !W2u32.to_uint_zeroextu64.
have [hz0 _] := W32.to_uint_cmp z{hr}.
have [hi0 hi1] := W32.to_uint_cmp i{hr}.

(* the powers of 2: 2^(a + 1) = 32768, 2^(a + 1 - z) and 2^(a - z) *)
have he2 : to_uint (W32.of_int 15 - z{hr}) = 15 - to_uint z{hr}.
- rewrite W32.to_uintB.
  - by rewrite W32.uleE /= /#.
  by done.
have hp1 := shl1_64 (W32.of_int 15) _.
- by done.
have hp2 := shl1_64 (W32.of_int 15 - z{hr}) _.
- by rewrite he2 /#.
rewrite /= in hp1.
rewrite he2 in hp2.
rewrite (shl1E 15) 1:// (shl1E (15 - to_uint z{hr})) 1:/# (shl1E (14 - to_uint z{hr})) 1:/#.
have hx : 2 ^ (15 - to_uint z{hr}) = 2 * 2 ^ (14 - to_uint z{hr}).
- rewrite (_ : 15 - to_uint z{hr} = (14 - to_uint z{hr}) + 1) 1:/# exprS 1:/#.
  by ring.
have h4096 : 2 ^ (14 - to_uint z{hr}) <= 16384.
- have h : 2 ^ (14 - to_uint z{hr}) <= 2 ^ 14.
  - apply StdOrder.IntOrder.ler_weexpn2l => /#.
  move: h.
  by rewrite (_ : 2 ^ 14 = 16384) 1://.
have h1 : 1 <= 2 ^ (14 - to_uint z{hr}).
- by apply StdOrder.IntOrder.exprn_ege1 => /#.
have hsh : to_uint ((SHL_64 W64.one (truncateu8 (W32.of_int 15 - z{hr}))).`6 `>>` W8.one)
           = 2 ^ (14 - to_uint z{hr}).
- rewrite /(`>>`) W64.to_uint_shr /=.
  - by done.
  rewrite hp2 hx.
  by smt().

(* i mod 2^(a - z), and the difference does not wrap, nor does the sum *)
have hmod : to_uint (zeroextu64 i{hr} \umod
                     ((SHL_64 W64.one (truncateu8 (W32.of_int 15 - z{hr}))).`6 `>>` W8.one))
            = to_uint i{hr} %% 2 ^ (14 - to_uint z{hr}).
- rewrite W64.umodE /ulift2 hsh W2u32.to_uint_zeroextu64 W64.of_uintK.
  rewrite modz_small.
  - by smt(modz_ge0 ltz_pmod).
  by done.
have hsub : to_uint ((SHL_64 W64.one (truncateu8 (W32.of_int 15))).`6
                     - (SHL_64 W64.one (truncateu8 (W32.of_int 15 - z{hr}))).`6)
            = 32768 - 2 ^ (15 - to_uint z{hr}).
- rewrite W64.to_uintB.
  - rewrite W64.uleE hp1 hp2.
    by smt().
  by rewrite hp1 hp2.
rewrite W64.to_uintD_small hsub hmod.
- by smt(modz_ge0 ltz_pmod).
rewrite hsh.
by smt(modz_ge0 ltz_pmod).
qed.

lemma fors_skgen_proof _sk _b_sk _skseed _b_skseed _pkseed _b_pkseed _adrs _b_adrs _idx :
  fors_skgen_spec _sk _b_sk _skseed _b_skseed _pkseed _b_pkseed _adrs _b_adrs _idx.
proof.
hint +safety.
rewrite /fors_skgen_spec.
proc.
wp.
ecall (__PRF_proof param_11 b_param param_10 (BArray32.init_arr (W8.of_int 255)) param_9 (BArray32.init_arr (W8.of_int 255)) param_8 (BArray32.init_arr (W8.of_int 255))).
wp.
ecall (__adrs_set_tree_index_proof param_7 (BArray32.init_arr (W8.of_int 255)) param_6).
wp.
ecall (__adrs_set_key_pair_addr_proof param_5 (BArray32.init_arr (W8.of_int 255)) param_4).
wp.
ecall (__adrs_get_key_pair_addr_proof param_3 (BArray32.init_arr (W8.of_int 255))).
wp.
ecall (__adrs_set_type_and_clear_proof param_2 (BArray32.init_arr (W8.of_int 255)) param_1).
wp.
ecall (__adrs_clone_proof param_0 b_param_0 param (BArray32.init_arr (W8.of_int 255))).
by auto.
qed.

lemma __fors_skgen_proof _sk _b_sk _skseed _b_skseed _pkseed _b_pkseed _adrs _b_adrs _idx :
  __fors_skgen_spec _sk _b_sk _skseed _b_skseed _pkseed _b_pkseed _adrs _b_adrs _idx.
proof.
hint +safety.
rewrite /__fors_skgen_spec.
proc.
wp.
ecall (fors_skgen_proof param_3 b_param param_2 (BArray32.init_arr (W8.of_int 255)) param_1 (BArray32.init_arr (W8.of_int 255)) param_0 (BArray32.init_arr (W8.of_int 255)) param).
by auto.
qed.

lemma fors_leaves_x4_proof _leaves _b_leaves _skseed _b_skseed _pkseed _b_pkseed _adrs _b_adrs _idx :
  fors_leaves_x4_spec _leaves _b_leaves _skseed _b_skseed _pkseed _b_pkseed _adrs _b_adrs _idx.
proof.
hint +safety.
rewrite /fors_leaves_x4_spec.
proc.
do 2!(unroll for ^while).
wp.
ecall (thash_x4_n__thash_x4_proof param_17 b_param_0 param_16 (BArray128.init_arr (W8.of_int 255)) param_15 (BArray32.init_arr (W8.of_int 255)) param_14 (BArray32.init_arr (W8.of_int 255)) param_13 b_param).
wp.
ecall (thash_x4_n__thash_x4_proof param_12 b_param_3 param_11 b_param_2 param_10 (BArray32.init_arr (W8.of_int 255)) param_9 (BArray32.init_arr (W8.of_int 255)) param_8 b_param_1).
wp.
ecall (__adrs_set_key_pair_addr_proof param_7 (BArray32.init_arr (W8.of_int 255)) param_6).
wp.
ecall (__adrs_get_key_pair_addr_proof param_5 (BArray32.init_arr (W8.of_int 255))).
wp.
ecall (__adrs_set_type_and_clear_proof param_4 (BArray32.init_arr (W8.of_int 255)) param_3).
wp.
ecall (__adrs_clone_proof param_2 b_param_4 param_1 (BArray32.init_arr (W8.of_int 255))).
wp.
ecall (__copy_nbytes_proof param_0 b_param_5 param (BArray32.init_arr (W8.of_int 255))).
wp.
ecall (__copy_nbytes_proof param_0 b_param_5 param (BArray32.init_arr (W8.of_int 255))).
wp.
ecall (__copy_nbytes_proof param_0 b_param_5 param (BArray32.init_arr (W8.of_int 255))).
wp.
ecall (__copy_nbytes_proof param_0 b_param_5 param (BArray32.init_arr (W8.of_int 255))).
by auto.
qed.

lemma __fors_leaves_x4_proof _leaves _b_leaves _skseed _b_skseed _pkseed _b_pkseed _adrs _b_adrs _idx :
  __fors_leaves_x4_spec _leaves _b_leaves _skseed _b_skseed _pkseed _b_pkseed _adrs _b_adrs _idx.
proof.
hint +safety.
rewrite /__fors_leaves_x4_spec.
proc.
wp.
ecall (fors_leaves_x4_proof param_3 b_param param_2 (BArray32.init_arr (W8.of_int 255)) param_1 (BArray32.init_arr (W8.of_int 255)) param_0 (BArray32.init_arr (W8.of_int 255)) param).
by auto.
qed.

clone SubInitKeep as SK1048544_32 with theory SB <- SBArray1048544_32.
clone SubInitKeep as SK1048544_128 with theory SB <- SBArray1048544_128.
clone SubInitKeep as SK1048544_256 with theory SB <- SBArray1048544_256.

(* fors_node: a block of p nodes (p = 2^(z - l)) starting at p * i stays
   contiguous modulo 2^(a - l) = p * q (q = 2^(a - z)) *)
lemma mod_block (p q i d : int) : 0 < p => 0 < q => 0 <= i => 0 <= d < p =>
  (p * i + d) %% (p * q) = p * (i %% q) + d.
proof.
move=> hp hq hi hd.
have e : p * i + d = (i %/ q) * (p * q) + (p * (i %% q) + d).
- rewrite {1}(divz_eq i q).
  by ring.
rewrite e modzMDl modz_small.
- have h0 := modz_ge0 i q _.
  - by smt().
  have h1 := ltz_pmod i q _.
  - by done.
  have h2 : p * (i %% q) + d < p * (i %% q + 1) by smt().
  have h3 : p * (i %% q + 1) <= p * q.
  - apply StdOrder.IntOrder.ler_wpmul2l.
    - by smt().
    by smt().
  split.
  - by smt().
  by smt().
by done.
qed.

lemma pow2_ge1 k : 0 <= k => 1 <= 2 ^ k.
proof.
move=> hk.
by apply StdOrder.IntOrder.exprn_ege1.
qed.

lemma pow2_split (a b : int) : 0 <= a => 0 <= b => 2 ^ (a + b) = 2 ^ a * 2 ^ b.
proof.
move=> ha hb.
by rewrite exprD_nneg.
qed.

lemma pow2_mono (a b : int) : 0 <= a <= b => 2 ^ a <= 2 ^ b.
proof.
move=> h.
by apply StdOrder.IntOrder.ler_weexpn2l.
qed.

(* node n of the block below (i, z) on layer l: the label offset of the
   contract, n mod 2^(a - l), is the offset of the block, 2^(z - l) (i mod
   2^(a - z)), plus the offset in the block *)
lemma fors_label_pos (z i l n : int) : 0 <= l <= z <= 14 => 0 <= i =>
  2 ^ (z - l) * i <= n < 2 ^ (z - l) * (i + 1) =>
  n %% 2 ^ (14 - l) = 2 ^ (z - l) * (i %% 2 ^ (14 - z)) + (n - 2 ^ (z - l) * i).
proof.
move=> hl hi [hn1 hn2].
have e : 2 ^ (14 - l) = 2 ^ (z - l) * 2 ^ (14 - z).
- rewrite -pow2_split 1,2:/#.
  by rewrite (_ : z - l + (14 - z) = 14 - l) 1:/#.
rewrite e (_ : n = 2 ^ (z - l) * i + (n - 2 ^ (z - l) * i)) 1:/#.
rewrite mod_block.
- by smt(pow2_ge1).
- by smt(pow2_ge1).
- by done.
- by smt().
by ring.
qed.

(* c nodes from n stay inside the layer: below 2^(a + 1) - 2^(a - l) *)
lemma fors_label_lt (z i l n c : int) : 0 <= l <= z <= 14 => 0 <= i => 0 <= c =>
  2 ^ (z - l) * i <= n => n + c <= 2 ^ (z - l) * (i + 1) =>
  32768 - 2 ^ (15 - l) + 2 ^ (z - l) * (i %% 2 ^ (14 - z)) + (n - 2 ^ (z - l) * i) + c
  <= 32768 - 2 ^ (14 - l).
proof.
move=> hl hi hc hn1 hn2.
have e : 2 ^ (14 - l) = 2 ^ (z - l) * 2 ^ (14 - z).
- rewrite -pow2_split 1,2:/#.
  by rewrite (_ : z - l + (14 - z) = 14 - l) 1:/#.
have e7 : 2 ^ (15 - l) = 2 * 2 ^ (14 - l).
- rewrite (_ : 15 - l = (14 - l) + 1) 1:/# exprS 1:/#.
  by done.
have hr := ltz_pmod i (2 ^ (14 - z)) _.
- by smt(pow2_ge1).
have h3 : 2 ^ (z - l) * (i %% 2 ^ (14 - z) + 1) <= 2 ^ (z - l) * 2 ^ (14 - z).
- apply StdOrder.IntOrder.ler_wpmul2l.
  - by smt(pow2_ge1).
  by smt().
by smt().
qed.

(* the state of the node loop of fors_node: the layers below `layer` are
   done, and of `layer` the nodes below (i, z) from 2^(z - layer) * i up to
   `node`; in the flat tree the block of layer l starts at
   2^(a + 1) - 2^(a + 1 - l) + 2^(z - l) * (i mod 2^(a - z)) *)
op fors_node_inv (z i layer rightmost node : W32.t) (node_addr : W64.t)
                 (f : BArray1048544.t) =
  to_uint z <= 14 /\ to_uint i < 22 * 2 ^ (14 - to_uint z)
  /\ to_uint layer <= to_uint z
  /\ (forall l, 0 <= l < to_uint layer =>
        BArray1048544.is_init f
          (32 * (32768 - 2 ^ (15 - l) + 2 ^ (to_uint z - l) * (to_uint i %% 2 ^ (14 - to_uint z))))
          (32 * 2 ^ (to_uint z - l)))
  /\ to_uint rightmost = 2 ^ (to_uint z - to_uint layer) * (to_uint i + 1)
  /\ 2 ^ (to_uint z - to_uint layer) * to_uint i <= to_uint node
  /\ to_uint node <= to_uint rightmost
  /\ BArray1048544.is_init f
       (32 * (32768 - 2 ^ (15 - to_uint layer)
              + 2 ^ (to_uint z - to_uint layer) * (to_uint i %% 2 ^ (14 - to_uint z))))
       (32 * (to_uint node - 2 ^ (to_uint z - to_uint layer) * to_uint i))
  /\ (to_uint layer = to_uint z =>
      to_uint i < to_uint node =>
      to_uint node_addr = 32 * (32768 - 2 ^ (15 - to_uint z) + to_uint i %% 2 ^ (14 - to_uint z))).

(* the flat-tree position of node n of the current layer *)
op fors_pos (z i layer n : W32.t) =
  32768 - 2 ^ (15 - to_uint layer)
  + 2 ^ (to_uint z - to_uint layer) * (to_uint i %% 2 ^ (14 - to_uint z))
  + (to_uint n - 2 ^ (to_uint z - to_uint layer) * to_uint i).

(* one step of the node loop: c new nodes written at the position of node *)
lemma fors_node_inv_step z i layer rightmost node node_addr (f f' : BArray1048544.t)
                         c (n' : W32.t) (a' : W64.t) :
  fors_node_inv z i layer rightmost node node_addr f =>
  1 <= c => to_uint node + c <= to_uint rightmost =>
  to_uint n' = to_uint node + c =>
  (forall k l, BArray1048544.is_init f k l => BArray1048544.is_init f' k l) =>
  BArray1048544.is_init f' (32 * fors_pos z i layer node) (32 * c) =>
  (to_uint layer = to_uint z => to_uint a' = 32 * fors_pos z i layer node) =>
  fors_node_inv z i layer rightmost n' a' f'.
proof.
rewrite /fors_node_inv /fors_pos.
move=> [hz [hi [hl [hf [hr [hs [hn [hinit ha]]]]]]]] hc hcr hn' hm hnew ha'.
rewrite hz hi hl hr /=.
split.
- move=> l hl'.
  apply hm.
  by apply hf.
split.
- by smt().
split.
- by smt().
split.
- have h1 := hm _ _ hinit.
  move: h1 hnew.
  rewrite /is_init hn'.
  by smt().
move=> hlz hsn.
rewrite ha' //.
move: hs hr.
rewrite hlz (_ : to_uint z - to_uint z = 0) 1:/# expr0 /=.
by smt().
qed.

(* before a node of the layer is written, the node address is free *)
lemma fors_node_inv_addr z i layer rightmost node node_addr (f : BArray1048544.t) (a' : W64.t) :
  fors_node_inv z i layer rightmost node node_addr f =>
  to_uint node < to_uint rightmost =>
  fors_node_inv z i layer rightmost node a' f.
proof.
rewrite /fors_node_inv.
move=> [hz [hi [hl [hf [hr [hs [hn [hinit ha]]]]]]]] hlt.
split.
- by exact hz.
split.
- by exact hi.
split.
- by exact hl.
split.
- by exact hf.
split.
- by exact hr.
split.
- by exact hs.
split.
- by exact hn.
split.
- by exact hinit.
move=> hlz hin.
move: hs hr.
rewrite hlz (_ : to_uint z - to_uint z = 0) 1:/# expr0 /=.
by smt().
qed.

(* the label of the contract of __forest_label for node n of the layer,
   times 32: the byte address of the node in the flat tree *)
lemma fors_label_addr z i layer n (lab : W64.t) :
  to_uint z <= 14 => to_uint layer <= to_uint z =>
  2 ^ (to_uint z - to_uint layer) * to_uint i <= to_uint n
    < 2 ^ (to_uint z - to_uint layer) * (to_uint i + 1) =>
  to_uint lab = 32768 - (1 `<<` 15 - to_uint layer)
                + to_uint n %% (1 `<<` 14 - to_uint layer) =>
  to_uint lab = fors_pos z i layer n
  /\ to_uint (lab * W64.of_int 32) = 32 * fors_pos z i layer n.
proof.
move=> hz hl hn hlab.
have [hl0 _] := W32.to_uint_cmp layer.
have [hi0 _] := W32.to_uint_cmp i.
have hb := fors_label_lt (to_uint z) (to_uint i) (to_uint layer) (to_uint n) 0 _ _ _ _ _.
- by smt().
- by done.
- by done.
- by smt().
- by smt().
have hp := fors_label_pos (to_uint z) (to_uint i) (to_uint layer) (to_uint n) _ _ _.
- by smt().
- by done.
- by done.
have e : to_uint lab = fors_pos z i layer n.
- rewrite hlab (shl1E (15 - to_uint layer)) 1:/# (shl1E (14 - to_uint layer)) 1:/# hp.
  rewrite /fors_pos.
  by ring.
split.
- by exact e.
have hge : 0 <= fors_pos z i layer n.
- rewrite /fors_pos.
  have := modz_ge0 (to_uint i) (2 ^ (14 - to_uint z)) _.
  - by smt(pow2_ge1).
  have := pow2_mono (15 - to_uint layer) 15 _.
  - by smt().
  have := pow2_ge1 (to_uint z - to_uint layer) _.
  - by smt().
  by smt().
rewrite W64.to_uintM_small e /=.
- move: hb.
  rewrite /fors_pos.
  have := pow2_ge1 (14 - to_uint layer) _.
  - by smt().
  by smt().
by ring.
qed.

lemma fors_node_proof _root _b_root _skseed _b_skseed _i _z _pkseed _b_pkseed _adrs _b_adrs :
  fors_node_spec _root _b_root _skseed _b_skseed _i _z _pkseed _b_pkseed _adrs _b_adrs.
proof.
hint +safety.
rewrite /fors_node_spec.
proc.
wp.
ecall (__copy_nbytes_proof param_43 b_param_0 param_42 b_param).
wp.
while (to_uint z <= 14 /\ to_uint i < 22 * 2 ^ (14 - to_uint z)
       /\ to_uint layer <= to_uint z + 1
       /\ (forall l, 0 <= l < to_uint layer =>
             BArray1048544.is_init b_flat_tree
               (32 * (32768 - 2 ^ (15 - l) + 2 ^ (to_uint z - l) * (to_uint i %% 2 ^ (14 - to_uint z))))
               (32 * 2 ^ (to_uint z - l)))
       /\ (to_uint layer = to_uint z + 1 =>
             to_uint node_addr = 32 * (32768 - 2 ^ (15 - to_uint z) + to_uint i %% 2 ^ (14 - to_uint z)))
       /\ valid trace_fors_node).
- wp.
  while (fors_node_inv z i layer rightmost node node_addr b_flat_tree
         /\ valid trace_fors_node).
  + wp.

    if.

    (* layer 0: the leaves, four at a time or one *)
    - seq 26 : (fors_node_inv z i layer rightmost node node_addr b_flat_tree
                /\ valid trace_fors_node /\ node \ult rightmost /\ layer = W32.zero
                /\ to_uint node_addr = 32 * fors_pos z i layer node
                /\ to_uint avail_nodes = to_uint rightmost - to_uint node).
      + wp.
        ecall (__forest_label_proof param_4 param_3).
        wp.
        ecall (__adrs_set_tree_index_proof param_2 (BArray32.init_arr (W8.of_int 255)) param_1).
        wp.
        ecall (__adrs_set_tree_height_proof param_0 (BArray32.init_arr (W8.of_int 255)) param).
        auto => &hr [[[hinv hv] hn] hl0] /=.
        have hinv0 := hinv.
        move: hinv0.
        rewrite /fors_node_inv => [[hz [hi [hl [hf [hrm [hs [hnr _]]]]]]]].
        have hn' : to_uint node{hr} < to_uint rightmost{hr} by rewrite -W32.ultE.
        rewrite !W2u32.to_uint_zeroextu64.
        move=> r0 [hr0 hv0] r1 [hr1 hv1].
        split.
        - by smt().
        move=> _ r2 [[_ [_ [_ [_ [_ [_ hlab]]]]]] hv2].
        have [hl1 hl2] := fors_label_addr z{hr} i{hr} layer{hr} node{hr} r2.`1 hz hl _ hlab.
        - by smt().
        split.
        - have := fors_node_inv_addr _ _ _ _ _ _ _ (r2.`1 * W64.of_int 32) hinv hn'.
          rewrite /fors_node_inv.
          by done.
        rewrite hv hv0 hv1 hv2 hr0 hr1 hn hl0 hl2 /=.
        have := W64.to_uint_cmp r2.`1.
        move: hlab.
        rewrite hl0 /= (shl1E 15) 1:// (shl1E 14) 1:// /=.
        move=> hlab hc.
        rewrite hlab /=.
        split.
        - by smt(modz_ge0 ltz_pmod).
        rewrite W32.to_uintB.
        - by rewrite W32.uleE /#.
        by done.

      if.

      (* four leaves, 16384 bytes at the node's address *)
      + wp.
        ecall (__fors_leaves_x4_proof param_9 b_param_1 param_8 (BArray32.init_arr (W8.of_int 255))
                 param_7 (BArray32.init_arr (W8.of_int 255)) param_6 (BArray32.init_arr (W8.of_int 255))
                 param_5).
        auto => &hr [[hinv [hv [hn [hl0 [hna hav]]]]] h4] /=.
        move=> r [hr2 hr3].
        have hinv0 := hinv.
        move: hinv0.
        rewrite /fors_node_inv => [[hz [hi [hl [hf [hrm [hs [hnr _]]]]]]]].
        have hn' : to_uint node{hr} < to_uint rightmost{hr} by rewrite -W32.ultE.
        have h4' : to_uint node{hr} + 4 <= to_uint rightmost{hr}.
        - move: h4.
          rewrite W32.uleE hav.
          by smt().
        have [hi0 _] := W32.to_uint_cmp i{hr}.
        have hb := fors_label_lt (to_uint z{hr}) (to_uint i{hr}) (to_uint layer{hr}) (to_uint node{hr}) 4 _ _ _ hs _.
        - by smt(W32.to_uint_cmp).
        - by done.
        - by done.
        - by smt().
        have hp1 := pow2_ge1 (14 - to_uint layer{hr}) _.
        - by smt().
        have hp0 : 0 <= fors_pos z{hr} i{hr} layer{hr} node{hr}.
        - rewrite /fors_pos.
          have := modz_ge0 (to_uint i{hr}) (2 ^ (14 - to_uint z{hr})) _.
          - by smt(pow2_ge1).
          have := pow2_mono (15 - to_uint layer{hr}) 15 _.
          - by smt(W32.to_uint_cmp).
          by smt(pow2_ge1).
        rewrite /fors_pos in hb.
        rewrite hna.
        split.
        - have := fors_node_inv_step z{hr} i{hr} layer{hr} rightmost{hr} node{hr} node_addr{hr} b_flat_tree{hr}
            (SBArray1048544_128.set_sub b_flat_tree{hr} (32 * fors_pos z{hr} i{hr} layer{hr} node{hr})
               (BArray128.init_arr (W8.of_int 255)))
            4 (node{hr} + W32.of_int 4) node_addr{hr} hinv _ _ _ _ _ _.
          - by done.
          - by done.
          - rewrite W32.to_uintD_small /=.
            - have := W32.to_uint_cmp rightmost{hr}.
              by smt().
            by done.
          - move=> k l h.
            by apply SK1048544_128.is_init_set_sub_init.
          - rewrite SBI1048544_128.is_init_set_sub_sub //=.
            - by smt().
            by smt().
          - by rewrite hna.
          rewrite /fors_node_inv hna.
          by done.
        by smt().

      (* one leaf: the secret value, then its hash, 32 bytes at the node's address *)
      wp.
      ecall (__F_proof param_17 b_param_2 param_16 (BArray32.init_arr (W8.of_int 255)) param_15 (BArray32.init_arr (W8.of_int 255))).
      wp.
      ecall (__fors_skgen_proof param_14 b_param_3 param_13 (BArray32.init_arr (W8.of_int 255))
               param_12 (BArray32.init_arr (W8.of_int 255)) param_11 (BArray32.init_arr (W8.of_int 255))
               param_10).
      auto => &hr [[hinv [hv [hn [hl0 [hna hav]]]]] h4] /=.
      move=> r0 [hr0 hv0].
      have hinv0 := hinv.
      move: hinv0.
      rewrite /fors_node_inv => [[hz [hi [hl [hf [hrm [hs [hnr _]]]]]]]].
      have hn' : to_uint node{hr} < to_uint rightmost{hr} by rewrite -W32.ultE.
      have [hi0 _] := W32.to_uint_cmp i{hr}.
      have hb := fors_label_lt (to_uint z{hr}) (to_uint i{hr}) (to_uint layer{hr}) (to_uint node{hr}) 1 _ _ _ hs _.
      - by smt(W32.to_uint_cmp).
      - by done.
      - by done.
      - by smt().
      have hp1 := pow2_ge1 (14 - to_uint layer{hr}) _.
      - by smt().
      have hp0 : 0 <= fors_pos z{hr} i{hr} layer{hr} node{hr}.
      - rewrite /fors_pos.
        have := modz_ge0 (to_uint i{hr}) (2 ^ (14 - to_uint z{hr})) _.
        - by smt(pow2_ge1).
        have := pow2_mono (15 - to_uint layer{hr}) 15 _.
        - by smt(W32.to_uint_cmp).
        by smt(pow2_ge1).
      rewrite /fors_pos in hb.
      rewrite hna.
      split.
      - rewrite SBI1048544_32.is_init_get_sub //=.
        - by smt().
        - by smt().
        rewrite SBI1048544_32.is_init_set_sub_sub //=.
        - by smt().
        by smt().
      move=> _ r1 [hr1 hv1].
      split.
      - have := fors_node_inv_step z{hr} i{hr} layer{hr} rightmost{hr} node{hr} node_addr{hr} b_flat_tree{hr}
          (SBArray1048544_32.set_sub
            (SBArray1048544_32.set_sub b_flat_tree{hr} (32 * fors_pos z{hr} i{hr} layer{hr} node{hr})
               (BArray32.init_arr (W8.of_int 255)))
            (32 * fors_pos z{hr} i{hr} layer{hr} node{hr}) (BArray32.init_arr (W8.of_int 255)))
          1 (node{hr} + W32.one) node_addr{hr} hinv _ _ _ _ _ _.
        - by done.
        - by smt().
        - rewrite W32.to_uintD_small /=.
          - have := W32.to_uint_cmp rightmost{hr}.
            by smt().
          by done.
        - move=> k l h.
          apply SK1048544_32.is_init_set_sub_init.
          by apply SK1048544_32.is_init_set_sub_init.
        - rewrite SBI1048544_32.is_init_set_sub_sub //=.
          - by smt().
          by smt().
        - by rewrite hna.
        rewrite /fors_node_inv hna.
        by done.
      by smt().

    (* layer > 0: the parents of nodes of the layer below *)
    seq 38 : (fors_node_inv z i layer rightmost node node_addr b_flat_tree
              /\ valid trace_fors_node /\ node \ult rightmost /\ layer <> W32.zero
              /\ to_uint lnode = 32 * fors_pos z i (layer - W32.one) (node * W32.of_int 2)
              /\ to_uint (node * W32.of_int 2) = 2 * to_uint node
              /\ to_uint node_addr = 32 * fors_pos z i layer node
              /\ to_uint avail_nodes = to_uint rightmost - to_uint node).
    - wp.
      ecall (__forest_label_proof param_25 param_24).
      wp.
      ecall (__adrs_set_tree_index_proof param_23 (BArray32.init_arr (W8.of_int 255)) param_22).
      wp.
      ecall (__adrs_set_tree_height_proof param_21 (BArray32.init_arr (W8.of_int 255)) param_20).
      wp.
      ecall (__forest_label_proof param_19 param_18).
      auto => &hr [[[hinv hv] hn] hl0] /=.
      have hinv0 := hinv.
      move: hinv0.
      rewrite /fors_node_inv => [[hz [hi [hl [hf [hrm [hs [hnr _]]]]]]]].
      have hn' : to_uint node{hr} < to_uint rightmost{hr} by rewrite -W32.ultE.
      have [hl00 _] := W32.to_uint_cmp layer{hr}.
      have [hi0 _] := W32.to_uint_cmp i{hr}.
      have hL1 : 1 <= to_uint layer{hr}.
      - have : to_uint layer{hr} <> 0.
        - by smt(W32.to_uint_eq W32.to_uint0).
        by smt().
      have hlm : to_uint (layer{hr} - W32.one) = to_uint layer{hr} - 1.
      - rewrite W32.to_uintB.
        - by rewrite W32.uleE /#.
        by done.
      have hp1 : 2 ^ (to_uint z{hr} - (to_uint layer{hr} - 1)) = 2 * 2 ^ (to_uint z{hr} - to_uint layer{hr}).
      - rewrite (_ : to_uint z{hr} - (to_uint layer{hr} - 1) = to_uint z{hr} - to_uint layer{hr} + 1) 1:/#.
        by rewrite exprS 1:/#.
      have hR : to_uint rightmost{hr} <= 22 * 16384.
      - rewrite hrm.
        have e : 2 ^ (to_uint z{hr} - to_uint layer{hr}) * 2 ^ (14 - to_uint z{hr}) = 2 ^ (14 - to_uint layer{hr}).
        - rewrite -pow2_split 1,2:/#.
          by rewrite (_ : to_uint z{hr} - to_uint layer{hr} + (14 - to_uint z{hr}) = 14 - to_uint layer{hr}) 1:/#.
        have h16384 := pow2_mono (14 - to_uint layer{hr}) 14 _.
        - by smt().
        have hpz := pow2_ge1 (to_uint z{hr} - to_uint layer{hr}) _.
        - by smt().
        have : 2 ^ (to_uint z{hr} - to_uint layer{hr}) * (to_uint i{hr} + 1)
               <= 2 ^ (to_uint z{hr} - to_uint layer{hr}) * (22 * 2 ^ (14 - to_uint z{hr})).
        - apply StdOrder.IntOrder.ler_wpmul2l.
          - by smt().
          by smt().
        move=> h.
        have e2 : 2 ^ (to_uint z{hr} - to_uint layer{hr}) * (22 * 2 ^ (14 - to_uint z{hr}))
                  = 22 * 2 ^ (14 - to_uint layer{hr}).
        - rewrite -e.
          by ring.
        move: h16384.
        rewrite (_ : 2 ^ 14 = 16384) 1://.
        by smt().
      have hn2 : to_uint (node{hr} * W32.of_int 2) = 2 * to_uint node{hr}.
      - rewrite W32.to_uintM_small /=.
        - by smt().
        by ring.
      rewrite !W2u32.to_uint_zeroextu64 hlm hn2 /=.
      split.
      - by smt().
      move=> _ r0 [[_ [_ [_ [_ [_ [_ hlab0]]]]]] hv0] r1 [hr1 hv1] r2 [hr2 hv2].
      split.
      - by smt().
      move=> _ r3 [[_ [_ [_ [_ [_ [_ hlab3]]]]]] hv3].
      have [_ ha0] := fors_label_addr z{hr} i{hr} (layer{hr} - W32.one) (node{hr} * W32.of_int 2) r0.`1 hz _ _ _.
      - rewrite hlm.
        by smt().
      - rewrite hlm hn2 hp1.
        by smt().
      - rewrite hlm hn2 hlab0 (shl1E 15) 1:// /=.
        by done.
      have [_ ha3] := fors_label_addr z{hr} i{hr} layer{hr} node{hr} r3.`1 hz hl _ _.
      - by smt().
      - rewrite hlab3 (shl1E 15) 1:// /=.
        by done.
      split.
      - have := fors_node_inv_addr _ _ _ _ _ _ _ (r3.`1 * W64.of_int 32) hinv hn'.
        rewrite /fors_node_inv.
        by done.
      rewrite hv hv0 hv1 hr1 hv2 hr2 hv3 hn hl0 ha0 ha3 /=.
      move: hlab0 hlab3.
      rewrite (shl1E 15) 1:// /=.
      move=> hlab0 hlab3.
      rewrite hlab0 hlab3 /=.
      have h0 := W64.to_uint_cmp r0.`1.
      have h3 := W64.to_uint_cmp r3.`1.
      rewrite -hlab0 -hlab3.
      rewrite (shl1E (15 - (to_uint layer{hr} - 1))) 1:/# (shl1E (14 - (to_uint layer{hr} - 1))) 1:/#.
      rewrite (shl1E (15 - to_uint layer{hr})) 1:/# (shl1E (14 - to_uint layer{hr})) 1:/#.
      rewrite (_ : 14 - (to_uint layer{hr} - 1) = 15 - to_uint layer{hr}) 1:/#.
      have hq := pow2_mono (15 - (to_uint layer{hr} - 1)) 15 _.
      - by smt().
      have hp := pow2_ge1 (14 - to_uint layer{hr}) _.
      - by smt().
      have hc := pow2_mono (15 - to_uint layer{hr}) 14 _.
      - by smt().
      have hb := pow2_mono (14 - to_uint layer{hr}) 14 _.
      - by smt().
      have ha := pow2_ge1 (15 - to_uint layer{hr}) _.
      - by smt().
      move: hq hc hb h0 h3.
      rewrite (_ : 2 ^ 15 = 32768) 1:// (_ : 2 ^ 14 = 16384) 1:// /ptr_modulus /=.
      move=> hq hc hb h0 h3.
      split.
      - by smt().
      rewrite W32.to_uintB.
      - by rewrite W32.uleE /#.
      by done.

    if.

    (* four parents at once: thash_x4 over eight children *)
    - unroll for ^while.
      unroll for ^while.
      wp.
      ecall (__copy_nbytes_proof param_32 b_param_5 param_31 b_param_4).
      wp.
      ecall (__copy_nbytes_proof param_32 b_param_5 param_31 b_param_4).
      wp.
      ecall (__copy_nbytes_proof param_32 b_param_5 param_31 b_param_4).
      wp.
      ecall (__copy_nbytes_proof param_32 b_param_5 param_31 b_param_4).
      wp.
      ecall (thash_x4_2n__thash_x4_proof param_30 b_param_8 param_29 b_param_7 param_28 (BArray32.init_arr (W8.of_int 255)) param_27 (BArray32.init_arr (W8.of_int 255)) param_26 b_param_6).
      auto => &hr [[hinv [hv [hn [hl0 [hln [hn2 [hna hav]]]]]]] h4] /=.
      rewrite SK1048544_256.set_sub_get_sub.
      have hinv0 := hinv.
      move: hinv0.
      rewrite /fors_node_inv => [[hz [hi [hl [hf [hrm [hs [hnr _]]]]]]]].
      have [hl00 _] := W32.to_uint_cmp layer{hr}.
      have [hi0 _] := W32.to_uint_cmp i{hr}.
      have hL1 : 1 <= to_uint layer{hr}.
      - have : to_uint layer{hr} <> 0.
        - by smt(W32.to_uint_eq W32.to_uint0).
        by smt().
      have hlm : to_uint (layer{hr} - W32.one) = to_uint layer{hr} - 1.
      - rewrite W32.to_uintB.
        - by rewrite W32.uleE /#.
        by done.
      have h4' : to_uint node{hr} + 4 <= to_uint rightmost{hr}.
      - move: h4.
        rewrite W32.uleE hav /=.
        by smt().
      have hp1 : 2 ^ (to_uint z{hr} - (to_uint layer{hr} - 1)) = 2 * 2 ^ (to_uint z{hr} - to_uint layer{hr}).
      - rewrite (_ : to_uint z{hr} - (to_uint layer{hr} - 1) = to_uint z{hr} - to_uint layer{hr} + 1) 1:/#.
        by rewrite exprS 1:/#.
      have hbP := fors_label_lt (to_uint z{hr}) (to_uint i{hr}) (to_uint layer{hr}) (to_uint node{hr}) 4 _ _ _ hs _.
      - by smt().
      - by done.
      - by done.
      - by smt().
      have hbQ := fors_label_lt (to_uint z{hr}) (to_uint i{hr}) (to_uint layer{hr} - 1) (2 * to_uint node{hr}) 8 _ _ _ _ _.
      - by smt().
      - by done.
      - by done.
      - rewrite hp1.
        by smt().
      - rewrite hp1.
        by smt().
      have hp6 := pow2_ge1 (14 - to_uint layer{hr}) _.
      - by smt().
      have hp9 := pow2_ge1 (14 - (to_uint layer{hr} - 1)) _.
      - by smt().
      have hp7 := pow2_mono (15 - to_uint layer{hr}) 15 _.
      - by smt().
      have hp8 := pow2_mono (15 - (to_uint layer{hr} - 1)) 15 _.
      - by smt().
      have hpz := pow2_ge1 (to_uint z{hr} - to_uint layer{hr}) _.
      - by smt().
      have hm0 := modz_ge0 (to_uint i{hr}) (2 ^ (14 - to_uint z{hr})) _.
      - by smt(pow2_ge1).
      move: hln hna hbP hbQ hp7 hp8.
      rewrite /fors_pos hlm hn2 hp1 (_ : 2 ^ 15 = 32768) 1://.
      move=> hln hna hbP hbQ hp7 hp8.
      have hna24 : to_uint (node_addr{hr} + W64.of_int 32) = to_uint node_addr{hr} + 32.
      - rewrite W64.to_uintD_small /=.
        - by smt().
        by done.
      have hna48 : to_uint (node_addr{hr} + W64.of_int 64) = to_uint node_addr{hr} + 64.
      - rewrite W64.to_uintD_small /=.
        - by smt().
        by done.
      have hna72 : to_uint (node_addr{hr} + W64.of_int 96) = to_uint node_addr{hr} + 96.
      - rewrite W64.to_uintD_small /=.
        - by smt().
        by done.
      have hch := hf (to_uint layer{hr} - 1) _.
      - by smt().
      move: hch.
      rewrite hp1 => hch.
      rewrite hna24 hna48 hna72.
      split.
      - rewrite SBI1048544_256.is_init_get_sub //=.
        - by smt(W64.to_uint_cmp).
        - by smt().
        apply (BI1048544.is_init_sub _ _ _ _ _ hch).
        - by smt().
        by smt().
      move=> _ r0 [hr0 hv0] r1 [hr1 hv1] r2 [hr2 hv2] r3 [hr3 hv3] r4 [hr4 hv4].
      rewrite hv hv0 hv1 hv2 hv3 hv4 hr0 hr1 hr2 hr3 hr4 /=.
      split.
      - have := fors_node_inv_step z{hr} i{hr} layer{hr} rightmost{hr} node{hr} node_addr{hr} b_flat_tree{hr}
          (SBArray1048544_32.set_sub
            (SBArray1048544_32.set_sub
              (SBArray1048544_32.set_sub
                (SBArray1048544_32.set_sub b_flat_tree{hr} (to_uint node_addr{hr})
                  (BArray32.init_arr (W8.of_int 255))) (to_uint node_addr{hr} + 32)
                (BArray32.init_arr (W8.of_int 255))) (to_uint node_addr{hr} + 64)
              (BArray32.init_arr (W8.of_int 255))) (to_uint node_addr{hr} + 96)
            (BArray32.init_arr (W8.of_int 255)))
          4 (node{hr} + W32.of_int 4) node_addr{hr} hinv _ _ _ _ _ _.
        - by done.
        - by done.
        - rewrite W32.to_uintD_small /=.
          - have := W32.to_uint_cmp rightmost{hr}.
            by smt().
          by done.
        - move=> k l h.
          by do 4! apply SK1048544_32.is_init_set_sub_init.
        - rewrite /fors_pos -hna /is_init => j hj1 hj2.
          rewrite !SBArray1048544_32.is_init_cell_set.
          by smt(BArray32.init_arrP).
        - by rewrite /fors_pos -hna.
        rewrite /fors_node_inv.
        by done.
      by smt(W64.to_uint_cmp).

    (* one parent: H over the two children *)
    wp.
    ecall (__H_proof param_41 b_param_9 param_40 (BArray32.init_arr (W8.of_int 255)) param_39 (BArray32.init_arr (W8.of_int 255)) param_38 (BArray32.init_arr (W8.of_int 255)) param_37 (BArray32.init_arr (W8.of_int 255))).
    wp.
    ecall (__copy_nbytes_proof param_36 b_param_11 param_35 b_param_10).
    wp.
    ecall (__copy_nbytes_proof param_34 b_param_13 param_33 b_param_12).
    auto => &hr [[hinv [hv [hn [hl0 [hln [hn2 [hna hav]]]]]]] h4] /=.
    have hinv0 := hinv.
    move: hinv0.
    rewrite /fors_node_inv => [[hz [hi [hl [hf [hrm [hs [hnr _]]]]]]]].
    have [hl00 _] := W32.to_uint_cmp layer{hr}.
    have [hi0 _] := W32.to_uint_cmp i{hr}.
    have hL1 : 1 <= to_uint layer{hr}.
    - have : to_uint layer{hr} <> 0.
      - by smt(W32.to_uint_eq W32.to_uint0).
      by smt().
    have hlm : to_uint (layer{hr} - W32.one) = to_uint layer{hr} - 1.
    - rewrite W32.to_uintB.
      - by rewrite W32.uleE /#.
      by done.
    have h1' : to_uint node{hr} + 1 <= to_uint rightmost{hr}.
    - move: hn.
      rewrite W32.ultE.
      by smt().
    have hp1 : 2 ^ (to_uint z{hr} - (to_uint layer{hr} - 1)) = 2 * 2 ^ (to_uint z{hr} - to_uint layer{hr}).
    - rewrite (_ : to_uint z{hr} - (to_uint layer{hr} - 1) = to_uint z{hr} - to_uint layer{hr} + 1) 1:/#.
      by rewrite exprS 1:/#.
    have hbP := fors_label_lt (to_uint z{hr}) (to_uint i{hr}) (to_uint layer{hr}) (to_uint node{hr}) 1 _ _ _ hs _.
    - by smt().
    - by done.
    - by done.
    - by smt().
    have hbQ := fors_label_lt (to_uint z{hr}) (to_uint i{hr}) (to_uint layer{hr} - 1) (2 * to_uint node{hr}) 2 _ _ _ _ _.
    - by smt().
    - by done.
    - by done.
    - rewrite hp1.
      by smt().
    - rewrite hp1.
      by smt().
    have hp6 := pow2_ge1 (14 - to_uint layer{hr}) _.
    - by smt().
    have hp9 := pow2_ge1 (14 - (to_uint layer{hr} - 1)) _.
    - by smt().
    have hp7 := pow2_mono (15 - to_uint layer{hr}) 15 _.
    - by smt().
    have hp8 := pow2_mono (15 - (to_uint layer{hr} - 1)) 15 _.
    - by smt().
    have hpz := pow2_ge1 (to_uint z{hr} - to_uint layer{hr}) _.
    - by smt().
    have hm0 := modz_ge0 (to_uint i{hr}) (2 ^ (14 - to_uint z{hr})) _.
    - by smt(pow2_ge1).
    move: hln hna hbP hbQ hp7 hp8.
    rewrite /fors_pos hlm hn2 hp1 (_ : 2 ^ 15 = 32768) 1://.
    move=> hln hna hbP hbQ hp7 hp8.
    have hln24 : to_uint (lnode{hr} + W64.of_int 32) = to_uint lnode{hr} + 32.
    - rewrite W64.to_uintD_small /=.
      - by smt().
      by done.
    have hch := hf (to_uint layer{hr} - 1) _.
    - by smt().
    move: hch.
    rewrite hp1 => hch.
    rewrite hln24.
    split.
    - rewrite SBI1048544_32.is_init_get_sub //=.
      - by smt(W64.to_uint_cmp).
      - by smt().
      apply (BI1048544.is_init_sub _ _ _ _ _ hch).
      - by smt().
      by smt().
    move=> _ r0 [hr0 hv0].
    split.
    - rewrite SBI1048544_32.is_init_get_sub //=.
      - by smt(W64.to_uint_cmp).
      - by smt().
      apply (BI1048544.is_init_sub _ _ _ _ _ hch).
      - by smt(W64.to_uint_cmp).
      by smt().
    move=> _ r1 [hr1 hv1] r2 [hr2 hv2].
    rewrite hv hv0 hv1 hv2 hr0 hr1 hr2 /=.
    split.
    - have := fors_node_inv_step z{hr} i{hr} layer{hr} rightmost{hr} node{hr} node_addr{hr} b_flat_tree{hr}
        (SBArray1048544_32.set_sub b_flat_tree{hr} (to_uint node_addr{hr}) (BArray32.init_arr (W8.of_int 255)))
        1 (node{hr} + W32.one) node_addr{hr} hinv _ _ _ _ _ _.
      - by done.
      - by done.
      - rewrite W32.to_uintD_small /=.
        - have := W32.to_uint_cmp rightmost{hr}.
          by smt().
        by done.
      - move=> k l h.
        by apply SK1048544_32.is_init_set_sub_init.
      - rewrite /fors_pos -hna SBI1048544_32.is_init_set_sub_sub //=.
        - by smt(W64.to_uint_cmp).
        by smt().
      - by rewrite /fors_pos -hna.
      rewrite /fors_node_inv.
      by done.
    by smt(W64.to_uint_cmp).

  (* the first node of the layer and the end, 2^(z - layer) * (i + 1) *)
  wp.
  auto => &hr [[hz [hi [hl [hf [_ hv]]]]] hle] /=.
  rewrite /fors_node_inv.
  move: hle.
  rewrite W32.uleE => hle.
  have [hz0 _] := W32.to_uint_cmp z{hr}.
  have [hl0 _] := W32.to_uint_cmp layer{hr}.
  have [hi0 _] := W32.to_uint_cmp i{hr}.
  have hexp : to_uint (z{hr} - layer{hr}) = to_uint z{hr} - to_uint layer{hr}.
  - by rewrite W32.to_uintB 1:W32.uleE.
  have hpow := shl1_64 (z{hr} - layer{hr}) _.
  - by smt().
  rewrite hexp in hpow.
  have hp6 := pow2_mono (to_uint z{hr} - to_uint layer{hr}) 14 _.
  - by smt().
  have hpz := pow2_ge1 (to_uint z{hr} - to_uint layer{hr}) _.
  - by smt().
  have e : 2 ^ (to_uint z{hr} - to_uint layer{hr}) * 2 ^ (14 - to_uint z{hr}) = 2 ^ (14 - to_uint layer{hr}).
  - rewrite -pow2_split 1,2:/#.
    by rewrite (_ : to_uint z{hr} - to_uint layer{hr} + (14 - to_uint z{hr}) = 14 - to_uint layer{hr}) 1:/#.
  have h16384 := pow2_mono (14 - to_uint layer{hr}) 14 _.
  - by smt().
  have hbig : 2 ^ (to_uint z{hr} - to_uint layer{hr}) * (to_uint i{hr} + 1) <= 22 * 16384.
  - have : 2 ^ (to_uint z{hr} - to_uint layer{hr}) * (to_uint i{hr} + 1)
           <= 2 ^ (to_uint z{hr} - to_uint layer{hr}) * (22 * 2 ^ (14 - to_uint z{hr})).
    - apply StdOrder.IntOrder.ler_wpmul2l.
      - by smt().
      by smt().
    have e2 : 2 ^ (to_uint z{hr} - to_uint layer{hr}) * (22 * 2 ^ (14 - to_uint z{hr}))
              = 22 * 2 ^ (14 - to_uint layer{hr}).
    - rewrite -e.
      by ring.
    move: h16384.
    rewrite (_ : 2 ^ 14 = 16384) 1://.
    by smt().
  have hp : to_uint (truncateu32 (SHL_64 W64.one (truncateu8 (z{hr} - layer{hr}))).`6)
            = 2 ^ (to_uint z{hr} - to_uint layer{hr}).
  - rewrite W2u32.to_uint_truncateu32 hpow modz_small //.
    move: hp6.
    rewrite (_ : 2 ^ 14 = 16384) 1://.
    by smt().
  move: hp.
  move: (truncateu32 (SHL_64 W64.one (truncateu8 (z{hr} - layer{hr}))).`6) => p hp.
  have hpi : to_uint (p * i{hr}) = 2 ^ (to_uint z{hr} - to_uint layer{hr}) * to_uint i{hr}.
  - rewrite W32.to_uintM_small hp //.
    by smt().
  have hrm : to_uint (p + p * i{hr})
             = 2 ^ (to_uint z{hr} - to_uint layer{hr}) * (to_uint i{hr} + 1).
  - rewrite W32.to_uintD_small hp hpi //.
    - by smt().
    by ring.
  rewrite hpi hrm hz hi hle hv /=.
  split.
  - split.
    - by exact hf.
    split.
    - by smt().
    move=> hlz.
    rewrite hlz /=.
    by smt().

  (* after the last node the layer is done *)
  move=> f0 n0 a0 t0.
  rewrite /fors_node_inv W32.ultE hrm.
  move=> hn [[hf0 [hn1 [hn2 [hinit ha]]]] hv0].
  have hn0 : to_uint n0 = 2 ^ (to_uint z{hr} - to_uint layer{hr}) * (to_uint i{hr} + 1).
  - by smt().
  have hl1 : to_uint (layer{hr} + W32.one) = to_uint layer{hr} + 1.
  - rewrite W32.to_uintD_small //.
    by smt().
  rewrite hl1 hv0 /=.
  split.
  - by smt().
  split.
  - move=> l [hl0' hlt].
    case: (l < to_uint layer{hr}) => hll.
    - by apply hf0.
    have -> : l = to_uint layer{hr} by smt().
    move: hinit.
    rewrite hn0.
    by smt().
  move=> hzl.
  apply ha.
  - by smt().
  rewrite hn0 (_ : to_uint z{hr} - to_uint layer{hr} = 0) 1:/# expr0 /=.
  by smt().

(* before the first layer: nothing of the tree is written yet *)
auto => &hr [[e1 [_ [e3 [_ [e5 [e6 [e7 [_ [_ _]]]]]]]]] hpre] /=.
move: hpre.
rewrite e1 e3 e5 e6 e7 /=.
move=> [_ [_ [[[[hsk hpk] had] hz] hi]]].
have [hz0 _] := W32.to_uint_cmp z{hr}.
have [hi0 _] := W32.to_uint_cmp i{hr}.
move: hi.
rewrite shl1E 1:/#.
move=> hi.
rewrite hz hi hsk hpk had /=.
have hq := pow2_ge1 (14 - to_uint z{hr}) _.
- by smt().
have hp7z : 2 ^ (15 - to_uint z{hr}) = 2 * 2 ^ (14 - to_uint z{hr}).
- rewrite (_ : 15 - to_uint z{hr} = 14 - to_uint z{hr} + 1) 1:/#.
  by rewrite exprS 1:/#.
have h16384 := pow2_mono (14 - to_uint z{hr}) 14 _.
- by smt().
move: h16384.
rewrite (_ : 2 ^ 14 = 16384) 1://.
move=> h16384.
have hm0 := modz_ge0 (to_uint i{hr}) (2 ^ (14 - to_uint z{hr})) _.
- by smt().
have hm1 := ltz_pmod (to_uint i{hr}) (2 ^ (14 - to_uint z{hr})) _.
- by smt().
split.
- by smt().

(* after the last layer (z), node_addr is the address of the root (i, z) *)
move=> f0 l0 a0 t0 hl0 [hl1 [hf [ha hv]]].
rewrite W32.uleE /= in hl0.
have hl : to_uint l0 = to_uint z{hr} + 1 by smt().
have hf0 := hf (to_uint z{hr}) _.
- by smt().
move: hf0.
rewrite (_ : to_uint z{hr} - to_uint z{hr} = 0) 1:/# expr0 /=.
move=> hf0.
have ha0 := ha hl.
rewrite hv ha0 /=.
rewrite SBI1048544_32.is_init_get_sub //=.
- by smt().
- by smt().
split.
- by exact hf0.
move=> _ r [hr0 hv0].
rewrite hv0 hr0 /=.
by smt().
qed.

lemma __fors_node_proof _root _b_root _skseed _b_skseed _i _z _pkseed _b_pkseed _adrs _b_adrs :
  __fors_node_spec _root _b_root _skseed _b_skseed _i _z _pkseed _b_pkseed _adrs _b_adrs.
proof.
hint +safety.
rewrite /__fors_node_spec.
proc.
wp.
ecall (fors_node_proof param_4 b_param param_3 (BArray32.init_arr (W8.of_int 255)) param_2 param_1 param_0 (BArray32.init_arr (W8.of_int 255)) param (BArray32.init_arr (W8.of_int 255))).
by auto.
qed.

(* every FORS index from the base-2^a conversion is below 2^a = 16384: each
   digit is masked with 16383 *)
lemma baseb_fors_lt :
  hoare [M.baseb_fors____base_b : true ==>
         forall k, 0 <= k < 22 => to_uint (BArray88.get32 res.`1 k) < 16384].
proof.
proc.
while (0 <= out /\ forall k, 0 <= k < out => to_uint (BArray88.get32 baseb k) < 16384).
- wp.
  while (true).
  - by auto.
  auto => &hr [[hout hk] hlt] /=.
  move=> b t _.
  split.
  - by smt().
  move=> k [hk0 hk1].
  rewrite BArray88.get_set32E 1,2:/#.
  case: (out{hr} = k) => hok.
  - have e : 16383 = 2 ^ 14 - 1 by done.
    rewrite e W64.and_mod 1:// W2u32.to_uint_truncateu32 W64.of_uintK.
    have := modz_ge0 (to_uint (SHR_64 (zeroextu64 t) (truncateu8 (b - W32.of_int 14))).`6) (2 ^ 14) _.
    - by done.
    have := ltz_pmod (to_uint (SHR_64 (zeroextu64 t) (truncateu8 (b - W32.of_int 14))).`6) (2 ^ 14) _.
    - by done.
    by smt().
  by smt().
by auto => /#.
qed.

(* the safety contract of the conversion, with the digit bound *)
lemma baseb_fors_proof_lt _baseb _b_baseb _input _b_input :
  hoare [M.baseb_fors____base_b :
         (_b_input = b_input /\ _input = input /\ _b_baseb = b_baseb /\ _baseb = baseb)
         /\ BArray39.is_init _b_input 0 39 ==>
         (BArray88.is_init res.`2 0 (4 * 22) /\ valid res.`3)
         /\ forall k, 0 <= k < 22 => to_uint (BArray88.get32 res.`1 k) < 16384].
proof.
have h := baseb_fors____base_b_proof _baseb _b_baseb _input _b_input.
rewrite /baseb_fors____base_b_spec in h.
by conseq h baseb_fors_lt.
qed.

(* a left shift by e < 64 that does not overflow multiplies by 2^e *)
lemma shl_64 (x : W64.t) (e : W32.t) : to_uint e < 64 =>
  to_uint x * 2 ^ to_uint e < W64.modulus =>
  to_uint (SHL_64 x (truncateu8 e)).`6 = to_uint x * 2 ^ to_uint e.
proof.
move=> he hov.
rewrite /SHL_64 /shift_mask /=.
have ht : to_uint (truncateu8 e) = to_uint e.
- rewrite W4u8.to_uint_truncateu8 modz_small.
  - by smt(W32.to_uint_cmp).
  by done.
rewrite ht (modz_small (to_uint e)).
- by smt(W32.to_uint_cmp).
case: (to_uint e = 0) => h0.
- by rewrite h0 expr0 /= /flags_w /rflags_undefined /=.
rewrite /rflags_OF /= W64.to_uint_shl.
- by smt(W32.to_uint_cmp).
rewrite modz_small //.
have hx := W64.to_uint_cmp x.
have := pow2_ge1 (to_uint e) _.
- by smt(W32.to_uint_cmp).
move: hov hx.
rewrite /ptr_modulus /=.
by smt().
qed.

lemma fors_sign_proof _sig_fors _b_sig_fors _md _b_md _skseed _b_skseed _pkseed _b_pkseed _adrs _b_adrs :
  fors_sign_spec _sig_fors _b_sig_fors _md _b_md _skseed _b_skseed _pkseed _b_pkseed _adrs _b_adrs.
proof.
hint +safety.
rewrite /fors_sign_spec.
proc.
wp.

(* the trees: 480 bytes each, the secret value and the path of twelve nodes *)
while (to_uint i <= 22 /\ to_uint offset = 480 * to_uint i
       /\ is_init b_sig_fors 0 (to_uint offset)
       /\ (forall k, 0 <= k < 22 => to_uint (BArray88.get32 indices k) < 16384)
       /\ valid trace_fors_sign).
- wp.

  (* the authentication path: node j at offset 480 i + 32 + 32 j, the
     sibling index s below 2^(a - j) *)
  while (to_uint i < 22 /\ to_uint j <= 14
         /\ to_uint offset = 480 * to_uint i + 32 + 32 * to_uint j
         /\ (to_uint j < 14 => to_uint s < 2 ^ (14 - to_uint j))
         /\ is_init b_sig_fors 0 (to_uint offset)
         /\ (forall k, 0 <= k < 22 => to_uint (BArray88.get32 indices k) < 16384)
         /\ valid trace_fors_sign).
  + wp.
    ecall (__fors_node_proof param_11 b_param param_10 (BArray32.init_arr (W8.of_int 255)) param_9 param_8 param_7 (BArray32.init_arr (W8.of_int 255)) param_6 (BArray32.init_arr (W8.of_int 255))).
    auto => &hr [[hi [hj [ho [hs [hin [hix hv]]]]]] hlt] /=.
    move: hlt.
    rewrite W32.ultE /= => hlt.
    have [hi0 _] := W64.to_uint_cmp i{hr}.
    have [hj0 _] := W32.to_uint_cmp j{hr}.
    have hs' := hs hlt.
    have he : to_uint (W32.of_int 14 - j{hr}) = 14 - to_uint j{hr}.
    - rewrite W32.to_uintB.
      - by rewrite W32.uleE /#.
      by done.
    have hp := pow2_mono (14 - to_uint j{hr}) 14 _.
    - by smt().
    have hp1 := pow2_ge1 (14 - to_uint j{hr}) _.
    - by smt().
    move: hp.
    rewrite (_ : 2 ^ 14 = 16384) 1:// => hp.

    (* the sibling index: the tree's first node on height j plus s *)
    have hsh := shl_64 i{hr} (W32.of_int 14 - j{hr}) _ _.
    - by rewrite he /#.
    - rewrite he /ptr_modulus /=.
      have : to_uint i{hr} * 2 ^ (14 - to_uint j{hr}) <= 22 * 2 ^ (14 - to_uint j{hr}).
      - apply StdOrder.IntOrder.ler_wpmul2r.
        - by smt().
        by smt().
      by smt().
    rewrite he in hsh.
    have hb : to_uint i{hr} * 2 ^ (14 - to_uint j{hr}) + 2 ^ (14 - to_uint j{hr})
              <= 22 * 2 ^ (14 - to_uint j{hr}).
    - have : (to_uint i{hr} + 1) * 2 ^ (14 - to_uint j{hr}) <= 22 * 2 ^ (14 - to_uint j{hr}).
      - apply StdOrder.IntOrder.ler_wpmul2r.
        - by smt().
        by smt().
      by smt().
    have hsib : to_uint (truncateu32 (SHL_64 i{hr} (truncateu8 (W32.of_int 14 - j{hr}))).`6 + s{hr})
                = to_uint i{hr} * 2 ^ (14 - to_uint j{hr}) + to_uint s{hr}.
    - rewrite W32.to_uintD_small W2u32.to_uint_truncateu32 hsh modz_small //.
      - rewrite pow2_32.
        by smt().
      - rewrite pow2_32.
        by smt().
      rewrite pow2_32.
      by smt().
    rewrite hsib (shl1E (14 - to_uint j{hr})) 1:/#.
    split.
    - by smt().
    move=> _ r [[hr1 hr2] hvr].
    rewrite hv hvr hr1 hr2 /=.
    have hj1 : to_uint (j{hr} + W32.one) = to_uint j{hr} + 1.
    - rewrite W32.to_uintD_small /=.
      - by smt().
      by done.
    have ho1 : to_uint (offset{hr} + W64.of_int 32) = to_uint offset{hr} + 32.
    - rewrite W64.to_uintD_small /=.
      - by smt().
      by done.
    have hsh1 : to_uint (s{hr} `>>` W8.one) = to_uint s{hr} %/ 2.
    - rewrite /(`>>`) W32.to_uint_shr /=.
      - by done.
      by done.
    rewrite hj1 ho1.
    split.
    - by smt().
    split.
    - by smt().
    split.
    - by smt().
    split.
    - move=> h2.
      apply xor1_lt.
      - by smt().
      rewrite hsh1 ltz_divLR 1://.
      rewrite (_ : 14 - (to_uint j{hr} + 1) = 13 - to_uint j{hr}) 1:/#.
      rewrite (_ : 2 ^ (13 - to_uint j{hr}) * 2 = 2 ^ (14 - to_uint j{hr})).
      - rewrite (_ : 14 - to_uint j{hr} = 13 - to_uint j{hr} + 1) 1:/# exprS 1:/#.
        by ring.
      by exact hs'.
    split.
    - move: hin.
      rewrite /is_init => hin k hk1 hk2.
      rewrite SBArray10560_32.is_init_cell_set.
      by smt(BArray32.init_arrP).
    split.
    - by exact hix.
    by smt().

  (* the secret value of the leaf, then the path *)
  wp.
  ecall (__fors_skgen_proof param_5 b_param_0 param_4 (BArray32.init_arr (W8.of_int 255)) param_3 (BArray32.init_arr (W8.of_int 255)) param_2 (BArray32.init_arr (W8.of_int 255)) param_1).
  auto => &hr [[hi [ho [hin [hix hv]]]] hlt] /=.
  move: hlt.
  rewrite W64.ultE /= => hlt.
  have [hi0 _] := W64.to_uint_cmp i{hr}.
  have ho1 : to_uint (offset{hr} + W64.of_int 32) = to_uint offset{hr} + 32.
  - rewrite W64.to_uintD_small /=.
    - by smt().
    by done.
  rewrite ho1.
  move=> r [hr0 hvr].
  rewrite hv hvr hr0 hlt /=.
  split.
  - split.
    - by smt().
    split.
    - rewrite (_ : 16384 = 2 ^ 14) 1://.
      apply xor1_lt.
      - by done.
      by smt().
    split.
    - move: hin.
      rewrite /is_init => hin k hk1 hk2.
      rewrite SBArray10560_32.is_init_cell_set.
      by smt(BArray32.init_arrP).
    split.
    - by exact hix.
    by smt().
  move=> f0 j0 o0 s0 t0 hexit [hj [ho0 [_ [hin0 [_ hv0]]]]].
  have hj12 : to_uint j0 = 14.
  - move: hexit.
    rewrite W32.ultE /=.
    by smt().
  have hi1 : to_uint (i{hr} + W64.one) = to_uint i{hr} + 1.
  - rewrite W64.to_uintD_small /=.
    - by smt().
    by done.
  rewrite hi1 hin0 hv0 /=.
  split.
  - by smt().
  split.
  - by smt().
  by exact hix.

(* the indices, each below 2^a *)
wp.
ecall (baseb_fors_proof_lt param_0 b_param_1 param (BArray39.init_arr (W8.of_int 255))).
auto => &hr [[e1 [_ [e3 [_ [e5 [_ [e7 _]]]]]]] [[[hmd hsk] hpk] had]] /=.
rewrite -e3 -e5 -e7 -e1 hmd hsk hpk had /=.
move=> r [[hr2 hvr] hix].
rewrite hvr hr2 /=.
split.
- by exact hix.

(* after the last tree the whole signature is written *)
move=> f0 i0 o0 t0 hexit [hi [ho [hin [_ hv0]]]].
have hi14 : to_uint i0 = 22.
- move: hexit.
  rewrite W64.ultE /=.
  by smt().
move: hin.
rewrite ho hi14 /= => hin.
by rewrite hin hv0.
qed.

lemma __fors_sign_proof _sig_fors _b_sig_fors _md _b_md _skseed _b_skseed _pkseed _b_pkseed _adrs _b_adrs :
  __fors_sign_spec _sig_fors _b_sig_fors _md _b_md _skseed _b_skseed _pkseed _b_pkseed _adrs _b_adrs.
proof.
hint +safety.
rewrite /__fors_sign_spec.
proc.
wp.
ecall (fors_sign_proof param_3 b_param param_2 (BArray39.init_arr (W8.of_int 255)) param_1 (BArray32.init_arr (W8.of_int 255)) param_0 (BArray32.init_arr (W8.of_int 255)) param (BArray32.init_arr (W8.of_int 255))).
by auto.
qed.

(* the tree index of a lane is clamped to the last tree, 21 *)
lemma clamp21 (t : W64.t) :
  to_uint (if W64.of_int 21 \ult t then W64.of_int 21 else t) <= 21.
proof.
rewrite W64.ultE /=.
case: (21 < to_uint t) => h.
- by done.
by smt().
qed.

(* two adjacent initialised ranges join *)
lemma is_init128_cat (t : BArray256.t) k a b : 0 <= a => 0 <= b =>
  BArray256.is_init t k a => BArray256.is_init t (k + a) b =>
  BArray256.is_init t k (a + b).
proof.
rewrite /is_init.
by smt().
qed.

(* the offset of authentication-path node j of a lane's tree in the
   signature: 480 t + 32 + 32 j, at most 480 * 21 + 32 + 32 * 13 *)
lemma fors_path_off (batch : W64.t) (l : int) (j : W32.t) : to_uint j < 14 =>
  to_uint ((if W64.of_int 21 \ult batch * W64.of_int 4 + W64.of_int l then W64.of_int 21
            else batch * W64.of_int 4 + W64.of_int l) * W64.of_int 480
           + W64.of_int 32 + zeroextu64 j * W64.of_int 32) <= 10528.
proof.
move=> hj.
have ht := clamp21 (batch * W64.of_int 4 + W64.of_int l).
move: ht.
pose tt := (if W64.of_int 21 \ult batch * W64.of_int 4 + W64.of_int l then W64.of_int 21
            else batch * W64.of_int 4 + W64.of_int l).
move=> ht.
have [ht0 _] := W64.to_uint_cmp tt.
have hz : to_uint (zeroextu64 j) = to_uint j.
- by rewrite W2u32.to_uint_zeroextu64.
have [hj0 _] := W32.to_uint_cmp j.
rewrite W64.to_uintD_small.
- rewrite W64.to_uintD_small.
  - rewrite W64.to_uintM_small.
    - rewrite /ptr_modulus /=.
      by smt().
    rewrite /ptr_modulus /=.
    by smt().
  rewrite W64.to_uintM_small.
  - rewrite /ptr_modulus /=.
    by smt().
  rewrite W64.to_uintM_small.
  - rewrite hz /ptr_modulus /=.
    by smt().
  rewrite hz /ptr_modulus /=.
  by smt().
rewrite W64.to_uintD_small.
- rewrite W64.to_uintM_small.
  - rewrite /ptr_modulus /=.
    by smt().
  rewrite /ptr_modulus /=.
  by smt().
rewrite W64.to_uintM_small.
- rewrite /ptr_modulus /=.
  by smt().
rewrite W64.to_uintM_small.
- rewrite hz /ptr_modulus /=.
  by smt().
rewrite hz /=.
by smt().
qed.

lemma fors_pkfromsig_proof _pk_fors _b_pk_fors _sig_fors _b_sig_fors _md _b_md _pkseed _b_pkseed _adrs _b_adrs :
  fors_pkfromsig_spec _pk_fors _b_pk_fors _sig_fors _b_sig_fors _md _b_md _pkseed _b_pkseed _adrs _b_adrs.
proof.
hint +safety.
rewrite /fors_pkfromsig_spec.
proc.
wp.
ecall (__T_k_proof param_25 b_param_0 param_24 (BArray32.init_arr (W8.of_int 255)) param_23 (BArray32.init_arr (W8.of_int 255)) param_22 b_param).
wp.
ecall (__adrs_set_key_pair_addr_proof param_21 (BArray32.init_arr (W8.of_int 255)) param_20).
wp.
ecall (__adrs_get_key_pair_addr_proof param_19 (BArray32.init_arr (W8.of_int 255))).
wp.
ecall (__adrs_set_type_and_clear_proof param_18 (BArray32.init_arr (W8.of_int 255)) param_17).
wp.
ecall (__adrs_clone_proof param_16 b_param_1 param_15 (BArray32.init_arr (W8.of_int 255))).
wp.

(* the batches of four trees: the roots of the first 4 batch trees are
   written *)
while (to_uint batch <= 6
       /\ is_init b_roots 0 (128 * to_uint batch)
       /\ valid trace_fors_pkfromsig).
- wp.

  (* the four roots of the batch go to roots at 128 batch *)
  while (0 <= l <= 4 /\ to_uint batch < 6
         /\ to_uint off = 128 * to_uint batch
         /\ is_init b_nodes 0 128
         /\ is_init b_roots 0 (128 * to_uint batch + 32 * l)
         /\ valid trace_fors_pkfromsig).
  + wp.
    while (0 <= w <= 4 /\ 0 <= l < 4 /\ to_uint batch < 6
           /\ to_uint off = 128 * to_uint batch
           /\ is_init b_nodes 0 128
           /\ is_init b_roots 0 (128 * to_uint batch + 32 * l + 8 * w)
           /\ valid trace_fors_pkfromsig).
    * auto => &hr [[hw [hl [hb [ho [hn [hr hv]]]]]] hlt] /=.
      have hoff : to_uint (off{hr} + W64.of_int (l{hr} * 32 + 8 * w{hr}))
                  = 128 * to_uint batch{hr} + 32 * l{hr} + 8 * w{hr}.
      - rewrite W64.to_uintD_small.
        - rewrite W64.of_uintK /ptr_modulus /=.
          by smt().
        rewrite W64.of_uintK /=.
        by smt().
      rewrite hoff hv hn ho hb /=.
      split.
      - by smt().
      split.
      - by smt().
      split.
      - apply BI768.is_init_set64d_grow.
        - by done.
        by smt().
      split.
      - split.
        - by smt().
        apply (BI128.is_init_sub _ 0 128).
        - by exact hn.
        - by smt().
        by smt().
      split.
      - by smt(W64.to_uint_cmp).
      by smt().
    by auto => /#.
  wp.

  (* the fourteen levels of the authentication path *)
  while (to_uint j <= 14 /\ to_uint batch < 6
         /\ is_init b_nodes 0 128 /\ is_init b_gidx 0 16
         /\ is_init b_roots 0 (128 * to_uint batch)
         /\ valid trace_fors_pkfromsig).
  + wp.
    ecall (thash_x4_2n__thash_x4_proof param_14 b_param_4 param_13 b_param_3 param_12 (BArray32.init_arr (W8.of_int 255)) param_11 (BArray32.init_arr (W8.of_int 255)) param_10 b_param_2).
    wp.

    (* per lane: the node and its sibling from the signature, as children
       64 l and 64 l + 32, then swapped by the index bit *)
    while (0 <= l <= 4 /\ to_uint j < 14 /\ to_uint batch < 6
           /\ is_init b_nodes 0 128 /\ is_init b_gidx 0 16
           /\ is_init b_roots 0 (128 * to_uint batch)
           /\ is_init b_children 0 (64 * l) /\ is_init b_w67 0 (8 * l)
           /\ valid trace_fors_pkfromsig).
    * wp.

      (* the swap rewrites the two children of lane l *)
      while (0 <= w <= 4 /\ 0 <= l < 4 /\ to_uint j < 14 /\ to_uint batch < 6
             /\ is_init b_nodes 0 128 /\ is_init b_gidx 0 16
             /\ is_init b_roots 0 (128 * to_uint batch)
             /\ is_init b_children 0 (64 * l + 64) /\ is_init b_w67 0 (8 * l)
             /\ valid trace_fors_pkfromsig).
      - auto => &hr [[hw [hl [hj [hb [hn [hg [hr [hc [hw67 hv]]]]]]]]] hlt] /=.
        have hc1 : is_init b_children{hr} (2 * l{hr} * 32 + 8 * w{hr}) 8.
        - apply (BI256.is_init_sub _ 0 (64 * l{hr} + 64)).
          - by exact hc.
          - by smt().
          by smt().
        have hc2 : is_init b_children{hr} ((2 * l{hr} + 1) * 32 + 8 * w{hr}) 8.
        - apply (BI256.is_init_sub _ 0 (64 * l{hr} + 64)).
          - by exact hc.
          - by smt().
          by smt().
        have hn1 : is_init b_nodes{hr} (l{hr} * 32 + 8 * w{hr}) 8.
        - apply (BI128.is_init_sub _ 0 128).
          - by exact hn.
          - by smt().
          by smt().
        rewrite hv hc1 hc2 hn1 hn hg hr hw67 hj hb /=.
        split.
        - by smt().
        split.
        - by smt().
        split.
        - do 2! apply BI256.is_init_set64d_mono.
          by exact hc.
        split.
        - split.
          - by smt().
          apply BI256.is_init_set64d_mono.
          by exact hc2.
        by smt().
      wp.

      (* the node and its sibling are written: two growing ranges *)
      while (0 <= w <= 4 /\ 0 <= l < 4 /\ to_uint j < 14 /\ to_uint batch < 6
             /\ is_init b_nodes 0 128 /\ is_init b_gidx 0 16
             /\ is_init b_roots 0 (128 * to_uint batch)
             /\ is_init b_w67 0 (8 * l) /\ to_uint off <= 10528
             /\ is_init b_children 0 (64 * l + 8 * w)
             /\ is_init b_children (64 * l + 32) (8 * w)
             /\ valid trace_fors_pkfromsig).
      - auto => &hr [[hw [hl [hj [hb [hn [hg [hr [hw67 [ho [hc1 [hc2 hv]]]]]]]]]]] hlt] /=.
        have hn1 : is_init b_nodes{hr} (l{hr} * 32 + 8 * w{hr}) 8.
        - apply (BI128.is_init_sub _ 0 128).
          - by exact hn.
          - by smt().
          by smt().
        have hoff : to_uint (off{hr} + W64.of_int (8 * w{hr})) = to_uint off{hr} + 8 * w{hr}.
        - rewrite W64.to_uintD_small.
          - rewrite W64.of_uintK /ptr_modulus /=.
            by smt().
          rewrite W64.of_uintK /=.
          by smt().
        have hi1 : is_init (set64d (set64d b_children{hr} (2 * l{hr} * 32 + 8 * w{hr})
                             (W64.of_int 18446744073709551615)) ((2 * l{hr} + 1) * 32 + 8 * w{hr})
                             (W64.of_int 18446744073709551615)) 0 (64 * l{hr} + 8 * (w{hr} + 1)).
        - apply BI256.is_init_set64d_mono.
          apply BI256.is_init_set64d_grow.
          - by smt().
          by smt().
        have hi2 : is_init (set64d (set64d b_children{hr} (2 * l{hr} * 32 + 8 * w{hr})
                             (W64.of_int 18446744073709551615)) ((2 * l{hr} + 1) * 32 + 8 * w{hr})
                             (W64.of_int 18446744073709551615)) (64 * l{hr} + 32) (8 * (w{hr} + 1)).
        - apply BI256.is_init_set64d_grow.
          - apply BI256.is_init_set64d_mono.
            rewrite (_ : (2 * l{hr} + 1) * 32 + 8 * w{hr} - (64 * l{hr} + 32) = 8 * w{hr}) 1:/#.
            by exact hc2.
          by smt().
        rewrite hv hn hg hr hw67 hn1 hoff hi1 hi2 hj hb /=.
        by smt(W64.to_uint_cmp).
      auto => &hr [[hl [hj [hb [hn [hg [hr [hc [hw67 hv]]]]]]]] hlt] /=.
      have hoff := fors_path_off batch{hr} l{hr} j{hr} hj.
      have hg1 : is_init b_gidx{hr} (l{hr} * 4) 4.
      - apply (BI16.is_init_sub _ 0 16).
        - by exact hg.
        - by smt().
        by smt().
      rewrite hoff hv hn hg hr hw67 hc hg1 hj hb /=.
      split.
      - by smt().
      move=> c0 t0 w0 hexit [hw0 [_ [hc1 [hc2 hv0]]]].
      have hw2 : w0 = 4.
      - by smt().
      rewrite hv0 /=.
      split.
      - split.
        - by smt().
        rewrite (_ : 64 * l{hr} + 64 = (64 * l{hr} + 32) + 32) 1:/#.
        apply is_init128_cat.
        - by smt().
        - by done.
        - by smt().
        by smt().
      move=> c1 t1 w1 _ [_ [_ [hc3 hv1]]].
      rewrite hv1 /=.
      split.
      - by smt().
      split.
      - by smt().
      split.
      - apply BI32.is_init_set32d_grow.
        - apply BI32.is_init_set32d_grow.
          - by smt().
          by smt().
        by smt().
      by smt().
    auto => &hr [[hj [hb [hn [hg [hr hv]]]]] hlt] /=.
    move: hlt.
    rewrite W32.ultE /= => hlt.
    rewrite hn hg hr hv hb hlt /=.
    move=> c0 w0 l0 t0 hexit [hl0 [hc0 [hw0 hv0]]].
    have hl4 : l0 = 4.
    - by smt().
    move: hc0 hw0.
    rewrite hl4 /= => hc0 hw0.
    rewrite hc0 hw0 /=.
    move=> r [hr2 hvr].
    rewrite hv0 hvr hr2 /=.
    rewrite W32.to_uintD_small /=.
    - by smt().
    by smt().
  wp.

  (* the four leaves become the first nodes *)
  while (0 <= l <= 4 /\ to_uint batch < 6 /\ is_init b_gidx 0 16
         /\ is_init b_roots 0 (128 * to_uint batch)
         /\ is_init b_nodes 0 (32 * l)
         /\ valid trace_fors_pkfromsig).
  + wp.
    while (0 <= w <= 4 /\ 0 <= l < 4 /\ to_uint batch < 6 /\ is_init b_gidx 0 16
           /\ is_init b_roots 0 (128 * to_uint batch)
           /\ is_init b_nodes 0 (32 * l + 8 * w)
           /\ valid trace_fors_pkfromsig).
    * auto => &hr [[hw [hl [hb [hg [hr [hn hv]]]]]] hlt] /=.
      rewrite hv hg hr hb /=.
      split.
      - by smt().
      split.
      - by smt().
      split.
      - apply BI128.is_init_set64d_grow.
        - by smt().
        by smt().
      by smt().
    by auto => /#.
  wp.
  ecall (thash_x4_n__thash_x4_proof param_9 b_param_7 param_8 b_param_6 param_7 (BArray32.init_arr (W8.of_int 255)) param_6 (BArray32.init_arr (W8.of_int 255)) param_5 b_param_5).
  wp.

  (* per lane: the leaf index, the secret value from the signature and
     the address words *)
  while (0 <= l <= 4 /\ to_uint batch < 6
         /\ is_init b_roots 0 (128 * to_uint batch)
         /\ is_init b_gidx 0 (4 * l) /\ is_init b_leaves_in 0 (32 * l)
         /\ is_init b_w67 0 (8 * l)
         /\ valid trace_fors_pkfromsig).
  + wp.
    while (0 <= w <= 4 /\ 0 <= l < 4 /\ to_uint batch < 6
           /\ is_init b_roots 0 (128 * to_uint batch)
           /\ is_init b_gidx 0 (4 * l + 4) /\ is_init b_leaves_in 0 (32 * l + 8 * w)
           /\ is_init b_w67 0 (8 * l) /\ to_uint off <= 10080
           /\ valid trace_fors_pkfromsig).
    * auto => &hr [[hw [hl [hb [hr [hg [hli [hw67 [ho hv]]]]]]]] hlt] /=.
      have hoff : to_uint (off{hr} + W64.of_int (8 * w{hr})) = to_uint off{hr} + 8 * w{hr}.
      - rewrite W64.to_uintD_small.
        - rewrite W64.of_uintK /ptr_modulus /=.
          by smt().
        rewrite W64.of_uintK /=.
        by smt().
      have hi : is_init (set64d b_leaves_in{hr} (l{hr} * 32 + 8 * w{hr})
                  (W64.of_int 18446744073709551615)) 0 (32 * l{hr} + 8 * (w{hr} + 1)).
      - apply BI128.is_init_set64d_grow.
        - by smt().
        by smt().
      rewrite hoff hi hv hr hg hw67 ho hb /=.
      by smt(W64.to_uint_cmp).
    auto => &hr [[hl [hb [hr [hg [hli [hw67 hv]]]]]] hlt] /=.
    have ht := clamp21 (batch{hr} * W64.of_int 4 + W64.of_int l{hr}).
    move: ht.
    pose tt := (if W64.of_int 21 \ult batch{hr} * W64.of_int 4 + W64.of_int l{hr} then W64.of_int 21
                else batch{hr} * W64.of_int 4 + W64.of_int l{hr}).
    move=> ht.
    have [ht0 _] := W64.to_uint_cmp tt.
    have hm : to_uint (tt * W64.of_int 480) = to_uint tt * 480.
    - rewrite W64.to_uintM_small.
      - rewrite /ptr_modulus /=.
        by smt().
      by done.
    have hg1 : is_init (set32d b_gidx{hr} (l{hr} * 4) (W32.of_int 4294967295)) 0 (4 * l{hr} + 4).
    - apply BI16.is_init_set32d_grow.
      - by smt().
      by smt().
    rewrite hm hg1 hv hr hli hw67 hb /=.
    split.
    - by smt().
    move=> li0 t0 w0 hexit [hw0 [_ [hli0 [_ hv0]]]].
    rewrite hv0 /=.
    split.
    - by smt().
    split.
    - by smt().
    split.
    - by smt().
    split.
    - apply BI32.is_init_set32d_grow.
      - apply BI32.is_init_set32d_grow.
        - by smt().
        by smt().
      by smt().
    by smt().

  (* one batch: the loops chain up, and the roots grow by 128 bytes *)
  auto => &hr [[hb [hr hv]] hlt] /=.
  move: hlt.
  rewrite W64.ultE /= => hlt.
  rewrite hr hv hlt /=.
  move=> g0 li0 w0 l0 t0 hexit [hl0 [hg0 [hli0 [hw0 hv0]]]].
  have hl4 : l0 = 4.
  - by smt().
  move: hg0 hli0 hw0.
  rewrite hl4 /= => hg0 hli0 hw0.
  rewrite hli0 hw0 hg0 hv0 /=.
  move=> r [hr2 hvr].
  rewrite hvr hr2 /=.
  move=> n0 l1 t1 hexit1 [hl1 [hn1 hv1]].
  have hl14 : l1 = 4.
  - by smt().
  move: hn1.
  rewrite hl14 /= => hn1.
  rewrite hn1 hv1 /=.
  move=> n1 j0 t2 _ [_ [hn2 hv2]].
  have hm : to_uint (batch{hr} * W64.of_int 128) = 128 * to_uint batch{hr}.
  - rewrite W64.to_uintM_small.
    - rewrite /ptr_modulus /=.
      by smt().
    by smt().
  rewrite hm hn2 hv2 /=.
  move=> r0 l2 t3 hexit2 [hl2 [hr3 hv3]].
  have hb1 : to_uint (batch{hr} + W64.one) = to_uint batch{hr} + 1.
  - rewrite W64.to_uintD_small /=.
    - by smt().
    by done.
  rewrite hb1 hv3 /=.
  split.
  - by smt().
  move: hr3.
  rewrite (_ : l2 = 4) 1:/#.
  by smt().

(* the indices, the seed copy and the address copy *)
wp.
ecall (__adrs_clone_proof param_4 b_param_8 param_3 (BArray32.init_arr (W8.of_int 255))).
wp.
ecall (__copy_nbytes_proof param_2 b_param_9 param_1 (BArray32.init_arr (W8.of_int 255))).
wp.
ecall (baseb_fors____base_b_proof param_0 b_param_10 param (BArray39.init_arr (W8.of_int 255))).
auto => &hr [[e1 [_ [e3 [_ [e5 [_ [e7 _]]]]]]] [[[hsig hmd] hpk] had]] /=.
rewrite -e1 -e3 -e5 -e7 hsig hmd hpk had /=.
move=> r0 [hr0 hv0] r1 [hr1 hv1] r2 [hr2 hv2].
rewrite hr0 hv0 hr1 hv1 hr2 hv2 /=.

(* after six batches the 22 roots (704 bytes) are written *)
move=> b0 bt0 t0 hexit [hb [hr hv]] r3 [hr3 hv3] r4 [hr4 hv4] r5 hv5 r6 [hr6 hv6].
have hb6 : to_uint bt0 = 6.
- move: hexit.
  rewrite W64.ultE /=.
  by smt().
move: hr.
rewrite hb6 /= => hr.
split.
- apply (BI768.is_init_sub _ 0 768).
  - by exact hr.
  - by done.
  by done.
move=> _ r7 [hr7 hv7].
by rewrite hv hv3 hr3 hv4 hr4 hv5 hv6 hr6 hv7 hr7.
qed.

lemma __fors_pkfromsig_proof _pk_fors _b_pk_fors _sig_fors _b_sig_fors _md _b_md _pkseed _b_pkseed _adrs _b_adrs :
  __fors_pkfromsig_spec _pk_fors _b_pk_fors _sig_fors _b_sig_fors _md _b_md _pkseed _b_pkseed _adrs _b_adrs.
proof.
hint +safety.
rewrite /__fors_pkfromsig_spec.
proc.
wp.
ecall (fors_pkfromsig_proof param_3 b_param param_2 (BArray10560.init_arr (W8.of_int 255)) param_1 (BArray39.init_arr (W8.of_int 255)) param_0 (BArray32.init_arr (W8.of_int 255)) param (BArray32.init_arr (W8.of_int 255))).
by auto.
qed.

(* ---- slhdsa/avx2/sct/common/spx/spx_shake.jinc ---- *)

lemma __indices_to_regs_proof _tmp_idx_tree _b_tmp_idx_tree _tmp_idx_leaf _b_tmp_idx_leaf :
  __indices_to_regs_spec _tmp_idx_tree _b_tmp_idx_tree _tmp_idx_leaf _b_tmp_idx_leaf.
proof.
hint +safety.
rewrite /__indices_to_regs_spec.
proc.
do 2!(unroll for ^while).
auto => />.
move=> _ _.
rewrite W32.andwC.
apply: (StdOrder.IntOrder.ler_lt_trans _ _ _ (W32.to_uint_ule_andw _ _)).
by rewrite W32.of_uintK.
qed.

lemma slh_keygen_internal__proof _sk _b_sk _pk _b_pk _keyrnd _b_keyrnd :
  slh_keygen_internal__spec _sk _b_sk _pk _b_pk _keyrnd _b_keyrnd.
proof.
hint +safety.
rewrite /slh_keygen_internal__spec.
proc.
wp.
ecall (__copy_nbytes_proof param_17 b_param_0 param_16 b_param).
wp.
ecall (__xmss_node_proof param_15 b_param_3 param_14 b_param_2 param_13 param_12 param_11 b_param_1 param_10 (BArray32.init_arr (W8.of_int 255))).
wp.
ecall (__adrs_set_layer_addr_proof param_9 (BArray32.init_arr (W8.of_int 255)) param_8).
wp.
ecall (__adrs_init_proof param_7 b_param_4).
wp.
ecall (__copy_nbytes_proof param_6 b_param_6 param_5 b_param_5).
wp.
ecall (__copy_nbytes_proof param_4 b_param_8 param_3 b_param_7).
wp.
ecall (__copy_nbytes_proof param_2 b_param_10 param_1 b_param_9).
wp.
ecall (__copy_nbytes_proof param_0 b_param_12 param b_param_11).
auto => /> h.
have h1 : is_init _b_keyrnd 0 32 by apply (BI96.is_init_sub _ 0 96 _ _ h).
have h2 : is_init _b_keyrnd 32 32 by apply (BI96.is_init_sub _ 0 96 _ _ h).
have h3 : is_init _b_keyrnd 64 32 by apply (BI96.is_init_sub _ 0 96 _ _ h).
by rewrite h1 h2 h3.
qed.

lemma __slh_keygen_internal_proof _sk _b_sk _pk _b_pk _keyrnd _b_keyrnd :
  __slh_keygen_internal_spec _sk _b_sk _pk _b_pk _keyrnd _b_keyrnd.
proof.
hint +safety.
rewrite /__slh_keygen_internal_spec.
proc.
wp.
ecall (slh_keygen_internal__proof param_1 b_param_0 param_0 b_param param (BArray96.init_arr (W8.of_int 255))).
by auto.
qed.

lemma slh_sign_internal__proof _sig_slh _b_sig_slh _ctx_ptr _ctx_len _msg_ptr _msg_len _sk _b_sk _addrnd _b_addrnd :
  slh_sign_internal__spec _sig_slh _b_sig_slh _ctx_ptr _ctx_len _msg_ptr _msg_len _sk _b_sk _addrnd _b_addrnd.
proof.
hint +safety.
rewrite /slh_sign_internal__spec.
proc.
wp.
ecall (__ht_sign_proof param_38 b_param_1 param_37 (BArray32.init_arr (W8.of_int 255)) param_36 b_param_0 param_35 b_param param_34 (BArray12.init_arr (W8.of_int 255)) param_33).
wp.
ecall (__fors_pkfromsig_proof param_32 b_param_4 param_31 (BArray10560.init_arr (W8.of_int 255)) param_30 b_param_3 param_29 b_param_2 param_28 (BArray32.init_arr (W8.of_int 255))).
wp.
ecall (__fors_sign_proof param_27 b_param_8 param_26 b_param_7 param_25 b_param_6 param_24 b_param_5 param_23 (BArray32.init_arr (W8.of_int 255))).
wp.
ecall (__adrs_set_key_pair_addr_proof param_22 (BArray32.init_arr (W8.of_int 255)) param_21).
wp.
ecall (__adrs_set_type_and_clear_proof param_20 (BArray32.init_arr (W8.of_int 255)) param_19).
wp.
ecall (__adrs_set_tree_addr_proof param_18 (BArray32.init_arr (W8.of_int 255)) param_17 (BArray12.init_arr (W8.of_int 255))).
wp.
ecall (__indices_to_regs_proof param_16 b_param_10 param_15 b_param_9).
wp.
ecall (__H_msg_proof param_14 b_param_13 param_13 (BArray32.init_arr (W8.of_int 255)) param_12 b_param_12 param_11 b_param_11 param_10 param_9 param_8 param_7).
wp.
ecall (__PRF_msg_proof param_6 b_param_15 param_5 b_param_14 param_4 (BArray32.init_arr (W8.of_int 255)) param_3 param_2 param_1 param_0).
wp.
ecall (__adrs_init_proof param b_param_16).
auto => />.
move=> &hr h.
have h1 : is_init _b_sk 0 32 by apply (BI128.is_init_sub _ 0 128 _ _ h).
have h2 : is_init _b_sk 32 32 by apply (BI128.is_init_sub _ 0 128 _ _ h).
have h3 : is_init _b_sk 64 32 by apply (BI128.is_init_sub _ 0 128 _ _ h).
have h4 : is_init _b_sk 96 32 by apply (BI128.is_init_sub _ 0 128 _ _ h).
by rewrite h1 h2 h3 h4.
qed.

lemma __slh_sign_internal_proof _sig_slh _b_sig_slh _ctx_ptr _ctx_len _msg_ptr _msg_len _sk _b_sk _addrnd _b_addrnd :
  __slh_sign_internal_spec _sig_slh _b_sig_slh _ctx_ptr _ctx_len _msg_ptr _msg_len _sk _b_sk _addrnd _b_addrnd.
proof.
hint +safety.
rewrite /__slh_sign_internal_spec.
proc.
wp.
ecall (slh_sign_internal__proof param_5 b_param param_4 param_3 param_2 param_1 param_0 (BArray128.init_arr (W8.of_int 255)) param (BArray32.init_arr (W8.of_int 255))).
by auto.
qed.

lemma slh_verify_internal__proof _ctx_ptr _ctx_len _msg_ptr _msg_len _sig_slh _b_sig_slh _pk _b_pk :
  slh_verify_internal__spec _ctx_ptr _ctx_len _msg_ptr _msg_len _sig_slh _b_sig_slh _pk _b_pk.
proof.
hint +safety.
rewrite /slh_verify_internal__spec.
proc.
wp.
ecall (__ht_verify_proof param_26 (BArray32.init_arr (W8.of_int 255)) param_25 b_param_1 param_24 b_param_0 param_23 (BArray12.init_arr (W8.of_int 255)) param_22 param_21 b_param).
wp.
ecall (__fors_pkfromsig_proof param_20 b_param_5 param_19 b_param_4 param_18 b_param_3 param_17 b_param_2 param_16 (BArray32.init_arr (W8.of_int 255))).
wp.
ecall (__adrs_set_key_pair_addr_proof param_15 (BArray32.init_arr (W8.of_int 255)) param_14).
wp.
ecall (__adrs_set_type_and_clear_proof param_13 (BArray32.init_arr (W8.of_int 255)) param_12).
wp.
ecall (__adrs_set_tree_addr_proof param_11 (BArray32.init_arr (W8.of_int 255)) param_10 (BArray12.init_arr (W8.of_int 255))).
wp.
ecall (__indices_to_regs_proof param_9 b_param_7 param_8 b_param_6).
wp.
ecall (__H_msg_proof param_7 b_param_11 param_6 b_param_10 param_5 b_param_9 param_4 b_param_8 param_3 param_2 param_1 param_0).
wp.
ecall (__adrs_init_proof param b_param_12).
auto => />.
move=> &hr hs hp.
have h1 : is_init _b_sig_slh 0 32 by apply (BI29792.is_init_sub _ 0 29792 _ _ hs).
have h2 : is_init _b_sig_slh 32 10560 by apply (BI29792.is_init_sub _ 0 29792 _ _ hs).
have h3 : is_init _b_sig_slh 10592 19200 by apply (BI29792.is_init_sub _ 0 29792 _ _ hs).
have h4 : is_init _b_pk 0 32 by apply (BI64.is_init_sub _ 0 64 _ _ hp).
have h5 : is_init _b_pk 32 32 by apply (BI64.is_init_sub _ 0 64 _ _ hp).
by rewrite h1 h2 h3 h4 h5.
qed.

lemma __slh_verify_internal_proof _ctx_ptr _ctx_len _msg_ptr _msg_len _sig_slh _b_sig_slh _pk _b_pk :
  __slh_verify_internal_spec _ctx_ptr _ctx_len _msg_ptr _msg_len _sig_slh _b_sig_slh _pk _b_pk.
proof.
hint +safety.
rewrite /__slh_verify_internal_spec.
proc.
wp.
ecall (slh_verify_internal__proof param_4 param_3 param_2 param_1 param_0 (BArray29792.init_arr (W8.of_int 255)) param (BArray64.init_arr (W8.of_int 255))).
by auto.
qed.

(* ---- slhdsa/avx2/sct/common/slhdsa.jinc ---- *)

lemma __slh_dsa_keygen_proof _verification_key _b_verification_key _signing_key _b_signing_key _randomness _b_randomness :
  __slh_dsa_keygen_spec _verification_key _b_verification_key _signing_key _b_signing_key _randomness _b_randomness.
proof.
hint +safety.
rewrite /__slh_dsa_keygen_spec.
proc.
wp.
ecall (__slh_keygen_internal_proof param_1 b_param_0 param_0 b_param param (BArray96.init_arr (W8.of_int 255))).
by auto.
qed.

lemma __slh_dsa_sign_proof _signature _b_signature _signing_key _b_signing_key _context _b_context _message_pointer _message_size _randomness _b_randomness :
  __slh_dsa_sign_spec _signature _b_signature _signing_key _b_signing_key _context _b_context _message_pointer _message_size _randomness _b_randomness.
proof.
hint +safety.
rewrite /__slh_dsa_sign_spec.
proc.
sp.

if.

(* ctx_len <= 255: sign *)
- wp.
  ecall (__slh_sign_internal_proof param_5 b_param param_4 param_3 param_2 param_1 param_0 (BArray128.init_arr (W8.of_int 255)) param (BArray32.init_arr (W8.of_int 255))).
  auto => />.
  move=> &hr hs0 hs1 hp0 hp1 _ _ _ _ _ _ _ _ hm _ hmb hsz hle.
  have ep : to_uint (W64.of_int _message_pointer) = _message_pointer.
  - by rewrite W64.of_uintK modz_small /#.
  have es : to_uint (W64.of_int _message_size) = _message_size.
  - by rewrite W64.of_uintK modz_small /#.
  rewrite ep es.
  move: hle.
  rewrite W64.uleE W64.of_uintK /= => hle.
  split.
  - split.
    + by apply (StdOrder.IntOrder.ler_trans 255).
    split.
    + move=> i h1 h2.
      by apply hm.
    by done.
  by done.

(* ctx_len > 255: the error code, no signature *)
auto => />.
have hz : W64.of_int 18446744073709551615 <> W64.zero.
- by rewrite W64.to_uint_eq W64.of_uintK W64.to_uint0.
by rewrite hz.
qed.

lemma __slh_dsa_verify_proof _verification_key _b_verification_key _context _b_context _message_pointer _message_size _signature _b_signature :
  __slh_dsa_verify_spec _verification_key _b_verification_key _context _b_context _message_pointer _message_size _signature _b_signature.
proof.
hint +safety.
rewrite /__slh_dsa_verify_spec.
proc.
sp.

if.

(* ctx_len <= 255: verify *)
- wp.
  ecall (__slh_verify_internal_proof param_4 param_3 param_2 param_1 param_0 (BArray29792.init_arr (W8.of_int 255)) param (BArray64.init_arr (W8.of_int 255))).
  auto => />.
  move=> &hr hs0 hs1 hp0 hp1 _ _ _ _ _ _ _ _ hm _ hmb hsz hle.
  have ep : to_uint (W64.of_int _message_pointer) = _message_pointer.
  - by rewrite W64.of_uintK modz_small /#.
  have es : to_uint (W64.of_int _message_size) = _message_size.
  - by rewrite W64.of_uintK modz_small /#.
  rewrite ep es.
  move: hle.
  rewrite W64.uleE W64.of_uintK /= => hle.
  split.
  - split.
    + by apply (StdOrder.IntOrder.ler_trans 255).
    split.
    + move=> i h1 h2.
      by apply hm.
    by done.
  by done.

(* ctx_len > 255: the error code *)
by auto.
qed.

(* ---- slhdsa/avx2/sct/shake256s/slhdsa.jazz ---- *)

lemma slh_dsa_shake256s_keygen_proof _verification_key _b_verification_key _signing_key _b_signing_key _randomness _b_randomness :
  slh_dsa_shake256s_keygen_spec _verification_key _b_verification_key _signing_key _b_signing_key _randomness _b_randomness.
proof.
hint +safety.
rewrite /slh_dsa_shake256s_keygen_spec.
proc.
wp.
ecall (__slh_dsa_keygen_proof param_1 b_param_0 param_0 b_param param (BArray96.init_arr (W8.of_int 255))).
by auto.
qed.

lemma slh_dsa_shake256s_sign_proof _signature _b_signature _signing_key _b_signing_key _context _b_context _message_pointer _message_size _randomness _b_randomness :
  slh_dsa_shake256s_sign_spec _signature _b_signature _signing_key _b_signing_key _context _b_context _message_pointer _message_size _randomness _b_randomness.
proof.
hint +safety.
rewrite /slh_dsa_shake256s_sign_spec.
proc.
wp.
ecall (__slh_dsa_sign_proof param_4 b_param param_3 (BArray128.init_arr (W8.of_int 255)) param_2 (BArray16.init_arr (W8.of_int 255)) param_1 param_0 param (BArray32.init_arr (W8.of_int 255))).
by auto.
qed.

lemma slh_dsa_shake256s_verify_proof _verification_key _b_verification_key _context _b_context _message_pointer _message_size _signature _b_signature :
  slh_dsa_shake256s_verify_spec _verification_key _b_verification_key _context _b_context _message_pointer _message_size _signature _b_signature.
proof.
hint +safety.
rewrite /slh_dsa_shake256s_verify_spec.
proc.
wp.
ecall (__slh_dsa_verify_proof param_3 (BArray64.init_arr (W8.of_int 255)) param_2 (BArray16.init_arr (W8.of_int 255)) param_1 param_0 param (BArray29792.init_arr (W8.of_int 255))).
by auto.
qed.
