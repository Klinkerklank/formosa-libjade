(* The generic proof theory of the internal functions of SLH-DSA-SHAKE-256s
   (the Shake family), at the parameter set slh_dsa_shake_256s and the
   model Slhdsashake256s.M: its lemmas hold for this set. The theorems are
   restated in correctnessshake256s.ec.

   The clone substitutes the parameters of the generic model B.R directly,
   as Slhdsashake256sI does for SlhdsaShakeT: substituting B by a clone of
   BaseShakeT at Slhdsashake256sI is refused, because the array theories
   that Slhdsashake256sI replaces (<=) are then missing from it. *)

require import AllCore.
require import FIPS205_Params Slhdsashake256s.
require import Array1 Array7 Array22 Array32 Array39 Array47 Array64 Array67
 Array68 Array96 Array128 Array256 Array704 Array768 Array2144 Array2176
 Array2400 Array8576 Array10560 Array16352 Array19200 Array29792 Array1048544
 WArray32 WArray128 WArray256 WArray704 WArray768 WArray2144 WArray2176
 WArray8576 WArray10560.
require InternalT.

clone InternalT.InternalShakeT as Internal_shake256s with
  op B.R.p <= slh_dsa_shake_256s,
  theory B.R.Array_fors_kpad_bytes <= Array768,
  theory B.R.WArray_fors_kpad_bytes <= WArray768,
  theory B.R.Array_fors_roots <= Array704,
  theory B.R.WArray_fors_roots <= WArray704,
  theory B.R.Array_fors_sig <= Array10560,
  theory B.R.WArray_fors_sig <= WArray10560,
  theory B.R.Array_fors_tree_bytes <= Array1048544,
  theory B.R.Array_ht_sig <= Array19200,
  theory B.R.Array_idx_leaf_len <= Array1,
  theory B.R.Array_idx_tree_len <= Array7,
  theory B.R.Array_lanes2_bytes <= Array256,
  theory B.R.WArray_lanes2_bytes <= WArray256,
  theory B.R.Array_md_len <= Array39,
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
  theory B.R.Array_wots_lanes_bytes <= Array2176,
  theory B.R.WArray_wots_lanes_bytes <= WArray2176,
  theory B.R.Array_wots_sig <= Array2144,
  theory B.R.WArray_wots_sig <= WArray2144,
  theory B.R.Array_wots_sig4 <= Array8576,
  theory B.R.WArray_wots_sig4 <= WArray8576,
  theory B.R.Array_xmss_sig <= Array2400,
  theory B.R.Array_xmss_tree_bytes <= Array16352,
  module B.R.M <= Slhdsashake256s.M
proof B.R.p_family by smt().  (* p is this set's row, one of the family's *)
