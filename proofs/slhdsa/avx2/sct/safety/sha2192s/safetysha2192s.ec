(* Safety of the SLH-DSA-SHA2192S AVX2 implementation: every procedure of
   the safety model meets its contract (`<f>_spec`), i.e. the trace of the
   safety checks of a run from initialised inputs is valid and the outputs
   are initialised. The contracts are the #[safety] annotations of the
   sources (src/slhdsa/avx2/sct), or the default one (every array argument
   and every returned array initialised).

   Skeleton (skeleton.py): the lemmas are stated, in the order of the model
   (callees first) and grouped by source file, and admitted. *)
require import AllCore IntDiv CoreMap List Distr.
from Jasmin require import JModel_x86 Jcheck JSafety.
from JazzEC require import Jslhdsasha2192s_safety.
require import ByteArrayInit SlhdsaSafetyLib.

from JazzEC require import BArray2 BArray7 BArray12 BArray16 BArray22 BArray24 BArray30 BArray32
  BArray39 BArray46 BArray48 BArray64 BArray68 BArray70 BArray72 BArray88 BArray96
  BArray116 BArray128 BArray152 BArray176 BArray192 BArray204 BArray208 BArray240
  BArray256 BArray408 BArray430 BArray480 BArray512 BArray640 BArray1224 BArray1246
  BArray1248 BArray1280 BArray1344 BArray1440 BArray2048 BArray2560 BArray6120 BArray9792
  BArray10080 BArray16224 BArray24552 BArray786408.
from JazzEC require import SBArray24_24 SBArray32_24 SBArray39_2 SBArray39_7 SBArray39_30 SBArray46_22
  SBArray46_24 SBArray48_24 SBArray64_24 SBArray64_64 SBArray70_22 SBArray70_24
  SBArray72_24 SBArray88_22 SBArray96_24 SBArray116_24 SBArray116_64 SBArray116_128
  SBArray116_256 SBArray128_24 SBArray152_24 SBArray176_22 SBArray176_88 SBArray192_24
  SBArray192_64 SBArray192_128 SBArray192_256 SBArray204_12 SBArray204_192 SBArray240_24
  SBArray408_24 SBArray430_22 SBArray430_24 SBArray480_408 SBArray1224_24 SBArray1246_22
  SBArray1246_24 SBArray1344_192 SBArray1440_24 SBArray1440_1224 SBArray6120_24
  SBArray9792_1224 SBArray10080_1440 SBArray16224_24 SBArray16224_6120 SBArray16224_10080
  SBArray24552_24 SBArray24552_96 SBArray24552_192 SBArray786408_24 SBArray786408_96
  SBArray786408_192.
clone ByteArrayInit as BI2 with theory A <- BArray2.
clone ByteArrayInit as BI7 with theory A <- BArray7.
clone ByteArrayInit as BI12 with theory A <- BArray12.
clone ByteArrayInit as BI16 with theory A <- BArray16.
clone ByteArrayInit as BI22 with theory A <- BArray22.
clone ByteArrayInit as BI24 with theory A <- BArray24.
clone ByteArrayInit as BI30 with theory A <- BArray30.
clone ByteArrayInit as BI32 with theory A <- BArray32.
clone ByteArrayInit as BI39 with theory A <- BArray39.
clone ByteArrayInit as BI46 with theory A <- BArray46.
clone ByteArrayInit as BI48 with theory A <- BArray48.
clone ByteArrayInit as BI64 with theory A <- BArray64.
clone ByteArrayInit as BI68 with theory A <- BArray68.
clone ByteArrayInit as BI70 with theory A <- BArray70.
clone ByteArrayInit as BI72 with theory A <- BArray72.
clone ByteArrayInit as BI88 with theory A <- BArray88.
clone ByteArrayInit as BI96 with theory A <- BArray96.
clone ByteArrayInit as BI116 with theory A <- BArray116.
clone ByteArrayInit as BI128 with theory A <- BArray128.
clone ByteArrayInit as BI152 with theory A <- BArray152.
clone ByteArrayInit as BI176 with theory A <- BArray176.
clone ByteArrayInit as BI192 with theory A <- BArray192.
clone ByteArrayInit as BI204 with theory A <- BArray204.
clone ByteArrayInit as BI208 with theory A <- BArray208.
clone ByteArrayInit as BI240 with theory A <- BArray240.
clone ByteArrayInit as BI256 with theory A <- BArray256.
clone ByteArrayInit as BI408 with theory A <- BArray408.
clone ByteArrayInit as BI430 with theory A <- BArray430.
clone ByteArrayInit as BI480 with theory A <- BArray480.
clone ByteArrayInit as BI512 with theory A <- BArray512.
clone ByteArrayInit as BI640 with theory A <- BArray640.
clone ByteArrayInit as BI1224 with theory A <- BArray1224.
clone ByteArrayInit as BI1246 with theory A <- BArray1246.
clone ByteArrayInit as BI1248 with theory A <- BArray1248.
clone ByteArrayInit as BI1280 with theory A <- BArray1280.
clone ByteArrayInit as BI1344 with theory A <- BArray1344.
clone ByteArrayInit as BI1440 with theory A <- BArray1440.
clone ByteArrayInit as BI2048 with theory A <- BArray2048.
clone ByteArrayInit as BI2560 with theory A <- BArray2560.
clone ByteArrayInit as BI6120 with theory A <- BArray6120.
clone ByteArrayInit as BI9792 with theory A <- BArray9792.
clone ByteArrayInit as BI10080 with theory A <- BArray10080.
clone ByteArrayInit as BI16224 with theory A <- BArray16224.
clone ByteArrayInit as BI24552 with theory A <- BArray24552.
clone ByteArrayInit as BI786408 with theory A <- BArray786408.
clone SubByteArrayInit as SBI24_24 with theory SB <- SBArray24_24.
clone SubByteArrayInit as SBI32_24 with theory SB <- SBArray32_24.
clone SubByteArrayInit as SBI39_2 with theory SB <- SBArray39_2.
clone SubByteArrayInit as SBI39_7 with theory SB <- SBArray39_7.
clone SubByteArrayInit as SBI39_30 with theory SB <- SBArray39_30.
clone SubByteArrayInit as SBI46_22 with theory SB <- SBArray46_22.
clone SubByteArrayInit as SBI46_24 with theory SB <- SBArray46_24.
clone SubByteArrayInit as SBI48_24 with theory SB <- SBArray48_24.
clone SubByteArrayInit as SBI64_24 with theory SB <- SBArray64_24.
clone SubByteArrayInit as SBI64_64 with theory SB <- SBArray64_64.
clone SubByteArrayInit as SBI70_22 with theory SB <- SBArray70_22.
clone SubByteArrayInit as SBI70_24 with theory SB <- SBArray70_24.
clone SubByteArrayInit as SBI72_24 with theory SB <- SBArray72_24.
clone SubByteArrayInit as SBI88_22 with theory SB <- SBArray88_22.
clone SubByteArrayInit as SBI96_24 with theory SB <- SBArray96_24.
clone SubByteArrayInit as SBI116_24 with theory SB <- SBArray116_24.
clone SubByteArrayInit as SBI116_64 with theory SB <- SBArray116_64.
clone SubByteArrayInit as SBI116_128 with theory SB <- SBArray116_128.
clone SubByteArrayInit as SBI116_256 with theory SB <- SBArray116_256.
clone SubByteArrayInit as SBI128_24 with theory SB <- SBArray128_24.
clone SubByteArrayInit as SBI152_24 with theory SB <- SBArray152_24.
clone SubByteArrayInit as SBI176_22 with theory SB <- SBArray176_22.
clone SubByteArrayInit as SBI176_88 with theory SB <- SBArray176_88.
clone SubByteArrayInit as SBI192_24 with theory SB <- SBArray192_24.
clone SubByteArrayInit as SBI192_64 with theory SB <- SBArray192_64.
clone SubByteArrayInit as SBI192_128 with theory SB <- SBArray192_128.
clone SubByteArrayInit as SBI192_256 with theory SB <- SBArray192_256.
clone SubByteArrayInit as SBI204_12 with theory SB <- SBArray204_12.
clone SubByteArrayInit as SBI204_192 with theory SB <- SBArray204_192.
clone SubByteArrayInit as SBI240_24 with theory SB <- SBArray240_24.
clone SubByteArrayInit as SBI408_24 with theory SB <- SBArray408_24.
clone SubByteArrayInit as SBI430_22 with theory SB <- SBArray430_22.
clone SubByteArrayInit as SBI430_24 with theory SB <- SBArray430_24.
clone SubByteArrayInit as SBI480_408 with theory SB <- SBArray480_408.
clone SubByteArrayInit as SBI1224_24 with theory SB <- SBArray1224_24.
clone SubByteArrayInit as SBI1246_22 with theory SB <- SBArray1246_22.
clone SubByteArrayInit as SBI1246_24 with theory SB <- SBArray1246_24.
clone SubByteArrayInit as SBI1344_192 with theory SB <- SBArray1344_192.
clone SubByteArrayInit as SBI1440_24 with theory SB <- SBArray1440_24.
clone SubByteArrayInit as SBI1440_1224 with theory SB <- SBArray1440_1224.
clone SubByteArrayInit as SBI6120_24 with theory SB <- SBArray6120_24.
clone SubByteArrayInit as SBI9792_1224 with theory SB <- SBArray9792_1224.
clone SubByteArrayInit as SBI10080_1440 with theory SB <- SBArray10080_1440.
clone SubByteArrayInit as SBI16224_24 with theory SB <- SBArray16224_24.
clone SubByteArrayInit as SBI16224_6120 with theory SB <- SBArray16224_6120.
clone SubByteArrayInit as SBI16224_10080 with theory SB <- SBArray16224_10080.
clone SubByteArrayInit as SBI24552_24 with theory SB <- SBArray24552_24.
clone SubByteArrayInit as SBI24552_96 with theory SB <- SBArray24552_96.
clone SubByteArrayInit as SBI24552_192 with theory SB <- SBArray24552_192.
clone SubByteArrayInit as SBI786408_24 with theory SB <- SBArray786408_24.
clone SubByteArrayInit as SBI786408_96 with theory SB <- SBArray786408_96.
clone SubByteArrayInit as SBI786408_192 with theory SB <- SBArray786408_192.

