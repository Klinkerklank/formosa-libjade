(*
 * The generic correctness theories at the parameters and model of
 * SLH-DSA-SHAKE128S.
 *
 * author: Dennis op 't Roodt 2026-11-26 (d.n.e.o.t.roodt@tue.nl)
 *)

require import AllCore.
require Slhdsashake128sI AdrsShakeT KeccakShakeT HashShakeT.

clone AdrsShakeT.AdrsShakeT as Adrsshake128s with
  theory R <- Slhdsashake128sI.Slhdsashake128sI.

clone KeccakShakeT.KeccakShakeT as Keccakshake128s with
  theory R <- Slhdsashake128sI.Slhdsashake128sI.

clone HashShakeT.HashShakeT as Hashshake128s with
  theory R <- Slhdsashake128sI.Slhdsashake128sI.
