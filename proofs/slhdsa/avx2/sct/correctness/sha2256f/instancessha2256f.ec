(* The generic proof theory of the internal functions of SLH-DSA-SHA2-256f
   (the Sha2l family), at the parameter set slh_dsa_sha2_256f and the model
   Slhdsasha2256f.M: its lemmas hold for this set. The theorems are
   restated in correctnesssha2256f.ec.

   The clone substitutes the parameters of the generic model B.R directly,
   as Slhdsasha2256fI does for SlhdsaSha2lT: substituting B by a clone of
   BaseSha2lT at Slhdsasha2256fI is refused, because the array theories
   that Slhdsasha2256fI replaces (<=) are then missing from it. *)

require import AllCore.
require import FIPS205_Params Slhdsasha2256f.
require import Array1 Array8 Array32 Array35 Array40 Array49 Array54 Array64
 Array67 Array68 Array86 Array96 Array128 Array132 Array160 Array256 Array992
 Array1120 Array1142 Array1152 Array2144 Array2166 Array2176 Array2272
 Array2304 Array11200 Array17152 Array32736 Array38624 Array49856 WArray32
 WArray54 WArray86 WArray128 WArray160 WArray256 WArray992 WArray1142
 WArray1152 WArray2144 WArray2166 WArray2176 WArray2272 WArray2304 WArray11200
 WArray17152.
require InternalT.

clone InternalT.InternalSha2lT as Internal_sha2256f with
  op B.R.p <= slh_dsa_sha2_256f,
  theory B.R.Array_adrsc_2n <= Array86,
  theory B.R.WArray_adrsc_2n <= WArray86,
  theory B.R.Array_adrsc_fors <= Array1142,
  theory B.R.WArray_adrsc_fors <= WArray1142,
  theory B.R.Array_adrsc_n <= Array54,
  theory B.R.WArray_adrsc_n <= WArray54,
  theory B.R.Array_adrsc_wots <= Array2166,
  theory B.R.WArray_adrsc_wots <= WArray2166,
  theory B.R.Array_fors_kpad_bytes <= Array1152,
  theory B.R.WArray_fors_kpad_bytes <= WArray1152,
  theory B.R.Array_fors_roots <= Array1120,
  theory B.R.Array_fors_sig <= Array11200,
  theory B.R.WArray_fors_sig <= WArray11200,
  theory B.R.Array_fors_tree_bytes <= Array32736,
  theory B.R.Array_hmac512_bytes <= Array160,
  theory B.R.WArray_hmac512_bytes <= WArray160,
  theory B.R.Array_ht_sig <= Array38624,
  theory B.R.Array_idx_leaf_len <= Array1,
  theory B.R.Array_idx_tree_len <= Array8,
  theory B.R.Array_lanes2_bytes <= Array256,
  theory B.R.WArray_lanes2_bytes <= WArray256,
  theory B.R.Array_md_len <= Array40,
  theory B.R.Array_mgf1_seed512 <= Array132,
  theory B.R.Array_seeds_bytes <= Array96,
  theory B.R.Array_sk_bytes <= Array128,
  theory B.R.WArray_sk_bytes <= WArray128,
  theory B.R.Array_spx_k <= Array35,
  theory B.R.Array_spx_len <= Array67,
  theory B.R.Array_spx_len1 <= Array64,
  theory B.R.Array_spx_m <= Array49,
  theory B.R.Array_spx_n <= Array32,
  theory B.R.WArray_spx_n <= WArray32,
  theory B.R.Array_spx_sig <= Array49856,
  theory B.R.Array_wots_lanes <= Array68,
  theory B.R.Array_wots_lanes8_bytes <= Array2304,
  theory B.R.WArray_wots_lanes8_bytes <= WArray2304,
  theory B.R.Array_wots_lanes_bytes <= Array2176,
  theory B.R.WArray_wots_lanes_bytes <= WArray2176,
  theory B.R.Array_wots_sig <= Array2144,
  theory B.R.WArray_wots_sig <= WArray2144,
  theory B.R.Array_wots_sig8 <= Array17152,
  theory B.R.WArray_wots_sig8 <= WArray17152,
  theory B.R.Array_xmss_sig <= Array2272,
  theory B.R.WArray_xmss_sig <= WArray2272,
  theory B.R.Array_xmss_stack_bytes <= Array160,
  theory B.R.WArray_xmss_stack_bytes <= WArray160,
  theory B.R.Array_xmss_tree_bytes <= Array992,
  theory B.R.WArray_xmss_tree_bytes <= WArray992,
  module B.R.M <= Slhdsasha2256f.M
proof B.R.p_family by smt().  (* p is this set's row, one of the family's *)
