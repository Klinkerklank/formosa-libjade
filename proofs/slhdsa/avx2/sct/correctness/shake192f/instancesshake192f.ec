(* The generic proof theory of the internal functions of SLH-DSA-SHAKE-192f
   (the Shake family), at the parameter set slh_dsa_shake_192f and the
   model Slhdsashake192f.M: its lemmas hold for this set. The theorems are
   restated in correctnessshake192f.ec.

   The clone substitutes the parameters of the generic model B.R directly,
   as Slhdsashake192fI does for SlhdsaShakeT: substituting B by a clone of
   BaseShakeT at Slhdsashake192fI is refused, because the array theories
   that Slhdsashake192fI replaces (<=) are then missing from it. *)

require import AllCore.
require import FIPS205_Params Slhdsashake192f.
require import Array1 Array8 Array24 Array33 Array42 Array48 Array51 Array52
 Array72 Array96 Array192 Array360 Array792 Array864 Array1224 Array1248
 Array1296 Array4896 Array7128 Array12264 Array28512 Array35664 WArray24
 WArray96 WArray192 WArray792 WArray864 WArray1224 WArray1248 WArray4896
 WArray7128.
require InternalT.

clone InternalT.InternalShakeT as Internal_shake192f with
  op B.R.p <= slh_dsa_shake_192f,
  theory B.R.Array_fors_kpad_bytes <= Array864,
  theory B.R.WArray_fors_kpad_bytes <= WArray864,
  theory B.R.Array_fors_roots <= Array792,
  theory B.R.WArray_fors_roots <= WArray792,
  theory B.R.Array_fors_sig <= Array7128,
  theory B.R.WArray_fors_sig <= WArray7128,
  theory B.R.Array_fors_tree_bytes <= Array12264,
  theory B.R.Array_ht_sig <= Array28512,
  theory B.R.Array_idx_leaf_len <= Array1,
  theory B.R.Array_idx_tree_len <= Array8,
  theory B.R.Array_lanes2_bytes <= Array192,
  theory B.R.WArray_lanes2_bytes <= WArray192,
  theory B.R.Array_md_len <= Array33,
  theory B.R.Array_seeds_bytes <= Array72,
  theory B.R.Array_sk_bytes <= Array96,
  theory B.R.WArray_sk_bytes <= WArray96,
  theory B.R.Array_spx_k <= Array33,
  theory B.R.Array_spx_len <= Array51,
  theory B.R.Array_spx_len1 <= Array48,
  theory B.R.Array_spx_m <= Array42,
  theory B.R.Array_spx_n <= Array24,
  theory B.R.WArray_spx_n <= WArray24,
  theory B.R.Array_spx_sig <= Array35664,
  theory B.R.Array_wots_lanes <= Array52,
  theory B.R.Array_wots_lanes_bytes <= Array1248,
  theory B.R.WArray_wots_lanes_bytes <= WArray1248,
  theory B.R.Array_wots_sig <= Array1224,
  theory B.R.WArray_wots_sig <= WArray1224,
  theory B.R.Array_wots_sig4 <= Array4896,
  theory B.R.WArray_wots_sig4 <= WArray4896,
  theory B.R.Array_xmss_sig <= Array1296,
  theory B.R.Array_xmss_tree_bytes <= Array360,
  module B.R.M <= Slhdsashake192f.M
proof B.R.p_family by smt().  (* p is this set's row, one of the family's *)
