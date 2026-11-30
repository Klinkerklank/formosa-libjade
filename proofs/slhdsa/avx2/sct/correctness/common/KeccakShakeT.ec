(*
 * The Keccak procedures of the generic SHAKE model are those of the FIPS 202
 * development (proofs/fips202): equivalent by sim, so its specifications hold.
 *
 * author: Dennis op 't Roodt 2026-11-30 (d.n.e.o.t.roodt@tue.nl)
 *)

require import AllCore List IntDiv.
from Jasmin require import JModel_x86.
require import Array32 WArray32.
from JazzEC require import Keccak1600_Jazz.
from Keccak require import Keccak1600_avx2 Keccak1600_fixedsizes_avx2.
require import FIPS205_Params.
require SlhdsaShakeT.

abstract theory KeccakShakeT.

clone import SlhdsaShakeT.SlhdsaShakeT as R.

(* ------------------------------------------------------------------ *)
(* The fixed-size Keccak theories, at the sizes of the model           *)

(* n bytes fit the 64-bit lengths of the Keccak procedures. *)
lemma spx_n_u64 : spx_n < W64.modulus.
proof.
rewrite /spx_n.
case: p_family => [|[|[|[|[|]]]]] ->.
- by rewrite /slh_dsa_shake_128s.
- by rewrite /slh_dsa_shake_128f.
- by rewrite /slh_dsa_shake_192s.
- by rewrite /slh_dsa_shake_192f.
- by rewrite /slh_dsa_shake_256s.
- by rewrite /slh_dsa_shake_256f.
qed.

(* the fixed-size absorb and squeeze for n-byte buffers *)
clone KeccakArrayAvx2 as Avx2_N
  with op _ASIZE <- spx_n, theory A <- Array_spx_n, theory WA <- WArray_spx_n
  proof _ASIZE_ge0 by exact ge0_spx_n
  proof _ASIZE_u64 by exact spx_n_u64.

(* the fixed-size absorb for the 32-byte address *)
clone KeccakArrayAvx2 as Avx2_32
  with op _ASIZE <- 32, theory A <- Array32, theory WA <- WArray32
  proof _ASIZE_ge0 by done
  proof _ASIZE_u64 by done.

(* ------------------------------------------------------------------ *)
(* The procedures of the model are those of the FIPS 202 development  *)

equiv state_init_avx2_fips202 :
  M.__state_init_avx2 ~ Keccak1600_Jazz.M.__state_init_avx2 : ={arg} ==> ={res}
by sim.

equiv a_N_absorb_avx2_fips202 :
  M.a_N____absorb_avx2 ~ Avx2_N.MM.__absorb_avx2 : ={arg} ==> ={res}
by sim.

equiv a_32_absorb_avx2_fips202 :
  M.a_32____absorb_avx2 ~ Avx2_32.MM.__absorb_avx2 : ={arg} ==> ={res}
by sim.

equiv a_N_squeeze_avx2_fips202 :
  M.a_N____squeeze_avx2 ~ Avx2_N.MM.__squeeze_avx2 : ={arg} ==> ={res}
by sim.

end KeccakShakeT.
