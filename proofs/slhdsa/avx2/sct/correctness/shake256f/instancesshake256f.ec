(*
 * The generic correctness theories at the parameters and model of
 * SLH-DSA-SHAKE256F.
 *
 * author: Dennis op 't Roodt 2026-11-26 (d.n.e.o.t.roodt@tue.nl)
 *)

require import AllCore.
require Slhdsashake256fI AdrsShakeT KeccakShakeT HashShakeT HashX4ShakeT.

clone AdrsShakeT.AdrsShakeT as Adrsshake256f with
  theory R <- Slhdsashake256fI.Slhdsashake256fI.

clone KeccakShakeT.KeccakShakeT as Keccakshake256f with
  theory R <- Slhdsashake256fI.Slhdsashake256fI.

clone HashShakeT.HashShakeT as Hashshake256f with
  theory R <- Slhdsashake256fI.Slhdsashake256fI.

clone HashX4ShakeT.HashX4ShakeT as HashX4shake256f with
  theory R <- Slhdsashake256fI.Slhdsashake256fI.
