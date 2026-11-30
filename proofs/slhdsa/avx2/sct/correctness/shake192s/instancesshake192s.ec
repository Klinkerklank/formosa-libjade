(*
 * The generic correctness theories at the parameters and model of
 * SLH-DSA-SHAKE192S.
 *
 * author: Dennis op 't Roodt 2026-11-26 (d.n.e.o.t.roodt@tue.nl)
 *)

require import AllCore.
require Slhdsashake192sI AdrsShakeT KeccakShakeT HashShakeT HashX4ShakeT.

clone AdrsShakeT.AdrsShakeT as Adrsshake192s with
  theory R <- Slhdsashake192sI.Slhdsashake192sI.

clone KeccakShakeT.KeccakShakeT as Keccakshake192s with
  theory R <- Slhdsashake192sI.Slhdsashake192sI.

clone HashShakeT.HashShakeT as Hashshake192s with
  theory R <- Slhdsashake192sI.Slhdsashake192sI.

clone HashX4ShakeT.HashX4ShakeT as HashX4shake192s with
  theory R <- Slhdsashake192sI.Slhdsashake192sI.
