(*
 * The generic correctness theories at the parameters and model of
 * SLH-DSA-SHAKE128F.
 *
 * author: Dennis op 't Roodt 2026-11-26 (d.n.e.o.t.roodt@tue.nl)
 *)

require import AllCore.
require Slhdsashake128fI AdrsShakeT KeccakShakeT HashShakeT HashX4ShakeT.

clone AdrsShakeT.AdrsShakeT as Adrsshake128f with
  theory R <- Slhdsashake128fI.Slhdsashake128fI.

clone KeccakShakeT.KeccakShakeT as Keccakshake128f with
  theory R <- Slhdsashake128fI.Slhdsashake128fI.

clone HashShakeT.HashShakeT as Hashshake128f with
  theory R <- Slhdsashake128fI.Slhdsashake128fI.

clone HashX4ShakeT.HashX4ShakeT as HashX4shake128f with
  theory R <- Slhdsashake128fI.Slhdsashake128fI.