(* ---- slhdsa/avx2/sct/common/hash/sha256/sha256_avx/sha256_compress_avx.jinc (namespace sha256_avx) ---- *)

lemma sha256_avx__rotate_proof _in _b_in :
  sha256_avx__rotate_spec _in _b_in.
proof.
admit.
qed.

lemma sha256_avx__update_proof _x _b_x _k _lomask _himask :
  sha256_avx__update_spec _x _b_x _k _lomask _himask.
proof.
admit.
qed.

lemma sha256_avx__load_data_proof _data _b_data _sch _b_sch :
  sha256_avx__load_data_spec _data _b_data _sch _b_sch.
proof.
admit.
qed.

lemma sha256_avx__Ch_proof _x _y _z :
  sha256_avx__Ch_spec _x _y _z.
proof.
admit.
qed.

lemma sha256_avx__Maj_proof _x _y _z :
  sha256_avx__Maj_spec _x _y _z.
proof.
admit.
qed.

lemma sha256_avx__Sigma0_proof _x :
  sha256_avx__Sigma0_spec _x.
proof.
admit.
qed.

lemma sha256_avx__Sigma1_proof _x :
  sha256_avx__Sigma1_spec _x.
proof.
admit.
qed.

lemma sha256_avx__rotate_state_proof _state _b_state :
  sha256_avx__rotate_state_spec _state _b_state.
proof.
admit.
qed.

lemma sha256_avx__sha_round_proof _state _b_state _x _k :
  sha256_avx__sha_round_spec _state _b_state _x _k.
proof.
admit.
qed.

lemma sha256_avx__accumulate_state_proof _out _b_out _in _b_in :
  sha256_avx__accumulate_state_spec _out _b_out _in _b_in.
proof.
admit.
qed.

lemma sha256_avx__round_0_47_proof _state _b_state _x _b_x _sch _b_sch :
  sha256_avx__round_0_47_spec _state _b_state _x _b_x _sch _b_sch.
proof.
admit.
qed.

lemma sha256_avx__round_48_63_proof _state _b_state _sch _b_sch :
  sha256_avx__round_48_63_spec _state _b_state _sch _b_sch.
proof.
admit.
qed.

lemma sha256_avx__copy_state_proof _out _b_out _in _b_in :
  sha256_avx__copy_state_spec _out _b_out _in _b_in.
proof.
admit.
qed.

lemma sha256_avx__sha256_compress_avx_proof _state _b_state _data _b_data :
  sha256_avx__sha256_compress_avx_spec _state _b_state _data _b_data.
proof.
admit.
qed.

(* ---- slhdsa/avx2/sct/common/hash/sha256/sha256_avx/sha256_compress_avx2.jinc (namespace sha256_avx2) ---- *)

lemma sha256_avx2__rotate_proof _in _b_in :
  sha256_avx2__rotate_spec _in _b_in.
proof.
admit.
qed.

lemma sha256_avx2__update_proof _x _b_x _k _lomask _himask :
  sha256_avx2__update_spec _x _b_x _k _lomask _himask.
proof.
admit.
qed.

lemma sha256_avx2__load_data_proof _data _b_data _sch1 _b_sch1 _sch2 _b_sch2 :
  sha256_avx2__load_data_spec _data _b_data _sch1 _b_sch1 _sch2 _b_sch2.
proof.
admit.
qed.

lemma sha256_avx2__Ch_proof _x _y _z :
  sha256_avx2__Ch_spec _x _y _z.
proof.
admit.
qed.

lemma sha256_avx2__Maj_proof _x _y _z :
  sha256_avx2__Maj_spec _x _y _z.
proof.
admit.
qed.

lemma sha256_avx2__Sigma0_proof _x :
  sha256_avx2__Sigma0_spec _x.
proof.
admit.
qed.

lemma sha256_avx2__Sigma1_proof _x :
  sha256_avx2__Sigma1_spec _x.
proof.
admit.
qed.

lemma sha256_avx2__rotate_state_proof _state _b_state :
  sha256_avx2__rotate_state_spec _state _b_state.
proof.
admit.
qed.

lemma sha256_avx2__sha_round_proof _state _b_state _x _k :
  sha256_avx2__sha_round_spec _state _b_state _x _k.
proof.
admit.
qed.

lemma sha256_avx2__accumulate_state_proof _out _b_out _in _b_in :
  sha256_avx2__accumulate_state_spec _out _b_out _in _b_in.
proof.
admit.
qed.

lemma sha256_avx2__copy_state_proof _out _b_out _in _b_in :
  sha256_avx2__copy_state_spec _out _b_out _in _b_in.
proof.
admit.
qed.

lemma sha256_avx2__round_0_47_proof _state _b_state _x _b_x _sch1 _b_sch1 _sch2 _b_sch2 :
  sha256_avx2__round_0_47_spec _state _b_state _x _b_x _sch1 _b_sch1 _sch2 _b_sch2.
proof.
admit.
qed.

lemma sha256_avx2__round_48_63_b1_proof _state _b_state _sch _b_sch :
  sha256_avx2__round_48_63_b1_spec _state _b_state _sch _b_sch.
proof.
admit.
qed.

lemma sha256_avx2__round_0_63_b2_proof _state _b_state _sch2 _b_sch2 :
  sha256_avx2__round_0_63_b2_spec _state _b_state _sch2 _b_sch2.
proof.
admit.
qed.

lemma sha256_avx2__sha256_compress_avx2_proof _state _b_state _data _b_data :
  sha256_avx2__sha256_compress_avx2_spec _state _b_state _data _b_data.
proof.
admit.
qed.

(* ---- slhdsa/avx2/sct/common/hash/sha256/common/sha256_common.jinc ---- *)

lemma __initH_ref_proof :
  __initH_ref_spec.
proof.
admit.
qed.

lemma _blocks_1_ref_proof __H _b__H _sblocks _b_sblocks _nblocks :
  _blocks_1_ref_spec __H _b__H _sblocks _b_sblocks _nblocks.
proof.
admit.
qed.

lemma __store_ref_array_proof _out _b_out _h _b_H :
  __store_ref_array_spec _out _b_out _h _b_H.
proof.
admit.
qed.

(* ---- slhdsa/avx2/sct/common/hash/sha256/sha256_array/sha256_array.jinc (namespace sha256_tl_1n) ---- *)

lemma sha256_tl_1n___blocks_0_ref_array_proof __H _b__H _in _b_in :
  sha256_tl_1n___blocks_0_ref_array_spec __H _b__H _in _b_in.
proof.
admit.
qed.

lemma sha256_tl_1n____lastblocks_ref_array_proof _in _b_in _inlen _offset _bits :
  sha256_tl_1n____lastblocks_ref_array_spec _in _b_in _inlen _offset _bits.
proof.
admit.
qed.

(* ---- slhdsa/avx2/sct/common/hash/sha256/sha256_cache/sha256_cache_hash.jinc (namespace sha256_tl_1n) ---- *)

lemma sha256_tl_1n__sha256_cached_proof _out _b_out _in _b_in _hc _b_Hc :
  sha256_tl_1n__sha256_cached_spec _out _b_out _in _b_in _hc _b_Hc.
proof.
admit.
qed.

(* ---- slhdsa/avx2/sct/common/hash/sha256/sha256_parallel/sha256_parallel.jinc (namespace sha256_parallel) ---- *)

lemma sha256_parallel__rotate_proof _w _i :
  sha256_parallel__rotate_spec _w _i.
proof.
admit.
qed.

lemma sha256_parallel__choice_proof _x _y _z :
  sha256_parallel__choice_spec _x _y _z.
proof.
admit.
qed.

lemma sha256_parallel__majority_proof _x _y _z :
  sha256_parallel__majority_spec _x _y _z.
proof.
admit.
qed.

lemma sha256_parallel__sigma0_proof _w :
  sha256_parallel__sigma0_spec _w.
proof.
admit.
qed.

lemma sha256_parallel__sigma1_proof _w :
  sha256_parallel__sigma1_spec _w.
proof.
admit.
qed.

lemma sha256_parallel__Sigma0_proof _w :
  sha256_parallel__Sigma0_spec _w.
proof.
admit.
qed.

