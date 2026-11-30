(*
 * The generic correctness theories at the parameters and model of
 * SLH-DSA-SHAKE256S.
 *
 * author: Dennis op 't Roodt 2026-11-26 (d.n.e.o.t.roodt@tue.nl)
 *)

require import AllCore.
require Slhdsashake256sI AdrsShakeT KeccakShakeT HashShakeT HashX4ShakeT.

clone AdrsShakeT.AdrsShakeT as Adrsshake256s with
  theory R <- Slhdsashake256sI.Slhdsashake256sI.

clone KeccakShakeT.KeccakShakeT as Keccakshake256s with
  theory R <- Slhdsashake256sI.Slhdsashake256sI.

clone HashShakeT.HashShakeT as Hashshake256s with
  theory R <- Slhdsashake256sI.Slhdsashake256sI.

clone HashX4ShakeT.HashX4ShakeT as HashX4shake256s with
  theory R <- Slhdsashake256sI.Slhdsashake256sI.
