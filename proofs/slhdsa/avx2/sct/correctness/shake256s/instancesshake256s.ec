(*
 * The generic correctness theories at the parameters and model of
 * SLH-DSA-SHAKE256S.
 *
 * author: Dennis op 't Roodt 2026-11-26 (d.n.e.o.t.roodt@tue.nl)
 *)

require import AllCore.
require Slhdsashake256sI AdrsShakeT.

clone AdrsShakeT.AdrsShakeT as Adrsshake256s with
  theory R <- Slhdsashake256sI.Slhdsashake256sI.