lemma sha256_parallel__Sigma1_proof _w :
  sha256_parallel__Sigma1_spec _w.
proof.
admit.
qed.

lemma sha256_parallel__compute_word_proof _schedule _b_schedule _word_idx :
  sha256_parallel__compute_word_spec _schedule _b_schedule _word_idx.
proof.
admit.
qed.

lemma sha256_parallel__complete_schedule_proof _schedule _b_schedule :
  sha256_parallel__complete_schedule_spec _schedule _b_schedule.
proof.
admit.
qed.

lemma sha256_parallel__round_proof _state _b_state _schedule _b_schedule _round_nr :
  sha256_parallel__round_spec _state _b_state _schedule _b_schedule _round_nr.
proof.
admit.
qed.

lemma sha256_parallel__compress_proof _state _b_state _schedule _b_schedule :
  sha256_parallel__compress_spec _state _b_state _schedule _b_schedule.
proof.
admit.
qed.

lemma sha256_parallel__unpack_state_proof _state _b_state _out0 _b_out0 _out1 _b_out1 _out2 _b_out2 _out3 _b_out3 _out4 _b_out4 _out5 _b_out5 _out6 _b_out6 _out7 _b_out7 :
  sha256_parallel__unpack_state_spec _state _b_state _out0 _b_out0 _out1 _b_out1 _out2 _b_out2 _out3 _b_out3 _out4 _b_out4 _out5 _b_out5 _out6 _b_out6 _out7 _b_out7.
proof.
admit.
qed.

lemma sha256_parallel__init_cache_proof _state _b_state _schedule _b_schedule _sch_idx _bits _state_cache _b_state_cache :
  sha256_parallel__init_cache_spec _state _b_state _schedule _b_schedule _sch_idx _bits _state_cache _b_state_cache.
proof.
admit.
qed.

lemma sha256_parallel__finalise_proof _state _b_state _schedule _b_schedule _sch_idx _bits _out0 _b_out0 _out1 _b_out1 _out2 _b_out2 _out3 _b_out3 _out4 _b_out4 _out5 _b_out5 _out6 _b_out6 _out7 _b_out7 :
  sha256_parallel__finalise_spec _state _b_state _schedule _b_schedule _sch_idx _bits _out0 _b_out0 _out1 _b_out1 _out2 _b_out2 _out3 _b_out3 _out4 _b_out4 _out5 _b_out5 _out6 _b_out6 _out7 _b_out7.
proof.
admit.
qed.

(* ---- slhdsa/avx2/sct/common/hash/sha256/sha256_parallel/sha256_parallel_absorb_fixed.jinc (namespace sha256_parallel_adrsc) ---- *)

lemma sha256_parallel_adrsc__pack_word_proof _vector _in_byte_idx _in0 _b_in0 _in1 _b_in1 _in2 _b_in2 _in3 _b_in3 _in4 _b_in4 _in5 _b_in5 _in6 _b_in6 _in7 _b_in7 :
  sha256_parallel_adrsc__pack_word_spec _vector _in_byte_idx _in0 _b_in0 _in1 _b_in1 _in2 _b_in2 _in3 _b_in3 _in4 _b_in4 _in5 _b_in5 _in6 _b_in6 _in7 _b_in7.
proof.
admit.
qed.

lemma sha256_parallel_adrsc__pack_byte_proof _vector _in_byte_idx _vec_idx _in0 _b_in0 _in1 _b_in1 _in2 _b_in2 _in3 _b_in3 _in4 _b_in4 _in5 _b_in5 _in6 _b_in6 _in7 _b_in7 :
  sha256_parallel_adrsc__pack_byte_spec _vector _in_byte_idx _vec_idx _in0 _b_in0 _in1 _b_in1 _in2 _b_in2 _in3 _b_in3 _in4 _b_in4 _in5 _b_in5 _in6 _b_in6 _in7 _b_in7.
proof.
admit.
qed.

lemma sha256_parallel_adrsc__absorb_fixed_proof _state _b_state _schedule _b_schedule _sch_idx _bits _in0 _b_in0 _in1 _b_in1 _in2 _b_in2 _in3 _b_in3 _in4 _b_in4 _in5 _b_in5 _in6 _b_in6 _in7 _b_in7 :
  sha256_parallel_adrsc__absorb_fixed_spec _state _b_state _schedule _b_schedule _sch_idx _bits _in0 _b_in0 _in1 _b_in1 _in2 _b_in2 _in3 _b_in3 _in4 _b_in4 _in5 _b_in5 _in6 _b_in6 _in7 _b_in7.
proof.
admit.
qed.

(* ---- slhdsa/avx2/sct/common/hash/sha256/sha256_parallel/sha256_parallel_absorb_fixed.jinc (namespace sha256_parallel_n) ---- *)

lemma sha256_parallel_n__pack_word_proof _vector _in_byte_idx _in0 _b_in0 _in1 _b_in1 _in2 _b_in2 _in3 _b_in3 _in4 _b_in4 _in5 _b_in5 _in6 _b_in6 _in7 _b_in7 :
  sha256_parallel_n__pack_word_spec _vector _in_byte_idx _in0 _b_in0 _in1 _b_in1 _in2 _b_in2 _in3 _b_in3 _in4 _b_in4 _in5 _b_in5 _in6 _b_in6 _in7 _b_in7.
proof.
admit.
qed.

lemma sha256_parallel_n__pack_byte_proof _vector _in_byte_idx _vec_idx _in0 _b_in0 _in1 _b_in1 _in2 _b_in2 _in3 _b_in3 _in4 _b_in4 _in5 _b_in5 _in6 _b_in6 _in7 _b_in7 :
  sha256_parallel_n__pack_byte_spec _vector _in_byte_idx _vec_idx _in0 _b_in0 _in1 _b_in1 _in2 _b_in2 _in3 _b_in3 _in4 _b_in4 _in5 _b_in5 _in6 _b_in6 _in7 _b_in7.
proof.
admit.
qed.

lemma sha256_parallel_n__absorb_fixed_proof _state _b_state _schedule _b_schedule _sch_idx _bits _in0 _b_in0 _in1 _b_in1 _in2 _b_in2 _in3 _b_in3 _in4 _b_in4 _in5 _b_in5 _in6 _b_in6 _in7 _b_in7 :
  sha256_parallel_n__absorb_fixed_spec _state _b_state _schedule _b_schedule _sch_idx _bits _in0 _b_in0 _in1 _b_in1 _in2 _b_in2 _in3 _b_in3 _in4 _b_in4 _in5 _b_in5 _in6 _b_in6 _in7 _b_in7.
proof.
admit.
qed.

(* ---- slhdsa/avx2/sct/common/hash/sha512/sha512_avx/sha512_compress_avx.jinc (namespace sha512_avx) ---- *)

lemma sha512_avx__rotate_proof _in _b_in :
  sha512_avx__rotate_spec _in _b_in.
proof.
admit.
qed.

lemma sha512_avx__update_proof _x _b_x _k :
  sha512_avx__update_spec _x _b_x _k.
proof.
admit.
qed.

lemma sha512_avx__load_data_proof _data _b_data _sch _b_sch :
  sha512_avx__load_data_spec _data _b_data _sch _b_sch.
proof.
admit.
qed.

lemma sha512_avx__Ch_proof _x _y _z :
  sha512_avx__Ch_spec _x _y _z.
proof.
admit.
qed.

lemma sha512_avx__Maj_proof _x _y _z :
  sha512_avx__Maj_spec _x _y _z.
proof.
admit.
qed.

lemma sha512_avx__Sigma0_proof _x :
  sha512_avx__Sigma0_spec _x.
proof.
admit.
qed.

lemma sha512_avx__Sigma1_proof _x :
  sha512_avx__Sigma1_spec _x.
proof.
admit.
qed.

lemma sha512_avx__rotate_state_proof _state _b_state :
  sha512_avx__rotate_state_spec _state _b_state.
proof.
admit.
qed.

lemma sha512_avx__sha_round_proof _state _b_state _x _k :
  sha512_avx__sha_round_spec _state _b_state _x _k.
proof.
admit.
qed.

lemma sha512_avx__accumulate_state_proof _out _b_out _in _b_in :
  sha512_avx__accumulate_state_spec _out _b_out _in _b_in.
proof.
admit.
qed.

lemma sha512_avx__round_0_63_proof _state _b_state _x _b_x _sch _b_sch :
  sha512_avx__round_0_63_spec _state _b_state _x _b_x _sch _b_sch.
proof.
admit.
qed.

lemma sha512_avx__round_64_79_proof _state _b_state _sch _b_sch :
  sha512_avx__round_64_79_spec _state _b_state _sch _b_sch.
proof.
admit.
qed.

lemma sha512_avx__copy_state_proof _out _b_out _in _b_in :
  sha512_avx__copy_state_spec _out _b_out _in _b_in.
proof.
admit.
qed.

lemma sha512_avx__sha512_compress_avx_proof _state _b_state _data _b_data :
  sha512_avx__sha512_compress_avx_spec _state _b_state _data _b_data.
proof.
admit.
qed.

(* ---- slhdsa/avx2/sct/common/hash/sha512/sha512_avx/sha512_compress_avx2.jinc (namespace sha512_avx2) ---- *)

