(* The generic proof theory of the internal functions of SLH-DSA-SHA2-128f
   (the Sha2s family), at the parameter set slh_dsa_sha2_128f and the model
   Slhdsasha2128f.M: its lemmas hold for this set. The theorems are
   restated in correctnesssha2128f.ec.

   The clone substitutes the parameters of the generic model B.R directly,
   as Slhdsasha2128fI does for SlhdsaSha2sT: substituting B by a clone of
   BaseSha2sT at Slhdsasha2128fI is refused, because the array theories
   that Slhdsasha2128fI replaces (<=) are then missing from it. *)

require import AllCore.
require import FIPS205_Params Slhdsasha2128f.
require import Array1 Array8 Array25 Array33 Array34 Array64 Array240 Array528
 Array550 Array608 Array640 Array2032 Array3696 Array13376 Array17088 WArray64
 WArray240 WArray550 WArray608 WArray640 WArray3696.
require InternalT.

clone InternalT.InternalSha2sT as Internal_sha2128f with
  op B.R.p <= slh_dsa_sha2_128f,
  theory B.R.Array_adrsc_fors <= Array550,
  theory B.R.WArray_adrsc_fors <= WArray550,
  theory B.R.Array_fors_kpad8_bytes <= Array640,
  theory B.R.WArray_fors_kpad8_bytes <= WArray640,
  theory B.R.Array_fors_roots <= Array528,
  theory B.R.Array_fors_sig <= Array3696,
  theory B.R.WArray_fors_sig <= WArray3696,
  theory B.R.Array_fors_tree_bytes <= Array2032,
  theory B.R.Array_ht_sig <= Array13376,
  theory B.R.Array_idx_leaf_len <= Array1,
  theory B.R.Array_idx_tree_len <= Array8,
  theory B.R.Array_md_len <= Array25,
  theory B.R.Array_mgf1_out256 <= Array64,
  theory B.R.Array_spx_k <= Array33,
  theory B.R.Array_spx_m <= Array34,
  theory B.R.Array_spx_sig <= Array17088,
  theory B.R.Array_xmss_sig <= Array608,
  theory B.R.WArray_xmss_sig <= WArray608,
  theory B.R.Array_xmss_stack_bytes <= Array64,
  theory B.R.WArray_xmss_stack_bytes <= WArray64,
  theory B.R.Array_xmss_tree_bytes <= Array240,
  theory B.R.WArray_xmss_tree_bytes <= WArray240,
  module B.R.M <= Slhdsasha2128f.M
proof B.R.p_family by smt().  (* p is this set's row, one of the family's *)
