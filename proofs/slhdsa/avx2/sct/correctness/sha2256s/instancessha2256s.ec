(* The generic proof theory of the internal functions of SLH-DSA-SHA2-256s
   (the Sha2l family), at the parameter set slh_dsa_sha2_256s and the model
   Slhdsasha2256s.M: its lemmas hold for this set. The theorems are
   restated in correctnesssha2256s.ec.

   The clone substitutes the parameters of the generic model B.R directly,
   as Slhdsasha2256sI does for SlhdsaSha2lT: substituting B by a clone of
   BaseSha2lT at Slhdsasha2256sI is refused, because the array theories
   that Slhdsasha2256sI replaces (<=) are then missing from it. *)

require import AllCore.
require import FIPS205_Params Slhdsasha2256s.
require import Array1 Array7 Array22 Array32 Array39 Array47 Array54 Array64
 Array67 Array68 Array86 Array96 Array128 Array132 Array160 Array256 Array288
 Array704 Array726 Array768 Array2144 Array2166 Array2176 Array2304 Array2400
 Array10560 Array16352 Array17152 Array19200 Array29792 Array1048544 WArray32
 WArray54 WArray86 WArray128 WArray160 WArray256 WArray288 WArray726 WArray768
 WArray2144 WArray2166 WArray2176 WArray2304 WArray2400 WArray10560
 WArray16352 WArray17152.
require InternalT.

clone InternalT.InternalSha2lT as Internal_sha2256s with
  op B.R.p <= slh_dsa_sha2_256s,
  theory B.R.Array_adrsc_2n <= Array86,
  theory B.R.WArray_adrsc_2n <= WArray86,
  theory B.R.Array_adrsc_fors <= Array726,
  theory B.R.WArray_adrsc_fors <= WArray726,
  theory B.R.Array_adrsc_n <= Array54,
  theory B.R.WArray_adrsc_n <= WArray54,
  theory B.R.Array_adrsc_wots <= Array2166,
  theory B.R.WArray_adrsc_wots <= WArray2166,
  theory B.R.Array_fors_kpad_bytes <= Array768,
  theory B.R.WArray_fors_kpad_bytes <= WArray768,
  theory B.R.Array_fors_roots <= Array704,
  theory B.R.Array_fors_sig <= Array10560,
  theory B.R.WArray_fors_sig <= WArray10560,
  theory B.R.Array_fors_tree_bytes <= Array1048544,
  theory B.R.Array_hmac512_bytes <= Array160,
  theory B.R.WArray_hmac512_bytes <= WArray160,
  theory B.R.Array_ht_sig <= Array19200,
  theory B.R.Array_idx_leaf_len <= Array1,
  theory B.R.Array_idx_tree_len <= Array7,
  theory B.R.Array_lanes2_bytes <= Array256,
  theory B.R.WArray_lanes2_bytes <= WArray256,
  theory B.R.Array_md_len <= Array39,
  theory B.R.Array_mgf1_seed512 <= Array132,
  theory B.R.Array_seeds_bytes <= Array96,
  theory B.R.Array_sk_bytes <= Array128,
  theory B.R.WArray_sk_bytes <= WArray128,
  theory B.R.Array_spx_k <= Array22,
  theory B.R.Array_spx_len <= Array67,
  theory B.R.Array_spx_len1 <= Array64,
  theory B.R.Array_spx_m <= Array47,
  theory B.R.Array_spx_n <= Array32,
  theory B.R.WArray_spx_n <= WArray32,
  theory B.R.Array_spx_sig <= Array29792,
  theory B.R.Array_wots_lanes <= Array68,
  theory B.R.Array_wots_lanes8_bytes <= Array2304,
  theory B.R.WArray_wots_lanes8_bytes <= WArray2304,
  theory B.R.Array_wots_lanes_bytes <= Array2176,
  theory B.R.WArray_wots_lanes_bytes <= WArray2176,
  theory B.R.Array_wots_sig <= Array2144,
  theory B.R.WArray_wots_sig <= WArray2144,
  theory B.R.Array_wots_sig8 <= Array17152,
  theory B.R.WArray_wots_sig8 <= WArray17152,
  theory B.R.Array_xmss_sig <= Array2400,
  theory B.R.WArray_xmss_sig <= WArray2400,
  theory B.R.Array_xmss_stack_bytes <= Array288,
  theory B.R.WArray_xmss_stack_bytes <= WArray288,
  theory B.R.Array_xmss_tree_bytes <= Array16352,
  theory B.R.WArray_xmss_tree_bytes <= WArray16352,
  module B.R.M <= Slhdsasha2256s.M
proof B.R.p_family by smt().  (* p is this set's row, one of the family's *)