lemma sha512_avx2__rotate_proof _in _b_in :
  sha512_avx2__rotate_spec _in _b_in.
proof.
admit.
qed.

lemma sha512_avx2__update_proof _x _b_x _k :
  sha512_avx2__update_spec _x _b_x _k.
proof.
admit.
qed.

lemma sha512_avx2__load_data_proof _data _b_data _sch1 _b_sch1 _sch2 _b_sch2 :
  sha512_avx2__load_data_spec _data _b_data _sch1 _b_sch1 _sch2 _b_sch2.
proof.
admit.
qed.

lemma sha512_avx2__Ch_proof _x _y _z :
  sha512_avx2__Ch_spec _x _y _z.
proof.
admit.
qed.

lemma sha512_avx2__Maj_proof _x _y _z :
  sha512_avx2__Maj_spec _x _y _z.
proof.
admit.
qed.

lemma sha512_avx2__Sigma0_proof _x :
  sha512_avx2__Sigma0_spec _x.
proof.
admit.
qed.

lemma sha512_avx2__Sigma1_proof _x :
  sha512_avx2__Sigma1_spec _x.
proof.
admit.
qed.

lemma sha512_avx2__rotate_state_proof _state _b_state :
  sha512_avx2__rotate_state_spec _state _b_state.
proof.
admit.
qed.

lemma sha512_avx2__sha_round_proof _state _b_state _x _k :
  sha512_avx2__sha_round_spec _state _b_state _x _k.
proof.
admit.
qed.

lemma sha512_avx2__accumulate_state_proof _out _b_out _in _b_in :
  sha512_avx2__accumulate_state_spec _out _b_out _in _b_in.
proof.
admit.
qed.

lemma sha512_avx2__copy_state_proof _out _b_out _in _b_in :
  sha512_avx2__copy_state_spec _out _b_out _in _b_in.
proof.
admit.
qed.

lemma sha512_avx2__round_0_63_proof _state _b_state _x _b_x _sch1 _b_sch1 _sch2 _b_sch2 :
  sha512_avx2__round_0_63_spec _state _b_state _x _b_x _sch1 _b_sch1 _sch2 _b_sch2.
proof.
admit.
qed.

lemma sha512_avx2__round_64_79_b1_proof _state _b_state _sch _b_sch :
  sha512_avx2__round_64_79_b1_spec _state _b_state _sch _b_sch.
proof.
admit.
qed.

lemma sha512_avx2__round_0_79_b2_proof _state _b_state _sch2 _b_sch2 :
  sha512_avx2__round_0_79_b2_spec _state _b_state _sch2 _b_sch2.
proof.
admit.
qed.

lemma sha512_avx2__sha512_compress_avx2_proof _state _b_state _data _b_data :
  sha512_avx2__sha512_compress_avx2_spec _state _b_state _data _b_data.
proof.
admit.
qed.

(* ---- slhdsa/avx2/sct/common/hash/sha512/common/sha512_common.jinc ---- *)

lemma __SHA512_initH_ref_proof :
  __SHA512_initH_ref_spec.
proof.
admit.
qed.

lemma __SHA512_load_H_ref_proof _h _b_H :
  __SHA512_load_H_ref_spec _h _b_H.
proof.
admit.
qed.

lemma __SHA512_store_H_ref_proof _hp _b_Hp _a _b _c _d _e _f _g _h :
  __SHA512_store_H_ref_spec _hp _b_Hp _a _b _c _d _e _f _g _h.
proof.
admit.
qed.

lemma __SHA512_SHR_ref_proof _x _c :
  __SHA512_SHR_ref_spec _x _c.
proof.
admit.
qed.

lemma __SHA512_ROTR_ref_proof _x _c :
  __SHA512_ROTR_ref_spec _x _c.
proof.
admit.
qed.

lemma __SHA512_CH_ref_proof _x _y _z :
  __SHA512_CH_ref_spec _x _y _z.
proof.
admit.
qed.

lemma __SHA512_MAJ_ref_proof _x _y _z :
  __SHA512_MAJ_ref_spec _x _y _z.
proof.
admit.
qed.

lemma __SHA512_BSIG0_ref_proof _x :
  __SHA512_BSIG0_ref_spec _x.
proof.
admit.
qed.

lemma __SHA512_BSIG1_ref_proof _x :
  __SHA512_BSIG1_ref_spec _x.
proof.
admit.
qed.

lemma __SHA512_SSIG0_ref_proof _x :
  __SHA512_SSIG0_ref_spec _x.
proof.
admit.
qed.

lemma __SHA512_SSIG1_ref_proof _x :
  __SHA512_SSIG1_ref_spec _x.
proof.
admit.
qed.

lemma __SHA512_Wt_ptr_ref_proof _w _b_W _t :
  __SHA512_Wt_ptr_ref_spec _w _b_W _t.
proof.
admit.
qed.

lemma _SHA512_blocks_1_ref_proof __H _b__H _sblocks _b_sblocks _nblocks :
  _SHA512_blocks_1_ref_spec __H _b__H _sblocks _b_sblocks _nblocks.
proof.
admit.
qed.

lemma __SHA512_store_ref_array_proof _out _b_out _h _b_H :
  __SHA512_store_ref_array_spec _out _b_out _h _b_H.
proof.
admit.
qed.

(* ---- slhdsa/avx2/sct/common/hash/sha512/sha512_absorb/sha512_absorb.jinc (namespace sha512_hmac_inner) ---- *)

lemma sha512_hmac_inner__compress_proof __H _b__H _w _b_W :
  sha512_hmac_inner__compress_spec __H _b__H _w _b_W.
proof.
admit.
qed.

lemma sha512_hmac_inner__absorb_pointer_proof _hp _b_Hp _w _b_W _idx_W _in_ptr _in_len :
  sha512_hmac_inner__absorb_pointer_spec _hp _b_Hp _w _b_W _idx_W _in_ptr _in_len.
proof.
admit.
qed.

lemma sha512_hmac_inner__absorb_fixed_proof _hp _b_Hp _w _b_W _idx_W _prefix _b_prefix :
  sha512_hmac_inner__absorb_fixed_spec _hp _b_Hp _w _b_W _idx_W _prefix _b_prefix.
proof.
admit.
qed.

lemma sha512_hmac_inner__finish_proof _hp _b_Hp _w _b_W _idx_W _bits :
  sha512_hmac_inner__finish_spec _hp _b_Hp _w _b_W _idx_W _bits.
proof.
admit.
qed.

lemma sha512_hmac_inner__sha512_absorb_proof _out _b_out _prefix _b_prefix _ctx_ptr _ctx_len _msg_ptr _msg_len :
  sha512_hmac_inner__sha512_absorb_spec _out _b_out _prefix _b_prefix _ctx_ptr _ctx_len _msg_ptr _msg_len.
proof.
admit.
qed.

(* ---- slhdsa/avx2/sct/common/hash/sha512/sha512_array/sha512_array.jinc (namespace sha512_hmac_outer) ---- *)

lemma sha512_hmac_outer____SHA512_lastblocks_ref_array_proof _in _b_in _inlen _offset _bits :
  sha512_hmac_outer____SHA512_lastblocks_ref_array_spec _in _b_in _inlen _offset _bits.
proof.
admit.
qed.

lemma sha512_hmac_outer__sha512_proof _out _b_out _in _b_in :
  sha512_hmac_outer__sha512_spec _out _b_out _in _b_in.
proof.
admit.
qed.

(* ---- slhdsa/avx2/sct/common/hash/sha512/sha512_absorb/sha512_absorb.jinc (namespace sha512_mgf1_msg) ---- *)

lemma sha512_mgf1_msg__compress_proof __H _b__H _w _b_W :
  sha512_mgf1_msg__compress_spec __H _b__H _w _b_W.
proof.
admit.
qed.

lemma sha512_mgf1_msg__absorb_pointer_proof _hp _b_Hp _w _b_W _idx_W _in_ptr _in_len :
  sha512_mgf1_msg__absorb_pointer_spec _hp _b_Hp _w _b_W _idx_W _in_ptr _in_len.
proof.
admit.
qed.

lemma sha512_mgf1_msg__absorb_fixed_proof _hp _b_Hp _w _b_W _idx_W _prefix _b_prefix :
  sha512_mgf1_msg__absorb_fixed_spec _hp _b_Hp _w _b_W _idx_W _prefix _b_prefix.
proof.
admit.
qed.

lemma sha512_mgf1_msg__finish_proof _hp _b_Hp _w _b_W _idx_W _bits :
  sha512_mgf1_msg__finish_spec _hp _b_Hp _w _b_W _idx_W _bits.
proof.
admit.
qed.

lemma sha512_mgf1_msg__sha512_absorb_proof _out _b_out _prefix _b_prefix _ctx_ptr _ctx_len _msg_ptr _msg_len :
  sha512_mgf1_msg__sha512_absorb_spec _out _b_out _prefix _b_prefix _ctx_ptr _ctx_len _msg_ptr _msg_len.
proof.
admit.
qed.

(* ---- slhdsa/avx2/sct/common/hash/sha512/sha512_array/sha512_array.jinc (namespace sha512_mgf1_seed) ---- *)

