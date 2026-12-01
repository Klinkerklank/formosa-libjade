(* The generic proof theory of the internal functions of SLH-DSA-SHAKE-192s
   (the Shake family), at the parameter set slh_dsa_shake_192s and the
   model Slhdsashake192s.M: its lemmas hold for this set. The theorems are
   restated in correctnessshake192s.ec.

   The clone substitutes the parameters of the generic model B.R directly,
   as Slhdsashake192sI does for SlhdsaShakeT: substituting B by a clone of
   BaseShakeT at Slhdsashake192sI is refused, because the array theories
   that Slhdsashake192sI replaces (<=) are then missing from it. *)

require import AllCore.
require import FIPS205_Params Slhdsashake192s.
require import Array2 Array7 Array17 Array24 Array30 Array39 Array48 Array51
 Array52 Array72 Array96 Array192 Array408 Array480 Array1224 Array1248
 Array1440 Array4896 Array6120 Array10080 Array16224 Array24552 Array786408
 WArray24 WArray96 WArray192 WArray408 WArray480 WArray1224 WArray1248
 WArray4896 WArray6120.
require InternalT.

clone InternalT.InternalShakeT as Internal_shake192s with
  op B.R.p <= slh_dsa_shake_192s,
  theory B.R.Array_fors_kpad_bytes <= Array480,
  theory B.R.WArray_fors_kpad_bytes <= WArray480,
  theory B.R.Array_fors_roots <= Array408,
  theory B.R.WArray_fors_roots <= WArray408,
  theory B.R.Array_fors_sig <= Array6120,
  theory B.R.WArray_fors_sig <= WArray6120,
  theory B.R.Array_fors_tree_bytes <= Array786408,
  theory B.R.Array_ht_sig <= Array10080,
  theory B.R.Array_idx_leaf_len <= Array2,
  theory B.R.Array_idx_tree_len <= Array7,
  theory B.R.Array_lanes2_bytes <= Array192,
  theory B.R.WArray_lanes2_bytes <= WArray192,
  theory B.R.Array_md_len <= Array30,
  theory B.R.Array_seeds_bytes <= Array72,
  theory B.R.Array_sk_bytes <= Array96,
  theory B.R.WArray_sk_bytes <= WArray96,
  theory B.R.Array_spx_k <= Array17,
  theory B.R.Array_spx_len <= Array51,
  theory B.R.Array_spx_len1 <= Array48,
  theory B.R.Array_spx_m <= Array39,
  theory B.R.Array_spx_n <= Array24,
  theory B.R.WArray_spx_n <= WArray24,
  theory B.R.Array_spx_sig <= Array16224,
  theory B.R.Array_wots_lanes <= Array52,
  theory B.R.Array_wots_lanes_bytes <= Array1248,
  theory B.R.WArray_wots_lanes_bytes <= WArray1248,
  theory B.R.Array_wots_sig <= Array1224,
  theory B.R.WArray_wots_sig <= WArray1224,
  theory B.R.Array_wots_sig4 <= Array4896,
  theory B.R.WArray_wots_sig4 <= WArray4896,
  theory B.R.Array_xmss_sig <= Array1440,
  theory B.R.Array_xmss_tree_bytes <= Array24552,
  module B.R.M <= Slhdsashake192s.M
proof B.R.p_family by smt().  (* p is this set's row, one of the family's *)
