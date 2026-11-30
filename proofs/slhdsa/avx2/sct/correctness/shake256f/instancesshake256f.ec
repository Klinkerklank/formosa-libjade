(*
 * The generic correctness theories at the parameters and model of
 * SLH-DSA-SHAKE256F.
 *
 * author: Dennis op 't Roodt 2026-11-26 (d.n.e.o.t.roodt@tue.nl)
 *)

require import AllCore.
require Slhdsashake256fI AdrsShakeT.

clone AdrsShakeT.AdrsShakeT as Adrsshake256f with
  theory R <- Slhdsashake256fI.Slhdsashake256fI.