lemma sha512_mgf1_seed____SHA512_lastblocks_ref_array_proof _in _b_in _inlen _offset _bits :
  sha512_mgf1_seed____SHA512_lastblocks_ref_array_spec _in _b_in _inlen _offset _bits.
proof.
admit.
qed.

lemma sha512_mgf1_seed__sha512_proof _out _b_out _in _b_in :
  sha512_mgf1_seed__sha512_spec _out _b_out _in _b_in.
proof.
admit.
qed.

(* ---- slhdsa/avx2/sct/common/hash/sha512/sha512_array/sha512_array.jinc (namespace sha512_tl_2n) ---- *)

lemma sha512_tl_2n___SHA512_blocks_0_ref_array_proof __H _b__H _in _b_in :
  sha512_tl_2n___SHA512_blocks_0_ref_array_spec __H _b__H _in _b_in.
proof.
admit.
qed.

lemma sha512_tl_2n____SHA512_lastblocks_ref_array_proof _in _b_in _inlen _offset _bits :
  sha512_tl_2n____SHA512_lastblocks_ref_array_spec _in _b_in _inlen _offset _bits.
proof.
admit.
qed.

(* ---- slhdsa/avx2/sct/common/hash/sha512/sha512_cache/sha512_cache_hash.jinc (namespace sha512_tl_2n) ---- *)

lemma sha512_tl_2n__sha512_cached_proof _out _b_out _in _b_in _hc _b_Hc :
  sha512_tl_2n__sha512_cached_spec _out _b_out _in _b_in _hc _b_Hc.
proof.
admit.
qed.

(* ---- slhdsa/avx2/sct/common/hash/sha512/sha512_array/sha512_array.jinc (namespace sha512_compress_wots) ---- *)

lemma sha512_compress_wots___SHA512_blocks_0_ref_array_proof __H _b__H _in _b_in :
  sha512_compress_wots___SHA512_blocks_0_ref_array_spec __H _b__H _in _b_in.
proof.
admit.
qed.

lemma sha512_compress_wots____SHA512_lastblocks_ref_array_proof _in _b_in _inlen _offset _bits :
  sha512_compress_wots____SHA512_lastblocks_ref_array_spec _in _b_in _inlen _offset _bits.
proof.
admit.
qed.

(* ---- slhdsa/avx2/sct/common/hash/sha512/sha512_cache/sha512_cache_hash.jinc (namespace sha512_compress_wots) ---- *)

lemma sha512_compress_wots__sha512_cached_proof _out _b_out _in _b_in _hc _b_Hc :
  sha512_compress_wots__sha512_cached_spec _out _b_out _in _b_in _hc _b_Hc.
proof.
admit.
qed.

(* ---- slhdsa/avx2/sct/common/hash/sha512/sha512_array/sha512_array.jinc (namespace sha512_compress_fors) ---- *)

lemma sha512_compress_fors___SHA512_blocks_0_ref_array_proof __H _b__H _in _b_in :
  sha512_compress_fors___SHA512_blocks_0_ref_array_spec __H _b__H _in _b_in.
proof.
admit.
qed.

lemma sha512_compress_fors____SHA512_lastblocks_ref_array_proof _in _b_in _inlen _offset _bits :
  sha512_compress_fors____SHA512_lastblocks_ref_array_spec _in _b_in _inlen _offset _bits.
proof.
admit.
qed.

(* ---- slhdsa/avx2/sct/common/hash/sha512/sha512_cache/sha512_cache_hash.jinc (namespace sha512_compress_fors) ---- *)

lemma sha512_compress_fors__sha512_cached_proof _out _b_out _in _b_in _hc _b_Hc :
  sha512_compress_fors__sha512_cached_spec _out _b_out _in _b_in _hc _b_Hc.
proof.
admit.
qed.

(* ---- slhdsa/avx2/sct/common/hash/sha512/sha512_parallel/sha512_parallel.jinc (namespace sha512_parallel) ---- *)

lemma sha512_parallel__rotate_proof _w _i :
  sha512_parallel__rotate_spec _w _i.
proof.
admit.
qed.

lemma sha512_parallel__choice_proof _x _y _z :
  sha512_parallel__choice_spec _x _y _z.
proof.
admit.
qed.

lemma sha512_parallel__majority_proof _x _y _z :
  sha512_parallel__majority_spec _x _y _z.
proof.
admit.
qed.

lemma sha512_parallel__sigma0_proof _w :
  sha512_parallel__sigma0_spec _w.
proof.
admit.
qed.

lemma sha512_parallel__sigma1_proof _w :
  sha512_parallel__sigma1_spec _w.
proof.
admit.
qed.

lemma sha512_parallel__Sigma0_proof _w :
  sha512_parallel__Sigma0_spec _w.
proof.
admit.
qed.

lemma sha512_parallel__Sigma1_proof _w :
  sha512_parallel__Sigma1_spec _w.
proof.
admit.
qed.

lemma sha512_parallel__compute_word_proof _schedule _b_schedule _word_idx :
  sha512_parallel__compute_word_spec _schedule _b_schedule _word_idx.
proof.
admit.
qed.

lemma sha512_parallel__complete_schedule_proof _schedule _b_schedule :
  sha512_parallel__complete_schedule_spec _schedule _b_schedule.
proof.
admit.
qed.

lemma sha512_parallel__round_proof _state _b_state _schedule _b_schedule _round_nr :
  sha512_parallel__round_spec _state _b_state _schedule _b_schedule _round_nr.
proof.
admit.
qed.

lemma sha512_parallel__compress_proof _state _b_state _schedule _b_schedule :
  sha512_parallel__compress_spec _state _b_state _schedule _b_schedule.
proof.
admit.
qed.

lemma sha512_parallel__unpack_state_proof _state _b_state _out0 _b_out0 _out1 _b_out1 _out2 _b_out2 _out3 _b_out3 :
  sha512_parallel__unpack_state_spec _state _b_state _out0 _b_out0 _out1 _b_out1 _out2 _b_out2 _out3 _b_out3.
proof.
admit.
qed.

lemma sha512_parallel__init_cache_proof _state _b_state _schedule _b_schedule _sch_idx _bits _state_cache _b_state_cache :
  sha512_parallel__init_cache_spec _state _b_state _schedule _b_schedule _sch_idx _bits _state_cache _b_state_cache.
proof.
admit.
qed.

lemma sha512_parallel__finalise_proof _state _b_state _schedule _b_schedule _sch_idx _bits _out0 _b_out0 _out1 _b_out1 _out2 _b_out2 _out3 _b_out3 :
  sha512_parallel__finalise_spec _state _b_state _schedule _b_schedule _sch_idx _bits _out0 _b_out0 _out1 _b_out1 _out2 _b_out2 _out3 _b_out3.
proof.
admit.
qed.

(* ---- slhdsa/avx2/sct/common/hash/sha512/sha512_parallel/sha512_parallel_absorb_fixed.jinc (namespace sha512_parallel_adrsc) ---- *)

lemma sha512_parallel_adrsc__pack_word_proof _vector _in_byte_idx _in0 _b_in0 _in1 _b_in1 _in2 _b_in2 _in3 _b_in3 :
  sha512_parallel_adrsc__pack_word_spec _vector _in_byte_idx _in0 _b_in0 _in1 _b_in1 _in2 _b_in2 _in3 _b_in3.
proof.
admit.
qed.

lemma sha512_parallel_adrsc__pack_byte_proof _vector _in_byte_idx _vec_idx _in0 _b_in0 _in1 _b_in1 _in2 _b_in2 _in3 _b_in3 :
  sha512_parallel_adrsc__pack_byte_spec _vector _in_byte_idx _vec_idx _in0 _b_in0 _in1 _b_in1 _in2 _b_in2 _in3 _b_in3.
proof.
admit.
qed.

lemma sha512_parallel_adrsc__absorb_fixed_proof _state _b_state _schedule _b_schedule _sch_idx _bits _in0 _b_in0 _in1 _b_in1 _in2 _b_in2 _in3 _b_in3 :
  sha512_parallel_adrsc__absorb_fixed_spec _state _b_state _schedule _b_schedule _sch_idx _bits _in0 _b_in0 _in1 _b_in1 _in2 _b_in2 _in3 _b_in3.
proof.
admit.
qed.

(* ---- slhdsa/avx2/sct/common/hash/sha512/sha512_parallel/sha512_parallel_absorb_fixed.jinc (namespace sha512_parallel_n) ---- *)

lemma sha512_parallel_n__pack_word_proof _vector _in_byte_idx _in0 _b_in0 _in1 _b_in1 _in2 _b_in2 _in3 _b_in3 :
  sha512_parallel_n__pack_word_spec _vector _in_byte_idx _in0 _b_in0 _in1 _b_in1 _in2 _b_in2 _in3 _b_in3.
proof.
admit.
qed.

lemma sha512_parallel_n__pack_byte_proof _vector _in_byte_idx _vec_idx _in0 _b_in0 _in1 _b_in1 _in2 _b_in2 _in3 _b_in3 :
  sha512_parallel_n__pack_byte_spec _vector _in_byte_idx _vec_idx _in0 _b_in0 _in1 _b_in1 _in2 _b_in2 _in3 _b_in3.
proof.
admit.
qed.

