(*
 * The generic correctness theories at the parameters and model of
 * SLH-DSA-SHAKE192F.
 *
 * author: Dennis op 't Roodt 2026-11-26 (d.n.e.o.t.roodt@tue.nl)
 *)

require import AllCore.
require Slhdsashake192fI AdrsShakeT KeccakShakeT HashShakeT HashX4ShakeT.

clone AdrsShakeT.AdrsShakeT as Adrsshake192f with
  theory R <- Slhdsashake192fI.Slhdsashake192fI.

clone KeccakShakeT.KeccakShakeT as Keccakshake192f with
  theory R <- Slhdsashake192fI.Slhdsashake192fI.

clone HashShakeT.HashShakeT as Hashshake192f with
  theory R <- Slhdsashake192fI.Slhdsashake192fI.

clone HashX4ShakeT.HashX4ShakeT as HashX4shake192f with
  theory R <- Slhdsashake192fI.Slhdsashake192fI.
