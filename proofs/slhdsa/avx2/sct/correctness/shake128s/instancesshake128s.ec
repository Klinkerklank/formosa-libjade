(* The generic proof theory of the internal functions of SLH-DSA-SHAKE-128s
   (the Shake family), at the parameter set slh_dsa_shake_128s and the
   model Slhdsashake128s.M: its lemmas hold for this set. The theorems are
   restated in correctnessshake128s.ec.

   The clone substitutes the parameters of the generic model B.R directly,
   as Slhdsashake128sI does for SlhdsaShakeT: substituting B by a clone of
   BaseShakeT at Slhdsashake128sI is refused, because the array theories
   that Slhdsashake128sI replaces (<=) are then missing from it. *)

require import AllCore.
require import FIPS205_Params Slhdsashake128s.
require import Array2 Array7 Array14 Array16 Array21 Array30 Array32 Array35
 Array36 Array48 Array64 Array128 Array224 Array256 Array560 Array576 Array704
 Array2240 Array2912 Array4928 Array7856 Array16368 Array131056 WArray16
 WArray64 WArray128 WArray224 WArray256 WArray560 WArray576 WArray2240
 WArray2912.
require InternalT.

clone InternalT.InternalShakeT as Internal_shake128s with
  op B.R.p <= slh_dsa_shake_128s,
  theory B.R.Array_fors_kpad_bytes <= Array256,
  theory B.R.WArray_fors_kpad_bytes <= WArray256,
  theory B.R.Array_fors_roots <= Array224,
  theory B.R.WArray_fors_roots <= WArray224,
  theory B.R.Array_fors_sig <= Array2912,
  theory B.R.WArray_fors_sig <= WArray2912,
  theory B.R.Array_fors_tree_bytes <= Array131056,
  theory B.R.Array_ht_sig <= Array4928,
  theory B.R.Array_idx_leaf_len <= Array2,
  theory B.R.Array_idx_tree_len <= Array7,
  theory B.R.Array_lanes2_bytes <= Array128,
  theory B.R.WArray_lanes2_bytes <= WArray128,
  theory B.R.Array_md_len <= Array21,
  theory B.R.Array_seeds_bytes <= Array48,
  theory B.R.Array_sk_bytes <= Array64,
  theory B.R.WArray_sk_bytes <= WArray64,
  theory B.R.Array_spx_k <= Array14,
  theory B.R.Array_spx_len <= Array35,
  theory B.R.Array_spx_len1 <= Array32,
  theory B.R.Array_spx_m <= Array30,
  theory B.R.Array_spx_n <= Array16,
  theory B.R.WArray_spx_n <= WArray16,
  theory B.R.Array_spx_sig <= Array7856,
  theory B.R.Array_wots_lanes <= Array36,
  theory B.R.Array_wots_lanes_bytes <= Array576,
  theory B.R.WArray_wots_lanes_bytes <= WArray576,
  theory B.R.Array_wots_sig <= Array560,
  theory B.R.WArray_wots_sig <= WArray560,
  theory B.R.Array_wots_sig4 <= Array2240,
  theory B.R.WArray_wots_sig4 <= WArray2240,
  theory B.R.Array_xmss_sig <= Array704,
  theory B.R.Array_xmss_tree_bytes <= Array16368,
  module B.R.M <= Slhdsashake128s.M
proof B.R.p_family by smt().  (* p is this set's row, one of the family's *)