lemma sha512_parallel_n__absorb_fixed_proof _state _b_state _schedule _b_schedule _sch_idx _bits _in0 _b_in0 _in1 _b_in1 _in2 _b_in2 _in3 _b_in3 :
  sha512_parallel_n__absorb_fixed_spec _state _b_state _schedule _b_schedule _sch_idx _bits _in0 _b_in0 _in1 _b_in1 _in2 _b_in2 _in3 _b_in3.
proof.
admit.
qed.

(* ---- slhdsa/avx2/sct/common/hash/sha512/sha512_parallel/sha512_parallel_absorb_fixed.jinc (namespace sha512_parallel_tlen) ---- *)

lemma sha512_parallel_tlen__pack_word_proof _vector _in_byte_idx _in0 _b_in0 _in1 _b_in1 _in2 _b_in2 _in3 _b_in3 :
  sha512_parallel_tlen__pack_word_spec _vector _in_byte_idx _in0 _b_in0 _in1 _b_in1 _in2 _b_in2 _in3 _b_in3.
proof.
admit.
qed.

lemma sha512_parallel_tlen__pack_byte_proof _vector _in_byte_idx _vec_idx _in0 _b_in0 _in1 _b_in1 _in2 _b_in2 _in3 _b_in3 :
  sha512_parallel_tlen__pack_byte_spec _vector _in_byte_idx _vec_idx _in0 _b_in0 _in1 _b_in1 _in2 _b_in2 _in3 _b_in3.
proof.
admit.
qed.

lemma sha512_parallel_tlen__absorb_fixed_proof _state _b_state _schedule _b_schedule _sch_idx _bits _in0 _b_in0 _in1 _b_in1 _in2 _b_in2 _in3 _b_in3 :
  sha512_parallel_tlen__absorb_fixed_spec _state _b_state _schedule _b_schedule _sch_idx _bits _in0 _b_in0 _in1 _b_in1 _in2 _b_in2 _in3 _b_in3.
proof.
admit.
qed.

(* ---- slhdsa/avx2/sct/common/adrs/adrs.jinc ---- *)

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

lemma __adrs_compress_proof _out _b_out _adrs _b_adrs :
  __adrs_compress_spec _out _b_out _adrs _b_adrs.
proof.
admit.
qed.

lemma __adrsc_set_tree_index_proof _adrsc _b_adrsc _treeindex :
  __adrsc_set_tree_index_spec _adrsc _b_adrsc _treeindex.
proof.
admit.
qed.

(* ---- slhdsa/avx2/sct/common/stdlib/memcpy/memcpy.jinc ---- *)

lemma __copy_nbytes_proof _out _b_out _in _b_in :
  __copy_nbytes_spec _out _b_out _in _b_in.
proof.
admit.
qed.

(* ---- slhdsa/avx2/sct/common/hash/hash_sha512.jinc ---- *)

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

lemma pRF_proof _out _b_out _skseed _b_skseed _adrs _b_adrs _h_cache _b_h_cache :
  pRF_spec _out _b_out _skseed _b_skseed _adrs _b_adrs _h_cache _b_h_cache.
proof.
admit.
qed.

lemma __PRF_proof _out _b_out _skseed _b_skseed _adrs _b_adrs _h_cache _b_h_cache :
  __PRF_spec _out _b_out _skseed _b_skseed _adrs _b_adrs _h_cache _b_h_cache.
proof.
admit.
qed.

lemma f_proof _out _b_out _adrs _b_adrs _h_cache _b_h_cache :
  f_spec _out _b_out _adrs _b_adrs _h_cache _b_h_cache.
proof.
admit.
qed.

lemma __F_proof _out _b_out _adrs _b_adrs _h_cache _b_h_cache :
  __F_spec _out _b_out _adrs _b_adrs _h_cache _b_h_cache.
proof.
admit.
qed.

lemma h_proof _out _b_out _adrs _b_adrs _in1 _b_in1 _in2 _b_in2 _h_cache _b_h_cache :
  h_spec _out _b_out _adrs _b_adrs _in1 _b_in1 _in2 _b_in2 _h_cache _b_h_cache.
proof.
admit.
qed.

lemma __H_proof _out _b_out _adrs _b_adrs _in1 _b_in1 _in2 _b_in2 _h_cache _b_h_cache :
  __H_spec _out _b_out _adrs _b_adrs _in1 _b_in1 _in2 _b_in2 _h_cache _b_h_cache.
proof.
admit.
qed.

lemma t_len_proof _out _b_out _adrs _b_adrs _chains _b_chains _h_cache _b_h_cache :
  t_len_spec _out _b_out _adrs _b_adrs _chains _b_chains _h_cache _b_h_cache.
proof.
admit.
qed.

lemma __T_len_proof _out _b_out _adrs _b_adrs _chains _b_chains _h_cache _b_h_cache :
  __T_len_spec _out _b_out _adrs _b_adrs _chains _b_chains _h_cache _b_h_cache.
proof.
admit.
qed.

lemma t_k_proof _out _b_out _adrs _b_adrs _roots _b_roots _h_cache _b_h_cache :
  t_k_spec _out _b_out _adrs _b_adrs _roots _b_roots _h_cache _b_h_cache.
proof.
admit.
qed.

lemma __T_k_proof _out _b_out _adrs _b_adrs _roots _b_roots _h_cache _b_h_cache :
  __T_k_spec _out _b_out _adrs _b_adrs _roots _b_roots _h_cache _b_h_cache.
proof.
admit.
qed.

lemma __H_state_cache_proof _h_cache _b_h_cache _sha2_state_caches _b_sha2_state_caches :
  __H_state_cache_spec _h_cache _b_h_cache _sha2_state_caches _b_sha2_state_caches.
proof.
admit.
qed.

lemma h_adrs_proof _state _b_state _schedule _b_schedule _sch_idx _bits _h_cache _b_h_cache _adrs _b_adrs _tree_index :
  h_adrs_spec _state _b_state _schedule _b_schedule _sch_idx _bits _h_cache _b_h_cache _adrs _b_adrs _tree_index.
proof.
admit.
qed.

lemma __H_adrs_proof _state _b_state _schedule _b_schedule _sch_idx _bits _h_cache _b_h_cache _adrs _b_adrs _tree_index :
  __H_adrs_spec _state _b_state _schedule _b_schedule _sch_idx _bits _h_cache _b_h_cache _adrs _b_adrs _tree_index.
proof.
admit.
qed.

lemma h_children_proof _state _b_state _schedule _b_schedule _sch_idx _bits _children _b_children :
  h_children_spec _state _b_state _schedule _b_schedule _sch_idx _bits _children _b_children.
proof.
admit.
qed.

lemma __H_children_proof _state _b_state _schedule _b_schedule _sch_idx _bits _children _b_children :
  __H_children_spec _state _b_state _schedule _b_schedule _sch_idx _bits _children _b_children.
proof.
admit.
qed.

lemma h_digests_proof _state _b_state _schedule _b_schedule _sch_idx _bits _nodes _b_nodes :
  h_digests_spec _state _b_state _schedule _b_schedule _sch_idx _bits _nodes _b_nodes.
proof.
admit.
qed.

lemma __H_digests_proof _state _b_state _schedule _b_schedule _sch_idx _bits _nodes _b_nodes :
  __H_digests_spec _state _b_state _schedule _b_schedule _sch_idx _bits _nodes _b_nodes.
proof.
admit.
qed.

lemma h_lanes_proof _nodes _b_nodes _children _b_children _adrscs _b_adrscs _sha2_state_caches _b_sha2_state_caches :
  h_lanes_spec _nodes _b_nodes _children _b_children _adrscs _b_adrscs _sha2_state_caches _b_sha2_state_caches.
proof.
admit.
qed.

lemma __H_lanes_proof _nodes _b_nodes _children _b_children _adrscs _b_adrscs _sha2_state_caches _b_sha2_state_caches :
  __H_lanes_spec _nodes _b_nodes _children _b_children _adrscs _b_adrscs _sha2_state_caches _b_sha2_state_caches.
proof.
admit.
qed.

lemma t_len_x8_proof _out _b_out _in _b_in _adrscs _b_adrscs _sha2_state_caches _b_sha2_state_caches :
  t_len_x8_spec _out _b_out _in _b_in _adrscs _b_adrscs _sha2_state_caches _b_sha2_state_caches.
proof.
admit.
qed.

lemma __T_len_x8_proof _out _b_out _in _b_in _adrscs _b_adrscs _sha2_state_caches _b_sha2_state_caches :
  __T_len_x8_spec _out _b_out _in _b_in _adrscs _b_adrscs _sha2_state_caches _b_sha2_state_caches.
proof.
admit.
qed.

(* ---- slhdsa/avx2/sct/common/hash/sha256/sha256_array/sha256_array.jinc (namespace sha256_firstblock) ---- *)

lemma sha256_firstblock___blocks_0_ref_array_proof __H _b__H _in _b_in :
  sha256_firstblock___blocks_0_ref_array_spec __H _b__H _in _b_in.
proof.
admit.
qed.

(* ---- slhdsa/avx2/sct/common/hash/sha256/sha256_cache/sha256_cache_init.jinc (namespace sha256_firstblock) ---- *)

lemma sha256_firstblock__sha256_initH_cache_proof _hc _b_Hc _pkseed _b_pkseed :
  sha256_firstblock__sha256_initH_cache_spec _hc _b_Hc _pkseed _b_pkseed.
