(* The generic proof theory of the internal functions of SLH-DSA-SHAKE-256f
   (the Shake family), at the parameter set slh_dsa_shake_256f and the
   model Slhdsashake256f.M: its lemmas hold for this set. The theorems are
   restated in correctnessshake256f.ec.

   The clone substitutes the parameters of the generic model B.R directly,
   as Slhdsashake256fI does for SlhdsaShakeT: substituting B by a clone of
   BaseShakeT at Slhdsashake256fI is refused, because the array theories
   that Slhdsashake256fI replaces (<=) are then missing from it. *)

require import AllCore.
require import FIPS205_Params Slhdsashake256f.
require import Array1 Array8 Array32 Array35 Array40 Array49 Array64 Array67
 Array68 Array96 Array128 Array256 Array992 Array1120 Array1152 Array2144
 Array2176 Array2272 Array8576 Array11200 Array32736 Array38624 Array49856
 WArray32 WArray128 WArray256 WArray1120 WArray1152 WArray2144 WArray2176
 WArray8576 WArray11200.
require InternalT.

clone InternalT.InternalShakeT as Internal_shake256f with
  op B.R.p <= slh_dsa_shake_256f,
  theory B.R.Array_fors_kpad_bytes <= Array1152,
  theory B.R.WArray_fors_kpad_bytes <= WArray1152,
  theory B.R.Array_fors_roots <= Array1120,
  theory B.R.WArray_fors_roots <= WArray1120,
  theory B.R.Array_fors_sig <= Array11200,
  theory B.R.WArray_fors_sig <= WArray11200,
  theory B.R.Array_fors_tree_bytes <= Array32736,
  theory B.R.Array_ht_sig <= Array38624,
  theory B.R.Array_idx_leaf_len <= Array1,
  theory B.R.Array_idx_tree_len <= Array8,
  theory B.R.Array_lanes2_bytes <= Array256,
  theory B.R.WArray_lanes2_bytes <= WArray256,
  theory B.R.Array_md_len <= Array40,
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
  theory B.R.Array_wots_lanes_bytes <= Array2176,
  theory B.R.WArray_wots_lanes_bytes <= WArray2176,
  theory B.R.Array_wots_sig <= Array2144,
  theory B.R.WArray_wots_sig <= WArray2144,
  theory B.R.Array_wots_sig4 <= Array8576,
  theory B.R.WArray_wots_sig4 <= WArray8576,
  theory B.R.Array_xmss_sig <= Array2272,
  theory B.R.Array_xmss_tree_bytes <= Array992,
  module B.R.M <= Slhdsashake256f.M
proof B.R.p_family by smt().  (* p is this set's row, one of the family's *)
