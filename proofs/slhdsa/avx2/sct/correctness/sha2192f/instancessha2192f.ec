(* The generic proof theory of the internal functions of SLH-DSA-SHA2-192f
   (the Sha2l family), at the parameter set slh_dsa_sha2_192f and the model
   Slhdsasha2192f.M: its lemmas hold for this set. The theorems are
   restated in correctnesssha2192f.ec.

   The clone substitutes the parameters of the generic model B.R directly,
   as Slhdsasha2192fI does for SlhdsaSha2lT: substituting B by a clone of
   BaseSha2lT at Slhdsasha2192fI is refused, because the array theories
   that Slhdsasha2192fI replaces (<=) are then missing from it. *)

require import AllCore.
require import FIPS205_Params Slhdsasha2192f.
require import Array1 Array8 Array24 Array33 Array42 Array46 Array48 Array51
 Array52 Array70 Array72 Array96 Array116 Array152 Array192 Array360 Array792
 Array814 Array864 Array1224 Array1246 Array1248 Array1296 Array1344 Array7128
 Array9792 Array12264 Array28512 Array35664 WArray24 WArray46 WArray70
 WArray96 WArray152 WArray192 WArray360 WArray814 WArray864 WArray1224
 WArray1246 WArray1248 WArray1296 WArray1344 WArray7128 WArray9792.
require InternalT.

clone InternalT.InternalSha2lT as Internal_sha2192f with
  op B.R.p <= slh_dsa_sha2_192f,
  theory B.R.Array_adrsc_2n <= Array70,
  theory B.R.WArray_adrsc_2n <= WArray70,
  theory B.R.Array_adrsc_fors <= Array814,
  theory B.R.WArray_adrsc_fors <= WArray814,
  theory B.R.Array_adrsc_n <= Array46,
  theory B.R.WArray_adrsc_n <= WArray46,
  theory B.R.Array_adrsc_wots <= Array1246,
  theory B.R.WArray_adrsc_wots <= WArray1246,
  theory B.R.Array_fors_kpad_bytes <= Array864,
  theory B.R.WArray_fors_kpad_bytes <= WArray864,
  theory B.R.Array_fors_roots <= Array792,
  theory B.R.Array_fors_sig <= Array7128,
  theory B.R.WArray_fors_sig <= WArray7128,
  theory B.R.Array_fors_tree_bytes <= Array12264,
  theory B.R.Array_hmac512_bytes <= Array152,
  theory B.R.WArray_hmac512_bytes <= WArray152,
  theory B.R.Array_ht_sig <= Array28512,
  theory B.R.Array_idx_leaf_len <= Array1,
  theory B.R.Array_idx_tree_len <= Array8,
  theory B.R.Array_lanes2_bytes <= Array192,
  theory B.R.WArray_lanes2_bytes <= WArray192,
  theory B.R.Array_md_len <= Array33,
  theory B.R.Array_mgf1_seed512 <= Array116,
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
  theory B.R.Array_wots_lanes8_bytes <= Array1344,
  theory B.R.WArray_wots_lanes8_bytes <= WArray1344,
  theory B.R.Array_wots_lanes_bytes <= Array1248,
  theory B.R.WArray_wots_lanes_bytes <= WArray1248,
  theory B.R.Array_wots_sig <= Array1224,
  theory B.R.WArray_wots_sig <= WArray1224,
  theory B.R.Array_wots_sig8 <= Array9792,
  theory B.R.WArray_wots_sig8 <= WArray9792,
  theory B.R.Array_xmss_sig <= Array1296,
  theory B.R.WArray_xmss_sig <= WArray1296,
  theory B.R.Array_xmss_stack_bytes <= Array96,
  theory B.R.WArray_xmss_stack_bytes <= WArray96,
  theory B.R.Array_xmss_tree_bytes <= Array360,
  theory B.R.WArray_xmss_tree_bytes <= WArray360,
  module B.R.M <= Slhdsasha2192f.M
proof B.R.p_family by smt().  (* p is this set's row, one of the family's *)