proof.
admit.
qed.

(* ---- slhdsa/avx2/sct/common/hash/sha512/sha512_array/sha512_array.jinc (namespace sha512_firstblock) ---- *)

lemma sha512_firstblock___SHA512_blocks_0_ref_array_proof __H _b__H _in _b_in :
  sha512_firstblock___SHA512_blocks_0_ref_array_spec __H _b__H _in _b_in.
proof.
admit.
qed.

(* ---- slhdsa/avx2/sct/common/hash/sha512/sha512_cache/sha512_cache_init.jinc (namespace sha512_firstblock) ---- *)

lemma sha512_firstblock__sha512_initH_cache_proof _hc _b_Hc _pkseed _b_pkseed :
  sha512_firstblock__sha512_initH_cache_spec _hc _b_Hc _pkseed _b_pkseed.
proof.
admit.
qed.

(* ---- slhdsa/avx2/sct/common/hash/sha512/sha512_cache/sha512_cache.jinc ---- *)

lemma init_cache_proof _hc _b_Hc _pkseed _b_pkseed :
  init_cache_spec _hc _b_Hc _pkseed _b_pkseed.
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

(* ---- slhdsa/avx2/sct/common/wots/wots_sha2.jinc ---- *)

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

lemma __sha256_x8_state_cache_proof _state_cache _b_state_cache _h_cache _b_h_cache :
  __sha256_x8_state_cache_spec _state_cache _b_state_cache _h_cache _b_h_cache.
proof.
admit.
qed.

lemma __adrsc_x8_proof _adrscs _b_adrscs _adrs _b_adrs :
  __adrsc_x8_spec _adrscs _b_adrscs _adrs _b_adrs.
proof.
admit.
qed.

lemma __adrsc_x8_set_chain_addr_proof _adrscs _b_adrscs _batch :
  __adrsc_x8_set_chain_addr_spec _adrscs _b_adrscs _batch.
proof.
admit.
qed.

lemma __adrsc_x8_set_hash_addr_proof _adrscs _b_adrscs _hashaddr :
  __adrsc_x8_set_hash_addr_spec _adrscs _b_adrscs _hashaddr.
proof.
admit.
qed.

lemma __adrsc_x8_set_keypair_addr_proof _adrscs _b_adrscs _first :
  __adrsc_x8_set_keypair_addr_spec _adrscs _b_adrscs _first.
proof.
admit.
qed.

lemma __adrsc_x8_set_same_chain_addr_proof _adrscs _b_adrscs _chain :
  __adrsc_x8_set_same_chain_addr_spec _adrscs _b_adrscs _chain.
proof.
admit.
qed.

lemma __adrsc_x8_set_tree_index_proof _adrscs _b_adrscs _first :
  __adrsc_x8_set_tree_index_spec _adrscs _b_adrscs _first.
proof.
admit.
qed.

lemma __F_x8_proof _out _b_out _in _b_in _adrscs _b_adrscs _state_cache _b_state_cache :
  __F_x8_spec _out _b_out _in _b_in _adrscs _b_adrscs _state_cache _b_state_cache.
proof.
admit.
qed.

lemma f_x8_proof _out _b_out _in _b_in _adrscs _b_adrscs _state_cache _b_state_cache :
  f_x8_spec _out _b_out _in _b_in _adrscs _b_adrscs _state_cache _b_state_cache.
proof.
admit.
qed.

lemma f_x8_io_proof _io _b_io _adrscs _b_adrscs _state_cache _b_state_cache :
  f_x8_io_spec _io _b_io _adrscs _b_adrscs _state_cache _b_state_cache.
proof.
admit.
qed.

lemma wots_chains_x8_proof _chains _b_chains _adrs _b_adrs _h_cache _b_h_cache :
  wots_chains_x8_spec _chains _b_chains _adrs _b_adrs _h_cache _b_h_cache.
proof.
admit.
qed.

lemma __wots_chains_x8_proof _chains _b_chains _adrs _b_adrs _h_cache _b_h_cache :
  __wots_chains_x8_spec _chains _b_chains _adrs _b_adrs _h_cache _b_h_cache.
proof.
admit.
qed.

lemma wots_chains_refill_x8_proof _chains _b_chains _start _b_start _stop _b_stop _adrs _b_adrs _h_cache _b_h_cache :
  wots_chains_refill_x8_spec _chains _b_chains _start _b_start _stop _b_stop _adrs _b_adrs _h_cache _b_h_cache.
proof.
admit.
qed.

lemma __wots_chains_refill_x8_proof _chains _b_chains _start _b_start _stop _b_stop _adrs _b_adrs _h_cache _b_h_cache :
  __wots_chains_refill_x8_spec _chains _b_chains _start _b_start _stop _b_stop _adrs _b_adrs _h_cache _b_h_cache.
proof.
admit.
qed.

lemma wots_sk_x8_proof _chains _b_chains _skseed _b_skseed _skadrs _b_skadrs _h_cache _b_h_cache :
  wots_sk_x8_spec _chains _b_chains _skseed _b_skseed _skadrs _b_skadrs _h_cache _b_h_cache.
proof.
admit.
qed.

lemma __wots_sk_x8_proof _chains _b_chains _skseed _b_skseed _skadrs _b_skadrs _h_cache _b_h_cache :
  __wots_sk_x8_spec _chains _b_chains _skseed _b_skseed _skadrs _b_skadrs _h_cache _b_h_cache.
proof.
admit.
qed.

lemma wots_leaves_x8_proof _leaves _b_leaves _skseed _b_skseed _adrs _b_adrs _idx _h_cache _b_h_cache :
  wots_leaves_x8_spec _leaves _b_leaves _skseed _b_skseed _adrs _b_adrs _idx _h_cache _b_h_cache.
proof.
admit.
qed.

lemma __wots_leaves_x8_proof _leaves _b_leaves _skseed _b_skseed _adrs _b_adrs _idx _h_cache _b_h_cache :
  __wots_leaves_x8_spec _leaves _b_leaves _skseed _b_skseed _adrs _b_adrs _idx _h_cache _b_h_cache.
proof.
admit.
qed.

lemma wots_pkgen_proof _pk _b_pk _skseed _b_skseed _adrs _b_adrs _cache_single _b_cache_single :
  wots_pkgen_spec _pk _b_pk _skseed _b_skseed _adrs _b_adrs _cache_single _b_cache_single.
proof.
admit.
qed.

lemma __wots_pkgen_proof _pk _b_pk _skseed _b_skseed _adrs _b_adrs _cache_single _b_cache_single :
  __wots_pkgen_spec _pk _b_pk _skseed _b_skseed _adrs _b_adrs _cache_single _b_cache_single.
proof.
admit.
qed.

lemma wots_sign_proof _sig_wots _b_sig_wots _m _b_m _skseed _b_skseed _adrs _b_adrs _cache_single _b_cache_single :
  wots_sign_spec _sig_wots _b_sig_wots _m _b_m _skseed _b_skseed _adrs _b_adrs _cache_single _b_cache_single.
proof.
admit.
qed.

lemma __wots_sign_proof _sig_wots _b_sig_wots _m _b_m _skseed _b_skseed _adrs _b_adrs _cache_single _b_cache_single :
  __wots_sign_spec _sig_wots _b_sig_wots _m _b_m _skseed _b_skseed _adrs _b_adrs _cache_single _b_cache_single.
proof.
admit.
qed.

lemma wots_pkfromsig_proof _pk_wots _b_pk_wots _sig_wots _b_sig_wots _m _b_m _adrs _b_adrs _cache_single _b_cache_single :
  wots_pkfromsig_spec _pk_wots _b_pk_wots _sig_wots _b_sig_wots _m _b_m _adrs _b_adrs _cache_single _b_cache_single.
proof.
admit.
qed.

lemma __wots_pkfromsig_proof _pk_wots _b_pk_wots _sig_wots _b_sig_wots _m _b_m _adrs _b_adrs _cache_single _b_cache_single :
  __wots_pkfromsig_spec _pk_wots _b_pk_wots _sig_wots _b_sig_wots _m _b_m _adrs _b_adrs _cache_single _b_cache_single.
proof.
admit.
qed.

(* ---- slhdsa/avx2/sct/common/xmss/xmss_sha2.jinc ---- *)

lemma __tree_label_proof _i _z :
  __tree_label_spec _i _z.
proof.
admit.
qed.

lemma xmss_node_proof _path_root _b_path_root _skseed _b_skseed _i _z _idx _adrs _b_adrs _sha2_state_caches _b_sha2_state_caches :
  xmss_node_spec _path_root _b_path_root _skseed _b_skseed _i _z _idx _adrs _b_adrs _sha2_state_caches _b_sha2_state_caches.
proof.
admit.
qed.

lemma __xmss_node_proof _nodes _b_nodes _skseed _b_skseed _i _z _idx _adrs _b_adrs _sha2_state_caches _b_sha2_state_caches :
  __xmss_node_spec _nodes _b_nodes _skseed _b_skseed _i _z _idx _adrs _b_adrs _sha2_state_caches _b_sha2_state_caches.
proof.
admit.
qed.

