(* The generic proof theory of the internal functions of SLH-DSA-SHA2-192s
   (the Sha2l family), at the parameter set slh_dsa_sha2_192s and the model
   Slhdsasha2192s.M: its lemmas hold for this set. The theorems are
   restated in correctnesssha2192s.ec.

   The clone substitutes the parameters of the generic model B.R directly,
   as Slhdsasha2192sI does for SlhdsaSha2lT: substituting B by a clone of
   BaseSha2lT at Slhdsasha2192sI is refused, because the array theories
   that Slhdsasha2192sI replaces (<=) are then missing from it. *)

require import AllCore.
require import FIPS205_Params Slhdsasha2192s.
require import Array2 Array7 Array17 Array24 Array30 Array39 Array46 Array48
 Array51 Array52 Array70 Array72 Array96 Array116 Array152 Array192 Array240
 Array408 Array430 Array480 Array1224 Array1246 Array1248 Array1344 Array1440
 Array6120 Array9792 Array10080 Array16224 Array24552 Array786408 WArray24
 WArray46 WArray70 WArray96 WArray152 WArray192 WArray240 WArray430 WArray480
 WArray1224 WArray1246 WArray1248 WArray1344 WArray1440 WArray6120 WArray9792
 WArray24552.
require InternalT.

clone InternalT.InternalSha2lT as Internal_sha2192s with
  op B.R.p <= slh_dsa_sha2_192s,
  theory B.R.Array_adrsc_2n <= Array70,
  theory B.R.WArray_adrsc_2n <= WArray70,
  theory B.R.Array_adrsc_fors <= Array430,
  theory B.R.WArray_adrsc_fors <= WArray430,
  theory B.R.Array_adrsc_n <= Array46,
  theory B.R.WArray_adrsc_n <= WArray46,
  theory B.R.Array_adrsc_wots <= Array1246,
  theory B.R.WArray_adrsc_wots <= WArray1246,
  theory B.R.Array_fors_kpad_bytes <= Array480,
  theory B.R.WArray_fors_kpad_bytes <= WArray480,
  theory B.R.Array_fors_roots <= Array408,
  theory B.R.Array_fors_sig <= Array6120,
  theory B.R.WArray_fors_sig <= WArray6120,
  theory B.R.Array_fors_tree_bytes <= Array786408,
  theory B.R.Array_hmac512_bytes <= Array152,
  theory B.R.WArray_hmac512_bytes <= WArray152,
  theory B.R.Array_ht_sig <= Array10080,
  theory B.R.Array_idx_leaf_len <= Array2,
  theory B.R.Array_idx_tree_len <= Array7,
  theory B.R.Array_lanes2_bytes <= Array192,
  theory B.R.WArray_lanes2_bytes <= WArray192,
  theory B.R.Array_md_len <= Array30,
  theory B.R.Array_mgf1_seed512 <= Array116,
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
  theory B.R.Array_wots_lanes8_bytes <= Array1344,
  theory B.R.WArray_wots_lanes8_bytes <= WArray1344,
  theory B.R.Array_wots_lanes_bytes <= Array1248,
  theory B.R.WArray_wots_lanes_bytes <= WArray1248,
  theory B.R.Array_wots_sig <= Array1224,
  theory B.R.WArray_wots_sig <= WArray1224,
  theory B.R.Array_wots_sig8 <= Array9792,
  theory B.R.WArray_wots_sig8 <= WArray9792,
  theory B.R.Array_xmss_sig <= Array1440,
  theory B.R.WArray_xmss_sig <= WArray1440,
  theory B.R.Array_xmss_stack_bytes <= Array240,
  theory B.R.WArray_xmss_stack_bytes <= WArray240,
  theory B.R.Array_xmss_tree_bytes <= Array24552,
  theory B.R.WArray_xmss_tree_bytes <= WArray24552,
  module B.R.M <= Slhdsasha2192s.M
proof B.R.p_family by smt().  (* p is this set's row, one of the family's *)
