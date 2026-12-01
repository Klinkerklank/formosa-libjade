(* The generic proof theory of the internal functions of SLH-DSA-SHAKE-128f
   (the Shake family), at the parameter set slh_dsa_shake_128f and the
   model Slhdsashake128f.M: its lemmas hold for this set. The theorems are
   restated in correctnessshake128f.ec.

   The clone substitutes the parameters of the generic model B.R directly,
   as Slhdsashake128fI does for SlhdsaShakeT: substituting B by a clone of
   BaseShakeT at Slhdsashake128fI is refused, because the array theories
   that Slhdsashake128fI replaces (<=) are then missing from it. *)

require import AllCore.
require import FIPS205_Params Slhdsashake128f.
require import Array1 Array8 Array16 Array25 Array32 Array33 Array34 Array35
 Array36 Array48 Array64 Array128 Array240 Array528 Array560 Array576 Array608
 Array2032 Array2240 Array3696 Array13376 Array17088 WArray16 WArray64
 WArray128 WArray528 WArray560 WArray576 WArray2240 WArray3696.
require InternalT.

clone InternalT.InternalShakeT as Internal_shake128f with
  op B.R.p <= slh_dsa_shake_128f,
  theory B.R.Array_fors_kpad_bytes <= Array576,
  theory B.R.WArray_fors_kpad_bytes <= WArray576,
  theory B.R.Array_fors_roots <= Array528,
  theory B.R.WArray_fors_roots <= WArray528,
  theory B.R.Array_fors_sig <= Array3696,
  theory B.R.WArray_fors_sig <= WArray3696,
  theory B.R.Array_fors_tree_bytes <= Array2032,
  theory B.R.Array_ht_sig <= Array13376,
  theory B.R.Array_idx_leaf_len <= Array1,
  theory B.R.Array_idx_tree_len <= Array8,
  theory B.R.Array_lanes2_bytes <= Array128,
  theory B.R.WArray_lanes2_bytes <= WArray128,
  theory B.R.Array_md_len <= Array25,
  theory B.R.Array_seeds_bytes <= Array48,
  theory B.R.Array_sk_bytes <= Array64,
  theory B.R.WArray_sk_bytes <= WArray64,
  theory B.R.Array_spx_k <= Array33,
  theory B.R.Array_spx_len <= Array35,
  theory B.R.Array_spx_len1 <= Array32,
  theory B.R.Array_spx_m <= Array34,
  theory B.R.Array_spx_n <= Array16,
  theory B.R.WArray_spx_n <= WArray16,
  theory B.R.Array_spx_sig <= Array17088,
  theory B.R.Array_wots_lanes <= Array36,
  theory B.R.Array_wots_lanes_bytes <= Array576,
  theory B.R.WArray_wots_lanes_bytes <= WArray576,
  theory B.R.Array_wots_sig <= Array560,
  theory B.R.WArray_wots_sig <= WArray560,
  theory B.R.Array_wots_sig4 <= Array2240,
  theory B.R.WArray_wots_sig4 <= WArray2240,
  theory B.R.Array_xmss_sig <= Array608,
  theory B.R.Array_xmss_tree_bytes <= Array240,
  module B.R.M <= Slhdsashake128f.M
proof B.R.p_family by smt().  (* p is this set's row, one of the family's *)