lemma xmss_sign_proof _sig_xmss _b_sig_xmss _root _b_root _m _b_m _skseed _b_skseed _idx _adrs _b_adrs _sha2_state_caches _b_sha2_state_caches :
  xmss_sign_spec _sig_xmss _b_sig_xmss _root _b_root _m _b_m _skseed _b_skseed _idx _adrs _b_adrs _sha2_state_caches _b_sha2_state_caches.
proof.
admit.
qed.

lemma __xmss_sign_proof _sig_xmss _b_sig_xmss _root _b_root _m _b_m _skseed _b_skseed _idx _adrs _b_adrs _sha2_state_caches _b_sha2_state_caches :
  __xmss_sign_spec _sig_xmss _b_sig_xmss _root _b_root _m _b_m _skseed _b_skseed _idx _adrs _b_adrs _sha2_state_caches _b_sha2_state_caches.
proof.
admit.
qed.

lemma xmss_pkfromsig_proof _pk_xmss _b_pk_xmss _idx _sig_xmss _b_sig_xmss _m _b_m _adrs _b_adrs _sha2_state_caches _b_sha2_state_caches :
  xmss_pkfromsig_spec _pk_xmss _b_pk_xmss _idx _sig_xmss _b_sig_xmss _m _b_m _adrs _b_adrs _sha2_state_caches _b_sha2_state_caches.
proof.
admit.
qed.

lemma __xmss_pkfromsig_proof _pk_xmss _b_pk_xmss _idx _sig_xmss _b_sig_xmss _m _b_m _adrs _b_adrs _sha2_state_caches _b_sha2_state_caches :
  __xmss_pkfromsig_spec _pk_xmss _b_pk_xmss _idx _sig_xmss _b_sig_xmss _m _b_m _adrs _b_adrs _sha2_state_caches _b_sha2_state_caches.
proof.
admit.
qed.

(* ---- slhdsa/avx2/sct/common/ht/ht_sha2.jinc ---- *)

lemma __ht_update_idx_proof _idx_leaf _idx_tree _b_idx_tree :
  __ht_update_idx_spec _idx_leaf _idx_tree _b_idx_tree.
proof.
admit.
qed.

lemma ht_sign_proof _sig_ht _b_sig_ht _pk_fors _b_pk_fors _skseed _b_skseed _tree _b_tree _leaf _sha2_state_caches _b_sha2_state_caches :
  ht_sign_spec _sig_ht _b_sig_ht _pk_fors _b_pk_fors _skseed _b_skseed _tree _b_tree _leaf _sha2_state_caches _b_sha2_state_caches.
proof.
admit.
qed.

lemma __ht_sign_proof _sig_ht _b_sig_ht _pk_fors _b_pk_fors _skseed _b_skseed _tree _b_tree _leaf _sha2_state_caches _b_sha2_state_caches :
  __ht_sign_spec _sig_ht _b_sig_ht _pk_fors _b_pk_fors _skseed _b_skseed _tree _b_tree _leaf _sha2_state_caches _b_sha2_state_caches.
proof.
admit.
qed.

lemma ht_verify_proof _pk_fors _b_pk_fors _sig_ht _b_sig_ht _tree _b_tree _leaf _pkroot _b_pkroot _sha2_state_caches _b_sha2_state_caches :
  ht_verify_spec _pk_fors _b_pk_fors _sig_ht _b_sig_ht _tree _b_tree _leaf _pkroot _b_pkroot _sha2_state_caches _b_sha2_state_caches.
proof.
admit.
qed.

lemma __ht_verify_proof _pk_fors _b_pk_fors _sig_ht _b_sig_ht _tree _b_tree _leaf _pkroot _b_pkroot _sha2_state_caches _b_sha2_state_caches :
  __ht_verify_spec _pk_fors _b_pk_fors _sig_ht _b_sig_ht _tree _b_tree _leaf _pkroot _b_pkroot _sha2_state_caches _b_sha2_state_caches.
proof.
admit.
qed.

(* ---- slhdsa/avx2/sct/common/misc/baseb.jinc (namespace baseb_fors) ---- *)

lemma baseb_fors____base_b_proof _baseb _b_baseb _input _b_input :
  baseb_fors____base_b_spec _baseb _b_baseb _input _b_input.
proof.
admit.
qed.

(* ---- slhdsa/avx2/sct/common/fors/fors_sha2.jinc ---- *)

lemma __forest_label_proof _i _z :
  __forest_label_spec _i _z.
proof.
admit.
qed.

lemma fors_skgen_proof _sk _b_sk _skseed _b_skseed _adrs _b_adrs _idx _sha2_state_caches _b_sha2_state_caches :
  fors_skgen_spec _sk _b_sk _skseed _b_skseed _adrs _b_adrs _idx _sha2_state_caches _b_sha2_state_caches.
proof.
admit.
qed.

lemma __fors_skgen_proof _sk _b_sk _skseed _b_skseed _adrs _b_adrs _idx _sha2_state_caches _b_sha2_state_caches :
  __fors_skgen_spec _sk _b_sk _skseed _b_skseed _adrs _b_adrs _idx _sha2_state_caches _b_sha2_state_caches.
proof.
admit.
qed.

lemma fors_leaves_x8_proof _leaves _b_leaves _seeds _b_seeds _adrs _b_adrs _idx _state_cache _b_state_cache :
  fors_leaves_x8_spec _leaves _b_leaves _seeds _b_seeds _adrs _b_adrs _idx _state_cache _b_state_cache.
proof.
admit.
qed.

lemma __fors_leaves_x8_proof _leaves _b_leaves _seeds _b_seeds _adrs _b_adrs _idx _state_cache _b_state_cache :
  __fors_leaves_x8_spec _leaves _b_leaves _seeds _b_seeds _adrs _b_adrs _idx _state_cache _b_state_cache.
proof.
admit.
qed.

lemma fors_node_proof _root _b_root _skseed _b_skseed _i _z _adrs _b_adrs _sha2_state_caches _b_sha2_state_caches :
  fors_node_spec _root _b_root _skseed _b_skseed _i _z _adrs _b_adrs _sha2_state_caches _b_sha2_state_caches.
proof.
admit.
qed.

lemma __fors_node_proof _root _b_root _skseed _b_skseed _i _z _adrs _b_adrs _sha2_state_caches _b_sha2_state_caches :
  __fors_node_spec _root _b_root _skseed _b_skseed _i _z _adrs _b_adrs _sha2_state_caches _b_sha2_state_caches.
proof.
admit.
qed.

lemma fors_sign_proof _sig_fors _b_sig_fors _md _b_md _skseed _b_skseed _adrs _b_adrs _sha2_state_caches _b_sha2_state_caches :
  fors_sign_spec _sig_fors _b_sig_fors _md _b_md _skseed _b_skseed _adrs _b_adrs _sha2_state_caches _b_sha2_state_caches.
proof.
admit.
qed.

lemma __fors_sign_proof _sig_fors _b_sig_fors _md _b_md _skseed _b_skseed _adrs _b_adrs _sha2_state_caches _b_sha2_state_caches :
  __fors_sign_spec _sig_fors _b_sig_fors _md _b_md _skseed _b_skseed _adrs _b_adrs _sha2_state_caches _b_sha2_state_caches.
proof.
admit.
qed.

lemma fors_pkfromsig_proof _pk_fors _b_pk_fors _sig_fors _b_sig_fors _md _b_md _adrs _b_adrs _sha2_state_caches _b_sha2_state_caches :
  fors_pkfromsig_spec _pk_fors _b_pk_fors _sig_fors _b_sig_fors _md _b_md _adrs _b_adrs _sha2_state_caches _b_sha2_state_caches.
proof.
admit.
qed.

lemma __fors_pkfromsig_proof _pk_fors _b_pk_fors _sig_fors _b_sig_fors _md _b_md _adrs _b_adrs _sha2_state_caches _b_sha2_state_caches :
  __fors_pkfromsig_spec _pk_fors _b_pk_fors _sig_fors _b_sig_fors _md _b_md _adrs _b_adrs _sha2_state_caches _b_sha2_state_caches.
proof.
admit.
qed.

(* ---- slhdsa/avx2/sct/common/spx/spx_sha2.jinc ---- *)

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

(* ---- slhdsa/avx2/sct/sha2192s/slhdsa.jazz ---- *)

lemma slh_dsa_sha2192s_keygen_proof _verification_key _b_verification_key _signing_key _b_signing_key _randomness _b_randomness :
  slh_dsa_sha2192s_keygen_spec _verification_key _b_verification_key _signing_key _b_signing_key _randomness _b_randomness.
proof.
admit.
qed.

lemma slh_dsa_sha2192s_sign_proof _signature _b_signature _signing_key _b_signing_key _context _b_context _message_pointer _message_size _randomness _b_randomness :
  slh_dsa_sha2192s_sign_spec _signature _b_signature _signing_key _b_signing_key _context _b_context _message_pointer _message_size _randomness _b_randomness.
proof.
admit.
qed.

lemma slh_dsa_sha2192s_verify_proof _verification_key _b_verification_key _context _b_context _message_pointer _message_size _signature _b_signature :
  slh_dsa_sha2192s_verify_spec _verification_key _b_verification_key _context _b_context _message_pointer _message_size _signature _b_signature.
proof.
admit.
qed.
