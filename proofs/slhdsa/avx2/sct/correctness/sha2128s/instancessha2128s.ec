(* The generic proof theory of the internal functions of SLH-DSA-SHA2-128s
   (the Sha2s family), at the parameter set slh_dsa_sha2_128s and the model
   Slhdsasha2128s.M: its lemmas hold for this set. The theorems are
   restated in correctnesssha2128s.ec.

   The clone substitutes the parameters of the generic model B.R directly,
   as Slhdsasha2128sI does for SlhdsaSha2sT: substituting B by a clone of
   BaseSha2sT at Slhdsasha2128sI is refused, because the array theories
   that Slhdsasha2128sI replaces (<=) are then missing from it. *)

require import AllCore.
require import FIPS205_Params Slhdsasha2128s.
require import Array2 Array7 Array14 Array21 Array30 Array32 Array160 Array224
 Array246 Array256 Array704 Array2912 Array4928 Array7856 Array16368
 Array131056 WArray160 WArray246 WArray256 WArray704 WArray2912 WArray16368.
require InternalT.

clone InternalT.InternalSha2sT as Internal_sha2128s with
  op B.R.p <= slh_dsa_sha2_128s,
  theory B.R.Array_adrsc_fors <= Array246,
  theory B.R.WArray_adrsc_fors <= WArray246,
  theory B.R.Array_fors_kpad8_bytes <= Array256,
  theory B.R.WArray_fors_kpad8_bytes <= WArray256,
  theory B.R.Array_fors_roots <= Array224,
  theory B.R.Array_fors_sig <= Array2912,
  theory B.R.WArray_fors_sig <= WArray2912,
  theory B.R.Array_fors_tree_bytes <= Array131056,
  theory B.R.Array_ht_sig <= Array4928,
  theory B.R.Array_idx_leaf_len <= Array2,
  theory B.R.Array_idx_tree_len <= Array7,
  theory B.R.Array_md_len <= Array21,
  theory B.R.Array_mgf1_out256 <= Array32,
  theory B.R.Array_spx_k <= Array14,
  theory B.R.Array_spx_m <= Array30,
  theory B.R.Array_spx_sig <= Array7856,
  theory B.R.Array_xmss_sig <= Array704,
  theory B.R.WArray_xmss_sig <= WArray704,
  theory B.R.Array_xmss_stack_bytes <= Array160,
  theory B.R.WArray_xmss_stack_bytes <= WArray160,
  theory B.R.Array_xmss_tree_bytes <= Array16368,
  theory B.R.WArray_xmss_tree_bytes <= WArray16368,
  module B.R.M <= Slhdsasha2128s.M
proof B.R.p_family by smt().  (* p is this set's row, one of the family's *)
